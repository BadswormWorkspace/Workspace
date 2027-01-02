// The tests of what the first scene shows and plays (issue #545), without Unreal and without the
// sounds themselves:
//   run.ps1 -Stage first-scene-rules compiles and runs it. Exit code 0 only when all pass.
#include "Show.h"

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
	Expect(Shell.Grains > 0 && Shell.Seconds == 0.6, "a shell raises dust from the ground for 0.6 s");
	Expect(Fall.Grains > 0 && Fall.Seconds == 1.0 && Fall.Wide > Fall.High, "the turret raises a low ring for 1 s");
	Expect(OnHull.Grains > 0 && OnHull.Grain < Fall.Grain && OnHull.High < Fall.High, "on the hull it is thinner");
	Expect(PuffOf(Met(Happened::ShellLanded, Surface::Tank)).Grains == 0 && PuffOf({ .Is = Happened::ShotFired }).Grains == 0, "nothing else raises dust");
	for (const Puff& Cloud : { Shell, Fall, OnHull })
	{
		bool bInside = Cloud.Grains > 0;
		bool bSeen = Cloud.Grains > 0;
		bool bGone = Cloud.Grains > 0;
		for (int Index = 0; Index < Cloud.Grains; ++Index)
		{
			for (double Now = 0.0; Now <= Cloud.Seconds; Now += Cloud.Seconds / 20.0)
			{
				const Speck One = GrainAt(Cloud, Index, Now);
				bInside &= std::hypot(One.At.X, One.At.Z) <= Cloud.Wide + 1e-9 && One.At.Y >= 0.0 && One.At.Y <= Cloud.High + 1e-9 && One.Size >= 0.0 && One.Size <= Cloud.Grain + 1e-9;
			}
			bSeen &= GrainAt(Cloud, Index, Cloud.Seconds / 2.0).Size > 0.0;
			bGone &= GrainAt(Cloud, Index, Cloud.Seconds).Size < 1e-9 && GrainAt(Cloud, Index, Cloud.Seconds * 2.0).Size == 0.0;
		}
		Expect(bInside && bSeen && bGone, "a cloud of " + std::to_string(Cloud.Grains) + " grains opens within its size and goes");
	}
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
	TestTheFiles();
	std::cout << "show: " << (Failures == 0 ? "all passed" : std::to_string(Failures) + " failed") << "\n";
	return Failures == 0 ? 0 : 1;
}
