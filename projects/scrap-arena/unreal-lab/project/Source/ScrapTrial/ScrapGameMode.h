#pragma once

#include "CoreMinimal.h"
#include "GameFramework/GameModeBase.h"
#include "Rules/Salvage.h"
#include "ScrapGameMode.generated.h"

class AScrapShots;
class AScrapTank;
class AScrapVehicle;
class FScrapRound;

/**
 * Without options it opens the yard for a player. With these it plays one of the
 * scenarios of scenarios.json on open ground, leaves frames.csv and result.json
 * for check.mjs, and quits:
 *
 *   -TrialScenario=<name>  -TrialOut=<absolute folder>   optional: -TrialShot=<png>
 *
 * -TrialScenario=round plays the round by itself in the player's yard (ScrapRound.h)
 * and leaves round.json for check-round.mjs.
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
	// Hot reload's own constructor: declared here, or it would need all of FScrapRound.
	AScrapGameMode(FVTableHelper& Helper);
	virtual ~AScrapGameMode() override;
	virtual void StartPlay() override;
	virtual void Tick(float DeltaSeconds) override;

	/** The first vehicle, a whole tank, and nothing collected. */
	void Restart();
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
	AScrapTank* GetTank() const { return Tank; }
	AScrapVehicle* GetVehicle() const { return Vehicle; }
	/** The middle of the workshop's ground. */
	static FVector GaragePlace();

private:
	/** Takes what the vehicle is close to, as arena.gd does. */
	void CollectNear();
	void Say(const FString& What);
	void SpawnLight();
	void SpawnYard(bool bOpen);
	void Play();
	/** By forces the vehicle plays it, and this waits for the end. */
	void Watch();
	void Note(const FString& Phase, const FTransform& Pose);
	void Lose();
	void Finish();

	UPROPERTY()
	TObjectPtr<AScrapVehicle> Vehicle;
	UPROPERTY()
	TObjectPtr<AScrapTank> Tank;
	UPROPERTY()
	TObjectPtr<AScrapShots> Shots;

	Scrap::Stock Stock;
	int32 SlotIndex = 0;
	bool bGarage = false;
	FString Message;
	double MessageLeft = 0.0;
	TUniquePtr<FScrapRound> Round;

	const Scrap::Scenario* Scenario = nullptr;
	FString OutFolder;
	FString ShotPath;
	TArray<FString> Lines;
	int32 Frame = 0;
	int32 PhaseIndex = 0;
	int32 PhaseFrame = 0;
	bool bForces = true;
	bool bLost = false;
	bool bShot = false;
};
