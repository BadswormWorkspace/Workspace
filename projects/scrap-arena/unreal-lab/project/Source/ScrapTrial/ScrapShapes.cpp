#include "ScrapShapes.h"

#include "Components/InstancedStaticMeshComponent.h"
#include "Engine/StaticMesh.h"
#include "GameFramework/Actor.h"
#include "Materials/MaterialInstanceDynamic.h"
#include "Rules/GameData.h"

FVector ScrapShapes::ToUnreal(const Scrap::Vec& Metres)
{
	return FVector(-Metres.Z, Metres.X, Metres.Y) * 100.0;
}

Scrap::Vec ScrapShapes::ToGame(const FVector& Centimetres)
{
	return Scrap::Vec{ Centimetres.Y / 100.0, Centimetres.Z / 100.0, -Centimetres.X / 100.0 };
}

FQuat ScrapShapes::Heading(double GameYaw)
{
	return FQuat(FVector::UpVector, -GameYaw);
}

UMaterialInterface* ScrapShapes::Paint(UObject* Owner, const Scrap::Rgb& Color)
{
	UMaterialInterface* Plain = LoadObject<UMaterialInterface>(nullptr, TEXT("/Engine/BasicShapes/BasicShapeMaterial.BasicShapeMaterial"));
	UMaterialInstanceDynamic* Painted = UMaterialInstanceDynamic::Create(Plain, Owner);
	const auto Linear = [](double Value) { return static_cast<float>(FMath::Pow(Value, 2.2)); };
	Painted->SetVectorParameterValue(TEXT("Color"), FLinearColor(Linear(Color.R), Linear(Color.G), Linear(Color.B)));
	return Painted;
}

UInstancedStaticMeshComponent* ScrapShapes::MakeCubes(AActor* Owner, USceneComponent* Parent, const Scrap::PartType& Type)
{
	UInstancedStaticMeshComponent* Cubes = NewObject<UInstancedStaticMeshComponent>(Owner);
	Cubes->SetMobility(EComponentMobility::Movable);
	Cubes->SetStaticMesh(LoadObject<UStaticMesh>(nullptr, TEXT("/Engine/BasicShapes/Cube.Cube")));
	Cubes->SetMaterial(0, Paint(Cubes, Type.Color));
	Cubes->SetCollisionProfileName(TEXT("NoCollision"));
	Cubes->SetupAttachment(Parent);
	Cubes->RegisterComponent();
	return Cubes;
}

void ScrapShapes::SetCubes(UInstancedStaticMeshComponent* Cubes, const TArray<FVector>& Places)
{
	// The engine's cube is 1 m wide. A thin gap shows the cubes apart.
	const FVector Size(Scrap::Data::CellSize * 0.96);
	Cubes->ClearInstances();
	for (const FVector& Place : Places)
	{
		Cubes->AddInstance(FTransform(FQuat::Identity, Place, Size));
	}
}
