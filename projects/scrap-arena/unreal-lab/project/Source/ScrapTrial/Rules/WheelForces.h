// Driving by forces: a spring and a tyre at each wheel push a loose body, and the
// engine moves it. The speeds and the steering it aims for are the game's.
#pragma once

#include "Robot.h"

namespace Scrap
{
/** A moving body, in the game's axes and the world's metres. */
struct BodyState
{
	/** Its centre of mass, how fast that goes and how it spins, in radians a second. */
	Vec Centre;
	Vec Velocity;
	Vec Spin;
	/** Where its own axes point. */
	Vec Right{ 1.0, 0.0, 0.0 };
	Vec Up{ 0.0, 1.0, 0.0 };
	Vec Back{ 0.0, 0.0, 1.0 };
};

/** The ground under one wheel, as a plane. */
struct Ground
{
	bool bFound = false;
	Vec Point;
	Vec Normal{ 0.0, 1.0, 0.0 };
};

struct Push
{
	Vec Force;
	/** About the centre of mass. */
	Vec Torque;
};

struct SprungWheel
{
	/** Its middle as designed, in the machine's space. */
	Vec Middle;
	double Radius = 0.0;
	bool bFront = false;
	bool bWorks = false;
	/** How far the ground pushes it up from there, for drawing it. */
	double Lift = 0.0;
};

class WheelForces
{
public:
	/** Takes the wheels, mass and speeds the machine has now. Its steering goes on. */
	void Fit(const Robot& Machine);
	/** What the wheels do to the body for one step. Under holds one plane for each wheel. */
	Push Step(const BodyState& Body, const std::vector<Ground>& Under, double Throttle, double Steer, double Delta);

	const std::vector<SprungWheel>& GetWheels() const { return Wheels; }
	double SteerAngle = 0.0;

private:
	std::vector<SprungWheel> Wheels;
	Motion Now;
};
}
