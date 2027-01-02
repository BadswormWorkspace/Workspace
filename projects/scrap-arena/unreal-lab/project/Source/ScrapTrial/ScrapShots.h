#pragma once

#include "CoreMinimal.h"
#include "GameFramework/Actor.h"
#include "Rules/Structure.h"
#include "ScrapShots.generated.h"

class UInstancedStaticMeshComponent;

/**
 * Every shot in flight, as projectile_system.gd: straight lines that the whole path
 * of each frame is searched along, so that none passes through anything. The blast
 * of a shell strikes the tank it lands on, and every cube of the building in its
 * reach; not a tank beside it, which is less than the game does. A vehicle is struck
 * only in the scene with many of them (ScrapCrowd.h), and only where the shell lands.
 */
UCLASS()
class AScrapShots : public AActor
{
	GENERATED_BODY()

public:
	AScrapShots();
	virtual void Tick(float DeltaSeconds) override;

	void Fire(const FVector& From, const FVector& Direction, const Scrap::PartType& Gun, const AActor* Shooter);
	void Clear();
	int32 GetFired() const { return Fired; }
	/** How many landed on the tank or on a vehicle, and on loose pieces. */
	int32 GetStruck() const { return Struck; }
	int32 GetStopped() const { return Stopped; }

private:
	struct FShot
	{
		FVector At = FVector::ZeroVector;
		FVector Velocity = FVector::ZeroVector;
		double Blow = 0.0;
		Scrap::Explosion Blast;
		double Age = 0.0;
		TWeakObjectPtr<const AActor> Shooter;
	};
	bool Fly(FShot& Shot, double Seconds);

	UPROPERTY()
	TObjectPtr<UInstancedStaticMeshComponent> Balls;
	TArray<FShot> Shots;
	int32 Fired = 0;
	int32 Struck = 0;
	int32 Stopped = 0;
};
