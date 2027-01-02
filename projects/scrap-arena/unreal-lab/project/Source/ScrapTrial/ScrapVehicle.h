#pragma once

#include "CoreMinimal.h"
#include "GameFramework/Pawn.h"
#include "Rules/Driving.h"
#include "Rules/WheelForces.h"
#include "ScrapVehicle.generated.h"

class APlayerController;
class UBoxComponent;
class UCameraComponent;
class UInstancedStaticMeshComponent;
class USpringArmComponent;

/** Where it was after one sixtieth of a second of a scripted drive. */
struct FScrapFrame
{
	FTransform Pose;
};

/**
 * The vehicle, driven in one of two ways.
 *
 * By the game's own formula (Rules/Driving.h): one step for each sixtieth of a
 * second whatever the frame rate. Its box is swept over flat ground and slides
 * along what it meets, as the Godot game's does.
 *
 * By forces (Rules/WheelForces.h): its box is a loose Chaos body that our wheels
 * hold up and push, on the physics thread, in steps of one length. The rules say
 * what it weighs and how fast it may go; Chaos does the rest.
 */
UCLASS()
class AScrapVehicle : public APawn
{
	GENERATED_BODY()

public:
	AScrapVehicle();
	virtual void Tick(float DeltaSeconds) override;

	/** Whole again and at rest, where InStart says. */
	void Build(bool bInCannon, bool bInForces, const FTransform& InStart);
	/** -1 the left wheels, 1 the right ones, 0 all. */
	void LoseSide(int32 Side);
	/** One step by the formula. Throttle 1 is forwards, steer 1 to the left. */
	void Advance(double InThrottle, double InSteer);

	const Scrap::Driving* GetDriving() const { return Driving.Get(); }
	/** Where the body that collides is, not where the formula wants it. */
	FTransform MeasuredPose() const;
	int32 GetLooseCount() const { return LooseCount; }
	bool HasCannon() const { return bCannon; }
	bool IsByForces() const { return bForces; }
	/** Metres a second over the ground. */
	double GetSpeed() const;

	/** By forces, a scripted drive runs on the physics thread, where its steps are. */
	void StartScript(const Scrap::Scenario& Play);
	/** Every frame of it so far. */
	TArray<FScrapFrame> GetScriptFrames();
	virtual void EndPlay(const EEndPlayReason::Type Reason) override;
	virtual void AsyncPhysicsTickActor(float DeltaTime, float SimTime) override;

	/** The game mode calls Advance itself, and the keys do nothing. */
	bool bScripted = false;

private:
	void ReadKeys(const APlayerController* Player);
	void Came(const Scrap::Lost& Off);
	void FitHull();
	void Move(const FVector& Target, const FQuat& Turned);
	void Draw();
	/** Gives the loose body the mass, and the wheels, it has now. */
	void FitForces();
	/** Looks for the ground under each wheel. */
	void FeelGround();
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

	/** Shared with the physics thread, under Guard. */
	FCriticalSection Guard;
	Scrap::WheelForces Forces;
	std::vector<Scrap::Ground> Under;
	double ForceThrottle = 0.0;
	double ForceSteer = 0.0;
	FVector CentreOffset = FVector::ZeroVector;
	const Scrap::Scenario* Script = nullptr;
	int32 ScriptStep = 0;
	TArray<FScrapFrame> ScriptFrames;
	bool bPushing = false;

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
	bool bForces = false;
};
