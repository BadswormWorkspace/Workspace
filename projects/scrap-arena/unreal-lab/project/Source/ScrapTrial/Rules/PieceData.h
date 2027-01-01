// Written by tools/export-pieces.mjs from the Scrap Arena game at 285d703
// and from kit-cubes.json. Do not edit: run the script again.
#pragma once

#include "Pieces.h"

namespace Scrap::Data
{
// Lengths in metres, times in seconds, speeds in metres a second.
constexpr double Epsilon = 0.01;
constexpr double Tie = 0.0001;
constexpr double Joint = 0.05;
constexpr double CrackMinSide = 3.0;
constexpr double MaxCracks = 3.0;
constexpr double CrumbleCubes = 2.0;
constexpr double BreaksPerStep = 1.0;
constexpr double MaxBrokenFalling = 300.0;
constexpr double CrushPerMassSpeed = 0.1;
constexpr double MinCrushSpeed = 2.0;
constexpr double MaxCrush = 300.0;
constexpr double StrikeCooldown = 0.5;
constexpr double RestSpeed = 0.2;
constexpr double RestSeconds = 0.5;
constexpr double MaxFallSeconds = 10.0;
constexpr double MaxFreezeSpeed = 0.5;
constexpr double RestProbe = 0.05;
constexpr double SmallDebris = 1.0;
constexpr double LandingMinSpeed = 5.0;
constexpr double LandingWindow = 0.1;
constexpr double LandingPerMassSpeed = 0.25;
constexpr double MaxRebound = 0.3;
constexpr double ShieldShare = 0.5;
constexpr double BrickShare = 0.9;
constexpr double Touch = 0.001;
constexpr double FragmentSpeed = 3.0;
constexpr double MaxAlive = 160.0;

/** Its letter in a piece's cubes, the health of a cube, and how much harder a blast or a landing strikes it. */
inline const std::vector<Material> Materials = {
	{ 'g', 1.0, 1.0 },
	{ 'w', 10.0, 1.0 },
	{ 'b', 15.0, 2.0 },
	{ 'm', 16.0, 1.0 },
	{ 'c', 25.0, 1.0 },
	{ 's', 40.0, 1.0 },
	{ 'a', 20.0, 1.0 },
};

// The cubes of a piece: a letter for each cell, along x, then z, then y. '.' is none.
inline const std::vector<PieceType> Pieces = {
	{ .Id = "brick_wall", .Grid = { 8, 9, 1 }, .Density = 8.0, .Cubes =
		"cccccccc"
		"bbbbbbbb"
		"bbbbbbbb"
		"bbbbbbbb"
		"bbbbbbbb"
		"bbbbbbbb"
		"bbbbbbbb"
		"bbbbbbbb"
		"cccccccc" },
	{ .Id = "concrete_pillar", .Grid = { 2, 9, 2 }, .Density = 8.0, .Cubes =
		"cccc"
		"cccc"
		"cccc"
		"cccc"
		"cccc"
		"cccc"
		"cccc"
		"cccc"
		"cccc" },
	{ .Id = "concrete_wall", .Grid = { 8, 9, 1 }, .Density = 8.0, .Cubes =
		"cccccccc"
		"cccccccc"
		"cccccccc"
		"cccccccc"
		"cccccccc"
		"cccccccc"
		"cccccccc"
		"cccccccc"
		"cccccccc" },
	{ .Id = "corrugated_roof", .Grid = { 20, 1, 10 }, .Density = 2.0, .Cubes =
		"mmmmmmmmmmmmmmmmmmmmmmmmmmmmmmmmmmmmmmmmmmmmmmmmmmmmmmmmmmmmmmmmmmmmmmmmmmmmmmmmmmmmmmmmmmmmmmmmmmmmmmmmmmmmmmmmmmmmmmmmmmmmmmmmmmmmmmmmmmmmmmmmmmmmmmmmmmmmmmmmmmmmmmmmmmmmmmmmmmmmmmmmmmmmmmmmmmmmmmmm" },
	{ .Id = "floor_slab", .Grid = { 20, 1, 20 }, .Density = 8.0, .Cubes =
		"cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc" },
	{ .Id = "steel_beam", .Grid = { 1, 1, 20 }, .Density = 6.0, .Cubes =
		"ssssssssssssssssssss" },
	{ .Id = "window_wall", .Grid = { 8, 9, 1 }, .Density = 8.0, .Cubes =
		"cccccccc"
		"bbbbbbbb"
		"bbbbbbbb"
		"bbbbbbbb"
		"bbggggbb"
		"bbggggbb"
		"bbggggbb"
		"bbbbbbbb"
		"cccccccc" },
};
}
