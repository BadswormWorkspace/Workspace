#include "ScrapMachineScene.h"

#include "AssetCompilingManager.h"
#include "Camera/CameraActor.h"
#include "Camera/CameraComponent.h"
#include "Components/InstancedStaticMeshComponent.h"
#include "Engine/World.h"
#include "EngineUtils.h"
#include "GameFramework/PlayerController.h"
#include "HAL/PlatformTime.h"
#include "Rules/GameData.h"
#include "ScrapDebris.h"
#include "ScrapGameMode.h"
#include "ScrapModels.h"
#include "ScrapShots.h"
#include "ScrapTank.h"
#include "ScrapVehicle.h"
#include "UnrealClient.h"

namespace
{
	namespace Plan = Scrap::TwoMachines;

	// Seconds.
	constexpr double BothStandFor = 3.0;
	// The image settles after the camera jumps, and a picture takes a moment.
	constexpr double EachLookFor = 0.7;
	constexpr double AfterEachPicture = 0.1;
	constexpr double StillAfter = 0.5;
	constexpr double LongestTurretFall = 20.0;
	constexpr double StillBelow = 5.0; // cm/s
	constexpr int32 SteeredFrame = 180;
	constexpr int32 FallingFrame = 20;

	FString CellInJson(const Scrap::Cell& Cell)
	{
		return FString::Printf(TEXT("[%d,%d,%d]"), Cell.X, Cell.Y, Cell.Z);
	}

	/** The parts of a machine with the cubes that stand, their boxes and what is drawn of them. */
	FString DescribePartsOf(const Scrap::Robot& Machine, const FScrapDrawing& Drawing, bool bWheelsOnly)
	{
		FString All;
		for (const Scrap::PartPtr& One : Machine.GetParts())
		{
			const UInstancedStaticMeshComponent* Boxes = Drawing.Find(One.get());
			if (!Boxes || (bWheelsOnly && One->Type.WheelRadius <= 0.0))
			{
				continue;
			}
			FString Cubes;
			for (const Scrap::Cube& Cube : One->Cubes)
			{
				Cubes += FString::Printf(TEXT("%s\"%d_%d_%d\""), Cubes.IsEmpty() ? TEXT("") : TEXT(","), Cube.Offset.X, Cube.Offset.Y, Cube.Offset.Z);
			}
			All += FString::Printf(TEXT("%s{\"part\":\"%s\",\"from\":%s,\"facing\":%s,\"cubes\":[%s],%s}"), All.IsEmpty() ? TEXT("") : TEXT(","),
				*ScrapShapes::Words(One->Type.Id), *CellInJson(One->From.At), *CellInJson(One->Facing), *Cubes, *ScrapModels::DescribePlaces(*Boxes));
		}
		return All;
	}

	FString DescribeMachines(const AScrapGameMode& Mode)
	{
		const AScrapTank& Tank = *Mode.GetTank();
		const AScrapVehicle& Vehicle = *Mode.GetVehicle();
		return FString::Printf(TEXT("{\"tank\":{\"pose\":%s,\"parts\":[%s]},\"vehicle\":{\"pose\":%s,\"parts\":[%s]}}"),
			*ScrapModels::Place(Tank.GetActorTransform()), *DescribePartsOf(*Tank.GetMachine(), Tank.GetDrawing(), false),
			*ScrapModels::Place(Vehicle.GetDrawnPose()), *DescribePartsOf(Vehicle.GetDriving()->Machine, Vehicle.GetDrawing(), false));
	}
}

FScrapMachineScene::FScrapMachineScene(const FString& InPicture)
	: PicturePath(InPicture)
{
}

FTransform FScrapMachineScene::TankStart()
{
	return FTransform(ScrapShapes::Heading(Plan::TankYaw), ScrapShapes::ToUnreal(Plan::TankPlace));
}

FTransform FScrapMachineScene::VehicleStart()
{
	return FTransform(ScrapShapes::Heading(Plan::VehicleYaw), ScrapShapes::ToUnreal(Plan::VehiclePlace));
}

void FScrapMachineScene::PlaceCamera(APlayerController& Player)
{
	const FVector From = ScrapShapes::ToUnreal(Plan::CameraFrom);
	ACameraActor* Camera = Player.GetWorld()->SpawnActor<ACameraActor>(From, (ScrapShapes::ToUnreal(Plan::CameraTo) - From).Rotation());
	UCameraComponent& Lens = *Camera->GetCameraComponent();
	Lens.SetFieldOfView(static_cast<float>(FMath::RadiansToDegrees(2.0 * FMath::Atan(Plan::CameraHalfWidth))));
	Lens.PostProcessSettings.bOverride_AutoExposureBias = true;
	Lens.PostProcessSettings.AutoExposureBias = -0.3f;
	Player.SetViewTarget(Camera);
	Eye = Camera;
}

void FScrapMachineScene::Append(FString& All, const FString& One)
{
	All += (All.IsEmpty() ? TEXT("") : TEXT(",")) + One;
}

void FScrapMachineScene::Next(EStep To)
{
	Now = To;
	InStep = 0.0;
}

void FScrapMachineScene::Stop(const TCHAR* Why)
{
	Failed = Why;
	Next(EStep::Over);
}

void FScrapMachineScene::Picture(const FString& Name) const
{
	if (!PicturePath.IsEmpty())
	{
		FScreenshotRequest::RequestScreenshot(PicturePath.Replace(TEXT(".png"), *FString::Printf(TEXT("-%s.png"), *Name)), false, false);
	}
}

void FScrapMachineScene::LookAt(const TCHAR* Name, const FTransform& Machine, const FVector& From, const FVector& To)
{
	FLook One;
	One.Name = Name;
	One.From = Machine.TransformPosition(From);
	One.To = Machine.TransformPosition(To);
	Looks.Add(One);
}

void FScrapMachineScene::LookAtBoth(const TCHAR* Name)
{
	FLook One;
	One.Name = Name;
	One.From = ScrapShapes::ToUnreal(Plan::CameraFrom);
	One.To = ScrapShapes::ToUnreal(Plan::CameraTo);
	One.Wide = static_cast<float>(FMath::RadiansToDegrees(2.0 * FMath::Atan(Plan::CameraHalfWidth)));
	Looks.Add(One);
}

bool FScrapMachineScene::KeepLooking(double Seconds)
{
	if (Looks.IsEmpty())
	{
		return false;
	}
	const FLook& One = Looks[0];
	if (Looked == 0.0 && Eye.IsValid())
	{
		Eye->SetActorLocationAndRotation(One.From, (One.To - One.From).Rotation());
		Eye->GetCameraComponent()->SetFieldOfView(One.Wide);
	}
	Looked += Seconds;
	if (Looked >= EachLookFor && !bPictured)
	{
		bPictured = true;
		if (!One.Name.IsEmpty())
		{
			Picture(One.Name);
		}
	}
	if (Looked >= EachLookFor + AfterEachPicture)
	{
		Looks.RemoveAt(0);
		Looked = 0.0;
		bPictured = false;
	}
	return true;
}

void FScrapMachineScene::NoteLoose(const AScrapGameMode& Mode, double Seconds)
{
	for (TActorIterator<AScrapDebris> Each(Mode.GetWorld()); Each; ++Each)
	{
		const AScrapDebris* Piece = *Each;
		if (Seen.Contains(Piece))
		{
			continue;
		}
		Seen.Add(Piece);
		if (!Piece->IsFragment() && Piece->Has("turret") && !Turret.IsValid())
		{
			Turret = Piece;
		}
		else
		{
			Append(Loose, Piece->Describe());
		}
	}
	if (!Turret.IsValid() || bAtRest)
	{
		return;
	}
	// The first time is the frame it came off in.
	StillFor = TurretFrames > 0 && Turret->GetVelocity().Size() < StillBelow ? StillFor + Seconds : 0.0;
	bAtRest = StillFor >= StillAfter;
	if (bAtRest || TurretFrames % Plan::FramesBetween == 0)
	{
		Append(Falls, FString::Printf(TEXT("{\"frame\":%d,\"at_rest\":%s,\"piece\":%s}"), TurretFrames, bAtRest ? TEXT("true") : TEXT("false"), *Turret->Describe()));
	}
	if (TurretFrames == FallingFrame)
	{
		Picture(TEXT("turret-falls"));
	}
	++TurretFrames;
}

bool FScrapMachineScene::Step(AScrapGameMode& Mode, double Seconds)
{
	AScrapVehicle& Vehicle = *Mode.GetVehicle();
	const AScrapTank& Tank = *Mode.GetTank();
	const double Wall = FPlatformTime::Seconds() * 1000.0;
	if (Timed)
	{
		Timed->Add(Wall - LastWall);
	}
	LastWall = Wall;
	Timed = nullptr;
#if WITH_EDITOR
	// What was just imported is drawn grey until its shaders are made: the pictures wait for them.
	FAssetCompilingManager::Get().FinishAllCompilation();
#endif
	NoteLoose(Mode, Seconds);

	Plan::Order Drive;
	Drive.Steer = HeldSteer;
	const bool bLooking = KeepLooking(Seconds);
	if (!bLooking)
	{
		HeldSteer = 0.0;
		Drive.Steer = 0.0;
		InStep += Seconds;
		SinceShot += Seconds;
		switch (Now)
		{
		case EStep::Stand:
			Timed = &StandFrames;
			if (InStep >= BothStandFor)
			{
				Timed = nullptr;
				Stood = DescribeMachines(Mode);
				LookAtBoth(TEXT("both"));
				LookAt(TEXT("tank"), Tank.GetActorTransform(), FVector(700.0, -650.0, 420.0), FVector(0.0, 0.0, 130.0));
				LookAt(TEXT("vehicle"), Vehicle.GetDrawnPose(), FVector(650.0, 650.0, 380.0), FVector(0.0, 0.0, 150.0));
				LookAtBoth(TEXT(""));
				Next(EStep::Drive);
			}
			break;
		case EStep::Drive:
		{
			Timed = &DriveFrames;
			Drive = Plan::DriveAt(static_cast<double>(DrivenFrames) / Scrap::Data::Hertz, Vehicle.GetSpeed());
			const bool bStands = Drive.bOver && Vehicle.GetSpeed() <= 0.0;
			if (bStands || DrivenFrames % Plan::FramesBetween == 0)
			{
				Append(Drives, FString::Printf(TEXT("{\"frame\":%d,\"metres\":%.6f,\"pose\":%s,\"parts\":[%s]}"), DrivenFrames, Vehicle.GetDrawnMetres(),
					*ScrapModels::Place(Vehicle.GetDrawnPose()), *DescribePartsOf(Vehicle.GetDriving()->Machine, Vehicle.GetDrawing(), true)));
			}
			if (DrivenFrames == SteeredFrame)
			{
				Picture(TEXT("steers"));
			}
			++DrivenFrames;
			if (bStands)
			{
				Timed = nullptr;
				HeldSteer = 1.0;
				// Time for its wheels to come back straight before the first shell.
				SinceShot = 0.0;
				LookAt(TEXT("wheel-steered"), Vehicle.GetDrawnPose(), FVector(480.0, -480.0, 170.0), FVector(175.0, -110.0, 80.0));
				Next(EStep::Aim);
			}
			break;
		}
		case EStep::Aim:
			Aim(Mode);
			break;
		case EStep::Fly:
		{
			const AScrapShots& Shots = *Mode.GetShots();
			const bool bLanded = Shots.GetLanded() > LandedBefore;
			if (!bLanded && InStep <= Scrap::Data::Lifetime + 0.5)
			{
				break;
			}
			const AActor* Met = Shots.GetLastMet();
			const TCHAR* const What = !bLanded || !Met ? TEXT("nothing") : Met == &Vehicle ? TEXT("vehicle") : Met == &Tank ? TEXT("tank") : Met->IsA<AScrapDebris>() ? TEXT("a loose piece") : TEXT("something else");
			const Plan::Target& Target = Plan::Targets()[TargetIndex];
			Append(Shells, FString::Printf(TEXT("{\"target\":\"%s\",\"of\":\"%s\",\"shell\":%d,\"met\":\"%s\",\"machines\":%s}"),
				*ScrapShapes::Words(Target.Part), Target.bTank ? TEXT("tank") : TEXT("vehicle"), TargetShells, What, *DescribeMachines(Mode)));
			Next(EStep::Aim);
			break;
		}
		case EStep::Fall:
			if (bAtRest)
			{
				if (Turret.IsValid())
				{
					// From further out than the tank, so that it does not stand between.
					const FVector At = Turret->GetActorLocation();
					FVector Out = (At - Tank.GetActorLocation()).GetSafeNormal2D();
					Out = Out.IsNearlyZero() ? FVector::RightVector : Out;
					LookAt(TEXT("turret-rests"), FTransform(At), Out * 650.0 + FVector(0.0, 0.0, 450.0), FVector::ZeroVector);
				}
				LookAt(TEXT("tank-after"), Tank.GetActorTransform(), FVector(700.0, -650.0, 420.0), FVector(0.0, 0.0, 130.0));
				Next(EStep::Over);
			}
			else if (!Turret.IsValid())
			{
				Stop(TEXT("the turret did not come off in one piece"));
			}
			else if (InStep > LongestTurretFall)
			{
				Stop(TEXT("the turret did not come to rest"));
			}
			break;
		case EStep::Over:
			return true;
		}
	}
	// Its gun straight ahead: a turned one is not where its part's place says.
	Vehicle.Order(Drive.Throttle, Drive.Steer, Vehicle.GetDrawnPose().TransformPosition(FVector(20000.0, 0.0, 300.0)), false);
	return false;
}

void FScrapMachineScene::Aim(AScrapGameMode& Mode)
{
	const AScrapTank& Tank = *Mode.GetTank();
	const AScrapVehicle& Vehicle = *Mode.GetVehicle();
	const Plan::Target& Target = Plan::Targets()[TargetIndex];
	const Scrap::Robot& Machine = Target.bTank ? *Tank.GetMachine() : Vehicle.GetDriving()->Machine;
	const FTransform Pose = Target.bTank ? Tank.GetActorTransform() : Vehicle.GetDrawnPose();
	if (!Machine.IsAlive())
	{
		Stop(TEXT("a machine lost its core"));
		return;
	}
	if (bTargetNew)
	{
		bTargetNew = false;
		TargetShells = 0;
		TargetCubes = Plan::CountCubes(Machine, Target.Part);
	}
	if (Plan::IsDone(Machine, Target, TargetCubes))
	{
		if (Target.Part == "wheel")
		{
			LookAt(TEXT("wheel-hit"), Pose, FVector(520.0, -560.0, 200.0), FVector(120.0, -90.0, 90.0));
		}
		else if (Target.Part == "vehicle_chassis")
		{
			LookAt(TEXT("vehicle-hit"), Pose, FVector(450.0, 750.0, 350.0), FVector(0.0, 60.0, 130.0));
		}
		else if (Target.Part == "track")
		{
			LookAt(TEXT("tank-hit"), Tank.GetActorTransform(), FVector(700.0, -650.0, 420.0), FVector(0.0, 0.0, 130.0));
		}
		bTargetNew = true;
		++TargetIndex;
		if (TargetIndex == static_cast<int32>(Plan::Targets().size()))
		{
			Next(EStep::Fall);
		}
		return;
	}
	if (Target.bCutsTurret && !bRingSeen && Plan::CountCubes(Machine, Target.Part) < TargetCubes)
	{
		bRingSeen = true;
		LookAt(TEXT("ring-hit"), Pose, FVector(150.0, -480.0, 240.0), FVector(0.0, 0.0, 175.0));
		// From here the turret is seen coming off.
		LookAt(TEXT(""), Pose, FVector(900.0, -900.0, 480.0), FVector(100.0, 0.0, 120.0));
		return;
	}
	if (TargetShells >= Plan::MostShells)
	{
		Stop(TEXT("a target needs too many shells"));
		return;
	}
	// The tank's own gun, whose shells they are.
	const Scrap::PartType& Gun = Scrap::FindType("heavy_cannon");
	if (SinceShot < Gun.FireInterval)
	{
		return;
	}
	Scrap::Vec From;
	Scrap::Vec To;
	if (!Plan::NextShell(Machine, Target, From, To))
	{
		Stop(TEXT("a target has no cube left to fire at"));
		return;
	}
	const FVector Start = Pose.TransformPosition(ScrapShapes::ToUnreal(From));
	LandedBefore = Mode.GetShots()->GetLanded();
	Mode.GetShots()->Fire(Start, Pose.TransformPosition(ScrapShapes::ToUnreal(To)) - Start, Gun, nullptr);
	++TargetShells;
	SinceShot = 0.0;
	Next(EStep::Fly);
}

FString FScrapMachineScene::Describe() const
{
	const auto Times = [](const TArray<double>& Frames)
	{
		FString All;
		for (const double Each : Frames)
		{
			All += FString::Printf(TEXT("%s%.2f"), All.IsEmpty() ? TEXT("") : TEXT(","), Each);
		}
		return All;
	};
	return FString::Printf(TEXT("{\"scenario\":\"machines\",\"failed\":\"%s\",\"stand\":%s,\"drive\":[%s],\"shells\":[%s],\"loose\":[%s],\"turret\":[%s],\"stand_ms\":[%s],\"drive_ms\":[%s],\"finished\":%s}\n"),
		*Failed, Stood.IsEmpty() ? TEXT("null") : *Stood, *Drives, *Shells, *Loose, *Falls, *Times(StandFrames), *Times(DriveFrames), Failed.IsEmpty() ? TEXT("true") : TEXT("false"));
}
