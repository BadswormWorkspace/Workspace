#include "Support.h"

#include "GameData.h"
#include "PieceData.h"

#include <algorithm>
#include <cmath>

namespace Scrap
{
namespace
{
constexpr double HalfCube = Data::CellSize / 2.0;

/** Its cubes with nothing of its own under them, or over them. */
std::vector<int> OuterCubes(const Piece& Of, int Step)
{
	std::vector<int> Found;
	for (int Index = 0; Index < static_cast<int>(Of.Health.size()); ++Index)
	{
		const Cell At = Of.CellOf(Index);
		if (Of.Has(Index) && !Of.Has(Cell{ At.X, At.Y + Step, At.Z }))
		{
			Found.push_back(Index);
		}
	}
	return Found;
}

/** Which way the turn from A to B to C goes: over 0 to the left. */
double TurnOf(const Spot& A, const Spot& B, const Spot& C)
{
	return (B.X - A.X) * (C.Z - A.Z) - (B.Z - A.Z) * (C.X - A.X);
}

/** Whether a place is inside the area some places span, further than EPSILON from its edge. */
bool IsInside(const Spot& Place, std::vector<Spot> Around)
{
	std::sort(Around.begin(), Around.end(), [](const Spot& A, const Spot& B) { return A.X != B.X ? A.X < B.X : A.Z < B.Z; });
	std::vector<Spot> Hull;
	// The lower edge from left to right, then the upper one back.
	for (int Pass = 0; Pass < 2; ++Pass)
	{
		const std::size_t Start = Hull.size();
		for (const Spot& Next : Around)
		{
			while (Hull.size() >= Start + 2 && TurnOf(Hull[Hull.size() - 2], Hull.back(), Next) <= 0.0)
			{
				Hull.pop_back();
			}
			Hull.push_back(Next);
		}
		Hull.pop_back();
		std::reverse(Around.begin(), Around.end());
	}
	if (Hull.size() < 3)
	{
		return false;
	}
	for (std::size_t Index = 0; Index < Hull.size(); ++Index)
	{
		const Spot& From = Hull[Index];
		const Spot& To = Hull[(Index + 1) % Hull.size()];
		if (TurnOf(From, To, Place) / std::hypot(To.X - From.X, To.Z - From.Z) <= Data::Epsilon)
		{
			return false;
		}
	}
	return true;
}
}

std::vector<Rest> FindRests(const Piece& Top, const Piece& Below)
{
	std::vector<Rest> Found;
	const std::vector<int> Unders = OuterCubes(Top, -1);
	const std::vector<int> Overs = OuterCubes(Below, 1);
	for (const int Upper : Unders)
	{
		const Vec High = Top.Place.ToWorld(Top.Middle(Upper));
		for (const int Lower : Overs)
		{
			const Vec Low = Below.Place.ToWorld(Below.Middle(Lower));
			if (std::abs((High.Y - HalfCube) - (Low.Y + HalfCube)) > Data::Epsilon)
			{
				continue;
			}
			Rest Made{ Upper, Lower, { std::max(High.X, Low.X) - HalfCube, std::max(High.Z, Low.Z) - HalfCube },
				{ std::min(High.X, Low.X) + HalfCube, std::min(High.Z, Low.Z) + HalfCube } };
			// Side by side is not one on the other.
			if (Made.High.X - Made.Low.X >= Data::Epsilon && Made.High.Z - Made.Low.Z >= Data::Epsilon)
			{
				Found.push_back(Made);
			}
		}
	}
	return Found;
}

std::vector<int> FindGround(const Piece& One)
{
	std::vector<int> Found;
	for (const int Index : OuterCubes(One, -1))
	{
		if (std::abs(One.Place.ToWorld(One.Middle(Index)).Y - HalfCube) <= Data::Epsilon)
		{
			Found.push_back(Index);
		}
	}
	return Found;
}

Spot PlanCentre(const Piece& One)
{
	const Vec Centre = One.Place.ToWorld(One.Centre());
	return { Centre.X, Centre.Z };
}

double Underside(const Piece& One)
{
	return One.Place.Origin.Y + One.Bounds().Low.Y;
}

void SupportGraph::Add(int Id, const std::vector<int>& OnGround, const Spot& Centre, double Bottom)
{
	Node& Made = Nodes[Id];
	Made.OnGround.insert(OnGround.begin(), OnGround.end());
	Made.Centre = Centre;
	Made.Bottom = Bottom;
}

void SupportGraph::Connect(int Top, int Below, const std::vector<Rest>& Found)
{
	if (!Found.empty())
	{
		std::vector<Rest>& Has = Nodes[Top].Contacts[Below];
		Has.insert(Has.end(), Found.begin(), Found.end());
	}
}

bool SupportGraph::DropLost(const Piece& One)
{
	bool bAny = false;
	for (auto& [Id, Each] : Nodes)
	{
		for (auto Pair = Each.Contacts.begin(); Pair != Each.Contacts.end();)
		{
			if (Id == One.Id || Pair->first == One.Id)
			{
				bAny |= std::erase_if(Pair->second, [&](const Rest& Held) { return !One.Has(Id == One.Id ? Held.TopCube : Held.BelowCube); }) > 0;
			}
			Pair = Pair->second.empty() ? Each.Contacts.erase(Pair) : std::next(Pair);
		}
	}
	return std::erase_if(Nodes[One.Id].OnGround, [&](int Index) { return !One.Has(Index); }) > 0 || bAny;
}

void SupportGraph::Split(int Id, const Piece& Off)
{
	Node Made;
	Made.Centre = PlanCentre(Off);
	Made.Bottom = Underside(Off);
	Node& From = Nodes[Id];
	const auto TakeCubes = [&](std::vector<Rest>& Held, int Rest::* Which, std::vector<Rest>& Into)
	{
		std::erase_if(Held, [&](const Rest& One)
		{
			if (!Off.Has(One.*Which))
			{
				return false;
			}
			Into.push_back(One);
			return true;
		});
	};
	for (auto& [Below, Held] : From.Contacts)
	{
		std::vector<Rest> Moved;
		TakeCubes(Held, &Rest::TopCube, Moved);
		if (!Moved.empty())
		{
			Made.Contacts[Below] = Moved;
		}
	}
	std::erase_if(From.Contacts, [](const auto& Pair) { return Pair.second.empty(); });
	std::erase_if(From.OnGround, [&](int Index)
	{
		if (!Off.Has(Index))
		{
			return false;
		}
		Made.OnGround.insert(Index);
		return true;
	});
	for (auto& [Top, Each] : Nodes)
	{
		const auto Pair = Each.Contacts.find(Id);
		if (Pair == Each.Contacts.end())
		{
			continue;
		}
		std::vector<Rest> Moved;
		TakeCubes(Pair->second, &Rest::BelowCube, Moved);
		if (Pair->second.empty())
		{
			Each.Contacts.erase(Pair);
		}
		if (!Moved.empty())
		{
			Each.Contacts[Off.Id] = Moved;
		}
	}
	Nodes[Off.Id] = Made;
}

void SupportGraph::Move(int Id, const Spot& Centre, double Bottom)
{
	Nodes[Id].Centre = Centre;
	Nodes[Id].Bottom = Bottom;
}

void SupportGraph::Remove(int Id)
{
	Nodes.erase(Id);
	for (auto& [Top, Each] : Nodes)
	{
		Each.Contacts.erase(Id);
	}
}

bool SupportGraph::IsOnGround(int Id) const
{
	const auto Found = Nodes.find(Id);
	return Found != Nodes.end() && !Found->second.OnGround.empty();
}

std::vector<int> SupportGraph::RestsOn(int Id) const
{
	std::vector<int> Below;
	const auto Found = Nodes.find(Id);
	if (Found != Nodes.end())
	{
		for (const auto& Pair : Found->second.Contacts)
		{
			Below.push_back(Pair.first);
		}
	}
	return Below;
}

bool SupportGraph::Stands(const Node& One, const std::set<int>& Standing) const
{
	if (!One.OnGround.empty())
	{
		return true;
	}
	std::vector<Spot> Around;
	for (const auto& [Below, Held] : One.Contacts)
	{
		if (Standing.contains(Below))
		{
			for (const Rest& Each : Held)
			{
				Around.insert(Around.end(), { Each.Low, Each.High, { Each.Low.X, Each.High.Z }, { Each.High.X, Each.Low.Z } });
			}
		}
	}
	return !Around.empty() && IsInside(One.Centre, Around);
}

std::vector<int> SupportGraph::Settle()
{
	std::vector<int> Waiting;
	for (const auto& Pair : Nodes)
	{
		Waiting.push_back(Pair.first);
	}
	std::stable_sort(Waiting.begin(), Waiting.end(), [&](int A, int B) { return Nodes[A].Bottom < Nodes[B].Bottom; });
	std::set<int> Standing;
	// One lower than what holds it is read again once the others have been.
	for (bool bMore = true; bMore;)
	{
		bMore = std::erase_if(Waiting, [&](int Id)
		{
			if (!Stands(Nodes[Id], Standing))
			{
				return false;
			}
			Standing.insert(Id);
			return true;
		}) > 0;
	}
	for (const int Id : Waiting)
	{
		Remove(Id);
	}
	return Waiting;
}
}
