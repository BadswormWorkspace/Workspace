#include "ScrapFirstScene.h"

#include "EngineUtils.h"
#include "HAL/PlatformTime.h"
#include "Rules/TurretRecovery.h"
#include "ScrapDebris.h"
#include "ScrapFrames.h"
#include "ScrapGameMode.h"
#include "ScrapShapes.h"
#include "ScrapShow.h"
#include "ScrapTank.h"
#include "ScrapVehicle.h"

namespace
{
	// How long after an event its frames are also kept apart, in seconds.
	constexpr double WatchedFor = 1.0;
}

const TCHAR* FScrapFirstScene::NameOf(Scrap::FirstScene::Step One)
{
	switch (One)
	{
	case Scrap::FirstScene::Step::Cut: return TEXT("cut");
	case Scrap::FirstScene::Step::Collect: return TEXT("collect");
	case Scrap::FirstScene::Step::Done: return TEXT("done");
	case Scrap::FirstScene::Step::Failed: return TEXT("failed");
	}
	return TEXT("?");
}

const TCHAR* FScrapFirstScene::NameOf(Scrap::FirstScene::Because One)
{
	switch (One)
	{
	case Scrap::FirstScene::Because::Nothing: return TEXT("nothing");
	case Scrap::FirstScene::Because::CoreFirst: return TEXT("core_first");
	case Scrap::FirstScene::Because::TurretBroke: return TEXT("turret_broke");
	}
	return TEXT("?");
}

const TCHAR* FScrapFirstScene::NameOf(Scrap::FirstScene::Happened One)
{
	switch (One)
	{
	case Scrap::FirstScene::Happened::ShotFired: return TEXT("shot_fired");
	case Scrap::FirstScene::Happened::ShellLanded: return TEXT("shell_landed");
	case Scrap::FirstScene::Happened::CubesBroken: return TEXT("cubes_broken");
	case Scrap::FirstScene::Happened::TurretOff: return TEXT("turret_off");
	case Scrap::FirstScene::Happened::TankCoreGone: return TEXT("tank_core_gone");
	case Scrap::FirstScene::Happened::TurretLanded: return TEXT("turret_landed");
	case Scrap::FirstScene::Happened::TurretCollected: return TEXT("turret_collected");
	case Scrap::FirstScene::Happened::Restarted: return TEXT("restarted");
	}
	return TEXT("?");
}

const TCHAR* FScrapFirstScene::NameOf(Scrap::Reach One)
{
	switch (One)
	{
	case Scrap::Reach::Ok: return TEXT("ok");
	case Scrap::Reach::Low: return TEXT("low");
	case Scrap::Reach::High: return TEXT("high");
	case Scrap::Reach::Side: return TEXT("side");
	}
	return TEXT("?");
}

void FScrapFirstScene::Step(AScrapGameMode& Mode, double Seconds)
{
	Total += Seconds;
	NoteTime();
	Rules.Wait(Seconds);
	Recover(Mode);
	AScrapShow& Show = *Mode.GetShow();
	if (Show.Follow(*Mode.GetTank(), Turret.Get(), Rules.IsSoundOn()))
	{
		// On the ground its lowest cube's middle is a quarter of a metre up, on the hull much higher.
		const FVector Middle = Turret->GetComponentsBoundingBox().GetCenter();
		const double Low = Turret->Lowest();
		Rules.TurretLands(Low < 60.0 ? Scrap::FirstScene::Surface::Ground : Scrap::FirstScene::Surface::Tank, ScrapShapes::ToGame(FVector(Middle.X, Middle.Y, Low - 25.0)));
	}
	for (const Scrap::FirstScene::Event& One : Rules.Take())
	{
		bFired = One.Is != Scrap::FirstScene::Happened::Restarted && (bFired || One.Is == Scrap::FirstScene::Happened::ShotFired);
		Show.Play(One, Rules.IsSoundOn());
		LastEvent = NameOf(One.Is);
		if (One.Is == Scrap::FirstScene::Happened::TurretOff)
		{
			OffUntil = FPlatformTime::Seconds() + WatchedFor;
		}
		if (One.Is == Scrap::FirstScene::Happened::TurretLanded)
		{
			LandedUntil = FPlatformTime::Seconds() + WatchedFor;
		}
		Events += FString::Printf(TEXT("%s[\"%s\",%.2f]"), Events.IsEmpty() ? TEXT("") : TEXT(","), *LastEvent, Total);
		UE_LOG(LogTemp, Display, TEXT("First scene: %.2f s, %s, now %s, %s"), Total, *LastEvent, NameOf(Rules.GetStep()), NameOf(Rules.WhyFailed()));
	}
}

/** Only the turret is collected in this scene: the other pieces stay where they lie. */
void FScrapFirstScene::Recover(AScrapGameMode& Mode)
{
	std::vector<Scrap::TurretRecovery::Fallen> Lie;
	TArray<AScrapDebris*> Pieces;
	const FVector Middle = Mode.GetVehicle()->GetMiddle();
	for (TActorIterator<AScrapDebris> Each(Mode.GetWorld()); Each; ++Each)
	{
		if (!Each->IsFragment())
		{
			Lie.push_back({ Each->GetOffer(), ScrapShapes::ToGame(Each->Nearest(Middle)) });
			Pieces.Add(*Each);
		}
	}
	const int Found = Scrap::TurretRecovery::Find(Lie, Rules.GetStep());
	Turret = Found >= 0 ? Pieces[Found] : nullptr;
	if (Found >= 0)
	{
		const double Away = FVector::Dist2D(Middle, ScrapShapes::ToUnreal(Lie[Found].Nearest)) / 100.0;
		Closest = Closest < 0.0 ? Away : FMath::Min(Closest, Away);
	}
	if (Found < 0 || !Scrap::TurretRecovery::InReach(ScrapShapes::ToGame(Middle), Lie[Found].Nearest))
	{
		return;
	}
	CollectedFrom = FVector::Dist2D(Middle, ScrapShapes::ToUnreal(Lie[Found].Nearest)) / 100.0;
	Rules.Collect(Lie[Found].Gives, Lie[Found].Nearest);
	Turret = nullptr;
	Pieces[Found]->Destroy();
}

void FScrapFirstScene::NoteTime()
{
	const double Wall = FPlatformTime::Seconds();
	FirstWall = FirstWall > 0.0 ? FirstWall : Wall;
	if (LastWall > 0.0 && Wall - FirstWall > TimedAfter)
	{
		// In ms, as DescribeFrames wants them.
		const double Took = (Wall - LastWall) * 1000.0;
		Frames.Add(Took);
		ByStep.FindOrAdd(Rules.GetStep()).Add(Took);
		// By when the frame began: a slow one that runs past the second is the one looked for.
		if (LastWall < OffUntil)
		{
			AfterOff.Add(Took);
		}
		if (LastWall < LandedUntil)
		{
			AfterLanded.Add(Took);
		}
		if (Took > Worst)
		{
			Worst = Took;
			WorstAt = Wall - FirstWall;
			WorstAfter = LastEvent;
		}
	}
	LastWall = Wall;
}

FString FScrapFirstScene::DescribeTimes() const
{
	FString All = FString::Printf(TEXT("\"closest_m\":%.3f,\"frames\":%s,\"worst\":{\"ms\":%.2f,\"at_s\":%.2f,\"after\":\"%s\"}"), Closest, *DescribeFrames(Frames), Worst, WorstAt, *WorstAfter);
	for (const TPair<Scrap::FirstScene::Step, TArray<double>>& Each : ByStep)
	{
		All += FString::Printf(TEXT(",\"frames_%s\":%s"), NameOf(Each.Key), *DescribeFrames(Each.Value));
	}
	All += FString::Printf(TEXT(",\"frames_after_turret_off\":%s,\"frames_after_turret_landed\":%s"), *DescribeFrames(AfterOff), *DescribeFrames(AfterLanded));
	return All;
}
