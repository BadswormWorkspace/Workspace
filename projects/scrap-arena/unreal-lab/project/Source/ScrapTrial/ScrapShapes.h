#pragma once

#include "CoreMinimal.h"
#include "Rules/Types.h"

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

	/** A plain color, as the game writes it. */
	UMaterialInterface* Paint(UObject* Owner, const Scrap::Rgb& Color);

	/** The cubes of one part, drawn and nothing else. Registered under Parent. */
	UInstancedStaticMeshComponent* MakeCubes(AActor* Owner, USceneComponent* Parent, const Scrap::PartType& Type);
	/** Puts one cube at each place, in the component's own space. */
	void SetCubes(UInstancedStaticMeshComponent* Cubes, const TArray<FVector>& Places);
}
