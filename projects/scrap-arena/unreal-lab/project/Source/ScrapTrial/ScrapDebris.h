#pragma once

#include "CoreMinimal.h"
#include "GameFramework/Actor.h"
#include "Rules/Salvage.h"
#include "ScrapDebris.generated.h"

class UBoxComponent;
class UInstancedStaticMeshComponent;

/** One cube of something loose: its kind, its cell in the machine it was on, its cell in its part and that part's facing. */
struct FScrapCube
{
	const Scrap::PartType* Type = nullptr;
	Scrap::Cell At;
	Scrap::Cell Offset;
	Scrap::Cell Facing;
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
	 * pieces that stay. Returns one entry for each of Off.Groups, in the same order:
	 * null where that piece had no cubes left, so who reads the list must look.
	 */
	static TArray<AScrapDebris*> DropAll(UWorld* World, const FTransform& Pose, const Scrap::Lost& Off, const FVector& Velocity, const FVector& Push);

	/** Says what it gives, and marks it when that is something, unless it is told not to. */
	void Offer(const Scrap::Yield& Gives, bool bMark = true);
	const Scrap::Yield& GetOffer() const { return Offered; }
	/** Its cube nearest to a place, across the ground. */
	FVector Nearest(const FVector& To) const;
	/** The height of its lowest cube's middle. */
	double Lowest() const;

	/** Whether it is a single cube that broke off, gone in seconds. */
	bool IsFragment() const { return bFragment; }
	bool Has(const std::string& Type) const;
	/** Its cubes, the bodies that move them and what is drawn of them, as one JSON object. */
	FString Describe() const;

private:
	struct FDrawn
	{
		UInstancedStaticMeshComponent* Boxes = nullptr;
		/** In the order of the boxes: which of LooseCubes each is. */
		TArray<int32> Which;
	};
	/** The same order for these three. */
	TArray<FScrapCube> LooseCubes;
	TArray<UBoxComponent*> Bodies;
	TArray<FVector> Places;
	TArray<FDrawn> Drawn;
	bool bFragment = false;
	Scrap::Yield Offered;
	UPROPERTY()
	TObjectPtr<UInstancedStaticMeshComponent> Mark;
	double Seen = 0.0;
};
