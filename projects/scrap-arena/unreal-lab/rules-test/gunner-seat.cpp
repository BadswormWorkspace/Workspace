// The tests of the gunner's seat (issue #338), without Unreal: the checks of
// docs/scrap-arena/first-person-design.md that hang on the machine's cubes and on angles.
//   run.ps1 -Stage first-scene-rules compiles and runs it. Exit code 0 only when all pass.
#include "Crowd.h"
#include "GameData.h"
#include "Gun.h"
#include "GunnerSeat.h"

#include <algorithm>
#include <cmath>
#include <iostream>
#include <numbers>

using namespace Scrap;
using namespace Scrap::GunnerSeat;

namespace
{
constexpr double Degree = std::numbers::pi / 180.0;
int Failures = 0;

void Expect(bool bOk, const std::string& What)
{
	Failures += bOk ? 0 : 1;
	std::cout << (bOk ? "PASS  " : "FAIL  ") << What << "\n";
}

bool Near(double A, double B, double By = 1e-6) { return std::abs(A - B) <= By; }

Vec Ahead(const Look& View)
{
	return { -std::sin(View.Yaw) * std::cos(View.Pitch), std::sin(View.Pitch), -std::cos(View.Yaw) * std::cos(View.Pitch) };
}

Vec Along(const Vec& From, const Vec& Way, double Far) { return { From.X + Way.X * Far, From.Y + Way.Y * Far, From.Z + Way.Z * Far }; }

/** How far a point is from the line the eye looks along. */
double OffLine(const Vec& Eye, const Look& View, const Vec& Point)
{
	const Vec Way = Ahead(View);
	const Vec To{ Point.X - Eye.X, Point.Y - Eye.Y, Point.Z - Eye.Z };
	const double Deep = To.X * Way.X + To.Y * Way.Y + To.Z * Way.Z;
	const Vec On = Along(Eye, Way, Deep);
	return Deep > 0.0 ? std::hypot(Point.X - On.X, Point.Y - On.Y, Point.Z - On.Z) : 1000.0;
}

const Part* TurretOf(const Robot& Machine)
{
	for (const PartPtr& One : Machine.GetParts())
	{
		if (One->Type.Is == Kind::Joint)
		{
			return One.get();
		}
	}
	return nullptr;
}

/**
 * The lowest the player can look, hull turned any way, with nothing of the machine within 24 px of the
 * crosshair. The turret is on the point under it, as in the game, or only faces the way the player looks.
 */
double ClearDownTo(const Robot& Machine, bool bOnPoint)
{
	// 24 px on a screen 720 high that sees 70 degrees: the first build's measure, the same angle on any screen.
	const double Ring = std::atan(24.0 / (360.0 / std::tan(35.0 * Degree)));
	const Seat Place = SeatOf(Machine);
	const Part* Gun = nullptr;
	for (const PartPtr& One : Machine.GetParts())
	{
		Gun = One->Type.Is == Kind::Weapon ? One.get() : Gun;
	}
	for (int Down = 0; Down <= 55; ++Down)
	{
		for (int Turned = 0; Turned < 360; Turned += 15)
		{
			const Look View{ Turned * Degree, -Down * Degree };
			const Vec Eye = EyeAt(Place.Top, View.Yaw, OverTop, Aside);
			// Where the middle of the view meets the ground, or far away.
			const double Far = Down > 0 ? std::min(Eye.Y / std::sin(Down * Degree), 200.0) : 200.0;
			const double Angle = bOnPoint ? TurnTo(*Gun->Mount, 0.0, Along(Eye, Ahead(View), Far), 1000.0) : View.Yaw;
			for (int Side = 0; Side < 8; ++Side)
			{
				const Look Edge{ View.Yaw + Ring * std::cos(Side * 45.0 * Degree) / std::cos(View.Pitch), View.Pitch + Ring * std::sin(Side * 45.0 * Degree) };
				Entry Met;
				if (FindEntry(Machine, Angle, Eye, Along(Eye, Ahead(Edge), 30.0), Met))
				{
					return Down - 1.0;
				}
			}
		}
	}
	return 55.0;
}
}

int main()
{
	const Robot Cannon(VehicleDesign(true));
	const Robot Vehicle(VehicleDesign(false));
	const Robot Tank(Data::Tank);

	struct Kept
	{
		std::string Name;
		const Robot* Machine;
		/** 25 by the design, for what the player can drive. The demo does not offer the tank: for it, what
		    first-person-design.md records as open, under "In Unreal". Offer it, and this has to be 25. */
		double ClearTo;
	};
	for (const auto& [Name, Machine, ClearTo] : { Kept{ "vehicle with the cannon", &Cannon, 25.0 }, { "vehicle", &Vehicle, 25.0 }, { "tank, not offered", &Tank, 17.0 } })
	{
		const Seat Place = SeatOf(*Machine);
		const Vec Axis = TurretOf(*Machine)->Middle();
		Expect(Place.bOnTurret && Near(Place.Top.X, Axis.X) && Near(Place.Top.Z, Axis.Z), Name + ": the seat is on the turret's axis");
		Expect(Near(Place.Top.Y, Machine->Bounds(false).High.Y), Name + ": and as high as its highest cube");
		Expect(Near(Place.Color.R, TurretOf(*Machine)->Type.Color.R), Name + ": in the turret's colour");
		const double Clear = ClearDownTo(*Machine, true);
		std::cout << Name << ": clear down to " << Clear << " degrees, " << ClearDownTo(*Machine, false) << " with the turret only facing that way\n";
		Expect(Clear >= ClearTo, Name + ": nothing of it is within 24 px of the crosshair, down to " + std::to_string(static_cast<int>(ClearTo)) + " degrees");
	}

	const Vec Eye = EyeAt({ 1.0, 3.0, 2.0 }, 0.0, 1.0, 1.0);
	Expect(Near(Eye.X, 0.0) && Near(Eye.Y, 4.0) && Near(Eye.Z, 2.0), "looking ahead, the eye is up and to the left");
	const Vec Turned = EyeAt({ 1.0, 3.0, 2.0 }, 90.0 * Degree, 1.0, 1.0);
	Expect(Near(Turned.X, 1.0) && Near(Turned.Z, 3.0), "looking to the left, it is behind the axis: still on the player's left");

	// The ways of the design's check, from near to far, from the seat and from behind the machine.
	double Worst = 0.0;
	for (int Round = 0; Round < 360; Round += 30)
	{
		for (const double Far : { 4.0, 18.0, 60.0, 200.0 })
		{
			for (const double High : { 0.0, 2.0, 12.0 })
			{
				for (const double Left : { 0.0, 0.4, Aside })
				{
					const Vec From{ 3.0, 4.0, -7.0 };
					const Vec Point{ From.X + Far * std::sin(Round * Degree), High, From.Z + Far * std::cos(Round * Degree) };
					Look View;
					const bool bSeen = LookAt(From, Left, Point, View);
					Worst = std::max(Worst, bSeen ? OffLine(EyeAt(From, View.Yaw, 0.0, Left), View, Point) : 1000.0);
				}
			}
		}
	}
	Expect(Worst < 1e-6, "the point stays under the crosshair, whichever way, near or far, high or low");
	Look Kept{ 0.3, -0.2 };
	Expect(!LookAt({ 0.0, 4.0, 0.0 }, 1.0, { 0.5, 0.0, 0.5 }, Kept) && Near(Kept.Yaw, 0.3) && Near(Kept.Pitch, -0.2), "a point nearer than the eye is aside leaves the view as it is");
	Expect(!LookAt({ 0.0, 4.0, 0.0 }, 0.0, { 0.0, 0.0, 0.0 }, Kept) && Near(Kept.Yaw, 0.3), "so does one right under the camera");

	const double Lag = Follow(0.0, 0.25, 1.0 / 60.0);
	Expect(Lag < -0.15 && Lag > -0.25, "over a step the eye stays behind at first");
	double Later = Lag;
	for (int Frame = 0; Frame < 60; ++Frame)
	{
		Later = Follow(Later, 0.0, 1.0 / 60.0);
	}
	Expect(std::abs(Later) < 0.001, "and has caught up within a second");
	Expect(Follow(0.0, 3.0, 0.001) >= -StepLag && Follow(0.0, -3.0, 0.001) <= StepLag, "never more than half a metre behind");
	Expect(Near(Follow(Lag, 0.0, 0.1), Follow(Follow(Lag, 0.0, 0.05), 0.0, 0.05)), "the same whatever the frame rate");

	Robot Shot(Data::Tank);
	const Seat Place = SeatOf(Shot);
	Expect(HasEdges(Place, Shot), "the cabin's edges are there with the turret");
	Lost Off;
	for (const PartPtr& One : std::vector<PartPtr>(Shot.GetParts()))
	{
		if (One->Type.Is == Kind::Joint)
		{
			Shot.Destroy(One, Off);
		}
	}
	Expect(Shot.IsAlive() && !HasEdges(Place, Shot), "and gone with it, the machine still standing");
	std::vector<Placement> Bare;
	std::copy_if(Data::Tank.begin(), Data::Tank.end(), std::back_inserter(Bare), [](const Placement& One) { return One.Type == "hull" || One.Type == "core"; });
	const Robot Low(Bare);
	const Seat OnCore = SeatOf(Low);
	Expect(!OnCore.bOnTurret && HasEdges(OnCore, Low), "without a turret the seat is over the core, edges and all");

	std::cout << "gunner-seat: " << (Failures ? std::to_string(Failures) + " failed" : std::string("all passed")) << "\n";
	return Failures ? 1 : 0;
}
