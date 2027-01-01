#include "ScrapShots.h"

#include "Components/InstancedStaticMeshComponent.h"
#include "Components/PrimitiveComponent.h"
#include "Engine/StaticMesh.h"
#include "Engine/World.h"
#include "Rules/GameData.h"
#include "ScrapDebris.h"
#include "ScrapShapes.h"
#include "ScrapTank.h"

namespace
{
	// Wider than the gap left between two cubes to tell them apart, in cm.
	constexpr float ShotRadius = 3.0f;
	constexpr double BallSize = 0.24;
}

AScrapShots::AScrapShots()
{
	PrimaryActorTick.bCanEverTick = true;
	Balls = CreateDefaultSubobject<UInstancedStaticMeshComponent>(TEXT("Balls"));
	Balls->SetMobility(EComponentMobility::Movable);
	Balls->SetCollisionProfileName(TEXT("NoCollision"));
	Balls->SetCastShadow(false);
	SetRootComponent(Balls);
}

void AScrapShots::Fire(const FVector& From, const FVector& Direction, const Scrap::PartType& Gun, const AActor* Shooter)
{
	if (!Balls->GetStaticMesh())
	{
		Balls->SetStaticMesh(LoadObject<UStaticMesh>(nullptr, TEXT("/Engine/BasicShapes/Sphere.Sphere")));
		Balls->SetMaterial(0, ScrapShapes::Paint(Balls, Scrap::Rgb{ 1.0, 0.72, 0.2 }));
	}
	FShot Shot;
	Shot.At = From;
	Shot.Velocity = Direction.GetSafeNormal() * Gun.ShotSpeed * 100.0;
	Shot.Blow = Gun.Damage * (1.0 - Gun.BlastShare);
	Shot.Blast = Gun.Damage * Gun.BlastShare;
	Shot.Shooter = Shooter;
	Shots.Add(Shot);
	++Fired;
}

void AScrapShots::Clear()
{
	Shots.Empty();
	Balls->ClearInstances();
}

void AScrapShots::Tick(float DeltaSeconds)
{
	Super::Tick(DeltaSeconds);
	const int32 Before = Shots.Num();
	Shots.RemoveAll([&](FShot& Shot) { return !Fly(Shot, DeltaSeconds); });
	if (Before == 0)
	{
		return;
	}
	TArray<FTransform> Places;
	for (const FShot& Shot : Shots)
	{
		Places.Add(FTransform(FQuat::Identity, Shot.At, FVector(BallSize)));
	}
	Balls->ClearInstances();
	Balls->AddInstances(Places, false, true);
}

/** One frame of its flight. False once it has landed or flown for long enough. */
bool AScrapShots::Fly(FShot& Shot, double Seconds)
{
	const FVector To = Shot.At + Shot.Velocity * Seconds;
	FHitResult Hit;
	FCollisionQueryParams Ignore(SCENE_QUERY_STAT(ScrapShot), false, Shot.Shooter.Get());
	if (GetWorld()->SweepSingleByChannel(Hit, Shot.At, To, FQuat::Identity, ECC_Visibility, FCollisionShape::MakeSphere(ShotRadius), Ignore))
	{
		if (AScrapTank* Tank = Cast<AScrapTank>(Hit.GetActor()))
		{
			++Struck;
			Tank->Strike(Hit.ImpactPoint, Shot.Velocity, Shot.Blow, Shot.Blast);
		}
		else if (Cast<AScrapDebris>(Hit.GetActor()))
		{
			++Stopped;
			UPrimitiveComponent* Piece = Cast<UPrimitiveComponent>(Hit.GetActor()->GetRootComponent());
			Piece->AddImpulseAtLocation(Shot.Velocity * Scrap::Data::ImpulsePerSpeed, Hit.ImpactPoint);
		}
		return false;
	}
	Shot.At = To;
	Shot.Age += Seconds;
	return Shot.Age < Scrap::Data::Lifetime;
}
