#pragma once

#include "CoreMinimal.h"
#include "GameFramework/Pawn.h"
#include "Rules/Crowd.h"
#include "Rules/Driving.h"
#include "Rules/GunnerSeat.h"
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

	/** From behind the machine into its gunner's seat, or back, at once. The crosshair stays on its point. */
	void ChangeView();
	/** Whether the view is from the seat now. The choice stays when the machine is built again. */
	bool IsInSeat() const;
	const Scrap::GunnerSeat::Seat& GetSeat() const { return Seat; }
	FVector GetEye() const;
	/** What the middle of the screen points at. */
	FVector GetCrosshairPoint() const;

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
	/** Puts the camera in the seat or behind the machine, whichever the view is. */
	void PlaceView();
	/** How much of a way the eye can go before it meets something, in cm. */
	double FreeWay(const FVector& From, const FVector& Way, double Long) const;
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
	Scrap::GunnerSeat::Seat Seat;
	/** The player's choice. */
	bool bSeat = false;
	/** Where the camera stands behind the machine, over its origin, in cm. */
	double Pivot = 0.0;
	/** How far the eye is from its place after a step, in metres, and how high the machine was drawn last. */
	double StepLag = 0.0;
	double LastHeight = 0.0;
	/** How far a wall lets the eye be to the left, in metres. */
	double SeatAside = 0.0;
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
