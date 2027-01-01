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
}
