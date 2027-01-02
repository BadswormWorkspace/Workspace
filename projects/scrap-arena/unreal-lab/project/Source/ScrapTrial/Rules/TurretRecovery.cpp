#include "TurretRecovery.h"

#include "GameData.h"

#include <algorithm>
#include <cmath>

namespace Scrap::TurretRecovery
{
namespace
{
const std::string Turret = "turret";
}

int Find(const std::vector<Fallen>& Pieces, FirstScene::Step Now)
{
	if (Now != FirstScene::Step::Collect)
	{
		return -1;
	}
	// Settle names only parts that work and came off before the core went.
	const auto Found = std::find_if(Pieces.begin(), Pieces.end(), [](const Fallen& One)
	{
		return std::find(One.Gives.Parts.begin(), One.Gives.Parts.end(), Turret) != One.Gives.Parts.end();
	});
	return Found != Pieces.end() ? static_cast<int>(Found - Pieces.begin()) : -1;
}

bool InReach(const Vec& Vehicle, const Vec& Nearest)
{
	return std::hypot(Nearest.X - Vehicle.X, Nearest.Z - Vehicle.Z) <= Data::PickupRadius && std::abs(Nearest.Y - Vehicle.Y) <= Data::PickupHeight;
}
}
