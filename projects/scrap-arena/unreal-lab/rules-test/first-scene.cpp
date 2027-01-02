// The tests of the first scene's state (issue #485), without Unreal: the game's own tank is hit
// by the rules, and the scene is told what came off.
//   run.ps1 -Stage first-scene-rules compiles and runs it. Exit code 0 only when all pass.
#include "FirstScene.h"
#include "GameData.h"

#include <algorithm>
#include <iostream>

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
	std::cout << "first-scene: " << (Failures ? std::to_string(Failures) + " failed" : std::string("all passed")) << "\n";
	return Failures ? 1 : 0;
}
