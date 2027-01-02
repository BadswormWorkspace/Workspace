// The tests of the buildings' rules, without Unreal and without Godot.
//   run.ps1 -Stage building-rules compiles and runs it.
// The numbers wanted are written here by hand, from the game's own tests and from
// evidence/landing-break-check.md, never read from the data under test: a number copied
// wrong has to fail. Exit code 0 only when all pass.
#include "Demolition.h"
#include "Falling.h"

#include <algorithm>
#include <cmath>
#include <functional>
#include <iostream>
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

template <typename T>
std::string Listed(const std::vector<T>& All)
{
	std::ostringstream Line;
	for (const T& One : All)
	{
		Line << (&One == &All.front() ? "[" : ", ") << One;
	}
	Line << (All.empty() ? "[]" : "]");
	return Line.str();
}

const Explosion Shell{ 2.0, 22.5, 4.0 };

/** One piece on the ground, its middle at x = 0 and z = 0. */
Structure Alone(const std::string& Type, int Quarters = 0)
{
	return Structure({ { Type, "Piece", { 0.0, FindPieceType(Type).Size().Y / 2.0, 0.0 }, Quarters } });
}

/** Exactly these cubes of a piece, and nothing else. */
Changes Break(Structure& Of, const PiecePtr& One, const std::vector<int>& Cubes)
{
	std::vector<Blow> Blows;
	for (const int Index : Cubes)
	{
		Blows.push_back({ One, One->Place.ToWorld(One->Middle(Index)), {}, One->Health[static_cast<std::size_t>(Index)] });
	}
	Changes Out;
	Of.Strike(Blows, Out);
	return Out;
}

std::vector<int> CubesWhere(const Piece& One, const std::function<bool(const Cell&)>& Wanted)
{
	std::vector<int> Found;
	for (int Index = 0; Index < static_cast<int>(One.Health.size()); ++Index)
	{
		if (One.Has(Index) && Wanted(One.CellOf(Index)))
		{
			Found.push_back(Index);
		}
	}
	return Found;
}

Changes BreakAll(Structure& Of, const std::string& Name)
{
	const PiecePtr One = Of.Find(Name);
	return Break(Of, One, CubesWhere(*One, [](const Cell&) { return true; }));
}

bool Stands(const Structure& Of, const std::string& Name)
{
	const PiecePtr One = Of.Find(Name);
	return One && One->bStands;
}

std::vector<std::string> NamesOf(const std::vector<PiecePtr>& All)
{
	std::vector<std::string> Found;
	for (const PiecePtr& One : All)
	{
		Found.push_back(One->Name);
	}
	return Found;
}

// --- Data.

void TestTheData()
{
	const std::vector<std::pair<char, std::pair<double, double>>> Wanted = {
		{ 'g', { 1.0, 1.0 } }, { 'w', { 10.0, 1.0 } }, { 'b', { 15.0, 2.0 } }, { 'm', { 16.0, 1.0 } }, { 'c', { 25.0, 1.0 } }, { 's', { 40.0, 1.0 } }, { 'a', { 20.0, 1.0 } } };
	for (const auto& [Letter, Numbers] : Wanted)
	{
		Near(MaterialOf(Letter).Health, Numbers.first, 0.0, std::string("health of a cube of ") + Letter);
		Near(MaterialOf(Letter).Impact, Numbers.second, 0.0, std::string("how much harder a blast strikes ") + Letter);
	}
	const std::vector<std::pair<std::string, std::pair<double, int>>> Pieces = {
		{ "brick_wall", { 72.0, 72 } }, { "window_wall", { 72.0, 72 } }, { "concrete_wall", { 72.0, 72 } }, { "concrete_pillar", { 36.0, 36 } },
		{ "floor_slab", { 400.0, 400 } }, { "steel_beam", { 15.0, 20 } }, { "corrugated_roof", { 50.0, 200 } } };
	for (const auto& [Id, Numbers] : Pieces)
	{
		const PieceType& Type = FindPieceType(Id);
		Expect(Type.Id == Id, Id + " is there");
		Near(Type.Mass(), Numbers.first, 1e-9, Id + " weighs");
		Near(Type.Count(), Numbers.second, 0.0, Id + " has cubes");
	}
	Expect(FindPieceType("corrugated_roof").Cubes.find('s') == std::string::npos && FindPieceType("steel_beam").Cubes.find('m') == std::string::npos,
		"the roof is sheet metal and the beam is steel");
}

// --- Landing.

void TestWhatALandingBreaks()
{
	struct Row
	{
		std::string Id;
		double Damage;
		int Panes;
		int Cracks;
		std::vector<std::size_t> Parts;
	};
	// evidence/landing-break-check.md, its four falls for each piece of the trial.
	const std::vector<Row> Rows = {
		{ "window_wall", 90.9, 12, 2, { 24, 16, 12 } }, { "window_wall", 162.7, 12, 3, { 16, 12, 12, 10 } }, { "window_wall", 239.1, 12, 3, { 16, 12, 12, 10 } }, { "window_wall", 338.1, 12, 3, { 16, 12, 12, 10 } },
		{ "brick_wall", 90.9, 0, 1, { 32, 32 } }, { "brick_wall", 162.7, 0, 3, { 16, 16, 12, 12 } }, { "brick_wall", 239.1, 0, 3, { 16, 16, 12, 12 } }, { "brick_wall", 338.1, 0, 3, { 16, 16, 12, 12 } },
		{ "floor_slab", 504.8, 0, 1, { 200, 180 } }, { "floor_slab", 904.0, 0, 2, { 180, 100, 90 } }, { "floor_slab", 1328.2, 0, 3, { 100, 90, 90, 81 } }, { "floor_slab", 1878.3, 0, 3, { 100, 90, 90, 81 } },
		{ "concrete_wall", 90.9, 0, 0, { 72 } }, { "concrete_wall", 162.7, 0, 0, { 72 } }, { "concrete_wall", 239.1, 0, 1, { 32, 32 } }, { "concrete_wall", 338.1, 0, 2, { 32, 16, 12 } },
		{ "concrete_pillar", 45.4, 0, 0, { 36 } }, { "concrete_pillar", 81.4, 0, 0, { 36 } }, { "concrete_pillar", 119.5, 0, 1, { 16, 16 } }, { "concrete_pillar", 169.0, 0, 1, { 16, 16 } },
		{ "steel_beam", 18.9, 0, 0, { 20 } }, { "steel_beam", 33.9, 0, 0, { 20 } }, { "steel_beam", 49.8, 0, 1, { 10, 9 } }, { "steel_beam", 70.4, 0, 1, { 10, 9 } },
		{ "corrugated_roof", 63.1, 0, 0, { 200 } }, { "corrugated_roof", 113.0, 0, 0, { 200 } }, { "corrugated_roof", 166.0, 0, 1, { 100, 90 } }, { "corrugated_roof", 234.8, 0, 1, { 100, 90 } },
	};
	for (const Row& Wanted : Rows)
	{
		Structure Of = Alone(Wanted.Id);
		Piece One = *Of.Find("Piece");
		const std::vector<int> Panes = One.Glass();
		const std::vector<std::vector<int>> Cracks = One.Cracks(Wanted.Damage, 3);
		std::vector<std::vector<int>> Gone = Cracks;
		Gone.push_back(Panes);
		for (const std::vector<int>& Each : Gone)
		{
			for (const int Index : Each)
			{
				One.Take(Index, 1000.0);
			}
		}
		std::vector<std::size_t> Parts;
		for (const std::vector<int>& Group : One.Groups())
		{
			Parts.push_back(Group.size());
		}
		std::sort(Parts.rbegin(), Parts.rend());
		Expect(static_cast<int>(Panes.size()) == Wanted.Panes && static_cast<int>(Cracks.size()) == Wanted.Cracks && Parts == Wanted.Parts,
			Wanted.Id + " landing for " + std::to_string(Wanted.Damage) + ": " + std::to_string(Panes.size()) + " panes, " + std::to_string(Cracks.size())
				+ " cracks, parts " + Listed(Parts) + ", wanted " + Listed(Wanted.Parts));
	}
}

void TestALandingInItsTurn()
{
	// Two slabs in the air: nothing holds them once anything is looked at, so they fall.
	Structure Of({ { "floor_slab", "Slab", { 0.0, 10.0, 0.0 } }, { "window_wall", "Window", { 20.0, 10.0, 0.0 } }, { "concrete_pillar", "Post", { 40.0, 2.25, 0.0 } } });
	const Changes First = Break(Of, Of.Find("Post"), { 0 });
	Expect(NamesOf(First.Fell) == std::vector<std::string>{ "Window", "Slab" }, "what rests on nothing falls, lowest first: " + Listed(NamesOf(First.Fell)));
	Of.Land(Of.Find("Window"), 162.7);
	Of.Land(Of.Find("Slab"), 904.0);
	Changes One;
	Of.BreakLanded(One);
	Expect(Of.Find("Slab")->Count == 180 && Of.Find("Window")->Count == 72, "the heavier of two that landed breaks first, alone");
	Expect(One.CameOff.size() == 2 && Of.CountMoving() == 4, "the slab leaves two more parts, loose as it is");
	Changes Two;
	Of.BreakLanded(Two);
	Expect(Of.Find("Window")->Glass().empty() && Two.CameOff.size() == 3, "the window breaks at the next step, its glass too");
	Structure Still({ { "window_wall", "Window", { 0.0, 10.0, 0.0 } }, { "concrete_pillar", "Post", { 40.0, 2.25, 0.0 } } });
	Break(Still, Still.Find("Post"), { 0 });
	Still.Find("Window")->bStill = true;
	Still.Land(Still.Find("Window"), 338.1);
	Changes Three;
	Still.BreakLanded(Three);
	Expect(Still.Find("Window")->Count == 60, "one that is already at rest loses its glass and does not crack");
}

// --- Support.

Structure Table(const std::vector<std::string>& Without)
{
	std::vector<PlacedPiece> Placed = { { "floor_slab", "Top", { 5.0, 4.75, 5.0 } } };
	for (const bool bFront : { false, true })
	{
		for (const bool bRight : { false, true })
		{
			Placed.push_back({ "concrete_pillar", std::string(bFront ? "Front" : "Back") + (bRight ? "Right" : "Left"), { bRight ? 9.5 : 0.5, 2.25, bFront ? 9.5 : 0.5 } });
		}
	}
	Structure Of(Placed);
	for (const std::string& Name : Without)
	{
		BreakAll(Of, Name);
	}
	return Of;
}

void TestWhatStands()
{
	Expect(Stands(Table({}), "Top"), "a floor stands on four pillars");
	Expect(Stands(Table({ "FrontLeft" }), "Top"), "and on three");
	Expect(Stands(Table({ "FrontLeft", "BackRight" }), "Top"), "and on two at opposite corners");
	Expect(!Stands(Table({ "FrontLeft", "FrontRight" }), "Top"), "not on the two of one side");
	Expect(!Stands(Table({ "FrontLeft", "BackLeft" }), "Top"), "nor on the two of another");

	// A pillar cut across: what was above the cut falls, and holds nothing any more.
	Structure Of = Table({});
	const PiecePtr Pillar = Of.Find("FrontLeft");
	const Changes Out = Break(Of, Pillar, CubesWhere(*Pillar, [](const Cell& At) { return At.Y == 3; }));
	Expect(Pillar->bStands && Pillar->Count == 12 && Out.Fell.size() == 1 && Out.Fell[0]->Name == "FrontLeftPart1" && Out.Fell[0]->Count == 20,
		"of a pillar cut at the fourth cube, 12 cubes stand and 20 fall");
	Expect(Stands(Of, "Top") && !Of.RestsOn("Top", "FrontLeft") && Of.RestsOn("Top", "FrontRight"), "and the floor no longer rests on it");

	// Edge to edge is not inside: a pillar half on a block does not stand.
	Structure Edge({ { "concrete_pillar", "Low", { 0.0, 2.25, 0.0 } }, { "concrete_pillar", "High", { 0.5, 6.75, 0.0 } }, { "concrete_pillar", "Post", { 40.0, 2.25, 0.0 } } });
	Break(Edge, Edge.Find("Post"), { 0 });
	Expect(!Stands(Edge, "High"), "a pillar with its centre on the edge of what holds it falls");
}

void TestWhatCrumbles()
{
	Structure Two = Alone("steel_beam");
	const Changes Crumbled = Break(Two, Two.Find("Piece"), { 17 });
	Expect(Two.Find("Piece")->Count == 17 && Crumbled.CameOff.empty() && Crumbled.Chips.size() == 3, "two cubes cut off crumble");
	Structure Three = Alone("steel_beam");
	const Changes Split = Break(Three, Three.Find("Piece"), { 16 });
	Expect(Three.Find("Piece")->Count == 16 && Split.CameOff.size() == 1 && Three.Find("PiecePart1")->Count == 3, "three become a part");
	Near(Three.Find("PiecePart1")->Mass(), 2.25, 1e-9, "which weighs its share");
}

// --- Hits and blasts.

void TestTheBlastsFormula()
{
	const Explosion Of{ 2.0, 45.0, 8.0 };
	Near(Of.DamageAt(0.0, 0, 0), 45.0, 1e-9, "a blast of 45 at its centre");
	Near(Of.DamageAt(1.0, 0, 0), 22.5, 1e-9, "at half its radius");
	Near(Of.DamageAt(2.0, 0, 0), 0.0, 1e-9, "at its radius");
	Near(Of.DamageAt(0.0, 1, 0), 22.5, 1e-9, "behind one cube");
	Near(Of.DamageAt(0.0, 2, 0), 11.25, 1e-9, "behind two");
	Near(Of.DamageAt(0.0, 0, 1), 40.5, 1e-9, "behind one of brick");
	Near(Of.DamageAt(0.0, 1, 1), 20.25, 1e-9, "behind one of each");
	Near(Of.PushAt(1.0), 4.0, 1e-9, "its push at half its radius");
}

void Shoot(Structure& Of, const PiecePtr& One, const Vec& At, const Vec& Along, Changes& Out)
{
	Of.Strike({ { One, At, Along, 22.5 } }, Out);
	Of.Blast(At, Shell, Along, Out);
}

/** test_blast_holes.gd: one shell at 25 places of a cube's face; the mean width of the holes, and of their cubes. */
std::pair<double, std::vector<int>> Holes(const std::string& Type, double Height)
{
	double Sum = 0.0;
	std::vector<int> Gone;
	for (const double Aside : { -0.2, -0.1, 0.0, 0.1, 0.2 })
	{
		for (const double Up : { -0.2, -0.1, 0.0, 0.1, 0.2 })
		{
			Structure Of = Alone(Type);
			const PiecePtr One = Of.Find("Piece");
			Changes Out;
			// The shot stops on what collides, a little inside the wall's own face.
			Shoot(Of, One, { 0.25 + Aside, Height + Up, 0.225 }, { 0.0, 0.0, -1.0 }, Out);
			if (!Out.Fell.empty())
			{
				continue;
			}
			double Least = 100.0;
			double Most = -100.0;
			int Count = 0;
			for (int Index = 0; Index < static_cast<int>(One->Health.size()); ++Index)
			{
				if (!One->Has(Index))
				{
					Least = std::min(Least, One->Middle(Index).X);
					Most = std::max(Most, One->Middle(Index).X);
					++Count;
				}
			}
			Gone.push_back(Count);
			Sum += Count ? Most - Least + 0.5 : 0.0;
		}
	}
	return { Sum / static_cast<double>(std::max<std::size_t>(Gone.size(), 1)), Gone };
}

void TestTheHoles()
{
	for (const double Height : { 1.75, 0.75 })
	{
		const auto [Wide, Gone] = Holes("brick_wall", Height);
		Expect(Gone.size() == 25, "no part falls from a brick wall shot once");
		Near(Wide, 2.5, 0.25, "one shell opens brick for metres");
	}
	const std::vector<int> Concrete = Holes("concrete_wall", 1.75).second;
	Expect(Concrete == std::vector<int>(25, 1), "and takes one cube of concrete, at each of 25 places: " + Listed(Concrete));

	Structure Of = Alone("brick_wall");
	const PiecePtr One = Of.Find("Piece");
	Changes Out;
	Of.Strike({ { One, { 0.25, 1.25, 0.225 }, { 0.0, 0.0, -1.0 }, 10.0 } }, Out);
	Expect(One->Count == 72, "a round of the gun does not go through a brick wall");
	Of.Strike({ { One, { 0.25, 1.25, 0.225 }, { 0.0, 0.0, -1.0 }, 10.0 } }, Out);
	Expect(One->Count == 71 && !One->Has(Cell{ 4, 2, 0 }), "the second does, where it was aimed");

	Structure Rammed = Alone("brick_wall");
	Changes Ram;
	Rammed.Strike({ { Rammed.Find("Piece"), { 0.25, 0.75, 0.225 }, { 0.0, 0.0, -1.0 }, 56.0 } }, Ram);
	Expect(Rammed.Find("Piece")->Count == 69 && Ram.Chips.size() == 3, "a blow of 56 takes three cubes of it");
}

void TestTurnedPieces()
{
	Structure Of = Alone("brick_wall", 1);
	const PiecePtr One = Of.Find("Piece");
	Changes Out;
	// It now runs along z, and is shot from +x.
	Of.Strike({ { One, { 0.225, 1.25, 0.25 }, { -1.0, 0.0, 0.0 }, 15.0 } }, Out);
	Expect(One->Count == 71 && Out.Chips.size() == 1 && Norm(Out.Chips[0].At - Vec{ 0.0, 1.25, 0.25 }) < 1e-9, "a wall turned by a quarter loses the cube that was hit");
}

void TestWhatCollides()
{
	Structure Of = Alone("floor_slab");
	const PiecePtr One = Of.Find("Piece");
	const std::vector<Box> Whole = One->Cover();
	Expect(Whole.size() == 1, "a whole slab collides as one box");
	Near(Whole[0].High.X - Whole[0].Low.X, 9.95, 1e-9, "a little narrower than its place");
	Near(Whole[0].High.Y - Whole[0].Low.Y, 0.5, 1e-9, "and as high");
	Break(Of, One, { 210 });
	double Volume = 0.0;
	for (const Box& Each : One->Cover())
	{
		const Vec Sides = Each.High - Each.Low;
		Volume += std::round(Sides.X * 2.0) * std::round(Sides.Y * 2.0) * std::round(Sides.Z * 2.0);
	}
	Near(Volume, 399.0, 1e-9, "with a cube gone its boxes cover the others, each once");
}

// --- Falling.

void TestFalling()
{
	constexpr double Tick = 1.0 / 60.0;
	Near(CrushDamage(36.0, 5.0), 18.0, 1e-9, "a pillar at 5 m/s crushes for");
	Near(CrushDamage(36.0, 1.9), 0.0, 0.0, "slower than 2 m/s it does nothing:");
	Near(CrushDamage(400.0, 9.0), 300.0, 1e-9, "a slab at 9 m/s crushes for no more than");

	const auto LandAt = [&](double Speed, int Steps)
	{
		Fall One;
		// It falls faster and faster, as bodies do: the time for a landing counts from its fastest.
		for (int Step = 29; Step >= 0; --Step)
		{
			One.Step(Tick, Speed - 9.8 * Tick * Step, 0.0);
		}
		double Damage = 0.0;
		for (int Step = 1; Step <= Steps + 20; ++Step)
		{
			One.Step(Tick, std::max(Speed * (1.0 - static_cast<double>(Step) / Steps), 0.0), 0.0);
			Damage += One.TakeLanding(400.0);
		}
		return Damage;
	};
	Near(LandAt(9.04, 1), 904.0, 1e-6, "a slab stopped at once from 9.04 m/s does itself");
	Near(LandAt(9.04, 3), 904.0, 1e-6, "and the same when it takes three steps");
	Near(LandAt(4.9, 1), 0.0, 0.0, "from 4.9 m/s nothing:");
	Near(LandAt(9.04, 60), 0.0, 0.0, "and nothing when it takes a second:");

	Fall Bounce;
	Near(Bounce.LimitUp(Tick, 5.0), 0.3, 1e-9, "a landing throws it up by no more than");
	Near(Bounce.LimitUp(Tick, -5.0), -5.0, 1e-9, "falling is not touched:");
	Bounce.SendUp(4.0);
	Near(Bounce.LimitUp(Tick, 4.0), 4.0 - 9.8 / 60.0, 1e-9, "a blast may throw it up, less what gravity took:");

	Fall Resting;
	for (int Step = 0; Step < 29; ++Step) { Resting.Step(Tick, 0.1, 0.1); }
	Expect(!Resting.IsAtRest(), "not at rest before half a second");
	for (int Step = 0; Step < 2; ++Step) { Resting.Step(Tick, 0.1, 0.1); }
	Expect(Resting.IsAtRest(), "at rest after it");
	Resting.Step(Tick, 0.1, 0.3);
	Expect(!Resting.IsAtRest(), "not while it turns");

	Fall Long;
	for (int Step = 0; Step < 601; ++Step) { Long.Step(Tick, 3.0, 0.0); }
	Expect(!Long.IsOutOfTime(), "after 10 s one that still moves is not stopped in the air");
	Long.Step(Tick, 0.4, 0.0);
	Expect(Long.IsOutOfTime(), "one that is slow is");
}

// --- The workshop.

/** What is left of a support, standing or loose, lies in the way of a shot. What fell from above does too, and is not known here. */
bool InTheWay(const Piece& One)
{
	return One.bStands || One.Name.find("Ground") != std::string::npos;
}

/** Where a shot first meets one of those. */
bool FirstHit(const Structure& Of, const Vec& From, const Vec& To, PiecePtr& On, Vec& At)
{
	const Vec Way = Unit(To - From);
	double Best = 1e9;
	for (const auto& [Id, One] : Of.GetPieces())
	{
		if (!InTheWay(*One))
		{
			continue;
		}
		const Vec Start = One->Place.ToOwn(From);
		const Vec Along = One->Place.Unturned(Way);
		for (const Box& Each : One->Cover())
		{
			double Enters = 0.0;
			double Leaves = 1e9;
			for (const double Vec::* Axis : { &Vec::X, &Vec::Y, &Vec::Z })
			{
				const double Speed = std::abs(Along.*Axis) < 1e-12 ? 1e-12 : Along.*Axis;
				const double A = (Each.Low.*Axis - Start.*Axis) / Speed;
				const double B = (Each.High.*Axis - Start.*Axis) / Speed;
				Enters = std::max(Enters, std::min(A, B));
				Leaves = std::min(Leaves, std::max(A, B));
			}
			if (Enters <= Leaves && Enters < Best)
			{
				Best = Enters;
				On = One;
				At = From + Way * Enters;
			}
		}
	}
	return Best < 1e9;
}

/** Loose parts of a support come straight down, onto what stands of it or onto each other. In Unreal they also tip over. */
void ComeDown(Structure& Of, const std::string& Support)
{
	double Top = 0.0;
	std::vector<std::pair<double, PiecePtr>> Loose;
	for (const auto& [Id, One] : Of.GetPieces())
	{
		if (One->Name.rfind(Support, 0) != 0 || One->Count == 0)
		{
			continue;
		}
		if (!One->bStands)
		{
			Loose.push_back({ Underside(*One), One });
			continue;
		}
		Top = std::max(Top, One->Place.ToWorld({ 0.0, One->Bounds().High.Y, 0.0 }).Y);
	}
	std::sort(Loose.begin(), Loose.end(), [](const auto& A, const auto& B) { return A.first < B.first; });
	for (const auto& [Bottom, One] : Loose)
	{
		One->Place.Origin.Y -= Bottom - Top;
		Top += One->Bounds().High.Y - One->Bounds().Low.Y;
	}
}

void TestTheWorkshop()
{
	const Vec Corner{ -45.0, 0.0, -40.0 };
	const std::vector<PlacedPiece> Placed = Workshop(Corner);
	const auto At = [&](const std::string& Name)
	{
		const auto Found = std::find_if(Placed.begin(), Placed.end(), [&](const PlacedPiece& One) { return One.Name == Name; });
		return Found != Placed.end() ? Found->Centre - Corner : Vec{ -1.0, -1.0, -1.0 };
	};
	// Worked out by hand from district_buildings.gd.
	const std::vector<std::pair<std::string, Vec>> Wanted = { { "Bay0GroundPillarBackLeft", { 0.5, 2.25, 0.5 } }, { "Bay0Floor", { 5.0, 4.75, 5.0 } },
		{ "Bay1GroundWallRight1", { 19.5, 2.25, 7.0 } }, { "Bay0UpperWallLeft0", { 0.5, 7.25, 3.0 } }, { "Bay1UpperWallFront1", { 17.0, 7.25, 9.5 } },
		{ "Bay1RoofBeamRight", { 19.5, 9.75, 5.0 } }, { "Bay0RoofFront", { 5.0, 10.25, 7.5 } } };
	for (const auto& [Name, Place] : Wanted)
	{
		Expect(Norm(At(Name) - Place) < 1e-9, Name + " is where the game has it");
	}

	Structure Of(Placed);
	Changes Untouched;
	Of.Blast(Corner + Vec{ 5.0, 30.0, 5.0 }, Shell, {}, Untouched);
	BreakAll(Of, "Bay1RoofFront");
	Expect(Of.CountMoving() == 0 && Of.GetPieces().size() == Placed.size() - 1, "left alone it stands, a roof panel less");

	// As Godot's bench: 13 pieces above the ground storey in the left bay, 14 in the right one.
	Structure Gone(Placed);
	Changes AtOnce;
	Gone.Strike(GroundGone(Gone), AtOnce);
	Expect(AtOnce.Fell.size() == 27 && Gone.GetPieces().size() == 27 && Gone.CountMoving() == 27, "without its ground storey all 27 pieces above it fall");

	Structure Shot(Placed);
	const DropMeter Meter(Shot);
	int Fired = 0;
	std::string Before;
	for (const Cut& Now : PlanDemolition(Corner))
	{
		if (!Before.empty() && Before != Now.Floor)
		{
			Expect(!Stands(Shot, Before) && Stands(Shot, Now.Floor), "with its supports gone " + Before + " falls, and " + Now.Floor + " stands");
		}
		Before = Now.Floor;
		int Shells = 0;
		Vec Aim;
		while (Shells < MostShells && FindAim(Shot, Now, Aim))
		{
			PiecePtr On;
			Vec Where;
			if (!FirstHit(Shot, Now.From, Aim, On, Where))
			{
				break;
			}
			Changes Out;
			Shoot(Shot, On, Where, Aim - Now.From, Out);
			ComeDown(Shot, Now.Support);
			++Shells;
		}
		Fired += Shells;
		Expect(!FindAim(Shot, Now, Aim), Now.Support + " is down after " + std::to_string(Shells) + " shells");
	}
	Expect(!Stands(Shot, Before), "and so does " + Before);
	bool bAbove = false;
	for (const auto& [Id, One] : Shot.GetPieces())
	{
		bAbove |= One->bStands && Underside(*One) >= 4.5;
	}
	Expect(!bAbove, "nothing above them stands, after " + std::to_string(Fired) + " shells");
	std::ostringstream Left;
	Left << "of the ground storey " << Meter.GroundStandingPercent(Shot) << " % stands, 50 at most";
	Expect(Meter.GroundStandingPercent(Shot) <= 50.0, Left.str());
}

void TestHowFarItCameDown()
{
	Structure Building(Workshop({ 0.0, 0.0, 0.0 }));
	const DropMeter Meter(Building);
	const auto Lower = [&Building](const std::string& Name, double By) { Building.Find(Name)->Place.Origin.Y -= By; };
	Near(Meter.DropOf(Building, "Bay0Floor"), 0.0, 1e-9, "a whole building has not come down");
	Near(Meter.GroundStandingPercent(Building), 100.0, 1e-9, "and all of its ground storey stands");

	Lower("Bay0Floor", 0.25);
	// Leaning by 90 degrees about its middle, which is as low as before.
	Building.Find("Bay0Floor")->Place.AxisX = { 0.0, 1.0, 0.0 };
	Building.Find("Bay0Floor")->Place.AxisY = { -1.0, 0.0, 0.0 };
	Near(Meter.DropOf(Building, "Bay0Floor"), 0.25, 1e-9, "a floor that leans came down as far as its middle");
	Near(Meter.DropOf(Building, "Bay1Floor"), 0.0, 1e-9, "the floor beside it did not");

	Lower("Bay0RoofBack", 4.0);
	Lower("Bay0RoofFront", 4.0);
	Lower("Bay0RoofBeamLeft", 4.0);
	Lower("Bay0RoofBeamRight", 4.0);
	Near(Meter.DropOf(Building, "Bay0Roof"), 4.0, 1e-9, "a roof is its sheets and its beams");

	// 8 pillars of 36 cubes and 4 walls of 72 make 576.
	Structure Ground(Workshop({ 0.0, 0.0, 0.0 }));
	BreakAll(Ground, "Bay1GroundPillarFrontLeft");
	Near(Meter.GroundStandingPercent(Ground), 93.75, 1e-9, "without one pillar 540 cubes of 576 stand");
	Near(Meter.DropOf(Ground, "Bay1GroundPillarFrontLeft"), 2.25, 1e-9, "what is gone came down to the ground");
	Ground.Find("Bay0GroundPillarBackLeft")->bStands = false;
	Near(Meter.GroundStandingPercent(Ground), 87.5, 1e-9, "a loose one does not count as standing, wherever it is");

	// A slab of 20 cells cut along its middle: two halves of as many cubes.
	Structure Slab = Alone("floor_slab");
	const DropMeter OfSlab(Slab);
	const PiecePtr Whole = Slab.Find("Piece");
	Break(Slab, Whole, CubesWhere(*Whole, [](const Cell& At) { return At.X == 9 || At.X == 10; }));
	Expect(Slab.GetPieces().size() == 2, "the slab is in two");
	double By = 1.0;
	for (const auto& [Id, Half] : Slab.GetPieces())
	{
		Half->Place.Origin.Y -= By;
		By += 2.0;
	}
	Near(OfSlab.DropOf(Slab, "Piece"), 2.0, 1e-9, "its halves, 1 m and 3 m lower, came down by 2 m");
}
}

int main()
{
	TestTheData();
	TestWhatALandingBreaks();
	TestALandingInItsTurn();
	TestWhatStands();
	TestWhatCrumbles();
	TestTheBlastsFormula();
	TestTheHoles();
	TestTurnedPieces();
	TestWhatCollides();
	TestFalling();
	TestTheWorkshop();
	TestHowFarItCameDown();
	std::cout << (Failures ? "building: FAIL\n" : "building: PASS\n");
	return Failures ? 1 : 0;
}
