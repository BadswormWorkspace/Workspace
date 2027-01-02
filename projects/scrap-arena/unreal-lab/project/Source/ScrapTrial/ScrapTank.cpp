#include "ScrapTank.h"

#include "Components/SceneComponent.h"
#include "Rules/GameData.h"
#include "ScrapDebris.h"

namespace
{
	// robot_body.gd: how fast a broken cube leaves along the shot, in cm/s.
	constexpr double FragmentPush = 300.0;
}

AScrapTank::AScrapTank()
{
	Body = CreateDefaultSubobject<USceneComponent>(TEXT("Body"));
	SetRootComponent(Body);
}

void AScrapTank::Build(const FTransform& Place)
{
	Drawing.Clear();
	Machine = MakeUnique<Scrap::Robot>(Scrap::Data::Tank);
	GroundZ = Place.GetLocation().Z;
	SetActorTransform(Place);
	Drawing.Update(this, Body, *Machine, true);
}

Scrap::Lost AScrapTank::Strike(const FVector& Point, const FVector& Direction, double Blow, double Blast)
{
	const FTransform Pose = GetActorTransform();
	const Scrap::Vec At = ScrapShapes::ToGame(Pose.InverseTransformPosition(Point));
	const Scrap::Vec Along = ScrapShapes::ToGame(Pose.InverseTransformVector(Direction));
	Scrap::Lost Off;
	Machine->Hit(At, Along, Blow, Off);
	if (Blast > 0.0)
	{
		Machine->Hit(At, Along, Blast, Off);
	}
	if (Off.Broken.empty() && Off.Groups.empty())
	{
		return Off;
	}
	// First out of its way, then loose.
	Drawing.Update(this, Body, *Machine, true);
	const TArray<AScrapDebris*> Pieces = AScrapDebris::DropAll(GetWorld(), Pose, Off, FVector::ZeroVector, Direction.GetSafeNormal() * FragmentPush);
	for (int32 Index = 0; Index < Pieces.Num(); ++Index)
	{
		if (Pieces[Index])
		{
			Pieces[Index]->Offer(Scrap::Settle(Off.Groups[Index]), bMarksPieces);
		}
	}
	if (Machine->IsAlive())
	{
		// Without its tracks it stands on what is left.
		FVector Here = Pose.GetLocation();
		Here.Z = GroundZ - Machine->Bounds(false).Low.Y * 100.0;
		SetActorLocation(Here);
	}
	return Off;
}

bool AScrapTank::FindCube(const std::string& Type, const FVector& From, FVector& Out) const
{
	bool bFound = false;
	for (const Scrap::PartPtr& One : Machine->GetParts())
	{
		if (One->Type.Id != Type)
		{
			continue;
		}
		for (const Scrap::Cube& Cube : One->Cubes)
		{
			const FVector At = GetActorTransform().TransformPosition(ScrapShapes::ToUnreal(Scrap::CellCentre(Cube.At)));
			if (!bFound || FVector::DistSquared(At, From) < FVector::DistSquared(Out, From))
			{
				Out = At;
				bFound = true;
			}
		}
	}
	return bFound;
}
