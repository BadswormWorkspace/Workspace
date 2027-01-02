#include "GunnerSeat.h"

#include <algorithm>
#include <cmath>

namespace Scrap::GunnerSeat
{
Seat SeatOf(const Robot& Whole)
{
	const std::vector<PartPtr>& Parts = Whole.GetParts();
	const auto First = [&](Kind Wanted) { return std::find_if(Parts.begin(), Parts.end(), [&](const PartPtr& One) { return One->Type.Is == Wanted; }); };
	auto Under = First(Kind::Joint);
	Seat Out;
	Out.bOnTurret = Under != Parts.end();
	Under = Out.bOnTurret ? Under : First(Kind::Core);
	if (Under != Parts.end())
	{
		Out.Top = (*Under)->Middle();
		Out.Color = (*Under)->Type.Color;
	}
	Out.Top.Y = Whole.Bounds(false).High.Y;
	return Out;
}

bool HasEdges(const Seat& Place, const Robot& Now)
{
	const std::vector<PartPtr>& Parts = Now.GetParts();
	return !Place.bOnTurret || std::any_of(Parts.begin(), Parts.end(), [](const PartPtr& One) { return One->Type.Is == Kind::Joint; });
}

Vec EyeAt(const Vec& Axis, double Yaw, double Over, double Left)
{
	return { Axis.X - Left * std::cos(Yaw), Axis.Y + Over, Axis.Z + Left * std::sin(Yaw) };
}

bool LookAt(const Vec& From, double Left, const Vec& Point, Look& Out)
{
	const double X = Point.X - From.X;
	const double Z = Point.Z - From.Z;
	const double Flat = std::hypot(X, Z);
	// Nearer than this it would have to turn right round for a hand's width.
	if (Flat < Left + 0.1)
	{
		return false;
	}
	// The eye goes round with the view: seen from the axis, the point is always as far to the left as the eye.
	Out.Yaw = std::atan2(-X, -Z) - std::asin(Left / Flat);
	Out.Pitch = std::atan2(Point.Y - From.Y, std::sqrt(Flat * Flat - Left * Left));
	return true;
}

double Follow(double Lag, double Rise, double Seconds)
{
	return std::clamp(Lag - Rise, -StepLag, StepLag) * std::exp(-StepFollow * Seconds);
}
}
