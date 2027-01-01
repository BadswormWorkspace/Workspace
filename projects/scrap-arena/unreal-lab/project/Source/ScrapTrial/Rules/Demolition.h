// The order in which the scripted run brings the workshop down, and how far it came down.
// They are no rules of the game: the order is what a player would do, written down so that
// every run does the same.
#pragma once

#include "Structure.h"

namespace Scrap
{
struct Cut
{
	/** The name of what is shot through, and of the floor it holds. */
	std::string Support;
	std::string Floor;
	/** Where the shots leave from. */
	Vec From;
	/** With this one gone, the floor should fall. */
	bool bLast = false;
};

/** The near supports of both bays. The left bay goes first, and its rubble lies in the way of no later shot. */
std::vector<Cut> PlanDemolition(const Vec& Corner);

/** The cube to shoot at: of what is left of the support, the nearest to one height, so that the shots cut it across. */
bool FindAim(const Structure& Building, const Cut& Now, Vec& Out);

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
