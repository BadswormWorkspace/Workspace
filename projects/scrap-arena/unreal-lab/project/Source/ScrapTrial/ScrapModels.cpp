#include "ScrapModels.h"

#include "Components/InstancedStaticMeshComponent.h"
#include "Components/StaticMeshComponent.h"
#include "Engine/StaticMesh.h"
#include "GameFramework/Actor.h"
#include "Misc/CommandLine.h"
#include "Misc/Parse.h"
#include "Rules/Show.h"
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
	TArray<FShape> Cubes;
	const FVector Middle = ScrapShapes::ToUnreal(One.Middle());
	for (const Scrap::Cube& Cube : One.Cubes)
	{
		Cubes.Add(FShape{ &One.Type, Cube.Offset, One.Facing, ScrapShapes::ToUnreal(Scrap::CellCentre(Cube.At)) - Middle });
	}
	Show(Owner, Boxes, Cubes);
}

void ScrapModels::Show(AActor* Owner, UInstancedStaticMeshComponent* Boxes, const TArray<FShape>& Cubes)
{
	FString Turn;
	if (!FParse::Value(FCommandLine::Get(), TEXT("TrialModels="), Turn))
	{
		return;
	}
	Clear(Boxes);
	Boxes->SetVisibility(true);
	TArray<UStaticMesh*> Meshes;
	for (const FShape& Cube : Cubes)
	{
		const FString Name = FString::Printf(TEXT("cell_%d_%d_%d"), Cube.Offset.X, Cube.Offset.Y, Cube.Offset.Z);
		const FString Path = FString::Printf(TEXT("/Game/Models/%s/%s.%s"), *ScrapShapes::Words(Cube.Type->Id), *Name, *Name);
		UStaticMesh* Mesh = LoadObject<UStaticMesh>(nullptr, *Path, nullptr, LOAD_NoWarn | LOAD_Quiet);
		if (!Mesh)
		{
			return;
		}
		Meshes.Add(Mesh);
	}
	static const bool bColours = FParse::Param(FCommandLine::Get(), TEXT("TrialColours"));
	// One of each for the whole part.
	TMap<FString, UMaterialInterface*> Paints;
	const auto Wear = [&](UStaticMeshComponent& Shape, const Scrap::PartType& Type)
	{
		const TArray<FStaticMaterial>& Slots = Shape.GetStaticMesh()->GetStaticMaterials();
		for (int32 Slot = 0; Slot < Slots.Num(); ++Slot)
		{
			const FString Name = Slots[Slot].MaterialSlotName.ToString();
			const FString Key = ScrapShapes::Words(Type.Id) + Name;
			Scrap::Rgb Colour;
			if (!Paints.Contains(Key) && Scrap::Show::ColourOf(Type.Id, TCHAR_TO_UTF8(*Name), Colour))
			{
				Paints.Add(Key, ScrapShapes::Paint(Boxes, Colour));
			}
			if (UMaterialInterface* const* Paint = Paints.Find(Key))
			{
				Shape.SetMaterial(Slot, *Paint);
			}
		}
	};
	for (int32 Index = 0; Index < Meshes.Num(); ++Index)
	{
		// A part's own ahead is -z, which is Unreal's x.
		const Scrap::Cell& Ahead = Cubes[Index].Facing;
		const double Facing = FMath::Atan2(static_cast<double>(Ahead.X), static_cast<double>(-Ahead.Z));
		const FQuat Turned(FVector::UpVector, Facing + FMath::DegreesToRadians(FCString::Atod(*Turn)));
		UStaticMeshComponent* Shape = NewObject<UStaticMeshComponent>(Owner);
		Shape->SetMobility(EComponentMobility::Movable);
		Shape->SetStaticMesh(Meshes[Index]);
		if (bColours)
		{
			Wear(*Shape, *Cubes[Index].Type);
		}
		Shape->SetCollisionProfileName(TEXT("NoCollision"));
		Shape->SetupAttachment(Boxes);
		Shape->SetRelativeLocationAndRotation(Cubes[Index].Place, Turned);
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

FString ScrapModels::Place(const FTransform& At)
{
	const FVector Where = At.GetLocation();
	const FQuat Turned = At.GetRotation();
	return FString::Printf(TEXT("[%.5f,%.5f,%.5f,%.8f,%.8f,%.8f,%.8f]"), Where.X, Where.Y, Where.Z, Turned.X, Turned.Y, Turned.Z, Turned.W);
}

FString ScrapModels::DescribePlaces(const UInstancedStaticMeshComponent& Boxes)
{
	FString Places;
	for (int32 Index = 0; Index < Boxes.GetInstanceCount(); ++Index)
	{
		FTransform At;
		Boxes.GetInstanceTransform(Index, At, true);
		Places += (Places.IsEmpty() ? TEXT("") : TEXT(",")) + Place(At);
	}
	TArray<USceneComponent*> Shapes;
	Boxes.GetChildrenComponents(false, Shapes);
	FString Pieces;
	for (const USceneComponent* Each : Shapes)
	{
		const UStaticMeshComponent* Shape = Cast<UStaticMeshComponent>(Each);
		if (!Shape || !Shape->GetStaticMesh() || !Shape->IsVisible())
		{
			continue;
		}
		const FTransform At = Shape->GetComponentTransform();
		const FVector Size = At.GetScale3D();
		Pieces += FString::Printf(TEXT("%s{\"model\":\"%s\",\"at\":%s,\"scale\":[%.5f,%.5f,%.5f]}"), Pieces.IsEmpty() ? TEXT("") : TEXT(","),
			*Shape->GetStaticMesh()->GetPathName(), *Place(At), Size.X, Size.Y, Size.Z);
	}
	return FString::Printf(TEXT("\"boxes_seen\":%s,\"boxes\":[%s],\"pieces\":[%s]"), Boxes.IsVisible() ? TEXT("true") : TEXT("false"), *Places, *Pieces);
}
