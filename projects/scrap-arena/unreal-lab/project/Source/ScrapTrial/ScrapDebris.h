#pragma once

#include "CoreMinimal.h"
#include "GameFramework/Actor.h"
#include "Rules/Salvage.h"
#include "ScrapDebris.generated.h"

class UInstancedStaticMeshComponent;

/** One cube of something loose: its kind, and its cell in the machine it was on. */
struct FScrapCube
{
	const Scrap::PartType* Type = nullptr;
	Scrap::Cell At;
};

/**
 * What came off a machine, in one piece: the rules say what, Chaos moves it. It
 * does not stop the vehicle, which drives through it. A piece worth a trip has a
 * mark over it: green for parts, yellow for scrap.
 */
UCLASS()
class AScrapDebris : public AActor
{
	GENERATED_BODY()

public:
	AScrapDebris();
	virtual void Tick(float DeltaSeconds) override;

	/** Pose is the machine's, and Velocity in cm/s. Seconds is how long it lasts, 0 for ever. */
	static AScrapDebris* Drop(UWorld* World, const FTransform& Pose, const TArray<FScrapCube>& Cubes, const FVector& Velocity, float Seconds);
	/**
	 * All that a blow took off: single cubes, pushed by it and gone in seconds, and
	 * pieces that stay. Returns one actor for each piece of Off, or nothing where it
	 * had no cubes left.
	 */
	static TArray<AScrapDebris*> DropAll(UWorld* World, const FTransform& Pose, const Scrap::Lost& Off, const FVector& Velocity, const FVector& Push);

	/** Says what it gives, and marks it when that is something. */
	void Offer(const Scrap::Yield& Gives);
	const Scrap::Yield& GetOffer() const { return Offered; }
	/** Its cube nearest to a place, across the ground. */
	FVector Nearest(const FVector& To) const;
	/** The height of its lowest cube's middle. */
	double Lowest() const;

private:
	TArray<FVector> Places;
	Scrap::Yield Offered;
	UPROPERTY()
	TObjectPtr<UInstancedStaticMeshComponent> Mark;
	double Seen = 0.0;
};
