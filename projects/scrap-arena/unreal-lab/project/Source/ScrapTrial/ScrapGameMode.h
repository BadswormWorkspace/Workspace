#pragma once

#include "CoreMinimal.h"
#include "GameFramework/GameModeBase.h"
#include "Rules/Types.h"
#include "ScrapGameMode.generated.h"

class AScrapVehicle;

/**
 * Without options it opens the yard for a player. With these it plays one of the
 * scenarios of scenarios.json on open ground, leaves frames.csv and result.json
 * for check.mjs, and quits:
 *
 *   -TrialScenario=<name>  -TrialOut=<absolute folder>   optional: -TrialShot=<png>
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
	virtual void StartPlay() override;
	virtual void Tick(float DeltaSeconds) override;

private:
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
