// A machine made of parts made of cubes: what it loses, and how it can move.
// From robot_module.gd, robot_graph.gd, robot_body.gd, side_pull.gd and
// wheel_motion.gd of the game. Upgrade levels are not in the trial.
#pragma once

#include "Types.h"

#include <memory>

namespace Scrap
{
enum class PartState { Intact, Working, Stopped, Destroyed };

struct Cube
{
	Cell At;
	/** Its cell in the part's own space. */
	Cell Offset;
	double Health = 0.0;
};

class Part
{
public:
	Part(const PartType& InType, const Placement& Place);

	PartState State() const;
	/** Whether it does what it is for. */
	bool Works() const;
	/** Whether some section has no cube left. */
	bool IsCut() const;
	double Mass() const;
	/** The middle of every cell it was built with. */
	Vec Middle() const;
	bool IsFaceOpen(const Cell& Direction) const;

	const PartType& Type;
	const Cell Facing;
	/** As its design put it there. */
	const Placement From;
	/** A working part linked to armour that works takes less damage. */
	bool bShielded = false;
	/** It links through all of these until it is destroyed. */
	std::vector<Cell> Footprint;
	/** The cubes still standing. */
	std::vector<Cube> Cubes;
	/** The joint it is mounted on, or nothing on the hull. */
	std::shared_ptr<Part> Mount;
};

using PartPtr = std::shared_ptr<Part>;

/** Parts that came off in one piece, with the cubes they have left. */
struct Loose
{
	std::vector<PartPtr> Parts;
	/** What is left of a destroyed part, not parts to collect. */
	bool bScrap = false;
	/** It came off because the core went, or after it. */
	bool bCoreGone = false;
};

struct BrokenCube
{
	const PartType* Type = nullptr;
	Cell At;
	/** Its cell in the part's own space, and the part's facing: which shape it has, and how that is turned. */
	Cell Offset;
	Cell Facing;
};

/** What a blow took off. */
struct Lost
{
	std::vector<BrokenCube> Broken;
	std::vector<Loose> Groups;
};

/** How it can move now. */
struct Motion
{
	double Mass = 0.0;
	/** 0 to 1: the thrust that works against the mass. */
	double Mobility = 0.0;
	double TopSpeed = 9.0;
	double Acceleration = 40.0;
	double Wheelbase = 0.0;
	/** Whether a wheel is left ahead of its centre of mass. */
	bool bSteers = false;
	/** One side drags: it turns by this for each metre ahead, positive to the left. */
	bool bDrags = false;
	double Curvature = 0.0;
	Vec MassCentre;
};

/** The box round some cubes. */
struct Box
{
	Vec Low;
	Vec High;
};

class Robot
{
public:
	explicit Robot(const std::vector<Placement>& Design);

	/**
	 * A shot that lands at a point, going in a direction, both in the machine's own
	 * space with its joints straight. It strikes the cube it enters; what is left of
	 * it goes on to the nearest ones, deeper sooner than to the sides (hole_rule.gd).
	 */
	void Hit(const Vec& At, const Vec& Direction, double Amount, Lost& Out);
	/** Takes health from one cube, and everything that follows from it. */
	void Damage(PartPtr Target, const Cell& At, double Amount, Lost& Out);
	/** As if each of its cubes had been shot away. */
	void Destroy(PartPtr Target, Lost& Out);
	/** Destroys the wheels of one side: -1 left, 1 right, 0 both. */
	void LoseSide(int Side, Lost& Out);

	const std::vector<PartPtr>& GetParts() const { return Parts; }
	const Motion& GetMotion() const { return Now; }
	bool IsAlive() const { return Core != nullptr; }
	/** Round the standing cubes. Only those on the hull, or not the wheels, when asked. */
	Box Bounds(bool bHullOnly, bool bWheels = true) const;
	/** Whether every part is linked to the core. */
	bool HoldsTogether() const;

private:
	/** Strikes one cube and returns how much of the blow that used up. */
	double Deal(const PartPtr& Target, const Cell& At, double Amount, Lost& Out);
	std::vector<std::vector<PartPtr>> Links() const;
	void Remove(const PartPtr& Target, Lost& Out);
	std::vector<std::vector<PartPtr>> Groups() const;
	void Refresh();

	std::vector<PartPtr> Parts;
	PartPtr Core;
	Motion Now;
};

const PartType& FindType(const std::string& Id);
/** The centre of a cell. The machine's origin is on the floor, in its middle. */
Vec CellCentre(const Cell& At);
/** The game's vehicle, with the heavy cannon in the place of its gun when asked. */
std::vector<Placement> VehicleDesign(bool bCannon);
/** What is left of the health of a machine's core, and how much a whole one has. */
double CoreHealth(const Robot& Machine);
double CoreHealthWhenWhole();
/** The parts a machine still has, whole again. */
std::vector<Placement> DesignOf(const Robot& Machine);
}
