#pragma once

#include "CoreMinimal.h"
#include "Rules/Pieces.h"

class AActor;
class UInstancedStaticMeshComponent;
class UMaterialInterface;
class USceneComponent;

/**
 * Between the rules and Unreal. The rules keep the game's axes: metres, x to the
 * right, y up, z backwards, angles positive to the left. Unreal has centimetres,
 * x forwards, y to the right, z up, angles positive to the right.
 */
namespace ScrapShapes
{
	FVector ToUnreal(const Scrap::Vec& Metres);
	Scrap::Vec ToGame(const FVector& Centimetres);
	FQuat Heading(double GameYaw);
	/** Where a thing is, with its own axes turned into Unreal's as well. */
	FTransform ToUnreal(const Scrap::Pose& Place);
	Scrap::Pose ToGame(const FTransform& Place);

	/** A plain color, as the game writes it. */
	UMaterialInterface* Paint(UObject* Owner, const Scrap::Rgb& Color);

	FString Words(const std::string& From);

	/** The cubes of one part, registered under Parent. Solid ones stop what meets them; the others are only drawn. */
	UInstancedStaticMeshComponent* MakeCubes(AActor* Owner, USceneComponent* Parent, const Scrap::PartType& Type, bool bSolid = false);
	/** Cubes that are only drawn. */
	UInstancedStaticMeshComponent* MakeCubes(AActor* Owner, USceneComponent* Parent, UMaterialInterface* Look);
	/** Puts one cube at each place, in the component's own space. */
	void SetCubes(UInstancedStaticMeshComponent* Cubes, const TArray<FVector>& Places);
}

/** The parts a machine has now, drawn under one component. The actor owns what it makes. */
class FScrapDrawing
{
public:
	/** Each part stands about its own middle, so that a wheel can turn about its axle. */
	void Update(AActor* Owner, USceneComponent* Body, const Scrap::Robot& Machine, bool bSolid);
	void Clear();
	UInstancedStaticMeshComponent* Find(const Scrap::Part* One) const { return Drawn.FindRef(One); }

private:
	TMap<const Scrap::Part*, UInstancedStaticMeshComponent*> Drawn;
};
