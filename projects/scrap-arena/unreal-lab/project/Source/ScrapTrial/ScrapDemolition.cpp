#include "ScrapDemolition.h"

#include "Camera/CameraActor.h"
#include "Camera/CameraComponent.h"
#include "Engine/World.h"
#include "GameFramework/PlayerController.h"
#include "HAL/PlatformTime.h"
#include "ScrapBuilding.h"
#include "ScrapFrames.h"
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
	constexpr int32 DepthEvery = 6; // frames
	constexpr double LeastLean = 1.0; // degrees
}

FScrapDemolition::FScrapDemolition(const FString& InPicture, const Scrap::Vec& Corner, bool bInControl, double InNudge)
	: PicturePath(InPicture)
	, bControl(bInControl)
	, Nudge(InNudge)
	, Cuts(Scrap::PlanDemolition(Corner))
{
	for (const Scrap::Cut& Each : Cuts)
	{
		if (Floors.IsEmpty() || Floors.Last().Floor != Each.Floor)
		{
			Floors.AddDefaulted_GetRef().Floor = Each.Floor;
		}
	}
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

void FScrapDemolition::Picture(const FString& Name) const
{
	if (!PicturePath.IsEmpty())
	{
		FScreenshotRequest::RequestScreenshot(PicturePath.Replace(TEXT(".png"), *FString::Printf(TEXT("-%s.png"), *Name)), false, false);
	}
}

bool FScrapDemolition::Step(AScrapGameMode& Mode, double Seconds)
{
	const double Wall = FPlatformTime::Seconds() * 1000.0;
	const AScrapBuilding& Building = *Mode.GetBuilding();
	const int32 Loose = Building.GetRules().CountMoving();
	if (Now == EStep::Cut || Now == EStep::Rest)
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
	SinceShot += Seconds;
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
			if (Nudge != 0.0)
			{
				Mode.GetBuilding()->NudgeWhenFalls(Floors[0].Floor, ScrapShapes::ToUnreal(Scrap::Vec{ Nudge / 1000.0, 0.0, 0.0 }));
			}
			Picture(TEXT("whole"));
			if (bControl)
			{
				Mode.GetBuilding()->StrikeAll(Scrap::GroundGone(Building.GetRules()));
				CutIndex = Cuts.size();
				SinceShot = 0.0;
			}
			Next(bControl ? EStep::Rest : EStep::Cut);
		}
		break;
	case EStep::Cut:
		WatchFloors(Building);
		Shoot(Mode);
		break;
	case EStep::Rest:
		WatchFloors(Building);
		WatchRest(Building);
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
		EndNotes += FString::Printf(TEXT(",\"nudge_mm_s\":%.3f,\"nudged\":%d"), Nudge, Building.GetNudged());
	}
	return false;
}

void FScrapDemolition::Measure(const Scrap::Structure& Rules)
{
	FString DropNotes;
	for (const FFloorFall& Each : Floors)
	{
		// "Bay0Floor" and "Bay0Roof", with its beams and sheets.
		const std::string Roof = Each.Floor.substr(0, Each.Floor.rfind("Floor")) + "Roof";
		DropNotes += FString::Printf(TEXT("%s{\"floor\":\"%s\",\"floor_drop_m\":%.2f,\"roof_drop_m\":%.2f}"), DropNotes.IsEmpty() ? TEXT("") : TEXT(","),
			*ScrapShapes::Words(Each.Floor), Meter->DropOf(Rules, Each.Floor), Meter->DropOf(Rules, Roof));
	}
	EndNotes += FString::Printf(TEXT(",\"drops\":[%s],\"ground_standing_percent\":%.1f"), *DropNotes, Meter->GroundStandingPercent(Rules));
}

void FScrapDemolition::Shoot(AScrapGameMode& Mode)
{
	const Scrap::PartType& Cannon = Scrap::FindType("heavy_cannon");
	if (SinceShot < Cannon.FireInterval && Shots > 0)
	{
		return;
	}
	const Scrap::Structure& Rules = Mode.GetBuilding()->GetRules();
	const Scrap::Cut& Aimed = Cuts[CutIndex];
	Scrap::Vec Aim;
	const bool bUp = Scrap::FindAim(Rules, Aimed, Aim);
	if (bUp && Shots < Scrap::MostShells)
	{
		const FVector From = ScrapShapes::ToUnreal(Aimed.From);
		Mode.GetShots()->Fire(From, ScrapShapes::ToUnreal(Aim) - From, Cannon, nullptr);
		++Shots;
		SinceShot = 0.0;
		return;
	}
	const Scrap::PiecePtr Floor = Rules.Find(Aimed.Floor);
	CutNotes += FString::Printf(TEXT("%s{\"support\":\"%s\",\"shots\":%d,\"down\":%s,\"floor_stands\":%s}"), CutNotes.IsEmpty() ? TEXT("") : TEXT(","),
		*ScrapShapes::Words(Aimed.Support), Shots, bUp ? TEXT("false") : TEXT("true"), Floor && Floor->bStands ? TEXT("true") : TEXT("false"));
	Shots = 0;
	++CutIndex;
	if (CutIndex >= Cuts.size() || Cuts[CutIndex].Floor != Aimed.Floor)
	{
		Next(EStep::Rest);
	}
}

void FScrapDemolition::WatchFloors(const AScrapBuilding& Building)
{
	for (FFloorFall& Each : Floors)
	{
		const Scrap::PiecePtr Floor = Building.GetRules().Find(Each.Floor);
		if (Each.At < 0.0 && !(Floor && Floor->bStands))
		{
			Each.At = Total;
		}
		if (Each.At < 0.0 || !Each.Note.IsEmpty() || Total - Each.At < LeansAfter)
		{
			continue;
		}
		const FString Name = ScrapShapes::Words(Each.Floor);
		// To nine places: check-nudge.mjs looks for a shift of a few thousandths of a millimetre.
		const Scrap::Vec Soon = Floor ? Floor->Place.Origin : Scrap::Vec{};
		const Scrap::Vec Up = Floor ? Floor->Place.AxisY : Scrap::Vec{ 0.0, 1.0, 0.0 };
		const double Lean = FMath::RadiansToDegrees(FMath::Acos(FMath::Clamp(Up.Y, -1.0, 1.0)));
		const TCHAR* Side = Lean < LeastLean ? TEXT("flat")
			: FMath::Abs(Up.X) > FMath::Abs(Up.Z) ? (Up.X > 0.0 ? TEXT("right") : TEXT("left"))
			: (Up.Z > 0.0 ? TEXT("front") : TEXT("back"));
		// What fell with it, at the same moment.
		double At = 0.0;
		for (const FScrapFallen& Fell : Building.GetFallen())
		{
			At = Fell.Name == Name ? Fell.At : At;
		}
		FString Together;
		for (const FScrapFallen& Fell : Building.GetFallen())
		{
			if (FMath::Abs(Fell.At - At) < 0.001)
			{
				Together += (Together.IsEmpty() ? TEXT("\"") : TEXT(",\"")) + Fell.Name + TEXT("\"");
			}
		}
		Each.Note = FString::Printf(TEXT("\"floor\":\"%s\",\"at_s\":%.2f,\"fell\":[%s],\"leans\":\"%s\",\"lean_deg\":%.1f,\"soon_at_m\":[%.9f,%.9f,%.9f]"),
			*Name, Each.At, *Together, Side, Lean, Soon.X, Soon.Y, Soon.Z);
		Picture(Name + TEXT("-falls"));
	}
}

void FScrapDemolition::WatchRest(const AScrapBuilding& Building)
{
	bool bRests = InStep >= LeastFall && Building.GetRules().CountMoving() == 0;
	for (const FFloorFall& Each : Floors)
	{
		bRests &= Each.At < 0.0 || !Each.Note.IsEmpty();
	}
	if (!bRests)
	{
		if (InStep >= LongestFall)
		{
			Stop(TEXT("it did not come to rest"));
		}
		return;
	}
	for (FFloorFall& Each : Floors)
	{
		if (Each.At >= 0.0 && Each.Rest < 0.0)
		{
			Each.Rest = SinceShot;
			Each.TimedOut = Building.GetTimedOut() - TimedOutBefore;
			Picture(ScrapShapes::Words(Each.Floor) + TEXT("-rests"));
		}
	}
	TimedOutBefore = Building.GetTimedOut();
	Next(CutIndex < Cuts.size() ? EStep::Cut : EStep::Look);
}

FString FScrapDemolition::Describe(const FString& Machine) const
{
	FString Falls;
	for (const FFloorFall& Each : Floors)
	{
		if (!Each.Note.IsEmpty())
		{
			Falls += FString::Printf(TEXT("%s{%s,\"rests\":%s,\"rest_s\":%.2f,\"timed_out\":%d}"), Falls.IsEmpty() ? TEXT("") : TEXT(","),
				*Each.Note, Each.Rest >= 0.0 ? TEXT("true") : TEXT("false"), Each.Rest, Each.TimedOut);
		}
	}
	return FString::Printf(
		TEXT("{\"scenario\":\"%s\",\"failed\":\"%s\",\"total_s\":%.2f,\"cuts\":[%s],\"falls\":[%s],\"lowest_m\":%.3f,\"most_loose\":%d%s,\"frames\":%s,\"falling_frames\":%s,%s,\"finished\":%s}\n"),
		bControl ? TEXT("ground-gone") : TEXT("demolition"), *Failed, Total, *CutNotes, *Falls, Deepest >= UE_BIG_NUMBER ? 0.25 : Deepest / 100.0, MostLoose, *EndNotes, *DescribeFrames(AllFrames), *DescribeFrames(FallFrames), *Machine,
		Failed.IsEmpty() ? TEXT("true") : TEXT("false"));
}
