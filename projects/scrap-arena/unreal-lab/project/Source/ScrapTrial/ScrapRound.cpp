#include "ScrapRound.h"

#include "Engine/World.h"
#include "EngineUtils.h"
#include "ScrapDebris.h"
#include "ScrapGameMode.h"
#include "ScrapShapes.h"
#include "ScrapShots.h"
#include "ScrapTank.h"
#include "ScrapVehicle.h"
#include "UnrealClient.h"

#include <algorithm>

namespace
{
	const TCHAR* const StepNames[] = { TEXT("approach"), TEXT("cut"), TEXT("fall"), TEXT("collect"), TEXT("back_off"), TEXT("return"), TEXT("workshop"), TEXT("kill"), TEXT("look"), TEXT("over") };
	// Seconds: no step should need as much.
	constexpr double LongestStep = 90.0;
	constexpr double FireFrom = 2500.0;
	constexpr double FromAside = 1800.0;
	constexpr int32 ShotsWasted = 5;
	constexpr double AtRest = 5.0; // cm/s

	AScrapDebris* FindPiece(const UWorld* World, const std::string& Type)
	{
		for (TActorIterator<AScrapDebris> Each(World); Each; ++Each)
		{
			const std::vector<std::string>& Parts = Each->GetOffer().Parts;
			if (std::find(Parts.begin(), Parts.end(), Type) != Parts.end())
			{
				return *Each;
			}
		}
		return nullptr;
	}

	FString Listed(const std::vector<std::string>& Types)
	{
		FString All;
		for (const std::string& Type : Types)
		{
			All += (All.IsEmpty() ? TEXT("\"") : TEXT(",\"")) + ScrapShapes::Words(Type) + TEXT("\"");
		}
		return TEXT("[") + All + TEXT("]");
	}
}

FScrapRound::FScrapRound(const FString& InPicture)
	: PicturePath(InPicture)
{
}

void FScrapRound::Next(EStep To)
{
	Notes += FString::Printf(TEXT(",\"%s_s\":%.2f"), StepNames[static_cast<int32>(Now)], InStep);
	Now = To;
	InStep = 0.0;
	Frames = 0;
	StillFor = 0.0;
}

void FScrapRound::NoteShots(const AScrapGameMode& Mode, const TCHAR* Name)
{
	const AScrapShots& Shots = *Mode.GetShots();
	Notes += FString::Printf(TEXT(",\"%s_shots\":{\"fired\":%d,\"on_tank\":%d,\"on_pieces\":%d}"), Name, Shots.GetFired(), Shots.GetStruck(), Shots.GetStopped());
}

void FScrapRound::Picture(const TCHAR* Name) const
{
	if (!PicturePath.IsEmpty())
	{
		FScreenshotRequest::RequestScreenshot(PicturePath.Replace(TEXT(".png"), *FString::Printf(TEXT("-%s.png"), Name)), true, false);
	}
}

void FScrapRound::DriveTo(const FTransform& Pose, double Speed, const FVector& Place, double Fastest, double& Throttle, double& Steer)
{
	const FVector Off = Pose.InverseTransformPosition(Place);
	Steer = FMath::Clamp(FMath::Atan2(-Off.Y, Off.X) * 2.0, -1.0, 1.0);
	const double Wanted = FMath::Min(Fastest, Off.Size2D() / 100.0);
	Throttle = Speed < Wanted ? 0.6 : Speed > Wanted + 1.0 ? -0.5 : 0.0;
}

bool FScrapRound::Step(AScrapGameMode& Mode, double Seconds)
{
	AScrapVehicle& Vehicle = *Mode.GetVehicle();
	AScrapTank& Tank = *Mode.GetTank();
	InStep += Seconds;
	Total += Seconds;
	++Frames;
	Pose = Vehicle.MeasuredPose();
	Speed = Vehicle.GetSpeed();
	for (TActorIterator<AScrapDebris> Each(Mode.GetWorld()); Each; ++Each)
	{
		Deepest = FMath::Min(Deepest, Each->Lowest());
	}
	const FVector Middle = Vehicle.GetMiddle();
	const double Brake = Speed > 0.5 ? -1.0 : 0.0;
	double Throttle = 0.0;
	double Steer = 0.0;
	bool bFire = false;
	FVector Aim = Tank.GetActorLocation() + FVector(0.0, 0.0, 150.0);

	switch (Now)
	{
	case EStep::Approach:
		if (FVector::Dist2D(Middle, Tank.GetActorLocation()) > FireFrom)
		{
			DriveTo(Pose, Speed, Tank.GetActorLocation(), 10.0, Throttle, Steer);
		}
		else
		{
			Throttle = Brake;
			if (Speed < 0.5)
			{
				Next(EStep::Cut);
			}
		}
		break;
	case EStep::Cut:
		bFire = Tank.FindCube("turret_ring", Middle, Aim);
		if (Frames == 180)
		{
			Picture(TEXT("firing"));
		}
		if (FindPiece(Mode.GetWorld(), "heavy_cannon"))
		{
			NoteShots(Mode, TEXT("cut"));
			Picture(TEXT("cut"));
			Next(EStep::Fall);
		}
		break;
	case EStep::Fall:
		if (const AScrapDebris* Piece = FindPiece(Mode.GetWorld(), "heavy_cannon"))
		{
			StillFor = Piece->GetVelocity().Size() < AtRest ? StillFor + Seconds : 0.0;
			if (StillFor > 0.5)
			{
				Notes += FString::Printf(TEXT(",\"fell\":%s,\"rests_at_m\":%.3f"), *Listed(Piece->GetOffer().Parts), Piece->Lowest() / 100.0);
				Picture(TEXT("fallen"));
				Next(EStep::Collect);
			}
		}
		break;
	case EStep::Collect:
		if (const AScrapDebris* Piece = FindPiece(Mode.GetWorld(), "heavy_cannon"))
		{
			DriveTo(Pose, Speed, Piece->Nearest(Middle), 4.0, Throttle, Steer);
			Throttle = Speed < 1.0 ? 0.6 : Throttle;
		}
		else
		{
			Picture(TEXT("collected"));
			Notes += FString::Printf(TEXT(",\"cannons\":%d,\"scrap\":%d"), Mode.GetStock().CountOf("heavy_cannon"), Mode.GetStock().Scrap);
			Next(EStep::BackOff);
		}
		break;
	case EStep::BackOff:
		Throttle = -1.0;
		if (InStep > 4.0)
		{
			Next(EStep::Return);
		}
		break;
	case EStep::Return:
		if (FVector::Dist2D(Middle, AScrapGameMode::GaragePlace()) > 400.0)
		{
			DriveTo(Pose, Speed, AScrapGameMode::GaragePlace(), 8.0, Throttle, Steer);
		}
		else
		{
			Throttle = Brake;
			if (Mode.CanOpenGarage())
			{
				Next(EStep::Workshop);
			}
		}
		break;
	case EStep::Workshop:
	{
		const auto Figures = [&Vehicle]
		{
			const Scrap::Motion& Has = Vehicle.GetDriving()->Machine.GetMotion();
			return FString::Printf(TEXT("{\"kg\":%.2f,\"top_mps\":%.3f}"), Has.Mass, Has.TopSpeed * Has.Mobility);
		};
		if (Frames == 1)
		{
			Notes += TEXT(",\"before\":") + Figures();
			Mode.ToggleGarage();
		}
		else if (Frames == 30)
		{
			Picture(TEXT("workshop"));
		}
		else if (Frames == 60)
		{
			const bool bMounted = Mode.MountChoice(0);
			Notes += FString::Printf(TEXT(",\"mounted\":%s,\"after\":%s,\"guns\":%d,\"cannons_left\":%d"), bMounted ? TEXT("true") : TEXT("false"), *Figures(),
				Mode.GetStock().CountOf("vehicle_gun"), Mode.GetStock().CountOf("heavy_cannon"));
		}
		else if (Frames == 90)
		{
			Picture(TEXT("mounted"));
		}
		else if (Frames == 120)
		{
			Mode.ToggleGarage();
			StoppedBefore = Mode.GetShots()->GetStopped();
			Next(EStep::Kill);
		}
		break;
	}
	case EStep::Kill:
		bFire = Tank.FindCube("core", Middle, Aim);
		// A loose piece can slide into the hole and stop every shot: then from another side.
		if (Mode.GetShots()->GetStopped() - StoppedBefore >= ShotsWasted)
		{
			StoppedBefore = Mode.GetShots()->GetStopped();
			++Sides;
		}
		if (Sides > 0)
		{
			const FVector Spot = Tank.GetActorLocation() + Tank.GetActorRotation().RotateVector(FRotator(0.0, 90.0 * Sides, 0.0).Vector()) * FromAside;
			if (FVector::Dist2D(Middle, Spot) > 300.0)
			{
				DriveTo(Pose, Speed, Spot, 8.0, Throttle, Steer);
				StoppedBefore = Mode.GetShots()->GetStopped();
			}
			else
			{
				Throttle = Brake;
			}
		}
		if (!Tank.GetMachine()->IsAlive())
		{
			int32 WreckScrap = 0;
			std::vector<std::string> Parts;
			for (TActorIterator<AScrapDebris> Each(Mode.GetWorld()); Each; ++Each)
			{
				const Scrap::Yield& Gives = Each->GetOffer();
				WreckScrap += Gives.Scrap;
				Parts.insert(Parts.end(), Gives.Parts.begin(), Gives.Parts.end());
			}
			NoteShots(Mode, TEXT("kill"));
			Notes += FString::Printf(TEXT(",\"changed_side\":%d"), Sides);
			Notes += FString::Printf(TEXT(",\"wreck\":{\"parts\":%s,\"scrap\":%d}"), *Listed(Parts), WreckScrap);
			Next(EStep::Look);
		}
		break;
	case EStep::Look:
		if (Frames == 60)
		{
			Picture(TEXT("wreck"));
		}
		if (InStep > 6.0)
		{
			Next(EStep::Over);
		}
		break;
	case EStep::Over:
		return true;
	}
	if (InStep > LongestStep)
	{
		Failed = StepNames[static_cast<int32>(Now)];
		Picture(TEXT("failed"));
		NoteShots(Mode, TEXT("last"));
		Notes += FString::Printf(TEXT(",\"stands\":[%.2f,%.2f,%.1f]"), Pose.GetLocation().X / 100.0, Pose.GetLocation().Y / 100.0, Pose.Rotator().Yaw);
		Next(EStep::Over);
	}
	Vehicle.Order(Throttle, Steer, Aim, bFire);
	return false;
}

FString FScrapRound::Describe(const FString& Way) const
{
	return FString::Printf(TEXT("{\"scenario\":\"round\",\"drive\":\"%s\",\"failed\":\"%s\",\"total_s\":%.2f,\"deepest_m\":%.3f%s,\"finished\":%s}\n"),
		*Way, *Failed, Total, Deepest / 100.0, *Notes, Failed.IsEmpty() ? TEXT("true") : TEXT("false"));
}
