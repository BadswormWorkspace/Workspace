#include "Show.h"

#include "GameData.h"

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

constexpr int Sparks = 10;
constexpr int Steel = 8;

struct Colour
{
	const char* Material;
	int Players;
	/** None in its files: -1. */
	int Tanks;
};
constexpr Colour Colours[] = {
	{ "paint", 0xa8abad, 0xcf9432 },
	{ "panel", 0x777a7c, 0xa8402b },
	{ "steel", 0x4a4d50, 0x554f4b },
	{ "accent", 0xc6c9ca, 0x7d8a86 },
	{ "marking", 0x8f9294, -1 },
	{ "lamp", 0xf2f4f5, -1 },
	{ "track", 0x2b2b2e, 0x2b2b2e },
	{ "rubber", 0x171717, 0x171717 },
	{ "glass", 0x193845, 0x193845 },
	{ "cut", 0x29211c, 0x29211c },
};
constexpr int TurretPaint = 0xa8402b;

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

Vec RingTop()
{
	const Robot Tank(Data::Tank);
	Vec Sum;
	double Top = -1e9;
	int Cubes = 0;
	for (const PartPtr& One : Tank.GetParts())
	{
		if (One->Type.Id != "turret_ring")
		{
			continue;
		}
		for (const Cube& Each : One->Cubes)
		{
			const Vec At = CellCentre(Each.At);
			Sum = { Sum.X + At.X, 0.0, Sum.Z + At.Z };
			Top = std::max(Top, At.Y + Data::CellSize / 2.0);
			++Cubes;
		}
	}
	return Cubes > 0 ? Vec{ Sum.X / Cubes, Top, Sum.Z / Cubes } : Vec{};
}

Puff PuffOf(const FirstScene::Event& One)
{
	if (One.Is == Happened::ShellLanded && One.On == Surface::Ground)
	{
		return { .Seconds = 0.7, .Wide = 1.0, .High = 1.6, .Grain = 0.22, .Grains = 45 };
	}
	if (One.Is == Happened::TurretOff)
	{
		return { .Seconds = 0.9, .From = TurretEdge, .Wide = 1.2, .High = 1.4, .Grain = 0.22, .Grains = 110 };
	}
	if (One.Is == Happened::TurretLanded)
	{
		return One.On == Surface::Ground ? Puff{ .Seconds = 1.1, .From = TurretEdge, .Wide = 2.0, .High = 1.0, .Grain = 0.26, .Grains = 130 } : Puff{ .Seconds = 0.9, .From = TurretEdge, .Wide = 1.0, .High = 0.8, .Grain = 0.18, .Grains = 80 };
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
	// Of its own, and far from a third or a quarter: or grains side by side line up in rows.
	const double Height = std::fmod((Index + 1) * (std::numbers::sqrt2 - 1.0), 1.0);
	const double Turn = 2.0 * std::numbers::pi * Index / Cloud.Grains;
	const double Out = Cloud.From + Cloud.Wide * (0.5 + 0.5 * Own) * Opened;
	return { { Out * std::cos(Turn), Cloud.High * Height * Opened, Out * std::sin(Turn) }, Cloud.Grain * (0.6 + 0.4 * Own) * std::sin(std::numbers::pi * std::sqrt(Share)) };
}

std::vector<Chip> ChipsAt(double Seconds)
{
	std::vector<Chip> All;
	// Each goes its own way, and the same every time.
	const auto Own = [](int Index, double Step) { return std::fmod((Index + 1) * Step, 1.0); };
	for (int Index = 0; Index < Sparks && Seconds < SparkSeconds; ++Index)
	{
		const double Turn = 2.0 * std::numbers::pi * (Index + 0.5 * Own(Index, 0.618034)) / Sparks;
		const Vec Along{ std::cos(Turn), 0.0, std::sin(Turn) };
		const double Out = TurretEdge + (1.5 + Own(Index, 0.754878)) * Seconds / SparkSeconds;
		All.push_back({ .bSpark = true, .At = { Along.X * Out, 0.0, Along.Z * Out }, .Along = Along, .Size = { 0.6, 0.1, 0.1 } });
	}
	for (int Index = 0; Index < Steel && Seconds < SteelSeconds; ++Index)
	{
		const double Share = Seconds / SteelSeconds;
		const double Turn = 2.0 * std::numbers::pi * (Index + 0.6 * Own(Index, 0.754878)) / Steel;
		const double Out = TurretEdge + (0.6 + 0.4 * Own(Index, 0.618034)) * Share;
		const double Up = (1.0 + 0.4 * Own(Index, 0.569840)) * 4.0 * Share * (1.0 - Share);
		const double Size = (0.8 + 0.4 * Own(Index, 0.618034)) * (1.0 - Share * Share);
		// It tumbles as it goes.
		const double Spin = 2.0 * std::numbers::pi * (Own(Index, 0.569840) + Share);
		All.push_back({ .At = { std::cos(Turn) * Out, Up, std::sin(Turn) * Out }, .Along = { std::cos(Spin), std::sin(Spin) * 0.5, std::sin(Spin) }, .Roll = Spin, .Size = { 0.22 * Size, 0.16 * Size, 0.1 * Size } });
	}
	return All;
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

bool ColourOf(const std::string& PartId, const std::string& Material, Rgb& Out)
{
	const bool bPlayers = PartId.starts_with("vehicle_") || PartId == "wheel";
	const auto Found = std::find_if(std::begin(Colours), std::end(Colours), [&](const Colour& One) { return Material == One.Material; });
	if (Found == std::end(Colours) || (bPlayers ? Found->Players : Found->Tanks) < 0)
	{
		return false;
	}
	const int Hex = PartId == "turret" && Material == "paint" ? TurretPaint : bPlayers ? Found->Players : Found->Tanks;
	Out = { (Hex >> 16) / 255.0, ((Hex >> 8) & 255) / 255.0, (Hex & 255) / 255.0 };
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
