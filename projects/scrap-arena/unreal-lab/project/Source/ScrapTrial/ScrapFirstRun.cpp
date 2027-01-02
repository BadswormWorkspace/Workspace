#include "ScrapFirstRun.h"

#include "Engine/World.h"
#include "EngineUtils.h"
#include "ScrapDebris.h"
#include "ScrapFirstScene.h"
#include "ScrapGameMode.h"
#include "ScrapRound.h"
#include "ScrapShots.h"
#include "ScrapTank.h"
#include "ScrapVehicle.h"
#include "UnrealClient.h"

namespace
{
	const TCHAR* const StepNames[] = { TEXT("start"), TEXT("too_near"), TEXT("approach"), TEXT("cut"), TEXT("collect"), TEXT("done"), TEXT("again"), TEXT("core"), TEXT("failed"), TEXT("over") };
	// Seconds: no step should need as much.
	constexpr double LongestStep = 60.0;
	// From the middle of the tank, in cm: rules-test/first-scene.cpp fires from here as well.
	constexpr double FireFrom = 1800.0;
	constexpr double NearEnough = 100.0;
	// Until the vehicle stands still on its wheels.
	constexpr int32 SettleFrames = 60;
}

FScrapFirstRun::FScrapFirstRun(const FString& InPicture)
	: PicturePath(InPicture)
{
}

void FScrapFirstRun::Next(EStep To)
{
	Now = To;
	InStep = 0.0;
	Frames = 0;
}

void FScrapFirstRun::Picture(const TCHAR* Name) const
{
	if (!PicturePath.IsEmpty())
	{
		FScreenshotRequest::RequestScreenshot(PicturePath.Replace(TEXT(".png"), *FString::Printf(TEXT("-%s.png"), Name)), true, false);
	}
}

void FScrapFirstRun::NoteStart(const AScrapGameMode& Mode, const TCHAR* Name)
{
	const Scrap::FirstScene::Scene& Rules = Mode.GetFirstScene()->Rules;
	std::size_t Cubes = 0;
	for (const Scrap::PartPtr& One : Mode.GetTank()->GetMachine()->GetParts())
	{
		Cubes += One->Cubes.size();
	}
	int32 Loose = 0;
	for (TActorIterator<AScrapDebris> Each(Mode.GetWorld()); Each; ++Each)
	{
		++Loose;
	}
	Notes += FString::Printf(TEXT(",\"%s\":{\"step\":\"%s\",\"why\":\"%s\",\"tank_cubes\":%d,\"loose\":%d,\"from_start_m\":%.3f}"), Name,
		FScrapFirstScene::NameOf(Rules.GetStep()), FScrapFirstScene::NameOf(Rules.WhyFailed()), static_cast<int32>(Cubes), Loose,
		FVector::Dist2D(Mode.GetVehicle()->MeasuredPose().GetLocation(), Start) / 100.0);
}

bool FScrapFirstRun::Step(AScrapGameMode& Mode, double Seconds)
{
	using EPhase = Scrap::FirstScene::Step;
	AScrapVehicle& Vehicle = *Mode.GetVehicle();
	const AScrapTank& Tank = *Mode.GetTank();
	const FScrapFirstScene& Scene = *Mode.GetFirstScene();
	InStep += Seconds;
	Total += Seconds;
	++Frames;
	const FTransform Pose = Vehicle.MeasuredPose();
	const double Speed = Vehicle.GetSpeed();
	const FVector Middle = Vehicle.GetMiddle();
	const int32 Shots = Mode.GetShots()->GetFired() - ShotsBefore;
	const double Brake = Speed > 0.5 ? -1.0 : 0.0;
	double Throttle = 0.0;
	double Steer = 0.0;
	bool bFire = false;
	FVector Aim = Tank.GetActorLocation() + FVector(0.0, 0.0, 150.0);
	if (Total <= Seconds)
	{
		Start = Pose.GetLocation();
	}
	const auto Ended = [&](const TCHAR* Name)
	{
		Notes += FString::Printf(TEXT(",\"%s\":{\"step\":\"%s\",\"why\":\"%s\",\"shells\":%d,\"took_s\":%.2f}"), Name,
			FScrapFirstScene::NameOf(Scene.Rules.GetStep()), FScrapFirstScene::NameOf(Scene.Rules.WhyFailed()), Shots, InStep);
	};

	switch (Now)
	{
	case EStep::Start:
		if (Frames == SettleFrames)
		{
			NoteStart(Mode, TEXT("start"));
			Picture(TEXT("start"));
			ShotsBefore = Mode.GetShots()->GetFired();
			Next(EStep::TooNear);
		}
		break;
	case EStep::TooNear:
		Aim = Pose.TransformPosition(FVector(700.0, 0.0, 0.0));
		bFire = true;
		if (Frames == 60)
		{
			Picture(TEXT("too-near"));
		}
		if (Frames == 90)
		{
			Notes += FString::Printf(TEXT(",\"too_near\":{\"reach\":\"%s\",\"shots\":%d}"), FScrapFirstScene::NameOf(Vehicle.GetReach()), Shots);
			Next(EStep::Approach);
		}
		break;
	case EStep::Approach:
	{
		const FVector Spot = Tank.GetActorLocation() + (Middle - Tank.GetActorLocation()).GetSafeNormal2D() * FireFrom;
		if (FVector::Dist2D(Middle, Tank.GetActorLocation()) > FireFrom + NearEnough)
		{
			FScrapRound::DriveTo(Pose, Speed, Spot, 10.0, Throttle, Steer);
			// The last metre too, which DriveTo would crawl to.
			Throttle = Speed < 1.0 ? 0.6 : Throttle;
		}
		else
		{
			Throttle = Brake;
			if (Speed < 0.5)
			{
				ShotsBefore = Mode.GetShots()->GetFired();
				Next(Again == 0 ? EStep::Cut : EStep::Core);
			}
		}
		break;
	}
	case EStep::Cut:
		bFire = Tank.FindCube("turret_ring", Middle, Aim);
		if (Frames == 60)
		{
			Picture(TEXT("firing"));
		}
		if (Scene.Rules.GetStep() != EPhase::Cut)
		{
			Ended(TEXT("cut"));
			Next(Scene.Rules.GetStep() == EPhase::Collect ? EStep::Collect : EStep::Over);
		}
		break;
	case EStep::Collect:
		if (Frames == 90)
		{
			Picture(TEXT("turret-off"));
		}
		if (const AScrapDebris* Turret = Scene.GetTurret())
		{
			// It falls first.
			if (InStep > 2.0)
			{
				FScrapRound::DriveTo(Pose, Speed, Turret->Nearest(Middle), 4.0, Throttle, Steer);
				Throttle = Speed < 1.0 ? 0.6 : Throttle;
			}
		}
		if (Scene.Rules.GetStep() == EPhase::Done)
		{
			Notes += FString::Printf(TEXT(",\"collected\":{\"step\":\"done\",\"away_m\":%.3f,\"took_s\":%.2f,\"enter_at_once\":%s}"), Scene.GetCollectedFrom(), InStep, Mode.PlayAgain() ? TEXT("true") : TEXT("false"));
			Next(EStep::Done);
		}
		break;
	case EStep::Done:
		Throttle = Brake;
		if (Frames == 60)
		{
			Picture(TEXT("recovered"));
		}
		if (Frames < 200 && Scene.Rules.CanRestart())
		{
			Notes += FString::Printf(TEXT(",\"done\":{\"after_s\":%.3f,\"enter\":"), InStep);
			Frames = 200;
		}
		if (Frames == 230)
		{
			Picture(TEXT("done"));
		}
		if (Frames == 260)
		{
			Notes += Mode.PlayAgain() ? TEXT("true}") : TEXT("false}");
			Next(EStep::Again);
		}
		break;
	case EStep::Again:
		if (Frames == SettleFrames)
		{
			++Again;
			NoteStart(Mode, Again == 1 ? TEXT("again_1") : TEXT("again_2"));
			Picture(Again == 1 ? TEXT("again-1") : TEXT("again-2"));
			Next(Again == 1 ? EStep::Approach : EStep::Over);
		}
		break;
	case EStep::Core:
		bFire = Tank.FindCube("core", Middle, Aim);
		if (Scene.Rules.GetStep() != EPhase::Cut)
		{
			Ended(TEXT("core"));
			Next(EStep::Failed);
		}
		break;
	case EStep::Failed:
		if (Frames == 90)
		{
			Picture(TEXT("failed"));
		}
		if (Frames == 120)
		{
			Notes += FString::Printf(TEXT(",\"failed_enter\":%s"), Mode.PlayAgain() ? TEXT("true") : TEXT("false"));
			Next(EStep::Again);
		}
		break;
	case EStep::Over:
		return true;
	}
	if (InStep > LongestStep)
	{
		Stopped = StepNames[static_cast<int32>(Now)];
		Picture(TEXT("stopped"));
		Notes += FString::Printf(TEXT(",\"stands\":[%.2f,%.2f,%.1f]"), Pose.GetLocation().X / 100.0, Pose.GetLocation().Y / 100.0, Pose.Rotator().Yaw);
		Next(EStep::Over);
	}
	Vehicle.Order(Throttle, Steer, Aim, bFire);
	return false;
}

FString FScrapFirstRun::Describe(const AScrapGameMode& Mode, const FString& Way, const FString& Machine) const
{
	const FScrapFirstScene& Scene = *Mode.GetFirstScene();
	return FString::Printf(TEXT("{\"scenario\":\"first-scene\",\"drive\":\"%s\",\"failed\":\"%s\",\"total_s\":%.2f%s,\"events\":%s,%s,%s,\"finished\":%s}\n"),
		*Way, *Stopped, Total, *Notes, *Scene.DescribeEvents(), *Scene.DescribeTimes(), *Machine, Stopped.IsEmpty() ? TEXT("true") : TEXT("false"));
}
