#include "ScrapPiece.h"

#include "Components/BoxComponent.h"
#include "Components/InstancedStaticMeshComponent.h"
#include "Engine/OverlapResult.h"
#include "Engine/World.h"
#include "Rules/PieceData.h"
#include "ScrapBuilding.h"
#include "ScrapShapes.h"

namespace
{
	// Godot's own, which the game does not change.
	constexpr float GodotDamping = 0.1f;
	// How many frames a strike may be late.
	constexpr int32 MomentsKept = 3;
}

AScrapPiece* AScrapPiece::Make(AScrapBuilding& Home, const Scrap::PiecePtr& Of)
{
	AScrapPiece* Made = Home.GetWorld()->SpawnActor<AScrapPiece>();
	Made->Building = &Home;
	Made->Piece = Of;
	Made->bLoose = !Of->bStands && !Of->bStill;
	const FTransform Place = ScrapShapes::ToUnreal(Of->Place);
	// Small rubble lies there for other rubble only.
	const bool bSmall = Of->bStill && Of->LongestSide() < Scrap::Data::SmallDebris;
	UBoxComponent* Body = nullptr;
	for (const Scrap::Box& Each : Of->Cover())
	{
		const FVector Middle = ScrapShapes::ToUnreal((Each.Low + Each.High) * 0.5);
		UBoxComponent* Box = NewObject<UBoxComponent>(Made);
		Box->InitBoxExtent(ScrapShapes::ToUnreal((Each.High - Each.Low) * 0.5).GetAbs());
		Box->SetCollisionProfileName(Made->bLoose ? TEXT("PhysicsActor") : TEXT("BlockAll"));
		Box->SetGenerateOverlapEvents(false);
		Box->SetPhysMaterialOverride(Home.GetSurface());
		if (Made->bLoose)
		{
			Box->SetCollisionResponseToChannel(ECC_Pawn, ECR_Ignore);
			Box->SetNotifyRigidBodyCollision(true);
		}
		if (!Of->bStands)
		{
			Box->SetCollisionResponseToChannel(ECC_Camera, ECR_Ignore);
		}
		if (bSmall)
		{
			Box->SetCollisionObjectType(ECC_WorldDynamic);
			Box->SetCollisionResponseToAllChannels(ECR_Ignore);
			Box->SetCollisionResponseToChannel(ECC_PhysicsBody, ECR_Block);
		}
		if (Body)
		{
			Box->SetupAttachment(Body);
			Box->SetRelativeLocation(Middle - Made->First);
		}
		else
		{
			Body = Box;
			Made->First = Middle;
			Made->SetRootComponent(Body);
			Body->SetWorldLocationAndRotation(Place.TransformPosition(Middle), Place.GetRotation());
			if (Made->bLoose)
			{
				Body->BodyInstance.bSimulatePhysics = true;
				Body->BodyInstance.LinearDamping = GodotDamping;
				Body->BodyInstance.AngularDamping = GodotDamping;
			}
		}
		Box->RegisterComponent();
		Made->Boxes.Add(Box);
	}
	if (!Body)
	{
		return Made;
	}
	if (Made->bLoose)
	{
		Body->SetMassOverrideInKg(NAME_None, static_cast<float>(FMath::Max(Of->Mass(), 1.0)), true);
	}
	else if (Of->bStill && !bSmall)
	{
		Made->bLetsVehicleOut = true;
		for (UBoxComponent* Box : Made->Boxes)
		{
			Box->SetCollisionResponseToChannel(ECC_Pawn, ECR_Ignore);
		}
		Made->StopVehicleWhenClear();
	}

	TMap<uint8, TArray<FVector>> ByLetter;
	for (int32 Index = 0; Index < static_cast<int32>(Of->Health.size()); ++Index)
	{
		if (Of->Has(Index))
		{
			ByLetter.FindOrAdd(static_cast<uint8>(Of->LetterOf(Index))).Add(ScrapShapes::ToUnreal(Of->Middle(Index)) - Made->First);
		}
	}
	for (const TPair<uint8, TArray<FVector>>& Each : ByLetter)
	{
		ScrapShapes::SetCubes(ScrapShapes::MakeCubes(Made, Body, Home.GetPaint(static_cast<char>(Each.Key))), Each.Value);
	}
	return Made;
}

FVector AScrapPiece::GetCentre() const
{
	return Boxes.IsEmpty() ? GetActorLocation() : bLoose ? Boxes[0]->GetCenterOfMass() : ScrapShapes::ToUnreal(Piece->Place.ToWorld(Piece->Centre()));
}

FVector AScrapPiece::GetSpeedAt(const FVector& Place) const
{
	return bLoose ? Boxes[0]->GetPhysicsLinearVelocityAtPoint(Place) : FVector::ZeroVector;
}

FVector AScrapPiece::GetSpin() const
{
	return bLoose ? Boxes[0]->GetPhysicsAngularVelocityInRadians() : FVector::ZeroVector;
}

void AScrapPiece::Launch(const FVector& Velocity, const FVector& Spin, const Scrap::Fall& So)
{
	Falling = So;
	Boxes[0]->SetPhysicsLinearVelocity(Velocity);
	Boxes[0]->SetPhysicsAngularVelocityInRadians(Spin);
}

void AScrapPiece::Push(const FVector& More)
{
	Boxes[0]->SetPhysicsLinearVelocity(More, true);
	Falling.SendUp(More.Z / 100.0);
}

void AScrapPiece::Sync() const
{
	if (bLoose)
	{
		const FQuat Turned = Boxes[0]->GetComponentQuat();
		Piece->Place = ScrapShapes::ToGame(FTransform(Turned, Boxes[0]->GetComponentLocation() - Turned.RotateVector(First)));
	}
}

void AScrapPiece::Step(double Seconds)
{
	FVector Velocity = Boxes[0]->GetPhysicsLinearVelocity();
	const double Up = Falling.LimitUp(Seconds, Velocity.Z / 100.0) * 100.0;
	if (Up < Velocity.Z - 0.01)
	{
		Velocity.Z = Up;
		Boxes[0]->SetPhysicsLinearVelocity(Velocity);
	}
	const FVector Spin = GetSpin();
	Falling.Step(Seconds, Velocity.Size() / 100.0, Spin.Size());
	Past.Add(FMoment{ GetCentre(), Velocity, Spin });
	if (Past.Num() > MomentsKept)
	{
		Past.RemoveAt(0);
	}
}

FVector AScrapPiece::GetStrikeSpeed(const FVector& Place) const
{
	FVector Fastest = FVector::ZeroVector;
	for (const FMoment& Each : Past)
	{
		const FVector Here = Each.Velocity + FVector::CrossProduct(Each.Spin, Place - Each.Centre);
		Fastest = Here.SizeSquared() > Fastest.SizeSquared() ? Here : Fastest;
	}
	return Fastest;
}

TSet<int32> AScrapPiece::FindUnder() const
{
	TSet<int32> Found;
	FCollisionObjectQueryParams Anything;
	Anything.AddObjectTypesToQuery(ECC_WorldStatic);
	Anything.AddObjectTypesToQuery(ECC_WorldDynamic);
	Anything.AddObjectTypesToQuery(ECC_PhysicsBody);
	const FCollisionQueryParams Ignore(SCENE_QUERY_STAT(ScrapUnder), false, this);
	for (const UBoxComponent* Box : Boxes)
	{
		// A little narrower, or it would rest on what stands beside it.
		const FVector Extent = (Box->GetUnscaledBoxExtent() - FVector(1.0)).ComponentMax(FVector(1.0));
		TArray<FOverlapResult> Near;
		GetWorld()->OverlapMultiByObjectType(Near, Box->GetComponentLocation() - FVector(0.0, 0.0, Scrap::Data::RestProbe * 100.0), Box->GetComponentQuat(), Anything,
			FCollisionShape::MakeBox(Extent), Ignore);
		for (const FOverlapResult& Each : Near)
		{
			if (const AScrapPiece* Other = Cast<AScrapPiece>(Each.GetActor()))
			{
				Found.Add(Other->Piece->Id);
			}
		}
	}
	return Found;
}

void AScrapPiece::StopVehicleWhenClear()
{
	if (!bLetsVehicleOut)
	{
		return;
	}
	for (const UBoxComponent* Box : Boxes)
	{
		if (GetWorld()->OverlapAnyTestByObjectType(Box->GetComponentLocation(), Box->GetComponentQuat(), FCollisionObjectQueryParams(ECC_Pawn), FCollisionShape::MakeBox(Box->GetUnscaledBoxExtent())))
		{
			return;
		}
	}
	for (UBoxComponent* Box : Boxes)
	{
		Box->SetCollisionResponseToChannel(ECC_Pawn, ECR_Block);
	}
	bLetsVehicleOut = false;
}

void AScrapPiece::NotifyHit(UPrimitiveComponent* MyComp, AActor* Other, UPrimitiveComponent* OtherComp, bool bSelfMoved, FVector HitLocation, FVector HitNormal, FVector NormalImpulse, const FHitResult& Hit)
{
	Super::NotifyHit(MyComp, Other, OtherComp, bSelfMoved, HitLocation, HitNormal, NormalImpulse, Hit);
	const AScrapPiece* Victim = Cast<AScrapPiece>(Other);
	if (bLoose && Building && Victim && Victim->Piece->bStands)
	{
		Building->Crush(*this, *Victim, HitLocation);
	}
}
