// The view from the gunner's seat (issue #338): docs/scrap-arena/first-person-design.md, with the
// values its first build settled. Where the eye is, and how the crosshair stays on its point when the
// view changes. Angles are the rules' own: in radians, a turn to the left and a look up are positive.
#pragma once

#include "Robot.h"

namespace Scrap::GunnerSeat
{
/** The eye, in metres: to the left of the axis the turret turns on, as the player looks, and over the machine's top. */
constexpr double Aside = 1.0;
constexpr double OverTop = 1.0;
/** A ball this big round the eye stays out of walls and ceilings. */
constexpr double EyeRadius = 0.15;
/** How fast the eye follows the machine over a step, a second, and how far behind it may be. */
constexpr double StepFollow = 12.0;
constexpr double StepLag = 0.5;
/** The cabin's edges, until there is a model: how much of the screen each takes. */
constexpr double PostShare = 0.03;
constexpr double RoofShare = 0.025;
constexpr double LowerShare = 0.03;

/** Set when the machine is built, and there it stays, whatever comes off. */
struct Seat
{
	/** On the turret's axis, or the core's without a turret, as high as the machine's highest cube. */
	Vec Top;
	/** Of the part under it: the edges have it too. */
	Rgb Color;
	bool bOnTurret = false;
};

struct Look
{
	double Yaw = 0.0;
	double Pitch = 0.0;
};

Seat SeatOf(const Robot& Whole);
/** Whether the cabin's edges are still there: they go with the turret. */
bool HasEdges(const Seat& Place, const Robot& Now);
/** Where the eye is for this view: up from a point on the axis, then to the left. */
Vec EyeAt(const Vec& Axis, double Yaw, double Over, double Left);
/**
 * The view that has this point under the crosshair, from an eye that is as far to the left of From
 * as Left, whichever way it looks. False, and nothing changes, for a point too near to look at.
 */
bool LookAt(const Vec& From, double Left, const Vec& Point, Look& Out);
/** How far the eye is above or below its place while it follows a machine that rose by this. */
double Follow(double Lag, double Rise, double Seconds);
}
