#include "ScrapVehicle.h"

#include "Camera/CameraComponent.h"
#include "Components/BoxComponent.h"
#include "Components/InstancedStaticMeshComponent.h"
#include "Engine/World.h"
#include "GameFramework/PlayerController.h"
#include "GameFramework/PlayerInput.h"
#include "GameFramework/SpringArmComponent.h"
#include "HAL/PlatformMisc.h"
#include "InputCoreTypes.h"
#include "PhysicalMaterials/PhysicalMaterial.h"
#include "PhysicsProxy/SingleParticlePhysicsProxy.h"
#include "Rules/GameData.h"
#include "Rules/Gun.h"
#include "ScrapDebris.h"
#include "ScrapFirstScene.h"
#include "ScrapGameMode.h"
#include "ScrapShapes.h"
#include "ScrapShots.h"

#include <algorithm>

namespace
{
	constexpr double StepSeconds = 1.0 / Scrap::Data::Hertz;
	constexpr double Gravity = 980.0;
	// The box stays off the ground, so that the ground never stops it.
	constexpr double Clearance = 10.0;
	// The longest pause it makes up for, in seconds.
	constexpr double LongestPause = 0.25;
	// camera_rig.gd of the game.
	constexpr double MouseSensitivity = 0.0025;
	constexpr double MinPitch = -55.0;
	constexpr double MaxPitch = 25.0;
	constexpr double FirstPitch = -15.0;
	// Lower, and the first scene would begin by saying that the gun cannot reach.
	constexpr double FirstScenePitch = -10.0;
	constexpr double ArmLength = 700.0;
	constexpr double LeastPivot = 300.0;
	constexpr double OverTop = 140.0;
	constexpr double UprightView = 70.0; // degrees from top to bottom
	// How often a change of view works out where the eye is and where it looks, which hang on each other.
	constexpr int32 PlacingRounds = 6;
	// How much the hull holds the ground it drags on.
	constexpr float HullFriction = 0.25f;
	constexpr double StepsInFrame = 2.0;
	constexpr double AimDistance = 20000.0;
	// robot_body.gd: how fast a broken cube leaves along the shot, in cm/s.
	constexpr double ShellPush = 300.0;

	// The rules' axes are right-handed and Unreal's are not: what turns, turns the other way.
	Scrap::Vec SpinToGame(const FVector& Spin)
	{
		return Scrap::Vec{ -Spin.Y, -Spin.Z, Spin.X };
	}
	FVector TorqueToUnreal(const Scrap::Vec& Torque)
	{
		return FVector(Torque.Z, -Torque.X, -Torque.Y);
	}
	Scrap::Vec Direction(const FVector& One)
	{
		return Scrap::Vec{ One.Y, One.Z, -One.X };
	}
}

AScrapVehicle::AScrapVehicle()
{
	PrimaryActorTick.bCanEverTick = true;
	// After the physics, to draw where it is and not where it was.
	PrimaryActorTick.TickGroup = TG_PostPhysics;
	bAsyncPhysicsTickEnabled = true;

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

void AScrapVehicle::Rebuild(const std::vector<Scrap::Placement>& InDesign, bool bInForces)
{
	FVector Here = Pose.GetLocation();
	Here.Z = Start.GetLocation().Z;
	const FTransform First = Start;
	const double Yaw = ViewYaw;
	const double Pitch = ViewPitch;
	Build(InDesign, bInForces, FTransform(FRotator(0.0, Pose.Rotator().Yaw, 0.0), Here));
	Start = First;
	ViewYaw = Yaw;
	ViewPitch = Pitch;
}

void AScrapVehicle::Build(const std::vector<Scrap::Placement>& InDesign, bool bInForces, const FTransform& InStart)
{
	{
		FScopeLock Lock(&Guard);
		bPushing = false;
		Script = nullptr;
		ScriptStep = 0;
		ScriptFrames.Empty();
		Forces = Scrap::WheelForces();
		ForceThrottle = 0.0;
		ForceSteer = 0.0;
	}
	Hull->SetSimulatePhysics(false);
	bForces = bInForces;
	Drawing.Clear();
	GunAngle = 0.0;
	Reload = 0.0;
	bFire = false;
	bCanFire = false;
	// Through a copy: InDesign may be this vehicle's own.
	Design = std::vector<Scrap::Placement>(InDesign);
	// A copy: InStart may be this vehicle's own Start.
	const FTransform Place = InStart;
	const double Heading = Place.Rotator().Yaw;
	Driving = MakeUnique<Scrap::Driving>(Design);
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
	ViewPitch = GetWorld()->GetAuthGameMode<AScrapGameMode>()->GetFirstScene() ? FirstScenePitch : FirstPitch;
	FitHull();
	Drawing.Update(this, Body, Driving->Machine, false);
	const double Top = Driving->Machine.Bounds(false).High.Y * 100.0;
	Pivot = FMath::Max(LeastPivot, Top + OverTop);
	Seat = Scrap::GunnerSeat::SeatOf(Driving->Machine);
	StepLag = 0.0;
	LastHeight = Place.GetLocation().Z;
	if (bForces)
	{
		UPhysicalMaterial* Skid = NewObject<UPhysicalMaterial>(this);
		Skid->Friction = HullFriction;
		Skid->StaticFriction = HullFriction;
		Skid->Restitution = 0.0f;
		Skid->bOverrideFrictionCombineMode = true;
		Skid->FrictionCombineMode = EFrictionCombineMode::Min;
		Skid->bOverrideRestitutionCombineMode = true;
		Skid->RestitutionCombineMode = EFrictionCombineMode::Min;
		Hull->SetPhysMaterialOverride(Skid);
		Hull->SetSimulatePhysics(true);
		Hull->SetPhysicsLinearVelocity(FVector::ZeroVector);
		Hull->SetPhysicsAngularVelocityInRadians(FVector::ZeroVector);
		if (FPhysicsActorHandle Loose = Hull->BodyInstance.GetPhysicsActor())
		{
			// Standing still must come from the forces, not from the engine putting it to sleep.
			Loose->GetGameThreadAPI().SetSleepType(Chaos::ESleepType::NeverSleep);
		}
		FitForces();
		FScopeLock Lock(&Guard);
		bPushing = true;
	}
	Show(1.0);
}

/** The box round the cubes on the hull. By forces the wheels are not in it: they stand for themselves. */
void AScrapVehicle::FitHull()
{
	const Scrap::Box Cubes = Driving->Machine.Bounds(true, !bForces);
	const FVector Low = ScrapShapes::ToUnreal(Scrap::Vec{ Cubes.Low.X, Cubes.Low.Y, Cubes.High.Z }) + FVector(0.0, 0.0, bForces ? 0.0 : Clearance);
	const FVector High = ScrapShapes::ToUnreal(Scrap::Vec{ Cubes.High.X, Cubes.High.Y, Cubes.Low.Z });
	const FVector Extent = ((High - Low) / 2.0).ComponentMax(FVector(1.0));
	if (bForces && Hull->IsSimulatingPhysics() && Extent.Equals(Hull->GetUnscaledBoxExtent()))
	{
		return;
	}
	HullOffset = (Low + High) / 2.0;
	Hull->SetBoxExtent(Extent);
	Hull->SetWorldLocationAndRotation(Pose.TransformPosition(HullOffset), Pose.GetRotation(), false, nullptr, ETeleportType::TeleportPhysics);
}

FTransform AScrapVehicle::MeasuredPose() const
{
	const FQuat Turned = Hull->GetComponentQuat();
	return FTransform(Turned, Hull->GetComponentLocation() - Turned.RotateVector(HullOffset));
}

FTransform AScrapVehicle::GetDrawnPose() const
{
	return Body->GetComponentTransform();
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

void AScrapVehicle::Came(const Scrap::Lost& Off)
{
	SendOff(Off, FVector::ZeroVector);
	Refit();
}

/** Sends off what the rules took from it, as robot_body.gd does. */
void AScrapVehicle::SendOff(const Scrap::Lost& Off, const FVector& Push)
{
	const Scrap::CarHandling& Car = Driving->Car;
	const FVector Velocity = bForces ? Hull->GetPhysicsLinearVelocity() : Pose.TransformVector(FVector(Car.ForwardSpeed, Car.LateralSpeed, 0.0) * 100.0);
	for (const AScrapDebris* Piece : AScrapDebris::DropAll(GetWorld(), Pose, Off, Velocity, Push))
	{
		LooseCount += Piece ? 1 : 0;
	}
}

/** Fits it to what the rules left of it. */
void AScrapVehicle::Refit()
{
	FitHull();
	Drawing.Update(this, Body, Driving->Machine, false);
	if (bForces)
	{
		FitForces();
	}
}

bool AScrapVehicle::Meets(const FVector& From, const FVector& To, Scrap::Entry& Out) const
{
	// First a ball round all of it: most shots are nowhere near.
	constexpr double Reach = 600.0;
	return Driving && FMath::PointDistToSegment(Pose.GetLocation(), From, To) <= Reach
		&& Scrap::FindEntry(Driving->Machine, GunAngle, ScrapShapes::ToGame(Pose.InverseTransformPosition(From)), ScrapShapes::ToGame(Pose.InverseTransformPosition(To)), Out);
}

bool AScrapVehicle::Strike(const Scrap::Entry& Where, const FVector& Direction, double Blow, double Blast)
{
	Scrap::Lost Off;
	Driving->Machine.Hit(Where.At, Where.Along, Blow, Off);
	if (Blast > 0.0)
	{
		Driving->Machine.Hit(Where.At, Where.Along, Blast, Off);
	}
	SendOff(Off, Direction * ShellPush);
	if (!Driving->Machine.IsAlive())
	{
		return false;
	}
	if (!Off.Broken.empty() || !Off.Groups.empty())
	{
		Refit();
	}
	return true;
}

void AScrapVehicle::FitForces()
{
	const Scrap::Motion& Now = Driving->Machine.GetMotion();
	const FVector Offset = ScrapShapes::ToUnreal(Now.MassCentre) - HullOffset;
	Hull->SetMassOverrideInKg(NAME_None, static_cast<float>(FMath::Max(Now.Mass, 1.0)), true);
	Hull->SetCenterOfMass(Offset);
	{
		FScopeLock Lock(&Guard);
		Forces.Fit(Driving->Machine);
		CentreOffset = Offset;
	}
	FeelGround();
}

void AScrapVehicle::FeelGround()
{
	std::vector<Scrap::SprungWheel> Wheels;
	{
		FScopeLock Lock(&Guard);
		Wheels = Forces.GetWheels();
	}
	const FTransform Now = MeasuredPose();
	const FVector Up = Now.GetRotation().GetUpVector();
	std::vector<Scrap::Ground> Found(Wheels.size());
	FCollisionQueryParams Ignore(SCENE_QUERY_STAT(ScrapWheel), false, this);
	for (std::size_t Index = 0; Index < Wheels.size(); ++Index)
	{
		const FVector Middle = Now.TransformPosition(ScrapShapes::ToUnreal(Wheels[Index].Middle));
		FHitResult Hit;
		if (GetWorld()->LineTraceSingleByObjectType(Hit, Middle + Up * 50.0, Middle - Up * 300.0, FCollisionObjectQueryParams(ECC_WorldStatic), Ignore)
			&& !Hit.bStartPenetrating && Hit.ImpactNormal.Z > 0.6)
		{
			Found[Index].bFound = true;
			Found[Index].Point = ScrapShapes::ToGame(Hit.ImpactPoint);
			Found[Index].Normal = Direction(Hit.ImpactNormal);
		}
	}
	FScopeLock Lock(&Guard);
	Under = MoveTemp(Found);
}

void AScrapVehicle::EndPlay(const EEndPlayReason::Type Reason)
{
	{
		FScopeLock Lock(&Guard);
		bPushing = false;
	}
	Super::EndPlay(Reason);
}

/** On the physics thread: what the wheels do to the hull in this step. */
void AScrapVehicle::AsyncPhysicsTickActor(float DeltaTime, float SimTime)
{
	Super::AsyncPhysicsTickActor(DeltaTime, SimTime);
	FScopeLock Lock(&Guard);
	FBodyInstanceAsyncPhysicsTickHandle Loose = Hull ? Hull->BodyInstance.GetBodyInstanceAsyncPhysicsTickHandle() : FBodyInstanceAsyncPhysicsTickHandle();
	if (!bPushing || !Loose.IsValid() || !Loose.Proxy->GetHandle_LowLevel())
	{
		return;
	}
	const FQuat Turned = Loose->R();
	const FVector Middle = Loose->X();

	if (Script)
	{
		// What a frame did is seen at the start of the next one.
		int32 Frame = ScriptStep / static_cast<int32>(StepsInFrame);
		if (ScriptStep % static_cast<int32>(StepsInFrame) == 0 && Frame > 0)
		{
			ScriptFrames.Add(FScrapFrame{ FTransform(Turned, Middle - Turned.RotateVector(HullOffset)) });
		}
		++ScriptStep;
		ForceThrottle = 0.0;
		ForceSteer = 0.0;
		bool bOver = true;
		for (const Scrap::Phase& Each : Script->Phases)
		{
			if (Frame < Each.Frames)
			{
				ForceThrottle = Each.Throttle;
				ForceSteer = Each.Steer;
				bOver = false;
				break;
			}
			Frame -= Each.Frames;
		}
		if (bOver)
		{
			Script = nullptr;
		}
	}

	Scrap::BodyState Now;
	Now.Centre = ScrapShapes::ToGame(Middle + Turned.RotateVector(CentreOffset));
	Now.Velocity = ScrapShapes::ToGame(Loose->V());
	Now.Spin = SpinToGame(Loose->W());
	Now.Right = Direction(Turned.GetRightVector());
	Now.Up = Direction(Turned.GetUpVector());
	Now.Back = Direction(-Turned.GetForwardVector());
	const Scrap::Push Push = Forces.Step(Now, Under, ForceThrottle, ForceSteer, DeltaTime);
	// Unreal's forces are in kg cm/s^2, and turning ones in kg cm^2/s^2.
	Loose->AddForce(ScrapShapes::ToUnreal(Push.Force));
	Loose->AddTorque(TorqueToUnreal(Push.Torque) * 10000.0);
}

void AScrapVehicle::StartScript(const Scrap::Scenario& Play)
{
	FScopeLock Lock(&Guard);
	Script = &Play;
	ScriptStep = 0;
	ScriptFrames.Empty();
}

TArray<FScrapFrame> AScrapVehicle::GetScriptFrames()
{
	FScopeLock Lock(&Guard);
	return ScriptFrames;
}

double AScrapVehicle::GetSpeed() const
{
	return bForces ? Hull->GetPhysicsLinearVelocity().Size2D() / 100.0 : FMath::Abs(Driving->Car.ForwardSpeed);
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
	for (int32 Try = 0; Try < 6; ++Try)
	{
		FHitResult Hit;
		// The first try also stops at what the turn put it into: without, a corner went 6 cm
		// into the wall (wall-away). Only the first: where it just touches, it may go.
		Hull->MoveComponent(Left, Turned, true, &Hit, Try == 0 ? MOVECOMP_NeverIgnoreBlockingOverlaps : MOVECOMP_NoFlags);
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
	AScrapGameMode* Mode = GetWorld()->GetAuthGameMode<AScrapGameMode>();
	if (Pressed(EKeys::Q) && !Mode->IsGarageOpen())
	{
		ChangeView();
	}
	if (Mode->GetFirstScene())
	{
		// The trial's other keys are not in this scene.
		if (Pressed(EKeys::Enter))
		{
			Mode->PlayAgain();
		}
		if (Pressed(EKeys::M))
		{
			Mode->GetFirstScene()->Rules.ToggleSound();
		}
		bFire = Held(EKeys::LeftMouseButton) > 0.0;
		ReadMouse(Player);
		return;
	}
	if (Pressed(EKeys::R))
	{
		Mode->Restart();
	}
	if (Pressed(EKeys::E))
	{
		Mode->ToggleGarage();
	}
	if (Mode->IsGarageOpen())
	{
		Throttle = 0.0;
		Steer = 0.0;
		bFire = false;
		Mode->PickSlot((Pressed(EKeys::S) || Pressed(EKeys::Down) ? 1 : 0) - (Pressed(EKeys::W) || Pressed(EKeys::Up) ? 1 : 0));
		if (Pressed(EKeys::One) || Pressed(EKeys::Two))
		{
			Mode->MountChoice(Pressed(EKeys::One) ? 0 : 1);
		}
		ReadMouse(Player);
		return;
	}
	bFire = Held(EKeys::LeftMouseButton) > 0.0;
	if (Pressed(EKeys::F))
	{
		// Whole again, and driven the other way.
		Rebuild(Design, !bForces);
	}
	if (Pressed(EKeys::One))
	{
		LoseSide(-1);
	}
	if (Pressed(EKeys::Two))
	{
		LoseSide(1);
	}
	ReadMouse(Player);
}

void AScrapVehicle::ReadMouse(const APlayerController* Player)
{
	if (Player->PlayerInput)
	{
		// Raw, as the game counts the mouse: Unreal's own value is scaled.
		ViewYaw += FMath::RadiansToDegrees(Player->PlayerInput->GetRawKeyValue(EKeys::MouseX) * MouseSensitivity);
		ViewPitch += FMath::RadiansToDegrees(Player->PlayerInput->GetRawKeyValue(EKeys::MouseY) * MouseSensitivity);
		ViewPitch = FMath::Clamp(ViewPitch, MinPitch, MaxPitch);
	}
}

void AScrapVehicle::Order(double InThrottle, double InSteer, const FVector& InAim, bool bInFire)
{
	Throttle = InThrottle;
	Steer = InSteer;
	AimPoint = InAim;
	bFire = bInFire;
}

FVector AScrapVehicle::GetMiddle() const
{
	const Scrap::Box All = Driving->Machine.Bounds(false);
	return Pose.TransformPosition(ScrapShapes::ToUnreal(Scrap::Vec{ (All.Low.X + All.High.X) / 2.0, (All.Low.Y + All.High.Y) / 2.0, (All.Low.Z + All.High.Z) / 2.0 }));
}

FVector AScrapVehicle::GetEye() const
{
	return Camera->GetComponentLocation();
}

FVector AScrapVehicle::GetCrosshairPoint() const
{
	const FVector From = GetEye();
	const FVector To = From + Camera->GetForwardVector() * AimDistance;
	FHitResult Hit;
	return GetWorld()->LineTraceSingleByChannel(Hit, From, To, ECC_Visibility, FCollisionQueryParams(SCENE_QUERY_STAT(ScrapAim), false, this)) ? FVector(Hit.ImpactPoint) : To;
}

bool AScrapVehicle::IsInSeat() const
{
	return bSeat && Driving && Driving->Machine.IsAlive();
}

void AScrapVehicle::ChangeView()
{
	const FVector Point = GetCrosshairPoint();
	bSeat = !bSeat;
	StepLag = 0.0;
	// A wall may hold the eye nearer, and where the eye is hangs on where it looks.
	for (int32 Round = 0; Round < PlacingRounds; ++Round)
	{
		PlaceView();
		const double Left = IsInSeat() ? SeatAside : 0.0;
		// Back from the eye to the axis it goes round.
		const Scrap::Vec Axis = Scrap::GunnerSeat::EyeAt(ScrapShapes::ToGame(Arm->GetComponentLocation()), -FMath::DegreesToRadians(ViewYaw), 0.0, -Left);
		Scrap::GunnerSeat::Look View;
		if (!Scrap::GunnerSeat::LookAt(Axis, Left, ScrapShapes::ToGame(Point), View))
		{
			break;
		}
		ViewYaw = -FMath::RadiansToDegrees(View.Yaw);
		ViewPitch = FMath::Clamp(FMath::RadiansToDegrees(View.Pitch), MinPitch, MaxPitch);
	}
	PlaceView();
}

double AScrapVehicle::FreeWay(const FVector& From, const FVector& Way, double Long) const
{
	FHitResult Hit;
	const bool bMet = Long > 0.0 && GetWorld()->SweepSingleByChannel(Hit, From, From + Way * Long, FQuat::Identity, ECC_Camera,
		FCollisionShape::MakeSphere(static_cast<float>(Scrap::GunnerSeat::EyeRadius * 100.0)), FCollisionQueryParams(SCENE_QUERY_STAT(ScrapSeat), false, this));
	return !bMet ? FMath::Max(Long, 0.0) : Hit.bStartPenetrating ? 0.0 : Hit.Distance;
}

void AScrapVehicle::PlaceView()
{
	Arm->SetWorldRotation(FRotator(ViewPitch, ViewYaw, 0.0));
	if (!IsInSeat())
	{
		Arm->TargetArmLength = static_cast<float>(ArmLength);
		Arm->SetRelativeLocation(FVector(0.0, 0.0, Pivot));
		return;
	}
	// It follows where the machine is and which way it heads, not its tilt.
	const FTransform Level(FRotator(0.0, Body->GetComponentRotation().Yaw, 0.0), Body->GetComponentLocation());
	const FVector Top = Level.TransformPosition(ScrapShapes::ToUnreal(Seat.Top));
	// Up first, which the machine itself keeps clear, and then to the left.
	const double Over = FreeWay(Top, FVector::UpVector, (Scrap::GunnerSeat::OverTop + StepLag) * 100.0) / 100.0;
	const double Yaw = -FMath::DegreesToRadians(ViewYaw);
	const Scrap::Vec Axis = ScrapShapes::ToGame(Top);
	const FVector Above = ScrapShapes::ToUnreal(Scrap::GunnerSeat::EyeAt(Axis, Yaw, Over, 0.0));
	const FVector Wanted = ScrapShapes::ToUnreal(Scrap::GunnerSeat::EyeAt(Axis, Yaw, Over, Scrap::GunnerSeat::Aside));
	SeatAside = FreeWay(Above, (Wanted - Above).GetSafeNormal(), Scrap::GunnerSeat::Aside * 100.0) / 100.0;
	Arm->TargetArmLength = 0.0f;
	Arm->SetWorldLocation(ScrapShapes::ToUnreal(Scrap::GunnerSeat::EyeAt(Axis, Yaw, Over, SeatAside)));
}

void AScrapVehicle::WorkTheGun(double Seconds)
{
	Reload = FMath::Max(Reload - Seconds, 0.0);
	bCanFire = false;
	GunReach = Scrap::Reach::Ok;
	const std::vector<Scrap::PartPtr>& Parts = Driving->Machine.GetParts();
	const auto Found = std::find_if(Parts.begin(), Parts.end(), [](const Scrap::PartPtr& One) { return One->Type.Is == Scrap::Kind::Weapon && One->Mount; });
	if (Found == Parts.end())
	{
		return;
	}
	const Scrap::Part& Gun = **Found;
	const Scrap::Vec Target = ScrapShapes::ToGame(Pose.InverseTransformPosition(AimPoint));
	GunAngle = Scrap::TurnTo(*Gun.Mount, GunAngle, Target, Seconds);
	GunReach = Scrap::ReachOf(Gun, GunAngle, Target);
	const FVector Muzzle = Pose.TransformPosition(ScrapShapes::ToUnreal(Scrap::MuzzleOf(Gun, GunAngle)));
	const FVector Towards = (AimPoint - Muzzle).GetSafeNormal();
	bCanFire = Scrap::CanFire(Gun, GunAngle, ScrapShapes::ToGame(Pose.InverseTransformVector(Towards)));
	if (bFire && bCanFire && Reload <= 0.0)
	{
		GetWorld()->GetAuthGameMode<AScrapGameMode>()->GetShots()->Fire(Muzzle, Towards, Gun.Type, this);
		Reload = Gun.Type.FireInterval;
		ReloadWhole = Gun.Type.FireInterval;
	}
}

void AScrapVehicle::Show(double Share)
{
	FTransform Between;
	Between.Blend(LastPose, Pose, static_cast<float>(Share));
	Body->SetWorldLocationAndRotation(Between.GetLocation(), Between.GetRotation());
	StepLag = Scrap::GunnerSeat::Follow(StepLag, (Between.GetLocation().Z - LastHeight) / 100.0, GetWorld()->GetDeltaSeconds());
	LastHeight = Between.GetLocation().Z;
	PlaceView();

	// By forces, the order is the same: the parts with a radius, as the rules list them.
	std::vector<Scrap::SprungWheel> Sprung;
	if (bForces)
	{
		FScopeLock Lock(&Guard);
		Sprung = Forces.GetWheels();
	}
	const Scrap::Motion& Now = Driving->Machine.GetMotion();
	const double Metres = FMath::Lerp(LastRolled, Rolled, Share);
	DrawnMetres = Metres;
	const double Steered = FMath::Lerp(LastSteer, Driving->Car.SteerAngle, Share);
	std::size_t Next = 0;
	for (const Scrap::PartPtr& One : Driving->Machine.GetParts())
	{
		UInstancedStaticMeshComponent* Cubes = Drawing.Find(One.get());
		if (One->Mount && Cubes)
		{
			Cubes->SetRelativeLocationAndRotation(ScrapShapes::ToUnreal(Scrap::TurnedBy(*One->Mount, GunAngle, One->Middle())), ScrapShapes::Heading(GunAngle));
		}
		if (One->Type.WheelRadius > 0.0)
		{
			const double Lift = Next < Sprung.size() ? Sprung[Next].Lift : 0.0;
			++Next;
			if (!Cubes)
			{
				continue;
			}
			const bool bFront = One->Middle().Z < Now.MassCentre.Z;
			const FQuat Roll(FVector::RightVector, Metres / One->Type.WheelRadius);
			Cubes->SetRelativeLocationAndRotation(ScrapShapes::ToUnreal(One->Middle()) + FVector(0.0, 0.0, Lift * 100.0), ScrapShapes::Heading(bFront ? Steered : 0.0) * Roll);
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
	// First of all, because the keys may change how it drives.
	if (const APlayerController* Player = bScripted || bOrdered ? nullptr : Cast<APlayerController>(GetController()))
	{
		// Before the keys: Q moves the arm at once, and the camera at its end only when the arm is next updated.
		AimPoint = GetCrosshairPoint();
		ReadKeys(Player);
	}
	if (bForces)
	{
		Pose = MeasuredPose();
		LastPose = Pose;
		LastRolled = Rolled;
		Rolled += FVector::DotProduct(Hull->GetPhysicsLinearVelocity(), Pose.GetRotation().GetForwardVector()) / 100.0 * DeltaSeconds;
		{
			FScopeLock Lock(&Guard);
			if (!bScripted)
			{
				ForceThrottle = Throttle;
				ForceSteer = Steer;
			}
			LastSteer = Forces.SteerAngle;
			Driving->Car.SteerAngle = Forces.SteerAngle;
		}
		FeelGround();
		WorkTheGun(DeltaSeconds);
		Show(1.0);
		return;
	}
	if (bScripted)
	{
		Show(1.0);
		return;
	}
	Waiting = FMath::Min(Waiting + DeltaSeconds, LongestPause);
	while (Waiting >= StepSeconds)
	{
		Advance(Throttle, Steer);
		Waiting -= StepSeconds;
	}
	WorkTheGun(DeltaSeconds);
	Show(Waiting / StepSeconds);
}
