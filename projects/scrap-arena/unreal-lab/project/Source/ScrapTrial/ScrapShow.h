#pragma once

#include "CoreMinimal.h"
#include "GameFramework/Actor.h"
#include "Rules/Show.h"
#include "ScrapShow.generated.h"

class AScrapDebris;
class AScrapTank;
class UAudioComponent;
class UMaterialInterface;
class UPointLightComponent;
class UStaticMesh;
class UStaticMeshComponent;

/**
 * Small shapes of one kind. Each is a component of its own, made once and then moved: drawn
 * together as instances, what smooths the picture from frame to frame wiped them out.
 */
USTRUCT()
struct FScrapBits
{
	GENERATED_BODY()

	UPROPERTY()
	TObjectPtr<UStaticMesh> Shape;
	UPROPERTY()
	TObjectPtr<UMaterialInterface> Look;
	UPROPERTY()
	TArray<TObjectPtr<UStaticMeshComponent>> Made;
};

/**
 * What the first scene shows and plays besides its machines (issue #545): a flash at the muzzle,
 * dust, what flies as the turret comes off, and teo's sounds. What each event gives is in
 * Rules/Show.h. It changes nothing in the scene.
 *
 * The sounds are plain .wav files, read as the game starts from the folder in -TrialSounds=: they
 * are not in Git and not in the project. Without the folder, or one of them, the scene is silent
 * there, and the log says so.
 */
UCLASS()
class AScrapShow : public AActor
{
	GENERATED_BODY()

public:
	AScrapShow();
	virtual void Tick(float DeltaSeconds) override;

	void ReadSounds(const FString& Folder);
	/** Whether there is anything to hear. */
	bool HasSounds() const { return !Engine.Samples.empty() || !Takes.IsEmpty(); }
	void Play(const Scrap::FirstScene::Event& One, bool bSound);
	/** One frame: the tank's engine while its core stands, and the turret's fall. True once, as the turret lands. */
	bool Follow(const AScrapTank& Tank, const AScrapDebris* Turret, bool bSound);

private:
	struct FCloud
	{
		Scrap::Show::Puff Looks;
		FVector At;
		double Age = 0.0;
	};
	struct FPlaying
	{
		TWeakObjectPtr<UAudioComponent> Voice;
		double Left = 0.0;
	};
	UAudioComponent* Start(const Scrap::Show::Wave& What, const FVector& At, double Gain, bool bLoops);
	void Hush();
	/** One at each place, and the rest unseen. */
	void Draw(FScrapBits& Bits, const TArray<FTransform>& Places);
	void DrawDust(double Seconds);
	void DrawChips(double Seconds);

	UPROPERTY()
	FScrapBits Dust;
	/** What flies as the turret comes off. */
	UPROPERTY()
	FScrapBits Sparks;
	UPROPERTY()
	FScrapBits Steel;
	UPROPERTY()
	TObjectPtr<UStaticMeshComponent> Flash;
	UPROPERTY()
	TObjectPtr<UPointLightComponent> Light;
	TArray<FCloud> Clouds;
	double FlashLeft = 0.0;
	/** Where the tank's turret comes off. */
	FVector Ring;
	FVector CameOff;
	/** Since the turret came off: long ago, until it does. */
	double SinceOff = 1000.0;

	TMap<Scrap::Show::Sound, TArray<Scrap::Show::Wave>> Takes;
	Scrap::Show::Wave Engine;
	TWeakObjectPtr<UAudioComponent> EngineVoice;
	TArray<FPlaying> Playing;
	bool bWasOn = false;
	int32 Shots = 0;

	TWeakObjectPtr<const AScrapDebris> Watched;
	Scrap::Show::Landing Fall;
};
