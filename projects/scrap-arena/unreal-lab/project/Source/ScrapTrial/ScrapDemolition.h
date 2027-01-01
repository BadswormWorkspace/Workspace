#pragma once

#include "CoreMinimal.h"
#include "Rules/Demolition.h"

#include <optional>

class AScrapBuilding;
class AScrapGameMode;
class APlayerController;

/**
 * Brings the building down by itself: shells of the heavy cannon, one each time the
 * gun would be ready, at one support after the other (Rules/Demolition.h). After the
 * last of a floor it waits for all to lie still. It notes what it sees and judges
 * nothing: check-demolition.mjs does.
 */
class FScrapDemolition
{
public:
	/** With a path ending in .png it takes pictures, each with its moment in the name. */
	FScrapDemolition(const FString& InPicture, const Scrap::Vec& Corner);

	void PlaceCamera(APlayerController& Player) const;
	/** One frame. True when it is over. */
	bool Step(AScrapGameMode& Mode, double Seconds);
	FString Describe() const;

private:
	enum class EStep : uint8 { Stand, Cut, Fall, Look, Over };

	void Next(EStep To);
	void Stop(const TCHAR* Why);
	void Shoot(AScrapGameMode& Mode, double Seconds);
	void WatchFall(const AScrapBuilding& Building);
	void Picture(const TCHAR* Name) const;
	/** How far each floor and the roof over it came down, and what stands of the ground storey. */
	void Measure(const Scrap::Structure& Rules);
	/** How many frames, the share within a sixtieth of a second, and the slow ones, in ms. */
	static FString Times(TArray<double> Frames);

	FString PicturePath;
	std::vector<Scrap::Cut> Cuts;
	std::size_t CutIndex = 0;
	EStep Now = EStep::Stand;
	double InStep = 0.0;
	double Total = 0.0;
	int32 Frame = 0;
	/** Seconds since the last shell left. */
	double SinceShot = 0.0;
	int32 Shots = 0;
	FString CutNotes;
	FString FallNotes;
	FString EndNotes;
	std::optional<Scrap::DropMeter> Meter;
	FString Failed;
	bool bLeaned = false;
	int32 TimedOutBefore = 0;
	int32 MostLoose = 0;
	double Deepest = UE_BIG_NUMBER;
	/** By the clock on the wall, in ms: from the first shell to the last piece at rest, and while something falls. */
	double LastWall = 0.0;
	TArray<double> AllFrames;
	TArray<double> FallFrames;
};
