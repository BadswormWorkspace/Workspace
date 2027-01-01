#include "ScrapDebris.h"

#include "Components/BoxComponent.h"
#include "Components/InstancedStaticMeshComponent.h"
#include "Engine/World.h"
#include "Rules/GameData.h"
#include "Rules/Robot.h"
#include "ScrapShapes.h"

AScrapDebris* AScrapDebris::Drop(UWorld* World, const FTransform& Pose, const TArray<FScrapCube>& Cubes, const FVector& Velocity, float Seconds)
{
	if (Cubes.IsEmpty())
	{
		return nullptr;
	}
	AScrapDebris* Debris = World->SpawnActor<AScrapDebris>();
	const FVector First = ScrapShapes::ToUnreal(Scrap::CellCentre(Cubes[0].At));

	// A body of boxes, one for each cube, welded to the first as they are registered.
	double Mass = 0.0;
	UBoxComponent* Body = nullptr;
	for (const FScrapCube& Cube : Cubes)
	{
		UBoxComponent* Box = NewObject<UBoxComponent>(Debris);
		Box->InitBoxExtent(FVector(Scrap::Data::CellSize * 49.0));
		Box->SetCollisionProfileName(TEXT("PhysicsActor"));
		Box->SetCollisionResponseToChannel(ECC_Pawn, ECR_Ignore);
		Box->SetCollisionResponseToChannel(ECC_Camera, ECR_Ignore);
		if (Body)
		{
			Box->SetupAttachment(Body);
			Box->SetRelativeLocation(ScrapShapes::ToUnreal(Scrap::CellCentre(Cube.At)) - First);
		}
		else
		{
			Body = Box;
			Body->BodyInstance.bSimulatePhysics = true;
			Debris->SetRootComponent(Body);
			Body->SetWorldLocationAndRotation(Pose.TransformPosition(First), Pose.GetRotation());
		}
		Box->RegisterComponent();
		Mass += Cube.Type->CubeMass;
	}
	// The game gives no loose body less than one.
	Body->SetMassOverrideInKg(NAME_None, static_cast<float>(FMath::Max(Mass, 1.0)), true);

	TMap<const Scrap::PartType*, TArray<FVector>> Places;
	for (const FScrapCube& Cube : Cubes)
	{
		Places.FindOrAdd(Cube.Type).Add(ScrapShapes::ToUnreal(Scrap::CellCentre(Cube.At)) - First);
	}
	for (const TPair<const Scrap::PartType*, TArray<FVector>>& Each : Places)
	{
		ScrapShapes::SetCubes(ScrapShapes::MakeCubes(Debris, Body, *Each.Key), Each.Value);
	}

	Body->SetPhysicsLinearVelocity(Velocity);
	if (Seconds > 0.0f)
	{
		Debris->SetLifeSpan(Seconds);
	}
	return Debris;
}
