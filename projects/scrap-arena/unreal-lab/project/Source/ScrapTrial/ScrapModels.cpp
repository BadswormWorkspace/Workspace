#include "ScrapModels.h"

#include "Components/InstancedStaticMeshComponent.h"
#include "Components/StaticMeshComponent.h"
#include "Engine/StaticMesh.h"
#include "GameFramework/Actor.h"
#include "Misc/CommandLine.h"
#include "Misc/Parse.h"
#include "ScrapShapes.h"

void ScrapModels::Clear(UInstancedStaticMeshComponent* Boxes)
{
	TArray<USceneComponent*> Shapes;
	Boxes->GetChildrenComponents(false, Shapes);
	for (USceneComponent* Each : Shapes)
	{
		Each->DestroyComponent();
	}
}

void ScrapModels::Show(AActor* Owner, UInstancedStaticMeshComponent* Boxes, const Scrap::Part& One)
{
	FString Turn;
	if (!FParse::Value(FCommandLine::Get(), TEXT("TrialModels="), Turn))
	{
		return;
	}
	Clear(Boxes);
	Boxes->SetVisibility(true);
	TArray<UStaticMesh*> Meshes;
	for (const Scrap::Cube& Cube : One.Cubes)
	{
		const FString Name = FString::Printf(TEXT("cell_%d_%d_%d"), Cube.Offset.X, Cube.Offset.Y, Cube.Offset.Z);
		const FString Path = FString::Printf(TEXT("/Game/Models/%s/%s.%s"), *ScrapShapes::Words(One.Type.Id), *Name, *Name);
		UStaticMesh* Mesh = LoadObject<UStaticMesh>(nullptr, *Path, nullptr, LOAD_NoWarn | LOAD_Quiet);
		if (!Mesh)
		{
			return;
		}
		Meshes.Add(Mesh);
	}
	// A part's own ahead is -z, which is Unreal's x.
	const double Facing = FMath::Atan2(static_cast<double>(One.Facing.X), static_cast<double>(-One.Facing.Z));
	const FQuat Turned(FVector::UpVector, Facing + FMath::DegreesToRadians(FCString::Atod(*Turn)));
	const FVector Middle = ScrapShapes::ToUnreal(One.Middle());
	for (int32 Index = 0; Index < Meshes.Num(); ++Index)
	{
		UStaticMeshComponent* Shape = NewObject<UStaticMeshComponent>(Owner);
		Shape->SetMobility(EComponentMobility::Movable);
		Shape->SetStaticMesh(Meshes[Index]);
		Shape->SetCollisionProfileName(TEXT("NoCollision"));
		Shape->SetupAttachment(Boxes);
		Shape->SetRelativeLocationAndRotation(ScrapShapes::ToUnreal(Scrap::CellCentre(One.Cubes[Index].At)) - Middle, Turned);
		Shape->RegisterComponent();
	}
	// Only the boxes: not what hangs under them.
	Boxes->SetVisibility(Meshes.IsEmpty(), false);
}

FString ScrapModels::Describe(const AActor& Machine, const UInstancedStaticMeshComponent& Boxes)
{
	TArray<USceneComponent*> Shapes;
	Boxes.GetChildrenComponents(false, Shapes);
	FString Drawn;
	for (USceneComponent* Each : Shapes)
	{
		const UStaticMeshComponent* Shape = Cast<UStaticMeshComponent>(Each);
		if (!Shape || !Shape->GetStaticMesh() || !Shape->IsVisible())
		{
			continue;
		}
		const FTransform Place = Shape->GetComponentTransform().GetRelativeTransform(Machine.GetActorTransform());
		const FVector At = Place.GetLocation();
		Drawn += FString::Printf(TEXT("%s{\"model\":\"%s\",\"at_cm\":[%.3f,%.3f,%.3f],\"yaw\":%.3f}"), Drawn.IsEmpty() ? TEXT("") : TEXT(","),
			*Shape->GetStaticMesh()->GetName(), At.X, At.Y, At.Z, Place.Rotator().Yaw);
	}
	return FString::Printf(TEXT("\"boxes\":%s,\"drawn\":[%s]"), Boxes.IsVisible() ? TEXT("true") : TEXT("false"), *Drawn);
}
