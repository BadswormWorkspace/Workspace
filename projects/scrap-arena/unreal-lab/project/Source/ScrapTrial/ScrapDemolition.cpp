#include "ScrapDemolition.h"

#include "Camera/CameraActor.h"
#include "Camera/CameraComponent.h"
#include "Engine/World.h"
#include "GameFramework/PlayerController.h"
#include "HAL/PlatformTime.h"
#include "ScrapBuilding.h"
#include "ScrapGameMode.h"
#include "ScrapShapes.h"
#include "ScrapShots.h"
#include "UnrealClient.h"

namespace
{
	// Seconds.
	constexpr double StandsFor = 3.0;
	constexpr double LeansAfter = 0.5;
	constexpr double LeastFall = 1.0;
	constexpr double LongestFall = 30.0;
	constexpr double LooksFor = 1.5;
	constexpr int32 MostShots = 30;
	constexpr int32 DepthEvery = 6; // frames
	constexpr double FrameBudget = 1000.0 / 60.0;
	constexpr double LeastLean = 1.0; // degrees
}

FScrapDemolition::FScrapDemolition(const FString& InPicture, const Scrap::Vec& Corner)
	: PicturePath(InPicture)
	, Cuts(Scrap::PlanDemolition(Corner))
{
}

void FScrapDemolition::PlaceCamera(APlayerController& Player) const
{
	const FVector From(200.0, -800.0, 1400.0);
	const FVector To(3500.0, -3500.0, 400.0);
	ACameraActor* Camera = Player.GetWorld()->SpawnActor<ACameraActor>(From, (To - From).Rotation());
	Camera->GetCameraComponent()->SetFieldOfView(60.0f);
	Camera->GetCameraComponent()->PostProcessSettings.bOverride_AutoExposureBias = true;
	Camera->GetCameraComponent()->PostProcessSettings.AutoExposureBias = -0.3f;
	Player.SetViewTarget(Camera);
}

void FScrapDemolition::Next(EStep To)
{
	Now = To;
	InStep = 0.0;
}

void FScrapDemolition::Stop(const TCHAR* Why)
{
	Failed = Why;
	Picture(TEXT("failed"));
	Next(EStep::Over);
}

void FScrapDemolition::Picture(const TCHAR* Name) const
{
	if (!PicturePath.IsEmpty())
	{
		FScreenshotRequest::RequestScreenshot(PicturePath.Replace(TEXT(".png"), *FString::Printf(TEXT("-%s.png"), Name)), false, false);
	}
}

bool FScrapDemolition::Step(AScrapGameMode& Mode, double Seconds)
{
	const double Wall = FPlatformTime::Seconds() * 1000.0;
	const AScrapBuilding& Building = *Mode.GetBuilding();
	const int32 Loose = Building.GetRules().CountMoving();
	if (Now == EStep::Cut || Now == EStep::Fall)
	{
		AllFrames.Add(Wall - LastWall);
		if (Loose > 0)
		{
			FallFrames.Add(Wall - LastWall);
		}
	}
	LastWall = Wall;
	InStep += Seconds;
	Total += Seconds;
	MostLoose = FMath::Max(MostLoose, Loose);
	if (++Frame % DepthEvery == 0)
	{
		Deepest = FMath::Min(Deepest, Building.Lowest());
	}

	switch (Now)
	{
	case EStep::Stand:
		if (InStep >= StandsFor)
		{
			EndNotes += FString::Printf(TEXT(",\"fell_untouched\":%d"), Building.GetFallen().Num());
			Meter.emplace(Building.GetRules());
			Picture(TEXT("whole"));
			SinceShot = Scrap::FindType("heavy_cannon").FireInterval;
			Next(EStep::Cut);
		}
		break;
	case EStep::Cut:
		Shoot(Mode, Seconds);
		break;
	case EStep::Fall:
		WatchFall(Building);
		break;
	case EStep::Look:
		if (InStep >= LooksFor)
		{
			int32 Above = 0;
			for (const auto& [Id, One] : Building.GetRules().GetPieces())
			{
				Above += One->bStands && Scrap::Underside(*One) >= 4.5 ? 1 : 0;
			}
			EndNotes += FString::Printf(TEXT(",\"upstairs_standing\":%d,\"pieces\":%d"), Above, static_cast<int32>(Building.GetRules().GetPieces().size()));
			Picture(TEXT("end"));
			Next(EStep::Over);
		}
		break;
	case EStep::Over:
		// A frame later, for the last picture.
		return InStep > 0.1;
	}
	if (Now == EStep::Over)
	{
		// At the end, and also when it was stopped: then it says how far it had got.
		Measure(Building.GetRules());
	}
	return false;
}

void FScrapDemolition::Measure(const Scrap::Structure& Rules)
{
	FString DropNotes;
	for (const Scrap::Cut& Each : Cuts)
	{
		if (Each.bLast)
		{
			// "Bay0Floor" and "Bay0Roof", with its beams and sheets.
			const std::string Roof = Each.Floor.substr(0, Each.Floor.rfind("Floor")) + "Roof";
			DropNotes += FString::Printf(TEXT("%s{\"floor\":\"%s\",\"floor_drop_m\":%.2f,\"roof_drop_m\":%.2f}"), DropNotes.IsEmpty() ? TEXT("") : TEXT(","),
				*ScrapShapes::Words(Each.Floor), Meter->DropOf(Rules, Each.Floor), Meter->DropOf(Rules, Roof));
		}
	}
	EndNotes += FString::Printf(TEXT(",\"drops\":[%s],\"ground_standing_percent\":%.1f"), *DropNotes, Meter->GroundStandingPercent(Rules));
}

void FScrapDemolition::Shoot(AScrapGameMode& Mode, double Seconds)
{
	const Scrap::Structure& Rules = Mode.GetBuilding()->GetRules();
	const Scrap::Cut& Aimed = Cuts[CutIndex];
	SinceShot += Seconds;
	if (!Rules.RestsOn(Aimed.Floor, Aimed.Support))
	{
		const Scrap::PiecePtr Floor = Rules.Find(Aimed.Floor);
		const bool bStands = Floor && Floor->bStands;
		CutNotes += FString::Printf(TEXT("%s{\"support\":\"%s\",\"shots\":%d,\"last\":%s,\"floor_stands\":%s}"), CutNotes.IsEmpty() ? TEXT("") : TEXT(","),
			*ScrapShapes::Words(Aimed.Support), Shots, Aimed.bLast ? TEXT("true") : TEXT("false"), bStands ? TEXT("true") : TEXT("false"));
		Shots = 0;
		if (!bStands)
		{
			bLeaned = false;
			Next(EStep::Fall);
			return;
		}
		if (++CutIndex >= Cuts.size())
		{
			Stop(TEXT("the last floor did not fall"));
		}
		return;
	}
	const Scrap::PartType& Cannon = Scrap::FindType("heavy_cannon");
	if (SinceShot < Cannon.FireInterval)
	{
		return;
	}
	Scrap::Vec Aim;
	if (Shots >= MostShots || !Scrap::FindAim(Rules, Aimed, Aim))
	{
		Stop(TEXT("a support was not cut"));
		return;
	}
	const FVector From = ScrapShapes::ToUnreal(Aimed.From);
	Mode.GetShots()->Fire(From, ScrapShapes::ToUnreal(Aim) - From, Cannon, nullptr);
	++Shots;
	SinceShot = 0.0;
}

void FScrapDemolition::WatchFall(const AScrapBuilding& Building)
{
	const FString Name = ScrapShapes::Words(Cuts[CutIndex].Floor);
	if (!bLeaned && InStep >= LeansAfter)
	{
		bLeaned = true;
		const Scrap::PiecePtr Floor = Building.GetRules().Find(Cuts[CutIndex].Floor);
		const Scrap::Vec Up = Floor ? Floor->Place.AxisY : Scrap::Vec{ 0.0, 1.0, 0.0 };
		const double Lean = FMath::RadiansToDegrees(FMath::Acos(FMath::Clamp(Up.Y, -1.0, 1.0)));
		const TCHAR* Side = Lean < LeastLean ? TEXT("flat")
			: FMath::Abs(Up.X) > FMath::Abs(Up.Z) ? (Up.X > 0.0 ? TEXT("right") : TEXT("left"))
			: (Up.Z > 0.0 ? TEXT("front") : TEXT("back"));
		// What fell with it, at the same moment.
		double At = 0.0;
		for (const FScrapFallen& Each : Building.GetFallen())
		{
			At = Each.Name == Name ? Each.At : At;
		}
		FString Together;
		for (const FScrapFallen& Each : Building.GetFallen())
		{
			if (FMath::Abs(Each.At - At) < 0.001)
			{
				Together += (Together.IsEmpty() ? TEXT("\"") : TEXT(",\"")) + Each.Name + TEXT("\"");
			}
		}
		FallNotes += FString::Printf(TEXT("%s{\"floor\":\"%s\",\"fell\":[%s],\"leans\":\"%s\",\"lean_deg\":%.1f"), FallNotes.IsEmpty() ? TEXT("") : TEXT(","), *Name, *Together, Side, Lean);
		Picture(*(Name + TEXT("-falls")));
	}
	const bool bRests = bLeaned && InStep >= LeastFall && Building.GetRules().CountMoving() == 0;
	if (!bRests && InStep < LongestFall)
	{
		return;
	}
	FallNotes += FString::Printf(TEXT(",\"rests\":%s,\"rest_s\":%.2f,\"timed_out\":%d}"), bRests ? TEXT("true") : TEXT("false"), InStep, Building.GetTimedOut() - TimedOutBefore);
	TimedOutBefore = Building.GetTimedOut();
	Picture(*(Name + TEXT("-rests")));
	if (!bRests)
	{
		Stop(TEXT("it did not come to rest"));
	}
	else if (++CutIndex >= Cuts.size())
	{
		Next(EStep::Look);
	}
	else
	{
		Next(EStep::Cut);
	}
}

FString FScrapDemolition::Times(TArray<double> Frames)
{
	if (Frames.IsEmpty())
	{
		return TEXT("{\"count\":0}");
	}
	Frames.Sort();
	int32 Within = 0;
	for (const double Each : Frames)
	{
		Within += Each <= FrameBudget ? 1 : 0;
	}
	const int32 Count = Frames.Num();
	return FString::Printf(TEXT("{\"count\":%d,\"within_percent\":%.2f,\"median_ms\":%.2f,\"p95_ms\":%.2f,\"worst_ms\":%.2f}"),
		Count, 100.0 * Within / Count, Frames[Count / 2], Frames[FMath::Min(Count * 95 / 100, Count - 1)], Frames.Last());
}

FString FScrapDemolition::Describe() const
{
	return FString::Printf(
		TEXT("{\"scenario\":\"demolition\",\"failed\":\"%s\",\"total_s\":%.2f,\"cuts\":[%s],\"falls\":[%s],\"lowest_m\":%.3f,\"most_loose\":%d%s,\"frames\":%s,\"falling_frames\":%s,\"finished\":%s}\n"),
		*Failed, Total, *CutNotes, *FallNotes, Deepest >= UE_BIG_NUMBER ? 0.25 : Deepest / 100.0, MostLoose, *EndNotes, *Times(AllFrames), *Times(FallFrames),
		Failed.IsEmpty() ? TEXT("true") : TEXT("false"));
}
