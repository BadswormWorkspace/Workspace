#include "Demolition.h"

#include <cmath>

namespace Scrap
{
namespace
{
/** Within reach of a gun on the ground, and far enough from the floor above. */
constexpr double CutHeight = 1.75;
}

std::vector<Cut> PlanDemolition(const Vec& Corner)
{
	const auto At = [&](double X, double Z) { return Corner + Vec{ X, 2.5, Z }; };
	return {
		{ "Bay1GroundPillarFrontLeft", "Bay1Floor", At(10.5, 32.0) },
		{ "Bay0GroundPillarFrontRight", "Bay0Floor", At(9.5, 32.0) },
		{ "Bay0GroundPillarFrontLeft", "Bay0Floor", At(0.5, 32.0), true },
		// From the side, clear of what fell in front.
		{ "Bay1GroundPillarFrontRight", "Bay1Floor", At(40.0, 9.5) },
		{ "Bay1GroundWallRight1", "Bay1Floor", At(40.0, 8.0), true },
	};
}

bool FindAim(const Structure& Building, const Cut& Now, Vec& Out)
{
	const std::string PartName = Now.Support + "Part";
	bool bFound = false;
	double Best = 0.0;
	for (const auto& [Id, One] : Building.GetPieces())
	{
		if (!One->bStands || (One->Name != Now.Support && One->Name.rfind(PartName, 0) != 0))
		{
			continue;
		}
		for (int Index = 0; Index < static_cast<int>(One->Health.size()); ++Index)
		{
			if (!One->Has(Index))
			{
				continue;
			}
			const Vec Middle = One->Place.ToWorld(One->Middle(Index));
			// A metre of height counts more than any distance.
			const double Off = std::abs(Middle.Y - CutHeight) * 1000.0 + Norm(Middle - Now.From);
			if (!bFound || Off < Best)
			{
				Out = Middle;
				Best = Off;
				bFound = true;
			}
		}
	}
	return bFound;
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
