#pragma once

#include "CoreMinimal.h"
#include "GameFramework/Pawn.h"
#include "Rules/Crowd.h"
#include "Rules/Driving.h"
#include "Rules/Gun.h"
#include "Rules/WheelForces.h"
#include "ScrapShapes.h"
#include "ScrapVehicle.generated.h"

class APlayerController;
class UBoxComponent;
class UCameraComponent;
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
	void Build(const std::vector<Scrap::Placement>& InDesign, bool bInForces, const FTransform& InStart);
	/** The same where it stands, level, and the view does not move. */
	void Rebuild(const std::vector<Scrap::Placement>& InDesign, bool bInForces);
	/** -1 the left wheels, 1 the right ones, 0 all. */
	void LoseSide(int32 Side);
	/** One step by the formula. Throttle 1 is forwards, steer 1 to the left. */
	void Advance(double InThrottle, double InSteer);

	const Scrap::Driving* GetDriving() const { return Driving.Get(); }
	const FScrapDrawing& GetDrawing() const { return Drawing; }
	/** Where it was last drawn, and how many metres its wheels had rolled there. */
	FTransform GetDrawnPose() const;
	double GetDrawnMetres() const { return DrawnMetres; }
	/** Where the body that collides is, not where the formula wants it. */
	FTransform MeasuredPose() const;
	int32 GetLooseCount() const { return LooseCount; }
	bool IsByForces() const { return bForces; }
	/** Metres a second over the ground. */
	double GetSpeed() const;

	/** The middle of its standing cubes. */
	FVector GetMiddle() const;
	/** Whether the gun may fire where it is aimed. */
	bool CanFire() const { return bCanFire; }
	/** Whether it could once its joint has turned there, or why not. */
	Scrap::Reach GetReach() const { return GunReach; }
	/** How much of the time between two shots has gone by, 0 to 1: at 1 it is ready. */
	double GetReadiness() const { return 1.0 - Reload / ReloadWhole; }

	/** Whether a way through the world meets a cube of it, and where. */
	bool Meets(const FVector& From, const FVector& To, Scrap::Entry& Out) const;
	/**
	 * A shot that lands there: its blow, then its blast, as on the tank. False when that
	 * took its core: then nothing of it is left, and it waits to be built again.
	 */
	bool Strike(const Scrap::Entry& Where, const FVector& Direction, double Blow, double Blast);

	/** What to do from now on, in place of the keys. */
	void Order(double InThrottle, double InSteer, const FVector& InAim, bool bInFire);

	/** By forces, a scripted drive runs on the physics thread, where its steps are. */
	void StartScript(const Scrap::Scenario& Play);
	/** Every frame of it so far. */
	TArray<FScrapFrame> GetScriptFrames();
	virtual void EndPlay(const EEndPlayReason::Type Reason) override;
	virtual void AsyncPhysicsTickActor(float DeltaTime, float SimTime) override;

	/** The game mode calls Advance itself, and the keys do nothing. */
	bool bScripted = false;
	/** It follows Order, and the keys do nothing. */
	bool bOrdered = false;

private:
	/** Aims where the middle of the screen points. */
	void LookAhead();
	/** Turns the joint to the aim, and fires when it may. */
	void WorkTheGun(double Seconds);
	void ReadKeys(const APlayerController* Player);
	void ReadMouse(const APlayerController* Player);
	void Came(const Scrap::Lost& Off);
	void SendOff(const Scrap::Lost& Off, const FVector& Push);
	void Refit();
	void FitHull();
	void Move(const FVector& Target, const FQuat& Turned);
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

	FScrapDrawing Drawing;
	/** As it was last built. */
	std::vector<Scrap::Placement> Design;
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
	double DrawnMetres = 0.0;
	double LastSteer = 0.0;
	/** Seconds not yet stepped. */
	double Waiting = 0.0;
	double ViewYaw = 0.0;
	double ViewPitch = 0.0;
	double Throttle = 0.0;
	double Steer = 0.0;
	int32 LooseCount = 0;
	FVector AimPoint = FVector::ZeroVector;
	/** How far the joint under the gun has turned, in the rules' radians. */
	double GunAngle = 0.0;
	/** Seconds until it may fire again. */
	double Reload = 0.0;
	/** How long that was after the last shot. */
	double ReloadWhole = 1.0;
	bool bFire = false;
	bool bCanFire = false;
	Scrap::Reach GunReach = Scrap::Reach::Ok;
	bool bForces = false;
};
