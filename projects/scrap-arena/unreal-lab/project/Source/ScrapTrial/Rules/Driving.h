// How the vehicle drives: car_handling.gd and player_robot.gd's _drive_car.
#pragma once

#include "Robot.h"

namespace Scrap
{
/** Where the front wheels are steered after one step: less, the faster it goes. */
double NextSteer(double Angle, double SteerInput, double Speed, double TopSpeed, double Delta);
/** The speed along its heading after one step: speeding up, braking or rolling. */
double NextSpeed(double Speed, double Throttle, double TopSpeed, double Acceleration, double Delta);

/** A car's speed, slide and steering. Angles in radians, positive to the left. */
class CarHandling
{
public:
	/** One step. Returns how far it turns. */
	double Step(double Throttle, double SteerInput, double TopSpeed, double Acceleration, double Wheelbase, double Delta, double Pull);

	double ForwardSpeed = 0.0;
	/** Across its heading, positive to its right. */
	double LateralSpeed = 0.0;
	double SteerAngle = 0.0;
};

/** The vehicle as the rules see it: its parts and how it moves over flat ground. */
class Driving
{
public:
	explicit Driving(const std::vector<Placement>& Design);

	/** Turns it, and returns the level velocity it wants. Moving it is the caller's. */
	Vec Step(double Throttle, double Steer, double Delta);
	/** The velocity it really had, when something stood in its way. */
	void Moved(const Vec& Velocity);

	Robot Machine;
	CarHandling Car;
	double Yaw = 0.0;
};
}
