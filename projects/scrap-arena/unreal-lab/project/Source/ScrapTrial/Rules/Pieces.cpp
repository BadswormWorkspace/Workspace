#include "Pieces.h"

#include "GameData.h"
#include "PieceData.h"

#include <algorithm>
#include <cmath>
#include <map>

namespace Scrap
{
namespace
{
constexpr double CubeEdge = Data::CellSize;

int& AxisOf(Cell& At, int Axis) { return Axis == 0 ? At.X : Axis == 1 ? At.Y : At.Z; }
int AxisOf(const Cell& At, int Axis) { return Axis == 0 ? At.X : Axis == 1 ? At.Y : At.Z; }

/** The cubes among some, by cell, that are joined by a face. */
std::vector<std::vector<int>> JoinedCubes(const Piece& Of, const std::vector<int>& Among)
{
	std::vector<char> Left(Of.Health.size(), 0);
	for (const int Index : Among)
	{
		Left[static_cast<std::size_t>(Index)] = 1;
	}
	std::vector<std::vector<int>> Found;
	for (const int First : Among)
	{
		if (!Left[static_cast<std::size_t>(First)])
		{
			continue;
		}
		Left[static_cast<std::size_t>(First)] = 0;
		std::vector<int> Group{ First };
		for (std::size_t At = 0; At < Group.size(); ++At)
		{
			const Cell Here = Of.CellOf(Group[At]);
			for (int Axis = 0; Axis < 3; ++Axis)
			{
				for (const int Step : { -1, 1 })
				{
					Cell Next = Here;
					AxisOf(Next, Axis) += Step;
					const int Index = Of.IndexOf(Next);
					if (Index >= 0 && Left[static_cast<std::size_t>(Index)])
					{
						Left[static_cast<std::size_t>(Index)] = 0;
						Group.push_back(Index);
					}
				}
			}
		}
		std::sort(Group.begin(), Group.end());
		Found.push_back(Group);
	}
	return Found;
}
}

double Scalar(const Vec& A, const Vec& B)
{
	return A.X * B.X + A.Y * B.Y + A.Z * B.Z;
}

double Norm(const Vec& A)
{
	return std::sqrt(Scalar(A, A));
}

Vec Unit(const Vec& A)
{
	const double Long = Norm(A);
	return Long > 1e-9 ? A * (1.0 / Long) : Vec{};
}

Pose Upright(const Vec& Origin, int Quarters)
{
	// Whole numbers, so that a turned wall still lies on the grid.
	static const int Cosines[] = { 1, 0, -1, 0 };
	static const int Sines[] = { 0, 1, 0, -1 };
	const int Quarter = ((Quarters % 4) + 4) % 4;
	const double Along = Cosines[Quarter];
	const double Across = Sines[Quarter];
	Pose Made;
	Made.Origin = Origin;
	Made.AxisX = { Along, 0.0, -Across };
	Made.AxisZ = { Across, 0.0, Along };
	return Made;
}

Vec PieceType::Size() const
{
	return { Grid.X * CubeEdge, Grid.Y * CubeEdge, Grid.Z * CubeEdge };
}

int PieceType::Count() const
{
	return static_cast<int>(Cubes.size() - static_cast<std::size_t>(std::count(Cubes.begin(), Cubes.end(), '.')));
}

double PieceType::Mass() const
{
	const Vec Sides = Size();
	return Density * Sides.X * Sides.Y * Sides.Z;
}

const Material& MaterialOf(char Letter)
{
	static const Material Nothing;
	const auto Found = std::find_if(Data::Materials.begin(), Data::Materials.end(), [&](const Material& One) { return One.Letter == Letter; });
	return Found != Data::Materials.end() ? *Found : Nothing;
}

const PieceType& FindPieceType(const std::string& Id)
{
	const auto Found = std::find_if(Data::Pieces.begin(), Data::Pieces.end(), [&](const PieceType& One) { return One.Id == Id; });
	// Only names written in the code come here: a wrong one is a mistake in it.
	return Found != Data::Pieces.end() ? *Found : Data::Pieces.front();
}

int Piece::IndexOf(const Cell& At) const
{
	const Cell& Grid = Type->Grid;
	const bool bInside = At.X >= 0 && At.Y >= 0 && At.Z >= 0 && At.X < Grid.X && At.Y < Grid.Y && At.Z < Grid.Z;
	return bInside ? (At.Y * Grid.Z + At.Z) * Grid.X + At.X : -1;
}

Cell Piece::CellOf(int Index) const
{
	const Cell& Grid = Type->Grid;
	return { Index % Grid.X, Index / (Grid.X * Grid.Z), Index / Grid.X % Grid.Z };
}

Cell Piece::CellAt(const Vec& Own) const
{
	const Vec Sides = Type->Size();
	const auto Along = [](double At, double Side) { return static_cast<int>(std::floor((At + Side / 2.0) / CubeEdge)); };
	return { Along(Own.X, Sides.X), Along(Own.Y, Sides.Y), Along(Own.Z, Sides.Z) };
}

Vec Piece::Middle(int Index) const
{
	const Cell At = CellOf(Index);
	return Vec{ At.X + 0.5, At.Y + 0.5, At.Z + 0.5 } * CubeEdge - Type->Size() * 0.5;
}

double Piece::Mass() const
{
	return Type->Mass() * Count / std::max(Type->Count(), 1);
}

Vec Piece::Centre() const
{
	Vec Sum;
	for (int Index = 0; Index < static_cast<int>(Health.size()); ++Index)
	{
		if (Has(Index))
		{
			Sum = Sum + Middle(Index);
		}
	}
	return Sum * (1.0 / std::max(Count, 1));
}

Box Piece::Bounds() const
{
	Box Round;
	bool bAny = false;
	const Vec Half = Vec{ 1.0, 1.0, 1.0 } * (CubeEdge / 2.0);
	for (int Index = 0; Index < static_cast<int>(Health.size()); ++Index)
	{
		if (!Has(Index))
		{
			continue;
		}
		const Vec Low = Middle(Index) - Half;
		const Vec High = Middle(Index) + Half;
		Round.Low = bAny ? Vec{ std::min(Round.Low.X, Low.X), std::min(Round.Low.Y, Low.Y), std::min(Round.Low.Z, Low.Z) } : Low;
		Round.High = bAny ? Vec{ std::max(Round.High.X, High.X), std::max(Round.High.Y, High.Y), std::max(Round.High.Z, High.Z) } : High;
		bAny = true;
	}
	return Round;
}

double Piece::LongestSide() const
{
	const Box Round = Bounds();
	const Vec Sides = Round.High - Round.Low;
	return std::max({ Sides.X, Sides.Y, Sides.Z });
}

std::vector<Box> Piece::Cover() const
{
	std::vector<char> Left(Health.size(), 0);
	for (std::size_t Index = 0; Index < Health.size(); ++Index)
	{
		Left[Index] = Health[Index] > 0.0;
	}
	const auto AllLeft = [&](const Cell& Low, const Cell& Size)
	{
		for (int X = 0; X < Size.X; ++X)
		{
			for (int Y = 0; Y < Size.Y; ++Y)
			{
				for (int Z = 0; Z < Size.Z; ++Z)
				{
					const int Index = IndexOf({ Low.X + X, Low.Y + Y, Low.Z + Z });
					if (Index < 0 || !Left[static_cast<std::size_t>(Index)])
					{
						return false;
					}
				}
			}
		}
		return true;
	};
	const Vec Corner = Type->Size() * -0.5;
	std::vector<Box> Boxes;
	for (int Index = 0; Index < static_cast<int>(Left.size()); ++Index)
	{
		if (!Left[static_cast<std::size_t>(Index)])
		{
			continue;
		}
		const Cell Low = CellOf(Index);
		Cell Size{ 1, 1, 1 };
		// As long as it goes, then as deep, then as high.
		while (AllLeft({ Low.X + Size.X, Low.Y, Low.Z }, { 1, 1, 1 })) { ++Size.X; }
		while (AllLeft({ Low.X, Low.Y, Low.Z + Size.Z }, { Size.X, 1, 1 })) { ++Size.Z; }
		while (AllLeft({ Low.X, Low.Y + Size.Y, Low.Z }, { Size.X, 1, Size.Z })) { ++Size.Y; }
		for (int X = 0; X < Size.X; ++X)
		{
			for (int Y = 0; Y < Size.Y; ++Y)
			{
				for (int Z = 0; Z < Size.Z; ++Z)
				{
					Left[static_cast<std::size_t>(IndexOf({ Low.X + X, Low.Y + Y, Low.Z + Z }))] = 0;
				}
			}
		}
		const Cell End{ Low.X + Size.X, Low.Y + Size.Y, Low.Z + Size.Z };
		Box Made{ Corner + Vec{ double(Low.X), double(Low.Y), double(Low.Z) } * CubeEdge, Corner + Vec{ double(End.X), double(End.Y), double(End.Z) } * CubeEdge };
		// Tops and bottoms stay full, so that pieces rest on each other.
		const double Short = Data::Joint / 2.0;
		Made.Low.X += Low.X == 0 ? Short : 0.0;
		Made.Low.Z += Low.Z == 0 ? Short : 0.0;
		Made.High.X -= End.X == Type->Grid.X ? Short : 0.0;
		Made.High.Z -= End.Z == Type->Grid.Z ? Short : 0.0;
		Boxes.push_back(Made);
	}
	return Boxes;
}

double Piece::Take(int Index, double Amount)
{
	if (Amount <= 0.0 || !Has(Index))
	{
		return 0.0;
	}
	double& Left = Health[static_cast<std::size_t>(Index)];
	const double Used = std::min(Amount, Left);
	Left -= Used;
	if (Left <= 0.0)
	{
		Left = 0.0;
		--Count;
	}
	return Used;
}

std::vector<std::vector<int>> Piece::Groups() const
{
	std::vector<int> Standing;
	for (int Index = 0; Index < static_cast<int>(Health.size()); ++Index)
	{
		if (Has(Index))
		{
			Standing.push_back(Index);
		}
	}
	return JoinedCubes(*this, Standing);
}

std::vector<int> Piece::Glass() const
{
	std::vector<int> Found;
	for (int Index = 0; Index < static_cast<int>(Health.size()); ++Index)
	{
		if (Has(Index) && LetterOf(Index) == 'g')
		{
			Found.push_back(Index);
		}
	}
	return Found;
}

/**
 * Each goes across the longest side of the biggest part left, in the middle third of
 * that side, where it costs least; on a tie nearest the middle, then the lowest. It
 * costs the health its cubes have against impacts. None in a part shorter than 3 m.
 */
std::vector<std::vector<int>> Piece::Cracks(double Damage, int Most) const
{
	std::vector<int> Solid;
	for (int Index = 0; Index < static_cast<int>(Health.size()); ++Index)
	{
		if (Has(Index) && LetterOf(Index) != 'g')
		{
			Solid.push_back(Index);
		}
	}
	std::vector<std::vector<int>> Parts = JoinedCubes(*this, Solid);
	std::vector<std::vector<int>> Opened;
	const auto FirstCell = [&](const std::vector<int>& Chunk)
	{
		Cell First = CellOf(Chunk.front());
		for (const int Index : Chunk)
		{
			First = std::min(First, CellOf(Index));
		}
		return First;
	};
	while (static_cast<int>(Opened.size()) < Most && !Parts.empty())
	{
		const auto Biggest = std::min_element(Parts.begin(), Parts.end(), [&](const std::vector<int>& A, const std::vector<int>& B)
		{
			return A.size() != B.size() ? A.size() > B.size() : FirstCell(A) < FirstCell(B);
		});
		const std::vector<int> Chunk = *Biggest;
		Cell Low = CellOf(Chunk.front());
		Cell High = Low;
		for (const int Index : Chunk)
		{
			const Cell At = CellOf(Index);
			for (int Axis = 0; Axis < 3; ++Axis)
			{
				AxisOf(Low, Axis) = std::min(AxisOf(Low, Axis), AxisOf(At, Axis));
				AxisOf(High, Axis) = std::max(AxisOf(High, Axis), AxisOf(At, Axis));
			}
		}
		int Axis = 0;
		const auto Side = [&](int Along) { return AxisOf(High, Along) - AxisOf(Low, Along) + 1; };
		for (const int Other : { 1, 2 })
		{
			Axis = Side(Other) > Side(Axis) ? Other : Axis;
		}
		if (Side(Axis) * CubeEdge < Data::CrackMinSide)
		{
			break;
		}
		std::map<int, double> Costs;
		for (const int Index : Chunk)
		{
			Costs[AxisOf(CellOf(Index), Axis)] += Health[static_cast<std::size_t>(Index)] / MaterialOf(LetterOf(Index)).Impact;
		}
		const double Centre = AxisOf(Low, Axis) + (Side(Axis) - 1) / 2.0;
		int Best = -1;
		for (const auto& [Layer, Cost] : Costs)
		{
			const double Away = std::abs(Layer - Centre);
			if (Away <= Side(Axis) / 6.0 && (Best < 0 || Cost < Costs[Best] || (Cost == Costs[Best] && Away < std::abs(Best - Centre))))
			{
				Best = Layer;
			}
		}
		if (Best < 0 || Costs[Best] > Damage)
		{
			break;
		}
		Damage -= Costs[Best];
		std::vector<int> Crack;
		std::vector<int> Others;
		for (const int Index : Chunk)
		{
			(AxisOf(CellOf(Index), Axis) == Best ? Crack : Others).push_back(Index);
		}
		Opened.push_back(Crack);
		Parts.erase(Biggest);
		for (const std::vector<int>& Left : JoinedCubes(*this, Others))
		{
			Parts.push_back(Left);
		}
	}
	return Opened;
}
}
