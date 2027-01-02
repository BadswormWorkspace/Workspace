#include "TwoMachines.h"

#include "GameData.h"

#include <algorithm>
#include <cmath>

namespace Scrap::TwoMachines
{
namespace
{
// Off the cube's middle: from there two of its neighbours are never as near as each other,
// and a rounding cannot choose which of them a shell takes.
constexpr Vec OffMiddle{ 0.12, 0.04, 0.12 };

// Seconds.
constexpr double SetsOff = 0.5;
constexpr double ToTheLeft = 2.0;
constexpr double ToTheRight = 4.0;

Vec Less(const Vec& A, const Vec& B)
{
	return { A.X - B.X, A.Y - B.Y, A.Z - B.Z };
}

double Product(const Vec& A, const Vec& B)
{
	return A.X * B.X + A.Y * B.Y + A.Z * B.Z;
}
}

bool Sees(const Vec& Point)
{
	const Vec Way = Less(CameraTo, CameraFrom);
	const double Flat = std::hypot(Way.X, Way.Z);
	const double Length = std::hypot(Flat, Way.Y);
	const Vec Ahead{ Way.X / Length, Way.Y / Length, Way.Z / Length };
	const Vec Right{ -Way.Z / Flat, 0.0, Way.X / Flat };
	const Vec Up{ -Ahead.X * Ahead.Y / (Flat / Length), Flat / Length, -Ahead.Z * Ahead.Y / (Flat / Length) };
	const Vec Off = Less(Point, CameraFrom);
	const double Deep = Product(Off, Ahead);
	return Deep > 0.0 && std::abs(Product(Off, Right)) <= Deep * CameraHalfWidth && std::abs(Product(Off, Up)) <= Deep * CameraHalfWidth * 9.0 / 16.0;
}

Order DriveAt(double Seconds, double Speed)
{
	if (Seconds >= ToTheRight)
	{
		// Slow, it rolls out: braking on would drive it backwards.
		return { Speed > 0.5 ? -1.0 : 0.0, 0.0, true };
	}
	return { 0.3, Seconds < SetsOff ? 0.0 : Seconds < ToTheLeft ? 1.0 : -1.0, false };
}

const std::vector<Target>& Targets()
{
	static const std::vector<Target> All = {
		{ "wheel", false, { -8.0, 0.6, 0.0 }, false },
		{ "vehicle_cabin", false, { 8.0, 0.6, 0.0 }, false },
		{ "vehicle_chassis", false, { 8.0, 0.6, 0.0 }, false },
		{ "glacis", true, { 0.0, 0.6, -8.0 }, false },
		{ "track", true, { -8.0, 0.6, 0.0 }, false },
		{ "turret_ring", true, { -8.0, 0.0, 0.0 }, true },
	};
	return All;
}

std::size_t CountCubes(const Robot& Machine, const std::string& Part)
{
	std::size_t Count = 0;
	for (const PartPtr& One : Machine.GetParts())
	{
		Count += One->Type.Id == Part ? One->Cubes.size() : 0;
	}
	return Count;
}

bool IsDone(const Robot& Machine, const Target& At, std::size_t First)
{
	return At.bCutsTurret ? CountCubes(Machine, "turret") == 0 : CountCubes(Machine, At.Part) < First;
}

Cell CellAt(const Entry& Met)
{
	const auto Axis = [](double At, double Along) { return static_cast<int>(std::floor((At + Along * Data::Probe) / Data::CellSize)); };
	return { Axis(Met.At.X, Met.Along.X), Axis(Met.At.Y, Met.Along.Y), Axis(Met.At.Z, Met.Along.Z) };
}

std::string PartAt(const Robot& Machine, const Entry& Met)
{
	const Cell In = CellAt(Met);
	for (const PartPtr& One : Machine.GetParts())
	{
		if (std::any_of(One->Cubes.begin(), One->Cubes.end(), [&](const Cube& Each) { return Each.At == In; }))
		{
			return One->Type.Id;
		}
	}
	return {};
}

bool NextShell(const Robot& Machine, const Target& At, Vec& From, Vec& To)
{
	for (const PartPtr& One : Machine.GetParts())
	{
		if (One->Type.Id != At.Part)
		{
			continue;
		}
		for (const Cube& Each : One->Cubes)
		{
			const Vec Middle = CellCentre(Each.At);
			const Vec Aim{ Middle.X + OffMiddle.X, Middle.Y + OffMiddle.Y, Middle.Z + OffMiddle.Z };
			From = { Aim.X + At.Away.X, Aim.Y + At.Away.Y, Aim.Z + At.Away.Z };
			To = { Aim.X - At.Away.X, Aim.Y - At.Away.Y, Aim.Z - At.Away.Z };
			Entry Met;
			if (FindEntry(Machine, 0.0, From, To, Met) && CellAt(Met) == Each.At)
			{
				return true;
			}
		}
	}
	return false;
}
}
