// The tests of the rules, without Unreal. run.ps1 -Stage rules compiles and runs it:
//   rules-test.exe <folder of the Godot reference>
// Prints a line for each check; exit code 0 only when all pass.
#include "Driving.h"
#include "GameData.h"
#include "LooseBody.h"

#include <algorithm>
#include <cmath>
#include <fstream>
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

/** Plays a scenario on open ground and keeps to Godot's own run, frame by frame. */
void TestAgainstGodot(const Scenario& Play, const std::string& Folder)
{
	std::ifstream File(Folder + "/" + Play.Name + "/frames.csv");
	std::string Row;
	if (!std::getline(File, Row))
	{
		Expect(false, Play.Name + ": no reference, run the stage reference first");
		return;
	}
	Driving Vehicle(VehicleDesign(Play.bCannon));
	double X = 0.0;
	double Z = 0.0;
	double Off = 0.0;
	double Bent = 0.0;
	double StartX = 0.0;
	double StartZ = 0.0;
	int Frame = 0;
	bool bWhole = true;
	for (const Phase& Each : Play.Phases)
	{
		for (int Count = 0; Count < Each.Frames; ++Count, ++Frame)
		{
			if (!Play.Lose.empty() && Frame == Play.LoseAt)
			{
				Lost Out;
				Vehicle.Machine.LoseSide(Play.Lose == "left" ? -1 : Play.Lose == "right" ? 1 : 0, Out);
			}
			// After a slide Godot's rounding can leave it a forward speed of about 1e-39
			// m/s, and then the first step backwards brakes instead of speeding up: 4 mm
			// a frame from there on. The trial has no such rest, so it is given one here.
			if (Each.Name == "back" && Count == 0 && std::abs(Vehicle.Car.ForwardSpeed) < 1e-9)
			{
				Vehicle.Car.ForwardSpeed = 1e-39;
			}
			const Vec Velocity = Vehicle.Step(Each.Throttle, Each.Steer, Tick);
			X += Velocity.X * Tick;
			Z += Velocity.Z * Tick;
			double Wanted[4] = {};
			std::string Name;
			char Comma = 0;
			bWhole = bWhole && std::getline(File, Row);
			std::istringstream Fields(Row);
			Fields >> Wanted[0] >> Comma;
			std::getline(Fields, Name, ',');
			Fields >> Wanted[1] >> Comma >> Wanted[2] >> Comma >> Wanted[3];
			bWhole = bWhole && !Fields.fail() && static_cast<int>(Wanted[0]) == Frame && Name == Each.Name;
			if (Frame == 0)
			{
				StartX = Wanted[1];
				StartZ = Wanted[2];
			}
			Off = std::max(Off, std::hypot(X - Wanted[1] + StartX, Z - Wanted[2] + StartZ));
			Bent = std::max(Bent, std::abs(std::remainder(Vehicle.Yaw - Wanted[3], 360.0 * Degree)) / Degree);
		}
	}
	std::ostringstream Line;
	Line << Play.Name << ": at most " << Off << " m and " << Bent << " degrees from Godot's run, in " << Frame << " frames";
	Expect(bWhole && Off <= 0.05 && Bent <= 0.5, Line.str());
}
}

int main(int Count, char** Arguments)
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
	for (const Scenario& Play : Data::Scenarios)
	{
		if (!Play.bWall)
		{
			TestAgainstGodot(Play, Count > 1 ? Arguments[1] : "");
		}
	}
	std::cout << (Failures ? "rules: FAIL\n" : "rules: PASS\n");
	return Failures ? 1 : 0;
}
