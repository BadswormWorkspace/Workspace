// The tests of driving, shots and salvage, without Unreal. run.ps1 -Stage rules compiles and
// runs it. It needs nothing else: what compares with the first game's own runs is comparison.cpp.
// Prints a line for each check; exit code 0 only when all pass.
#include "Driving.h"
#include "GameData.h"
#include "Gun.h"
#include "LooseBody.h"
#include "Salvage.h"

#include <algorithm>
#include <cmath>
#include <iostream>
#include <sstream>

using namespace Scrap;

namespace
{
int Failures = 0;
constexpr double Tick = 1.0 / Data::Hertz;
constexpr double Degree = 3.14159265358979323846 / 180.0;

void Expect(bool bOk, const std::string& What)
{
	Failures += bOk ? 0 : 1;
	std::cout << (bOk ? "PASS  " : "FAIL  ") << What << "\n";
}

void Near(double Got, double Wanted, double Within, const std::string& What)
{
	std::ostringstream Line;
	Line << What << ": " << Got << ", wanted " << Wanted;
	Expect(std::abs(Got - Wanted) <= Within, Line.str());
}

PartPtr Find(const Robot& Machine, const std::string& Id)
{
	for (const PartPtr& One : Machine.GetParts())
	{
		if (One->Type.Id == Id)
		{
			return One;
		}
	}
	return nullptr;
}

/** Shoots cubes away until only this many are left. */
void Leave(Robot& Machine, const PartPtr& Target, std::size_t Count, Lost& Out)
{
	while (Target->Cubes.size() > Count)
	{
		const Cube Last = Target->Cubes.back();
		Machine.Damage(Target, Last.At, Last.Health, Out);
	}
}

// The figures with many decimals are Godot's own, from tools/reference.gd.
void TestTheWholeVehicle()
{
	const Robot Machine(VehicleDesign(false));
	const Motion& Now = Machine.GetMotion();
	Expect(Machine.GetParts().size() == 10 && Machine.IsAlive(), "the vehicle has its ten parts");
	Near(Now.Mass, 320.0, 1e-9, "it weighs");
	Near(Now.Mobility, 1.0, 1e-9, "its mobility");
	Near(Now.TopSpeed, 14.0, 1e-9, "its top speed");
	Near(Now.Wheelbase, 3.5, 1e-9, "its wheelbase");
	Expect(Now.bSteers && !Now.bDrags && Now.Curvature == 0.0, "it steers and nothing drags");
	Lost None;
	Robot Still(VehicleDesign(false));
	Still.Damage(Find(Still, "core"), Find(Still, "core")->Cubes[0].At, 0.0, None);
	Expect(None.Broken.empty() && None.Groups.empty(), "a blow of nothing takes nothing off");
}

void TestTheCannonWeighs()
{
	const Motion Now = Robot(VehicleDesign(true)).GetMotion();
	Near(Now.Mass, 432.5, 1e-9, "with the heavy cannon it weighs");
	Near(Now.Mobility, 0.832369942196532, 1e-9, "with the heavy cannon its mobility is");
}

void TestAWheelBreaksAtOnce()
{
	Robot Machine(VehicleDesign(false));
	const PartPtr Wheel = Find(Machine, "wheel");
	Lost Out;
	Machine.Damage(Wheel, Wheel->Cubes[0].At, 29.0, Out);
	Expect(Out.Broken.empty() && Machine.GetParts().size() == 10, "a cube with health left stays");
	Machine.Damage(Wheel, Wheel->Cubes[0].At, 1.0, Out);
	Expect(Out.Broken.size() == 1 && Out.Groups.size() == 1 && Out.Groups[0].bScrap && Out.Groups[0].Parts[0]->Cubes.size() == 4,
		"without one cube the wheel goes: one cube breaks and four fall as scrap");
	Expect(Machine.GetParts().size() == 9 && !Machine.GetMotion().bDrags, "with a wheel left on each side nothing drags");
	Machine.Damage(Wheel, Wheel->Cubes[0].At, 100.0, Out);
	Expect(Out.Broken.size() == 1, "a part that is off takes no more damage");
}

void TestOneSidePulls()
{
	for (const int Side : { -1, 1 })
	{
		const std::string Name = Side < 0 ? "left" : "right";
		Robot Machine(VehicleDesign(false));
		Lost Out;
		Machine.LoseSide(Side, Out);
		const Motion& Now = Machine.GetMotion();
		Expect(Out.Groups.size() == 2 && Machine.GetParts().size() == 8 && Now.bDrags, "without its " + Name + " wheels that side drags");
		Near(Now.Curvature, -Side * 0.0816352642339744, 1e-9, "and it turns, for each metre, by");
		Near(Now.Mobility, 0.578313253012048, 1e-9, "its mobility is");
	}
}

void TestWithoutWheels()
{
	Driving Vehicle(VehicleDesign(false));
	Lost Out;
	Vehicle.Machine.LoseSide(0, Out);
	const Motion& Now = Vehicle.Machine.GetMotion();
	Expect(Now.Mobility == 0.0 && !Now.bSteers && !Now.bDrags && Vehicle.Machine.IsAlive(), "without wheels it is alive and cannot move");
	Near(Now.Wheelbase, 3.9, 1e-9, "its wheelbase is a share of its length");
	Near(Vehicle.Machine.Bounds(true).Low.Y, 0.5, 1e-9, "its hull starts one cube up");
	for (int Count = 0; Count < 60; ++Count)
	{
		Vehicle.Step(1.0, 1.0, Tick);
	}
	Expect(Vehicle.Car.ForwardSpeed == 0.0 && Vehicle.Yaw == 0.0, "and the keys do nothing");
}

void TestStates()
{
	Robot Machine(VehicleDesign(false));
	const PartPtr Cabin = Find(Machine, "vehicle_cabin");
	Lost Out;
	Leave(Machine, Cabin, 29, Out);
	Expect(Cabin->State() == PartState::Working, "a cabin with 29 cubes of 48 works");
	Leave(Machine, Cabin, 28, Out);
	Expect(Cabin->State() == PartState::Stopped && !Cabin->Works(), "with 28 it has stopped");
	Leave(Machine, Cabin, 12, Out);
	Expect(Out.Groups.empty() && Find(Machine, "vehicle_gun"), "with 12 it still holds the turret");
	Leave(Machine, Cabin, 11, Out);
	Expect(Out.Groups.size() == 2 && Out.Groups[0].bScrap && Out.Groups[0].Parts[0]->Cubes.size() == 11, "with 11 it goes");
	Expect(Out.Groups.size() == 2 && !Out.Groups[1].bScrap && Out.Groups[1].Parts.size() == 2 && !Find(Machine, "vehicle_gun"),
		"and the turret comes off with its gun, in one piece");
}

void TestTheNeckAndTheCore()
{
	Robot Machine(VehicleDesign(true));
	Lost Out;
	Machine.Destroy(Find(Machine, "vehicle_turret"), Out);
	Expect(!Out.Groups.empty() && Out.Groups.back().Parts.size() == 1 && Out.Groups.back().Parts[0]->Type.Id == "heavy_cannon" && !Out.Groups.back().bScrap,
		"without the turret the cannon falls whole");
	Near(Machine.GetMotion().Mass, 288.5, 1e-9, "and the vehicle is lighter");
	Machine.Destroy(Find(Machine, "core"), Out);
	Expect(!Machine.IsAlive() && Machine.GetParts().empty() && Machine.GetMotion().Mobility == 0.0, "without the core nothing holds together");
}

void TestTheFormula()
{
	CarHandling Car;
	int Steps = 0;
	while (Car.ForwardSpeed < 14.0 && Steps < 1000)
	{
		Car.Step(1.0, 0.0, 14.0, 7.0, 3.5, Tick, 0.0);
		++Steps;
	}
	Near(Steps * Tick, 2.0, 0.02, "seconds to 14 m/s");
	double Metres = 0.0;
	for (; Car.ForwardSpeed > 0.0 && Steps < 2000; ++Steps)
	{
		Car.Step(-1.0, 0.0, 14.0, 7.0, 3.5, Tick, 0.0);
		Metres += std::max(Car.ForwardSpeed, 0.0) * Tick;
	}
	Near(Metres, 4.45, 0.2, "metres to stop");
	for (int Count = 0; Count < 300; ++Count)
	{
		Car.Step(-1.0, 0.0, 14.0, 7.0, 3.5, Tick, 0.0);
	}
	Near(Car.ForwardSpeed, -5.6, 1e-9, "speed backwards");

	CarHandling Parked;
	double Turned = 0.0;
	for (int Count = 0; Count < 60; ++Count)
	{
		Turned += Parked.Step(0.0, 1.0, 14.0, 7.0, 3.5, Tick, 0.1);
	}
	Expect(Turned == 0.0, "it does not turn where it stands");
	Near(Parked.SteerAngle, 34.0 * Degree, 1e-9, "its wheels are at their lock");
}

void TestItGoesOnFromWhatItMet()
{
	Driving Vehicle(VehicleDesign(false));
	Vehicle.Yaw = 0.7;
	Vehicle.Car.ForwardSpeed = 9.0;
	Vehicle.Car.LateralSpeed = -1.5;
	const Vec Wanted = Vehicle.Step(1.0, 0.3, Tick);
	const CarHandling Before = Vehicle.Car;
	Vehicle.Moved(Wanted);
	Near(Vehicle.Car.ForwardSpeed, Before.ForwardSpeed, 1e-9, "a free move leaves its speed");
	Near(Vehicle.Car.LateralSpeed, Before.LateralSpeed, 1e-9, "and its slide");
	Vehicle.Moved({});
	Expect(Vehicle.Car.ForwardSpeed == 0.0 && Vehicle.Car.LateralSpeed == 0.0, "a wall stops it");
}

constexpr double FineTick = Tick / 2.0;

/** Drives for some seconds. Returns how far its heading turned, in degrees, left positive. */
double Drive(LooseBody& Vehicle, double Seconds, double Throttle, double Steer)
{
	double Turned = 0.0;
	double Last = Vehicle.Yaw();
	for (int Count = 0; Count < std::lround(Seconds / FineTick); ++Count)
	{
		Vehicle.Step(Throttle, Steer, FineTick);
		Turned += std::remainder(Vehicle.Yaw() - Last, 360.0 * Degree);
		Last = Vehicle.Yaw();
	}
	return Turned / Degree;
}

/** The fastest it goes in ten seconds with no input. */
double Creep(LooseBody& Vehicle)
{
	double Most = 0.0;
	for (int Count = 0; Count < 10 * 120; ++Count)
	{
		Vehicle.Step(0.0, 0.0, FineTick);
		Most = std::max(Most, Vehicle.Speed());
	}
	return Most;
}

// The limits are those of the proposal: 10% of the game, under 0.05 m/s at rest.
void TestTheForcesDriveAsTheGame()
{
	LooseBody Vehicle(false);
	Expect(Creep(Vehicle) < 0.05, "on its springs it stands still");
	Near(Vehicle.Place().Y, 0.0, 0.02, "and at the height it was designed");
	double Seconds = 0.0;
	for (; Vehicle.Speed() < 14.0 * 0.95 && Seconds < 10.0; Seconds += FineTick)
	{
		Vehicle.Step(1.0, 0.0, FineTick);
	}
	Near(Seconds, 1.9, 0.19, "by forces, seconds to 95% of its top speed");
	Drive(Vehicle, 1.0, 1.0, 0.0);
	Near(Vehicle.Speed(), 14.0, 0.5, "its top speed");
	const Vec From = Vehicle.Place();
	for (Seconds = 0.0; Vehicle.Speed() > 0.2 && Seconds < 5.0; Seconds += FineTick)
	{
		Vehicle.Step(-1.0, 0.0, FineTick);
	}
	Near(std::hypot(Vehicle.Place().X - From.X, Vehicle.Place().Z - From.Z), 4.34, 0.43, "metres to stop");

	LooseBody Turning(false);
	Drive(Turning, 3.0, 1.0, 0.0);
	Near(Drive(Turning, 2.0, 1.0, 1.0), 63.9, 6.4, "two seconds to the left, in degrees");
	Near(Drive(Turning, 2.0, 1.0, -1.0), -60.4, 6.0, "then two to the right");

	LooseBody Heavy(true);
	Drive(Heavy, 4.0, 1.0, 0.0);
	Near(Heavy.Speed(), 11.65, 0.6, "with the heavy cannon its top speed");
}

void TestTheForcesWithoutWheels()
{
	for (const int Side : { -1, 1 })
	{
		const std::string Name = Side < 0 ? "without its left wheels " : "without its right wheels ";
		LooseBody Vehicle(false);
		Vehicle.LoseSide(Side);
		Drive(Vehicle, 1.0, 0.0, 0.0);
		Expect(-Side * Drive(Vehicle, 2.0, 1.0, 0.0) > 15.0, Name + "it pulls to that side");
		Drive(Vehicle, 6.0, 0.0, 0.0);
		Expect(Creep(Vehicle) < 0.05, Name + "it stands still");
		Expect(Side * Drive(Vehicle, 2.0, 0.5, Side) > 3.0, Name + "it can be steered the other way");
		Expect(Vehicle.Body.Up.Y > 0.9, Name + "it leans and does not fall over");
	}
	LooseBody Moving(false);
	Drive(Moving, 3.0, 1.0, 0.0);
	Moving.LoseSide(-1);
	Expect(Drive(Moving, 2.0, 1.0, 0.0) > 15.0, "losing them at full speed it turns to that side");
	LooseBody Bare(false);
	Drive(Bare, 2.0, 1.0, 0.0);
	Bare.LoseSide(0);
	Drive(Bare, 8.0, 1.0, 1.0);
	Expect(Bare.Speed() < 0.05 && Bare.Body.Up.Y > 0.9, "without wheels it slides on its hull and stops");
}

}

/** What all the pieces give together. */
Yield Everything(const Lost& Out)
{
	Yield All;
	for (const Loose& Piece : Out.Groups)
	{
		const Yield One = Settle(Piece);
		All.Scrap += One.Scrap;
		All.Parts.insert(All.Parts.end(), One.Parts.begin(), One.Parts.end());
	}
	std::sort(All.Parts.begin(), All.Parts.end());
	return All;
}

// The figures are those of the game's own test, test_salvage_rule.gd.
void TestWhatATankGives()
{
	const std::vector<std::string> TurretAndCannon = { "heavy_cannon", "turret" };
	{
		Robot Tank(Data::Tank);
		Lost Out;
		Tank.Destroy(Find(Tank, "core"), Out);
		const Yield All = Everything(Out);
		Expect(All.Parts.empty() && All.Scrap == 84, "a whole tank killed at its core leaves no part and 84 scrap, here " + std::to_string(All.Scrap));
	}
	{
		Robot Tank(Data::Tank);
		Lost Out;
		Tank.Destroy(Find(Tank, "turret_ring"), Out);
		Expect(!Out.Groups.empty() && Out.Groups.back().Parts.size() == 2 && !Out.Groups.back().bScrap, "without its ring, turret and cannon fall in one piece");
		Expect(Everything(Out).Parts == TurretAndCannon && Tank.IsAlive(), "both work, so both are recovered");
		Tank.Destroy(Find(Tank, "core"), Out);
		const Yield All = Everything(Out);
		Expect(All.Parts == TurretAndCannon && (All.Scrap == 62 || All.Scrap == 63), "then the core: 62 or 63 scrap in all, here " + std::to_string(All.Scrap));
	}
	{
		Robot Tank(Data::Tank);
		const PartPtr Cannon = Find(Tank, "heavy_cannon");
		Lost Out;
		Leave(Tank, Cannon, Cannon->Footprint.size() / 2, Out);
		Expect(Out.Groups.empty() && Cannon->State() == PartState::Stopped, "a cannon with half its cubes has stopped and stays on");
		Tank.Destroy(Find(Tank, "turret_ring"), Out);
		Expect(Everything(Out).Parts == std::vector<std::string>{ "turret" }, "it falls with the turret, and only the turret is recovered");
	}
	{
		Robot Tank(Data::Tank);
		const PartPtr Cannon = Find(Tank, "heavy_cannon");
		Lost Out;
		Leave(Tank, Cannon, 2, Out);
		const Yield All = Everything(Out);
		Expect(All.Parts.empty() && All.Scrap == 1, "a destroyed cannon with two cubes left gives one scrap and no part");
	}
	const PartType& Ring = FindType("turret_ring");
	Expect(WorthOf(FindType("turret")) == 33 && FieldScrap(Ring, 2) == 1 && FieldScrap(Ring, 1) == 0 && FieldScrap(FindType("track"), 44) == 12 && FieldScrap(FindType("core"), 8) == 0,
		"half a scrap for each cube, at most half the worth of the part, and nothing for a core");
}

void TestTheSlots()
{
	const std::vector<Slot>& Slots = VehicleSlots();
	for (const Slot& Place : Slots)
	{
		Expect(InSlot(Data::Vehicle, Place) != nullptr, "the vehicle starts with a part in the slot " + Place.Name);
		for (const Placement& Fit : Place.Takes)
		{
			Expect(CanStand(WithPart(Data::Vehicle, Place, Fit.Type)), Fit.Type + " stands in it");
		}
	}
	const auto MassWith = [&](std::size_t Index, const std::string& Type) { return Robot(WithPart(Data::Vehicle, Slots[Index], Type)).GetMotion().Mass; };
	Near(MassWith(0, "heavy_cannon"), 432.5, 1e-9, "with the cannon in the gun's slot it weighs");
	Near(MassWith(1, "turret_ring"), 314.0, 1e-9, "with the ring in the turret's");
	Near(MassWith(2, "glacis"), 327.0, 1e-9, "with the plate in front");
	Expect(!CanStand({ Data::Vehicle.begin(), Data::Vehicle.begin() + 4 }), "four loose wheels do not stand");
	std::vector<Placement> Twice = Data::Vehicle;
	Twice.push_back(Twice.back());
	Expect(!CanStand(Twice), "two parts cannot share a place");

	Stock Held;
	std::vector<Placement> Design = Data::Vehicle;
	Expect(!Held.Mount(Design, Slots[0], "heavy_cannon"), "what was not collected cannot be mounted");
	Held.Collect({ { "turret", "heavy_cannon" }, 5 });
	Expect(Held.Scrap == 38 && Held.CountOf("heavy_cannon") == 1 && Held.CountOf("turret") == 0, "the cannon is kept, and the turret, which has no slot, is 33 scrap");
	Expect(!Held.Mount(Design, Slots[2], "heavy_cannon"), "a cannon does not go in front");
	Expect(Held.Mount(Design, Slots[0], "heavy_cannon") && Held.CountOf("heavy_cannon") == 0 && Held.CountOf("vehicle_gun") == 1, "mounted, it gives back the gun that was there");
	Expect(InSlot(Design, Slots[0])->Type == "heavy_cannon" && Design.size() == Data::Vehicle.size(), "and the gun's slot holds the cannon");
	Expect(Held.Mount(Design, Slots[0], "vehicle_gun") && Held.CountOf("heavy_cannon") == 1, "and the other way round");

	Robot Worn(Data::Vehicle);
	Lost Out;
	Worn.LoseSide(-1, Out);
	Expect(DesignOf(Worn).size() == 8 && CanStand(DesignOf(Worn)), "the design of a vehicle without two wheels has not got them");
}

void TestTheGun()
{
	const Robot Light(VehicleDesign(false));
	const Robot Heavy(VehicleDesign(true));
	const PartPtr Turret = Find(Light, "vehicle_turret");
	const PartPtr Gun = Find(Light, "vehicle_gun");
	const PartPtr Cannon = Find(Heavy, "heavy_cannon");
	const Vec Left = { -50.0, 3.0, Turret->Middle().Z };
	double Angle = 0.0;
	int Steps = 0;
	for (; std::abs(Angle - 90.0 * Degree) > 1e-9 && Steps < 600; ++Steps)
	{
		Angle = TurnTo(*Turret, Angle, Left, Tick);
	}
	Near(Steps * Tick, 1.0, 0.02, "seconds to turn a quarter to the left");
	Near(TurnTo(*Turret, 170.0 * Degree, { 0.17, 3.0, 50.0 }, 1.0), -179.8 * Degree, 0.2 * Degree, "behind it, it goes the short way round");
	const Vec Muzzle = MuzzleOf(*Gun, 0.0);
	const Vec Aside = MuzzleOf(*Gun, 90.0 * Degree);
	Expect(std::abs(Muzzle.X) < 1e-9 && Muzzle.Z < -2.5 && Aside.X < -1.5, "its shots leave ahead of the barrel, and to the left when it is turned left");
	const auto Ray = [](double Yaw, double Pitch) { return Vec{ -std::sin(Yaw * Degree) * std::cos(Pitch * Degree), std::sin(Pitch * Degree), -std::cos(Yaw * Degree) * std::cos(Pitch * Degree) }; };
	Expect(CanFire(*Gun, 0.0, Ray(59.0, 0.0)) && !CanFire(*Gun, 0.0, Ray(61.0, 0.0)), "the light gun fires 60 degrees to a side");
	Expect(CanFire(*Cannon, 0.0, Ray(-7.9, 0.0)) && !CanFire(*Cannon, 0.0, Ray(-8.1, 0.0)), "the cannon only 8");
	Expect(CanFire(*Cannon, 90.0 * Degree, Ray(95.0, 0.0)) && !CanFire(*Cannon, 90.0 * Degree, Ray(0.0, 0.0)), "measured from where the turret points");
	Expect(CanFire(*Cannon, 0.0, Ray(0.0, 19.0)) && !CanFire(*Cannon, 0.0, Ray(0.0, 21.0)) && !CanFire(*Cannon, 0.0, Ray(0.0, -11.0)), "and it cannot point high or low");
}

/** What a machine has left after so many shots of a volley: each part with its cubes, and nothing once it is destroyed. */
struct LeftAfter
{
	std::string Volley;
	int Shots = 0;
	std::string Parts;
};

/** Where a vehicle is at the end of a phase of a scripted drive: metres, and degrees, left positive. */
struct PlaceAfter
{
	std::string Drive;
	std::string Phase;
	double X = 0.0;
	double Z = 0.0;
	double Yaw = 0.0;
};

// Both tables are taken from the first game's own runs. Change a figure only when the rule behind it is changed on purpose.
const std::vector<LeftAfter> ShotsLeave = {
	{ "ring", 24, "track:48 track:48 hull:106 glacis:16 engine_deck:24 core:7" },
	{ "ring", 48, "track:48 track:48 hull:87 glacis:16 engine_deck:20 core:2" },
	{ "front", 12, "track:47 track:46 hull:105 glacis:6 engine_deck:26 core:8 turret_ring:12 turret:66 heavy_cannon:12" },
	{ "front", 24, "track:45 track:43 hull:91 engine_deck:26 core:8 turret_ring:12 turret:66 heavy_cannon:12" },
	{ "track", 8, "track:48 track:44 hull:112 glacis:16 engine_deck:26 core:8 turret_ring:12 turret:66 heavy_cannon:12" },
	{ "track", 16, "track:48 hull:96 glacis:16 engine_deck:26 core:6 turret_ring:12 turret:66 heavy_cannon:12" },
	{ "through", 6, "track:48 track:43 hull:106 glacis:16 engine_deck:26 core:8 turret_ring:12 turret:66 heavy_cannon:12" },
	{ "through", 13, "track:48 hull:92 glacis:16 engine_deck:25 core:2 turret_ring:10 turret:66 heavy_cannon:12" },
	{ "through", 14, "" },
	{ "vehicle-side", 24, "wheel:5 wheel:5 wheel:5 vehicle_chassis:152 vehicle_ram:12 vehicle_cabin:37 core:8 vehicle_turret:12 vehicle_gun:12" },
	{ "vehicle-side", 48, "wheel:5 wheel:5 wheel:5 vehicle_chassis:135 vehicle_ram:12 vehicle_cabin:32 core:6 vehicle_turret:10 vehicle_gun:12" },
};

const std::vector<PlaceAfter> DrivesEnd = {
	{ "whole", "go", 0.0, -28.1167, 0.0 },
	{ "whole", "brake", 0.0, -31.8958, 0.0 },
	{ "whole", "rest", 0.0, -30.4063, 0.0 },
	{ "turn", "go", 0.0, -28.1167, 0.0 },
	{ "turn", "left", -8.4565, -46.1287, 63.9385 },
	{ "turn", "right", -20.7041, -60.6122, 3.5294 },
	{ "lost-left", "go", -4.3514, -10.3574, 54.0353 },
	{ "lost-left", "rest", -15.411, -12.8427, 109.3648 },
	{ "lost-left", "back", -9.6458, -13.6141, 81.9383 },
	{ "lost-right", "go", 4.3514, -10.3574, -54.0353 },
	{ "lost-right", "rest", 15.411, -12.8427, -109.3648 },
	{ "lost-right", "back", 9.6458, -13.6141, -81.9383 },
	{ "lost-held", "go", 0.4762, -6.3114, -9.541 },
	{ "lost-moving", "go", 0.0, -28.1167, 0.0 },
	{ "lost-moving", "after", -9.9178, -41.5487, 85.4401 },
	{ "lost-all", "go", 0.0, 0.0, 0.0 },
	{ "lost-all", "rest", 0.0, 0.0, 0.0 },
	{ "cannon", "go", 0.0, -37.01, 0.0 },
	{ "cannon", "brake", 0.0, -39.1716, 0.0 },
};

// The hole of a hit: which cubes go, and where what is left of the damage goes next.
void TestWhatTheShotsLeave()
{
	std::size_t Seen = 0;
	for (const Volley& Play : Data::Volleys)
	{
		Robot Machine(Play.bTank ? Data::Tank : Data::Vehicle);
		Lost Out;
		const std::size_t Before = Seen;
		for (int Shots = 1; Shots <= Play.Times * static_cast<int>(Play.At.size()); ++Shots)
		{
			Machine.Hit(Play.At[(Shots - 1) % Play.At.size()], Play.Direction, Play.Damage, Out);
			for (const LeftAfter& Wanted : ShotsLeave)
			{
				if (Wanted.Volley != Play.Name || Wanted.Shots != Shots)
				{
					continue;
				}
				std::string Left;
				for (const PartPtr& One : Machine.GetParts())
				{
					Left += (Left.empty() ? "" : " ") + One->Type.Id + ":" + std::to_string(One->Cubes.size());
				}
				++Seen;
				Expect(Left == Wanted.Parts, Play.Name + ", after " + std::to_string(Shots) + " shots: [" + Left + "]" + (Left == Wanted.Parts ? "" : ", wanted [" + Wanted.Parts + "]"));
			}
		}
		Expect(Seen > Before, Play.Name + ": its shots are looked at");
	}
	Expect(Seen == ShotsLeave.size(), "every line of the shots was looked at");
}

// The scripted shots run out of damage before they get that far, so this one has plenty. It goes in
// from the front at x 0.3, in the middle of a row of cubes half a metre apart: by hand, the one at
// x 1.75 is 1.45 m aside and the one at x -1.25 is 1.55 m. The hole reaches 1.5 m.
void TestHowFarAHitReaches()
{
	Robot Tank(Data::Tank);
	const Cell Within = { 3, 2, -6 };
	const Cell Beyond = { -3, 2, -6 };
	const auto Stands = [&](const Cell& At)
	{
		for (const PartPtr& One : Tank.GetParts())
		{
			if (std::any_of(One->Cubes.begin(), One->Cubes.end(), [&](const Cube& Each) { return Each.At == At; }))
			{
				return true;
			}
		}
		return false;
	};
	Expect(Stands(Within) && Stands(Beyond), "the tank has a cube on both sides of the shot");
	Lost Out;
	Tank.Hit({ 0.3, 1.25, -3.0 }, { 0.0, 0.0, 1.0 }, 10000.0, Out);
	Expect(!Stands(Within), "a hit with damage to spare takes the cube 1.45 m aside");
	Expect(Tank.IsAlive() && Stands(Beyond), "and leaves the one 1.55 m aside");
}

// Steering, the grip across, the pull of a dead side. The limits are those of the comparison.
void TestWhereTheDrivesEnd()
{
	std::size_t Seen = 0;
	for (const Scenario& Play : Data::Scenarios)
	{
		if (Play.bWall)
		{
			continue;
		}
		Driving Vehicle(VehicleDesign(Play.bCannon));
		double X = 0.0;
		double Z = 0.0;
		int Frame = 0;
		const std::size_t Before = Seen;
		for (const Phase& Each : Play.Phases)
		{
			for (int Count = 0; Count < Each.Frames; ++Count, ++Frame)
			{
				if (!Play.Lose.empty() && Frame == Play.LoseAt)
				{
					Lost Out;
					Vehicle.Machine.LoseSide(Play.Lose == "left" ? -1 : Play.Lose == "right" ? 1 : 0, Out);
				}
				// The run these figures come from was not quite at rest here: see comparison.cpp.
				if (Each.Name == "back" && Count == 0 && std::abs(Vehicle.Car.ForwardSpeed) < 1e-9)
				{
					Vehicle.Car.ForwardSpeed = 1e-39;
				}
				const Vec Velocity = Vehicle.Step(Each.Throttle, Each.Steer, Tick);
				X += Velocity.X * Tick;
				Z += Velocity.Z * Tick;
			}
			for (const PlaceAfter& Wanted : DrivesEnd)
			{
				if (Wanted.Drive != Play.Name || Wanted.Phase != Each.Name)
				{
					continue;
				}
				++Seen;
				const double Off = std::hypot(X - Wanted.X, Z - Wanted.Z);
				const double Bent = std::abs(std::remainder(Vehicle.Yaw / Degree - Wanted.Yaw, 360.0));
				std::ostringstream Line;
				Line << Play.Name << ", at the end of " << Each.Name << ": " << Off << " m and " << Bent << " degrees off";
				Expect(Off <= 0.05 && Bent <= 0.5, Line.str());
			}
		}
		Expect(Seen > Before, Play.Name + ": its drive is looked at");
	}
	Expect(Seen == DrivesEnd.size(), "every line of the drives was looked at");
}

int main()
{
	TestTheWholeVehicle();
	TestTheCannonWeighs();
	TestAWheelBreaksAtOnce();
	TestOneSidePulls();
	TestWithoutWheels();
	TestStates();
	TestTheNeckAndTheCore();
	TestTheFormula();
	TestItGoesOnFromWhatItMet();
	TestTheForcesDriveAsTheGame();
	TestTheForcesWithoutWheels();
	TestWhatATankGives();
	TestTheSlots();
	TestTheGun();
	TestWhatTheShotsLeave();
	TestHowFarAHitReaches();
	TestWhereTheDrivesEnd();
	std::cout << (Failures ? "rules: FAIL\n" : "rules: PASS\n");
	return Failures ? 1 : 0;
}
