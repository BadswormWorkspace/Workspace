// The order in which the scripted run brings the workshop down. It is not a rule of the
// game: it is what a player would do, written down so that every run does the same.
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
}
