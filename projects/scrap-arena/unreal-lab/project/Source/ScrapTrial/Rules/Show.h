// What the first scene shows and plays for each of its events (issue #545): teo's list for the
// demo, all provisional. Nothing here changes the scene. Sounds are read from plain .wav files,
// which are never in Git.
#pragma once

#include "FirstScene.h"

#include <cstdint>

namespace Scrap::Show
{
enum class Sound { None, Shot, Steel, Concrete };
/** Silent for what teo has not chosen yet. */
Sound SoundOf(const FirstScene::Event& One);
/** As loud as the file is times this: 0, -6 and -12 dB. */
constexpr double ShotGain = 1.0;
constexpr double ImpactGain = 0.501;
constexpr double EngineGain = 0.251;
constexpr double EngineFadeSeconds = 0.3;

constexpr double FlashSeconds = 0.08;

/** A cloud of small grains that opens, settles and goes. */
struct Puff
{
	double Seconds = 0.0;
	/** How far from its middle it rises: not at all, or round something that would hide it. */
	double From = 0.0;
	/** How far its grains go from there, across the ground and up, and how big the largest gets, in metres. */
	double Wide = 0.0;
	double High = 0.0;
	double Grain = 0.0;
	int Grains = 0;
};
/** Half as wide as the tank's turret, in metres: what starts nearer is hidden under it. */
constexpr double TurretEdge = 1.5;
/** The middle of the ring's top, where the turret comes off, from the tank's own place. */
Vec RingTop();
/** Without grains for an event that raises no dust. */
Puff PuffOf(const FirstScene::Event& One);
struct Speck
{
	Vec At;
	double Size = 0.0;
};
/** Where one grain is, from the middle of its cloud, this long after it rose. Its size is 0 once the cloud is gone. */
Speck GrainAt(const Puff& Cloud, int Index, double Seconds);

/** What flies from the ring as the turret comes off, besides its dust: a spark or a bit of steel. Only to be seen. */
struct Chip
{
	bool bSpark = false;
	/** From the middle of the ring, in metres. */
	Vec At;
	/** Where its long side points, and how far it is rolled about it, in radians. */
	Vec Along;
	double Roll = 0.0;
	/** Along, across and through, in metres. */
	Vec Size;
};
constexpr double SparkSeconds = 0.35;
constexpr double SteelSeconds = 0.7;
/** All that is still to be seen this long after, the same every time. */
std::vector<Chip> ChipsAt(double Seconds);

/**
 * Notices when a loose piece that fell is stopped. It rests on its machine as it comes off, and is
 * thrown a little up: that first touch is not a landing.
 */
class Landing
{
public:
	/** One frame, with how fast it goes up in metres a second. True once, as the fall ends. */
	bool Step(double Upwards);

private:
	double Fastest = 0.0;
	bool bDown = false;
};

/**
 * mira's colour for one material of a model file (docs/scrap-arena/unreal-first-scene-materials.md),
 * as a picture's. The kind of part decides too: the tank's turret is red, and a part of the tank
 * keeps its colours on the player's vehicle. False for a material that page does not name.
 */
bool ColourOf(const std::string& PartId, const std::string& Material, Rgb& Out);

/** One .wav: 16 bits, not compressed. */
struct Wave
{
	int Rate = 0;
	int Channels = 0;
	std::vector<std::uint8_t> Samples;

	double Seconds() const;
};
/** False, and Out stays empty, for anything else. */
bool ReadWave(const std::vector<std::uint8_t>& File, Wave& Out);
}
