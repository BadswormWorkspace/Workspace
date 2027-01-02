#pragma once

#include "CoreMinimal.h"
#include "GameFramework/Actor.h"
#include "Rules/Robot.h"
#include "ScrapShapes.h"
#include "ScrapTank.generated.h"

/** The siege tank. In the trial it only stands there: it does not move, aim or shoot. */
UCLASS()
class AScrapTank : public AActor
{
	GENERATED_BODY()

public:
	AScrapTank();

	/** Whole again, standing where Place says. */
	void Build(const FTransform& Place);
	/** A shot that lands on it: its blow, then its blast, as reactor.gd deals them. Returns all that came off. */
	Scrap::Lost Strike(const FVector& Point, const FVector& Direction, double Blow, double Blast);

	const Scrap::Robot* GetMachine() const { return Machine.Get(); }
	const FScrapDrawing& GetDrawing() const { return Drawing; }
	/** The middle of the standing cube of one kind of part nearest to a place. False without any. */
	bool FindCube(const std::string& Type, const FVector& From, FVector& Out) const;

	/** What comes off it has a mark over it when it is worth a trip. */
	bool bMarksPieces = true;

private:
	UPROPERTY()
	TObjectPtr<USceneComponent> Body;
	FScrapDrawing Drawing;
	TUniquePtr<Scrap::Robot> Machine;
	double GroundZ = 0.0;
};
