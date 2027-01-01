#include "LabG1Vehicle.h"

#include "ChaosModularVehicle/ClusterUnionVehicleComponent.h"
#include "ChaosModularVehicle/ModularVehicleBaseComponent.h"
#include "ChaosModularVehicle/VehicleSimEngineComponent.h"
#include "ChaosModularVehicle/VehicleSimSuspensionComponent.h"
#include "ChaosModularVehicle/VehicleSimTransmissionComponent.h"
#include "ChaosModularVehicle/VehicleSimWheelComponent.h"
#include "Chaos/PhysicsObjectInterface.h"
#include "Components/StaticMeshComponent.h"
#include "Engine/StaticMesh.h"
#include "PhysicsEngine/BodySetup.h"
#include "UObject/ConstructorHelpers.h"

namespace
{
	/**
	 * Unreal 5.8.4 numbers the bodies of skeletal meshes only, and a cluster drops
	 * a body without a number, with no message. To be called once the body exists.
	 */
	void NumberBody(UPrimitiveComponent* Body)
	{
		Chaos::FPhysicsObjectInterface::SetId(Body->GetPhysicsObjectById(0), 0);
	}

	constexpr int32 WheelCount = 4;
	// wheel.tres of the Godot game: five cubes of 0.875.
	constexpr double WheelMass = 4.375;
	constexpr double WheelRadius = 75.0;
	// wheel.tres, in metres per second. The plugin has no such limit.
	constexpr double TopSpeed = 14.0;
	// A little smaller than the simulated wheel, so a wheel that leaves does not
	// start inside the ground and get pushed out of it.
	constexpr double BodyRadius = 70.0;
	constexpr double WheelWidth = 50.0;
	const FVector HullSize(600.0, 300.0, 100.0);

	/** Front left, front right, rear left, rear right. Inner faces touch the hull. */
	FVector CornerLocation(int32 Corner)
	{
		const double X = Corner < 2 ? 225.0 : -225.0;
		const double Y = (HullSize.Y + WheelWidth) / 2.0;
		return FVector(X, Corner % 2 ? Y : -Y, WheelRadius);
	}
}

ALabG1Vehicle::ALabG1Vehicle()
{
	Cluster = CreateDefaultSubobject<UClusterUnionVehicleComponent>(TEXT("Cluster"));
	SetRootComponent(Cluster);
	// Only the scenario takes wheels off, never a knock.
	Cluster->bEnableDamageFromCollision = false;

	Simulation = CreateDefaultSubobject<UModularVehicleBaseComponent>(TEXT("Simulation"));
	Simulation->SetClusterComponent(Cluster);
	Simulation->InputConfig.Add(FModuleInputSetup(TEXT("Throttle"), EModuleInputValueType::MAxis1D));
	Simulation->InputConfig.Add(FModuleInputSetup(TEXT("Brake"), EModuleInputValueType::MAxis1D));

	static ConstructorHelpers::FObjectFinder<UStaticMesh> CubeMesh(TEXT("/Engine/BasicShapes/Cube.Cube"));
	static ConstructorHelpers::FObjectFinder<UStaticMesh> CylinderMesh(TEXT("/Engine/BasicShapes/Cylinder.Cylinder"));
	Cube = CubeMesh.Object;
	Cylinder = CylinderMesh.Object;
	// A static mesh also brings its triangles into the cluster, and the cluster
	// stops the program on them (CastingUtilities.h). In memory only.
	for (UStaticMesh* Mesh : {Cube.Get(), Cylinder.Get()})
	{
		Mesh->GetBodySetup()->CollisionTraceFlag = CTF_UseSimpleAsComplex;
	}
}

void ALabG1Vehicle::OnConstruction(const FTransform& Transform)
{
	Super::OnConstruction(Transform);
	if (Hull)
	{
		return;
	}

	const FVector HullCentre(0.0, 0.0, 100.0 + HullSize.Z / 2.0);
	Hull = AddBody(Cube, FTransform(FQuat::Identity, HullCentre, HullSize / 100.0), TotalMass - WheelCount * WheelMass);
	Hull->RegisterComponent();
	NumberBody(Hull);

	// The transmission hangs from the engine: side by side, the plugin makes two
	// separate roots of them and no torque passes.
	UVehicleSimEngineComponent* Engine = NewObject<UVehicleSimEngineComponent>(this);
	Engine->MaxTorque = EngineTorque;
	Engine->SetUsingAbsoluteScale(true);
	Engine->SetupAttachment(Hull);
	Engine->RegisterComponent();

	UVehicleSimTransmissionComponent* Transmission = NewObject<UVehicleSimTransmissionComponent>(this);
	Transmission->SetUsingAbsoluteScale(true);
	Transmission->SetupAttachment(Engine);
	Transmission->RegisterComponent();

	for (int32 Corner = 0; Corner < WheelCount; ++Corner)
	{
		AddWheel(Corner);
	}
}

void ALabG1Vehicle::BeginPlay()
{
	Simulation->OnModuleRemovedNativeEvent.AddWeakLambda(this, [this](const FName&, int, int) { ++RemovedModules; });
	Super::BeginPlay();
	// No player sits in these machines, and without one the plugin drops the
	// throttle and the brake.
	Simulation->SetLocallyControlled(true);
}

UStaticMeshComponent* ALabG1Vehicle::AddBody(UStaticMesh* Mesh, const FTransform& Local, double Mass)
{
	UStaticMeshComponent* Body = NewObject<UStaticMeshComponent>(this);
	Body->SetStaticMesh(Mesh);
	Body->SetCollisionProfileName(TEXT("PhysicsActor"));
	Body->BodyInstance.bSimulatePhysics = true;
	Body->BodyInstance.SetMassOverride(Mass);
	Body->SetupAttachment(Cluster);
	Body->SetRelativeTransform(Local);
	return Body;
}

UStaticMeshComponent* ALabG1Vehicle::AddWheel(int32 Corner)
{
	// The engine's cylinder stands up, 1 m across and 1 m high: laid on its side.
	const FQuat OnItsSide(FVector::ForwardVector, UE_DOUBLE_HALF_PI);
	const FVector Scale(BodyRadius / 50.0, BodyRadius / 50.0, WheelWidth / 100.0);
	UStaticMeshComponent* Body = AddBody(Cylinder, FTransform(OnItsSide, CornerLocation(Corner), Scale), WheelMass);
	// While it is on the machine the suspension holds it up, not its own shape.
	Body->SetCollisionResponseToChannel(ECC_WorldStatic, ECR_Ignore);
	Body->RegisterComponent();
	NumberBody(Body);

	// The plugin removes the modules under the mesh that leaves, so both hang here.
	UVehicleSimSuspensionComponent* Suspension = NewObject<UVehicleSimSuspensionComponent>(this);
	Suspension->SpringRate = SpringRate;
	Suspension->SetUsingAbsoluteScale(true);
	Suspension->SetupAttachment(Body);
	Suspension->SetRelativeRotation(OnItsSide.Inverse());
	Suspension->RegisterComponent();

	UVehicleSimWheelComponent* Wheel = NewObject<UVehicleSimWheelComponent>(this);
	Wheel->WheelRadius = WheelRadius;
	Wheel->WheelWidth = WheelWidth;
	Wheel->AxisType = EWheelAxisType::X;
	Wheel->SetUsingAbsoluteScale(true);
	Wheel->SetupAttachment(Suspension);
	Wheel->RegisterComponent();

	Wheels.Add(Body);
	return Body;
}

void ALabG1Vehicle::Drive(double Throttle, double Brake, double SpeedMps)
{
	Simulation->SetInput(TEXT("Throttle"), SpeedMps < TopSpeed ? Throttle : 0.0);
	Simulation->SetInput(TEXT("Brake"), Brake);
}

bool ALabG1Vehicle::DetachWheel(int32 Index)
{
	if (!Wheels.IsValidIndex(Index) || Detached.Contains(Index))
	{
		return false;
	}
	UStaticMeshComponent* Body = Wheels[Index];
	Cluster->RemoveComponentFromCluster(Body);
	Body->DetachFromComponent(FDetachmentTransformRules::KeepWorldTransform);
	Body->SetCollisionResponseToChannel(ECC_WorldStatic, ECR_Block);
	Detached.Add(Index);
	return true;
}

void ALabG1Vehicle::ReplaceWheel(int32 Index)
{
	UStaticMeshComponent* Body = AddWheel(Index % WheelCount);
	Cluster->AddComponentToCluster(Body, {0});
}

FVector ALabG1Vehicle::HullLocation() const
{
	return Hull->GetComponentLocation();
}

FVector ALabG1Vehicle::WheelLocation(int32 Index) const
{
	return Wheels[Index]->GetComponentLocation();
}

double ALabG1Vehicle::BodiesMass() const
{
	double Mass = Hull->GetMass();
	for (const UStaticMeshComponent* Body : Wheels)
	{
		Mass += Body->GetMass();
	}
	return Mass;
}
