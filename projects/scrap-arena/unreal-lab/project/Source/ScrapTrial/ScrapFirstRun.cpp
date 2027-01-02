#include "ScrapFirstRun.h"

#include "Engine/DirectionalLight.h"
#include "Engine/World.h"
#include "EngineUtils.h"
#include "ScrapDebris.h"
#include "ScrapFirstScene.h"
#include "ScrapGameMode.h"
#include "ScrapRound.h"
#include "ScrapShapes.h"
#include "ScrapShots.h"
#include "ScrapTank.h"
#include "ScrapVehicle.h"
#include "UnrealClient.h"

namespace
{
	const TCHAR* const StepNames[] = { TEXT("start"), TEXT("seat"), TEXT("too_near"), TEXT("approach"), TEXT("core"), TEXT("failed"), TEXT("again"), TEXT("cut"), TEXT("collect"), TEXT("done"), TEXT("over") };
	// Seconds: no step should need as much.
	constexpr double LongestStep = 75.0;
	// From the middle of the tank, in cm: rules-test/first-scene.cpp fires from here as well.
	constexpr double FireFrom = 1800.0;
	constexpr double NearEnough = 100.0;
	constexpr double NoticeOver = Scrap::FirstScene::NoticeSeconds;
	// Until the vehicle stands still on its wheels.
	constexpr double SettleSeconds = 1.0;

	// The ways to a turret that cannot be taken head on, in the tank's own metres: ahead of it, and
	// to the side where the turret lies. The first is backwards. Beside the tank there is a hand's width.
	struct FWay
	{
		double Ahead;
		double Aside;
		double Longest;
	};
	constexpr FWay Ways[] = { { 0.0, 0.0, 12.0 }, { 0.0, 0.0, 3.0 }, { 5.0, 3.8, 10.0 }, { -4.0, 3.8, 10.0 }, { -10.0, 0.0, 10.0 }, { -4.0, -3.8, 10.0 }, { 5.0, -3.8, 10.0 } };
}

FScrapFirstRun::FScrapFirstRun(const FString& InPicture)
	: PicturePath(InPicture)
{
}

void FScrapFirstRun::Next(EStep To)
{
	Now = To;
	InStep = 0.0;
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

void FScrapFirstRun::DriveToTurret(const AScrapGameMode& Mode, const AScrapDebris& Turret, double Seconds, double& Throttle, double& Steer)
{
	const AScrapVehicle& Vehicle = *Mode.GetVehicle();
	const FTransform Tank = Mode.GetTank()->GetActorTransform();
	const FVector Middle = Vehicle.GetMiddle();
	const FVector Lies = Turret.Nearest(Middle);
	if (FVector::Dist2D(Lies, Middle) / 100.0 < Nearest)
	{
		Nearest = FVector::Dist2D(Lies, Middle) / 100.0;
		NearestUp = (Lies.Z - Middle.Z) / 100.0;
	}
	OnWay += Seconds;
	const auto Place = [&] { return Tank.TransformPosition(FVector(Ways[WayNow].Ahead, Ways[WayNow].Aside * Side, 0.0) * 100.0); };
	if (WayNow + 1 < static_cast<int32>(UE_ARRAY_COUNT(Ways)) && (OnWay > Ways[WayNow].Longest || (WayNow > 1 && FVector::Dist2D(Middle, Place()) < 150.0)))
	{
		Side = WayNow == 0 && Tank.InverseTransformPosition(Turret.GetComponentsBoundingBox().GetCenter()).Y < 0.0 ? -1.0 : Side;
		++WayNow;
		OnWay = 0.0;
	}
	if (WayNow == 1)
	{
		Throttle = -1.0;
		return;
	}
	const double Speed = Vehicle.GetSpeed();
	FScrapRound::DriveTo(Vehicle.MeasuredPose(), Speed, WayNow == 0 ? Lies : Place(), 4.0, Throttle, Steer);
	// It would crawl over the last metre.
	Throttle = Speed < 1.0 ? 0.6 : Throttle;
}

bool FScrapFirstRun::Step(AScrapGameMode& Mode, double Seconds)
{
	using EPhase = Scrap::FirstScene::Step;
	AScrapVehicle& Vehicle = *Mode.GetVehicle();
	const AScrapTank& Tank = *Mode.GetTank();
	const FScrapFirstScene& Scene = *Mode.GetFirstScene();
	const double Before = InStep;
	InStep += Seconds;
	Total += Seconds;
	// True in the one frame in which the step has lasted this long, whatever the frames' length.
	const auto At = [&](double Moment) { return InStep >= Moment && Before < Moment; };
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
		if (At(SettleSeconds))
		{
			NoteStart(Mode, TEXT("start"));
			Picture(TEXT("start"));
			SeenPoint = Vehicle.GetCrosshairPoint();
			Vehicle.ChangeView();
			Next(EStep::Seat);
		}
		break;
	case EStep::Seat:
		// The gun turns there, so that the picture shows it on the aim.
		Aim = SeenPoint;
		if (At(1.0))
		{
			const Scrap::Vec& Top = Vehicle.GetSeat().Top;
			const FVector Eye = Vehicle.GetEye() - Pose.GetLocation();
			const FVector Axis = FRotator(0.0, Pose.Rotator().Yaw, 0.0).RotateVector(ScrapShapes::ToUnreal(Top));
			// The view looks ahead here, so the player's left is the machine's.
			const double Left = -FVector::DotProduct(Eye - Axis, Pose.GetRotation().GetRightVector());
			Notes += FString::Printf(TEXT(",\"seat\":{\"in\":%s,\"moved_m\":%.3f,\"over_top_m\":%.3f,\"aside_m\":%.3f"), Vehicle.IsInSeat() ? TEXT("true") : TEXT("false"),
				FVector::Dist(Vehicle.GetCrosshairPoint(), SeenPoint) / 100.0, (Eye.Z - Axis.Z) / 100.0, Left / 100.0);
			Picture(TEXT("seat"));
		}
		// After the picture is taken.
		if (At(1.5))
		{
			SeenPoint = Vehicle.GetCrosshairPoint();
			Vehicle.ChangeView();
		}
		if (At(2.0))
		{
			Notes += FString::Printf(TEXT(",\"out\":%s,\"back_moved_m\":%.3f}"), Vehicle.IsInSeat() ? TEXT("false") : TEXT("true"), FVector::Dist(Vehicle.GetCrosshairPoint(), SeenPoint) / 100.0);
			ShotsBefore = Mode.GetShots()->GetFired();
			Next(EStep::TooNear);
		}
		break;
	case EStep::TooNear:
		Aim = Pose.TransformPosition(FVector(700.0, 0.0, 0.0));
		bFire = true;
		if (At(1.0))
		{
			Picture(TEXT("too-near"));
		}
		if (At(1.5))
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
				Next(Again == 0 ? EStep::Core : EStep::Cut);
			}
		}
		break;
	}
	case EStep::Cut:
		bFire = Tank.FindCube("turret_ring", Middle, Aim);
		if (At(1.0))
		{
			Picture(TEXT("firing"));
		}
		// As the second shell leaves, while its flash lasts.
		if (Shots == 2 && !bFlashSeen)
		{
			bFlashSeen = true;
			Picture(TEXT("flash"));
		}
		if (Scene.Rules.GetStep() != EPhase::Cut)
		{
			Ended(TEXT("cut"));
			Next(Scene.Rules.GetStep() == EPhase::Collect ? EStep::Collect : EStep::Over);
		}
		break;
	case EStep::Collect:
		// What flies from the ring, and then the dust of the fall.
		if (At(0.1))
		{
			Picture(TEXT("coming-off"));
		}
		if (At(1.1))
		{
			Picture(TEXT("landed"));
		}
		if (At(1.5))
		{
			Picture(TEXT("turret-off"));
		}
		if (const AScrapDebris* Turret = Scene.GetTurret())
		{
			// It falls first.
			if (InStep > 2.0)
			{
				DriveToTurret(Mode, *Turret, Seconds, Throttle, Steer);
			}
		}
		if (Scene.Rules.GetStep() == EPhase::Done)
		{
			Notes += FString::Printf(TEXT(",\"collected\":{\"step\":\"done\",\"away_m\":%.3f,\"took_s\":%.2f,\"way\":%d,\"enter_at_once\":%s}"), Scene.GetCollectedFrom(), InStep, WayNow, Mode.PlayAgain() ? TEXT("true") : TEXT("false"));
			Next(EStep::Done);
		}
		break;
	case EStep::Done:
		Throttle = Brake;
		if (At(1.0))
		{
			Picture(TEXT("recovered"));
		}
		if (MayRestartAt < 0.0 && Scene.Rules.CanRestart())
		{
			MayRestartAt = InStep;
		}
		if (At(NoticeOver + 0.5))
		{
			Picture(TEXT("done"));
		}
		if (At(NoticeOver + 1.0))
		{
			Notes += FString::Printf(TEXT(",\"done\":{\"after_s\":%.3f,\"enter\":%s}"), MayRestartAt, Mode.PlayAgain() ? TEXT("true") : TEXT("false"));
			Next(EStep::Again);
		}
		break;
	case EStep::Again:
		if (At(SettleSeconds))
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
		if (At(1.5))
		{
			Picture(TEXT("failed"));
		}
		if (At(2.0))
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
		Notes += FString::Printf(TEXT(",\"stands\":[%.2f,%.2f,%.1f],\"turret_nearest_m\":%.2f,\"turret_up_m\":%.2f"), Pose.GetLocation().X / 100.0, Pose.GetLocation().Y / 100.0, Pose.Rotator().Yaw, Nearest, NearestUp);
		Next(EStep::Over);
	}
	Vehicle.Order(Throttle, Steer, Aim, bFire);
	return false;
}

FString FScrapFirstRun::Describe(const AScrapGameMode& Mode, const FString& Way, const FString& Machine) const
{
	const FScrapFirstScene& Scene = *Mode.GetFirstScene();
	// Where it really points, and not where it was told to.
	const TActorIterator<ADirectionalLight> Light(Mode.GetWorld());
	const FRotator Sun = Light ? Light->GetActorRotation() : FRotator::ZeroRotator;
	return FString::Printf(TEXT("{\"scenario\":\"first-scene\",\"drive\":\"%s\",\"failed\":\"%s\",\"total_s\":%.2f,\"sun\":[%.1f,%.1f]%s,\"events\":%s,%s,%s,\"finished\":%s}\n"),
		*Way, *Stopped, Total, Sun.Pitch, Sun.Yaw, *Notes, *Scene.DescribeEvents(), *Scene.DescribeTimes(), *Machine, Stopped.IsEmpty() ? TEXT("true") : TEXT("false"));
}
