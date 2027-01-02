#pragma once

#include "CoreMinimal.h"
#include "GameFramework/GameModeBase.h"
#include "LabG1GameMode.generated.h"

class ALabG1Vehicle;

/**
 * Plays one scenario of gate G1 and quits, leaving result.json and frames.csv
 * for check.mjs. Options on the command line:
 *
 *   -G1Scenario=drive|remove|burst  -G1Out=<absolute folder>  -G1Mass=<kg>
 *   optional: -G1Torque=  -G1Spring=  -G1Shot=<png>
 *
 * Exit code 0 when it reached the end, 2 on a wrong option.
 */
UCLASS()
class ALabG1GameMode : public AGameModeBase
{
	GENERATED_BODY()

public:
	ALabG1GameMode();
	virtual void StartPlay() override;
	virtual void Tick(float DeltaSeconds) override;

private:
	void SpawnFloor();
	void SpawnVehicles(int32 Count);
	void SpawnView();
	void LoseWheels();
	void Record(const FString& Body, const FVector& Location, float DeltaSeconds);
	void Finish();
	const TCHAR* Phase() const;

	UPROPERTY()
	TArray<TObjectPtr<ALabG1Vehicle>> Vehicles;

	FString Scenario;
	FString OutFolder;
	FString ShotPath;
	double Mass = 320.0;
	double Torque = 200.0;
	double Spring = 100.0;

	int32 Frame = 0;
	double Seconds = 0.0;
	bool bRunning = false;
	TArray<FString> Lines;
	TArray<int32> RemovalFrames;
	TMap<FString, FVector> LastLocation;
	TMap<FString, double> LastSpeed;
};
