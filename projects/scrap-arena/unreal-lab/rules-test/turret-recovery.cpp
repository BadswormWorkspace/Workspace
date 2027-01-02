// The tests of taking the turret in the first scene (issue #545), without Unreal: the game's own
// tank loses parts by the rules, and what they say of each piece decides which one is asked for.
//   run.ps1 -Stage first-scene-rules compiles and runs it. Exit code 0 only when all pass.
#include "GameData.h"
#include "TurretRecovery.h"

#include <algorithm>
#include <iostream>

using namespace Scrap;
using namespace Scrap::FirstScene;
using namespace Scrap::TurretRecovery;

namespace
{
int Failures = 0;

void Expect(bool bOk, const std::string& What)
{
	Failures += bOk ? 0 : 1;
	std::cout << (bOk ? "PASS  " : "FAIL  ") << What << "\n";
}

const Vec Here{ 1.0, 2.0, 3.0 };

/** One shell that takes cubes from a part until this many are left, or it goes. */
struct Blow
{
	std::string Part;
	std::size_t Left = 0;
};

/** The tank, the scene that is told of each hit, and all that lies on the ground. */
struct Play
{
	Robot Tank{ Data::Tank };
	Scene Told;
	std::vector<Fallen> Pieces;

	void Shoot(const std::vector<Blow>& Blows)
	{
		Lost Gone;
		for (const Blow& One : Blows)
		{
			const auto Target = [&]
			{
				const auto Found = std::find_if(Tank.GetParts().begin(), Tank.GetParts().end(), [&](const PartPtr& Each) { return Each->Type.Id == One.Part; });
				return Found != Tank.GetParts().end() ? *Found : nullptr;
			};
			for (PartPtr Now = Target(); Now && Now->Cubes.size() > One.Left; Now = Target())
			{
				Tank.Damage(Now, Now->Cubes.front().At, 1000.0, Gone);
			}
		}
		Told.Strike(Tank, Gone, Here);
		for (const Loose& Group : Gone.Groups)
		{
			Pieces.push_back({ Settle(Group), Here });
		}
	}

	int Asked() const { return Find(Pieces, Told.GetStep()); }
};

bool Gives(const Fallen& Piece, const std::string& Type)
{
	return std::find(Piece.Gives.Parts.begin(), Piece.Gives.Parts.end(), Type) != Piece.Gives.Parts.end();
}

void TestTheTurretIsAskedFor()
{
	Play One;
	Expect(One.Asked() == -1, "nothing on the ground, nothing asked for");
	One.Shoot({ { "glacis", 0 } });
	One.Shoot({ { "turret_ring", 0 } });
	const int Found = One.Asked();
	Expect(Found >= 0 && Gives(One.Pieces[Found], "turret"), "the turret that works is asked for");
	Expect(Found >= 0 && Gives(One.Pieces[Found], "heavy_cannon"), "with the cannon on it, in the same piece");

	// What the rules give of the rest does not matter, nor where it is in the list.
	std::vector<Fallen> Mixed = { { { {}, 20 }, Here }, { { { "heavy_cannon" }, 0 }, Here }, { { { "glacis", "turret" }, 5 }, Here }, { { { "vehicle_turret" }, 0 }, Here } };
	Expect(Find(Mixed, Step::Collect) == 2, "among others it is the one with the turret");
	Mixed.erase(Mixed.begin() + 2);
	Expect(Find(Mixed, Step::Collect) == -1, "scrap, a cannon or another turret are not asked for");
}

void TestOnlyWhileItIsAskedFor()
{
	const std::vector<Fallen> Pieces = { { { { "turret" }, 0 }, Here } };
	for (const auto& [Now, Wanted] : { std::pair{ Step::Cut, -1 }, { Step::Collect, 0 }, { Step::Done, -1 }, { Step::Failed, -1 } })
	{
		Expect(Find(Pieces, Now) == Wanted, "a turret on the ground, in phase " + std::to_string(static_cast<int>(Now)));
	}
}

void TestWhatCannotBeHad()
{
	struct Case
	{
		std::string Name;
		std::vector<Blow> Blows;
		bool bHad;
	};
	for (const Case& Each : std::vector<Case>{
		{ "40 cubes of the turret", { { "turret", 40 }, { "turret_ring", 0 } }, true },
		{ "39 cubes of the turret", { { "turret", 39 }, { "turret_ring", 0 } }, false },
		{ "the turret destroyed while on", { { "turret", 0 } }, false },
		{ "the cannon alone", { { "heavy_cannon", 0 } }, false },
		{ "the core first", { { "core", 0 } }, false },
		{ "the turret and then the core, in one shell", { { "turret_ring", 0 }, { "core", 0 } }, true },
	})
	{
		Play One;
		One.Shoot(Each.Blows);
		Expect((One.Asked() >= 0) == Each.bHad, Each.Name + (Each.bHad ? ": asked for" : ": not asked for"));
		Expect((One.Told.GetStep() == Step::Collect) == Each.bHad, Each.Name + ": the scene says the same");
	}
}

void TestHowNear()
{
	const Vec Middle{ 10.0, 1.5, -20.0 };
	const auto From = [&](double X, double Y, double Z) { return InReach(Middle, { Middle.X + X, Middle.Y + Y, Middle.Z + Z }); };
	Expect(From(0.0, 0.0, 0.0), "under the vehicle");
	Expect(From(1.5, 0.0, -2.0) && From(-2.5, 0.0, 0.0), "2.5 m away, whatever the direction");
	Expect(!From(1.5, 0.0, 2.01) && !From(2.51, 0.0, 0.0) && !From(0.0, 0.0, -2.51), "a little farther is too far");
	Expect(!From(2.0, 0.0, 2.0), "2 m ahead and 2 m aside is farther than 2.5 m");
	Expect(From(0.0, 3.0, 0.0) && From(0.0, -3.0, 0.0), "3 m above or below");
	Expect(!From(0.0, 3.01, 0.0) && !From(0.0, -3.01, 0.0), "a little higher or lower is too far");
	Expect(From(1.5, 3.0, 2.0), "the height does not shorten the distance across the ground");
}

/** As the scene's caller does it: find it, be near enough, tell the scene, take it away. */
void TestTakingIt()
{
	Play One;
	One.Shoot({ { "turret_ring", 0 } });
	One.Told.Take();
	const int Found = One.Asked();
	Expect(Found >= 0, "there is one to take");
	if (Found < 0)
	{
		return;
	}
	Expect(!InReach({ Here.X + 5.0, Here.Y, Here.Z }, One.Pieces[Found].Nearest), "from 5 m it stays there");
	Expect(InReach({ Here.X + 2.0, Here.Y, Here.Z }, One.Pieces[Found].Nearest), "from 2 m it is taken");
	One.Told.Collect(One.Pieces[Found].Gives, One.Pieces[Found].Nearest);
	const std::vector<Event> Events = One.Told.Take();
	Expect(One.Told.GetStep() == Step::Done && Events.size() == 1 && Events[0].Is == Happened::TurretCollected, "the scene is done, and says so once");
	Expect(One.Asked() == -1, "and nothing is asked for any more");
}
}

int main()
{
	TestTheTurretIsAskedFor();
	TestOnlyWhileItIsAskedFor();
	TestWhatCannotBeHad();
	TestHowNear();
	TestTakingIt();
	std::cout << "turret-recovery: " << (Failures ? std::to_string(Failures) + " failed" : std::string("all passed")) << "\n";
	return Failures ? 1 : 0;
}
