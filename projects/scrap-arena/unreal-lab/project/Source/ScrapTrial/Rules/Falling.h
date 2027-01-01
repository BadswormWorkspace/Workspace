// What the game adds to a body that falls, as falling_piece.gd has it. Chaos moves it;
// this says when it has landed hard, how far it may bounce and when it is at rest.
// Nothing here knows where it is.
#pragma once

#include <deque>

namespace Scrap
{
/** What a falling body deals to a standing piece: nothing below 2 m/s. */
double CrushDamage(double Mass, double Speed);

class Fall
{
public:
	/** One step: how fast it goes after it, in metres and in radians a second. */
	void Step(double Seconds, double Speed, double Spin);
	/** The damage it does itself in a hard landing, once a fall; 0 until then. */
	double TakeLanding(double Mass);
	/** The upward speed it may keep out of this one. What the game gives it, it keeps. */
	double LimitUp(double Seconds, double Up);
	/** The game throws it up by so much. */
	void SendUp(double Speed);

	bool IsAtRest() const;
	/** It has fallen for too long: it stops where it is, if it is slow. */
	bool IsOutOfTime() const;
	/** It falls anew, from rest. */
	void Restart() { *this = Fall(); }
	/** For a part that comes off it: a fall as far gone, which has landed if this one has. */
	Fall ForPart() const;

private:
	double Age = 0.0;
	double RestFor = 0.0;
	double LastSpeed = 0.0;
	double SentUp = 0.0;
	/** Its speed after each of the last steps, as many as a landing may take and one more. */
	std::deque<double> Speeds;
	double Lost = 0.0;
	bool bLandingOver = false;
	bool bLanded = false;
};
}
