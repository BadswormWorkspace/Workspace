#pragma once

#include "CoreMinimal.h"
#include "Rules/Demolition.h"

#include <optional>

class AScrapBuilding;
class AScrapGameMode;
class APlayerController;

/**
 * Brings the building down by itself: shells of the heavy cannon, one each time the gun
 * would be ready, at one support after the other until each is down (Rules/Demolition.h).
 * After the last of a bay it waits for all to lie still. Or, as a control, it takes the
 * whole ground storey away at once. It notes what it sees and judges nothing:
 * check-demolition.mjs does.
 */
class FScrapDemolition
{
public:
	/**
	 * With a path ending in .png it takes pictures, each with its moment in the name. The nudge,
	 * in mm/s and over 0 to the east, is for what falls with the first floor.
	 */
	FScrapDemolition(const FString& InPicture, const Scrap::Vec& Corner, bool bInControl, double InNudge);

	void PlaceCamera(APlayerController& Player) const;
	/** One frame. True when it is over. */
	bool Step(AScrapGameMode& Mode, double Seconds);
	/** Machine is what the game mode says of the run. */
	FString Describe(const FString& Machine) const;

private:
	enum class EStep : uint8 { Stand, Cut, Rest, Look, Over };

	struct FFloorFall
	{
		std::string Floor;
		/** When it let go, in seconds from the start. */
		double At = -1.0;
		/** What fell with it, and how it leaned soon after. */
		FString Note;
		/** How long after the last shell of its bay all lay still. */
		double Rest = -1.0;
		int32 TimedOut = 0;
	};

	void Next(EStep To);
	void Stop(const TCHAR* Why);
	void Shoot(AScrapGameMode& Mode);
	void WatchFloors(const AScrapBuilding& Building);
	void WatchRest(const AScrapBuilding& Building);
	void Picture(const FString& Name) const;
	/** How far each floor and the roof over it came down, and what stands of the ground storey. */
	void Measure(const Scrap::Structure& Rules);

	FString PicturePath;
	bool bControl = false;
	double Nudge = 0.0;
	std::vector<Scrap::Cut> Cuts;
	std::size_t CutIndex = 0;
	TArray<FFloorFall> Floors;
	EStep Now = EStep::Stand;
	double InStep = 0.0;
	double Total = 0.0;
	int32 Frame = 0;
	/** Seconds since the last shell left. */
	double SinceShot = 0.0;
	int32 Shots = 0;
	FString CutNotes;
	FString EndNotes;
	std::optional<Scrap::DropMeter> Meter;
	FString Failed;
	int32 TimedOutBefore = 0;
	int32 MostLoose = 0;
	double Deepest = UE_BIG_NUMBER;
	/** By the clock on the wall, in ms: from the first shell to the last piece at rest, and while something falls. */
	double LastWall = 0.0;
	TArray<double> AllFrames;
	TArray<double> FallFrames;
};
