#pragma once

#include "CoreMinimal.h"

class AScrapGameMode;

/**
 * Plays the first scene by itself, to both its ends, as a player would: with the vehicle's own
 * wheels and gun, and what Enter does. It aims at the ground too near for the gun, drives up, cuts
 * the turret off, collects it and plays again; then it fires at the core until the scene fails, and
 * plays again. Each step has a time limit; the first one missed ends it. It notes what it sees
 * and judges nothing: check-first-scene.mjs does.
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
	enum class EStep : uint8 { Start, TooNear, Approach, Cut, Collect, Done, Again, Core, Failed, Over };

	void Next(EStep To);
	/** What plays again has to put back. */
	void NoteStart(const AScrapGameMode& Mode, const TCHAR* Name);
	void Picture(const TCHAR* Name) const;

	FString PicturePath;
	EStep Now = EStep::Start;
	double InStep = 0.0;
	double Total = 0.0;
	int32 Frames = 0;
	FString Notes;
	FString Stopped;
	FVector Start = FVector::ZeroVector;
	int32 ShotsBefore = 0;
	/** How often the scene was played again. */
	int32 Again = 0;
};
