// What the first scene waits for, and what it tells the HUD, the sounds and the effects
// (issue #485): docs/scrap-arena/unreal-first-scene-data.md (#533). Who reads it changes nothing.
// The two ways it goes wrong are a proposal, not decided yet. How near a part is collected is
// not known here: the scene is only told that a piece was collected.
#pragma once

#include "Salvage.h"

namespace Scrap::FirstScene
{
/** How long the good news stays, before Enter plays again. */
constexpr double NoticeSeconds = 3.0;

/** The page calls it the phase. */
enum class Step { Cut, Collect, Done, Failed };
enum class Because { Nothing, CoreFirst, TurretBroke };
/** What a shell met: a structure is a pillar, a wall or the building; loose is a piece that came off. */
enum class Surface { Tank, Ground, Structure, Loose };
enum class Happened { ShotFired, ShellLanded, CubesBroken, TurretOff, TankCoreGone, TurretLanded, TurretCollected, Restarted };

/** Happens once. Only what its kind carries is filled in. */
struct Event
{
	Happened Is = Happened::ShotFired;
	Vec At;
	/** Of a shot. */
	Vec Direction;
	/** What a shell or the turret met. */
	Surface On = Surface::Ground;
	/** How many broke. */
	int Cubes = 0;
	/** Of the turret that comes off: whether it still works, and whether the tank's core still stood. */
	bool bWorks = false;
	bool bCoreStood = false;
};

class Scene
{
public:
	Step GetStep() const { return Now; }
	Because WhyFailed() const { return Why; }
	/** Whether Enter starts it again. */
	bool CanRestart() const;
	bool IsSoundOn() const { return bSound; }

	void Fire(const Vec& At, const Vec& Direction);
	/** A shell that meets anything but the tank. */
	void Land(Surface On, const Vec& At);
	/** A shell that meets the tank: the tank after all of it, and all that it took off. */
	void Strike(const Robot& Tank, const Lost& Gone, const Vec& At);
	/** The loose turret touches something for the first time. */
	void TurretLands(Surface On, const Vec& At);
	/** The player has collected a piece. Only one with the turret in it counts. */
	void Collect(const Yield& Found, const Vec& At);
	/** Time goes by. */
	void Wait(double Seconds);
	/** Enter. False, and nothing changes, while it cannot; otherwise the caller sets the machines up again. */
	bool Restart();
	void ToggleSound() { bSound = !bSound; }

	/** What has happened since the last time, in order. */
	std::vector<Event> Take();

private:
	Step Now = Step::Cut;
	Because Why = Because::Nothing;
	double SinceCollected = 0.0;
	bool bTurretOff = false;
	bool bTurretLanded = false;
	bool bCoreGone = false;
	/** The game starts muted. */
	bool bSound = false;
	std::vector<Event> Events;
};
}
