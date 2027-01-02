// The tests of the first scene's state (issue #485), without Unreal: the game's own tank is hit
// by the rules, and the scene is told what came off.
//   run.ps1 -Stage first-scene-rules compiles and runs it. Exit code 0 only when all pass.
#include "Crowd.h"
#include "FirstScene.h"
#include "GameData.h"
#include "Gun.h"

#include <algorithm>
#include <iostream>
#include <numbers>

using namespace Scrap;
using namespace Scrap::FirstScene;

namespace
{
int Failures = 0;

void Expect(bool bOk, const std::string& What)
{
	Failures += bOk ? 0 : 1;
	std::cout << (bOk ? "PASS  " : "FAIL  ") << What << "\n";
}

const Vec Here{ 1.0, 2.0, 3.0 };

PartPtr Find(const Robot& Machine, const std::string& Id)
{
	const auto Found = std::find_if(Machine.GetParts().begin(), Machine.GetParts().end(), [&](const PartPtr& One) { return One->Type.Id == Id; });
	return Found != Machine.GetParts().end() ? *Found : nullptr;
}

/** Takes cubes from a part until this many are left, or it goes. */
void Wear(Robot& Machine, const std::string& Id, std::size_t Left, Lost& Gone)
{
	for (PartPtr Target = Find(Machine, Id); Target && Target->Cubes.size() > Left; Target = Find(Machine, Id))
	{
		Machine.Damage(Target, Target->Cubes.front().At, 1000.0, Gone);
	}
}

std::vector<Happened> Kinds(const std::vector<Event>& Events)
{
	std::vector<Happened> All;
	for (const Event& One : Events)
	{
		All.push_back(One.Is);
	}
	return All;
}

/** One shell that wears these parts, in this order. */
struct Blow
{
	std::string Part;
	std::size_t Left = 0;
};
void Shoot(Scene& Play, Robot& Tank, const std::vector<Blow>& Blows)
{
	Lost Gone;
	for (const Blow& One : Blows)
	{
		Wear(Tank, One.Part, One.Left, Gone);
	}
	Play.Strike(Tank, Gone, Here);
}

Yield PieceWith(const std::vector<std::string>& Parts)
{
	return { Parts, 0 };
}

/** A scene whose turret is off and works. */
Scene TurretIsOff()
{
	Scene Play;
	Robot Tank(Data::Tank);
	Shoot(Play, Tank, { { "turret_ring", 0 } });
	Play.Take();
	return Play;
}

void TestTheStart()
{
	Scene Play;
	Expect(Play.GetStep() == Step::Cut && Play.WhyFailed() == Because::Nothing, "it starts by asking for the turret");
	Expect(!Play.CanRestart() && !Play.Restart(), "Enter does nothing while it is played");
	Expect(!Play.IsSoundOn(), "it starts muted");
	Expect(Play.Take().empty(), "nothing has happened yet");
}

void TestACleanCut()
{
	Scene Play;
	Robot Tank(Data::Tank);
	Shoot(Play, Tank, { { "turret_ring", 8 } });
	Expect(Play.GetStep() == Step::Cut, "a ring that still holds changes nothing");
	const std::vector<Event> First = Play.Take();
	Expect(Kinds(First) == std::vector{ Happened::ShellLanded, Happened::CubesBroken } && First[0].On == Surface::Tank && First[1].Cubes == 4, "a hit tells the shell, then how many cubes");

	Shoot(Play, Tank, { { "turret_ring", 0 } });
	const std::vector<Event> Second = Play.Take();
	Expect(Play.GetStep() == Step::Collect, "the turret off and working: collect it");
	Expect(Kinds(Second) == std::vector{ Happened::ShellLanded, Happened::CubesBroken, Happened::TurretOff } && Second[2].bWorks, "the turret off is told once the cubes are");
	Expect(Second.size() == 3 && Second[2].At.X == Here.X && Second[2].At.Y == Here.Y && Second[2].At.Z == Here.Z, "an event carries its place");

	Shoot(Play, Tank, { { "core", 0 } });
	Expect(Play.GetStep() == Step::Collect, "a core that goes after the turret changes nothing");
	Expect(Kinds(Play.Take()) == std::vector{ Happened::ShellLanded, Happened::CubesBroken, Happened::TankCoreGone }, "but it is told, and the turret is not off twice");
	Shoot(Play, Tank, {});
	Expect(Kinds(Play.Take()) == std::vector{ Happened::ShellLanded }, "a shell on the wreck breaks nothing and ends nothing again");
}

void TestTheCannonIsNotTheTurret()
{
	Scene Play;
	Robot Tank(Data::Tank);
	Shoot(Play, Tank, { { "heavy_cannon", 0 } });
	Expect(!Find(Tank, "heavy_cannon") && Play.GetStep() == Step::Cut, "the cannon off alone is not the turret");
}

void TestHowMuchOfTheTurret()
{
	for (const auto& [Left, Wanted] : { std::pair<std::size_t, Step>{ 40, Step::Collect }, { 39, Step::Failed } })
	{
		Scene Play;
		Robot Tank(Data::Tank);
		Shoot(Play, Tank, { { "turret", Left } });
		Expect(Play.GetStep() == Step::Cut, std::to_string(Left) + " cubes, still on: nothing yet");
		Shoot(Play, Tank, { { "turret_ring", 0 } });
		Expect(Play.GetStep() == Wanted, std::to_string(Left) + " cubes, off");
		Expect(Play.WhyFailed() == (Wanted == Step::Failed ? Because::TurretBroke : Because::Nothing), std::to_string(Left) + " cubes: why");
	}
}

void TestTheWaysItFails()
{
	struct Case
	{
		std::string Name;
		std::vector<Blow> Blows;
		Step Wanted;
		Because Why;
		std::vector<Happened> Told;
	};
	const std::vector<Happened> TurretFirst = { Happened::ShellLanded, Happened::CubesBroken, Happened::TurretOff, Happened::TankCoreGone };
	const std::vector<Happened> CoreFirst = { Happened::ShellLanded, Happened::CubesBroken, Happened::TankCoreGone, Happened::TurretOff };
	const std::vector<Happened> TurretOnly = { Happened::ShellLanded, Happened::CubesBroken, Happened::TurretOff };
	for (const Case& One : std::vector<Case>{
		{ "the core with the turret on", { { "core", 0 } }, Step::Failed, Because::CoreFirst, CoreFirst },
		{ "the turret destroyed while still on", { { "turret", 0 } }, Step::Failed, Because::TurretBroke, TurretOnly },
		{ "a broken turret and the core, in one shell", { { "turret", 39 }, { "core", 0 } }, Step::Failed, Because::TurretBroke, CoreFirst },
		// salvage-rule-design.md: what came off first is recovered.
		{ "the turret off, then the core, in one shell", { { "turret_ring", 0 }, { "core", 0 } }, Step::Collect, Because::Nothing, TurretFirst } })
	{
		Scene Play;
		Robot Tank(Data::Tank);
		Shoot(Play, Tank, One.Blows);
		Expect(Play.GetStep() == One.Wanted && Play.WhyFailed() == One.Why, One.Name);
		const std::vector<Event> Told = Play.Take();
		Expect(Kinds(Told) == One.Told, One.Name + ": in the order it happened");
		const auto Off = std::find_if(Told.begin(), Told.end(), [](const Event& Each) { return Each.Is == Happened::TurretOff; });
		Expect(Off != Told.end() && Off->bCoreStood == (One.Told != CoreFirst), One.Name + ": the turret says whether the core still stood");
		Expect(Play.CanRestart() == (One.Wanted == Step::Failed), One.Name + ": Enter at once, only if it failed");
		if (One.Wanted == Step::Failed)
		{
			Play.Collect(PieceWith({ "turret" }), Here);
			Expect(Play.GetStep() == Step::Failed, One.Name + ": nothing is collected any more");
		}
	}
}

void TestCollecting()
{
	Scene Early;
	Early.Collect(PieceWith({ "turret" }), Here);
	Expect(Early.GetStep() == Step::Cut, "no turret is collected before it is off");

	Scene Play = TurretIsOff();
	Play.Collect(PieceWith({ "track" }), Here);
	Play.Collect(PieceWith({}), Here);
	Expect(Play.GetStep() == Step::Collect && Play.Take().empty(), "another piece is not the turret");
	Play.Collect(PieceWith({ "heavy_cannon", "turret" }), Here);
	Expect(Play.GetStep() == Step::Done, "the turret with its cannon ends it well");
	Expect(Kinds(Play.Take()) == std::vector{ Happened::TurretCollected }, "and it is told once");
	Play.Collect(PieceWith({ "turret" }), Here);
	Expect(Play.Take().empty(), "not twice");
}

void TestTheNotice()
{
	Scene Play = TurretIsOff();
	Play.Wait(60.0);
	Play.Collect(PieceWith({ "turret" }), Here);
	Expect(!Play.CanRestart(), "the good news is read first: time before it does not count");
	int Frames = 0;
	for (; !Play.CanRestart() && Frames < 1000; ++Frames)
	{
		Play.Wait(1.0 / Data::Hertz);
	}
	Expect(Frames == 180, "Enter works 3 s later, to the frame: " + std::to_string(Frames));
}

void TestStartingAgain()
{
	Scene Play = TurretIsOff();
	Play.TurretLands(Surface::Ground, Here);
	Play.Collect(PieceWith({ "turret" }), Here);
	Play.Wait(3.0);
	Play.ToggleSound();
	Play.Take();
	Expect(Play.Restart(), "Enter starts it again");
	Expect(Play.GetStep() == Step::Cut && !Play.CanRestart() && !Play.Restart(), "from the beginning, and only once");
	Expect(Play.IsSoundOn(), "the sound stays as the player left it");
	Expect(Kinds(Play.Take()) == std::vector{ Happened::Restarted }, "and it is told");

	// Everything of the last try is forgotten: the second can fail, and then be played to the end.
	Robot Second(Data::Tank);
	Shoot(Play, Second, { { "core", 0 } });
	Expect(Play.WhyFailed() == Because::CoreFirst && Play.Restart() && Play.WhyFailed() == Because::Nothing, "a second try fails for its own reason, which Enter clears");
	Play.Take();
	Robot Third(Data::Tank);
	Shoot(Play, Third, { { "turret_ring", 0 }, { "core", 0 } });
	Play.TurretLands(Surface::Tank, Here);
	Play.Collect(PieceWith({ "turret" }), Here);
	Expect(Kinds(Play.Take()) == std::vector{ Happened::ShellLanded, Happened::CubesBroken, Happened::TurretOff, Happened::TankCoreGone, Happened::TurretLanded, Happened::TurretCollected }, "a third tells everything again");
	Expect(Play.GetStep() == Step::Done && !Play.CanRestart(), "and waits its own 3 s");
}

void TestTheOtherEvents()
{
	Scene Play;
	Play.TurretLands(Surface::Ground, Here);
	Expect(Play.Take().empty(), "a turret still on cannot land");
	Play.Fire(Here, { 0.0, 0.0, -1.0 });
	Play.Land(Surface::Ground, Here);
	const std::vector<Event> Missed = Play.Take();
	Expect(Kinds(Missed) == std::vector{ Happened::ShotFired, Happened::ShellLanded } && Missed[0].Direction.Z == -1.0 && Missed[1].On == Surface::Ground, "a miss: the shot, then the ground");
	Expect(Play.Take().empty(), "what was taken is not told again");
	for (const Surface On : { Surface::Structure, Surface::Loose })
	{
		Play.Land(On, Here);
		const std::vector<Event> Met = Play.Take();
		Expect(Met.size() == 1 && Met[0].On == On, "concrete and a loose piece are told apart");
	}

	Scene Off = TurretIsOff();
	Off.TurretLands(Surface::Tank, Here);
	Off.TurretLands(Surface::Ground, Here);
	const std::vector<Event> Landed = Off.Take();
	Expect(Kinds(Landed) == std::vector{ Happened::TurretLanded } && Landed[0].On == Surface::Tank, "the turret lands once, where it touches first");
}

/** So no turret can stay on a tank without its core, and come off with a later shell. */
void TestNothingStaysWithoutTheCore()
{
	Robot Tank(Data::Tank);
	Lost Gone;
	Wear(Tank, "core", 0, Gone);
	const bool bTurretFell = std::any_of(Gone.Groups.begin(), Gone.Groups.end(), [](const Loose& Group) {
		return Group.bCoreGone && std::any_of(Group.Parts.begin(), Group.Parts.end(), [](const PartPtr& One) { return One->Type.Id == "turret"; });
	});
	Expect(!Tank.IsAlive() && Tank.GetParts().empty() && bTurretFell, "the shell that takes the core takes everything, the turret too");
}

void TestTheCoresBar()
{
	Robot Car(VehicleDesign(true));
	Expect(CoreHealthWhenWhole() == 80.0 && CoreHealth(Car) == 80.0, "a whole core is 80 of 80");
	Lost Gone;
	const PartPtr Core = Find(Car, "core");
	Car.Damage(Core, Core->Cubes.front().At, 4.0, Gone);
	Expect(CoreHealth(Car) == 76.0, "a cube that is hurt counts for what it has left");
	Wear(Car, "core", 6, Gone);
	Expect(CoreHealth(Car) == 60.0, "a cube that is gone counts for nothing");
	Wear(Car, "core", 0, Gone);
	Expect(CoreHealth(Car) == 0.0 && CoreHealthWhenWhole() == 80.0, "without its core it is 0 of 80");
}

void TestTheCrosshair()
{
	const Robot Tank(Data::Tank);
	const Robot Car(VehicleDesign(true));
	struct Look
	{
		const Robot& Machine;
		Vec At;
		Reach Wanted;
		std::string Name;
	};
	// The first five are the tank's in test_gun_reach.gd (#364). The others are the scene's page:
	// the ring, up to 2 m high, 1 m ahead of the middle of a tank this far away, face to face.
	for (const Look& One : std::vector<Look>{
		{ Tank, { 0.0, 0.0, -60.0 }, Reach::Ok, "the tank, far and level" },
		{ Tank, { 0.0, 0.0, -8.0 }, Reach::Low, "the tank, the ground 8 m ahead" },
		{ Tank, { 0.0, 14.0, -20.0 }, Reach::High, "the tank, high up close by" },
		{ Tank, { 0.0, 0.0, 60.0 }, Reach::Ok, "the tank, behind: the turret is on its way" },
		{ Tank, { 60.0, 1.0, 0.0 }, Reach::Ok, "the tank, to the side: the same" },
		{ Car, { 0.0, 2.0, -(10.9 - 1.0) }, Reach::Low, "the vehicle, the ring's top from 10.9 m" },
		{ Car, { 0.0, 2.0, -(11.1 - 1.0) }, Reach::Ok, "the vehicle, the ring's top from 11.1 m" },
		{ Car, { 0.0, 1.5, -(13.8 - 1.0) }, Reach::Low, "the vehicle, the ring's foot from 13.8 m" },
		{ Car, { 0.0, 1.5, -(14.0 - 1.0) }, Reach::Ok, "the vehicle, the ring's foot from 14.0 m" } })
	{
		Expect(ReachOf(*Find(One.Machine, "heavy_cannon"), 0.0, One.At) == One.Wanted, One.Name);
	}
}

void TestAStoppedTurret()
{
	Robot Tank(Data::Tank);
	Lost Gone;
	Wear(Tank, "turret_ring", 7, Gone);
	const Part& Gun = *Find(Tank, "heavy_cannon");
	Expect(!Gun.Mount->Works() && ReachOf(Gun, 0.0, { 0.0, 1.0, 60.0 }) == Reach::Side, "behind a turret that turns no more");
	Expect(ReachOf(Gun, 0.0, { 0.0, 1.0, -60.0 }) == Reach::Ok, "ahead of it the gun still reaches");
	Expect(ReachOf(Gun, std::numbers::pi, { 0.0, 1.0, 60.0 }) == Reach::Ok, "it reaches where the turret stopped");
}

void TestAStoppedGun()
{
	Robot Tank(Data::Tank);
	Lost Gone;
	const PartPtr Gun = Find(Tank, "heavy_cannon");
	Wear(Tank, "heavy_cannon", Gun->Footprint.size() / 2, Gone);
	Expect(!Gun->Works() && ReachOf(*Gun, 0.0, { 0.0, 0.0, -8.0 }) == Reach::Ok, "of a gun that does not work nothing is said");
}

/** The sign and the gun cannot disagree: once the turret has turned, it fires where the sign is not. */
void TestTheSignIsTheGuns()
{
	const Robot Car(VehicleDesign(true));
	const Part& Gun = *Find(Car, "heavy_cannon");
	int Apart = 0;
	int Fires = 0;
	int Signs = 0;
	int OnItsWay = 0;
	for (int Turn = 0; Turn < 360; Turn += 15)
	{
		for (double Far = 4.0; Far < 40.0; Far += 1.5)
		{
			for (double High = 0.0; High < 20.0; High += 1.0)
			{
				const double Yaw = Turn * std::numbers::pi / 180.0;
				const Vec Target{ -Far * std::sin(Yaw), High, -Far * std::cos(Yaw) };
				double Angle = 0.0;
				const auto MayFire = [&] {
					const Vec Muzzle = MuzzleOf(Gun, Angle);
					return CanFire(Gun, Angle, { Target.X - Muzzle.X, Target.Y - Muzzle.Y, Target.Z - Muzzle.Z });
				};
				const bool bReaches = ReachOf(Gun, Angle, Target) == Reach::Ok;
				OnItsWay += bReaches && !MayFire() ? 1 : 0;
				for (int Frame = 0; Frame < 60 * 5; ++Frame)
				{
					Angle = TurnTo(*Gun.Mount, Angle, Target, 1.0 / Data::Hertz);
				}
				Apart += bReaches != MayFire() ? 1 : 0;
				(bReaches ? Fires : Signs) += 1;
			}
		}
	}
	std::cout << "crosshair: " << Fires << " points reached, " << Signs << " not, " << OnItsWay << " reached only once turned\n";
	Expect(Apart == 0 && Fires > 100 && Signs > 100, "the sign says what the gun does, once it has turned");
	Expect(OnItsWay > 100, "and not that it is still turning, as its may-fire would");
}

/**
 * What the scripted run does in Unreal, by the rules alone: the vehicle stands this far from the
 * tank, in front of it and 15 degrees to a side, and fires at the nearest cube of a kind of part.
 * The shells it took, or 0 when something else than the phase it waits for came of them.
 */
int FireAt(const std::string& Part, double Away, Step Wanted, Scene& Play)
{
	Robot Tank(Data::Tank);
	const PartType& Gun = FindType("heavy_cannon");
	// The muzzle is 2.95 m ahead of the vehicle's middle, 3.25 m up.
	const double Side = 15.0 * std::numbers::pi / 180.0;
	const Vec Muzzle{ (Away - 2.95) * std::sin(Side), 3.25, -(Away - 2.95) * std::cos(Side) };
	for (int Shells = 1; Shells <= 60; ++Shells)
	{
		const Cube* Near = nullptr;
		const auto Far = [&](const Cube& One) {
			const Vec At = CellCentre(One.At);
			return std::hypot(At.X - Muzzle.X, At.Y - Muzzle.Y, At.Z - Muzzle.Z);
		};
		const PartPtr Aimed = Find(Tank, Part);
		if (!Aimed)
		{
			return 0;
		}
		for (const Cube& One : Aimed->Cubes)
		{
			Near = !Near || Far(One) < Far(*Near) ? &One : Near;
		}
		const Vec At = CellCentre(Near->At);
		const Vec Past{ 2.0 * At.X - Muzzle.X, 2.0 * At.Y - Muzzle.Y, 2.0 * At.Z - Muzzle.Z };
		Entry Met;
		if (!FindEntry(Tank, 0.0, Muzzle, Past, Met))
		{
			return 0;
		}
		Lost Gone;
		Tank.Hit(Met.At, Met.Along, Gun.Damage * (1.0 - Gun.BlastShare), Gone);
		Tank.Hit(Met.At, Met.Along, Gun.Damage * Gun.BlastShare, Gone);
		Play.Strike(Tank, Gone, Met.At);
		if (Play.GetStep() != Step::Cut)
		{
			return Play.GetStep() == Wanted ? Shells : 0;
		}
	}
	return 0;
}

void TestTheScriptedRun()
{
	for (const double Away : { 15.0, 16.0, 18.0, 20.0 })
	{
		const std::string From = " from " + std::to_string(static_cast<int>(Away)) + " m";
		Scene Good;
		const int Cut = FireAt("turret_ring", Away, Step::Collect, Good);
		Scene Bad;
		const int Core = FireAt("core", Away, Step::Failed, Bad);
		std::cout << "shells" << From << ": " << Cut << " at the ring, " << Core << " at the core, because " << static_cast<int>(Bad.WhyFailed()) << "\n";
		Expect(Cut > 0, "the ring fired at" + From + " lets the turret off, still working");
		Expect(Core > 0 && Bad.WhyFailed() == Because::CoreFirst, "the core fired at" + From + " goes first");
	}
}
}

int main()
{
	TestTheStart();
	TestACleanCut();
	TestTheCannonIsNotTheTurret();
	TestHowMuchOfTheTurret();
	TestTheWaysItFails();
	TestCollecting();
	TestTheNotice();
	TestStartingAgain();
	TestTheOtherEvents();
	TestNothingStaysWithoutTheCore();
	TestTheCoresBar();
	TestTheCrosshair();
	TestAStoppedTurret();
	TestAStoppedGun();
	TestTheSignIsTheGuns();
	TestTheScriptedRun();
	std::cout << "first-scene: " << (Failures ? std::to_string(Failures) + " failed" : std::string("all passed")) << "\n";
	return Failures ? 1 : 0;
}
