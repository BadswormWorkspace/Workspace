// The order in which the scripted run brings the workshop down, and how far it came down.
// They are no rules of the game: the order is what a player would do, written down so that
// every run does the same.
#pragma once

#include "Structure.h"

namespace Scrap
{
/** One support to shoot away down to the ground. */
struct Cut
{
	/** The name of what is shot, and of the floor it holds. */
	std::string Support;
	std::string Floor;
	/** Where the shots leave from. */
	Vec From;
	/** The middle of the ground its bay covers: what of it lies farther away holds nothing up. */
	Vec Bay;
};

/** More shells than this are not spent on one support: what is left of it stays. */
constexpr int MostShells = 25;

/** Every support of both bays, the left bay first, and in each the front before the back. */
std::vector<Cut> PlanDemolition(const Vec& Corner);

/**
 * The cube to shoot at: a layer above the ground, so that what is above comes down onto the
 * lowest one and is shot again. Loose parts count as much as standing ones. False when the
 * support is down: nothing of it in its bay is higher than two layers of cubes.
 */
bool FindAim(const Structure& Building, const Cut& Now, Vec& Out);

/** What takes every cube of the ground storey away at once, as the Godot game's bench does. */
std::vector<Blow> GroundGone(const Structure& Whole);

/** Remembers a building as it was built, to tell how far it came down since. */
class DropMeter
{
public:
	explicit DropMeter(const Structure& Whole);

	/**
	 * In metres, the mean over the cubes that are left of the pieces whose names begin so,
	 * parts included. Of pieces that are gone altogether, how high they were.
	 */
	double DropOf(const Structure& Now, const std::string& Names) const;
	/** Of the cubes its pieces on the ground were built with, how many stand where they were. */
	double GroundStandingPercent(const Structure& Now) const;

private:
	struct Built
	{
		std::string Name;
		Pose Place;
		/** The height of the middle of its cubes. */
		double Height = 0.0;
		int Count = 0;
		bool bOnGround = false;
	};
	/** By the id of the piece. */
	std::map<int, Built> Pieces;
};
}
