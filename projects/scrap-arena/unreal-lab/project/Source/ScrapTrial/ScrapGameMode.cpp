#include "ScrapGameMode.h"

#include "Components/DirectionalLightComponent.h"
#include "Components/SkyAtmosphereComponent.h"
#include "Components/SkyLightComponent.h"
#include "Components/StaticMeshComponent.h"
#include "Engine/DirectionalLight.h"
#include "Engine/Engine.h"
#include "Engine/GameViewportClient.h"
#include "Engine/SkyLight.h"
#include "Engine/StaticMesh.h"
#include "Engine/StaticMeshActor.h"
#include "Engine/World.h"
#include "EngineUtils.h"
#include "GameFramework/PlayerController.h"
#include "HAL/PlatformMemory.h"
#include "HAL/PlatformMisc.h"
#include "HAL/PlatformTime.h"
#include "Materials/MaterialInterface.h"
#include "Misc/App.h"
#include "Misc/CommandLine.h"
#include "Misc/FileHelper.h"
#include "Misc/Parse.h"
#include "Misc/Paths.h"
#include "Rules/GameData.h"
#include "ScrapBuilding.h"
#include "ScrapCrowd.h"
#include "ScrapDebris.h"
#include "ScrapDemolition.h"
#include "ScrapFirstRun.h"
#include "ScrapFirstScene.h"
#include "ScrapMachineScene.h"
#include "ScrapModelScene.h"
#include "ScrapHud.h"
#include "ScrapRound.h"
#include "ScrapShapes.h"
#include "ScrapShots.h"
#include "ScrapShow.h"
#include "ScrapTank.h"
#include "ScrapTimes.h"
#include "ScrapVehicle.h"
#include "UnrealClient.h"
#include "CoreGlobals.h"

namespace
{
	// A second into the last thing it does.
	constexpr int32 ShotAfter = 60;
	// arena.gd: how long a message stays, in seconds.
	constexpr double MessageSeconds = 3.0;
	constexpr double GarageReach = 600.0;
	constexpr double GarageSpeed = 1.0;

	using ScrapShapes::Words;

	/** Facing the player, a little to one side. */
	FTransform TankStart()
	{
		return FTransform(FRotator(0.0, 165.0, 0.0), FVector::ZeroVector);
	}
}

AScrapGameMode::AScrapGameMode(FVTableHelper& Helper)
	: Super(Helper)
{
}

AScrapGameMode::~AScrapGameMode() = default;

FVector AScrapGameMode::GaragePlace()
{
	return FVector(-4500.0, 2000.0, 0.0);
}

Scrap::Vec AScrapGameMode::BuildingCorner()
{
	// Its open front looks back at where the player starts.
	return Scrap::Vec{ -45.0, 0.0, -40.0 };
}

FTransform AScrapGameMode::PlayerStart() const
{
	return FTransform(FVector(First ? -7000.0 : -6000.0, 0.0, 0.0));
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
	StartUp = FPlatformTime::Seconds() - GStartTime;
	const TCHAR* Line = FCommandLine::Get();
	FString Name;
	FString Drive = TEXT("forces");
	FParse::Value(Line, TEXT("TrialDrive="), Drive);
	bForces = Drive == TEXT("forces");
	FParse::Value(Line, TEXT("TrialOut="), OutFolder);
	FParse::Value(Line, TEXT("TrialShot="), ShotPath);
	bCannon = FParse::Param(Line, TEXT("TrialCannon"));
	bool bFirst = FParse::Param(Line, TEXT("TrialFirstScene"));
	if (FParse::Value(Line, TEXT("TrialScenario="), Name))
	{
		for (const Scrap::Scenario& One : Scrap::Data::Scenarios)
		{
			if (Words(One.Name) == Name)
			{
				Scenario = &One;
			}
		}
		const bool bRound = Name == TEXT("round");
		const bool bGroundGone = Name == TEXT("ground-gone");
		const bool bDemolition = bGroundGone || Name == TEXT("demolition");
		const bool bModel = Name == TEXT("model");
		const bool bMachines = Name == TEXT("machines") && !bForces;
		FString NudgeText;
		FParse::Value(Line, TEXT("TrialNudge="), NudgeText);
		const double Nudge = FCString::Atod(*NudgeText);
		int32 Many = 0;
		FParse::Value(Line, TEXT("TrialCrowd="), Many);
		const bool bFirstRun = Name == TEXT("first-scene");
		bFirst = bFirstRun;
		const bool bCrowd = Name == TEXT("crowd") && Many >= 2 && Many <= Scrap::MostVehicles && bForces;
		if ((!Scenario && !bRound && !bDemolition && !bModel && !bMachines && !bCrowd && !bFirstRun) || (Nudge != 0.0 && (!bDemolition || bGroundGone)) || (!bForces && Drive != TEXT("formula")) || OutFolder.IsEmpty() || FPaths::IsRelative(OutFolder))
		{
			Scenario = nullptr;
			UE_LOG(LogTemp, Error, TEXT("Trial: wrong options: %s"), Line);
			FPlatformMisc::RequestExitWithStatus(false, 2);
			return;
		}
		FApp::SetUseFixedTimeStep(true);
		FApp::SetFixedDeltaTime(1.0 / Scrap::Data::Hertz);
		if (bRound)
		{
			Round = MakeUnique<FScrapRound>(ShotPath);
		}
		if (bDemolition)
		{
			Demolition = MakeUnique<FScrapDemolition>(ShotPath, BuildingCorner(), bGroundGone, Nudge);
		}
		if (bModel)
		{
			ModelScene = MakeUnique<FScrapModelScene>(ShotPath);
		}
		if (bMachines)
		{
			MachineScene = MakeUnique<FScrapMachineScene>(ShotPath);
		}
		if (bCrowd)
		{
			Crowd = MakeUnique<FScrapCrowd>(Many);
		}
		if (bFirstRun)
		{
			FirstRun = MakeUnique<FScrapFirstRun>(ShotPath);
		}
	}
	if (bFirst)
	{
		First = MakeUnique<FScrapFirstScene>();
		bCannon = true;
	}

	SpawnLight();
	SpawnYard(Scenario || Crowd || MachineScene);
	Shots = GetWorld()->SpawnActor<AScrapShots>();
	if (First)
	{
		Show = GetWorld()->SpawnActor<AScrapShow>();
		FString Sounds;
		if (FParse::Value(Line, TEXT("TrialSounds="), Sounds))
		{
			Show->ReadSounds(Sounds);
		}
		Times = MakeShared<FScrapTimes>(FScrapFirstScene::TimedAfter);
		GEngine->AddPerformanceDataConsumer(Times);
	}
	if (Crowd)
	{
		Crowd->Spawn(*GetWorld());
		if (APlayerController* Player = GetWorld()->GetFirstPlayerController())
		{
			Crowd->PlaceCamera(*Player);
		}
		return;
	}
	Vehicle = GetWorld()->SpawnActor<AScrapVehicle>();
	Vehicle->bScripted = Scenario != nullptr;
	Vehicle->bOrdered = Round.IsValid() || Demolition.IsValid() || ModelScene.IsValid() || MachineScene.IsValid() || FirstRun.IsValid();
	Vehicle->Build(Scrap::VehicleDesign(Scenario ? Scenario->bCannon : bCannon || MachineScene.IsValid()), bForces,
		Scenario ? FTransform::Identity : MachineScene ? FScrapMachineScene::VehicleStart() : PlayerStart());
	if (!Scenario)
	{
		Tank = GetWorld()->SpawnActor<AScrapTank>();
		// The HUD marks the one piece that counts there.
		Tank->bMarksPieces = !First;
		Tank->Build(MachineScene ? FScrapMachineScene::TankStart() : TankStart());
	}
	if (!Scenario && !MachineScene && !First)
	{
		Building = GetWorld()->SpawnActor<AScrapBuilding>();
		Building->Build(Scrap::Workshop(BuildingCorner()));
	}
	if (Scenario && bForces)
	{
		Vehicle->StartScript(*Scenario);
	}
	if (APlayerController* Player = GetWorld()->GetFirstPlayerController())
	{
		Player->Possess(Vehicle);
		Player->SetInputMode(FInputModeGameOnly());
		Player->bShowMouseCursor = false;
		if (Demolition)
		{
			Demolition->PlaceCamera(*Player);
		}
		if (ModelScene)
		{
			ModelScene->PlaceCamera(*Player, *Tank);
		}
		if (MachineScene)
		{
			MachineScene->PlaceCamera(*Player);
		}
	}
}

void AScrapGameMode::SpawnLight()
{
	UWorld* World = GetWorld();
	World->SpawnActor<ASkyAtmosphere>();
	ADirectionalLight* Sun = World->SpawnActor<ADirectionalLight>(FVector::ZeroVector, FRotator(-42.0, 58.0, 0.0));
	UDirectionalLightComponent* Light = Cast<UDirectionalLightComponent>(Sun->GetLightComponent());
	Light->SetMobility(EComponentMobility::Movable);
	if (First)
	{
		// What is given as it is made adds to the turn it is born with, and the sun of the older scenes
		// stands almost overhead. Here it is behind the player's left shoulder, as astra and rex ask.
		// Only once it is movable: before, it is refused with no more than a line in the log.
		Sun->SetActorRotation(FRotator(-42.0, 35.0, 0.0));
	}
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
	// The first scene's are mira's, as a picture's: 3c3b39, 57554f and 6e6a62.
	UMaterialInterface* Ground = ScrapShapes::Paint(this, First ? Rgb{ 0.235, 0.231, 0.224 } : Rgb{ 0.36, 0.35, 0.33 });
	UMaterialInterface* Mark = ScrapShapes::Paint(this, First ? Rgb{ 0.341, 0.333, 0.31 } : Rgb{ 0.62, 0.6, 0.55 });
	UMaterialInterface* Concrete = ScrapShapes::Paint(this, First ? Rgb{ 0.431, 0.416, 0.384 } : Rgb{ 0.55, 0.54, 0.51 });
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
	if (First)
	{
		// Farther than one sees: without it the ground ends in a black band.
		Block(FVector(0.0, 0.0, -0.55), FVector(4000.0, 4000.0, 1.0), Ground, 0.0, false);
	}
	// A line every ten metres, to feel the speed by.
	for (int32 Row = -7; Row <= 7; ++Row)
	{
		Block(FVector(Row * 10.0, 0.0, 0.01), FVector(0.25, 100.0, 0.02), Mark, 0.0, false);
	}
	if (bOpen)
	{
		if (Scenario && Scenario->bWall)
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
	if (First)
	{
		// rex's places for issue #545: a gateway on the way to the tank, and a row to feel the speed by.
		for (const FVector2D& Place : { FVector2D(-40.0, -8.0), FVector2D(-40.0, 8.0), FVector2D(-60.0, -18.0), FVector2D(-45.0, -18.0), FVector2D(-30.0, -18.0), FVector2D(-15.0, -18.0) })
		{
			Block(FVector(Place.X, Place.Y, 2.25), FVector(1.0, 1.0, 4.5), Concrete);
		}
		return;
	}
	for (int32 Post = 0; Post < 7; ++Post)
	{
		Block(FVector(-30.0 + Post * 13.0, -20.0, 1.25), FVector(0.8, 0.8, 2.5), Rust);
	}
	// The workshop's ground.
	Block(GaragePlace() / 100.0 + FVector(0.0, 0.0, 0.02), FVector(GarageReach / 50.0, GarageReach / 50.0, 0.04), Steel, 0.0, false);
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
	if (Scenario)
	{
		const double Clock = FPlatformTime::Seconds();
		if (LastClock > 0.0)
		{
			FrameTimes.Add((Clock - LastClock) * 1000.0);
		}
		LastClock = Clock;
	}
	if (Tank)
	{
		MessageLeft -= DeltaSeconds;
		if (MessageLeft <= 0.0)
		{
			Message.Empty();
		}
		// What comes off stays to be seen.
		if (First)
		{
			First->Step(*this, DeltaSeconds);
		}
		else if (!MachineScene)
		{
			CollectNear();
		}
		if (FirstRun && FirstRun->Step(*this, DeltaSeconds))
		{
			const FString Result = FirstRun->Describe(*this, bForces ? TEXT("forces") : TEXT("formula"), DescribeMachine());
			FirstRun.Reset();
			Leave(Result, TEXT("first-scene.json"));
		}
		if (Round && Round->Step(*this, DeltaSeconds))
		{
			const FString Result = Round->Describe(bForces ? TEXT("forces") : TEXT("formula"));
			Round.Reset();
			Leave(Result, TEXT("round.json"));
		}
		if (Demolition && Demolition->Step(*this, DeltaSeconds))
		{
			const FString Result = Demolition->Describe(DescribeMachine());
			Demolition.Reset();
			Leave(Result, TEXT("demolition.json"));
		}
		if (ModelScene && ModelScene->Step(*this, DeltaSeconds))
		{
			const FString Result = ModelScene->Describe();
			ModelScene.Reset();
			Leave(Result, TEXT("model.json"));
		}
		if (MachineScene && MachineScene->Step(*this, DeltaSeconds))
		{
			const FString Result = MachineScene->Describe();
			MachineScene.Reset();
			Leave(Result, TEXT("machines.json"));
		}
	}
	if (Crowd && Crowd->Step(*this, DeltaSeconds))
	{
		const FString Result = Crowd->Describe(DescribeMachine());
		Crowd.Reset();
		Leave(Result, TEXT("crowd.json"));
	}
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

FString AScrapGameMode::DescribeMachine() const
{
	constexpr double Megabyte = 1024.0 * 1024.0;
	const FPlatformMemoryStats Memory = FPlatformMemory::GetStats();
	FString All = FString::Printf(TEXT("\"start_up_s\":%.2f,\"memory_mb\":%.0f,\"peak_memory_mb\":%.0f"), StartUp, Memory.UsedPhysical / Megabyte, Memory.PeakUsedPhysical / Megabyte);
	if (Times)
	{
		// What it was really drawn at, and not what it was told.
		const FViewport* Screen = GEngine->GameViewport ? GEngine->GameViewport->Viewport : nullptr;
		const FIntPoint Size = Screen ? Screen->GetSizeXY() : FIntPoint::ZeroValue;
		All += FString::Printf(TEXT(",\"resolution\":[%d,%d],\"threads\":%s"), Size.X, Size.Y, *Times->Describe());
	}
	return All;
}

void AScrapGameMode::Leave(const FString& Result, const TCHAR* File)
{
	const bool bSaved = FFileHelper::SaveStringToFile(Result, *FPaths::Combine(OutFolder, File), FFileHelper::EEncodingOptions::ForceUTF8WithoutBOM);
	FPlatformMisc::RequestExitWithStatus(false, bSaved ? 0 : 3);
}

void AScrapGameMode::Say(const FString& What)
{
	Message = What;
	MessageLeft = MessageSeconds;
}

void AScrapGameMode::Restart()
{
	for (TActorIterator<AScrapDebris> Each(GetWorld()); Each; ++Each)
	{
		Each->Destroy();
	}
	Shots->Clear();
	Stock = Scrap::Stock();
	bGarage = false;
	SlotIndex = 0;
	Message.Empty();
	Tank->Build(TankStart());
	if (Building)
	{
		Building->Build(Scrap::Workshop(BuildingCorner()));
	}
	Vehicle->Build(Scrap::VehicleDesign(bCannon), Vehicle->IsByForces(), PlayerStart());
}

bool AScrapGameMode::PlayAgain()
{
	if (!First || !First->Rules.Restart())
	{
		return false;
	}
	Restart();
	return true;
}

void AScrapGameMode::EndPlay(const EEndPlayReason::Type Reason)
{
	if (First)
	{
		// However it ends, so that a play by hand leaves its figures too.
		UE_LOG(LogTemp, Display, TEXT("First scene: {%s,%s}"), *First->DescribeTimes(), *DescribeMachine());
	}
	if (Times)
	{
		GEngine->RemovePerformanceDataConsumer(Times);
		Times.Reset();
	}
	Super::EndPlay(Reason);
}

void AScrapGameMode::CollectNear()
{
	const FVector Middle = Vehicle->GetMiddle();
	for (TActorIterator<AScrapDebris> Each(GetWorld()); Each; ++Each)
	{
		const Scrap::Yield Found = Each->GetOffer();
		if (!Found.IsWorthATrip())
		{
			continue;
		}
		const FVector Off = Each->Nearest(Middle) - Middle;
		if (Off.Size2D() > Scrap::Data::PickupRadius * 100.0 || FMath::Abs(Off.Z) > Scrap::Data::PickupHeight * 100.0)
		{
			continue;
		}
		const int32 Before = Stock.Scrap;
		Stock.Collect(Found);
		FString Names;
		for (const std::string& Type : Found.Parts)
		{
			Names += Words(Scrap::FindType(Type).Name) + (Stock.CountOf(Type) > 0 ? TEXT(", ") : TEXT(" (no place for it: scrap), "));
		}
		Say(FString::Printf(TEXT("Collected: %s%d scrap"), *Names, Stock.Scrap - Before));
		Each->Destroy();
	}
}

bool AScrapGameMode::CanOpenGarage() const
{
	return FVector::Dist2D(Vehicle->GetMiddle(), GaragePlace()) <= GarageReach && Vehicle->GetSpeed() <= GarageSpeed;
}

void AScrapGameMode::ToggleGarage()
{
	if (bGarage || CanOpenGarage())
	{
		bGarage = !bGarage;
	}
	else
	{
		Say(TEXT("Stop on the blue ground to open the workshop"));
	}
}

void AScrapGameMode::PickSlot(int32 By)
{
	const int32 Count = static_cast<int32>(Scrap::VehicleSlots().size());
	SlotIndex = (SlotIndex + By + Count) % Count;
}

std::vector<std::string> AScrapGameMode::GetChoices() const
{
	std::vector<std::string> Found;
	for (const Scrap::Placement& One : GetSlot().Takes)
	{
		if (Stock.CountOf(One.Type) > 0)
		{
			Found.push_back(One.Type);
		}
	}
	return Found;
}

bool AScrapGameMode::MountChoice(int32 Index)
{
	const std::vector<std::string> Choices = GetChoices();
	std::vector<Scrap::Placement> Design = Scrap::DesignOf(Vehicle->GetDriving()->Machine);
	if (!bGarage || Index < 0 || Index >= static_cast<int32>(Choices.size()) || !Stock.Mount(Design, GetSlot(), Choices[Index]))
	{
		return false;
	}
	Vehicle->Rebuild(Design, Vehicle->IsByForces());
	Say(FString::Printf(TEXT("Mounted: %s"), *Words(Scrap::FindType(Choices[Index]).Name)));
	return true;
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
	FString Took = TEXT("ms\n");
	for (const double Each : FrameTimes)
	{
		Took += FString::Printf(TEXT("%.3f\n"), Each);
	}
	// result.json says the run finished, so it goes last.
	const bool bSaved = Save(TEXT("frames.csv"), FString::Join(Lines, TEXT("\n")) + TEXT("\n")) && Save(TEXT("times.csv"), Took) && Save(TEXT("result.json"), Result);
	FPlatformMisc::RequestExitWithStatus(false, bSaved ? 0 : 3);
}
