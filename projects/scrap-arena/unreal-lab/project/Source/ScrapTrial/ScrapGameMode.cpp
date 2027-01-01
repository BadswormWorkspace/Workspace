#include "ScrapGameMode.h"

#include "Components/DirectionalLightComponent.h"
#include "Components/SkyAtmosphereComponent.h"
#include "Components/SkyLightComponent.h"
#include "Components/StaticMeshComponent.h"
#include "Engine/DirectionalLight.h"
#include "Engine/SkyLight.h"
#include "Engine/StaticMesh.h"
#include "Engine/StaticMeshActor.h"
#include "Engine/World.h"
#include "GameFramework/PlayerController.h"
#include "HAL/PlatformMisc.h"
#include "Materials/MaterialInterface.h"
#include "Misc/App.h"
#include "Misc/CommandLine.h"
#include "Misc/FileHelper.h"
#include "Misc/Parse.h"
#include "Misc/Paths.h"
#include "Rules/GameData.h"
#include "ScrapHud.h"
#include "ScrapShapes.h"
#include "ScrapVehicle.h"
#include "UnrealClient.h"

namespace
{
	// A second into the last thing it does.
	constexpr int32 ShotAfter = 60;

	FString Words(const std::string& From)
	{
		return FString(UTF8_TO_TCHAR(From.c_str()));
	}
}

AScrapGameMode::AScrapGameMode()
{
	PrimaryActorTick.bCanEverTick = true;
	DefaultPawnClass = nullptr;
	HUDClass = AScrapHud::StaticClass();
}

void AScrapGameMode::StartPlay()
{
	Super::StartPlay();
	const TCHAR* Line = FCommandLine::Get();
	FString Name;
	FString Drive = TEXT("forces");
	FParse::Value(Line, TEXT("TrialDrive="), Drive);
	bForces = Drive == TEXT("forces");
	FParse::Value(Line, TEXT("TrialOut="), OutFolder);
	FParse::Value(Line, TEXT("TrialShot="), ShotPath);
	if (FParse::Value(Line, TEXT("TrialScenario="), Name))
	{
		for (const Scrap::Scenario& One : Scrap::Data::Scenarios)
		{
			if (Words(One.Name) == Name)
			{
				Scenario = &One;
			}
		}
		if (!Scenario || (!bForces && Drive != TEXT("formula")) || OutFolder.IsEmpty() || FPaths::IsRelative(OutFolder))
		{
			Scenario = nullptr;
			UE_LOG(LogTemp, Error, TEXT("Trial: wrong options: %s"), Line);
			FPlatformMisc::RequestExitWithStatus(false, 2);
			return;
		}
		FApp::SetUseFixedTimeStep(true);
		FApp::SetFixedDeltaTime(1.0 / Scrap::Data::Hertz);
	}

	SpawnLight();
	SpawnYard(Scenario != nullptr);
	Vehicle = GetWorld()->SpawnActor<AScrapVehicle>();
	Vehicle->bScripted = Scenario != nullptr;
	Vehicle->Build(Scenario && Scenario->bCannon, bForces, FTransform(Scenario ? FVector::ZeroVector : FVector(-6000.0, 0.0, 0.0)));
	if (Scenario && bForces)
	{
		Vehicle->StartScript(*Scenario);
	}
	if (APlayerController* Player = GetWorld()->GetFirstPlayerController())
	{
		Player->Possess(Vehicle);
		Player->SetInputMode(FInputModeGameOnly());
		Player->bShowMouseCursor = false;
	}
}

void AScrapGameMode::SpawnLight()
{
	UWorld* World = GetWorld();
	World->SpawnActor<ASkyAtmosphere>();
	ADirectionalLight* Sun = World->SpawnActor<ADirectionalLight>(FVector::ZeroVector, FRotator(-42.0, 58.0, 0.0));
	UDirectionalLightComponent* Light = Cast<UDirectionalLightComponent>(Sun->GetLightComponent());
	Light->SetMobility(EComponentMobility::Movable);
	Light->SetIntensity(10.0f);
	Light->SetAtmosphereSunLight(true);
	USkyLightComponent* Sky = World->SpawnActor<ASkyLight>()->GetLightComponent();
	Sky->SetMobility(EComponentMobility::Movable);
	Sky->bRealTimeCapture = true;
	Sky->MarkRenderStateDirty();
}

/** Flat ground; for a player also walls, posts to drive between and blocks. */
void AScrapGameMode::SpawnYard(bool bOpen)
{
	using Scrap::Rgb;
	UStaticMesh* Cube = LoadObject<UStaticMesh>(nullptr, TEXT("/Engine/BasicShapes/Cube.Cube"));
	UMaterialInterface* Ground = ScrapShapes::Paint(this, Rgb{ 0.36, 0.35, 0.33 });
	UMaterialInterface* Mark = ScrapShapes::Paint(this, Rgb{ 0.62, 0.6, 0.55 });
	UMaterialInterface* Concrete = ScrapShapes::Paint(this, Rgb{ 0.55, 0.54, 0.51 });
	UMaterialInterface* Rust = ScrapShapes::Paint(this, Rgb{ 0.58, 0.3, 0.17 });
	UMaterialInterface* Steel = ScrapShapes::Paint(this, Rgb{ 0.25, 0.38, 0.47 });
	// Middle and size, in metres.
	const auto Block = [&](const FVector& Middle, const FVector& Size, UMaterialInterface* Material, double Turn = 0.0, bool bSolid = true)
	{
		AStaticMeshActor* Actor = GetWorld()->SpawnActor<AStaticMeshActor>(Middle * 100.0, FRotator(0.0, Turn, 0.0));
		UStaticMeshComponent* Mesh = Actor->GetStaticMeshComponent();
		Mesh->SetMobility(EComponentMobility::Movable);
		Mesh->SetStaticMesh(Cube);
		Mesh->SetMaterial(0, Material);
		Mesh->SetCollisionProfileName(bSolid ? TEXT("BlockAll") : TEXT("NoCollision"));
		Actor->SetActorScale3D(Size);
	};

	Block(FVector(0.0, 0.0, -0.5), FVector(400.0, 400.0, 1.0), Ground);
	// A line every ten metres, to feel the speed by.
	for (int32 Row = -7; Row <= 7; ++Row)
	{
		Block(FVector(Row * 10.0, 0.0, 0.01), FVector(0.25, 100.0, 0.02), Mark, 0.0, false);
	}
	if (bOpen)
	{
		if (Scenario->bWall)
		{
			// check.mjs knows where it stands.
			Block(FVector(20.0, 0.0, 2.0), FVector(1.0, 80.0, 4.0), Concrete, 30.0);
		}
		return;
	}
	for (const double Side : { -1.0, 1.0 })
	{
		Block(FVector(0.0, Side * 50.0, 1.5), FVector(160.0, 1.0, 3.0), Concrete);
		Block(FVector(Side * 80.0, 0.0, 1.5), FVector(1.0, 101.0, 3.0), Concrete);
	}
	for (int32 Post = 0; Post < 7; ++Post)
	{
		Block(FVector(-30.0 + Post * 13.0, -20.0, 1.25), FVector(0.8, 0.8, 2.5), Rust);
	}
	// A gate to aim at, and blocks the size of containers.
	Block(FVector(20.0, 17.0, 2.0), FVector(1.0, 1.0, 4.0), Concrete);
	Block(FVector(20.0, 23.0, 2.0), FVector(1.0, 1.0, 4.0), Concrete);
	Block(FVector(48.0, 14.0, 1.25), FVector(6.0, 2.5, 2.5), Steel, 20.0);
	Block(FVector(56.0, -6.0, 1.25), FVector(6.0, 2.5, 2.5), Rust, -35.0);
	Block(FVector(-20.0, 34.0, 1.25), FVector(6.0, 2.5, 2.5), Steel, 90.0);
	Block(FVector(-26.0, 30.0, 2.5), FVector(6.0, 2.5, 5.0), Rust, 90.0);
}

void AScrapGameMode::Tick(float DeltaSeconds)
{
	Super::Tick(DeltaSeconds);
	if (Scenario && Vehicle)
	{
		if (bForces)
		{
			Watch();
		}
		else
		{
			Play();
		}
	}
}

void AScrapGameMode::Lose()
{
	bLost = true;
	if (!Scenario->Lose.empty())
	{
		Vehicle->LoseSide(Scenario->Lose == "left" ? -1 : Scenario->Lose == "right" ? 1 : 0);
	}
}

void AScrapGameMode::Note(const FString& Phase, const FTransform& Pose)
{
	const Scrap::Vec Place = ScrapShapes::ToGame(Pose.GetLocation());
	Lines.Add(FString::Printf(TEXT("%d,%s,%.6f,%.6f,%.7f"), Frame, *Phase, Place.X, Place.Z, -FMath::DegreesToRadians(Pose.Rotator().Yaw)));
	++Frame;
}

void AScrapGameMode::Watch()
{
	const TArray<FScrapFrame> Done = Vehicle->GetScriptFrames();
	// The frame it asks for is a little ahead of the one the physics is at.
	if (!bLost && Done.Num() >= Scenario->LoseAt)
	{
		Lose();
	}
	int32 Whole = 0;
	for (const Scrap::Phase& Each : Scenario->Phases)
	{
		Whole += Each.Frames;
	}
	if (!bShot && !ShotPath.IsEmpty() && Done.Num() >= Whole - Scenario->Phases.back().Frames + ShotAfter)
	{
		bShot = true;
		FScreenshotRequest::RequestScreenshot(ShotPath, true, false);
	}
	if (Done.Num() < Whole)
	{
		return;
	}
	for (const Scrap::Phase& Each : Scenario->Phases)
	{
		for (int32 Count = 0; Count < Each.Frames; ++Count)
		{
			Note(Words(Each.Name), Done[Frame].Pose);
		}
	}
	Finish();
}

/** One frame of the scenario: the input, the step, and where the body is after it. */
void AScrapGameMode::Play()
{
	const Scrap::Phase& Now = Scenario->Phases[PhaseIndex];
	if (!bLost && Frame == Scenario->LoseAt)
	{
		Lose();
	}
	Vehicle->Advance(Now.Throttle, Now.Steer);

	if (!ShotPath.IsEmpty() && PhaseIndex + 1 == static_cast<int32>(Scenario->Phases.size()) && PhaseFrame == ShotAfter)
	{
		FScreenshotRequest::RequestScreenshot(ShotPath, true, false);
	}

	Note(Words(Now.Name), Vehicle->MeasuredPose());
	if (++PhaseFrame >= Now.Frames)
	{
		PhaseFrame = 0;
		++PhaseIndex;
	}
	if (PhaseIndex >= static_cast<int32>(Scenario->Phases.size()))
	{
		Finish();
	}
}

void AScrapGameMode::Finish()
{
	const Scrap::Motion& Now = Vehicle->GetDriving()->Machine.GetMotion();
	const Scrap::Box Hull = Vehicle->GetDriving()->Machine.Bounds(true);
	const FString Result = FString::Printf(
		TEXT("{\"scenario\":\"%s\",\"drive\":\"%s\",\"game\":\"%s\",\"frames\":%d,\"mass_kg\":%.3f,\"top_mps\":%.3f,\"loose\":%d,\"hull_m\":{\"low\":[%.3f,%.3f],\"high\":[%.3f,%.3f]},\"off_ground_m\":%.4f,\"lean_deg\":%.2f,\"finished\":true}\n"),
		*Words(Scenario->Name), bForces ? TEXT("forces") : TEXT("formula"), *Words(Scrap::Data::GameCommit), Frame, Now.Mass, Now.TopSpeed * Now.Mobility, Vehicle->GetLooseCount(),
		Hull.Low.X, Hull.Low.Z, Hull.High.X, Hull.High.Z,
		Vehicle->MeasuredPose().GetLocation().Z / 100.0 + Vehicle->GetDriving()->Machine.Bounds(false).Low.Y,
		FMath::RadiansToDegrees(FMath::Acos(FMath::Clamp(Vehicle->MeasuredPose().GetRotation().GetUpVector().Z, -1.0, 1.0))));
	Scenario = nullptr;
	Lines.Insert(TEXT("frame,phase,x_m,z_m,yaw_rad"), 0);
	const auto Save = [this](const TCHAR* Name, const FString& All)
	{
		return FFileHelper::SaveStringToFile(All, *FPaths::Combine(OutFolder, Name), FFileHelper::EEncodingOptions::ForceUTF8WithoutBOM);
	};
	// result.json says the run finished, so it goes last.
	const bool bSaved = Save(TEXT("frames.csv"), FString::Join(Lines, TEXT("\n")) + TEXT("\n")) && Save(TEXT("result.json"), Result);
	FPlatformMisc::RequestExitWithStatus(false, bSaved ? 0 : 3);
}
