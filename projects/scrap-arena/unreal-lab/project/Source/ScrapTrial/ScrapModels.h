#pragma once

#include "CoreMinimal.h"
#include "Rules/Robot.h"

class AActor;
class UInstancedStaticMeshComponent;

/**
 * The game's real shapes in place of a part's plain boxes, a mesh for each cube. Only with
 * -TrialModels=<degrees>, the turn that makes an imported piece look ahead, which
 * tools/check-model.mjs measures. The boxes stay, unseen: they are what shots and bodies meet,
 * and what moves the part.
 */
namespace ScrapModels
{
	/** Under the part's boxes, at its cubes that stand. If one shape is missing the boxes are seen as before. */
	void Show(AActor* Owner, UInstancedStaticMeshComponent* Boxes, const Scrap::Part& One);
	void Clear(UInstancedStaticMeshComponent* Boxes);
	/** What is drawn of the part, as JSON fields: whether its boxes are seen, and each shape with its place on the machine. */
	FString Describe(const AActor& Machine, const UInstancedStaticMeshComponent& Boxes);
}
