// Aiming and firing a gun on a joint: robot_body.gd's aim_joints_at and
// fire_weapons_at, weapon_arc.gd and robot_module.gd's muzzle. Every place and
// direction is in the machine's own space, and a joint's angle is positive to the
// left, in radians.
#pragma once

#include "Robot.h"

namespace Scrap
{
/** Where a joint at this angle brings a point of what it carries. */
Vec TurnedBy(const Part& Joint, double Angle, const Vec& Point);
/** A joint's angle after one step towards a point. */
double TurnTo(const Part& Joint, double Angle, const Vec& Target, double Delta);
/** Where a gun's shots leave from, with its joint at this angle. */
Vec MuzzleOf(const Part& Gun, double Angle);
/** Whether it may fire that way. */
bool CanFire(const Part& Gun, double Angle, const Vec& Direction);
}
