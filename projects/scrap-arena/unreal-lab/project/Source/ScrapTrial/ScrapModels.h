#pragma once

#include "CoreMinimal.h"
#include "Rules/Robot.h"

class AActor;
class UInstancedStaticMeshComponent;

/**
 * The game's real shapes in place of a part's plain boxes, a mesh for each cube. Only with
 * -TrialModels=<degrees>, the turn that makes an imported piece look ahead, which
 * tools/check-model.mjs measures. The boxes stay, unseen: they are what shots and bodies meet,
 * and what moves the part. With -TrialColours too they wear mira's colours, by their materials'
 * names (Rules/Show.h), and not those of the file.
 */
namespace ScrapModels
{
	/** One cube: the part it is of, its cell there, how that part faces, and its place among the boxes. */
	struct FShape
	{
		const Scrap::PartType* Type = nullptr;
		Scrap::Cell Offset;
		Scrap::Cell Facing;
		FVector Place = FVector::ZeroVector;
	};
	/** Under the boxes, one for each, in the same order. If one shape is missing the boxes are seen as before. */
	void Show(AActor* Owner, UInstancedStaticMeshComponent* Boxes, const TArray<FShape>& Cubes);
	/** The same for the cubes of a part that stand. */
	void Show(AActor* Owner, UInstancedStaticMeshComponent* Boxes, const Scrap::Part& One);
	void Clear(UInstancedStaticMeshComponent* Boxes);
	/** What is drawn of the part, as JSON fields: whether its boxes are seen, and each shape with its place on the machine. */
	FString Describe(const AActor& Machine, const UInstancedStaticMeshComponent& Boxes);
	/** The same with every box and every shape by itself, in the world, as check-machines.mjs reads it. */
	FString DescribePlaces(const UInstancedStaticMeshComponent& Boxes);
	/** A place in the world: its centimetres, then its turn as x, y, z, w. */
	FString Place(const FTransform& At);
}
