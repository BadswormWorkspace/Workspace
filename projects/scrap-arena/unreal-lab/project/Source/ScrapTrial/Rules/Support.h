// What still stands, as support_graph.gd and cube_contacts.gd have it. A piece stands
// with a cube on the ground, or with its centre of mass inside the area its contacts
// with standing pieces span. Contacts are found once, when the building is built, and
// only lost after. Only resting counts: nothing hangs from its side.
//
// Less than the game: pieces stand upright and turned by quarters, never sloped.
#pragma once

#include "Pieces.h"

#include <map>
#include <set>

namespace Scrap
{
/** A place seen from above. */
struct Spot
{
	double X = 0.0;
	double Z = 0.0;
};

/** Where a cube of one piece rests on a cube of another. */
struct Rest
{
	int TopCube = 0;
	int BelowCube = 0;
	Spot Low;
	Spot High;
};

std::vector<Rest> FindRests(const Piece& Top, const Piece& Below);
/** Its cubes that lie on the ground, at a height of 0. */
std::vector<int> FindGround(const Piece& One);
/** The centre of mass seen from above, and the height of the lowest cube's underside. */
Spot PlanCentre(const Piece& One);
double Underside(const Piece& One);

class SupportGraph
{
public:
	void Add(int Id, const std::vector<int>& OnGround, const Spot& Centre, double Bottom);
	void Connect(int Top, int Below, const std::vector<Rest>& Found);
	/** Forgets what its lost cubes held and rested on. Returns whether there was any. */
	bool DropLost(const Piece& One);
	/** Gives a part what its cubes held and rested on. */
	void Split(int Id, const Piece& Off);
	void Move(int Id, const Spot& Centre, double Bottom);
	void Remove(int Id);

	bool IsOnGround(int Id) const;
	/** The pieces it rests on, standing or not. */
	std::vector<int> RestsOn(int Id) const;
	/** Takes out the pieces that no longer stand and returns them, lowest first. */
	std::vector<int> Settle();

private:
	struct Node
	{
		std::set<int> OnGround;
		Spot Centre;
		double Bottom = 0.0;
		/** By the piece below. */
		std::map<int, std::vector<Rest>> Contacts;
	};
	bool Stands(const Node& One, const std::set<int>& Standing) const;

	std::map<int, Node> Nodes;
};
}
