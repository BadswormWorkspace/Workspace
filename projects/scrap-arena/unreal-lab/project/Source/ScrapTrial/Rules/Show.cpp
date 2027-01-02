#include "Show.h"

#include <algorithm>
#include <cmath>
#include <cstring>
#include <numbers>

namespace Scrap::Show
{
using FirstScene::Happened;
using FirstScene::Surface;

namespace
{
// Slower than this a piece settles, it does not fall. In metres a second.
constexpr double FallingSpeed = 1.0;

std::uint32_t Number(const std::vector<std::uint8_t>& File, std::size_t At, int Bytes)
{
	std::uint32_t Value = 0;
	for (int Index = 0; Index < Bytes; ++Index)
	{
		Value |= static_cast<std::uint32_t>(File[At + Index]) << (8 * Index);
	}
	return Value;
}

bool Says(const std::vector<std::uint8_t>& File, std::size_t At, const char* Word)
{
	return std::memcmp(File.data() + At, Word, 4) == 0;
}
}

Sound SoundOf(const FirstScene::Event& One)
{
	if (One.Is == Happened::ShotFired)
	{
		return Sound::Shot;
	}
	if (One.Is != Happened::ShellLanded)
	{
		return Sound::None;
	}
	return One.On == Surface::Tank || One.On == Surface::Loose ? Sound::Steel : Sound::Concrete;
}

Puff PuffOf(const FirstScene::Event& One)
{
	if (One.Is == Happened::ShellLanded && One.On == Surface::Ground)
	{
		return { .Seconds = 0.6, .Wide = 0.9, .High = 1.4, .Grain = 0.35, .Grains = 12 };
	}
	if (One.Is == Happened::TurretLanded)
	{
		return One.On == Surface::Ground ? Puff{ .Seconds = 1.0, .Wide = 3.0, .High = 0.7, .Grain = 0.5, .Grains = 24 } : Puff{ .Seconds = 1.0, .Wide = 1.8, .High = 0.3, .Grain = 0.2, .Grains = 18 };
	}
	return {};
}

Speck GrainAt(const Puff& Cloud, int Index, double Seconds)
{
	if (Seconds < 0.0 || Seconds >= Cloud.Seconds)
	{
		return {};
	}
	const double Share = Seconds / Cloud.Seconds;
	// Fast at first, then it hangs there.
	const double Opened = 1.0 - (1.0 - Share) * (1.0 - Share);
	// Each a little different, and the same every time.
	const double Own = std::fmod(Index * 0.618034, 1.0);
	const double Turn = 2.0 * std::numbers::pi * Index / Cloud.Grains;
	const double Out = Cloud.Wide * (0.5 + 0.5 * Own) * Opened;
	return { { Out * std::cos(Turn), Cloud.High * std::fmod(Own * 7.0, 1.0) * Opened, Out * std::sin(Turn) }, Cloud.Grain * (0.6 + 0.4 * Own) * std::sin(std::numbers::pi * std::sqrt(Share)) };
}

bool Landing::Step(double Upwards)
{
	Fastest = std::max(Fastest, -Upwards);
	if (bDown || Fastest < FallingSpeed || -Upwards > Fastest / 2.0)
	{
		return false;
	}
	bDown = true;
	return true;
}

double Wave::Seconds() const
{
	return Rate > 0 && Channels > 0 ? static_cast<double>(Samples.size()) / (2.0 * Channels * Rate) : 0.0;
}

bool ReadWave(const std::vector<std::uint8_t>& File, Wave& Out)
{
	if (File.size() < 12 || !Says(File, 0, "RIFF") || !Says(File, 8, "WAVE"))
	{
		return false;
	}
	Wave Read;
	for (std::size_t At = 12; At + 8 <= File.size();)
	{
		const std::size_t Size = Number(File, At + 4, 4);
		const std::size_t Starts = At + 8;
		if (Size > File.size() - Starts)
		{
			return false;
		}
		if (Says(File, At, "fmt ") && Size >= 16)
		{
			if (Number(File, Starts, 2) != 1 || Number(File, Starts + 14, 2) != 16)
			{
				return false;
			}
			Read.Channels = static_cast<int>(Number(File, Starts + 2, 2));
			Read.Rate = static_cast<int>(Number(File, Starts + 4, 4));
		}
		else if (Says(File, At, "data"))
		{
			if (Read.Channels < 1 || Read.Rate < 1 || Size == 0)
			{
				return false;
			}
			Read.Samples.assign(File.begin() + static_cast<std::ptrdiff_t>(Starts), File.begin() + static_cast<std::ptrdiff_t>(Starts + Size));
			Out = std::move(Read);
			return true;
		}
		At = Starts + Size + Size % 2;
	}
	return false;
}
}
