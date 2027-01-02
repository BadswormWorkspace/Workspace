#include "ScrapShots.h"

#include "Components/InstancedStaticMeshComponent.h"
#include "Components/PrimitiveComponent.h"
#include "Engine/StaticMesh.h"
#include "Engine/World.h"
#include "Rules/GameData.h"
#include "ScrapBuilding.h"
#include "ScrapCrowd.h"
#include "ScrapDebris.h"
#include "ScrapFirstScene.h"
#include "ScrapGameMode.h"
#include "ScrapPiece.h"
#include "ScrapShapes.h"
#include "ScrapTank.h"
#include "ScrapVehicle.h"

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
	Shot.Blast = Scrap::Explosion{ Gun.BlastRadius, Gun.Damage * Gun.BlastShare, Gun.BlastPush };
	Shot.Shooter = Shooter;
	Shots.Add(Shot);
	++Fired;
	if (FScrapFirstScene* First = GetWorld()->GetAuthGameMode<AScrapGameMode>()->GetFirstScene())
	{
		First->Rules.Fire(ScrapShapes::ToGame(From), ScrapShapes::ToGame(Direction.GetSafeNormal()));
	}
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
	const AScrapGameMode& Mode = *GetWorld()->GetAuthGameMode<AScrapGameMode>();
	const bool bLands = GetWorld()->SweepSingleByChannel(Hit, Shot.At, To, FQuat::Identity, ECC_Visibility, FCollisionShape::MakeSphere(ShotRadius), Ignore);
	// What a vehicle is made of is only in its rules: they say whether the shot meets it first.
	if (Mode.GetCrowd() && Mode.GetCrowd()->Strike(Shot.At, To, bLands ? Hit.Time : 1.0, Shot.Blow, Shot.Blast.Damage, Shot.Shooter.Get()))
	{
		++Struck;
		return false;
	}
	if (AScrapVehicle* Target = Mode.GetTarget())
	{
		Scrap::Entry Where;
		if (Target != Shot.Shooter.Get() && Target->Meets(Shot.At, To, Where) && (!bLands || Where.Share < Hit.Time))
		{
			++Struck;
			++Landed;
			LastMet = Target;
			Target->Strike(Where, Shot.Velocity.GetSafeNormal(), Shot.Blow, Shot.Blast.Damage);
			return false;
		}
	}
	if (bLands)
	{
		++Landed;
		LastMet = Hit.GetActor();
		AScrapBuilding* Building = Mode.GetBuilding();
		FScrapFirstScene* First = Mode.GetFirstScene();
		const Scrap::Vec Where = ScrapShapes::ToGame(Hit.ImpactPoint);
		if (First && !Cast<AScrapTank>(Hit.GetActor()))
		{
			using Scrap::FirstScene::Surface;
			// Pillars and walls stand on the ground, which is at 0.
			First->Rules.Land(Cast<AScrapDebris>(Hit.GetActor()) ? Surface::Loose : Where.Y < 0.02 ? Surface::Ground : Surface::Structure, Where);
		}
		if (AScrapTank* Tank = Cast<AScrapTank>(Hit.GetActor()))
		{
			++Struck;
			const Scrap::Lost Off = Tank->Strike(Hit.ImpactPoint, Shot.Velocity, Shot.Blow, Shot.Blast.Damage);
			if (First)
			{
				First->Rules.Strike(*Tank->GetMachine(), Off, Where);
			}
		}
		else if (Cast<AScrapDebris>(Hit.GetActor()))
		{
			++Stopped;
			UPrimitiveComponent* Piece = Cast<UPrimitiveComponent>(Hit.GetActor()->GetRootComponent());
			Piece->AddImpulseAtLocation(Shot.Velocity * Scrap::Data::ImpulsePerSpeed, Hit.ImpactPoint);
		}
		else if (const AScrapPiece* Wall = Cast<AScrapPiece>(Hit.GetActor()); Wall && Building)
		{
			Building->Strike(*Wall, Hit.ImpactPoint, Shot.Velocity, Shot.Blow);
		}
		// After the hit, and wherever it landed.
		if (Building && Shot.Blast.Damage > 0.0)
		{
			Building->BlastAt(Hit.ImpactPoint, Shot.Blast, Shot.Velocity);
		}
		return false;
	}
	Shot.At = To;
	Shot.Age += Seconds;
	return Shot.Age < Scrap::Data::Lifetime;
}
