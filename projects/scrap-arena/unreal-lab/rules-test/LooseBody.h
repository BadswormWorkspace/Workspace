// A vehicle on its wheel forces over flat ground, without Unreal: one stiff body,
// gravity, and its hull's corners dragging where they touch. Unreal's own solver
// does this part in the trial; here it is only good enough to test the forces.
#pragma once

#include "GameData.h"
#include "WheelForces.h"

#include <algorithm>
#include <cmath>

namespace Scrap
{
class LooseBody
{
public:
	explicit LooseBody(bool bCannon)
		: Machine(VehicleDesign(bCannon))
	{
		Forces.Fit(Machine);
		Body.Centre = Machine.GetMotion().MassCentre;
	}

	void LoseSide(int Side)
	{
		const Vec Before = Machine.GetMotion().MassCentre;
		Lost Out;
		Machine.LoseSide(Side, Out);
		const Vec After = Machine.GetMotion().MassCentre;
		const Vec Moved = ToWorld({ After.X - Before.X, After.Y - Before.Y, After.Z - Before.Z });
		Body.Centre = { Body.Centre.X + Moved.X, Body.Centre.Y + Moved.Y, Body.Centre.Z + Moved.Z };
		Forces.Fit(Machine);
	}

	void Step(double Throttle, double Steer, double Delta)
	{
		const double Mass = Machine.GetMotion().Mass;
		std::vector<Ground> Under(Forces.GetWheels().size());
		for (Ground& One : Under)
		{
			One.bFound = true;
		}
		Push All = Forces.Step(Body, Under, Throttle, Steer, Delta);
		All.Force.Y -= 9.8 * Mass;
		const Box Hull = Machine.Bounds(true, false);
		const Vec Centre = Machine.GetMotion().MassCentre;
		for (int Corner = 0; Corner < 8; ++Corner)
		{
			const Vec From = ToWorld({ (Corner & 1 ? Hull.High.X : Hull.Low.X) - Centre.X, (Corner & 2 ? Hull.High.Y : Hull.Low.Y) - Centre.Y, (Corner & 4 ? Hull.High.Z : Hull.Low.Z) - Centre.Z });
			const double Height = Body.Centre.Y + From.Y;
			if (Height >= 0.0)
			{
				continue;
			}
			const Vec Turned = Cross(Body.Spin, From);
			const double X = Body.Velocity.X + Turned.X;
			const double Z = Body.Velocity.Z + Turned.Z;
			const double Load = std::max(0.0, -Height * 2e5 - (Body.Velocity.Y + Turned.Y) * 3e3);
			const double Speed = std::hypot(X, Z);
			const double Drag = Speed > 1e-9 ? std::min(0.25 * Load, Speed * Mass * 20.0) / Speed : 0.0;
			const Vec Force = { -X * Drag, Load, -Z * Drag };
			const Vec Torque = Cross(From, Force);
			All.Force = { All.Force.X + Force.X, All.Force.Y + Force.Y, All.Force.Z + Force.Z };
			All.Torque = { All.Torque.X + Torque.X, All.Torque.Y + Torque.Y, All.Torque.Z + Torque.Z };
		}

		Body.Velocity = { Body.Velocity.X + All.Force.X / Mass * Delta, Body.Velocity.Y + All.Force.Y / Mass * Delta, Body.Velocity.Z + All.Force.Z / Mass * Delta };
		// The spin in its own axes, where a box's inertia is three numbers.
		const Vec Size = { Hull.High.X - Hull.Low.X, Hull.High.Y - Hull.Low.Y, Hull.High.Z - Hull.Low.Z };
		const Vec Inertia = { Mass / 12.0 * (Size.Y * Size.Y + Size.Z * Size.Z), Mass / 12.0 * (Size.X * Size.X + Size.Z * Size.Z), Mass / 12.0 * (Size.X * Size.X + Size.Y * Size.Y) };
		Vec Spin = ToBody(Body.Spin);
		const Vec Torque = ToBody(All.Torque);
		const Vec Gyro = Cross(Spin, { Spin.X * Inertia.X, Spin.Y * Inertia.Y, Spin.Z * Inertia.Z });
		Spin = { Spin.X + (Torque.X - Gyro.X) / Inertia.X * Delta, Spin.Y + (Torque.Y - Gyro.Y) / Inertia.Y * Delta, Spin.Z + (Torque.Z - Gyro.Z) / Inertia.Z * Delta };
		Body.Spin = ToWorld(Spin);
		Body.Centre = { Body.Centre.X + Body.Velocity.X * Delta, Body.Centre.Y + Body.Velocity.Y * Delta, Body.Centre.Z + Body.Velocity.Z * Delta };
		const double Turn = std::sqrt(Dot(Body.Spin, Body.Spin));
		if (Turn > 1e-12)
		{
			const Vec Axis = { Body.Spin.X / Turn, Body.Spin.Y / Turn, Body.Spin.Z / Turn };
			Body.Right = Turned(Body.Right, Axis, Turn * Delta);
			Body.Up = Turned(Body.Up, Axis, Turn * Delta);
			Body.Back = Turned(Body.Back, Axis, Turn * Delta);
		}
	}

	/** Where the machine's origin is. */
	Vec Place() const
	{
		const Vec Centre = Machine.GetMotion().MassCentre;
		const Vec From = ToWorld({ -Centre.X, -Centre.Y, -Centre.Z });
		return { Body.Centre.X + From.X, Body.Centre.Y + From.Y, Body.Centre.Z + From.Z };
	}
	double Yaw() const { return std::atan2(Body.Back.X, Body.Back.Z); }
	double Speed() const { return std::hypot(Body.Velocity.X, Body.Velocity.Z); }

	Robot Machine;
	WheelForces Forces;
	BodyState Body;

private:
	static double Dot(const Vec& A, const Vec& B) { return A.X * B.X + A.Y * B.Y + A.Z * B.Z; }
	static Vec Cross(const Vec& A, const Vec& B) { return { A.Y * B.Z - A.Z * B.Y, A.Z * B.X - A.X * B.Z, A.X * B.Y - A.Y * B.X }; }
	Vec ToBody(const Vec& A) const { return { Dot(A, Body.Right), Dot(A, Body.Up), Dot(A, Body.Back) }; }
	Vec ToWorld(const Vec& A) const
	{
		return { Body.Right.X * A.X + Body.Up.X * A.Y + Body.Back.X * A.Z, Body.Right.Y * A.X + Body.Up.Y * A.Y + Body.Back.Y * A.Z, Body.Right.Z * A.X + Body.Up.Z * A.Y + Body.Back.Z * A.Z };
	}
	static Vec Turned(const Vec& A, const Vec& Axis, double Angle)
	{
		const Vec Aside = Cross(Axis, A);
		const double Kept = Dot(Axis, A) * (1.0 - std::cos(Angle));
		return { A.X * std::cos(Angle) + Aside.X * std::sin(Angle) + Axis.X * Kept, A.Y * std::cos(Angle) + Aside.Y * std::sin(Angle) + Axis.Y * Kept, A.Z * std::cos(Angle) + Aside.Z * std::sin(Angle) + Axis.Z * Kept };
	}
};
}
