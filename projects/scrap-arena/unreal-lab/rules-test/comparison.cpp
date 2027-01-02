// Compares the rules with the first game's own runs, played once by tools/reference.gd: the same
// drives, frame by frame, and the same shots, one by one. run.ps1 -Stage comparison compiles and runs it:
//   comparison-test.exe <folder of the reference>
// Prints a line for each check; exit code 0 only when all pass. The plain tests are in main.cpp.
#include "Driving.h"
#include "GameData.h"
#include "Robot.h"

#include <algorithm>
#include <cmath>
#include <fstream>
#include <iostream>
#include <sstream>

using namespace Scrap;

namespace
{
int Failures = 0;
constexpr double Tick = 1.0 / Data::Hertz;
constexpr double Degree = 3.14159265358979323846 / 180.0;

void Expect(bool bOk, const std::string& What)
{
	Failures += bOk ? 0 : 1;
	std::cout << (bOk ? "PASS  " : "FAIL  ") << What << "\n";
}

/** Plays a scenario on open ground and keeps to Godot's own run, frame by frame. */
void TestAgainstGodot(const Scenario& Play, const std::string& Folder)
{
	std::ifstream File(Folder + "/" + Play.Name + "/frames.csv");
	std::string Row;
	if (!std::getline(File, Row))
	{
		Expect(false, Play.Name + ": no reference, run the stage reference first");
		return;
	}
	Driving Vehicle(VehicleDesign(Play.bCannon));
	double X = 0.0;
	double Z = 0.0;
	double Off = 0.0;
	double Bent = 0.0;
	double StartX = 0.0;
	double StartZ = 0.0;
	int Frame = 0;
	bool bWhole = true;
	for (const Phase& Each : Play.Phases)
	{
		for (int Count = 0; Count < Each.Frames; ++Count, ++Frame)
		{
			if (!Play.Lose.empty() && Frame == Play.LoseAt)
			{
				Lost Out;
				Vehicle.Machine.LoseSide(Play.Lose == "left" ? -1 : Play.Lose == "right" ? 1 : 0, Out);
			}
			// After a slide Godot's rounding can leave it a forward speed of about 1e-39
			// m/s, and then the first step backwards brakes instead of speeding up: 4 mm
			// a frame from there on. The trial has no such rest, so it is given one here.
			if (Each.Name == "back" && Count == 0 && std::abs(Vehicle.Car.ForwardSpeed) < 1e-9)
			{
				Vehicle.Car.ForwardSpeed = 1e-39;
			}
			const Vec Velocity = Vehicle.Step(Each.Throttle, Each.Steer, Tick);
			X += Velocity.X * Tick;
			Z += Velocity.Z * Tick;
			double Wanted[4] = {};
			std::string Name;
			char Comma = 0;
			bWhole = bWhole && std::getline(File, Row);
			std::istringstream Fields(Row);
			Fields >> Wanted[0] >> Comma;
			std::getline(Fields, Name, ',');
			Fields >> Wanted[1] >> Comma >> Wanted[2] >> Comma >> Wanted[3];
			bWhole = bWhole && !Fields.fail() && static_cast<int>(Wanted[0]) == Frame && Name == Each.Name;
			if (Frame == 0)
			{
				StartX = Wanted[1];
				StartZ = Wanted[2];
			}
			Off = std::max(Off, std::hypot(X - Wanted[1] + StartX, Z - Wanted[2] + StartZ));
			Bent = std::max(Bent, std::abs(std::remainder(Vehicle.Yaw - Wanted[3], 360.0 * Degree)) / Degree);
		}
	}
	std::ostringstream Line;
	Line << Play.Name << ": at most " << Off << " m and " << Bent << " degrees from Godot's run, in " << Frame << " frames";
	Expect(bWhole && Off <= 0.05 && Bent <= 0.5, Line.str());
}

/** The same shots as the Godot game, one by one: the same cubes must be left. */
void TestShotsAgainstGodot(const Volley& Play, const std::string& Folder)
{
	std::ifstream File(Folder + "/shots-" + Play.Name + ".txt");
	if (!File)
	{
		Expect(false, "shots " + Play.Name + ": no reference");
		return;
	}
	Robot Machine(Play.bTank ? Data::Tank : Data::Vehicle);
	const std::size_t Whole = Machine.GetParts().size();
	Lost Out;
	int Shots = 0;
	int Different = 0;
	std::string First;
	for (int Time = 0; Time < Play.Times; ++Time)
	{
		for (const Vec& At : Play.At)
		{
			Machine.Hit(At, Play.Direction, Play.Damage, Out);
			std::string Left;
			for (const PartPtr& One : Machine.GetParts())
			{
				Left += (Left.empty() ? "" : " ") + One->Type.Id + ":" + std::to_string(One->Cubes.size());
			}
			std::string Godot;
			std::getline(File, Godot);
			++Shots;
			if (Left != Godot && Different++ == 0)
			{
				First = ", at shot " + std::to_string(Shots) + " here [" + Left + "], Godot [" + Godot + "]";
			}
		}
	}
	std::string More;
	Expect(Different == 0 && !std::getline(File, More), "shots " + Play.Name + ": " + std::to_string(Shots) + " leave what they leave in Godot, "
		+ std::to_string(Whole - Machine.GetParts().size()) + " parts off" + First);
}
}

int main(int Count, char** Arguments)
{
	const std::string Folder = Count > 1 ? Arguments[1] : "";
	for (const Volley& Play : Data::Volleys)
	{
		TestShotsAgainstGodot(Play, Folder);
	}
	for (const Scenario& Play : Data::Scenarios)
	{
		if (!Play.bWall)
		{
			TestAgainstGodot(Play, Folder);
		}
	}
	std::cout << (Failures ? "comparison: FAIL\n" : "comparison: PASS\n");
	return Failures ? 1 : 0;
}
