#pragma once

#include "CoreMinimal.h"
#include "GameFramework/Actor.h"
#include "Rules/Falling.h"
#include "Rules/Structure.h"
#include "ScrapBuilding.generated.h"

class AScrapPiece;
class UInstancedStaticMeshComponent;
class UMaterialInterface;
class UPhysicalMaterial;

/** When a piece lost what held it. */
struct FScrapFallen
{
	double At = 0.0;
	FString Name;
};

/**
 * A building of the game. The rules (Rules/Structure.h) say what breaks and what no
 * longer stands; Chaos only moves the pieces that came loose, and tells back where
 * they are and what they struck. Broken cubes that fly off are only drawn: they fall
 * to the ground and nothing meets them, where in the game they are bodies.
 */
UCLASS()
class AScrapBuilding : public AActor
{
	GENERATED_BODY()

public:
	AScrapBuilding();
	virtual void Tick(float DeltaSeconds) override;

	/** Whole again. */
	void Build(const std::vector<Scrap::PlacedPiece>& Placed);
	/** Velocity in cm/s. */
	void Strike(const AScrapPiece& On, const FVector& At, const FVector& Velocity, double Damage);
	void BlastAt(const FVector& Middle, const Scrap::Explosion& Of, const FVector& Along);
	/** Of the rules, all at once. */
	void StrikeAll(const std::vector<Scrap::Blow>& All);
	/** A loose piece struck a standing one: dealt with after the physics. */
	void Crush(const AScrapPiece& By, const AScrapPiece& On, const FVector& At);
	/** For a try: when this floor falls, it and all that falls with it also get this speed, in cm/s, once. */
	void NudgeWhenFalls(const std::string& Floor, const FVector& Speed);

	const Scrap::Structure& GetRules() const { return *Rules; }
	const TArray<FScrapFallen>& GetFallen() const { return Fallen; }
	double GetClock() const { return Clock; }
	/** How many were stopped by the time limit, and not at rest. */
	int32 GetTimedOut() const { return TimedOut; }
	/** How many pieces got the speed of NudgeWhenFalls. */
	int32 GetNudged() const { return Nudged; }
	/** The height of the middle of its lowest loose cube. */
	double Lowest() const;

	UMaterialInterface* GetPaint(char Letter);
	UPhysicalMaterial* GetSurface();

private:
	struct FFlying
	{
		FVector At;
		FVector Velocity;
		FVector Axis;
		double Spin = 0.0;
		double Age = 0.0;
		char Letter = '.';
	};

	void Sync() const;
	/** Makes anew what the rules changed. What was falling goes on as it was. */
	void Apply(const Scrap::Changes& Out);
	void Remake(const Scrap::PiecePtr& One, const FVector& Velocity, const FVector& Spin, const Scrap::Fall& So, const TSet<int32>& Under);
	/** What lies still on any of these falls again, and what lies on that. */
	void Wake(const std::set<int>& Weakened);
	/** Stops what is at rest, and wakes what lies on something that moves. */
	void Settle();
	void Fly(double Seconds);

	TUniquePtr<Scrap::Structure> Rules;
	/** By the id of the piece. */
	UPROPERTY()
	TMap<int32, TObjectPtr<AScrapPiece>> Bodies;
	UPROPERTY()
	TMap<uint8, TObjectPtr<UMaterialInterface>> Paints;
	UPROPERTY()
	TMap<uint8, TObjectPtr<UInstancedStaticMeshComponent>> ChipCubes;
	UPROPERTY()
	TObjectPtr<UPhysicalMaterial> Surface;

	std::vector<Scrap::Blow> Blows;
	/** By who struck and who was struck, when. */
	TMap<FIntPoint, double> LastStrikes;
	TArray<FFlying> Flying;
	TArray<FScrapFallen> Fallen;
	FRandomStream Scatter;
	double Clock = 0.0;
	/** Steps of the game not yet taken. */
	double Waiting = 0.0;
	int32 TimedOut = 0;
	/** Empty when nothing is to be nudged, or no more. */
	std::string NudgeFloor;
	FVector Nudge = FVector::ZeroVector;
	int32 Nudged = 0;
};
