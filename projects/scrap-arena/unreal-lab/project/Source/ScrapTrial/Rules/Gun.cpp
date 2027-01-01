#include "Gun.h"

#include "GameData.h"

#include <algorithm>
#include <cmath>
#include <numbers>

namespace Scrap
{
namespace
{
constexpr double InDegrees = 180.0 / std::numbers::pi;

Vec TurnedLevel(const Vec& Point, double Angle)
{
	return { Point.X * std::cos(Angle) + Point.Z * std::sin(Angle), Point.Y, Point.Z * std::cos(Angle) - Point.X * std::sin(Angle) };
}

double ShortWay(double Angle)
{
	return std::atan2(std::sin(Angle), std::cos(Angle));
}
}

Vec TurnedBy(const Part& Joint, double Angle, const Vec& Point)
{
	const Vec Middle = Joint.Middle();
	const Vec Off = TurnedLevel({ Point.X - Middle.X, Point.Y - Middle.Y, Point.Z - Middle.Z }, Angle);
	return { Middle.X + Off.X, Middle.Y + Off.Y, Middle.Z + Off.Z };
}

double TurnTo(const Part& Joint, double Angle, const Vec& Target, double Delta)
{
	const Vec Middle = Joint.Middle();
	const double X = Target.X - Middle.X;
	const double Z = Target.Z - Middle.Z;
	// What is right above it says nothing of where to turn.
	if (!Joint.Works() || X * X + Z * Z < 0.01)
	{
		return Angle;
	}
	const double Most = Joint.Type.TurnRate / InDegrees * Delta;
	return ShortWay(Angle + std::clamp(ShortWay(std::atan2(-X, -Z) - Angle), -Most, Most));
}

Vec MuzzleOf(const Part& Gun, double Angle)
{
	// Every gun of the trial faces forwards, so its own space is the machine's.
	Cell At = { Gun.From.At.X + Gun.Type.MuzzleCube.X, Gun.From.At.Y + Gun.Type.MuzzleCube.Y, Gun.From.At.Z + Gun.Type.MuzzleCube.Z };
	Vec Offset = Gun.Type.MuzzleOffset;
	const bool bThere = std::any_of(Gun.Cubes.begin(), Gun.Cubes.end(), [&](const Cube& One) { return One.At == At; });
	if (!bThere && !Gun.Cubes.empty())
	{
		// Without that cube, from the one furthest forwards.
		Offset = {};
		At = std::min_element(Gun.Cubes.begin(), Gun.Cubes.end(), [](const Cube& A, const Cube& B) { return A.At.Z < B.At.Z; })->At;
	}
	const Vec Middle = CellCentre(At);
	const Vec Muzzle = { Middle.X + Offset.X, Middle.Y + Offset.Y, Middle.Z + Offset.Z - Data::CellSize * 0.5 - Data::MuzzleReach };
	return Gun.Mount ? TurnedBy(*Gun.Mount, Angle, Muzzle) : Muzzle;
}

bool CanFire(const Part& Gun, double Angle, const Vec& Direction)
{
	const Vec Own = TurnedLevel(Direction, Gun.Mount ? -Angle : 0.0);
	const double Flat = std::hypot(Own.X, Own.Z);
	if (!Gun.Works() || Flat < 1e-6)
	{
		return false;
	}
	const double Pitch = std::atan2(Own.Y, Flat) * InDegrees;
	const double Aside = std::abs(std::atan2(-Own.X, -Own.Z)) * InDegrees;
	return Pitch >= Gun.Type.LowestPitch && Pitch <= Gun.Type.HighestPitch && Aside <= Gun.Type.Arc * 0.5;
}
}
