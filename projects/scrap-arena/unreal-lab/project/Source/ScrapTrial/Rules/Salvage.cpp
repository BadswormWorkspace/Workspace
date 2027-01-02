#include "Salvage.h"

#include "GameData.h"

#include <algorithm>
#include <cmath>
#include <set>

namespace Scrap
{
namespace
{
const Cell Forwards = { 0, 0, -1 };

const Placement* FitOf(const Slot& Place, const std::string& Type)
{
	const auto Found = std::find_if(Place.Takes.begin(), Place.Takes.end(), [&](const Placement& One) { return One.Type == Type; });
	return Found != Place.Takes.end() ? &*Found : nullptr;
}
}

int WorthOf(const PartType& Type)
{
	return static_cast<int>(std::lround(static_cast<double>(Type.Cubes.size()) * Data::ScrapPerCube));
}

int FieldScrap(const PartType& Type, std::size_t Standing)
{
	return Type.Is == Kind::Core ? 0 : std::min(static_cast<int>(static_cast<double>(Standing) * Data::ScrapPerCube), WorthOf(Type) / 2);
}

Yield Settle(const Loose& Piece)
{
	Yield Found;
	for (const PartPtr& One : Piece.Parts)
	{
		if (Piece.bScrap || (Piece.bCoreGone && One->Works()))
		{
			Found.Scrap += FieldScrap(One->Type, One->Cubes.size());
		}
		else if (!Piece.bCoreGone && One->Works())
		{
			Found.Parts.push_back(One->Type.Id);
		}
	}
	return Found;
}

const std::vector<Slot>& VehicleSlots()
{
	static const std::vector<Slot> Slots = {
		{ "Gun", { { "vehicle_gun", { -1, 6, -5 }, Forwards, true, { 0, 5, 0 } }, { "heavy_cannon", { -1, 6, -5 }, Forwards, true, { 0, 5, 0 } } } },
		{ "Turret", { { "vehicle_turret", { -2, 5, -2 }, Forwards, false, {} }, { "turret_ring", { -2, 5, -2 }, Forwards, false, {} } } },
		// The plate is wider than the ram, and starts one cube further out.
		{ "Front", { { "vehicle_ram", { -3, 1, -7 }, Forwards, false, {} }, { "glacis", { -4, 1, -8 }, Forwards, false, {} } } },
	};
	return Slots;
}

const Placement* InSlot(const std::vector<Placement>& Design, const Slot& Place)
{
	const auto Found = std::find_if(Design.begin(), Design.end(), [&](const Placement& One) { return FitOf(Place, One.Type) != nullptr; });
	return Found != Design.end() ? &*Found : nullptr;
}

std::vector<Placement> WithPart(const std::vector<Placement>& Design, const Slot& Place, const std::string& Type)
{
	std::vector<Placement> Next = Design;
	const Placement* Fit = FitOf(Place, Type);
	const Placement* Old = InSlot(Design, Place);
	if (!Fit)
	{
		return Next;
	}
	if (Old)
	{
		Next[static_cast<std::size_t>(Old - Design.data())] = *Fit;
	}
	else
	{
		Next.push_back(*Fit);
	}
	return Next;
}

bool CanStand(const std::vector<Placement>& Design)
{
	const Robot Machine(Design);
	std::set<Cell> Filled;
	for (const PartPtr& One : Machine.GetParts())
	{
		for (const Cell& At : One->Footprint)
		{
			if (!Filled.insert(At).second)
			{
				return false;
			}
		}
	}
	return Machine.HoldsTogether();
}

void Stock::Collect(const Yield& Found)
{
	Scrap += Found.Scrap;
	for (const std::string& Type : Found.Parts)
	{
		const std::vector<Slot>& Slots = VehicleSlots();
		if (std::any_of(Slots.begin(), Slots.end(), [&](const Slot& Place) { return FitOf(Place, Type) != nullptr; }))
		{
			++Counts[Type];
		}
		else
		{
			Scrap += WorthOf(FindType(Type));
		}
	}
}

int Stock::CountOf(const std::string& Type) const
{
	const auto Found = Counts.find(Type);
	return Found != Counts.end() ? Found->second : 0;
}

bool Stock::Mount(std::vector<Placement>& Design, const Slot& Place, const std::string& Type)
{
	const Placement* Old = InSlot(Design, Place);
	if (CountOf(Type) < 1 || !FitOf(Place, Type) || (Old && Old->Type == Type))
	{
		return false;
	}
	const std::vector<Placement> Next = WithPart(Design, Place, Type);
	if (!CanStand(Next))
	{
		return false;
	}
	--Counts[Type];
	if (Old)
	{
		++Counts[Old->Type];
	}
	Design = Next;
	return true;
}
}
