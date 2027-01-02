#include "ScrapBuilding.h"

#include "Components/InstancedStaticMeshComponent.h"
#include "Components/SceneComponent.h"
#include "Engine/World.h"
#include "Materials/MaterialInterface.h"
#include "PhysicalMaterials/PhysicalMaterial.h"
#include "Rules/GameData.h"
#include "Rules/PieceData.h"
#include "ScrapPiece.h"
#include "ScrapShapes.h"

#include <algorithm>

namespace
{
	// cube_fragment.gd of the game.
	constexpr double ChipSeconds = 4.0;
	constexpr double ChipShrinks = 0.6;
	constexpr double ChipSide = 0.8; // of a cube
	constexpr double ChipGravity = 980.0;
	// The most steps of the game it makes up for in one frame.
	constexpr double MostSteps = 4.0;

	/** The trial's own colors: the game's are in its models. */
	Scrap::Rgb ColorOf(char Letter)
	{
		switch (Letter)
		{
		case 'g': return { 0.55, 0.75, 0.82 };
		case 'w': return { 0.5, 0.36, 0.22 };
		case 'b': return { 0.55, 0.27, 0.18 };
		case 'm': return { 0.45, 0.42, 0.38 };
		case 's': return { 0.3, 0.34, 0.4 };
		case 'a': return { 0.2, 0.2, 0.21 };
		default: return { 0.62, 0.61, 0.58 };
		}
	}
}

AScrapBuilding::AScrapBuilding()
{
	PrimaryActorTick.bCanEverTick = true;
	PrimaryActorTick.TickGroup = TG_PostPhysics;
	SetRootComponent(CreateDefaultSubobject<USceneComponent>(TEXT("Root")));
}

UMaterialInterface* AScrapBuilding::GetPaint(char Letter)
{
	TObjectPtr<UMaterialInterface>& Paint = Paints.FindOrAdd(static_cast<uint8>(Letter));
	if (!Paint)
	{
		Paint = ScrapShapes::Paint(this, ColorOf(Letter));
	}
	return Paint;
}

UPhysicalMaterial* AScrapBuilding::GetSurface()
{
	if (!Surface)
	{
		// As the game's bodies, which have no material of their own: friction 1, no bounce.
		Surface = NewObject<UPhysicalMaterial>(this);
		Surface->Friction = 1.0f;
		Surface->StaticFriction = 1.0f;
		Surface->Restitution = 0.0f;
		Surface->bOverrideFrictionCombineMode = true;
		Surface->FrictionCombineMode = EFrictionCombineMode::Max;
		Surface->bOverrideRestitutionCombineMode = true;
		Surface->RestitutionCombineMode = EFrictionCombineMode::Min;
	}
	return Surface;
}

void AScrapBuilding::Build(const std::vector<Scrap::PlacedPiece>& Placed)
{
	for (const TPair<int32, TObjectPtr<AScrapPiece>>& Each : Bodies)
	{
		Each.Value->Destroy();
	}
	Bodies.Empty();
	Flying.Empty();
	Fallen.Empty();
	Blows.clear();
	LastStrikes.Empty();
	Scatter.Initialize(1);
	Clock = 0.0;
	Waiting = 0.0;
	TimedOut = 0;
	Rules = MakeUnique<Scrap::Structure>(Placed);
	for (const auto& [Id, One] : Rules->GetPieces())
	{
		Bodies.Add(Id, AScrapPiece::Make(*this, One));
	}
}

void AScrapBuilding::Sync() const
{
	for (const TPair<int32, TObjectPtr<AScrapPiece>>& Each : Bodies)
	{
		Each.Value->Sync();
	}
}

void AScrapBuilding::Strike(const AScrapPiece& On, const FVector& At, const FVector& Velocity, double Damage)
{
	Sync();
	const Scrap::PiecePtr One = On.GetPiece();
	if (const TObjectPtr<AScrapPiece>* Body = Bodies.Find(One->Id); Body && (*Body)->IsLoose())
	{
		// At its middle, where the game pushes it where it was hit.
		(*Body)->Push(Velocity * Scrap::Data::ImpulsePerSpeed / FMath::Max(One->Mass(), 1.0));
	}
	Scrap::Changes Out;
	Rules->Strike({ Scrap::Blow{ One, ScrapShapes::ToGame(At), ScrapShapes::ToGame(Velocity), Damage } }, Out);
	Apply(Out);
}

void AScrapBuilding::BlastAt(const FVector& Middle, const Scrap::Explosion& Of, const FVector& Along)
{
	Sync();
	for (const TPair<int32, TObjectPtr<AScrapPiece>>& Each : Bodies)
	{
		const FVector Off = Each.Value->GetCentre() - Middle;
		const double Speed = Each.Value->IsLoose() ? Of.PushAt(Off.Size() / 100.0) : 0.0;
		if (Speed > 0.0)
		{
			Each.Value->Push(Off.GetSafeNormal() * Speed * 100.0);
		}
	}
	Scrap::Changes Out;
	Rules->Blast(ScrapShapes::ToGame(Middle), Of, ScrapShapes::ToGame(Along), Out);
	Apply(Out);
}

void AScrapBuilding::StrikeAll(const std::vector<Scrap::Blow>& All)
{
	Sync();
	Scrap::Changes Out;
	Rules->Strike(All, Out);
	Apply(Out);
}

void AScrapBuilding::Crush(const AScrapPiece& By, const AScrapPiece& On, const FVector& At)
{
	const FVector Velocity = By.GetStrikeSpeed(At);
	const double Damage = Scrap::CrushDamage(By.GetPiece()->Mass(), Velocity.Size() / 100.0);
	const FIntPoint Who(By.GetPiece()->Id, On.GetPiece()->Id);
	const double* Last = LastStrikes.Find(Who);
	if (Damage <= 0.0 || (Last && Clock - *Last < Scrap::Data::StrikeCooldown))
	{
		return;
	}
	LastStrikes.Add(Who, Clock);
	Blows.push_back(Scrap::Blow{ On.GetPiece(), ScrapShapes::ToGame(At), ScrapShapes::ToGame(Velocity), Damage });
}

void AScrapBuilding::NudgeWhenFalls(const std::string& Floor, const FVector& Speed)
{
	NudgeFloor = Floor;
	Nudge = Speed;
}

void AScrapBuilding::Tick(float DeltaSeconds)
{
	Super::Tick(DeltaSeconds);
	if (!Rules)
	{
		return;
	}
	Clock += DeltaSeconds;
	Sync();
	for (const TPair<int32, TObjectPtr<AScrapPiece>>& Each : Bodies)
	{
		if (Each.Value->IsLoose())
		{
			Each.Value->Step(DeltaSeconds);
			const Scrap::PiecePtr& One = Each.Value->GetPiece();
			if (const double Damage = Each.Value->Falling.TakeLanding(One->Mass()); Damage > 0.0)
			{
				Rules->Land(One, Damage);
			}
		}
		else
		{
			Each.Value->StopVehicleWhenClear();
		}
	}
	Scrap::Changes Out;
	if (!Blows.empty())
	{
		Rules->Strike(Blows, Out);
		Blows.clear();
	}
	// One piece breaks for each step of the game, whatever the frame rate.
	Waiting = FMath::Min(Waiting + DeltaSeconds * Scrap::Data::Hertz, MostSteps);
	for (; Waiting > 0.999; Waiting -= 1.0)
	{
		Rules->BreakLanded(Out);
	}
	Waiting = FMath::Max(Waiting, 0.0);
	Apply(Out);
	Settle();
	Fly(DeltaSeconds);
}

void AScrapBuilding::Remake(const Scrap::PiecePtr& One, const FVector& Velocity, const FVector& Spin, const Scrap::Fall& So, const TSet<int32>& Under)
{
	if (const TObjectPtr<AScrapPiece>* Before = Bodies.Find(One->Id))
	{
		(*Before)->Destroy();
		Bodies.Remove(One->Id);
	}
	if (One->Count == 0)
	{
		return;
	}
	AScrapPiece* Made = AScrapPiece::Make(*this, One);
	Bodies.Add(One->Id, Made);
	if (Made->IsLoose())
	{
		Made->Launch(Velocity, Spin, So);
	}
	else
	{
		Made->Under = Under;
	}
}

void AScrapBuilding::Apply(const Scrap::Changes& Out)
{
	// All is read before anything is made anew.
	struct FAgain
	{
		Scrap::PiecePtr One;
		FVector Velocity = FVector::ZeroVector;
		FVector Spin = FVector::ZeroVector;
		Scrap::Fall Falling;
		TSet<int32> Under;
	};
	TArray<FAgain> All;
	for (const Scrap::PiecePtr& One : Out.Touched)
	{
		// A part goes on as what it came off: that may itself be new.
		int32 From = One->Id;
		for (auto Came = Out.CameOff.find(From); !Bodies.Contains(From) && Came != Out.CameOff.end(); Came = Out.CameOff.find(From))
		{
			From = Came->second;
		}
		FAgain Again;
		Again.One = One;
		if (const TObjectPtr<AScrapPiece>* Before = Bodies.Find(From))
		{
			Again.Under = (*Before)->Under;
			if ((*Before)->IsLoose())
			{
				Again.Velocity = (*Before)->GetSpeedAt(ScrapShapes::ToUnreal(One->Place.ToWorld(One->Centre())));
				Again.Spin = (*Before)->GetSpin();
				Again.Falling = From == One->Id ? (*Before)->Falling : (*Before)->Falling.ForPart();
			}
		}
		All.Add(Again);
	}
	const auto Falls = [&Out](const auto& Which) { return std::any_of(Out.Fell.begin(), Out.Fell.end(), Which); };
	if (!NudgeFloor.empty() && Falls([this](const Scrap::PiecePtr& One) { return One->Name == NudgeFloor; }))
	{
		for (FAgain& Each : All)
		{
			if (Each.One->Count > 0 && Falls([&Each](const Scrap::PiecePtr& One) { return One == Each.One; }))
			{
				Each.Velocity += Nudge;
				++Nudged;
			}
		}
		NudgeFloor.clear();
	}
	for (const FAgain& Each : All)
	{
		Remake(Each.One, Each.Velocity, Each.Spin, Each.Falling, Each.Under);
	}
	for (const Scrap::PiecePtr& One : Out.Fell)
	{
		Fallen.Add(FScrapFallen{ Clock, ScrapShapes::Words(One->Name) });
	}
	Wake(Out.Weakened);

	for (const Scrap::Chip& Each : Out.Chips)
	{
		FFlying Chip;
		Chip.At = ScrapShapes::ToUnreal(Each.At);
		Chip.Velocity = ScrapShapes::ToUnreal(Each.Along) * Scrap::Data::FragmentSpeed
			+ FVector(Scatter.FRandRange(-100.0, 100.0), Scatter.FRandRange(-100.0, 100.0), Scatter.FRandRange(150.0, 300.0));
		Chip.Axis = Scatter.GetUnitVector();
		Chip.Spin = Scatter.FRandRange(0.0, 8.0);
		Chip.Letter = Each.Letter;
		Flying.Add(Chip);
	}
	if (const int32 TooMany = Flying.Num() - static_cast<int32>(Scrap::Data::MaxAlive); TooMany > 0)
	{
		Flying.RemoveAt(0, TooMany);
	}
}

void AScrapBuilding::Wake(const std::set<int>& Weakened)
{
	TArray<int32> Gone;
	for (const int Id : Weakened)
	{
		Gone.Add(Id);
	}
	for (int32 Index = 0; Index < Gone.Num(); ++Index)
	{
		TArray<Scrap::PiecePtr> OnIt;
		for (const TPair<int32, TObjectPtr<AScrapPiece>>& Each : Bodies)
		{
			if (Each.Value->GetPiece()->bStill && Each.Value->Under.Contains(Gone[Index]))
			{
				OnIt.Add(Each.Value->GetPiece());
			}
		}
		for (const Scrap::PiecePtr& One : OnIt)
		{
			One->bStill = false;
			Remake(One, FVector::ZeroVector, FVector::ZeroVector, Scrap::Fall(), {});
			Gone.Add(One->Id);
		}
	}
}

void AScrapBuilding::Settle()
{
	struct FDone
	{
		Scrap::PiecePtr One;
		TSet<int32> Under;
	};
	TArray<FDone> Done;
	std::set<int> Moving;
	for (const TPair<int32, TObjectPtr<AScrapPiece>>& Each : Bodies)
	{
		const AScrapPiece& Body = *Each.Value;
		if (!Body.IsLoose())
		{
			continue;
		}
		if (Body.Falling.IsAtRest() || Body.Falling.IsOutOfTime())
		{
			TimedOut += Body.Falling.IsAtRest() ? 0 : 1;
			Done.Add(FDone{ Body.GetPiece(), Body.FindUnder() });
		}
		else if (Body.GetSpeedAt(Body.GetCentre()).Size() > Scrap::Data::MaxFreezeSpeed * 100.0)
		{
			Moving.insert(Each.Key);
		}
	}
	for (const FDone& Each : Done)
	{
		Each.One->bStill = true;
		Remake(Each.One, FVector::ZeroVector, FVector::ZeroVector, Scrap::Fall(), Each.Under);
	}
	Wake(Moving);
}

double AScrapBuilding::Lowest() const
{
	double Low = UE_BIG_NUMBER;
	for (const TPair<int32, TObjectPtr<AScrapPiece>>& Each : Bodies)
	{
		const Scrap::Piece& One = *Each.Value->GetPiece();
		for (int32 Index = 0; !One.bStands && Index < static_cast<int32>(One.Health.size()); ++Index)
		{
			if (One.Has(Index))
			{
				Low = FMath::Min(Low, One.Place.ToWorld(One.Middle(Index)).Y * 100.0);
			}
		}
	}
	return Low;
}

/** The chips fall to flat ground, lie there and shrink away. */
void AScrapBuilding::Fly(double Seconds)
{
	const double Side = Scrap::Data::CellSize * ChipSide;
	TMap<uint8, TArray<FTransform>> Places;
	for (FFlying& Chip : Flying)
	{
		Chip.Age += Seconds;
		Chip.Velocity.Z -= ChipGravity * Seconds;
		Chip.At += Chip.Velocity * Seconds;
		if (Chip.At.Z < Side * 50.0)
		{
			Chip.At.Z = Side * 50.0;
			Chip.Velocity = FVector::ZeroVector;
			Chip.Spin = 0.0;
			Chip.Axis = FVector::UpVector;
		}
		const double Left = FMath::Clamp((ChipSeconds - Chip.Age) / ChipShrinks, 0.01, 1.0);
		Places.FindOrAdd(static_cast<uint8>(Chip.Letter)).Add(FTransform(FQuat(Chip.Axis, Chip.Spin * Chip.Age), Chip.At, FVector(Side * Left)));
	}
	Flying.RemoveAll([](const FFlying& Chip) { return Chip.Age >= ChipSeconds; });
	for (const TPair<uint8, TArray<FTransform>>& Each : Places)
	{
		TObjectPtr<UInstancedStaticMeshComponent>& Cubes = ChipCubes.FindOrAdd(Each.Key);
		if (!Cubes)
		{
			Cubes = ScrapShapes::MakeCubes(this, GetRootComponent(), GetPaint(static_cast<char>(Each.Key)));
		}
	}
	for (const TPair<uint8, TObjectPtr<UInstancedStaticMeshComponent>>& Each : ChipCubes)
	{
		const TArray<FTransform>* Has = Places.Find(Each.Key);
		if (Each.Value->GetInstanceCount() > 0)
		{
			Each.Value->ClearInstances();
		}
		if (Has)
		{
			Each.Value->AddInstances(*Has, false, true);
		}
	}
}
