#pragma once

#include "CoreMinimal.h"
#include "Rules/TwoMachines.h"
#include "ScrapShapes.h"

class ACameraActor;
class APlayerController;
class AScrapDebris;
class AScrapGameMode;

/**
 * Both machines, to see them with their real shapes (issue #495). They stand, the vehicle
 * drives and steers, shells strike both, and the tank's turret is cut off. Where they stand,
 * the drive and the shells are in Rules/TwoMachines.h. It notes every cube, its box and what is
 * drawn of it, and judges nothing: check-machines.mjs does.
 */
class FScrapMachineScene
{
public:
	/** With a path ending in .png it takes its pictures, each with a name of its own. */
	explicit FScrapMachineScene(const FString& InPicture);

	static FTransform TankStart();
	static FTransform VehicleStart();
	void PlaceCamera(APlayerController& Player);
	/** One frame. True when it is over. */
	bool Step(AScrapGameMode& Mode, double Seconds);
	FString Describe() const;

private:
	enum class EStep : uint8 { Stand, Drive, Aim, Fly, Fall, Over };
	/** The camera goes there, waits, and takes a picture if that has a name. The scene waits too. */
	struct FLook
	{
		FString Name;
		FVector From = FVector::ZeroVector;
		FVector To = FVector::ZeroVector;
		/** Degrees from side to side. */
		float Wide = 50.0f;
	};

	void Next(EStep To);
	void Stop(const TCHAR* Why);
	/** From a place of a machine to another of its own, both in centimetres. */
	void LookAt(const TCHAR* Name, const FTransform& Machine, const FVector& From, const FVector& To);
	/** From where the frames are timed. */
	void LookAtBoth(const TCHAR* Name);
	/** True while there is still something to look at. */
	bool KeepLooking(double Seconds);
	void Picture(const FString& Name) const;
	void Aim(AScrapGameMode& Mode);
	/** What came off since the last frame, and the turret while it falls. */
	void NoteLoose(const AScrapGameMode& Mode, double Seconds);
	static void Append(FString& All, const FString& One);

	FString PicturePath;
	TWeakObjectPtr<ACameraActor> Eye;
	TArray<FLook> Looks;
	double Looked = 0.0;
	bool bPictured = false;

	EStep Now = EStep::Stand;
	double InStep = 0.0;
	double LastWall = 0.0;
	/** Which frames the time to the next belongs to. */
	TArray<double>* Timed = nullptr;
	TArray<double> StandFrames;
	TArray<double> DriveFrames;
	/** Held while it stands, to look at its front wheels turned. */
	double HeldSteer = 0.0;

	int32 DrivenFrames = 0;
	int32 TargetIndex = 0;
	int32 TargetShells = 0;
	std::size_t TargetCubes = 0;
	bool bTargetNew = true;
	bool bRingSeen = false;
	double SinceShot = 0.0;
	int32 LandedBefore = 0;

	TSet<TWeakObjectPtr<const AScrapDebris>> Seen;
	TWeakObjectPtr<const AScrapDebris> Turret;
	int32 TurretFrames = 0;
	double StillFor = 0.0;
	bool bAtRest = false;

	FString Stood;
	FString Drives;
	FString Shells;
	FString Loose;
	FString Falls;
	FString Failed;
};
