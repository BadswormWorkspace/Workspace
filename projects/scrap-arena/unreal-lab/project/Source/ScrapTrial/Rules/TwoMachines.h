// The scene with both machines and their real shapes (issue #495): where they stand, how the
// vehicle drives and where each shell is fired from. They are no rules of the game: every run
// gives the same orders and fires at the same cubes, so that what the shells take compares.
#pragma once

#include "Crowd.h"

namespace Scrap::TwoMachines
{
// In the game's axes: metres, and angles in radians, positive to the left.
constexpr Vec TankPlace{ 8.0, 0.0, -2.0 };
constexpr double TankYaw = 2.3;
constexpr Vec VehiclePlace{ -10.0, 0.0, -4.0 };
constexpr double VehicleYaw = -1.5707963267948966;
/** The camera of the frames that are timed, and how wide it sees: the tangent of half of it, at 16:9. */
constexpr Vec CameraFrom{ 0.0, 5.0, 15.0 };
constexpr Vec CameraTo{ 0.0, 1.0, -2.0 };
constexpr double CameraHalfWidth = 0.9;
bool Sees(const Vec& Point);

/** What is noted while it drives is noted every half second. */
constexpr int FramesBetween = 30;

struct Order
{
	double Throttle = 0.0;
	double Steer = 0.0;
	/** It brakes, and is done once it stands. */
	bool bOver = false;
};
/** It sets off, steers to the left, then to the right, and brakes. */
Order DriveAt(double Seconds, double Speed);

/** A target that needs more ends the scene. */
constexpr int MostShells = 30;

/** One kind of part of one machine, and the side its shells come from. */
struct Target
{
	std::string Part;
	bool bTank = false;
	/** From the cube aimed at to where the shell starts, in the machine's own space. */
	Vec Away;
	/** Fired at until the turret comes off; the others until a cube does. */
	bool bCutsTurret = false;
};
/** In the order they are fired at. */
const std::vector<Target>& Targets();
/** How many cubes of this kind of part stand. */
std::size_t CountCubes(const Robot& Machine, const std::string& Part);
/** First is how many cubes stood before its first shell. */
bool IsDone(const Robot& Machine, const Target& At, std::size_t First);
/** The cell a way through the machine enters, and the kind of part that is there. */
Cell CellAt(const Entry& Met);
std::string PartAt(const Robot& Machine, const Entry& Met);
/** Where the next shell starts, and a point past the cube it is fired at, which it meets first. False when there is none. */
bool NextShell(const Robot& Machine, const Target& At, Vec& From, Vec& To);
}
