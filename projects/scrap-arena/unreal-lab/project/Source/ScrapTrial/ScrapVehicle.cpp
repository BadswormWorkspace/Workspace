#include "ScrapVehicle.h"

#include "Camera/CameraComponent.h"
#include "Components/BoxComponent.h"
#include "Components/InstancedStaticMeshComponent.h"
#include "Engine/World.h"
#include "EngineUtils.h"
#include "GameFramework/PlayerController.h"
#include "GameFramework/PlayerInput.h"
#include "GameFramework/SpringArmComponent.h"
#include "HAL/PlatformMisc.h"
#include "InputCoreTypes.h"
#include "Rules/GameData.h"
#include "ScrapDebris.h"
#include "ScrapShapes.h"

namespace
{
	constexpr double StepSeconds = 1.0 / Scrap::Data::Hertz;
	constexpr double Gravity = 980.0;
	// The box stays off the ground, so that the ground never stops it.
	constexpr double Clearance = 10.0;
	// The longest pause it makes up for, in seconds.
	constexpr double LongestPause = 0.25;
	constexpr float FragmentSeconds = 8.0f;
	// camera_rig.gd of the game.
	constexpr double MouseSensitivity = 0.0025;
	constexpr double MinPitch = -55.0;
	constexpr double MaxPitch = 25.0;
	constexpr double FirstPitch = -15.0;
	constexpr double ArmLength = 700.0;
	constexpr double LeastPivot = 300.0;
	constexpr double OverTop = 140.0;
	constexpr double UprightView = 70.0; // degrees from top to bottom
}

AScrapVehicle::AScrapVehicle()
{
	PrimaryActorTick.bCanEverTick = true;

	Hull = CreateDefaultSubobject<UBoxComponent>(TEXT("Hull"));
	Hull->SetCollisionProfileName(TEXT("Pawn"));
	SetRootComponent(Hull);

	Body = CreateDefaultSubobject<USceneComponent>(TEXT("Body"));
	Body->SetupAttachment(Hull);
	Body->SetUsingAbsoluteLocation(true);
	Body->SetUsingAbsoluteRotation(true);

	Arm = CreateDefaultSubobject<USpringArmComponent>(TEXT("Arm"));
	Arm->SetupAttachment(Body);
	Arm->SetUsingAbsoluteRotation(true);
	Arm->TargetArmLength = static_cast<float>(ArmLength);
	Arm->ProbeSize = 35.0f;

	Camera = CreateDefaultSubobject<UCameraComponent>(TEXT("Camera"));
	Camera->SetupAttachment(Arm);
	// Godot counts the angle from top to bottom, Unreal from side to side at 16:9.
	const double HalfTan = FMath::Tan(FMath::DegreesToRadians(UprightView / 2.0)) * 16.0 / 9.0;
	// Most of what it sees is pale ground, which the automatic exposure overdoes.
	Camera->PostProcessSettings.bOverride_AutoExposureBias = true;
	Camera->PostProcessSettings.AutoExposureBias = -0.3f;
	Camera->SetFieldOfView(static_cast<float>(FMath::RadiansToDegrees(2.0 * FMath::Atan(HalfTan))));
}

void AScrapVehicle::Build(bool bInCannon, const FTransform& InStart)
{
	for (const TPair<const Scrap::Part*, UInstancedStaticMeshComponent*>& Each : Drawn)
	{
		Each.Value->DestroyComponent();
	}
	Drawn.Empty();
	bCannon = bInCannon;
	// A copy: InStart may be this vehicle's own Start.
	const FTransform Place = InStart;
	const double Heading = Place.Rotator().Yaw;
	Driving = MakeUnique<Scrap::Driving>(Scrap::VehicleDesign(bCannon));
	Driving->Yaw = -FMath::DegreesToRadians(Heading);
	Start = Place;
	Pose = Place;
	LastPose = Place;
	FallSpeed = 0.0;
	Rolled = 0.0;
	LastRolled = 0.0;
	LastSteer = 0.0;
	LooseCount = 0;
	ViewYaw = Heading;
	ViewPitch = FirstPitch;
	FitHull();
	Draw();
	const double Top = Driving->Machine.Bounds(false).High.Y * 100.0;
	Arm->SetRelativeLocation(FVector(0.0, 0.0, FMath::Max(LeastPivot, Top + OverTop)));
	Show(1.0);
}

/** The box round the cubes on the hull, wheels included. */
void AScrapVehicle::FitHull()
{
	const Scrap::Box Cubes = Driving->Machine.Bounds(true);
	const FVector Low = ScrapShapes::ToUnreal(Scrap::Vec{ Cubes.Low.X, Cubes.Low.Y, Cubes.High.Z }) + FVector(0.0, 0.0, Clearance);
	const FVector High = ScrapShapes::ToUnreal(Scrap::Vec{ Cubes.High.X, Cubes.High.Y, Cubes.Low.Z });
	HullOffset = (Low + High) / 2.0;
	Hull->SetBoxExtent(((High - Low) / 2.0).ComponentMax(FVector(1.0)));
	Hull->SetWorldLocationAndRotation(Pose.TransformPosition(HullOffset), Pose.GetRotation());
}

FTransform AScrapVehicle::MeasuredPose() const
{
	const FQuat Turned = Hull->GetComponentQuat();
	return FTransform(Turned, Hull->GetComponentLocation() - Turned.RotateVector(HullOffset));
}

/** Draws the parts it has now, and no others. */
void AScrapVehicle::Draw()
{
	TMap<const Scrap::Part*, UInstancedStaticMeshComponent*> Kept;
	for (const Scrap::PartPtr& One : Driving->Machine.GetParts())
	{
		UInstancedStaticMeshComponent* Cubes = nullptr;
		if (!Drawn.RemoveAndCopyValue(One.get(), Cubes))
		{
			Cubes = ScrapShapes::MakeCubes(this, Body, One->Type);
		}
		// Each part turns about its own middle: a wheel about its axle.
		const FVector Middle = ScrapShapes::ToUnreal(One->Middle());
		Cubes->SetRelativeLocation(Middle);
		TArray<FVector> Places;
		for (const Scrap::Cube& Cube : One->Cubes)
		{
			Places.Add(ScrapShapes::ToUnreal(Scrap::CellCentre(Cube.At)) - Middle);
		}
		if (Cubes->GetInstanceCount() != Places.Num())
		{
			ScrapShapes::SetCubes(Cubes, Places);
		}
		Kept.Add(One.get(), Cubes);
	}
	for (const TPair<const Scrap::Part*, UInstancedStaticMeshComponent*>& Gone : Drawn)
	{
		Gone.Value->DestroyComponent();
	}
	Drawn = MoveTemp(Kept);
}

void AScrapVehicle::LoseSide(int32 Side)
{
	Scrap::Lost Off;
	Driving->Machine.LoseSide(Side, Off);
	if (!Off.Broken.empty())
	{
		Came(Off);
	}
}

/** Sends off what the rules took from it, as robot_body.gd does. */
void AScrapVehicle::Came(const Scrap::Lost& Off)
{
	const Scrap::CarHandling& Car = Driving->Car;
	const FVector Velocity = Pose.TransformVector(FVector(Car.ForwardSpeed, Car.LateralSpeed, 0.0) * 100.0);
	for (const Scrap::BrokenCube& Cube : Off.Broken)
	{
		TArray<FScrapCube> Fragment;
		Fragment.Add(FScrapCube{ Cube.Type, Cube.At });
		AScrapDebris::Drop(GetWorld(), Pose, Fragment, Velocity, FragmentSeconds);
	}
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
		if (Cubes.IsEmpty())
		{
			continue;
		}
		// Away from the machine's middle, and a little up.
		const FVector Outwards = (Middle / Cubes.Num() - FVector(0.0, 0.0, 100.0)).GetSafeNormal();
		AScrapDebris::Drop(GetWorld(), Pose, Cubes, Velocity + Pose.TransformVector(Outwards) * 200.0 + FVector(0.0, 0.0, 200.0), 0.0f);
		++LooseCount;
	}
	FitHull();
	Draw();
}

void AScrapVehicle::Advance(double InThrottle, double InSteer)
{
	LastPose = Pose;
	LastRolled = Rolled;
	LastSteer = Driving->Car.SteerAngle;

	const Scrap::Vec Wanted = Driving->Step(InThrottle, InSteer, StepSeconds);
	Rolled += Driving->Car.ForwardSpeed * StepSeconds;
	FVector Target = Pose.GetLocation() + ScrapShapes::ToUnreal(Wanted) * StepSeconds;

	// The ground is flat: it stands on its lowest cube, and falls to it.
	const double Rest = Start.GetLocation().Z - Driving->Machine.Bounds(false).Low.Y * 100.0;
	if (Target.Z > Rest)
	{
		FallSpeed += Gravity * StepSeconds;
		Target.Z = FMath::Max(Rest, Target.Z - FallSpeed * StepSeconds);
	}
	else
	{
		FallSpeed = 0.0;
		Target.Z = Rest;
	}
	Move(Target, ScrapShapes::Heading(Driving->Yaw));
}

/** Turns the box, then sweeps it there. What it meets stops it, and it slides along it. */
void AScrapVehicle::Move(const FVector& Target, const FQuat& Turned)
{
	const FVector From = Pose.GetLocation();
	Hull->SetWorldLocationAndRotation(From + Turned.RotateVector(HullOffset), Turned);
	FVector Left = Target - From;
	FVector Pushed = FVector::ZeroVector;
	bool bMet = false;
	for (int32 Try = 0; Try < 5; ++Try)
	{
		FHitResult Hit;
		Hull->MoveComponent(Left, Turned, true, &Hit);
		if (!Hit.bBlockingHit)
		{
			break;
		}
		bMet = true;
		const FVector Away = Hit.Normal.GetSafeNormal2D();
		if (Hit.bStartPenetrating)
		{
			// It turned into something: out of it first, then on.
			const FVector Out = Away * (Hit.PenetrationDepth + 0.1);
			Hull->SetWorldLocation(Hull->GetComponentLocation() + Out);
			Pushed += Out;
		}
		else
		{
			Left *= 1.0 - Hit.Time;
		}
		// Only what goes into it is lost: it may always drive away.
		if ((Left | Away) < 0.0)
		{
			Left = FVector::VectorPlaneProject(Left, Away);
		}
	}
	Pose = bMet ? MeasuredPose() : FTransform(Turned, Target);
	if (bMet)
	{
		// Being put out of a wall is not speed, or the wall would throw it off.
		Driving->Moved(ScrapShapes::ToGame((Pose.GetLocation() - From - Pushed) / StepSeconds));
	}
}

void AScrapVehicle::ReadKeys(const APlayerController* Player)
{
	const auto Held = [Player](const FKey& Key) { return Player->IsInputKeyDown(Key) ? 1.0 : 0.0; };
	const auto Pressed = [Player](const FKey& Key) { return Player->WasInputKeyJustPressed(Key); };
	Throttle = FMath::Max(Held(EKeys::W), Held(EKeys::Up)) - FMath::Max(Held(EKeys::S), Held(EKeys::Down));
	Steer = FMath::Max(Held(EKeys::A), Held(EKeys::Left)) - FMath::Max(Held(EKeys::D), Held(EKeys::Right));

	if (Pressed(EKeys::Escape))
	{
		FPlatformMisc::RequestExit(false);
	}
	if (Pressed(EKeys::R))
	{
		for (TActorIterator<AScrapDebris> Each(GetWorld()); Each; ++Each)
		{
			Each->Destroy();
		}
		Build(bCannon, Start);
	}
	if (Pressed(EKeys::Three))
	{
		// Where it stands, with its wheels back.
		FVector Here = Pose.GetLocation();
		Here.Z = Start.GetLocation().Z;
		const FTransform First = Start;
		const double Yaw = ViewYaw;
		const double Pitch = ViewPitch;
		Build(!bCannon, FTransform(Pose.GetRotation(), Here));
		Start = First;
		ViewYaw = Yaw;
		ViewPitch = Pitch;
	}
	if (Pressed(EKeys::One))
	{
		LoseSide(-1);
	}
	if (Pressed(EKeys::Two))
	{
		LoseSide(1);
	}

	if (Player->PlayerInput)
	{
		// Raw, as the game counts the mouse: Unreal's own value is scaled.
		ViewYaw += FMath::RadiansToDegrees(Player->PlayerInput->GetRawKeyValue(EKeys::MouseX) * MouseSensitivity);
		ViewPitch += FMath::RadiansToDegrees(Player->PlayerInput->GetRawKeyValue(EKeys::MouseY) * MouseSensitivity);
		ViewPitch = FMath::Clamp(ViewPitch, MinPitch, MaxPitch);
	}
}

void AScrapVehicle::Show(double Share)
{
	FTransform Between;
	Between.Blend(LastPose, Pose, static_cast<float>(Share));
	Body->SetWorldLocationAndRotation(Between.GetLocation(), Between.GetRotation());
	Arm->SetWorldRotation(FRotator(ViewPitch, ViewYaw, 0.0));

	const Scrap::Motion& Now = Driving->Machine.GetMotion();
	const double Metres = FMath::Lerp(LastRolled, Rolled, Share);
	const double Steered = FMath::Lerp(LastSteer, Driving->Car.SteerAngle, Share);
	for (const TPair<const Scrap::Part*, UInstancedStaticMeshComponent*>& Each : Drawn)
	{
		if (Each.Key->Type.WheelRadius > 0.0)
		{
			const bool bFront = Each.Key->Middle().Z < Now.MassCentre.Z;
			const FQuat Roll(FVector::RightVector, Metres / Each.Key->Type.WheelRadius);
			Each.Value->SetRelativeRotation(ScrapShapes::Heading(bFront ? Steered : 0.0) * Roll);
		}
	}
}

void AScrapVehicle::Tick(float DeltaSeconds)
{
	Super::Tick(DeltaSeconds);
	if (!Driving)
	{
		return;
	}
	if (bScripted)
	{
		Show(1.0);
		return;
	}
	if (const APlayerController* Player = Cast<APlayerController>(GetController()))
	{
		ReadKeys(Player);
	}
	Waiting = FMath::Min(Waiting + DeltaSeconds, LongestPause);
	while (Waiting >= StepSeconds)
	{
		Advance(Throttle, Steer);
		Waiting -= StepSeconds;
	}
	Show(Waiting / StepSeconds);
}
