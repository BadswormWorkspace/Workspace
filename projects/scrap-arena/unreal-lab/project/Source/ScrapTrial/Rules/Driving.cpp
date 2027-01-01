#include "Driving.h"

#include "GameData.h"

#include <algorithm>
#include <cmath>

namespace Scrap
{
namespace
{
double MoveToward(double From, double To, double Most)
{
	return std::abs(To - From) <= Most ? To : From + (To > From ? Most : -Most);
}

int SignOf(double Value)
{
	return (Value > 0.0) - (Value < 0.0);
}
}

double CarHandling::Step(double Throttle, double SteerInput, double TopSpeed, double Acceleration, double Wheelbase, double Delta, double Pull)
{
	const double Gas = std::clamp(Throttle, -1.0, 1.0);
	const double Share = TopSpeed > 0.0 ? std::clamp(std::abs(ForwardSpeed) / TopSpeed, 0.0, 1.0) : 0.0;
	const double Lock = Data::MaxSteer + (Data::MinSteer - Data::MaxSteer) * Share;
	SteerAngle = MoveToward(SteerAngle, std::clamp(SteerInput, -1.0, 1.0) * Lock, Data::SteerRate * Delta);

	const double Target = Gas * TopSpeed * (Gas < 0.0 ? Data::ReverseShare : 1.0);
	double Rate = Acceleration;
	if (TopSpeed <= 0.0 || (ForwardSpeed != 0.0 && Target != 0.0 && SignOf(Target) != SignOf(ForwardSpeed)))
	{
		Rate = Data::Brake;
	}
	else if (std::abs(Target) < std::abs(ForwardSpeed))
	{
		Rate = std::abs(Gas) < 1e-5 ? Data::Drag : std::max(Acceleration, Data::Drag);
	}
	const double Along = MoveToward(ForwardSpeed, Target, Rate * Delta);
	const double Turned = Along * (std::tan(SteerAngle) / std::max(Wheelbase, Data::MinWheelbase) + Pull) * Delta;
	// The body turns under its momentum: what was ahead is now partly sideways.
	const double Aside = LateralSpeed;
	ForwardSpeed = Along * std::cos(Turned) - Aside * std::sin(Turned);
	LateralSpeed = (Aside * std::cos(Turned) + Along * std::sin(Turned)) * std::exp(-Data::Grip * Delta);
	return Turned;
}

Driving::Driving(const std::vector<Placement>& Design)
	: Machine(Design)
{
}

Vec Driving::Step(double Throttle, double Steer, double Delta)
{
	if (!Machine.IsAlive())
	{
		Car = CarHandling();
		return {};
	}
	const Motion& Now = Machine.GetMotion();
	if (!Now.bSteers)
	{
		Car.SteerAngle = 0.0;
	}
	// The two inputs are one vector, never longer than 1: both keys at once give less of each.
	const double Length = std::max(1.0, std::hypot(Throttle, Steer));
	Yaw += Car.Step(Throttle / Length, Now.bSteers ? Steer / Length : 0.0, Now.TopSpeed * Now.Mobility, Now.Acceleration, Now.Wheelbase, Delta, Now.Curvature);
	const double Cos = std::cos(Yaw);
	const double Sin = std::sin(Yaw);
	return { Car.LateralSpeed * Cos - Car.ForwardSpeed * Sin, 0.0, -Car.LateralSpeed * Sin - Car.ForwardSpeed * Cos };
}

void Driving::Moved(const Vec& Velocity)
{
	const double Cos = std::cos(Yaw);
	const double Sin = std::sin(Yaw);
	Car.ForwardSpeed = -(Velocity.X * Sin + Velocity.Z * Cos);
	Car.LateralSpeed = Velocity.X * Cos - Velocity.Z * Sin;
}
}
