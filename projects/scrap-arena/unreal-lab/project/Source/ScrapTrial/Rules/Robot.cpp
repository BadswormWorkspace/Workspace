#include "Robot.h"

#include "GameData.h"

#include <algorithm>
#include <cmath>
#include <map>
#include <set>

namespace Scrap
{
namespace
{
const Cell Directions[] = { { 1, 0, 0 }, { -1, 0, 0 }, { 0, 1, 0 }, { 0, -1, 0 }, { 0, 0, 1 }, { 0, 0, -1 } };

Cell Add(const Cell& A, const Cell& B)
{
	return { A.X + B.X, A.Y + B.Y, A.Z + B.Z };
}

Cell Times(const Cell& A, const Cell& B)
{
	return { A.X * B.X, A.Y * B.Y, A.Z * B.Z };
}

/** From a part's own space, where it faces -z, to the machine's. Level facings only. */
Cell Turn(const Cell& Facing, const Cell& Offset)
{
	return { -Offset.X * Facing.Z - Offset.Z * Facing.X, Offset.Y, Offset.X * Facing.X - Offset.Z * Facing.Z };
}

/** A part on a joint links only to its joint and to what else is on it. */
bool SameSide(const PartPtr& A, const PartPtr& B)
{
	return A->Mount == B->Mount || A->Mount == B || B->Mount == A;
}
}

Vec CellCentre(const Cell& At)
{
	return { (At.X + 0.5) * Data::CellSize, (At.Y + 0.5) * Data::CellSize, (At.Z + 0.5) * Data::CellSize };
}

const PartType& FindType(const std::string& Id)
{
	const auto Found = std::find_if(Data::Types.begin(), Data::Types.end(), [&](const PartType& One) { return One.Id == Id; });
	// The exporter writes every type a design names: not finding one is a mistake in the code.
	return Found != Data::Types.end() ? *Found : Data::Types.front();
}

std::vector<Placement> VehicleDesign(bool bCannon)
{
	std::vector<Placement> Design = Data::Vehicle;
	for (Placement& One : Design)
	{
		if (bCannon && One.Type == "vehicle_gun")
		{
			One.Type = "heavy_cannon";
		}
	}
	return Design;
}

std::vector<Placement> DesignOf(const Robot& Machine)
{
	std::vector<Placement> Design;
	for (const PartPtr& One : Machine.GetParts())
	{
		Design.push_back(One->From);
	}
	return Design;
}

double CoreHealth(const Robot& Machine)
{
	double Sum = 0.0;
	for (const PartPtr& One : Machine.GetParts())
	{
		if (One->Type.Is == Kind::Core)
		{
			for (const Cube& Each : One->Cubes)
			{
				Sum += Each.Health;
			}
		}
	}
	return Sum;
}

double CoreHealthWhenWhole()
{
	const PartType& Core = FindType("core");
	return Core.CubeHealth * static_cast<double>(Core.Cubes.size());
}

Part::Part(const PartType& InType, const Placement& Place)
	: Type(InType)
	, Facing(Place.Facing)
	, From(Place)
{
	for (const Cell& Offset : Type.Cubes)
	{
		const Cell At = Add(Place.At, Turn(Facing, Offset));
		Footprint.push_back(At);
		Cubes.push_back({ At, Offset, Type.CubeHealth });
	}
}

PartState Part::State() const
{
	if (Cubes.size() == Footprint.size())
	{
		return PartState::Intact;
	}
	const double Share = static_cast<double>(Cubes.size()) / static_cast<double>(Footprint.size());
	if (Share >= Type.WorkingFrom)
	{
		return PartState::Working;
	}
	return Share >= Type.StoppedFrom && !Cubes.empty() ? PartState::Stopped : PartState::Destroyed;
}

bool Part::Works() const
{
	const PartState Is = State();
	return Is == PartState::Intact || Is == PartState::Working;
}

bool Part::IsCut() const
{
	if (Type.SectionAxes == Cell{})
	{
		return false;
	}
	std::set<Cell> Standing;
	for (const Cube& One : Cubes)
	{
		Standing.insert(Times(One.Offset, Type.SectionAxes));
	}
	return std::any_of(Type.Cubes.begin(), Type.Cubes.end(), [&](const Cell& Offset) { return !Standing.contains(Times(Offset, Type.SectionAxes)); });
}

double Part::Mass() const
{
	return static_cast<double>(Cubes.size()) * Type.CubeMass;
}

Vec Part::Middle() const
{
	Cell Low = Footprint.front();
	Cell High = Low;
	for (const Cell& At : Footprint)
	{
		Low = { std::min(Low.X, At.X), std::min(Low.Y, At.Y), std::min(Low.Z, At.Z) };
		High = { std::max(High.X, At.X), std::max(High.Y, At.Y), std::max(High.Z, At.Z) };
	}
	const Vec A = CellCentre(Low);
	const Vec B = CellCentre(High);
	return { (A.X + B.X) / 2.0, (A.Y + B.Y) / 2.0, (A.Z + B.Z) / 2.0 };
}

bool Part::IsFaceOpen(const Cell& Direction) const
{
	return std::none_of(Type.BlockedFaces.begin(), Type.BlockedFaces.end(), [&](const Cell& Face) { return Turn(Facing, Face) == Direction; });
}

Robot::Robot(const std::vector<Placement>& Design)
{
	for (const Placement& Place : Design)
	{
		Parts.push_back(std::make_shared<Part>(FindType(Place.Type), Place));
		if (Parts.back()->Type.Is == Kind::Core && !Core)
		{
			Core = Parts.back();
		}
	}
	for (std::size_t Index = 0; Index < Design.size(); ++Index)
	{
		if (!Design[Index].bMounted)
		{
			continue;
		}
		for (const PartPtr& Joint : Parts)
		{
			if (Joint->Type.Is == Kind::Joint && std::find(Joint->Footprint.begin(), Joint->Footprint.end(), Design[Index].Mount) != Joint->Footprint.end())
			{
				Parts[Index]->Mount = Joint;
			}
		}
	}
	Refresh();
}

void Robot::Damage(PartPtr Target, const Cell& At, double Amount, Lost& Out)
{
	if (!IsAlive() || Amount <= 0.0 || std::find(Parts.begin(), Parts.end(), Target) == Parts.end())
	{
		return;
	}
	const Cell Where = At;
	const auto Struck = std::find_if(Target->Cubes.begin(), Target->Cubes.end(), [&](const Cube& One) { return One.At == Where; });
	if (Struck == Target->Cubes.end())
	{
		return;
	}
	Struck->Health -= Amount;
	if (Struck->Health > 0.0)
	{
		return;
	}
	Out.Broken.push_back({ &Target->Type, Where, Struck->Offset, Target->Facing });
	Target->Cubes.erase(Struck);
	if (Target->IsCut() || Target->State() == PartState::Destroyed)
	{
		Remove(Target, Out);
	}
	Refresh();
}

void Robot::Hit(const Vec& At, const Vec& Direction, double Amount, Lost& Out)
{
	const double Length = std::sqrt(Direction.X * Direction.X + Direction.Y * Direction.Y + Direction.Z * Direction.Z);
	const Vec Along = Length > 0.0 ? Vec{ Direction.X / Length, Direction.Y / Length, Direction.Z / Length } : Vec{};
	const Vec Entry = { At.X + Along.X * Data::Probe, At.Y + Along.Y * Data::Probe, At.Z + Along.Z * Data::Probe };
	const auto Axis = [](double Value) { return static_cast<int>(std::floor(Value / Data::CellSize)); };
	const Cell First = { Axis(Entry.X), Axis(Entry.Y), Axis(Entry.Z) };

	double Left = Amount;
	const std::vector<PartPtr> Before = Parts;
	for (const PartPtr& One : Before)
	{
		if (std::any_of(One->Cubes.begin(), One->Cubes.end(), [&](const Cube& Each) { return Each.At == First; }))
		{
			Left -= Deal(One, First, Left, Out);
			break;
		}
	}
	if (Left <= 0.0 || !IsAlive())
	{
		return;
	}

	struct Near
	{
		double Distance;
		PartPtr Of;
		Cell At;
	};
	std::vector<Near> Reached;
	for (const PartPtr& One : Parts)
	{
		for (const Cube& Each : One->Cubes)
		{
			const Vec Middle = CellCentre(Each.At);
			const Vec Off = { Middle.X - Entry.X, Middle.Y - Entry.Y, Middle.Z - Entry.Z };
			const double Deep = Off.X * Along.X + Off.Y * Along.Y + Off.Z * Along.Z;
			if (Deep < -Data::CellSize * 0.5)
			{
				continue;
			}
			const Vec Side = { Off.X - Along.X * Deep, Off.Y - Along.Y * Deep, Off.Z - Along.Z * Deep };
			const double Distance = std::sqrt(Side.X * Side.X + Side.Y * Side.Y + Side.Z * Side.Z + Deep * Deep * Data::DepthWeight * Data::DepthWeight);
			if (Distance <= Data::Reach)
			{
				Reached.push_back({ Distance, One, Each.At });
			}
		}
	}
	std::stable_sort(Reached.begin(), Reached.end(), [](const Near& A, const Near& B) { return A.Distance < B.Distance; });
	for (const Near& Next : Reached)
	{
		if (Left <= 0.0 || !IsAlive())
		{
			return;
		}
		Left -= Deal(Next.Of, Next.At, Left, Out);
	}
}

double Robot::Deal(const PartPtr& Target, const Cell& At, double Amount, Lost& Out)
{
	const auto Struck = std::find_if(Target->Cubes.begin(), Target->Cubes.end(), [&](const Cube& One) { return One.At == At; });
	// An earlier cube of the same shot may have taken it off.
	if (Struck == Target->Cubes.end() || std::find(Parts.begin(), Parts.end(), Target) == Parts.end())
	{
		return 0.0;
	}
	const double Factor = Target->bShielded ? Data::ShieldedDamage : 1.0;
	const double Taken = std::min(Amount * Factor, Struck->Health);
	Damage(Target, At, Amount * Factor, Out);
	return Taken / Factor;
}

void Robot::Destroy(PartPtr Target, Lost& Out)
{
	const std::vector<Cube> Standing = Target->Cubes;
	for (const Cube& One : Standing)
	{
		Damage(Target, One.At, One.Health, Out);
	}
}

void Robot::LoseSide(int Side, Lost& Out)
{
	const std::vector<PartPtr> Before = Parts;
	for (const PartPtr& One : Before)
	{
		const bool bLeft = One->Middle().X < 0.0;
		if (One->Type.Is == Kind::Locomotion && (Side == 0 || bLeft == (Side < 0)))
		{
			Destroy(One, Out);
		}
	}
}

/** Takes a destroyed part away, and every part that only it held to the core. */
void Robot::Remove(const PartPtr& Target, Lost& Out)
{
	std::erase(Parts, Target);
	if (Target == Core)
	{
		Core.reset();
	}
	if (!Target->Cubes.empty())
	{
		Out.Groups.push_back({ { Target }, true, !Core });
	}
	for (const std::vector<PartPtr>& Group : Groups())
	{
		if (Core && std::find(Group.begin(), Group.end(), Core) != Group.end())
		{
			continue;
		}
		Out.Groups.push_back({ Group, false, !Core });
		std::erase_if(Parts, [&](const PartPtr& One) { return std::find(Group.begin(), Group.end(), One) != Group.end(); });
	}
}

/** For each part, those linked to it: their cells share a face open on both sides. */
std::vector<std::vector<PartPtr>> Robot::Links() const
{
	std::map<Cell, PartPtr> Owners;
	for (const PartPtr& One : Parts)
	{
		for (const Cell& At : One->Footprint)
		{
			Owners[At] = One;
		}
	}
	std::vector<std::vector<PartPtr>> Result;
	for (const PartPtr& From : Parts)
	{
		std::vector<PartPtr> Linked;
		for (const Cell& At : From->Footprint)
		{
			for (const Cell& Direction : Directions)
			{
				const auto Found = Owners.find(Add(At, Direction));
				if (Found == Owners.end() || Found->second == From || !SameSide(From, Found->second)
					|| std::find(Linked.begin(), Linked.end(), Found->second) != Linked.end())
				{
					continue;
				}
				const PartPtr& To = Found->second;
				if (From->IsFaceOpen(Direction) && To->IsFaceOpen({ -Direction.X, -Direction.Y, -Direction.Z }))
				{
					Linked.push_back(To);
				}
			}
		}
		Result.push_back(Linked);
	}
	return Result;
}

/** The parts that hold together. */
std::vector<std::vector<PartPtr>> Robot::Groups() const
{
	const std::vector<std::vector<PartPtr>> Linked = Links();
	std::set<PartPtr> Seen;
	std::vector<std::vector<PartPtr>> Result;
	for (const PartPtr& Start : Parts)
	{
		if (!Seen.insert(Start).second)
		{
			continue;
		}
		std::vector<PartPtr> Group = { Start };
		for (std::size_t Next = 0; Next < Group.size(); ++Next)
		{
			const auto Index = std::find(Parts.begin(), Parts.end(), Group[Next]) - Parts.begin();
			for (const PartPtr& To : Linked[static_cast<std::size_t>(Index)])
			{
				if (Seen.insert(To).second)
				{
					Group.push_back(To);
				}
			}
		}
		Result.push_back(Group);
	}
	return Result;
}

bool Robot::HoldsTogether() const
{
	return Core && Groups().size() == 1;
}

Box Robot::Bounds(bool bHullOnly, bool bWheels) const
{
	Box Found;
	bool bFirst = true;
	const double Half = Data::CellSize / 2.0;
	for (const PartPtr& One : Parts)
	{
		if ((bHullOnly && One->Mount) || (!bWheels && One->Type.Is == Kind::Locomotion))
		{
			continue;
		}
		for (const Cube& Each : One->Cubes)
		{
			const Vec At = CellCentre(Each.At);
			if (bFirst)
			{
				Found = { At, At };
				bFirst = false;
			}
			Found.Low = { std::min(Found.Low.X, At.X), std::min(Found.Low.Y, At.Y), std::min(Found.Low.Z, At.Z) };
			Found.High = { std::max(Found.High.X, At.X), std::max(Found.High.Y, At.Y), std::max(Found.High.Z, At.Z) };
		}
	}
	if (!bFirst)
	{
		Found.Low = { Found.Low.X - Half, Found.Low.Y - Half, Found.Low.Z - Half };
		Found.High = { Found.High.X + Half, Found.High.Y + Half, Found.High.Z + Half };
	}
	return Found;
}

void Robot::Refresh()
{
	const std::vector<std::vector<PartPtr>> Linked = Links();
	for (std::size_t Index = 0; Index < Parts.size(); ++Index)
	{
		Parts[Index]->bShielded = Parts[Index]->Works() && std::any_of(Linked[Index].begin(), Linked[Index].end(),
			[](const PartPtr& Other) { return Other->Type.bShields && Other->Works(); });
	}

	Motion Next;
	// The speeds of the last wheel stay when it is lost.
	Next.TopSpeed = Now.TopSpeed;
	Next.Acceleration = Now.Acceleration;

	Vec Sum;
	double Thrust = 0.0;
	double Strongest = -1.0;
	for (const PartPtr& One : Parts)
	{
		Next.Mass += One->Mass();
		for (const Cube& Each : One->Cubes)
		{
			const Vec At = CellCentre(Each.At);
			Sum = { Sum.X + At.X * One->Type.CubeMass, Sum.Y + At.Y * One->Type.CubeMass, Sum.Z + At.Z * One->Type.CubeMass };
		}
		if (One->Type.Is == Kind::Locomotion)
		{
			Thrust += One->Works() ? One->Type.Thrust : 0.0;
			if (One->Type.Thrust > Strongest)
			{
				Strongest = One->Type.Thrust;
				Next.TopSpeed = One->Type.TopSpeed;
				Next.Acceleration = One->Type.Acceleration;
			}
		}
	}
	if (Next.Mass <= 0.0)
	{
		Now = Next;
		return;
	}
	Next.Mobility = std::clamp(Thrust / Next.Mass, 0.0, 1.0);
	Next.MassCentre = { Sum.X / Next.Mass, Sum.Y / Next.Mass, Sum.Z / Next.Mass };

	// Wheels ahead of the centre of mass steer; the wheelbase runs from them to the others.
	double Front = 0.0;
	double Rear = 0.0;
	int FrontCount = 0;
	int RearCount = 0;
	const double Middle = Core ? Core->Middle().X : 0.0;
	double Moment = 0.0;
	bool bLeftDrives = false;
	bool bRightDrives = false;
	bool bTracks = false;
	for (const PartPtr& One : Parts)
	{
		if (One->Type.Is != Kind::Locomotion)
		{
			continue;
		}
		const Vec At = One->Middle();
		if (One->Type.WheelRadius > 0.0)
		{
			const bool bFront = At.Z < Next.MassCentre.Z;
			(bFront ? Front : Rear) += At.Z;
			++(bFront ? FrontCount : RearCount);
		}
		if (One->Works())
		{
			bTracks = bTracks || One->Type.Drives == Handling::Tracks;
			bLeftDrives = bLeftDrives || At.X - Middle < Data::Middle;
			bRightDrives = bRightDrives || At.X - Middle > -Data::Middle;
			Moment += One->Type.Thrust * At.X;
		}
	}
	Next.bSteers = FrontCount > 0;
	if (FrontCount > 0 && RearCount > 0)
	{
		Next.Wheelbase = Rear / RearCount - Front / FrontCount;
	}
	else
	{
		const Box Whole = Bounds(false);
		Next.Wheelbase = (Whole.High.Z - Whole.Low.Z) * 0.6;
	}

	// With one side left to push, it turns round the other: by the push's distance
	// from the centre of mass over the spread of the mass, and the ground lets a
	// share of it through (side_pull.gd).
	if (Thrust > 0.0 && bLeftDrives != bRightDrives)
	{
		double Spread = 0.0;
		for (const PartPtr& One : Parts)
		{
			for (const Cube& Each : One->Cubes)
			{
				const Vec At = CellCentre(Each.At);
				const double X = At.X - Next.MassCentre.X;
				const double Z = At.Z - Next.MassCentre.Z;
				Spread += (X * X + Z * Z + Data::CellSize * Data::CellSize / 6.0) * One->Type.CubeMass;
			}
		}
		Spread /= Next.Mass;
		Next.bDrags = true;
		Next.Curvature = (Moment / Thrust - Next.MassCentre.X) / Spread * (bTracks ? Data::TracksShare : Data::WheelsShare);
	}
	Now = Next;
}
}
