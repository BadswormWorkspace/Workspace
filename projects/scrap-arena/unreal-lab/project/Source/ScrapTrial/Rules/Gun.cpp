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

/** The angle at which a joint faces a point; where it is now for one that turns no more. */
double Towards(const Part& Joint, double Angle, const Vec& Target)
{
	const Vec Middle = Joint.Middle();
	const double X = Target.X - Middle.X;
	const double Z = Target.Z - Middle.Z;
	// What is right above it says nothing of where to turn.
	return Joint.Works() && X * X + Z * Z >= 0.01 ? std::atan2(-X, -Z) : Angle;
}

/** Whether a direction is in a gun's arc, and if not on which side of it. */
Reach InArc(const Part& Gun, double Angle, const Vec& Direction)
{
	const Vec Own = TurnedLevel(Direction, Gun.Mount ? -Angle : 0.0);
	const double Flat = std::hypot(Own.X, Own.Z);
	const double Pitch = std::atan2(Own.Y, Flat) * InDegrees;
	if (Pitch < Gun.Type.LowestPitch)
	{
		return Reach::Low;
	}
	if (Pitch > Gun.Type.HighestPitch)
	{
		return Reach::High;
	}
	return Flat >= 1e-6 && std::abs(std::atan2(-Own.X, -Own.Z)) * InDegrees <= Gun.Type.Arc * 0.5 ? Reach::Ok : Reach::Side;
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
	const double Most = Joint.Type.TurnRate / InDegrees * Delta;
	return ShortWay(Angle + std::clamp(ShortWay(Towards(Joint, Angle, Target) - Angle), -Most, Most));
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
	return Gun.Works() && InArc(Gun, Angle, Direction) == Reach::Ok;
}

Reach ReachOf(const Part& Gun, double Angle, const Vec& Target)
{
	if (!Gun.Works())
	{
		return Reach::Ok;
	}
	const double Turned = Gun.Mount ? Towards(*Gun.Mount, Angle, Target) : 0.0;
	const Vec Muzzle = MuzzleOf(Gun, Turned);
	return InArc(Gun, Turned, { Target.X - Muzzle.X, Target.Y - Muzzle.Y, Target.Z - Muzzle.Z });
}
}
