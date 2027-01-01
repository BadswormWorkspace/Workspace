#include "ScrapShapes.h"

#include "Components/InstancedStaticMeshComponent.h"
#include "Engine/StaticMesh.h"
#include "GameFramework/Actor.h"
#include "Materials/MaterialInstanceDynamic.h"
#include "PhysicalMaterials/PhysicalMaterial.h"
#include "Rules/GameData.h"
#include "ScrapModels.h"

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

FTransform ScrapShapes::ToUnreal(const Scrap::Pose& Place)
{
	const FMatrix Axes(ToUnreal(Place.AxisZ * -1.0).GetSafeNormal(), ToUnreal(Place.AxisX).GetSafeNormal(), ToUnreal(Place.AxisY).GetSafeNormal(), FVector::ZeroVector);
	return FTransform(Axes.ToQuat(), ToUnreal(Place.Origin));
}

Scrap::Pose ScrapShapes::ToGame(const FTransform& Place)
{
	const FQuat Turned = Place.GetRotation();
	Scrap::Pose Made;
	Made.Origin = ToGame(Place.GetLocation());
	Made.AxisX = ToGame(Turned.GetAxisY() * 100.0);
	Made.AxisY = ToGame(Turned.GetAxisZ() * 100.0);
	Made.AxisZ = ToGame(Turned.GetAxisX() * -100.0);
	return Made;
}

FString ScrapShapes::Words(const std::string& From)
{
	return FString(UTF8_TO_TCHAR(From.c_str()));
}

UMaterialInterface* ScrapShapes::Paint(UObject* Owner, const Scrap::Rgb& Color)
{
	// The engine's plain material, allowed on cubes drawn together: tools/cube-material.py makes
	// it before packaging. The editor allows that by itself, a packaged game does not.
	static const TCHAR* const Ours = TEXT("/Game/CubeMaterial.CubeMaterial");
	static const bool bOurs = LoadObject<UMaterialInterface>(nullptr, Ours, nullptr, LOAD_NoWarn | LOAD_Quiet) != nullptr;
	UMaterialInterface* Plain = LoadObject<UMaterialInterface>(nullptr, bOurs ? Ours : TEXT("/Engine/BasicShapes/BasicShapeMaterial.BasicShapeMaterial"));
	UMaterialInstanceDynamic* Painted = UMaterialInstanceDynamic::Create(Plain, Owner);
	const auto Linear = [](double Value) { return static_cast<float>(FMath::Pow(Value, 2.2)); };
	Painted->SetVectorParameterValue(TEXT("Color"), FLinearColor(Linear(Color.R), Linear(Color.G), Linear(Color.B)));
	return Painted;
}

UInstancedStaticMeshComponent* ScrapShapes::MakeCubes(AActor* Owner, USceneComponent* Parent, UMaterialInterface* Look)
{
	UInstancedStaticMeshComponent* Cubes = NewObject<UInstancedStaticMeshComponent>(Owner);
	Cubes->SetMobility(EComponentMobility::Movable);
	Cubes->SetStaticMesh(LoadObject<UStaticMesh>(nullptr, TEXT("/Engine/BasicShapes/Cube.Cube")));
	Cubes->SetMaterial(0, Look);
	Cubes->SetCollisionProfileName(TEXT("NoCollision"));
	Cubes->SetupAttachment(Parent);
	Cubes->RegisterComponent();
	return Cubes;
}

UInstancedStaticMeshComponent* ScrapShapes::MakeCubes(AActor* Owner, USceneComponent* Parent, const Scrap::PartType& Type, bool bSolid)
{
	UInstancedStaticMeshComponent* Cubes = NewObject<UInstancedStaticMeshComponent>(Owner);
	Cubes->SetMobility(EComponentMobility::Movable);
	Cubes->SetStaticMesh(LoadObject<UStaticMesh>(nullptr, TEXT("/Engine/BasicShapes/Cube.Cube")));
	Cubes->SetMaterial(0, Paint(Cubes, Type.Color));
	Cubes->SetCollisionProfileName(TEXT("NoCollision"));
	if (bSolid)
	{
		// Not ground: the wheels look for that among what never moves.
		Cubes->SetCollisionObjectType(ECC_WorldDynamic);
		Cubes->SetCollisionResponseToAllChannels(ECR_Block);
		Cubes->SetCollisionEnabled(ECollisionEnabled::QueryAndPhysics);
		// debris.gd: what lies on a standing machine slides off it.
		UPhysicalMaterial* Slippery = NewObject<UPhysicalMaterial>(Cubes);
		Slippery->Friction = 0.05f;
		Slippery->StaticFriction = 0.05f;
		Slippery->bOverrideFrictionCombineMode = true;
		Slippery->FrictionCombineMode = EFrictionCombineMode::Min;
		Cubes->SetPhysMaterialOverride(Slippery);
	}
	Cubes->SetupAttachment(Parent);
	Cubes->RegisterComponent();
	return Cubes;
}

void ScrapShapes::SetCubes(UInstancedStaticMeshComponent* Cubes, const TArray<FVector>& Places)
{
	// The engine's cube is 1 m wide. A thin gap shows the cubes apart.
	const FVector Size(Scrap::Data::CellSize * 0.96);
	Cubes->ClearInstances();
	TArray<FTransform> All;
	for (const FVector& Place : Places)
	{
		All.Add(FTransform(FQuat::Identity, Place, Size));
	}
	Cubes->AddInstances(All, false);
}

void FScrapDrawing::Update(AActor* Owner, USceneComponent* Body, const Scrap::Robot& Machine, bool bSolid)
{
	TMap<const Scrap::Part*, UInstancedStaticMeshComponent*> Kept;
	for (const Scrap::PartPtr& One : Machine.GetParts())
	{
		UInstancedStaticMeshComponent* Cubes = nullptr;
		if (!Drawn.RemoveAndCopyValue(One.get(), Cubes))
		{
			Cubes = ScrapShapes::MakeCubes(Owner, Body, One->Type, bSolid);
		}
		const FVector Middle = ScrapShapes::ToUnreal(One->Middle());
		Cubes->SetRelativeLocation(Middle);
		if (Cubes->GetInstanceCount() != static_cast<int32>(One->Cubes.size()))
		{
			TArray<FVector> Places;
			for (const Scrap::Cube& Cube : One->Cubes)
			{
				Places.Add(ScrapShapes::ToUnreal(Scrap::CellCentre(Cube.At)) - Middle);
			}
			ScrapShapes::SetCubes(Cubes, Places);
			ScrapModels::Show(Owner, Cubes, *One);
		}
		Kept.Add(One.get(), Cubes);
	}
	Clear();
	Drawn = MoveTemp(Kept);
}

void FScrapDrawing::Clear()
{
	for (const TPair<const Scrap::Part*, UInstancedStaticMeshComponent*>& Each : Drawn)
	{
		ScrapModels::Clear(Each.Value);
		Each.Value->DestroyComponent();
	}
	Drawn.Empty();
}
