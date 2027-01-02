// The tests of the scene with both machines and their real shapes (issue #495), without Unreal.
// The whole scene is played here by the rules alone: where the vehicle drives, and what each
// shell takes.
//   run.ps1 -Stage machines-rules compiles and runs it. Exit code 0 only when all pass.
#include "Driving.h"
#include "GameData.h"
#include "TwoMachines.h"

#include <algorithm>
#include <cmath>
#include <iostream>
#include <map>
#include <numbers>
#include <set>
#include <sstream>

using namespace Scrap;

namespace
{
int Failures = 0;
constexpr double Delta = 1.0 / Data::Hertz;

void Expect(bool bOk, const std::string& What)
{
	Failures += bOk ? 0 : 1;
	std::cout << (bOk ? "PASS  " : "FAIL  ") << What << "\n";
}

Vec ToWorld(const Vec& Place, double Yaw, const Vec& Own)
{
	return { Place.X + Own.X * std::cos(Yaw) + Own.Z * std::sin(Yaw), Place.Y + Own.Y, Place.Z + Own.Z * std::cos(Yaw) - Own.X * std::sin(Yaw) };
}

Vec ToOwn(const Vec& Place, double Yaw, const Vec& World)
{
	return ToWorld({}, -Yaw, { World.X - Place.X, World.Y - Place.Y, World.Z - Place.Z });
}

struct Stop
{
	Vec At;
	double Yaw = 0.0;
};

Stop TestTheDrive()
{
	Driving Car(VehicleDesign(true));
	Car.Yaw = TwoMachines::VehicleYaw;
	Vec At = TwoMachines::VehiclePlace;
	double Metres = 0.0;
	double MostLeft = 0.0;
	double MostRight = 0.0;
	double NearestTank = 1000.0;
	double MostBetween = 0.0;
	double Before = 0.0;
	bool bSeen = true;
	int Frame = 0;
	for (; Frame < 60 * 20; ++Frame)
	{
		const TwoMachines::Order Now = TwoMachines::DriveAt(Frame * Delta, Car.Car.ForwardSpeed);
		if (Now.bOver && Car.Car.ForwardSpeed == 0.0)
		{
			break;
		}
		const Vec Speed = Car.Step(Now.Throttle, Now.Steer, Delta);
		At = { At.X + Speed.X * Delta, At.Y, At.Z + Speed.Z * Delta };
		Metres += Car.Car.ForwardSpeed * Delta;
		NearestTank = std::min(NearestTank, std::hypot(At.X - TwoMachines::TankPlace.X, At.Z - TwoMachines::TankPlace.Z));
		// Its corners, a little further out than they are.
		for (const double X : { -2.0, 2.0 })
		{
			for (const double Z : { -4.0, 4.0 })
			{
				bSeen &= TwoMachines::Sees(ToWorld(At, Car.Yaw, { X, 0.0, Z })) && TwoMachines::Sees(ToWorld(At, Car.Yaw, { X, 3.5, Z }));
			}
		}
		if ((Frame + 1) % TwoMachines::FramesBetween == 0)
		{
			MostLeft = std::max(MostLeft, Car.Car.SteerAngle);
			MostRight = std::min(MostRight, Car.Car.SteerAngle);
			MostBetween = std::max(MostBetween, std::abs(Metres - Before) / 0.75);
			Before = Metres;
		}
	}
	const double Degrees = 180.0 / std::numbers::pi;
	std::cout << "drive: " << Frame * Delta << " s, " << Metres << " m, to " << At.X << ", " << At.Z << " yaw " << Car.Yaw * Degrees << ", steered " << MostLeft * Degrees << " and "
		<< MostRight * Degrees << ", nearest to the tank " << NearestTank << " m\n";
	Expect(Frame < 60 * 20, "the vehicle stops by itself");
	// Well over what the criterion asks: 90 degrees, and 5 to each side.
	Expect(Metres / 0.75 * Degrees > 360.0, "its wheels roll more than once round");
	Expect(MostLeft * Degrees > 10.0 && MostRight * Degrees < -10.0, "its front wheels are steered both ways when it is noted");
	Expect(MostBetween < 2.0 * std::numbers::pi, "no whole turn of a wheel between two notes");
	Expect(bSeen, "all of it is in the picture, all the way");
	// What the tank gives is not collected by chance, and no shell passes through the other machine.
	Expect(NearestTank > 7.0, "it stays clear of the tank");
	for (const double X : { -2.0, 2.0 })
	{
		for (const double Z : { -4.5, 3.5 })
		{
			Expect(TwoMachines::Sees(ToWorld(TwoMachines::TankPlace, TwoMachines::TankYaw, { X, 3.5, Z })), "a corner of the tank is in the picture");
		}
	}
	return { At, Car.Yaw };
}

using Standing = std::map<std::string, std::set<Cell>>;
Standing Look(const Robot& Machine)
{
	Standing All;
	for (const PartPtr& One : Machine.GetParts())
	{
		std::ostringstream Name;
		Name << One->Type.Id << "@" << One->From.At.X << "," << One->From.At.Y << "," << One->From.At.Z;
		for (const Cube& Each : One->Cubes)
		{
			All[Name.str()].insert(Each.At);
		}
	}
	return All;
}

/** Fires all of it, every shell this far off, in metres, and returns what stands after each. */
std::vector<Standing> FireAll(const Stop& Vehicle, double Off, bool bSay)
{
	Robot Tank(Data::Tank);
	Robot Car(VehicleDesign(true));
	std::vector<Standing> After;
	bool bMetItsOwn = true;
	bool bWayIsFree = true;
	bool bBallMeetsIt = true;
	bool bTurretWhole = false;
	for (const TwoMachines::Target& Target : TwoMachines::Targets())
	{
		Robot& Machine = Target.bTank ? Tank : Car;
		const Robot& Other = Target.bTank ? Car : Tank;
		const Stop TankAt{ TwoMachines::TankPlace, TwoMachines::TankYaw };
		const Stop& Mine = Target.bTank ? TankAt : Vehicle;
		const Stop& Others = Target.bTank ? Vehicle : TankAt;
		const std::size_t First = TwoMachines::CountCubes(Machine, Target.Part);
		int Shells = 0;
		while (!TwoMachines::IsDone(Machine, Target, First) && Shells < TwoMachines::MostShells)
		{
			Vec From;
			Vec To;
			if (!TwoMachines::NextShell(Machine, Target, From, To))
			{
				break;
			}
			++Shells;
			From.Y += Off;
			To.Y += Off;
			From.Z -= Off;
			To.Z -= Off;
			Entry Met;
			const bool bMet = FindEntry(Machine, 0.0, From, To, Met);
			bMetItsOwn &= bMet && TwoMachines::PartAt(Machine, Met) == Target.Part;
			// The engine flies a ball of 3 cm: nothing may touch it before the cube it is fired at.
			for (const Vec& Side : { Vec{ 0.03, 0.0, 0.0 }, Vec{ -0.03, 0.0, 0.0 }, Vec{ 0.0, 0.03, 0.0 }, Vec{ 0.0, -0.03, 0.0 }, Vec{ 0.0, 0.0, 0.03 }, Vec{ 0.0, 0.0, -0.03 } })
			{
				Entry Edge;
				bBallMeetsIt &= FindEntry(Machine, 0.0, { From.X + Side.X, From.Y + Side.Y, From.Z + Side.Z }, { To.X + Side.X, To.Y + Side.Y, To.Z + Side.Z }, Edge) && TwoMachines::CellAt(Edge) == TwoMachines::CellAt(Met);
			}
			const Vec Start = ToOwn(Others.At, Others.Yaw, ToWorld(Mine.At, Mine.Yaw, From));
			const Vec End = ToOwn(Others.At, Others.Yaw, ToWorld(Mine.At, Mine.Yaw, Met.At));
			Entry Wrong;
			bWayIsFree &= !FindEntry(Other, 0.0, Start, End, Wrong);
			const PartType& Gun = FindType("heavy_cannon");
			Lost Gone;
			Machine.Hit(Met.At, Met.Along, Gun.Damage * (1.0 - Gun.BlastShare), Gone);
			Machine.Hit(Met.At, Met.Along, Gun.Damage * Gun.BlastShare, Gone);
			for (const Loose& Group : Gone.Groups)
			{
				const auto Has = [&](const std::string& Id) { return std::any_of(Group.Parts.begin(), Group.Parts.end(), [&](const PartPtr& One) { return One->Type.Id == Id; }); };
				bTurretWhole |= Target.Part == "turret_ring" && !Group.bScrap && !Group.bCoreGone && Has("turret") && Has("heavy_cannon");
			}
			After.push_back(Look(Machine));
		}
		if (bSay)
		{
			std::cout << Target.Part << ": " << Shells << " shells, " << First << " cubes before, " << TwoMachines::CountCubes(Machine, Target.Part) << " after\n";
			Expect(TwoMachines::IsDone(Machine, Target, First), Target.Part + ": done");
			Expect(Shells <= TwoMachines::MostShells / 2, Target.Part + ": with shells to spare");
			Expect(Machine.IsAlive(), Target.Part + ": the machine's core holds");
		}
	}
	if (bSay)
	{
		Expect(bMetItsOwn, "each shell meets the part it is fired at");
		Expect(bBallMeetsIt, "a shell's whole width meets that cube first");
		Expect(bWayIsFree, "no shell passes through the other machine");
		Expect(bTurretWhole, "the turret comes off in one piece, with its cannon");
	}
	return After;
}

void TestTheShells(const Stop& Vehicle)
{
	const std::vector<Standing> Wanted = FireAll(Vehicle, 0.0, true);
	// Both machines stand on flat ground, so that from run to run only a rounding can differ.
	for (const double Off : { -0.01, -0.001, 0.001, 0.01 })
	{
		Expect(FireAll(Vehicle, Off, false) == Wanted, "the same cubes, every shell " + std::to_string(Off) + " m off");
	}
}

void TestWhatIsGoneIsNotFiredAt()
{
	Robot Tank(Data::Tank);
	TwoMachines::Target Target = TwoMachines::Targets().back();
	Lost Gone;
	for (const PartPtr& One : std::vector<PartPtr>(Tank.GetParts()))
	{
		if (One->Type.Id == Target.Part)
		{
			Tank.Destroy(One, Gone);
		}
	}
	Vec From;
	Vec To;
	Expect(!TwoMachines::NextShell(Tank, Target, From, To), "a part that is gone is not fired at");
	Expect(TwoMachines::IsDone(Tank, Target, 12), "without its ring the turret is off");
}

void TestABrokenCubeKeepsItsPlace()
{
	Robot Car(VehicleDesign(true));
	for (const PartPtr& One : std::vector<PartPtr>(Car.GetParts()))
	{
		const Cube Aimed = One->Cubes.front();
		Lost Gone;
		Car.Damage(One, Aimed.At, 1000.0, Gone);
		Expect(!Gone.Broken.empty() && Gone.Broken[0].At == Aimed.At && Gone.Broken[0].Offset == Aimed.Offset && Gone.Broken[0].Facing == One->Facing,
			One->Type.Id + ": a broken cube says which it was in its part, and the part's facing");
		if (!Car.IsAlive())
		{
			break;
		}
	}
}
}

int main()
{
	const Stop Vehicle = TestTheDrive();
	TestTheShells(Vehicle);
	TestWhatIsGoneIsNotFiredAt();
	TestABrokenCubeKeepsItsPlace();
	std::cout << "machines: " << (Failures ? std::to_string(Failures) + " failed" : std::string("all passed")) << "\n";
	return Failures ? 1 : 0;
}
