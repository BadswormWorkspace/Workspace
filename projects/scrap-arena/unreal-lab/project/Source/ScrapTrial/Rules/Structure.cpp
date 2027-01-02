#include "Structure.h"

#include "GameData.h"
#include "PieceData.h"

#include <algorithm>
#include <cmath>

namespace Scrap
{
namespace
{
constexpr double CubeSide = Data::CellSize;
const Vec HalfSide{ CubeSide / 2.0, CubeSide / 2.0, CubeSide / 2.0 };

double OnAxis(const Vec& Of, int Axis) { return Axis == 0 ? Of.X : Axis == 1 ? Of.Y : Of.Z; }

/** Whether the line between two points goes through the inside of a box, and does not only touch it. */
bool GoesThrough(const Vec& From, const Vec& To, const Box& What)
{
	double Enters = 0.0;
	double Leaves = 1.0;
	for (int Axis = 0; Axis < 3; ++Axis)
	{
		const double Start = OnAxis(From, Axis);
		const double Way = OnAxis(To, Axis) - Start;
		const double Low = OnAxis(What.Low, Axis) + Data::Touch;
		const double High = OnAxis(What.High, Axis) - Data::Touch;
		if (std::abs(Way) < 1e-12)
		{
			if (Start < Low || Start > High)
			{
				return false;
			}
			continue;
		}
		const double One = (Low - Start) / Way;
		const double Other = (High - Start) / Way;
		Enters = std::max(Enters, std::min(One, Other));
		Leaves = std::min(Leaves, std::max(One, Other));
	}
	return Enters <= Leaves;
}

/** A piece a blast reaches, and its middle in that piece's own space. */
struct InReach
{
	PiecePtr One;
	Vec Middle;
	Box Round;
};

/** How many cubes stand between two points of the world, and how many of brick, but one. */
std::pair<int, int> CountBetween(const std::vector<InReach>& All, const Vec& To, const Piece* Own, int OwnIndex)
{
	std::pair<int, int> Found{ 0, 0 };
	for (const InReach& Each : All)
	{
		const Piece& One = *Each.One;
		const Vec End = One.Place.ToOwn(To);
		if (!GoesThrough(Each.Middle, End, Each.Round))
		{
			continue;
		}
		// Only the cells in the box round the line can be on it.
		const Vec Least{ std::min(Each.Middle.X, End.X), std::min(Each.Middle.Y, End.Y), std::min(Each.Middle.Z, End.Z) };
		const Vec Most{ std::max(Each.Middle.X, End.X), std::max(Each.Middle.Y, End.Y), std::max(Each.Middle.Z, End.Z) };
		const Cell Low = One.CellAt(Least);
		const Cell High = One.CellAt(Most);
		for (int Y = Low.Y; Y <= High.Y; ++Y)
		{
			for (int Z = Low.Z; Z <= High.Z; ++Z)
			{
				for (int X = Low.X; X <= High.X; ++X)
				{
					const int Index = One.IndexOf({ X, Y, Z });
					if (!One.Has(Index) || (&One == Own && Index == OwnIndex))
					{
						continue;
					}
					const Vec Centre = One.Middle(Index);
					if (GoesThrough(Each.Middle, End, { Centre - HalfSide, Centre + HalfSide }))
					{
						++(One.LetterOf(Index) == 'b' ? Found.second : Found.first);
					}
				}
			}
		}
	}
	return Found;
}

/** Every so many of them, as few as leaves no more than the most. */
template <typename T>
std::vector<T> ThinOut(const std::vector<T>& All, std::size_t Most)
{
	if (All.size() <= Most)
	{
		return All;
	}
	const std::size_t Every = (All.size() + Most - 1) / Most;
	std::vector<T> Kept;
	for (std::size_t Index = 0; Index < All.size(); Index += Every)
	{
		Kept.push_back(All[Index]);
	}
	return Kept;
}
}

double Explosion::DamageAt(double Distance, int Behind, int BehindBrick) const
{
	return Distance >= Radius ? 0.0 : Damage * (1.0 - Distance / Radius) * std::pow(Data::ShieldShare, Behind) * std::pow(Data::BrickShare, BehindBrick);
}

double Explosion::PushAt(double Distance) const
{
	return Distance >= Radius ? 0.0 : Push * (1.0 - Distance / Radius);
}

Structure::Structure(const std::vector<PlacedPiece>& Placed)
{
	for (const PlacedPiece& Each : Placed)
	{
		const PiecePtr Made = std::make_shared<Piece>();
		Made->Id = Made->Origin = NextId++;
		Made->Name = Each.Name;
		Made->Type = &FindPieceType(Each.Type);
		Made->Place = Upright(Each.Centre, Each.Quarters);
		for (const char Letter : Made->Type->Cubes)
		{
			Made->Health.push_back(MaterialOf(Letter).Health);
		}
		Made->Count = Made->Type->Count();
		Names[Made->Id] = Made->Name;
		Graph.Add(Made->Id, FindGround(*Made), PlanCentre(*Made), Underside(*Made));
		for (const auto& [Id, Other] : Pieces)
		{
			Graph.Connect(Made->Id, Id, FindRests(*Made, *Other));
			Graph.Connect(Id, Made->Id, FindRests(*Other, *Made));
		}
		Pieces[Made->Id] = Made;
	}
}

double Structure::Deal(const PiecePtr& On, int Index, double Amount, const Vec& Along)
{
	const double Used = On->Take(Index, Amount);
	if (Used > 0.0 && !On->Has(Index))
	{
		Chips.push_back({ On, Index, Along });
		Changed[On->Id] = On;
	}
	return Used;
}

/** hole_rule.gd: the cube it enters, then the nearest to there, deeper sooner than to the sides. */
void Structure::Strike(const std::vector<Blow>& Blows, Changes& Out)
{
	for (const Blow& Each : Blows)
	{
		Piece& On = *Each.On;
		const Vec Along = Unit(Each.Along);
		const Vec Way = On.Place.Unturned(Along);
		const Vec Entry = On.Place.ToOwn(Each.At) + Way * Data::Probe;
		double Left = Each.Damage;
		const int First = On.IndexOf(On.CellAt(Entry));
		if (On.Has(First))
		{
			Left -= Deal(Each.On, First, Left, Along);
		}
		if (Left <= 0.0)
		{
			continue;
		}
		std::vector<std::pair<double, int>> Next;
		for (int Index = 0; Index < static_cast<int>(On.Health.size()); ++Index)
		{
			if (!On.Has(Index))
			{
				continue;
			}
			const Vec Off = On.Middle(Index) - Entry;
			const double Deep = Scalar(Off, Way);
			if (Deep < -CubeSide / 2.0)
			{
				continue;
			}
			const double Aside = Norm(Off - Way * Deep);
			const double Distance = std::hypot(Aside, Deep * Data::DepthWeight);
			if (Distance <= Data::Reach)
			{
				// As near as makes no difference: then in the order of the cubes.
				Next.push_back({ std::round(Distance / Data::Tie), Index });
			}
		}
		std::sort(Next.begin(), Next.end());
		for (const auto& Pair : Next)
		{
			if (Left <= 0.0)
			{
				break;
			}
			Left -= Deal(Each.On, Pair.second, Left, Along);
		}
	}
	Follow(Out);
}

void Structure::Blast(const Vec& Middle, const Explosion& Of, const Vec& Along, Changes& Out)
{
	std::vector<InReach> Near;
	for (const auto& [Id, One] : Pieces)
	{
		const InReach Each{ One, One->Place.ToOwn(Middle), One->Bounds() };
		const auto Off = [](double At, double Low, double High) { return At - std::clamp(At, Low, High); };
		const Vec Away{ Off(Each.Middle.X, Each.Round.Low.X, Each.Round.High.X), Off(Each.Middle.Y, Each.Round.Low.Y, Each.Round.High.Y), Off(Each.Middle.Z, Each.Round.Low.Z, Each.Round.High.Z) };
		if (Norm(Away) < Of.Radius)
		{
			Near.push_back(Each);
		}
	}
	// All is read before anything is damaged, so that the order does not matter.
	struct Share
	{
		PiecePtr On;
		int Index;
		double Damage;
		Vec Way;
	};
	std::vector<Share> Shares;
	for (const InReach& Each : Near)
	{
		const Piece& One = *Each.One;
		for (int Index = 0; Index < static_cast<int>(One.Health.size()); ++Index)
		{
			const Vec Own = One.Middle(Index);
			const double Distance = Norm(Own - Each.Middle);
			if (!One.Has(Index) || Distance >= Of.Radius)
			{
				continue;
			}
			const Vec At = One.Place.ToWorld(Own);
			const auto [Behind, BehindBrick] = CountBetween(Near, At, &One, Index);
			Shares.push_back({ Each.One, Index, Of.DamageAt(Distance, Behind, BehindBrick) * MaterialOf(One.LetterOf(Index)).Impact,
				Norm(Along) > 0.0 ? Unit(Along) : Unit(At - Middle) });
		}
	}
	for (const Share& Each : Shares)
	{
		Deal(Each.On, Each.Index, Each.Damage, Each.Way);
	}
	Follow(Out);
}

void Structure::Land(const PiecePtr& One, double Damage)
{
	Landed.push_back({ One, Damage });
}

void Structure::BreakLanded(Changes& Out)
{
	std::erase_if(Landed, [](const Waiting& Each) { return Each.One->Count == 0; });
	std::stable_sort(Landed.begin(), Landed.end(), [](const Waiting& A, const Waiting& B)
	{
		return A.One->Mass() != B.One->Mass() ? A.One->Mass() > B.One->Mass() : A.One->Id < B.One->Id;
	});
	for (int Done = 0; Done < static_cast<int>(Data::BreaksPerStep) && !Landed.empty();)
	{
		const Waiting Now = Landed.front();
		Landed.erase(Landed.begin());
		std::vector<int> Gone = Now.One->Glass();
		if (!Now.One->bStill)
		{
			const int Room = std::clamp(static_cast<int>(Data::MaxBrokenFalling) - CountMoving(), 0, static_cast<int>(Data::MaxCracks));
			for (const std::vector<int>& Crack : Now.One->Cracks(Now.Damage, Room))
			{
				Gone.insert(Gone.end(), Crack.begin(), Crack.end());
			}
		}
		for (const int Index : Gone)
		{
			Deal(Now.One, Index, Now.One->Health[static_cast<std::size_t>(Index)], {});
		}
		Done += Gone.empty() ? 0 : 1;
	}
	Follow(Out);
}

void Structure::Touch(const PiecePtr& One, Changes& Out) const
{
	if (std::find(Out.Touched.begin(), Out.Touched.end(), One) == Out.Touched.end())
	{
		Out.Touched.push_back(One);
	}
}

void Structure::Follow(Changes& Out)
{
	while (!Changed.empty())
	{
		// The standing ones first, then those that fell, each by id.
		std::vector<PiecePtr> InOrder;
		for (const auto& Pair : Changed)
		{
			InOrder.push_back(Pair.second);
		}
		Changed.clear();
		std::stable_sort(InOrder.begin(), InOrder.end(), [](const PiecePtr& A, const PiecePtr& B) { return A->bStands && !B->bStands; });
		for (const PiecePtr& One : InOrder)
		{
			Out.Weakened.insert(One->Id);
			Touch(One, Out);
			if (One->Count > 0)
			{
				ComeApart(One, Out);
				continue;
			}
			Pieces.erase(One->Id);
			if (One->bStands)
			{
				Graph.Remove(One->Id);
				Collapse(Out);
			}
		}
	}
	std::vector<Chip> Flying;
	for (const Broken& Each : ThinOut(Chips, static_cast<std::size_t>(Data::MaxAlive)))
	{
		Flying.push_back({ Each.From->Place.ToWorld(Each.From->Middle(Each.Index)), Each.Along, Each.From->LetterOf(Each.Index) });
	}
	Chips.clear();
	Out.Chips.insert(Out.Chips.end(), Flying.begin(), Flying.end());
}

/** It keeps the group of its first cube. Each other becomes a part, or crumbles when it has two cubes or fewer. */
void Structure::ComeApart(const PiecePtr& One, Changes& Out)
{
	const std::vector<std::vector<int>> Groups = One->Groups();
	std::vector<PiecePtr> Parts;
	for (std::size_t Each = 1; Each < Groups.size(); ++Each)
	{
		if (Groups[Each].size() <= static_cast<std::size_t>(Data::CrumbleCubes))
		{
			for (const int Index : Groups[Each])
			{
				One->Take(Index, One->Health[static_cast<std::size_t>(Index)]);
				Chips.push_back({ One, Index, {} });
			}
			continue;
		}
		const PiecePtr Made = std::make_shared<Piece>();
		Made->Id = NextId++;
		Made->Origin = One->Origin;
		Made->Name = Names[One->Origin] + "Part" + std::to_string(++PartsMade[One->Origin]);
		Made->Type = One->Type;
		Made->Place = One->Place;
		Made->bStands = One->bStands;
		Made->Health.assign(One->Health.size(), 0.0);
		for (const int Index : Groups[Each])
		{
			const std::size_t At = static_cast<std::size_t>(Index);
			Made->Health[At] = One->Health[At];
			One->Health[At] = 0.0;
		}
		Made->Count = static_cast<int>(Groups[Each].size());
		One->Count -= Made->Count;
		Pieces[Made->Id] = Made;
		Parts.push_back(Made);
		Out.CameOff[Made->Id] = One->Id;
		Touch(Made, Out);
	}
	if (!One->bStands)
	{
		// One that lay still and came apart falls again.
		One->bStill = One->bStill && Parts.empty();
		return;
	}
	for (const PiecePtr& Made : Parts)
	{
		Graph.Split(One->Id, *Made);
	}
	const bool bLost = Graph.DropLost(*One);
	Graph.Move(One->Id, PlanCentre(*One), Underside(*One));
	if (!Parts.empty() || bLost || !Graph.IsOnGround(One->Id))
	{
		Collapse(Out);
	}
}

void Structure::Collapse(Changes& Out)
{
	for (const int Id : Graph.Settle())
	{
		const PiecePtr One = Pieces[Id];
		One->bStands = false;
		Out.Fell.push_back(One);
		Out.Weakened.insert(Id);
		Touch(One, Out);
	}
}

PiecePtr Structure::Find(const std::string& Name) const
{
	const auto Found = std::find_if(Pieces.begin(), Pieces.end(), [&](const auto& Pair) { return Pair.second->Name == Name; });
	return Found != Pieces.end() ? Found->second : nullptr;
}

bool Structure::RestsOn(const std::string& Name, const std::string& Support) const
{
	const PiecePtr One = Find(Name);
	if (!One || !One->bStands)
	{
		return false;
	}
	const std::vector<int> Below = Graph.RestsOn(One->Id);
	return std::any_of(Below.begin(), Below.end(), [&](int Id) { return Names.at(Pieces.at(Id)->Origin) == Support; });
}

int Structure::CountMoving() const
{
	return static_cast<int>(std::count_if(Pieces.begin(), Pieces.end(), [](const auto& Pair) { return !Pair.second->bStands && !Pair.second->bStill; }));
}

/** district_buildings.gd, _add_bay and _add_walls, at the same places and with the same names. */
std::vector<PlacedPiece> Workshop(const Vec& Corner)
{
	const Vec Pillar = FindPieceType("concrete_pillar").Size();
	const Vec Slab = FindPieceType("floor_slab").Size();
	const Vec Beam = FindPieceType("steel_beam").Size();
	const Vec Roof = FindPieceType("corrugated_roof").Size();
	const double Span = Slab.X;
	const double Inset = Pillar.X / 2.0;
	struct Side
	{
		std::string Name;
		/** From west to east, or from north to south. */
		std::vector<std::string> Walls;
	};
	const std::string Brick = "brick_wall";
	const std::string Window = "window_wall";
	const std::vector<Side> Walls[2][2] = {
		{ {}, { { "Back", { Window, Window } }, { "Left", { Brick, Brick } } } },
		{ { { "Back", { Brick, Window } }, { "Right", { Brick, Brick } } },
			{ { "Back", { Window, Window } }, { "Front", { Window, Window } }, { "Right", { Brick } } } },
	};
	std::vector<PlacedPiece> All;
	for (int Bay = 0; Bay < 2; ++Bay)
	{
		const std::string Prefix = "Bay" + std::to_string(Bay);
		const Vec At = Corner + Vec{ Bay * Span, 0.0, 0.0 };
		for (int Level = 0; Level < 2; ++Level)
		{
			const std::string Storey = Prefix + (Level == 0 ? "Ground" : "Upper");
			const double Bottom = Level * (Pillar.Y + Slab.Y);
			for (const bool bFront : { false, true })
			{
				for (const bool bRight : { false, true })
				{
					All.push_back({ "concrete_pillar", Storey + "Pillar" + (bFront ? "Front" : "Back") + (bRight ? "Right" : "Left"),
						At + Vec{ bRight ? Span - Inset : Inset, Bottom + Pillar.Y / 2.0, bFront ? Span - Inset : Inset } });
				}
			}
			for (const Side& Each : Walls[Bay][Level])
			{
				const bool bAlongX = Each.Name == "Back" || Each.Name == "Front";
				const double Line = Each.Name == "Back" || Each.Name == "Left" ? Inset : Span - Inset;
				for (std::size_t Index = 0; Index < Each.Walls.size(); ++Index)
				{
					const Vec Wall = FindPieceType(Each.Walls[Index]).Size();
					const double Along = Pillar.X + (static_cast<double>(Index) + 0.5) * Wall.X;
					const double Middle = Bottom + Wall.Y / 2.0;
					All.push_back({ Each.Walls[Index], Storey + "Wall" + Each.Name + std::to_string(Index),
						At + (bAlongX ? Vec{ Along, Middle, Line } : Vec{ Line, Middle, Along }), bAlongX ? 0 : 1 });
				}
			}
			if (Level == 0)
			{
				All.push_back({ "floor_slab", Prefix + "Floor", At + Vec{ Span / 2.0, Pillar.Y + Slab.Y / 2.0, Span / 2.0 } });
			}
		}
		const double BeamY = 2.0 * Pillar.Y + Slab.Y + Beam.Y / 2.0;
		for (const bool bRight : { false, true })
		{
			All.push_back({ "steel_beam", Prefix + "RoofBeam" + (bRight ? "Right" : "Left"), At + Vec{ bRight ? Span - Inset : Inset, BeamY, Span / 2.0 } });
		}
		for (int Index = 0; Index < 2; ++Index)
		{
			All.push_back({ "corrugated_roof", Prefix + "Roof" + (Index == 0 ? "Back" : "Front"),
				At + Vec{ Span / 2.0, BeamY + (Beam.Y + Roof.Y) / 2.0, (Index + 0.5) * Roof.Z } });
		}
	}
	return All;
}
}
