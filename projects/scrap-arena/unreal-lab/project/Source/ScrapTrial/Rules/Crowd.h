// The scene with many vehicles (issue #398, window 5): where each one drives, how it keeps
// to its circle, and where a shot meets a vehicle. They are no rules of the game and no
// enemy's thinking: every run gives the same orders, so that the frame times compare.
#pragma once

#include "Robot.h"

namespace Scrap
{
constexpr int MostVehicles = 32;
/** In metres, and metres a second: as tight as the game's steering allows at that speed. */
constexpr double CircleRadius = 8.0;
constexpr double CircleSpeed = 4.0;

/** One vehicle's place: it goes round Centre to the left, and starts heading this way. */
struct Circle
{
	Vec Centre;
	double Yaw = 0.0;

	/** Where on its circle a vehicle that heads this way is. */
	Vec At(double Heading) const;
	/** Where a destroyed one comes back: across the circle from the other one there, if there is one. */
	Circle Back(const Vec* Other) const;
};

/** So many places, two on each circle, the circles in rows of four round the middle of open ground. */
std::vector<Circle> PlanCrowd(int Count);

/** A camera that looks along the rows, level across and down by Pitch, in radians. */
struct View
{
	Vec At;
	double Pitch = 0.0;
};

/** How wide the game's own camera sees from side to side: the tangent of half of it. At 16:9. */
constexpr double HalfWidth = 1.2448;
/** Behind the nearest row and above it: near, with all of them ahead. */
View ViewOf(const std::vector<Circle>& Places);
bool Sees(const View& From, const Vec& Point);

struct Orders
{
	double Throttle = 0.0;
	double Steer = 0.0;
};

/**
 * What keeps a vehicle on its circle, or brings it back after a push. A damaged one is slower:
 * the other one of the circle, Other, waits behind it instead of running into it.
 */
Orders FollowCircle(const Circle& Round, const Vec& At, double Yaw, double Speed, const Vec* Other = nullptr);

/** Where a shot meets a machine, as Robot::Hit wants it: with its joints straight. */
struct Entry
{
	Vec At;
	Vec Along;
	/** How much of the way from one end to the other, 0 to 1. */
	double Share = 1.0;
};

/** The first cube on a way through the machine's own space, its gun turned by GunAngle. False without any. */
bool FindEntry(const Robot& Machine, double GunAngle, const Vec& From, const Vec& To, Entry& Out);
}
