// Written by tools/export-rules.mjs from the Scrap Arena game at 285d703
// and from scenarios.json. Do not edit: run the script again.
#pragma once

#include "Types.h"

namespace Scrap::Data
{
constexpr const char* GameCommit = "285d703";
constexpr int Hertz = 60;

// Angles in radians, lengths in metres, times in seconds.
constexpr double MaxSteer = 0.5934119456780721;
constexpr double MinSteer = 0.15707963267948966;
constexpr double SteerRate = 2.0943951023931953;
constexpr double ReverseShare = 0.4;
constexpr double Brake = 22.0;
constexpr double Drag = 2.5;
constexpr double Grip = 6.0;
constexpr double MinWheelbase = 1.0;
constexpr double TracksShare = 0.5;
constexpr double WheelsShare = 0.25;
constexpr double Middle = 0.25;
constexpr double CellSize = 0.5;

inline const std::vector<PartType> Types = {
	{ .Id = "wheel", .Name = "Wheel", .Is = Kind::Locomotion,
	  .Cubes = { { 0, 0, 1 }, { 0, 1, 0 }, { 0, 1, 1 }, { 0, 1, 2 }, { 0, 2, 1 } },
	  .CubeHealth = 30.0, .CubeMass = 0.875, .Color = { 0.09, 0.09, 0.09 },
	  .BlockedFaces = {},
	  .WorkingFrom = 0.6, .StoppedFrom = 0.25,
	  .Thrust = 90.0, .Drives = Handling::Car, .TopSpeed = 14.0, .Acceleration = 7.0,
	  .WheelRadius = 0.75, .SectionAxes = { 0, 1, 1 } },
	{ .Id = "vehicle_chassis", .Name = "Vehicle chassis", .Is = Kind::Structure,
	  .Cubes = { { 0, 0, 0 }, { 0, 0, 4 }, { 0, 0, 5 }, { 0, 0, 6 }, { 0, 0, 7 }, { 0, 0, 11 }, { 0, 1, 0 }, { 0, 1, 4 }, { 0, 1, 5 }, { 0, 1, 6 }, { 0, 1, 7 }, { 0, 1, 11 }, { 0, 2, 0 }, { 0, 2, 1 }, { 0, 2, 2 }, { 0, 2, 3 }, { 0, 2, 8 }, { 0, 2, 9 }, { 0, 2, 10 }, { 0, 2, 11 }, { 0, 3, 8 }, { 0, 3, 9 }, { 0, 3, 10 }, { 0, 3, 11 }, { 1, 0, 0 }, { 1, 0, 4 }, { 1, 0, 5 }, { 1, 0, 6 }, { 1, 0, 7 }, { 1, 0, 11 }, { 1, 1, 0 }, { 1, 1, 4 }, { 1, 1, 5 }, { 1, 1, 6 }, { 1, 1, 7 }, { 1, 1, 11 }, { 1, 2, 0 }, { 1, 2, 1 }, { 1, 2, 2 }, { 1, 2, 3 }, { 1, 2, 8 }, { 1, 2, 9 }, { 1, 2, 10 }, { 1, 2, 11 }, { 1, 3, 8 }, { 1, 3, 9 }, { 1, 3, 10 }, { 1, 3, 11 }, { 2, 0, 0 }, { 2, 0, 1 }, { 2, 0, 2 }, { 2, 0, 3 }, { 2, 0, 4 }, { 2, 0, 7 }, { 2, 0, 8 }, { 2, 0, 9 }, { 2, 0, 10 }, { 2, 0, 11 }, { 2, 1, 0 }, { 2, 1, 1 }, { 2, 1, 2 }, { 2, 1, 3 }, { 2, 1, 4 }, { 2, 1, 7 }, { 2, 1, 8 }, { 2, 1, 9 }, { 2, 1, 10 }, { 2, 1, 11 }, { 2, 2, 0 }, { 2, 2, 1 }, { 2, 2, 2 }, { 2, 2, 3 }, { 2, 2, 8 }, { 2, 2, 9 }, { 2, 2, 10 }, { 2, 2, 11 }, { 2, 3, 8 }, { 2, 3, 9 }, { 2, 3, 10 }, { 2, 3, 11 }, { 3, 0, 0 }, { 3, 0, 1 }, { 3, 0, 2 }, { 3, 0, 3 }, { 3, 0, 4 }, { 3, 0, 7 }, { 3, 0, 8 }, { 3, 0, 9 }, { 3, 0, 10 }, { 3, 0, 11 }, { 3, 1, 0 }, { 3, 1, 1 }, { 3, 1, 2 }, { 3, 1, 3 }, { 3, 1, 4 }, { 3, 1, 7 }, { 3, 1, 8 }, { 3, 1, 9 }, { 3, 1, 10 }, { 3, 1, 11 }, { 3, 2, 0 }, { 3, 2, 1 }, { 3, 2, 2 }, { 3, 2, 3 }, { 3, 2, 8 }, { 3, 2, 9 }, { 3, 2, 10 }, { 3, 2, 11 }, { 3, 3, 8 }, { 3, 3, 9 }, { 3, 3, 10 }, { 3, 3, 11 }, { 4, 0, 0 }, { 4, 0, 4 }, { 4, 0, 5 }, { 4, 0, 6 }, { 4, 0, 7 }, { 4, 0, 11 }, { 4, 1, 0 }, { 4, 1, 4 }, { 4, 1, 5 }, { 4, 1, 6 }, { 4, 1, 7 }, { 4, 1, 11 }, { 4, 2, 0 }, { 4, 2, 1 }, { 4, 2, 2 }, { 4, 2, 3 }, { 4, 2, 8 }, { 4, 2, 9 }, { 4, 2, 10 }, { 4, 2, 11 }, { 4, 3, 8 }, { 4, 3, 9 }, { 4, 3, 10 }, { 4, 3, 11 }, { 5, 0, 0 }, { 5, 0, 4 }, { 5, 0, 5 }, { 5, 0, 6 }, { 5, 0, 7 }, { 5, 0, 11 }, { 5, 1, 0 }, { 5, 1, 4 }, { 5, 1, 5 }, { 5, 1, 6 }, { 5, 1, 7 }, { 5, 1, 11 }, { 5, 2, 0 }, { 5, 2, 1 }, { 5, 2, 2 }, { 5, 2, 3 }, { 5, 2, 8 }, { 5, 2, 9 }, { 5, 2, 10 }, { 5, 2, 11 }, { 5, 3, 8 }, { 5, 3, 9 }, { 5, 3, 10 }, { 5, 3, 11 } },
	  .CubeHealth = 6.25, .CubeMass = 1.125, .Color = { 0.7, 0.71, 0.66 },
	  .BlockedFaces = {},
	  .WorkingFrom = 0.6, .StoppedFrom = 0.25,
	  .Thrust = 0.0, .Drives = Handling::Free, .TopSpeed = 9.0, .Acceleration = 40.0,
	  .WheelRadius = 0.0, .SectionAxes = { 0, 0, 0 } },
	{ .Id = "vehicle_ram", .Name = "Ram", .Is = Kind::Structure,
	  .Cubes = { { 0, 0, 0 }, { 0, 1, 0 }, { 1, 0, 0 }, { 1, 1, 0 }, { 2, 0, 0 }, { 2, 1, 0 }, { 3, 0, 0 }, { 3, 1, 0 }, { 4, 0, 0 }, { 4, 1, 0 }, { 5, 0, 0 }, { 5, 1, 0 } },
	  .CubeHealth = 8.75, .CubeMass = 1.75, .Color = { 0.3, 0.31, 0.33 },
	  .BlockedFaces = {},
	  .WorkingFrom = 0.6, .StoppedFrom = 0.3,
	  .Thrust = 0.0, .Drives = Handling::Free, .TopSpeed = 9.0, .Acceleration = 40.0,
	  .WheelRadius = 0.0, .SectionAxes = { 0, 0, 0 } },
	{ .Id = "vehicle_cabin", .Name = "Vehicle cabin", .Is = Kind::Structure,
	  .Cubes = { { 0, 0, 0 }, { 0, 0, 1 }, { 0, 0, 2 }, { 0, 0, 3 }, { 0, 1, 0 }, { 0, 1, 1 }, { 0, 1, 2 }, { 0, 1, 3 }, { 1, 0, 0 }, { 1, 0, 1 }, { 1, 0, 2 }, { 1, 0, 3 }, { 1, 1, 0 }, { 1, 1, 1 }, { 1, 1, 2 }, { 1, 1, 3 }, { 2, 0, 0 }, { 2, 0, 1 }, { 2, 0, 2 }, { 2, 0, 3 }, { 2, 1, 0 }, { 2, 1, 1 }, { 2, 1, 2 }, { 2, 1, 3 }, { 3, 0, 0 }, { 3, 0, 1 }, { 3, 0, 2 }, { 3, 0, 3 }, { 3, 1, 0 }, { 3, 1, 1 }, { 3, 1, 2 }, { 3, 1, 3 }, { 4, 0, 0 }, { 4, 0, 1 }, { 4, 0, 2 }, { 4, 0, 3 }, { 4, 1, 0 }, { 4, 1, 1 }, { 4, 1, 2 }, { 4, 1, 3 }, { 5, 0, 0 }, { 5, 0, 1 }, { 5, 0, 2 }, { 5, 0, 3 }, { 5, 1, 0 }, { 5, 1, 1 }, { 5, 1, 2 }, { 5, 1, 3 } },
	  .CubeHealth = 7.5, .CubeMass = 1.25, .Color = { 0.7, 0.71, 0.66 },
	  .BlockedFaces = {},
	  .WorkingFrom = 0.6, .StoppedFrom = 0.25,
	  .Thrust = 0.0, .Drives = Handling::Free, .TopSpeed = 9.0, .Acceleration = 40.0,
	  .WheelRadius = 0.0, .SectionAxes = { 0, 0, 0 } },
	{ .Id = "core", .Name = "Core", .Is = Kind::Core,
	  .Cubes = { { 0, 0, 0 }, { 1, 0, 0 }, { 0, 1, 0 }, { 1, 1, 0 }, { 0, 0, 1 }, { 1, 0, 1 }, { 0, 1, 1 }, { 1, 1, 1 } },
	  .CubeHealth = 10.0, .CubeMass = 1.25, .Color = { 0.95, 0.78, 0.2 },
	  .BlockedFaces = {},
	  .WorkingFrom = 0.6, .StoppedFrom = 0.25,
	  .Thrust = 0.0, .Drives = Handling::Free, .TopSpeed = 9.0, .Acceleration = 40.0,
	  .WheelRadius = 0.0, .SectionAxes = { 0, 0, 0 } },
	{ .Id = "vehicle_turret", .Name = "Roof turret", .Is = Kind::Joint,
	  .Cubes = { { 0, 0, 0 }, { 0, 0, 1 }, { 0, 0, 2 }, { 0, 0, 3 }, { 1, 0, 0 }, { 1, 0, 1 }, { 1, 0, 2 }, { 1, 0, 3 }, { 2, 0, 0 }, { 2, 0, 1 }, { 2, 0, 2 }, { 2, 0, 3 }, { 3, 0, 0 }, { 3, 0, 1 }, { 3, 0, 2 }, { 3, 0, 3 } },
	  .CubeHealth = 11.25, .CubeMass = 1.5, .Color = { 0.3, 0.3, 0.33 },
	  .BlockedFaces = {},
	  .WorkingFrom = 0.6, .StoppedFrom = 0.25,
	  .Thrust = 0.0, .Drives = Handling::Free, .TopSpeed = 9.0, .Acceleration = 40.0,
	  .WheelRadius = 0.0, .SectionAxes = { 0, 0, 0 } },
	{ .Id = "vehicle_gun", .Name = "Turret gun", .Is = Kind::Weapon,
	  .Cubes = { { 0, 0, 0 }, { 0, 0, 1 }, { 0, 0, 2 }, { 0, 0, 3 }, { 0, 0, 4 }, { 0, 0, 5 }, { 1, 0, 0 }, { 1, 0, 1 }, { 1, 0, 2 }, { 1, 0, 3 }, { 1, 0, 4 }, { 1, 0, 5 } },
	  .CubeHealth = 60.0, .CubeMass = 0.625, .Color = { 0.85, 0.3, 0.25 },
	  .BlockedFaces = { { 0, 0, -1 } },
	  .WorkingFrom = 0.6, .StoppedFrom = 0.25,
	  .Thrust = 0.0, .Drives = Handling::Free, .TopSpeed = 9.0, .Acceleration = 40.0,
	  .WheelRadius = 0.0, .SectionAxes = { 0, 0, 0 } },
	{ .Id = "heavy_cannon", .Name = "Heavy cannon", .Is = Kind::Weapon,
	  .Cubes = { { 0, 0, 0 }, { 0, 0, 1 }, { 0, 0, 2 }, { 0, 0, 3 }, { 0, 0, 4 }, { 0, 0, 5 }, { 1, 0, 0 }, { 1, 0, 1 }, { 1, 0, 2 }, { 1, 0, 3 }, { 1, 0, 4 }, { 1, 0, 5 } },
	  .CubeHealth = 60.0, .CubeMass = 10.0, .Color = { 0.72, 0.24, 0.2 },
	  .BlockedFaces = { { 0, 0, -1 } },
	  .WorkingFrom = 0.6, .StoppedFrom = 0.25,
	  .Thrust = 0.0, .Drives = Handling::Free, .TopSpeed = 9.0, .Acceleration = 40.0,
	  .WheelRadius = 0.0, .SectionAxes = { 0, 0, 0 } },
};

inline const std::vector<Placement> Vehicle = {
	{ .Type = "wheel", .At = { -3, 0, -5 }, .Facing = { 0, 0, -1 }, .bMounted = false, .Mount = { 0, 0, 0 } },
	{ .Type = "wheel", .At = { -3, 0, 2 }, .Facing = { 0, 0, -1 }, .bMounted = false, .Mount = { 0, 0, 0 } },
	{ .Type = "wheel", .At = { 2, 0, -3 }, .Facing = { 0, 0, 1 }, .bMounted = false, .Mount = { 0, 0, 0 } },
	{ .Type = "wheel", .At = { 2, 0, 4 }, .Facing = { 0, 0, 1 }, .bMounted = false, .Mount = { 0, 0, 0 } },
	{ .Type = "vehicle_chassis", .At = { -3, 1, -6 }, .Facing = { 0, 0, -1 }, .bMounted = false, .Mount = { 0, 0, 0 } },
	{ .Type = "vehicle_ram", .At = { -3, 1, -7 }, .Facing = { 0, 0, -1 }, .bMounted = false, .Mount = { 0, 0, 0 } },
	{ .Type = "vehicle_cabin", .At = { -3, 3, -2 }, .Facing = { 0, 0, -1 }, .bMounted = false, .Mount = { 0, 0, 0 } },
	{ .Type = "core", .At = { -1, 1, -1 }, .Facing = { 0, 0, -1 }, .bMounted = false, .Mount = { 0, 0, 0 } },
	{ .Type = "vehicle_turret", .At = { -2, 5, -2 }, .Facing = { 0, 0, -1 }, .bMounted = false, .Mount = { 0, 0, 0 } },
	{ .Type = "vehicle_gun", .At = { -1, 6, -5 }, .Facing = { 0, 0, -1 }, .bMounted = true, .Mount = { 0, 5, 0 } },
};

inline const std::vector<Scenario> Scenarios = {
	{ .Name = "whole", .bCannon = false, .Lose = "", .LoseAt = 0, .bWall = false,
	  .Phases = { { "settle", 60, 0.0, 0.0 }, { "go", 180, 1.0, 0.0 }, { "brake", 60, -1.0, 0.0 }, { "rest", 720, 0.0, 0.0 } } },
	{ .Name = "turn", .bCannon = false, .Lose = "", .LoseAt = 0, .bWall = false,
	  .Phases = { { "settle", 60, 0.0, 0.0 }, { "go", 180, 1.0, 0.0 }, { "left", 120, 1.0, 1.0 }, { "right", 120, 1.0, -1.0 } } },
	{ .Name = "lost-left", .bCannon = false, .Lose = "left", .LoseAt = 30, .bWall = false,
	  .Phases = { { "settle", 60, 0.0, 0.0 }, { "go", 120, 1.0, 0.0 }, { "rest", 840, 0.0, 0.0 }, { "back", 120, -1.0, 0.0 } } },
	{ .Name = "lost-right", .bCannon = false, .Lose = "right", .LoseAt = 30, .bWall = false,
	  .Phases = { { "settle", 60, 0.0, 0.0 }, { "go", 120, 1.0, 0.0 }, { "rest", 840, 0.0, 0.0 }, { "back", 120, -1.0, 0.0 } } },
	{ .Name = "lost-held", .bCannon = false, .Lose = "left", .LoseAt = 30, .bWall = false,
	  .Phases = { { "settle", 60, 0.0, 0.0 }, { "go", 120, 0.5, -1.0 } } },
	{ .Name = "lost-moving", .bCannon = false, .Lose = "left", .LoseAt = 240, .bWall = false,
	  .Phases = { { "settle", 60, 0.0, 0.0 }, { "go", 180, 1.0, 0.0 }, { "after", 120, 1.0, 0.0 } } },
	{ .Name = "lost-all", .bCannon = false, .Lose = "all", .LoseAt = 30, .bWall = false,
	  .Phases = { { "settle", 60, 0.0, 0.0 }, { "go", 120, 1.0, 1.0 }, { "rest", 600, 0.0, 0.0 } } },
	{ .Name = "cannon", .bCannon = true, .Lose = "", .LoseAt = 0, .bWall = false,
	  .Phases = { { "settle", 60, 0.0, 0.0 }, { "go", 240, 1.0, 0.0 }, { "brake", 60, -1.0, 0.0 } } },
	{ .Name = "wall", .bCannon = false, .Lose = "", .LoseAt = 0, .bWall = true,
	  .Phases = { { "settle", 60, 0.0, 0.0 }, { "go", 180, 1.0, 0.0 } } },
	{ .Name = "wall-turn", .bCannon = false, .Lose = "", .LoseAt = 0, .bWall = true,
	  .Phases = { { "settle", 60, 0.0, 0.0 }, { "go", 120, 1.0, 0.0 }, { "into", 180, 1.0, -1.0 } } },
	{ .Name = "wall-flat", .bCannon = false, .Lose = "", .LoseAt = 0, .bWall = true,
	  .Phases = { { "settle", 60, 0.0, 0.0 }, { "go", 75, 1.0, 0.0 }, { "into", 200, 1.0, -1.0 } } },
	{ .Name = "wall-away", .bCannon = false, .Lose = "", .LoseAt = 0, .bWall = true,
	  .Phases = { { "settle", 60, 0.0, 0.0 }, { "go", 75, 1.0, 0.0 }, { "into", 200, 1.0, 1.0 } } },
};
}
