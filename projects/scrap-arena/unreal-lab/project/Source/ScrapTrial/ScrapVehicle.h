#pragma once

#include "CoreMinimal.h"
#include "GameFramework/Pawn.h"
#include "Rules/Driving.h"
#include "ScrapVehicle.generated.h"

class APlayerController;
class UBoxComponent;
class UCameraComponent;
class UInstancedStaticMeshComponent;
class USpringArmComponent;

/**
 * The vehicle, driven by the game's own formula (Rules/Driving.h), one step for
 * each sixtieth of a second whatever the frame rate. Its box is swept over flat
 * ground and slides along what it meets, as the Godot game's does.
 */
UCLASS()
class AScrapVehicle : public APawn
{
	GENERATED_BODY()

public:
	AScrapVehicle();
	virtual void Tick(float DeltaSeconds) override;

	/** Whole again and at rest, where InStart says. */
	void Build(bool bInCannon, const FTransform& InStart);
	/** -1 the left wheels, 1 the right ones, 0 all. */
	void LoseSide(int32 Side);
	/** One step. Throttle 1 is forwards, steer 1 to the left. */
	void Advance(double InThrottle, double InSteer);

	const Scrap::Driving* GetDriving() const { return Driving.Get(); }
	/** Where the body that collides is, not where the formula wants it. */
	FTransform MeasuredPose() const;
	int32 GetLooseCount() const { return LooseCount; }
	bool HasCannon() const { return bCannon; }

	/** The game mode calls Advance itself, and the keys do nothing. */
	bool bScripted = false;

private:
	void ReadKeys(const APlayerController* Player);
	void Came(const Scrap::Lost& Off);
	void FitHull();
	void Move(const FVector& Target, const FQuat& Turned);
	void Draw();
	/** Draws it this far between the last two steps. */
	void Show(double Share);

	UPROPERTY()
	TObjectPtr<UBoxComponent> Hull;
	/** What is drawn. It moves between two steps, so it does not follow the hull. */
	UPROPERTY()
	TObjectPtr<USceneComponent> Body;
	UPROPERTY()
	TObjectPtr<USpringArmComponent> Arm;
	UPROPERTY()
	TObjectPtr<UCameraComponent> Camera;

	/** The cubes of each part still on it. The actor owns the components. */
	TMap<const Scrap::Part*, UInstancedStaticMeshComponent*> Drawn;
	TUniquePtr<Scrap::Driving> Driving;

	FTransform Start;
	FTransform Pose;
	FTransform LastPose;
	/** From the vehicle's origin, on the ground, to the middle of its box. */
	FVector HullOffset = FVector::ZeroVector;
	double FallSpeed = 0.0;
	/** Metres its wheels have rolled, now and a step ago. */
	double Rolled = 0.0;
	double LastRolled = 0.0;
	double LastSteer = 0.0;
	/** Seconds not yet stepped. */
	double Waiting = 0.0;
	double ViewYaw = 0.0;
	double ViewPitch = 0.0;
	double Throttle = 0.0;
	double Steer = 0.0;
	int32 LooseCount = 0;
	bool bCannon = false;
};
