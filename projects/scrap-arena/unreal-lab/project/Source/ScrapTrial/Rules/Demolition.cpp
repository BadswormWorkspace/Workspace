#include "Demolition.h"

#include <cmath>

namespace Scrap
{
namespace
{
constexpr double CutHeight = 0.75;
/** The middle of a cube in the second layer is at 0.75 m, in the third at 1.25 m. */
constexpr double DownHeight = 1.1;
/** From the middle of a bay to its edge, and a metre more. */
constexpr double BayReach = 6.0;
}

std::vector<Cut> PlanDemolition(const Vec& Corner)
{
	struct Side
	{
		std::string Support;
		double X = 0.0;
		double Z = 0.0;
	};
	// In front of the building, behind it, and on its right. Clear of the yard's posts.
	constexpr double Front = 32.0;
	constexpr double Back = -20.0;
	constexpr double Right = 40.0;
	const std::vector<Side> Bays[2] = {
		{ { "PillarFrontRight", 9.5, Front }, { "PillarFrontLeft", 0.5, Front }, { "PillarBackLeft", 0.5, Back }, { "PillarBackRight", 9.5, Back } },
		{ { "PillarFrontLeft", 10.5, Front }, { "PillarFrontRight", Right, 9.5 }, { "WallRight1", Right, 7.0 }, { "WallRight0", Right, 3.0 },
			{ "PillarBackRight", 19.5, Back }, { "WallBack1", 17.0, Back }, { "WallBack0", 13.0, Back }, { "PillarBackLeft", 10.5, Back } },
	};
	std::vector<Cut> All;
	for (int Bay = 0; Bay < 2; ++Bay)
	{
		const std::string Prefix = "Bay" + std::to_string(Bay);
		for (const Side& Each : Bays[Bay])
		{
			All.push_back({ Prefix + "Ground" + Each.Support, Prefix + "Floor", Corner + Vec{ Each.X, 2.5, Each.Z }, Corner + Vec{ 5.0 + 10.0 * Bay, 0.0, 5.0 } });
		}
	}
	return All;
}

bool FindAim(const Structure& Building, const Cut& Now, Vec& Out)
{
	const std::string PartName = Now.Support + "Part";
	bool bFound = false;
	double Best = 0.0;
	for (const auto& [Id, One] : Building.GetPieces())
	{
		if (One->Name != Now.Support && One->Name.rfind(PartName, 0) != 0)
		{
			continue;
		}
		bool bUp = false;
		Vec Nearest;
		double Least = 1e18;
		for (int Index = 0; Index < static_cast<int>(One->Health.size()); ++Index)
		{
			if (!One->Has(Index))
			{
				continue;
			}
			const Vec Middle = One->Place.ToWorld(One->Middle(Index));
			const Vec Aside = Middle - Now.Bay;
			bUp |= Middle.Y > DownHeight && std::abs(Aside.X) < BayReach && std::abs(Aside.Z) < BayReach;
			// A metre of height counts more than any distance.
			const double Off = std::abs(Middle.Y - CutHeight) * 1000.0 + Norm(Middle - Now.From);
			if (Off < Least)
			{
				Least = Off;
				Nearest = Middle;
			}
		}
		if (bUp && (!bFound || Least < Best))
		{
			Out = Nearest;
			Best = Least;
			bFound = true;
		}
	}
	return bFound;
}

std::vector<Blow> GroundGone(const Structure& Whole)
{
	std::vector<Blow> All;
	for (const auto& [Id, One] : Whole.GetPieces())
	{
		for (int Index = 0; Underside(*One) < 0.1 && Index < static_cast<int>(One->Health.size()); ++Index)
		{
			if (One->Has(Index))
			{
				All.push_back({ One, One->Place.ToWorld(One->Middle(Index)), {}, One->Health[static_cast<std::size_t>(Index)] });
			}
		}
	}
	return All;
}

DropMeter::DropMeter(const Structure& Whole)
{
	for (const auto& [Id, One] : Whole.GetPieces())
	{
		Pieces[Id] = { One->Name, One->Place, One->Place.ToWorld(One->Centre()).Y, One->Count, Underside(*One) < 0.1 };
	}
}

double DropMeter::DropOf(const Structure& Now, const std::string& Names) const
{
	const auto Meant = [&Names](const Built& Was) { return Was.Name.rfind(Names, 0) == 0; };
	double Sum = 0.0;
	int Count = 0;
	for (const auto& [Id, One] : Now.GetPieces())
	{
		const Built& Was = Pieces.at(One->Origin);
		if (Meant(Was) && One->Count > 0)
		{
			// Its cubes keep their cells, so the same point of the piece is compared.
			const Vec Middle = One->Centre();
			Sum += (Was.Place.ToWorld(Middle).Y - One->Place.ToWorld(Middle).Y) * One->Count;
			Count += One->Count;
		}
	}
	if (Count > 0)
	{
		return Sum / Count;
	}
	for (const auto& [Id, Was] : Pieces)
	{
		if (Meant(Was))
		{
			Sum += Was.Height * Was.Count;
			Count += Was.Count;
		}
	}
	return Count > 0 ? Sum / Count : 0.0;
}

double DropMeter::GroundStandingPercent(const Structure& Now) const
{
	int All = 0;
	int Standing = 0;
	for (const auto& [Id, Was] : Pieces)
	{
		All += Was.bOnGround ? Was.Count : 0;
	}
	for (const auto& [Id, One] : Now.GetPieces())
	{
		Standing += One->bStands && Pieces.at(One->Origin).bOnGround ? One->Count : 0;
	}
	return All > 0 ? 100.0 * Standing / All : 0.0;
}
}
