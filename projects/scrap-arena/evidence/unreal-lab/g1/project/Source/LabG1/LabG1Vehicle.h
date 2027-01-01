#pragma once

#include "CoreMinimal.h"
#include "GameFramework/Pawn.h"
#include "LabG1Vehicle.generated.h"

class UClusterUnionVehicleComponent;
class UModularVehicleBaseComponent;
class UStaticMesh;
class UStaticMeshComponent;

/**
 * A hull and four wheels driven by Chaos Modular Vehicle, with the mass, wheel
 * radius and top speed of Scrap Arena's vehicle. The plugin's own pawn cannot be
 * derived from in C++ (its constructor is not exported), so this is put together
 * from the same two components.
 */
UCLASS()
class ALabG1Vehicle : public APawn
{
	GENERATED_BODY()

public:
	ALabG1Vehicle();

	virtual void OnConstruction(const FTransform& Transform) override;
	virtual void BeginPlay() override;

	/** Both from 0 to 1. To be called on every frame: the plugin forgets its inputs. */
	void Drive(double Throttle, double Brake, double SpeedMps);

	/** Lets a wheel go. False when it is gone already. */
	bool DetachWheel(int32 Index);

	/** Puts a new wheel in the place of one that left, while playing. */
	void ReplaceWheel(int32 Index);

	FVector HullLocation() const;
	FVector WheelLocation(int32 Index) const;
	double BodiesMass() const;

	/** Set before the spawn is finished. */
	double TotalMass = 320.0;
	double EngineTorque = 200.0;
	double SpringRate = 100.0;

	/** Wheels ever made; the indices of the ones let go. */
	UPROPERTY()
	TArray<TObjectPtr<UStaticMeshComponent>> Wheels;
	TArray<int32> Detached;

	/** Simulation modules the plugin says it removed. */
	int32 RemovedModules = 0;

private:
	UStaticMeshComponent* AddBody(UStaticMesh* Mesh, const FTransform& Local, double Mass);
	UStaticMeshComponent* AddWheel(int32 Corner);

	UPROPERTY()
	TObjectPtr<UClusterUnionVehicleComponent> Cluster;
	UPROPERTY()
	TObjectPtr<UModularVehicleBaseComponent> Simulation;
	UPROPERTY()
	TObjectPtr<UStaticMeshComponent> Hull;
	UPROPERTY()
	TObjectPtr<UStaticMesh> Cube;
	UPROPERTY()
	TObjectPtr<UStaticMesh> Cylinder;
};
