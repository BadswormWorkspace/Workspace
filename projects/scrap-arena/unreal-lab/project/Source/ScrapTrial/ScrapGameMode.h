#pragma once

#include "CoreMinimal.h"
#include "GameFramework/GameModeBase.h"
#include "Rules/Salvage.h"
#include "ScrapGameMode.generated.h"

class AScrapBuilding;
class AScrapShots;
class AScrapShow;
class AScrapTank;
class AScrapVehicle;
class FScrapCrowd;
class FScrapDemolition;
class FScrapFirstRun;
class FScrapFirstScene;
class FScrapMachineScene;
class FScrapModelScene;
class FScrapRound;
class FScrapTimes;

/**
 * Without options it opens the yard for a player. With these it plays one of the
 * scenarios of scenarios.json on open ground, leaves frames.csv and result.json
 * for check.mjs and how long each frame took in times.csv, and quits:
 *
 *   -TrialScenario=<name>  -TrialOut=<absolute folder>   optional: -TrialShot=<png>
 *
 * -TrialScenario=round plays the round by itself in the player's yard (ScrapRound.h)
 * and leaves round.json for check-round.mjs.
 *
 * -TrialScenario=demolition brings the building down by itself (ScrapDemolition.h)
 * and leaves demolition.json for check-demolition.mjs. -TrialScenario=ground-gone is its
 * control: the whole ground storey goes at once.
 *
 * -TrialScenario=model looks at the tank's cannon before and after a hit (ScrapModelScene.h)
 * and leaves model.json for check-model.mjs. -TrialModels=<degrees>, in any scene, draws the
 * imported shapes where there are some, turned by that much (ScrapModels.h).
 *
 * -TrialScenario=machines looks at both machines, drives the vehicle, fires at both and cuts
 * the tank's turret off (ScrapMachineScene.h), and leaves machines.json for check-machines.mjs.
 * Only with -TrialDrive=formula: its wheels then stand where the rules put them, without springs.
 *
 * -TrialScenario=crowd -TrialCrowd=8 plays that many vehicles at once (ScrapCrowd.h)
 * and leaves crowd.json for check-crowd.mjs.
 *
 * -TrialSounds=<folder> is where the first scene's sounds are, and -TrialColours gives the real shapes
 * of -TrialModels mira's colours.
 * -TrialFirstScene opens the first scene for a player (issue #545, ScrapFirstScene.h): a yard of its
 * own, a beginning and an end, without the workshop. -TrialScenario=first-scene plays it by itself
 * (ScrapFirstRun.h) and leaves first-scene.json for check-first-scene.mjs.
 *
 * -TrialCannon gives a player the heavy cannon from the start.
 *
 * -TrialDrive=formula or forces says how the vehicle drives: by forces without it.
 *
 * Exit code 0 when it reached the end, 2 on a wrong option, 3 when it could not write.
 */
UCLASS()
class AScrapGameMode : public AGameModeBase
{
	GENERATED_BODY()

public:
	AScrapGameMode();
	// Hot reload's own constructor: declared here, or it would need all of what it points to.
	AScrapGameMode(FVTableHelper& Helper);
	virtual ~AScrapGameMode() override;
	virtual void StartPlay() override;
	virtual void Tick(float DeltaSeconds) override;
	virtual void EndPlay(const EEndPlayReason::Type Reason) override;

	/** The first vehicle, a whole tank, and nothing collected. */
	void Restart();
	/** What Enter does in the first scene, whoever plays it. False, and nothing changes, while it cannot. */
	bool PlayAgain();
	/** It opens only on its own ground, standing still. */
	void ToggleGarage();
	bool IsGarageOpen() const { return bGarage; }
	bool CanOpenGarage() const;
	/** So many slots further, or back. */
	void PickSlot(int32 By);
	/** The collected parts that go in the slot, by their ids. */
	std::vector<std::string> GetChoices() const;
	bool MountChoice(int32 Index);

	const Scrap::Slot& GetSlot() const { return Scrap::VehicleSlots()[SlotIndex]; }
	const Scrap::Stock& GetStock() const { return Stock; }
	const FString& GetMessage() const { return Message; }
	AScrapShots* GetShots() const { return Shots; }
	/** The first scene's effects and sounds. */
	AScrapShow* GetShow() const { return Show; }
	AScrapTank* GetTank() const { return Tank; }
	AScrapVehicle* GetVehicle() const { return Vehicle; }
	/** Not in the first scene. */
	AScrapBuilding* GetBuilding() const { return Building; }
	/** Nothing in the trial's other scenes. */
	FScrapFirstScene* GetFirstScene() const { return First.Get(); }
	/** Nothing, but in the scene with many vehicles. */
	FScrapCrowd* GetCrowd() const { return Crowd.Get(); }
	/** It plays by itself under its own camera, and nobody drives. */
	bool IsOnlyWatched() const { return Demolition.IsValid() || ModelScene.IsValid() || MachineScene.IsValid(); }
	/** The vehicle, in the one scene where shells strike it alone; nothing in the others. */
	AScrapVehicle* GetTarget() const { return MachineScene.IsValid() ? GetVehicle() : nullptr; }
	/** The building's far left corner, in the game's metres. */
	static Scrap::Vec BuildingCorner();
	/** The middle of the workshop's ground. */
	static FVector GaragePlace();

private:
	/** Takes what the vehicle is close to, as arena.gd does. */
	void CollectNear();
	void Say(const FString& What);
	void SpawnLight();
	void SpawnYard(bool bOpen);
	FTransform PlayerStart() const;
	/** As JSON fields for the scenes that are timed: how long it took to start, its memory and, in the first scene, its size and its times apart. */
	FString DescribeMachine() const;
	void Play();
	/** By forces the vehicle plays it, and this waits for the end. */
	void Watch();
	void Note(const FString& Phase, const FTransform& Pose);
	void Lose();
	void Finish();
	/** Writes what a scripted run noted, and quits. */
	void Leave(const FString& Result, const TCHAR* File);

	UPROPERTY()
	TObjectPtr<AScrapVehicle> Vehicle;
	UPROPERTY()
	TObjectPtr<AScrapTank> Tank;
	UPROPERTY()
	TObjectPtr<AScrapShots> Shots;
	UPROPERTY()
	TObjectPtr<AScrapShow> Show;
	UPROPERTY()
	TObjectPtr<AScrapBuilding> Building;

	Scrap::Stock Stock;
	int32 SlotIndex = 0;
	bool bGarage = false;
	FString Message;
	double MessageLeft = 0.0;
	TUniquePtr<FScrapRound> Round;
	TUniquePtr<FScrapDemolition> Demolition;
	TUniquePtr<FScrapModelScene> ModelScene;
	TUniquePtr<FScrapMachineScene> MachineScene;
	TUniquePtr<FScrapCrowd> Crowd;
	TUniquePtr<FScrapFirstScene> First;
	TUniquePtr<FScrapFirstRun> FirstRun;
	TSharedPtr<FScrapTimes> Times;
	double StartUp = 0.0;
	bool bCannon = false;

	const Scrap::Scenario* Scenario = nullptr;
	FString OutFolder;
	FString ShotPath;
	TArray<FString> Lines;
	/** In ms by the real clock, not the game's fixed step: all of them, the first slow ones too. */
	TArray<double> FrameTimes;
	double LastClock = 0.0;
	int32 Frame = 0;
	int32 PhaseIndex = 0;
	int32 PhaseFrame = 0;
	bool bForces = true;
	bool bLost = false;
	bool bShot = false;
};
