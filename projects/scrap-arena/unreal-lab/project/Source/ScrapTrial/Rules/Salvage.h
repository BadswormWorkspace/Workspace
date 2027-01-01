// What an enemy's parts give, and the places of the vehicle they can go in.
// The first from docs/scrap-arena/salvage-rule-design.md, arena.gd and inventory.gd,
// without what it unlocks, which the trial leaves out;
// the second from the table of the workshop's slots (#395), not built in Godot.
#pragma once

#include "Robot.h"

#include <map>

namespace Scrap
{
/** What the workshop pays for a whole part. */
int WorthOf(const PartType& Type);
/** What a part leaves in the field with this many cubes: at most half its worth. */
int FieldScrap(const PartType& Type, std::size_t Standing);

/** What one loose piece of an enemy gives who drives to it. */
struct Yield
{
	std::vector<std::string> Parts;
	int Scrap = 0;

	bool IsWorthATrip() const { return !Parts.empty() || Scrap > 0; }
};
Yield Settle(const Loose& Piece);

/** One place of the vehicle, and what goes in it. */
struct Slot
{
	std::string Name;
	std::vector<Placement> Takes;
};
const std::vector<Slot>& VehicleSlots();
/** The part in a slot, or nothing. */
const Placement* InSlot(const std::vector<Placement>& Design, const Slot& Place);
/** The design with this part in the slot, in the place of what was there. */
std::vector<Placement> WithPart(const std::vector<Placement>& Design, const Slot& Place, const std::string& Type);
/** Whether no two parts share a cell and all hold to the core. */
bool CanStand(const std::vector<Placement>& Design);

/** What the player has collected and not mounted. */
class Stock
{
public:
	/** Takes a piece. A part no slot of the vehicle takes is scrapped at once. */
	void Collect(const Yield& Found);
	int CountOf(const std::string& Type) const;
	/** Puts a part in a slot and takes back what was there. False, and nothing changes, when it cannot. */
	bool Mount(std::vector<Placement>& Design, const Slot& Place, const std::string& Type);

	int Scrap = 0;

private:
	std::map<std::string, int> Counts;
};
}
