// The tests of what the first scene shows and plays (issue #545), without Unreal and without the
// sounds themselves:
//   run.ps1 -Stage first-scene-rules compiles and runs it. Exit code 0 only when all pass.
#include "GameData.h"
#include "Show.h"

#include <algorithm>
#include <cmath>
#include <iostream>

using namespace Scrap;
using namespace Scrap::Show;
using FirstScene::Event;
using FirstScene::Happened;
using FirstScene::Surface;

namespace
{
int Failures = 0;

void Expect(bool bOk, const std::string& What)
{
	Failures += bOk ? 0 : 1;
	std::cout << (bOk ? "PASS  " : "FAIL  ") << What << "\n";
}

Event Met(Happened Is, Surface On) { return { .Is = Is, .On = On }; }

void TestTheSounds()
{
	Expect(SoundOf({ .Is = Happened::ShotFired }) == Sound::Shot, "a shot is heard");
	Expect(SoundOf(Met(Happened::ShellLanded, Surface::Tank)) == Sound::Steel && SoundOf(Met(Happened::ShellLanded, Surface::Loose)) == Sound::Steel, "a shell on a machine or a loose piece rings");
	Expect(SoundOf(Met(Happened::ShellLanded, Surface::Ground)) == Sound::Concrete && SoundOf(Met(Happened::ShellLanded, Surface::Structure)) == Sound::Concrete, "on the ground or a pillar it does not");
	bool bSilent = true;
	for (const Happened Is : { Happened::CubesBroken, Happened::TurretOff, Happened::TankCoreGone, Happened::TurretLanded, Happened::TurretCollected, Happened::Restarted })
	{
		bSilent &= SoundOf(Met(Is, Surface::Ground)) == Sound::None;
	}
	Expect(bSilent, "what has no sound chosen yet stays silent");
}

void TestTheDust()
{
	const Puff Shell = PuffOf(Met(Happened::ShellLanded, Surface::Ground));
	const Puff Fall = PuffOf(Met(Happened::TurretLanded, Surface::Ground));
	const Puff OnHull = PuffOf(Met(Happened::TurretLanded, Surface::Tank));
	Expect(Shell.Grains == 45 && Shell.Seconds == 0.7, "a shell raises dust from the ground for 0.7 s");
	Expect(Fall.Grains == 130 && Fall.Seconds == 1.1 && Fall.Wide > Fall.High, "the turret raises a low ring for 1.1 s");
	Expect(OnHull.Grains > 0 && OnHull.Grain < Fall.Grain && OnHull.High < Fall.High, "on the hull it is thinner");
	const Puff Off = PuffOf({ .Is = Happened::TurretOff });
	Expect(Off.Grains == 110 && Off.Seconds == 0.9 && Off.Wide == 1.2 && Off.High == 1.4 && Off.Grain == 0.22, "the turret coming off raises teo's dust");
	Expect(PuffOf(Met(Happened::ShellLanded, Surface::Tank)).Grains == 0 && PuffOf({ .Is = Happened::ShotFired }).Grains == 0, "nothing else raises dust");
	for (const Puff& Cloud : { Shell, Fall, OnHull, Off })
	{
		bool bInside = Cloud.Grains > 0;
		bool bSeen = Cloud.Grains > 0;
		bool bGone = Cloud.Grains > 0;
		for (int Index = 0; Index < Cloud.Grains; ++Index)
		{
			for (double Now = 0.0; Now <= Cloud.Seconds; Now += Cloud.Seconds / 20.0)
			{
				const Speck One = GrainAt(Cloud, Index, Now);
				bInside &= std::hypot(One.At.X, One.At.Z) <= Cloud.From + Cloud.Wide + 1e-9 && std::hypot(One.At.X, One.At.Z) >= Cloud.From - 1e-9 && One.At.Y >= 0.0 && One.At.Y <= Cloud.High + 1e-9 && One.Size >= 0.0 && One.Size <= Cloud.Grain + 1e-9;
			}
			bSeen &= GrainAt(Cloud, Index, Cloud.Seconds / 2.0).Size > 0.0;
			bGone &= GrainAt(Cloud, Index, Cloud.Seconds).Size < 1e-9 && GrainAt(Cloud, Index, Cloud.Seconds * 2.0).Size == 0.0;
		}
		Expect(bInside && bSeen && bGone, "a cloud of " + std::to_string(Cloud.Grains) + " grains opens within its size and goes");
		// Grains close to each other at one height draw a line: the first pictures showed three, like shelves.
		const auto Height = [&](int Index) { return GrainAt(Cloud, Index, Cloud.Seconds / 2.0).At.Y / Cloud.High; };
		bool bScattered = Cloud.Grains > 0;
		for (int Apart = 1; Apart <= 6; ++Apart)
		{
			int Level = 0;
			for (int Index = 0; Index + Apart < Cloud.Grains; ++Index)
			{
				Level += std::abs(Height(Index + Apart) - Height(Index)) < 0.05 ? 1 : 0;
			}
			bScattered &= Level * 4 < Cloud.Grains;
		}
		Expect(bScattered, "and its " + std::to_string(Cloud.Grains) + " grains do not line up");
	}
}

/** What starts under the turret is hidden by it: the first pictures of the scene showed none of it. */
void TestTheTurretHidesNothing()
{
	const Robot Tank(Data::Tank);
	double Edge = 0.0;
	double Top = -1e9;
	Vec Middle;
	int Cubes = 0;
	for (const PartPtr& One : Tank.GetParts())
	{
		for (const Cube& Each : One->Cubes)
		{
			const Vec At = CellCentre(Each.At);
			if (One->Type.Id == "turret")
			{
				Edge = std::max(Edge, std::abs(At.X) + Data::CellSize / 2.0);
			}
			if (One->Type.Id == "turret_ring")
			{
				Top = std::max(Top, At.Y + Data::CellSize / 2.0);
				Middle = { Middle.X + At.X, 0.0, Middle.Z + At.Z };
				++Cubes;
			}
		}
	}
	const Vec Ring = RingTop();
	Expect(Cubes > 0 && std::abs(Ring.X - Middle.X / Cubes) < 1e-9 && std::abs(Ring.Z - Middle.Z / Cubes) < 1e-9 && std::abs(Ring.Y - Top) < 1e-9, "it comes off at the top of the tank's ring");
	for (const Event& One : { Event{ .Is = Happened::TurretOff }, Met(Happened::TurretLanded, Surface::Ground), Met(Happened::TurretLanded, Surface::Tank) })
	{
		const Puff Cloud = PuffOf(One);
		Expect(Edge > 1.0 && Cloud.From >= Edge, "its dust rises round the turret and not under it");
	}
	bool bOutside = true;
	for (const Chip& One : ChipsAt(0.05))
	{
		bOutside &= std::hypot(One.At.X, One.At.Z) >= Edge;
	}
	Expect(bOutside, "and so do the sparks and the steel");
}

void TestTheChips()
{
	const auto Count = [](double Seconds, bool bSpark) { const std::vector<Chip> All = ChipsAt(Seconds); return std::count_if(All.begin(), All.end(), [&](const Chip& One) { return One.bSpark == bSpark; }); };
	Expect(Count(0.1, true) == 10 && Count(0.1, false) == 8, "ten sparks and eight bits of steel fly off the ring");
	Expect(Count(0.34, true) == 10 && Count(0.35, true) == 0 && Count(0.69, false) == 8 && ChipsAt(0.7).empty(), "the sparks are gone after 0.35 s and the steel after 0.7");
	// From the turret's edge.
	const auto Far = [](const Vec& At) { return std::hypot(At.X, At.Z) - TurretEdge; };
	bool bSparks = true;
	bool bSteel = true;
	double Top = 0.0;
	for (double Now = 0.0; Now < SteelSeconds; Now += 0.01)
	{
		const std::vector<Chip> All = ChipsAt(Now);
		for (const Chip& One : All)
		{
			if (One.bSpark)
			{
				bSparks &= Far(One.At) <= 2.5 && One.Size.X == 0.6 && (Now == 0.0 || std::abs(One.At.X * One.Along.Z - One.At.Z * One.Along.X) < 1e-9);
				bSparks &= Now < 0.335 || Far(One.At) >= 1.4;
			}
			else
			{
				bSteel &= Far(One.At) <= 1.0 && One.At.Y >= 0.0 && One.At.Y <= 1.4 && One.Size.X <= 0.27 && One.Size.X > 0.0;
				Top = std::max(Top, One.At.Y);
			}
		}
	}
	Expect(bSparks, "a spark flies straight where it points, 1.5 to 2.5 m");
	Expect(bSteel && Top > 1.0, "the steel goes up within 1.4 m and out within a metre, far smaller than a cube");
	const std::vector<Chip> Early = ChipsAt(0.1);
	const std::vector<Chip> Late = ChipsAt(0.65);
	Expect(!Early.empty() && !Late.empty() && Late.back().Size.X < Early.back().Size.X / 2.0 && Late.back().At.Y < Top / 2.0, "it falls back and shrinks away in the air");
	bool bAlike = false;
	for (std::size_t One = 10; One < Early.size(); ++One)
	{
		for (std::size_t Two = One + 1; Two < Early.size(); ++Two)
		{
			bAlike |= Early[One].Size.X == Early[Two].Size.X || Early[One].Roll == Early[Two].Roll;
		}
	}
	Expect(Early.size() == 18 && !bAlike, "and no two bits are alike");
}

/** How often it lands, falling freely from this height after being thrown up at 2 m/s, then bouncing once. */
int Lands(double Height, double Frame)
{
	Landing Fall;
	int Times = 0;
	double Speed = 2.0;
	bool bBounced = false;
	for (double Now = 0.0; Now < 4.0; Now += Frame)
	{
		Times += Fall.Step(Speed) ? 1 : 0;
		Height += Speed * Frame;
		Speed -= 9.81 * Frame;
		if (Height <= 0.0)
		{
			Height = 0.0;
			Speed = bBounced ? 0.0 : -Speed * 0.3;
			bBounced = true;
		}
	}
	return Times;
}

void TestTheLanding()
{
	bool bOnce = true;
	for (const double Frame : { 1.0 / 30.0, 1.0 / 60.0, 1.0 / 240.0 })
	{
		bOnce &= Lands(2.0, Frame) == 1 && Lands(0.0, Frame) == 1;
	}
	Expect(bOnce, "a piece lands once, from high or from where it stood, at 30, 60 and 240 frames a second");
	Landing Still;
	Landing Slow;
	bool bNever = true;
	for (int Frame = 0; Frame < 600; ++Frame)
	{
		bNever &= !Still.Step(0.0) && !Slow.Step(Frame % 60 < 30 ? -0.4 : 0.0);
	}
	Expect(bNever, "one that lies still or only settles does not land");
}

bool Is(const std::string& Part, const std::string& Material, int Hex)
{
	Rgb Out;
	return ColourOf(Part, Material, Out) && std::lround(Out.R * 255.0) == (Hex >> 16) && std::lround(Out.G * 255.0) == ((Hex >> 8) & 255) && std::lround(Out.B * 255.0) == (Hex & 255);
}

void TestTheColours()
{
	Expect(Is("vehicle_chassis", "paint", 0xa8abad) && Is("wheel", "paint", 0xa8abad) && Is("vehicle_gun", "accent", 0xc6c9ca), "the player's vehicle is grey");
	Expect(Is("hull", "paint", 0xcf9432) && Is("track", "steel", 0x554f4b) && Is("turret_ring", "accent", 0x7d8a86), "the tank is ochre, without orange");
	Expect(Is("turret", "paint", 0xa8402b), "its turret is red");
	Expect(Is("heavy_cannon", "paint", 0xcf9432) && Is("heavy_cannon", "panel", 0xa8402b), "its cannon is ochre and red, on the player's vehicle too");
	Expect(Is("hull", "cut", 0x29211c) && Is("vehicle_ram", "cut", 0x29211c) && Is("wheel", "rubber", 0x171717), "an opened cube is the same on both");
	Rgb Out;
	Expect(!ColourOf("hull", "gold", Out) && !ColourOf("hull", "lamp", Out), "a material without a colour there keeps its own");
	// Every material of the model files, as read in them on 2027-01-02.
	bool bAll = true;
	for (const PartType& Type : Data::Types)
	{
		for (const char* Material : { "paint", "panel", "steel", "accent", "track", "rubber", "glass", "cut" })
		{
			bAll &= ColourOf(Type.Id, Material, Out);
		}
	}
	Expect(bAll, "no part of the two machines is left without");
}

std::vector<std::uint8_t> File(int Format, int Channels, int Rate, int Bits, const std::vector<std::uint8_t>& Data, bool bMore)
{
	std::vector<std::uint8_t> All;
	const auto Text = [&](const std::string& Word) { All.insert(All.end(), Word.begin(), Word.end()); };
	const auto Number = [&](int Value, int Bytes) { for (int At = 0; At < Bytes; ++At) { All.push_back(static_cast<std::uint8_t>(Value >> (8 * At))); } };
	Text("RIFF"); Number(0, 4); Text("WAVE");
	if (bMore)
	{
		// An odd one: the next starts at an even place.
		Text("LIST"); Number(3, 4); Text("abc"); Number(0, 1);
	}
	Text("fmt "); Number(16, 4); Number(Format, 2); Number(Channels, 2); Number(Rate, 4); Number(Rate * Channels * Bits / 8, 4); Number(Channels * Bits / 8, 2); Number(Bits, 2);
	Text("data"); Number(static_cast<int>(Data.size()), 4);
	All.insert(All.end(), Data.begin(), Data.end());
	return All;
}

void TestTheFiles()
{
	const std::vector<std::uint8_t> Data{ 1, 0, 2, 0, 3, 0, 4, 0 };
	for (const bool bMore : { false, true })
	{
		Wave Read;
		Expect(ReadWave(File(1, 1, 48000, 16, Data, bMore), Read) && Read.Rate == 48000 && Read.Channels == 1 && Read.Samples == Data, std::string("a plain .wav is read") + (bMore ? ", with another part before" : ""));
		Expect(std::abs(Read.Seconds() - 4.0 / 48000.0) < 1e-12, "and how long it is");
	}
	const auto Refused = [](const std::vector<std::uint8_t>& Bytes) { Wave Read; return !ReadWave(Bytes, Read) && Read.Samples.empty(); };
	std::vector<std::uint8_t> Cut = File(1, 1, 48000, 16, Data, false);
	Cut.resize(Cut.size() - 2);
	Expect(Refused(Cut), "one that ends too soon is refused");
	bool bAll = true;
	for (std::size_t Size = 0; Size < Cut.size(); ++Size)
	{
		bAll &= Refused({ Cut.begin(), Cut.begin() + static_cast<std::ptrdiff_t>(Size) });
	}
	Expect(bAll, "wherever it ends");
	Expect(Refused(File(3, 1, 48000, 16, Data, false)) && Refused(File(1, 1, 48000, 24, Data, false)) && Refused(File(1, 0, 48000, 16, Data, false)) && Refused(File(1, 1, 0, 16, Data, false)) && Refused(File(1, 1, 48000, 16, {}, false)), "and so is one of another kind, or empty");
}
}

int main()
{
	TestTheSounds();
	TestTheDust();
	TestTheTurretHidesNothing();
	TestTheChips();
	TestTheLanding();
	TestTheColours();
	TestTheFiles();
	std::cout << "show: " << (Failures == 0 ? "all passed" : std::to_string(Failures) + " failed") << "\n";
	return Failures == 0 ? 0 : 1;
}
