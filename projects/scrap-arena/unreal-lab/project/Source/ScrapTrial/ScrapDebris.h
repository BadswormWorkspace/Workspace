#pragma once

#include "CoreMinimal.h"
#include "GameFramework/Actor.h"
#include "Rules/Types.h"
#include "ScrapDebris.generated.h"

/** One cube of something loose: its kind, and its cell in the machine it was on. */
struct FScrapCube
{
	const Scrap::PartType* Type = nullptr;
	Scrap::Cell At;
};

/**
 * What came off a machine, in one piece: the rules say what, Chaos moves it. In
 * this window it does not stop the vehicle, which drives through it.
 */
UCLASS()
class AScrapDebris : public AActor
{
	GENERATED_BODY()

public:
	/** Pose is the machine's, and Velocity in cm/s. Seconds is how long it lasts, 0 for ever. */
	static AScrapDebris* Drop(UWorld* World, const FTransform& Pose, const TArray<FScrapCube>& Cubes, const FVector& Velocity, float Seconds);
};
