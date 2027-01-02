#include "FirstScene.h"

#include <algorithm>
#include <utility>

namespace Scrap::FirstScene
{
namespace
{
const std::string Turret = "turret";
// The frames' lengths do not add up to whole seconds.
constexpr double Rounding = 1e-6;

PartPtr TurretIn(const std::vector<PartPtr>& Parts)
{
	const auto Found = std::find_if(Parts.begin(), Parts.end(), [](const PartPtr& One) { return One->Type.Id == Turret; });
	return Found != Parts.end() ? *Found : nullptr;
}
}

bool Scene::CanRestart() const
{
	return Now == Step::Failed || (Now == Step::Done && SinceCollected >= NoticeSeconds - Rounding);
}

void Scene::Fire(const Vec& At, const Vec& Direction)
{
	Events.push_back({ .Is = Happened::ShotFired, .At = At, .Direction = Direction });
}

void Scene::Land(Surface On, const Vec& At)
{
	Events.push_back({ .Is = Happened::ShellLanded, .At = At, .On = On });
}

void Scene::Strike(const Robot& Tank, const Lost& Gone, const Vec& At)
{
	Land(Surface::Tank, At);
	if (!Gone.Broken.empty())
	{
		Events.push_back({ .Is = Happened::CubesBroken, .At = At, .Cubes = static_cast<int>(Gone.Broken.size()) });
	}

	const bool bOffNow = !bTurretOff && !TurretIn(Tank.GetParts());
	const bool bCoreNow = !bCoreGone && !Tank.IsAlive();
	Event Off{ .Is = Happened::TurretOff, .At = At, .bCoreStood = true };
	for (const Loose& Group : Gone.Groups)
	{
		if (const PartPtr Found = TurretIn(Group.Parts))
		{
			Off.bWorks = Found->Works();
			Off.bCoreStood = !Group.bCoreGone;
		}
	}
	if (bOffNow)
	{
		Events.push_back(Off);
	}
	if (bCoreNow)
	{
		Events.push_back({ .Is = Happened::TankCoreGone, .At = At });
	}
	// In the order they happened: without its core the tank lets everything fall.
	if (bOffNow && bCoreNow && !Off.bCoreStood)
	{
		std::swap(Events.back(), Events[Events.size() - 2]);
	}
	bTurretOff |= bOffNow;
	bCoreGone |= bCoreNow;

	// Last, with all of the hit known.
	// A turret still on with fewer cubes than it works with is not called lost: the scene's page says
	// so, and whether it should be is a question to nora (issue #485).
	if (bOffNow)
	{
		Why = !Off.bWorks ? Because::TurretBroke : !Off.bCoreStood ? Because::CoreFirst : Because::Nothing;
		Now = Why == Because::Nothing ? Step::Collect : Step::Failed;
	}
}

void Scene::TurretLands(Surface On, const Vec& At)
{
	if (bTurretOff && !bTurretLanded)
	{
		bTurretLanded = true;
		Events.push_back({ .Is = Happened::TurretLanded, .At = At, .On = On });
	}
}

void Scene::Collect(const Yield& Found, const Vec& At)
{
	if (Now == Step::Collect && std::find(Found.Parts.begin(), Found.Parts.end(), Turret) != Found.Parts.end())
	{
		Now = Step::Done;
		SinceCollected = 0.0;
		Events.push_back({ .Is = Happened::TurretCollected, .At = At });
	}
}

void Scene::Wait(double Seconds)
{
	if (Now == Step::Done)
	{
		SinceCollected += Seconds;
	}
}

bool Scene::Restart()
{
	if (!CanRestart())
	{
		return false;
	}
	// All but the sound, which is the player's choice, and what has not been told yet.
	Now = Step::Cut;
	Why = Because::Nothing;
	SinceCollected = 0.0;
	bTurretOff = false;
	bTurretLanded = false;
	bCoreGone = false;
	Events.push_back({ .Is = Happened::Restarted });
	return true;
}

std::vector<Event> Scene::Take()
{
	return std::exchange(Events, {});
}
}
