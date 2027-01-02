#pragma once

#include "CoreMinimal.h"
#include "Rules/Crowd.h"

class AScrapGameMode;
class AScrapVehicle;
class APlayerController;
class UWorld;

/**
 * Many vehicles at once, for a minute: each goes round its own circle by forces and
 * shoots at the next with the heavy cannon, so that cubes and parts come off. They do
 * not think (Rules/Crowd.h). One that loses its core comes back whole on its own circle,
 * across from the other there, so that there are always as many. It notes what it sees and judges nothing:
 * check-crowd.mjs does.
 */
class FScrapCrowd
{
public:
	explicit FScrapCrowd(int32 Count);

	void Spawn(UWorld& World);
	void PlaceCamera(APlayerController& Player) const;
	/** One frame. True when it is over. */
	bool Step(AScrapGameMode& Mode, double Seconds);
	/** Machine is what the game mode says of the run. */
	FString Describe(const FString& Machine) const;
	/** The shot strikes the first vehicle on its way, when that is nearer than Nearest, a share of it. */
	bool Strike(const FVector& From, const FVector& To, double Nearest, double Blow, double Blast, const AActor* Shooter);

private:
	struct FPlace
	{
		Scrap::Circle Round;
		/** In how many of the timed frames it is in sight, and how far from the camera at most, in metres. */
		int32 Seen = 0;
		double Farthest = 0.0;
		TWeakObjectPtr<AScrapVehicle> Vehicle;
		double Driven = 0.0;
		int32 Hits = 0;
		int32 Lost = 0;
		/** In metres, how low and how high it went. */
		double Lowest = UE_BIG_NUMBER;
		double Highest = -UE_BIG_NUMBER;
	};
	/** Where the other one of its circle is. False when it has none. */
	bool FindOther(int32 Index, Scrap::Vec& Out) const;

	TArray<FPlace> Places;
	Scrap::View Camera;
	double Total = 0.0;
	double LastWall = 0.0;
	int32 MostLoose = 0;
	int32 Fired = 0;
	TArray<double> Frames;
};
