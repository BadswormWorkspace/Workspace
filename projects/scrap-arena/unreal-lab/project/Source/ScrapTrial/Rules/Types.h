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
	/** Armour: the working parts linked to it take less damage. */
	bool bShields = false;
	/** How fast a joint turns what it carries, in degrees a second. */
	double TurnRate = 90.0;
	/** Where its shots leave from, in its own space, and how far off the cube's middle. */
	Cell MuzzleCube;
	Vec MuzzleOffset;
	/** Seconds from a shot to the next, and metres a second. */
	double FireInterval = 0.5;
	double ShotSpeed = 50.0;
	double Damage = 10.0;
	/** The share of its damage that goes off where the shot lands. */
	double BlastShare = 0.0;
	/** How far that reaches, in metres, and the speed it gives a loose body, in metres a second. */
	double BlastRadius = 0.0;
	double BlastPush = 0.0;
	/** Degrees: how wide it fires, and how low and high. */
	double Arc = 150.0;
	double LowestPitch = -30.0;
	double HighestPitch = 45.0;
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

/** The same shots for both games: each place in turn, so many times over. */
struct Volley
{
	std::string Name;
	bool bTank = false;
	double Damage = 0.0;
	int Times = 0;
	Vec Direction;
	std::vector<Vec> At;
};
}
