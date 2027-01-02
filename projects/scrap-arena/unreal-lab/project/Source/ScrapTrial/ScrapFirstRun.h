#pragma once

#include "CoreMinimal.h"

class AScrapDebris;
class AScrapGameMode;

/**
 * Plays the first scene by itself, to both its ends, as a player would: with the vehicle's own
 * wheels and gun, and what Enter does. It goes into the gunner's seat and back, aims at the ground
 * too near for the gun, drives up, fires at the core until the scene fails, and plays again; then it
 * cuts the turret off, collects it and plays again. The losing comes first, so that it is seen even
 * if the turret cannot be collected where it falls. Each step has a time limit; the first one missed
 * ends it. It notes what it sees and judges nothing: check-first-scene.mjs does.
 */
class FScrapFirstRun
{
public:
	/** With a path ending in .png it takes pictures, each with its step in the name. */
	explicit FScrapFirstRun(const FString& InPicture);

	/** One frame. True when it is over. */
	bool Step(AScrapGameMode& Mode, double Seconds);
	FString Describe(const AScrapGameMode& Mode, const FString& Way, const FString& Machine) const;

private:
	enum class EStep : uint8 { Start, Seat, TooNear, Approach, Core, Failed, Again, Cut, Collect, Done, Over };

	void Next(EStep To);
	/** What plays again has to put back. */
	void NoteStart(const AScrapGameMode& Mode, const TCHAR* Name);
	/** Where it goes for the turret: straight to it, and when that does not do, along both sides of the tank. */
	void DriveToTurret(const AScrapGameMode& Mode, const AScrapDebris& Turret, double Seconds, double& Throttle, double& Steer);
	void Picture(const TCHAR* Name) const;

	FString PicturePath;
	bool bFlashSeen = false;
	EStep Now = EStep::Start;
	double InStep = 0.0;
	double Total = 0.0;
	FString Notes;
	FString Stopped;
	FVector Start = FVector::ZeroVector;
	int32 ShotsBefore = 0;
	/** What the crosshair was on before the view changed. */
	FVector SeenPoint = FVector::ZeroVector;
	/** When, after the turret was collected, the scene could be played again. Not yet: -1. */
	double MayRestartAt = -1.0;
	/** How often the scene was played again. */
	int32 Again = 0;

	/** Of the ways to the turret: which one, and for how long. */
	int32 WayNow = 0;
	double OnWay = 0.0;
	/** The side of the tank the turret lies nearer to: 1 to its right. */
	double Side = 1.0;
	/** The nearest the vehicle's middle came to it across the ground, and how far apart in height then, in metres. */
	double Nearest = 1000.0;
	double NearestUp = 0.0;
};
