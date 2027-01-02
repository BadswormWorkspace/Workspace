#include "Crowd.h"

#include "GameData.h"
#include "Gun.h"

#include <algorithm>
#include <cmath>
#include <numbers>

namespace Scrap
{
namespace
{
constexpr int CirclesInRow = 4;
// Between two middles, in metres: across the yard, and along it.
constexpr double BetweenSides = 20.0;
constexpr double BetweenRows = 20.0;
// How far ahead on its circle it looks, in radians.
constexpr double LookAhead = 0.6;
// How near the other one may be ahead of it, in radians along the circle: 10 m.
constexpr double KeepsBehind = 1.25;
// The camera, in metres and radians.
constexpr double CameraBehind = 37.0;
constexpr double CameraAbove = 14.0;
constexpr double CameraPitch = 0.3;

/** Where a way enters a cube, as a share of the way. Less than 0 when it does not. */
double Meets(const Vec& From, const Vec& Way, const Vec& Middle)
{
	double In = 0.0;
	double Out = 1.0;
	const double Starts[] = { From.X - Middle.X, From.Y - Middle.Y, From.Z - Middle.Z };
	const double Goes[] = { Way.X, Way.Y, Way.Z };
	const double Half = Data::CellSize / 2.0;
	for (int Axis = 0; Axis < 3; ++Axis)
	{
		if (std::abs(Goes[Axis]) < 1e-12)
		{
			if (std::abs(Starts[Axis]) > Half)
			{
				return -1.0;
			}
			continue;
		}
		const double A = (-Half - Starts[Axis]) / Goes[Axis];
		const double B = (Half - Starts[Axis]) / Goes[Axis];
		In = std::max(In, std::min(A, B));
		Out = std::min(Out, std::max(A, B));
	}
	return In <= Out ? In : -1.0;
}
}

Vec Circle::At(double Heading) const
{
	return { Centre.X + CircleRadius * std::cos(Heading), 0.0, Centre.Z - CircleRadius * std::sin(Heading) };
}

Circle Circle::Back(const Vec* Other) const
{
	return { Centre, Other ? std::atan2(Other->Z - Centre.Z, Centre.X - Other->X) : Yaw };
}

std::vector<Circle> PlanCrowd(int Count)
{
	std::vector<Circle> Places;
	if (Count < 1 || Count > MostVehicles)
	{
		return Places;
	}
	const int Circles = (Count + 1) / 2;
	const int Rows = (Circles + CirclesInRow - 1) / CirclesInRow;
	for (int Index = 0; Index < Count; ++Index)
	{
		const int Which = Index / 2;
		const int Row = Which / CirclesInRow;
		const int InRow = std::min(CirclesInRow, Circles - Row * CirclesInRow);
		Circle One;
		One.Centre.X = (Which % CirclesInRow - (InRow - 1) / 2.0) * BetweenSides;
		One.Centre.Z = (Row - (Rows - 1) / 2.0) * BetweenRows;
		// Not every circle the same way: they would all turn, and aim, at once.
		One.Yaw = 1.1 * Which + (Index % 2) * std::numbers::pi;
		Places.push_back(One);
	}
	return Places;
}

View ViewOf(const std::vector<Circle>& Places)
{
	View From;
	for (const Circle& Each : Places)
	{
		From.At.Z = std::max(From.At.Z, Each.Centre.Z);
	}
	From.At.Z += CameraBehind;
	From.At.Y = CameraAbove;
	From.Pitch = CameraPitch;
	return From;
}

bool Sees(const View& From, const Vec& Point)
{
	// Ahead is towards less z.
	const double Level = From.At.Z - Point.Z;
	const double Up = Point.Y - From.At.Y;
	const double Ahead = Level * std::cos(From.Pitch) - Up * std::sin(From.Pitch);
	const double High = Up * std::cos(From.Pitch) + Level * std::sin(From.Pitch);
	return Ahead > 0.0 && std::abs(Point.X - From.At.X) <= Ahead * HalfWidth && std::abs(High) <= Ahead * HalfWidth * 9.0 / 16.0;
}

Orders FollowCircle(const Circle& Round, const Vec& At, double Yaw, double Speed, const Vec* Other)
{
	const double Now = std::atan2(-(At.Z - Round.Centre.Z), At.X - Round.Centre.X);
	const Vec Next = Round.At(Now + LookAhead);
	const double X = Next.X - At.X;
	const double Z = Next.Z - At.Z;
	const double Forwards = -X * std::sin(Yaw) - Z * std::cos(Yaw);
	const double Left = -X * std::cos(Yaw) + Z * std::sin(Yaw);
	Orders Out;
	Out.Steer = std::clamp(std::atan2(Left, Forwards) * 2.0, -1.0, 1.0);
	Out.Throttle = Speed < CircleSpeed ? 0.6 : Speed > CircleSpeed + 1.0 ? -0.5 : 0.0;
	if (Other)
	{
		const double There = std::atan2(-(Other->Z - Round.Centre.Z), Other->X - Round.Centre.X);
		const double Gap = std::remainder(There - Now, 2.0 * std::numbers::pi);
		if (Gap > 0.0 && Gap < KeepsBehind)
		{
			// Never backwards: something may be coming behind it.
			Out.Throttle = Speed > 0.5 ? -0.5 : 0.0;
		}
	}
	return Out;
}

bool FindEntry(const Robot& Machine, double GunAngle, const Vec& From, const Vec& To, Entry& Out)
{
	bool bFound = false;
	for (const PartPtr& One : Machine.GetParts())
	{
		// What is on a joint is met as if that were straight, by a way turned back as much.
		const Vec Start = One->Mount ? TurnedBy(*One->Mount, -GunAngle, From) : From;
		const Vec End = One->Mount ? TurnedBy(*One->Mount, -GunAngle, To) : To;
		const Vec Way = { End.X - Start.X, End.Y - Start.Y, End.Z - Start.Z };
		for (const Cube& Each : One->Cubes)
		{
			const double Share = Meets(Start, Way, CellCentre(Each.At));
			if (Share < 0.0 || (bFound && Share >= Out.Share))
			{
				continue;
			}
			const double Length = std::sqrt(Way.X * Way.X + Way.Y * Way.Y + Way.Z * Way.Z);
			bFound = true;
			Out.Share = Share;
			Out.At = { Start.X + Way.X * Share, Start.Y + Way.Y * Share, Start.Z + Way.Z * Share };
			Out.Along = Length > 0.0 ? Vec{ Way.X / Length, Way.Y / Length, Way.Z / Length } : Vec{};
		}
	}
	return bFound;
}
}
