#include "WheelForces.h"

#include "Driving.h"

#include <algorithm>
#include <cmath>
#include <numbers>

namespace Scrap
{
namespace
{
// First values, found with a small simulation of the same forces before the first
// run in Unreal. The load each spring is made for: a quarter of the game's vehicle.
constexpr double DesignLoad = 80.0;
constexpr double SpringHertz = 2.2;
constexpr double DampingRatio = 0.6;
constexpr double Gravity = 9.8;
// Past this travel, in metres, the spring is much harder.
constexpr double SoftTravel = 0.25;
constexpr double StopFactor = 6.0;
// How fast a tyre takes out the speed across it, each second, and the most it
// holds for its load. The game brakes at 22 m/s^2: no real tyre would.
constexpr double TyreGrip = 22.0;
constexpr double TyreHold = 3.0;
// 0 pushes level with the centre of mass and it never leans, 1 at the ground.
constexpr double Lean = 0.2;
// With one side's wheels gone its hull drags on the ground and turns it. That alone
// is less than the game's pull: this share of the game's rule is added to it.
constexpr double PullShare = 0.5;
// Lying further over than this, its wheels do not reach the ground.
constexpr double LeastUpright = 0.3;
constexpr double LowestWheel = -0.15;
constexpr double HighestWheel = 0.35;

const double SpringRate = DesignLoad * std::pow(2.0 * std::numbers::pi * SpringHertz, 2.0);
const double Damping = 2.0 * DampingRatio * std::sqrt(SpringRate * DesignLoad);
const double RestTravel = DesignLoad * Gravity / SpringRate;

Vec Plus(const Vec& A, const Vec& B)
{
	return { A.X + B.X, A.Y + B.Y, A.Z + B.Z };
}

Vec Minus(const Vec& A, const Vec& B)
{
	return { A.X - B.X, A.Y - B.Y, A.Z - B.Z };
}

Vec Scaled(const Vec& A, double By)
{
	return { A.X * By, A.Y * By, A.Z * By };
}

double Dot(const Vec& A, const Vec& B)
{
	return A.X * B.X + A.Y * B.Y + A.Z * B.Z;
}

Vec Cross(const Vec& A, const Vec& B)
{
	return { A.Y * B.Z - A.Z * B.Y, A.Z * B.X - A.X * B.Z, A.X * B.Y - A.Y * B.X };
}

/** The part of a direction that lies along the ground, of length 1. */
Vec OnGround(const Vec& Direction, const Vec& Normal)
{
	const Vec Flat = Minus(Direction, Scaled(Normal, Dot(Direction, Normal)));
	const double Length = std::sqrt(Dot(Flat, Flat));
	return Length > 1e-6 ? Scaled(Flat, 1.0 / Length) : Vec{};
}

struct Contact
{
	const SprungWheel* Wheel = nullptr;
	Vec At;
	Vec Normal;
	double Load = 0.0;
};
}

void WheelForces::Fit(const Robot& Machine)
{
	Now = Machine.GetMotion();
	Wheels.clear();
	for (const PartPtr& One : Machine.GetParts())
	{
		if (One->Type.WheelRadius > 0.0)
		{
			const Vec Middle = One->Middle();
			Wheels.push_back({ Middle, One->Type.WheelRadius, Middle.Z < Now.MassCentre.Z, One->Works(), 0.0 });
		}
	}
}

Push WheelForces::Step(const BodyState& Body, const std::vector<Ground>& Under, double Throttle, double Steer, double Delta)
{
	Push Out;
	const auto Apply = [&](const Vec& Force, const Vec& At)
	{
		Out.Force = Plus(Out.Force, Force);
		Out.Torque = Plus(Out.Torque, Cross(Minus(At, Body.Centre), Force));
	};
	const auto SpeedAt = [&](const Vec& At) { return Plus(Body.Velocity, Cross(Body.Spin, Minus(At, Body.Centre))); };

	// The springs: each wheel stands on its own piece of ground, straight up from it,
	// so that a machine that leans is not pushed aside by them.
	std::vector<Contact> Contacts;
	double Load = 0.0;
	double Driven = 0.0;
	for (std::size_t Index = 0; Index < Wheels.size(); ++Index)
	{
		SprungWheel& Wheel = Wheels[Index];
		Wheel.Lift = LowestWheel;
		if (Index >= Under.size() || !Under[Index].bFound)
		{
			continue;
		}
		const Vec& Normal = Under[Index].Normal;
		const double Upright = Dot(Body.Up, Normal);
		if (Upright < LeastUpright)
		{
			continue;
		}
		const Vec From = Minus(Wheel.Middle, Now.MassCentre);
		const Vec Middle = Plus(Body.Centre, Plus(Scaled(Body.Right, From.X), Plus(Scaled(Body.Up, From.Y), Scaled(Body.Back, From.Z))));
		const double Distance = Dot(Minus(Middle, Under[Index].Point), Normal) / Upright;
		Wheel.Lift = std::clamp(Wheel.Radius - Distance, LowestWheel, HighestWheel);
		const double Travel = Wheel.Radius + RestTravel - Distance;
		if (Travel <= 0.0)
		{
			continue;
		}
		const double Force = SpringRate * (Travel + StopFactor * std::max(0.0, Travel - SoftTravel)) - Damping * Dot(SpeedAt(Middle), Normal);
		if (Force <= 0.0)
		{
			continue;
		}
		Apply(Scaled(Normal, Force), Middle);
		Contacts.push_back({ &Wheel, Minus(Middle, Scaled(Body.Up, Distance)), Normal, Force });
		Load += Force;
		Driven += Wheel.bWorks ? Force : 0.0;
	}

	const double TopSpeed = Now.TopSpeed * Now.Mobility;
	const Vec Ahead = Scaled(Body.Back, -1.0);
	const double Speed = Dot(Body.Velocity, OnGround(Ahead, { 0.0, 1.0, 0.0 }));
	const double Length = std::max(1.0, std::hypot(Throttle, Steer));
	SteerAngle = Now.bSteers ? NextSteer(SteerAngle, Steer / Length, Speed, TopSpeed, Delta) : 0.0;
	const double Wanted = (NextSpeed(Speed, Throttle / Length, TopSpeed, Now.Acceleration, Delta) - Speed) / Delta;

	// The tyres: together they give the game's acceleration, each by its load.
	for (const Contact& Each : Contacts)
	{
		const Vec Forwards = OnGround(Ahead, Each.Normal);
		const double Angle = Each.Wheel->bFront ? SteerAngle : 0.0;
		const Vec Rolling = Plus(Scaled(Forwards, std::cos(Angle)), Scaled(Cross(Each.Normal, Forwards), std::sin(Angle)));
		const Vec Side = Cross(Rolling, Each.Normal);
		const Vec Pulled = Cross(Scaled(Each.Normal, Now.Curvature * PullShare * Speed), Minus(Each.At, Body.Centre));
		const double Slide = Dot(Minus(SpeedAt(Each.At), Pulled), Side);
		double Forward = Each.Wheel->bWorks ? Now.Mass * Wanted * Each.Load / Driven : 0.0;
		double Across = -TyreGrip * Now.Mass * Each.Load / Load * Slide;
		const double Whole = std::hypot(Forward, Across);
		const double Most = TyreHold * Each.Load;
		if (Whole > Most)
		{
			Forward *= Most / Whole;
			Across *= Most / Whole;
		}
		const double Height = Dot(Minus(Body.Centre, Each.At), Each.Normal);
		Apply(Plus(Scaled(Rolling, Forward), Scaled(Side, Across)), Plus(Each.At, Scaled(Each.Normal, Height * (1.0 - Lean))));
	}
	return Out;
}
}
