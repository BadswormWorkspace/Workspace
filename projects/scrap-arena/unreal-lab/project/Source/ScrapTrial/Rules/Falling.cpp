#include "Falling.h"

#include "PieceData.h"

#include <algorithm>
#include <cmath>

namespace Scrap
{
namespace
{
// Godot's own, which the game does not change.
constexpr double GodotGravity = 9.8;
}

double CrushDamage(double Mass, double Speed)
{
	return Speed < Data::MinCrushSpeed ? 0.0 : std::min(Mass * Speed * Data::CrushPerMassSpeed, Data::MaxCrush);
}

void Fall::Step(double Seconds, double Speed, double Spin)
{
	Age += Seconds;
	RestFor = Speed < Data::RestSpeed && Spin < Data::RestSpeed ? RestFor + Seconds : 0.0;
	LastSpeed = Speed;
	if (bLanded || bLandingOver)
	{
		return;
	}
	const std::size_t Steps = static_cast<std::size_t>(std::max(std::lround(Data::LandingWindow / Seconds), 1L));
	const bool bSlowing = !Speeds.empty() && Speed < Speeds.back();
	Speeds.push_back(Speed);
	while (Speeds.size() > Steps + 1)
	{
		Speeds.pop_front();
	}
	const double Fastest = *std::max_element(Speeds.begin(), Speeds.end());
	if (Fastest - Speed >= Data::LandingMinSpeed)
	{
		Lost = std::max(Lost, Fastest - Speed);
	}
	// Over once it slows no more, or when the time for it is up.
	const bool bTimeUp = Speeds.size() > Steps && Speeds.front() == Fastest;
	bLandingOver = Lost > 0.0 && (!bSlowing || bTimeUp);
}

double Fall::TakeLanding(double Mass)
{
	if (!bLandingOver || bLanded)
	{
		return 0.0;
	}
	bLanded = true;
	return Mass * Lost * Data::LandingPerMassSpeed;
}

double Fall::LimitUp(double Seconds, double Up)
{
	SentUp = std::max(SentUp - GodotGravity * Seconds, 0.0);
	const double Kept = std::min(Up, std::max(Data::MaxRebound, SentUp));
	// What it was sent up at and has lost does not come back.
	SentUp = std::clamp(Kept, 0.0, SentUp);
	return Kept;
}

void Fall::SendUp(double Speed)
{
	SentUp += std::max(Speed, 0.0);
}

bool Fall::IsAtRest() const
{
	return RestFor >= Data::RestSeconds;
}

bool Fall::IsOutOfTime() const
{
	return (Age >= Data::MaxFallSeconds && LastSpeed < Data::MaxFreezeSpeed) || Age >= 2.0 * Data::MaxFallSeconds;
}

Fall Fall::ForPart() const
{
	Fall Made;
	Made.SentUp = SentUp;
	Made.bLanded = bLanded;
	return Made;
}
}
