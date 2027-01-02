// Which loose piece the first scene asks for, and whether the vehicle is near enough to take it
// (issue #545). Taking it is only told to the scene: nothing is carried, mounted or scrapped.
// That every other piece stays on the ground, unmarked, is a provisional choice of this demo and
// not a rule of the game.
#pragma once

#include "FirstScene.h"

namespace Scrap::TurretRecovery
{
/** A piece on the ground. */
struct Fallen
{
	/** What Settle says of it. */
	Yield Gives;
	/** Its cube nearest to the vehicle, in the world. */
	Vec Nearest;
};

/** The piece with the turret that works, which the diamond marks. -1 without one, or when it is not asked for. */
int Find(const std::vector<Fallen>& Pieces, FirstScene::Step Now);
/** As near as arena.gd asks: from the vehicle's middle, across the ground and in height apart. */
bool InReach(const Vec& Vehicle, const Vec& Nearest);
}
