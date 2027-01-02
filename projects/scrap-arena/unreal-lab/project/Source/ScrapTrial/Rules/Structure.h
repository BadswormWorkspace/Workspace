// A building that breaks cube by cube and falls by the game's rule: building.gd,
// cube_hits.gd and reactor.gd. It says what breaks, what comes apart and what no longer
// stands. Where a loose piece is, whoever moves it writes in its Place.
#pragma once

#include "Support.h"

namespace Scrap
{
struct PlacedPiece
{
	std::string Type;
	std::string Name;
	/** The middle of its box. */
	Vec Centre;
	/** Quarters of a turn to the left, seen from above. */
	int Quarters = 0;
};

/** The workshop of the district, without its shed: two bays side by side, each on its own pillars, two storeys. */
std::vector<PlacedPiece> Workshop(const Vec& Corner);

struct Explosion
{
	double Radius = 0.0;
	double Damage = 0.0;
	double Push = 0.0;

	/** What a cube takes at a distance, behind so many others and so many of brick, before its own material. */
	double DamageAt(double Distance, int Behind, int BehindBrick) const;
	double PushAt(double Distance) const;
};

/** A broken cube that flies off. */
struct Chip
{
	Vec At;
	/** Of length 1, or zero when nothing pushes it. */
	Vec Along;
	char Letter = '.';
};

/** All that followed from one blow or one landing. */
struct Changes
{
	/** The pieces that are no longer as they were, and the new parts. What became of each, they say themselves. */
	std::vector<PiecePtr> Touched;
	/** By the id of a new part, that of the piece it came off. */
	std::map<int, int> CameOff;
	/** The pieces that lost what held them, in the order they fell. */
	std::vector<PiecePtr> Fell;
	/** Ids of pieces that lost cubes, fell or went: what rests on them may no longer lie still. */
	std::set<int> Weakened;
	std::vector<Chip> Chips;
};

/** A blow on one piece at a point, going in a direction, both in the world. */
struct Blow
{
	PiecePtr On;
	Vec At;
	Vec Along;
	double Damage = 0.0;
};

class Structure
{
public:
	explicit Structure(const std::vector<PlacedPiece>& Placed);

	/** Together: what follows comes after the last. */
	void Strike(const std::vector<Blow>& Blows, Changes& Out);
	/** Every cube in reach takes its share. Broken ones fly along the shot, or away from it without one. */
	void Blast(const Vec& Middle, const Explosion& Of, const Vec& Along, Changes& Out);
	/** A loose piece landed hard: it waits for its turn to break. */
	void Land(const PiecePtr& One, double Damage);
	/** Breaks the heaviest of those that wait, one for each step of the game. */
	void BreakLanded(Changes& Out);

	/** Standing and loose, by id. */
	const std::map<int, PiecePtr>& GetPieces() const { return Pieces; }
	/** The first with this name, or none. */
	PiecePtr Find(const std::string& Name) const;
	/** Whether a standing piece still rests on any standing part of another, by the names they were built with. */
	bool RestsOn(const std::string& Name, const std::string& Support) const;
	/** Loose pieces that are not at rest. */
	int CountMoving() const;

private:
	struct Waiting
	{
		PiecePtr One;
		double Damage = 0.0;
	};
	struct Broken
	{
		PiecePtr From;
		int Index = 0;
		Vec Along;
	};
	double Deal(const PiecePtr& On, int Index, double Amount, const Vec& Along);
	/** What follows the cubes lost: pieces come apart, and those that no longer stand fall. */
	void Follow(Changes& Out);
	void ComeApart(const PiecePtr& One, Changes& Out);
	void Collapse(Changes& Out);
	void Touch(const PiecePtr& One, Changes& Out) const;

	std::map<int, PiecePtr> Pieces;
	SupportGraph Graph;
	std::vector<Broken> Chips;
	std::map<int, PiecePtr> Changed;
	std::vector<Waiting> Landed;
	/** By origin, how many parts were made of it. */
	std::map<int, int> PartsMade;
	std::map<int, std::string> Names;
	int NextId = 0;
};
}
