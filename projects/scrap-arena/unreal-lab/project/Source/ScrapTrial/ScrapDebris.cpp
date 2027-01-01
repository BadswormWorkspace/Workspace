#include "ScrapDebris.h"

#include "Components/BoxComponent.h"
#include "Components/InstancedStaticMeshComponent.h"
#include "Engine/World.h"
#include "Rules/GameData.h"
#include "Rules/Robot.h"
#include "ScrapShapes.h"

namespace
{
	constexpr float FragmentSeconds = 4.0f;
	// salvage_marker.gd of the game.
	constexpr double MarkHeight = 60.0;
	constexpr double MarkTurn = 143.0;
}

AScrapDebris::AScrapDebris()
{
	PrimaryActorTick.bCanEverTick = true;
	PrimaryActorTick.bStartWithTickEnabled = false;
	PrimaryActorTick.TickGroup = TG_PostPhysics;
}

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
		if (Seconds > 0.0f)
		{
			// As cube_fragment.gd: it lands on the ground and nothing else meets it, shots included.
			Box->SetCollisionResponseToAllChannels(ECR_Ignore);
			Box->SetCollisionResponseToChannel(ECC_WorldStatic, ECR_Block);
		}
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

	TMap<const Scrap::PartType*, TArray<FVector>> ByType;
	for (const FScrapCube& Cube : Cubes)
	{
		const FVector Place = ScrapShapes::ToUnreal(Scrap::CellCentre(Cube.At)) - First;
		ByType.FindOrAdd(Cube.Type).Add(Place);
		Debris->Places.Add(Place);
	}
	for (const TPair<const Scrap::PartType*, TArray<FVector>>& Each : ByType)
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

TArray<AScrapDebris*> AScrapDebris::DropAll(UWorld* World, const FTransform& Pose, const Scrap::Lost& Off, const FVector& Velocity, const FVector& Push)
{
	for (const Scrap::BrokenCube& Cube : Off.Broken)
	{
		TArray<FScrapCube> Fragment;
		Fragment.Add(FScrapCube{ Cube.Type, Cube.At });
		Drop(World, Pose, Fragment, Velocity + Push, FragmentSeconds);
	}
	TArray<AScrapDebris*> Pieces;
	for (const Scrap::Loose& Group : Off.Groups)
	{
		TArray<FScrapCube> Cubes;
		FVector Middle = FVector::ZeroVector;
		for (const Scrap::PartPtr& One : Group.Parts)
		{
			for (const Scrap::Cube& Cube : One->Cubes)
			{
				Cubes.Add(FScrapCube{ &One->Type, Cube.At });
				Middle += ScrapShapes::ToUnreal(Scrap::CellCentre(Cube.At));
			}
		}
		// Away from the machine's middle, and a little up, as robot_body.gd does.
		const FVector Outwards = Cubes.IsEmpty() ? FVector::ZeroVector : (Middle / Cubes.Num() - FVector(0.0, 0.0, 100.0)).GetSafeNormal();
		Pieces.Add(Drop(World, Pose, Cubes, Velocity + Pose.TransformVector(Outwards) * 200.0 + FVector(0.0, 0.0, 200.0), 0.0f));
	}
	return Pieces;
}

void AScrapDebris::Offer(const Scrap::Yield& Gives)
{
	Offered = Gives;
	if (!Offered.IsWorthATrip() || Mark)
	{
		return;
	}
	Scrap::PartType Look;
	Look.Color = Offered.Parts.empty() ? Scrap::Rgb{ 1.0, 0.85, 0.25 } : Scrap::Rgb{ 0.3, 1.0, 0.55 };
	Mark = ScrapShapes::MakeCubes(this, GetRootComponent(), Look);
	Mark->SetUsingAbsoluteLocation(true);
	Mark->SetUsingAbsoluteRotation(true);
	Mark->SetCastShadow(false);
	ScrapShapes::SetCubes(Mark, { FVector::ZeroVector });
	SetActorTickEnabled(true);
	Tick(0.0f);
}

void AScrapDebris::Tick(float DeltaSeconds)
{
	Super::Tick(DeltaSeconds);
	if (!Mark)
	{
		return;
	}
	Seen += DeltaSeconds;
	FVector Middle = FVector::ZeroVector;
	double Top = -UE_BIG_NUMBER;
	for (const FVector& Place : Places)
	{
		const FVector At = GetActorTransform().TransformPosition(Place);
		Middle += At / Places.Num();
		Top = FMath::Max(Top, At.Z);
	}
	// A cube on one corner, turning.
	const FQuat OnItsCorner = FQuat(FVector::ForwardVector, FMath::DegreesToRadians(45.0)) * FQuat(FVector::RightVector, FMath::DegreesToRadians(35.26));
	Mark->SetWorldLocationAndRotation(FVector(Middle.X, Middle.Y, Top + MarkHeight), FQuat(FVector::UpVector, FMath::DegreesToRadians(Seen * MarkTurn)) * OnItsCorner);
}

FVector AScrapDebris::Nearest(const FVector& To) const
{
	FVector Best = GetActorLocation();
	for (const FVector& Place : Places)
	{
		const FVector At = GetActorTransform().TransformPosition(Place);
		if (FVector::DistSquared2D(At, To) < FVector::DistSquared2D(Best, To))
		{
			Best = At;
		}
	}
	return Best;
}

double AScrapDebris::Lowest() const
{
	double Low = UE_BIG_NUMBER;
	for (const FVector& Place : Places)
	{
		Low = FMath::Min(Low, GetActorTransform().TransformPosition(Place).Z);
	}
	return Low;
}
