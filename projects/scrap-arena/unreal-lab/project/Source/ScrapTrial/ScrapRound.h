#pragma once

#include "CoreMinimal.h"
#include "Rules/Salvage.h"

class AScrapGameMode;

/**
 * Plays the round by itself, as a player would: with the vehicle's own wheels and
 * gun, and the workshop's own steps. It drives near the tank, cuts its turret off,
 * waits for it to fall, collects it, goes to the workshop, mounts the cannon and
 * fires it at the tank until the core goes. Each step has a time limit; the first
 * one missed ends it. It notes what it sees and judges nothing: check-round.mjs does.
 */
class FScrapRound
{
public:
	/** With a path ending in .png it takes pictures, each with its step in the name. */
	explicit FScrapRound(const FString& InPicture);

	/** One frame. True when it is over. */
	bool Step(AScrapGameMode& Mode, double Seconds);
	FString Describe(const FString& Way) const;

	/** How to drive to a place at most this fast, in metres a second, from where the vehicle is. */
	static void DriveTo(const FTransform& Pose, double Speed, const FVector& Place, double Fastest, double& Throttle, double& Steer);

private:
	enum class EStep : uint8 { Approach, Cut, Fall, Collect, BackOff, Return, Workshop, Kill, Look, Over };

	void Next(EStep To);
	/** How many shots so far, and where they landed. */
	void NoteShots(const AScrapGameMode& Mode, const TCHAR* Name);
	void Picture(const TCHAR* Name) const;

	FString PicturePath;
	EStep Now = EStep::Approach;
	double InStep = 0.0;
	double Total = 0.0;
	int32 Frames = 0;
	FString Notes;
	FString Failed;
	FTransform Pose;
	double Speed = 0.0;
	double StillFor = 0.0;
	double Deepest = 0.0;
	/** Shots lost on loose pieces before this try at the core, and how often it changed side. */
	int32 StoppedBefore = 0;
	int32 Sides = 0;
};
