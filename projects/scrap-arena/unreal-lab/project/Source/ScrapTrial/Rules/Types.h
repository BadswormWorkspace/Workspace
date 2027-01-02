// The rules of Scrap Arena in plain C++: nothing in this folder knows Unreal, so
// rules-test/ compiles it alone. They are the Godot game's rules, rewritten.
// Axes are the game's: x to the right, y up, z backwards, in metres.
#pragma once

#include <compare>
#include <string>
#include <vector>

namespace Scrap
{
struct Cell
{
	int X = 0;
	int Y = 0;
	int Z = 0;
	auto operator<=>(const Cell&) const = default;
};

struct Vec
{
	double X = 0.0;
	double Y = 0.0;
	double Z = 0.0;
};

struct Rgb
{
	double R = 0.0;
	double G = 0.0;
	double B = 0.0;
};

enum class Kind { Structure, Core, Locomotion, Weapon, Joint };
enum class Handling { Free, Tracks, Car };

/** One kind of part: module_type.gd, as far as the trial needs it. */
struct PartType
{
	std::string Id;
	std::string Name;
	Kind Is = Kind::Structure;
	std::vector<Cell> Cubes;
	double CubeHealth = 0.0;
	double CubeMass = 0.0;
	Rgb Color;
	std::vector<Cell> BlockedFaces;
	/** Shares of cubes left: below the first it stops, below the second it goes. */
	double WorkingFrom = 0.0;
	double StoppedFrom = 0.0;
	double Thrust = 0.0;
	Handling Drives = Handling::Free;
	double TopSpeed = 0.0;
	double Acceleration = 0.0;
	double WheelRadius = 0.0;
	/** The axes that tell its sections apart; all zero when it has none. */
	Cell SectionAxes;
};

/** Where a design puts a part. */
struct Placement
{
	std::string Type;
	Cell At;
	Cell Facing;
	bool bMounted = false;
	/** A cell of the joint it is mounted on. */
	Cell Mount;
};

/** The same input for some frames. Throttle 1 is forwards, steer 1 to the left. */
struct Phase
{
	std::string Name;
	int Frames = 0;
	double Throttle = 0.0;
	double Steer = 0.0;
};

struct Scenario
{
	std::string Name;
	bool bCannon = false;
	/** "left", "right", "all" or nothing, at the start of frame LoseAt. */
	std::string Lose;
	int LoseAt = 0;
	/** A slanting wall stands in its way. */
	bool bWall = false;
	std::vector<Phase> Phases;
};
}
