#pragma once

#include "CoreMinimal.h"
#include "Rules/FirstScene.h"
#include "Rules/Gun.h"

class AScrapDebris;
class AScrapGameMode;

/**
 * The first scene that can be played (issue #545): cut the tank's turret off and collect it.
 * What counts is in Rules/FirstScene.h and Rules/TurretRecovery.h; this tells them what happens
 * in the world, and keeps the events and the frame times for the log. Who plays, by the keys or
 * by a script (ScrapFirstRun.h), goes through the vehicle and AScrapGameMode::PlayAgain.
 */
class FScrapFirstScene
{
public:
	Scrap::FirstScene::Scene Rules;

	/** One frame: time goes by, and the vehicle takes the turret when it is near enough. */
	void Step(AScrapGameMode& Mode, double Seconds);
	/** The loose turret that is still to be collected, or nothing. */
	const AScrapDebris* GetTurret() const { return Turret.Get(); }
	/** Whether the player has fired since the scene began: who has needs the keys no longer. */
	bool HasFired() const { return bFired; }
	/** How far it was from the vehicle when it was collected, in metres. */
	double GetCollectedFrom() const { return CollectedFrom; }
	/** Each event with its second, in order, as a JSON array. */
	FString DescribeEvents() const { return TEXT("[") + Events + TEXT("]"); }
	/** The real time between frames, of all of it and of each phase, as JSON fields. */
	FString DescribeTimes() const;
	/** Starting up is not playing: the frames count from here, in seconds. */
	static constexpr double TimedAfter = 3.0;

	static const TCHAR* NameOf(Scrap::FirstScene::Step One);
	static const TCHAR* NameOf(Scrap::FirstScene::Because One);
	static const TCHAR* NameOf(Scrap::FirstScene::Happened One);
	static const TCHAR* NameOf(Scrap::Reach One);

private:
	void Recover(AScrapGameMode& Mode);
	void NoteTime();

	TWeakObjectPtr<AScrapDebris> Turret;
	double CollectedFrom = -1.0;
	/** How near the vehicle has come to a loose turret in any play, in metres: a play by hand may end without it. */
	double Closest = -1.0;
	bool bFired = false;

	double Total = 0.0;
	FString Events;
	FString LastEvent = TEXT("none");
	double FirstWall = 0.0;
	double LastWall = 0.0;
	TArray<double> Frames;
	TMap<Scrap::FirstScene::Step, TArray<double>> ByStep;
	/** The frames of the second after the turret comes off and after it lands, and until when: each play adds its own. */
	TArray<double> AfterOff;
	TArray<double> AfterLanded;
	double OffUntil = 0.0;
	double LandedUntil = 0.0;
	double Worst = 0.0;
	double WorstAt = 0.0;
	FString WorstAfter;
};
