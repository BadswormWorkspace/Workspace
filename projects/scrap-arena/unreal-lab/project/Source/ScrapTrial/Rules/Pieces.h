// A piece of a building, as piece_type.gd and piece_view.gd have it: a grid of 0.5 m
// cubes, each with its own material and health. It stands, or it has come loose.
#pragma once

#include "Robot.h"

#include <memory>

namespace Scrap
{
inline Vec operator+(const Vec& A, const Vec& B) { return { A.X + B.X, A.Y + B.Y, A.Z + B.Z }; }
inline Vec operator-(const Vec& A, const Vec& B) { return { A.X - B.X, A.Y - B.Y, A.Z - B.Z }; }
inline Vec operator*(const Vec& A, double By) { return { A.X * By, A.Y * By, A.Z * By }; }
/** The scalar product, and how long one is. */
double Scalar(const Vec& A, const Vec& B);
double Norm(const Vec& A);
/** Of length 1, or zero for none. */
Vec Unit(const Vec& A);

/** Where something is: its origin and its own axes, in the world. */
struct Pose
{
	Vec Origin;
	Vec AxisX{ 1.0, 0.0, 0.0 };
	Vec AxisY{ 0.0, 1.0, 0.0 };
	Vec AxisZ{ 0.0, 0.0, 1.0 };

	Vec Turned(const Vec& Own) const { return AxisX * Own.X + AxisY * Own.Y + AxisZ * Own.Z; }
	Vec ToWorld(const Vec& Own) const { return Origin + Turned(Own); }
	Vec ToOwn(const Vec& World) const { return Unturned(World - Origin); }
	Vec Unturned(const Vec& World) const { return { Scalar(World, AxisX), Scalar(World, AxisY), Scalar(World, AxisZ) }; }
};

/** Turned by so many quarters to the left, seen from above. */
Pose Upright(const Vec& Origin, int Quarters);

struct Material
{
	char Letter = '.';
	double Health = 0.0;
	/** How much harder a blast or a landing strikes it. */
	double Impact = 1.0;
};

struct PieceType
{
	std::string Id;
	/** How many cells along x, y and z. */
	Cell Grid;
	/** Mass of a cubic metre of its box, holes included. */
	double Density = 0.0;
	/** A letter for each cell, along x, then z, then y; '.' where there is no cube. */
	std::string Cubes;

	Vec Size() const;
	int Count() const;
	double Mass() const;
};

const Material& MaterialOf(char Letter);
const PieceType& FindPieceType(const std::string& Id);

/** One piece, or a part of one: the cubes of the whole that it has are those with health. */
struct Piece
{
	int Id = 0;
	/** The piece as built it comes from: its own, unless it is a part. */
	int Origin = 0;
	std::string Name;
	const PieceType* Type = nullptr;
	/** The middle of the whole piece's box, wherever its cubes are. */
	Pose Place;
	bool bStands = true;
	/** Loose, and at rest: it does not move until what holds it changes. */
	bool bStill = false;
	/** By cell, in the order of PieceType::Cubes. 0 is no cube. */
	std::vector<double> Health;
	int Count = 0;

	bool Has(int Index) const { return Index >= 0 && Health[static_cast<std::size_t>(Index)] > 0.0; }
	bool Has(const Cell& At) const { return Has(IndexOf(At)); }
	/** -1 outside its box. */
	int IndexOf(const Cell& At) const;
	Cell CellOf(int Index) const;
	/** The cell that holds a point of its own space, inside its box or not. */
	Cell CellAt(const Vec& Own) const;
	/** The middle of a cell, in its own space. */
	Vec Middle(int Index) const;
	char LetterOf(int Index) const { return Type->Cubes[static_cast<std::size_t>(Index)]; }

	/** The share of the whole's mass its cubes make. */
	double Mass() const;
	/** The mean of the middles of its cubes, in its own space. */
	Vec Centre() const;
	/** Round its cubes, in its own space. */
	Box Bounds() const;
	double LongestSide() const;
	/** Few boxes that cover its cubes, for what collides: a little short of the sides of the whole piece, so that neighbours do not rub. */
	std::vector<Box> Cover() const;

	/** Takes up to so much of a cube's health, and returns how much it took. */
	double Take(int Index, double Amount);
	/** Its cubes joined by a face, each group and the groups by their first cube. */
	std::vector<std::vector<int>> Groups() const;
	std::vector<int> Glass() const;
	/** The layers of cubes that a landing with so much damage breaks, at most so many. */
	std::vector<std::vector<int>> Cracks(double Damage, int Most) const;
};

using PiecePtr = std::shared_ptr<Piece>;
}
