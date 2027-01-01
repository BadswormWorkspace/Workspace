// The tests of the scene with many vehicles, without Unreal and without Godot.
//   run.ps1 -Stage building-rules compiles and runs it. Exit code 0 only when all pass.
#include "Crowd.h"
#include "Driving.h"
#include "GameData.h"
#include "Gun.h"

#include <algorithm>
#include <cmath>
#include <iostream>
#include <numbers>
#include <sstream>

using namespace Scrap;

namespace
{
int Failures = 0;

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

double Apart(const Vec& A, const Vec& B)
{
	return std::hypot(A.X - B.X, A.Z - B.Z);
}

void TestThePlaces()
{
	for (const int Count : { 3, 8, 16, 32 })
	{
		const std::vector<Circle> Places = PlanCrowd(Count);
		const std::string Name = std::to_string(Count) + " vehicles: ";
		Expect(static_cast<int>(Places.size()) == Count, Name + "as many places");
		double Closest = 1000.0;
		bool bInside = true;
		for (const Circle& One : Places)
		{
			// The lines on the ground are 100 m wide, and a vehicle reaches 3 m from its middle.
			bInside &= std::abs(One.Centre.X) + CircleRadius + 3.0 < 50.0;
			for (const Circle& Other : Places)
			{
				Closest = Apart(One.Centre, Other.Centre) < 1e-9 ? Closest : std::min(Closest, Apart(One.Centre, Other.Centre));
			}
		}
		Expect(bInside, Name + "all on the ground");
		// Two circles, and a vehicle's width on each, with air between.
		Expect(Closest >= 2.0 * CircleRadius + 4.0, Name + "no two circles meet");
		bool bOpposite = true;
		for (std::size_t Index = 0; Index + 1 < Places.size(); Index += 2)
		{
			const Circle& One = Places[Index];
			const Circle& Other = Places[Index + 1];
			bOpposite &= Apart(One.Centre, Other.Centre) < 1e-9 && std::abs(Apart(One.At(One.Yaw), Other.At(Other.Yaw)) - 2.0 * CircleRadius) < 1e-9;
		}
		Expect(bOpposite, Name + "two on each circle, across from each other");
		// Those that must hold are all in sight and near, all the way round.
		bool bSeen = true;
		double Farthest = 0.0;
		for (const Circle& One : Places)
		{
			for (double Heading = 0.0; Heading < 6.28; Heading += 0.05)
			{
				const Vec At = One.At(Heading);
				const View From = ViewOf(Places);
				bSeen &= Sees(From, { At.X, 0.0, At.Z }) && Sees(From, { At.X, 3.5, At.Z });
				Farthest = std::max(Farthest, std::hypot(Apart(At, From.At), From.At.Y));
			}
		}
		Expect(bSeen, Name + "all in sight");
		Expect(Count > 16 || Farthest < 75.0, Name + "the farthest from the camera: " + std::to_string(Farthest) + " m");
	}
	Expect(PlanCrowd(0).empty() && PlanCrowd(MostVehicles + 1).empty(), "no places for none, nor for too many");
}

/** A vehicle that goes where the formula says, over open ground. */
struct Mover
{
	Driving Body{ VehicleDesign(true) };
	Vec At;
	double Driven = 0.0;

	void Place(const Circle& Round)
	{
		Body = Driving(VehicleDesign(true));
		Body.Yaw = Round.Yaw;
		At = Round.At(Round.Yaw);
	}
	void Step(const Circle& Round, const Vec* Other = nullptr)
	{
		const Orders Now = FollowCircle(Round, At, Body.Yaw, std::hypot(Body.Car.ForwardSpeed, Body.Car.LateralSpeed), Other);
		const Vec Velocity = Body.Step(Now.Throttle, Now.Steer, 1.0 / 60.0);
		At = { At.X + Velocity.X / 60.0, 0.0, At.Z + Velocity.Z / 60.0 };
		Driven += std::hypot(Velocity.X, Velocity.Z) / 60.0;
	}
	Vec ToOwn(const Vec& Point) const
	{
		const double X = Point.X - At.X;
		const double Z = Point.Z - At.Z;
		return { X * std::cos(Body.Yaw) - Z * std::sin(Body.Yaw), Point.Y, Z * std::cos(Body.Yaw) + X * std::sin(Body.Yaw) };
	}
	Vec ToWorld(const Vec& Point) const
	{
		return { At.X + Point.X * std::cos(Body.Yaw) + Point.Z * std::sin(Body.Yaw), Point.Y, At.Z + Point.Z * std::cos(Body.Yaw) - Point.X * std::sin(Body.Yaw) };
	}
};

void TestWhatIsSeen()
{
	const View From = ViewOf(PlanCrowd(16));
	Expect(!Sees(From, { From.At.X, 0.0, From.At.Z + 10.0 }), "what is behind the camera is not seen");
	Expect(!Sees(From, { From.At.X + 60.0, 0.0, From.At.Z - 20.0 }), "nor what is far to the side");
	Expect(!Sees(From, { From.At.X, 60.0, From.At.Z - 20.0 }), "nor what is high above it");
	const Circle Round{ { 3.0, 0.0, 4.0 }, 0.0 };
	const Vec Other{ 3.0, 0.0, -9.0 };
	const Circle Again = Round.Back(&Other);
	const Vec Back = Again.At(Again.Yaw);
	Near(Back.X, 3.0, 1e-9, "one that comes back is across from the other on its circle, x");
	Near(Back.Z, 12.0, 1e-9, "and z");
	Near(Round.Back(nullptr).Yaw, Round.Yaw, 1e-9, "and where it began when it is alone");
}

void TestItKeepsBehindTheOther()
{
	const Circle Round{ { 3.0, 0.0, 4.0 }, 0.0 };
	const auto Drives = [&Round](const Vec* Other, double Speed) { return FollowCircle(Round, Round.At(1.0), 1.0, Speed, Other).Throttle; };
	const Vec Close = Round.At(1.6);
	const Vec Far = Round.At(1.0 + 3.14);
	const Vec Behind = Round.At(0.4);
	Expect(Drives(nullptr, 2.0) > 0.0, "alone it drives");
	Expect(Drives(&Far, 2.0) > 0.0, "with the other across it drives");
	Expect(Drives(&Behind, 2.0) > 0.0, "with the other close behind it drives");
	Expect(Drives(&Close, 2.0) < 0.0, "with the other close ahead it brakes");
	Expect(Drives(&Close, 0.0) == 0.0, "and then waits, it does not back into what comes");
}

/** One of the two is damaged, the other one is not. */
void TestADamagedOneIsNotRunInto()
{
	const std::vector<Circle> Places = PlanCrowd(2);
	for (const int Sides : { 1, 2 })
	{
		const std::string Name = Sides == 1 ? "the one ahead lost the wheels of one side: " : "the one ahead lost all its wheels: ";
		Mover Ahead;
		Mover Behind;
		Ahead.Place(Places[0]);
		Behind.Place(Places[1]);
		double Nearest = 1e9;
		for (int Frame = 0; Frame < 3600; ++Frame)
		{
			if (Frame == 300)
			{
				Lost Off;
				Ahead.Body.Machine.LoseSide(-1, Off);
				if (Sides == 2)
				{
					Ahead.Body.Machine.LoseSide(1, Off);
				}
			}
			const Vec Was = Ahead.At;
			Ahead.Step(Places[0], &Behind.At);
			Behind.Step(Places[1], &Was);
			Nearest = std::min(Nearest, Apart(Ahead.At, Behind.At));
		}
		std::cout << Name << "nearest " << Nearest << " m, driven " << Ahead.Driven << " m and " << Behind.Driven << " m\n";
		Expect(Ahead.Driven < Behind.Driven + 1.0, Name + "it is slower");
		Expect(Nearest >= 6.0, Name + "the other one does not run into it");
	}
}

void TestItKeepsToItsCircle()
{
	const Circle Round{ { 10.0, 0.0, -20.0 }, 0.7 };
	Near(Apart(Round.At(2.0), Round.Centre), CircleRadius, 1e-9, "it starts on its circle");
	Mover One;
	One.Place(Round);
	double Least = 1000.0;
	double Most = 0.0;
	for (int Frame = 0; Frame < 3600; ++Frame)
	{
		One.Step(Round);
		Least = std::min(Least, Apart(One.At, Round.Centre));
		Most = std::max(Most, Apart(One.At, Round.Centre));
	}
	Expect(Least > CircleRadius - 1.5 && Most < CircleRadius + 1.5, "for a minute it stays within 1.5 m of it: " + std::to_string(Least) + " to " + std::to_string(Most));
	Expect(One.Driven > 200.0, "and drives more than 200 m: " + std::to_string(One.Driven));
	// Pushed off it, and turned round.
	One.At = { 10.0 + 13.0, 0.0, -20.0 };
	One.Body.Yaw += std::numbers::pi;
	for (int Frame = 0; Frame < 600; ++Frame)
	{
		One.Step(Round);
	}
	Near(Apart(One.At, Round.Centre), CircleRadius, 1.5, "pushed off, it comes back");
}

void TestWhereAShotMeetsIt()
{
	const Robot Whole(VehicleDesign(true));
	Entry Met;
	// From its left, at the height of the core and through its middle.
	Expect(FindEntry(Whole, 0.0, { -10.0, 0.75, 0.0 }, { 10.0, 0.75, 0.0 }, Met), "a shot across it meets it");
	Near(Met.At.X, -1.5, 1e-6, "at its left side, 3 cells from the middle");
	Near(Met.Share, 8.5 / 20.0, 1e-6, "that far along the way");
	Expect(Met.Along.X > 0.0 && std::abs(Met.Along.Z) < 1e-9, "going right");
	Expect(!FindEntry(Whole, 0.0, { -10.0, 9.0, 0.0 }, { 10.0, 9.0, 0.0 }, Met), "a shot over it does not");
	Expect(!FindEntry(Whole, 0.0, { -10.0, 0.75, 0.0 }, { -5.0, 0.75, 0.0 }, Met), "nor one that ends before it");
	Expect(!FindEntry(Whole, 0.0, { -10.0, 0.75, 20.0 }, { 10.0, 0.75, 20.0 }, Met), "nor one behind it");

	// The barrel, over the front: height 3.25 m, from the turret's ring forwards.
	const Vec Left{ -10.0, 3.25, -2.25 };
	const Vec Right{ 10.0, 3.25, -2.25 };
	Expect(FindEntry(Whole, 0.0, Left, Right, Met), "straight, the barrel is over the front");
	Expect(!FindEntry(Whole, std::numbers::pi / 2.0, Left, Right, Met), "turned to the left, it is not there");
	const PartPtr Gun = *std::find_if(Whole.GetParts().begin(), Whole.GetParts().end(), [](const PartPtr& One) { return One->Type.Is == Kind::Weapon; });
	const Vec Tip = TurnedBy(*Gun->Mount, std::numbers::pi / 2.0, CellCentre({ 0, 6, -5 }));
	Expect(FindEntry(Whole, std::numbers::pi / 2.0, { Tip.X, 9.0, Tip.Z }, { Tip.X, 3.0, Tip.Z }, Met), "but to the left of it");
	Lost Off;
	Robot Struck(VehicleDesign(true));
	Struck.Hit(Met.At, Met.Along, 60.0, Off);
	Expect(!Off.Broken.empty() && Off.Broken.front().Type->Is == Kind::Weapon, "and a blow there breaks the barrel");

	// Through the hole of a cube that is gone it meets the next one.
	Robot Holed(VehicleDesign(true));
	Expect(FindEntry(Holed, 0.0, { -10.0, 1.25, 0.75 }, { 10.0, 1.25, 0.75 }, Met), "it meets the side");
	const double Before = Met.Share;
	Holed.Hit(Met.At, Met.Along, 45.0, Off);
	Expect(FindEntry(Holed, 0.0, { -10.0, 1.25, 0.75 }, { 10.0, 1.25, 0.75 }, Met) && Met.Share > Before, "and after a shell it goes deeper");

	Robot Gone(VehicleDesign(true));
	const std::vector<PartPtr> Parts = Gone.GetParts();
	Gone.Destroy(*std::find_if(Parts.begin(), Parts.end(), [](const PartPtr& One) { return One->Type.Is == Kind::Core; }), Off);
	Expect(!Gone.IsAlive() && !FindEntry(Gone, 0.0, { -10.0, 0.75, 0.0 }, { 10.0, 0.75, 0.0 }, Met), "without its core there is nothing to meet");
}

/** The whole scene by the formula: nobody pushes anybody, the rest is as in Unreal. */
void TestAMinuteOfIt(int Count)
{
	const std::vector<Circle> Places = PlanCrowd(Count);
	const PartType& Cannon = FindType("heavy_cannon");
	struct One
	{
		Mover Body;
		double Gun = 0.0;
		double Reload = 0.0;
		int Hits = 0;
		int Lost = 0;
	};
	std::vector<One> All(Places.size());
	for (std::size_t Index = 0; Index < All.size(); ++Index)
	{
		All[Index].Body.Place(Places[Index]);
	}
	int Fired = 0;
	int Landed = 0;
	std::size_t Cubes = 0;
	double Nearest = 1e9;
	for (int Frame = 0; Frame < 3600; ++Frame)
	{
		for (std::size_t Index = 0; Index < All.size(); ++Index)
		{
			One& Shooter = All[Index];
			One& Target = All[(Index + 1) % All.size()];
			const bool bPaired = (Index ^ 1) < All.size();
			const Vec Other = bPaired ? All[Index ^ 1].Body.At : Vec{};
			Shooter.Body.Step(Places[Index], bPaired ? &Other : nullptr);
			Nearest = bPaired ? std::min(Nearest, Apart(Shooter.Body.At, Other)) : Nearest;
			Shooter.Reload -= 1.0 / 60.0;
			const std::vector<PartPtr>& Parts = Shooter.Body.Body.Machine.GetParts();
			const auto Gun = std::find_if(Parts.begin(), Parts.end(), [](const PartPtr& Each) { return Each->Type.Is == Kind::Weapon && Each->Mount; });
			if (Gun == Parts.end())
			{
				continue;
			}
			const Box Size = Target.Body.Body.Machine.Bounds(false);
			const Vec Aim = Target.Body.ToWorld({ (Size.Low.X + Size.High.X) / 2.0, (Size.Low.Y + Size.High.Y) / 2.0, (Size.Low.Z + Size.High.Z) / 2.0 });
			const Vec Own = Shooter.Body.ToOwn(Aim);
			Shooter.Gun = TurnTo(*(*Gun)->Mount, Shooter.Gun, Own, 1.0 / 60.0);
			const Vec Muzzle = MuzzleOf(**Gun, Shooter.Gun);
			if (Shooter.Reload > 0.0 || !CanFire(**Gun, Shooter.Gun, { Own.X - Muzzle.X, Own.Y - Muzzle.Y, Own.Z - Muzzle.Z }))
			{
				continue;
			}
			Shooter.Reload = Cannon.FireInterval;
			++Fired;
			// As if it got there at once.
			const Vec From = Shooter.Body.ToWorld(Muzzle);
			const Vec To{ From.X + (Aim.X - From.X) * 2.0, From.Y + (Aim.Y - From.Y) * 2.0, From.Z + (Aim.Z - From.Z) * 2.0 };
			Entry Met;
			if (!FindEntry(Target.Body.Body.Machine, Target.Gun, Target.Body.ToOwn(From), Target.Body.ToOwn(To), Met))
			{
				continue;
			}
			++Landed;
			++Target.Hits;
			Lost Off;
			Target.Body.Body.Machine.Hit(Met.At, Met.Along, Cannon.Damage * (1.0 - Cannon.BlastShare), Off);
			Target.Body.Body.Machine.Hit(Met.At, Met.Along, Cannon.Damage * Cannon.BlastShare, Off);
			Cubes += Off.Broken.size();
			if (!Target.Body.Body.Machine.IsAlive())
			{
				++Target.Lost;
				const std::size_t Which = (Index + 1) % All.size();
				Target.Body.Place(Places[Which].Back((Which ^ 1) < All.size() ? &All[Which ^ 1].Body.At : nullptr));
				Target.Gun = 0.0;
			}
		}
	}
	double Least = 1e9;
	int Fewest = 1000;
	int Dead = 0;
	for (const One& Each : All)
	{
		Least = std::min(Least, Each.Body.Driven);
		Fewest = std::min(Fewest, Each.Hits);
		Dead += Each.Lost;
	}
	const std::string Name = std::to_string(Count) + " vehicles for a minute: ";
	std::cout << Name << Fired << " shells, " << Landed << " landed, " << Cubes << " cubes broken, " << Dead << " vehicles lost, the one that drove least " << Least << " m, the one hit least " << Fewest << " times, the nearest two of one circle " << Nearest << " m apart\n";
	// Each reaches 3 m from its middle.
	Expect(Nearest >= 6.0, Name + "two on one circle never touch");
	Expect(Least >= 30.0, Name + "in every place they drive 30 m or more");
	Expect(Fewest >= 1, Name + "each is hit");
	// Three take longer than a minute to lose one.
	Expect(Count < 8 || Dead > 0, Name + "some are lost, and come back whole");
}
}

int main()
{
	TestThePlaces();
	TestWhatIsSeen();
	TestItKeepsBehindTheOther();
	TestADamagedOneIsNotRunInto();
	TestItKeepsToItsCircle();
	TestWhereAShotMeetsIt();
	for (const int Count : { 3, 8, 16, 32 })
	{
		TestAMinuteOfIt(Count);
	}
	std::cout << (Failures ? "crowd: FAIL\n" : "crowd: PASS\n");
	return Failures ? 1 : 0;
}
