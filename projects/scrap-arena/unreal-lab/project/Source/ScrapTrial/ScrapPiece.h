#pragma once

#include "CoreMinimal.h"
#include "GameFramework/Actor.h"
#include "Rules/Falling.h"
#include "Rules/Pieces.h"
#include "ScrapPiece.generated.h"

class AScrapBuilding;
class UBoxComponent;

/**
 * One piece of a building, or a part of one, as it is now: what it collides with and
 * what is drawn. It never changes. When the rules change the piece, the building makes
 * another. It stands or lies still without moving, or Chaos moves it.
 */
UCLASS()
class AScrapPiece : public AActor
{
	GENERATED_BODY()

public:
	static AScrapPiece* Make(AScrapBuilding& Home, const Scrap::PiecePtr& Of);

	const Scrap::PiecePtr& GetPiece() const { return Piece; }
	bool IsLoose() const { return bLoose; }
	/** The middle of its mass. */
	FVector GetCentre() const;
	FVector GetSpeedAt(const FVector& Place) const;
	FVector GetSpin() const;

	/** Falls from now on, in cm/s and radians a second. */
	void Launch(const FVector& Velocity, const FVector& Spin, const Scrap::Fall& So);
	/** The game gives it so much more speed, in cm/s. */
	void Push(const FVector& More);
	/** Tells the rules where it is. */
	void Sync() const;
	/** One frame of its fall, after the physics. */
	void Step(double Seconds);
	/** The fastest that a point of it went in the last few steps: when it is heard to strike, it has already slowed. */
	FVector GetStrikeSpeed(const FVector& Place) const;
	/** The pieces right below it, by their ids. */
	TSet<int32> FindUnder() const;
	/** One that came to rest round the vehicle lets it out first. */
	void StopVehicleWhenClear();

	virtual void NotifyHit(UPrimitiveComponent* MyComp, AActor* Other, UPrimitiveComponent* OtherComp, bool bSelfMoved, FVector HitLocation, FVector HitNormal, FVector NormalImpulse, const FHitResult& Hit) override;

	Scrap::Fall Falling;
	/** While it lies still: the pieces that hold it. */
	TSet<int32> Under;

private:
	struct FMoment
	{
		FVector Centre;
		FVector Velocity;
		FVector Spin;
	};

	Scrap::PiecePtr Piece;
	UPROPERTY()
	TObjectPtr<AScrapBuilding> Building;
	UPROPERTY()
	TArray<TObjectPtr<UBoxComponent>> Boxes;
	/** From the middle of the piece to that of its first box, which moves the others. */
	FVector First = FVector::ZeroVector;
	TArray<FMoment> Past;
	bool bLoose = false;
	bool bLetsVehicleOut = false;
};
