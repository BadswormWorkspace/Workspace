#include "LabG1GameMode.h"

#include "Camera/CameraActor.h"
#include "Components/DirectionalLightComponent.h"
#include "Components/StaticMeshComponent.h"
#include "Engine/DirectionalLight.h"
#include "Engine/StaticMesh.h"
#include "Engine/StaticMeshActor.h"
#include "Engine/World.h"
#include "GameFramework/PlayerController.h"
#include "HAL/PlatformMisc.h"
#include "LabG1Vehicle.h"
#include "Misc/App.h"
#include "Misc/CommandLine.h"
#include "Misc/FileHelper.h"
#include "Misc/Parse.h"
#include "Misc/Paths.h"
#include "UnrealClient.h"

namespace
{
	// At 60 frames a second, whatever the computer does.
	constexpr int32 SettleFrames = 120;
	constexpr int32 DriveGoFrames = 300;
	constexpr int32 DriveBrakeFrames = 360;
	constexpr int32 LoseGoFrames = 180;
	constexpr int32 LimpFrames = 300;
	constexpr int32 Removals = 50;
	constexpr int32 WheelsEach = 4;
	constexpr double VehicleGap = 1200.0;
	constexpr double StartX = -15000.0;
}

ALabG1GameMode::ALabG1GameMode()
{
	PrimaryActorTick.bCanEverTick = true;
	DefaultPawnClass = nullptr;
}

void ALabG1GameMode::StartPlay()
{
	Super::StartPlay();
	// A Shipping program does not read -FPS.
	FApp::SetUseFixedTimeStep(true);
	FApp::SetFixedDeltaTime(1.0 / 60.0);

	const TCHAR* Line = FCommandLine::Get();
	FParse::Value(Line, TEXT("G1Scenario="), Scenario);
	FParse::Value(Line, TEXT("G1Out="), OutFolder);
	FParse::Value(Line, TEXT("G1Shot="), ShotPath);
	FParse::Value(Line, TEXT("G1Mass="), Mass);
	FParse::Value(Line, TEXT("G1Torque="), Torque);
	FParse::Value(Line, TEXT("G1Spring="), Spring);

	const bool bKnown = Scenario == TEXT("drive") || Scenario == TEXT("remove") || Scenario == TEXT("burst");
	if (!bKnown || OutFolder.IsEmpty() || FPaths::IsRelative(OutFolder) || Mass < 50.0)
	{
		UE_LOG(LogTemp, Error, TEXT("G1: wrong options: %s"), Line);
		FPlatformMisc::RequestExitWithStatus(false, 2);
		return;
	}

	SpawnFloor();
	// Thirteen machines have the wheels for fifty removals.
	SpawnVehicles(Scenario == TEXT("drive") ? 1 : Scenario == TEXT("burst") ? 2 : FMath::DivideAndRoundUp(Removals, WheelsEach));
	SpawnView();
	bRunning = true;
}

void ALabG1GameMode::SpawnFloor()
{
	AStaticMeshActor* Floor = GetWorld()->SpawnActor<AStaticMeshActor>(FVector(0.0, 0.0, -50.0), FRotator::ZeroRotator);
	UStaticMeshComponent* Mesh = Floor->GetStaticMeshComponent();
	Mesh->SetMobility(EComponentMobility::Movable);
	Mesh->SetStaticMesh(LoadObject<UStaticMesh>(nullptr, TEXT("/Engine/BasicShapes/Cube.Cube")));
	Mesh->SetCollisionProfileName(TEXT("BlockAll"));
	Floor->SetActorScale3D(FVector(400.0, 400.0, 1.0));
}

void ALabG1GameMode::SpawnVehicles(int32 Count)
{
	for (int32 Index = 0; Index < Count; ++Index)
	{
		const FTransform Place(FVector(StartX, (Index - (Count - 1) / 2.0) * VehicleGap, 0.0));
		ALabG1Vehicle* Vehicle = GetWorld()->SpawnActorDeferred<ALabG1Vehicle>(ALabG1Vehicle::StaticClass(), Place);
		Vehicle->TotalMass = Mass;
		Vehicle->EngineTorque = Torque;
		Vehicle->SpringRate = Spring;
		Vehicle->FinishSpawning(Place);
		Vehicles.Add(Vehicle);
	}
}

void ALabG1GameMode::SpawnView()
{
	ADirectionalLight* Sun = GetWorld()->SpawnActor<ADirectionalLight>(FVector::ZeroVector, FRotator(-50.0, 35.0, 0.0));
	Sun->GetLightComponent()->SetMobility(EComponentMobility::Movable);

	const FVector Eye(StartX - 1200.0, -1400.0, 700.0);
	const FVector Target(StartX + 800.0, 0.0, 100.0);
	ACameraActor* Camera = GetWorld()->SpawnActor<ACameraActor>(Eye, (Target - Eye).Rotation());
	if (APlayerController* Player = GetWorld()->GetFirstPlayerController())
	{
		Player->SetViewTarget(Camera);
	}
}

const TCHAR* ALabG1GameMode::Phase() const
{
	if (Frame < SettleFrames)
	{
		return TEXT("settle");
	}
	if (Scenario == TEXT("drive"))
	{
		return Frame < SettleFrames + DriveGoFrames ? TEXT("go") : TEXT("brake");
	}
	return RemovalFrames.IsEmpty() ? TEXT("go") : TEXT("limp");
}

void ALabG1GameMode::Tick(float DeltaSeconds)
{
	Super::Tick(DeltaSeconds);
	if (!bRunning)
	{
		return;
	}

	LoseWheels();

	const FString Now = Phase();
	for (int32 Index = 0; Index < Vehicles.Num(); ++Index)
	{
		ALabG1Vehicle* Vehicle = Vehicles[Index];
		const FString Name = FString::Printf(TEXT("v%d"), Index);
		Record(Name, Vehicle->HullLocation(), DeltaSeconds);
		for (const int32 Wheel : Vehicle->Detached)
		{
			Record(FString::Printf(TEXT("%s.w%d"), *Name, Wheel), Vehicle->WheelLocation(Wheel), DeltaSeconds);
		}
		const bool bGo = Now == TEXT("go") || Now == TEXT("limp");
		Vehicle->Drive(bGo ? 1.0 : 0.0, Now == TEXT("brake") ? 1.0 : 0.0, LastSpeed.FindRef(Name));
	}

	if (!ShotPath.IsEmpty() && Frame == SettleFrames + 60)
	{
		FScreenshotRequest::RequestScreenshot(ShotPath, false, false);
	}

	Seconds += DeltaSeconds;
	++Frame;
	const int32 LoseFrames = Scenario == TEXT("remove") ? Removals : 1;
	const int32 Total = SettleFrames + (Scenario == TEXT("drive") ? DriveGoFrames + DriveBrakeFrames : LoseGoFrames + LoseFrames + LimpFrames);
	if (Frame >= Total)
	{
		Finish();
	}
}

/** One wheel for each frame, machine after machine; or all at once in a burst. */
void ALabG1GameMode::LoseWheels()
{
	const int32 Step = Frame - SettleFrames - LoseGoFrames;
	if (Scenario == TEXT("remove") && Step >= 0 && Step < Removals)
	{
		if (Vehicles[Step / WheelsEach]->DetachWheel(Step % WheelsEach))
		{
			RemovalFrames.Add(Frame);
		}
	}
	if (Scenario == TEXT("burst") && Step == 0)
	{
		for (int32 Wheel = 0; Wheel < WheelsEach; ++Wheel)
		{
			if (Vehicles[0]->DetachWheel(Wheel))
			{
				RemovalFrames.Add(Frame);
			}
		}
		if (Vehicles[1]->DetachWheel(0))
		{
			RemovalFrames.Add(Frame);
		}
		Vehicles[1]->ReplaceWheel(0);
	}
}

/** The speed comes from two positions, so it is measured alike for a hull and a loose wheel. */
void ALabG1GameMode::Record(const FString& Body, const FVector& Location, float DeltaSeconds)
{
	const FVector* Last = LastLocation.Find(Body);
	const double Speed = Last && DeltaSeconds > 0.f ? FVector::Dist(*Last, Location) / 100.0 / DeltaSeconds : 0.0;
	LastLocation.Add(Body, Location);
	LastSpeed.Add(Body, Speed);
	Lines.Add(FString::Printf(TEXT("%d,%.4f,%s,%s,%.5f,%.5f,%.5f,%.5f"),
		Frame, Seconds, Phase(), *Body, Location.X / 100.0, Location.Y / 100.0, Location.Z / 100.0, Speed));
}

void ALabG1GameMode::Finish()
{
	bRunning = false;

	int32 RemovedModules = 0;
	for (const ALabG1Vehicle* Vehicle : Vehicles)
	{
		RemovedModules += Vehicle->RemovedModules;
	}
	const FString Frames = FString::JoinBy(RemovalFrames, TEXT(","), [](int32 Value) { return FString::FromInt(Value); });
	const FString Result = FString::Printf(
		TEXT("{\"scenario\":\"%s\",\"mass_kg\":%.3f,\"engine_torque\":%.3f,\"spring_rate\":%.3f,")
		TEXT("\"removed_components\":%d,\"removed_modules\":%d,\"removal_frames\":[%s],\"finished\":true}\n"),
		*Scenario, Vehicles[0]->BodiesMass(), Torque, Spring, RemovalFrames.Num(), RemovedModules, *Frames);

	Lines.Insert(TEXT("frame,time_s,phase,body,x_m,y_m,z_m,speed_mps"), 0);
	const auto Save = [this](const TCHAR* Name, const FString& Text)
	{
		return FFileHelper::SaveStringToFile(Text, *FPaths::Combine(OutFolder, Name), FFileHelper::EEncodingOptions::ForceUTF8WithoutBOM);
	};
	// result.json says the run finished, so it goes last.
	const bool bSaved = Save(TEXT("frames.csv"), FString::Join(Lines, TEXT("\n")) + TEXT("\n")) && Save(TEXT("result.json"), Result);
	FPlatformMisc::RequestExitWithStatus(false, bSaved ? 0 : 3);
}
