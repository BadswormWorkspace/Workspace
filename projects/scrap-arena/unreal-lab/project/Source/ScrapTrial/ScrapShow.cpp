#include "ScrapShow.h"

#include "Components/AudioComponent.h"
#include "Components/PointLightComponent.h"
#include "Components/PrimitiveComponent.h"
#include "Components/StaticMeshComponent.h"
#include "Engine/StaticMesh.h"
#include "Misc/FileHelper.h"
#include "Misc/Paths.h"
#include "ScrapDebris.h"
#include "ScrapShapes.h"
#include "ScrapTank.h"
#include "Sound/SoundWaveProcedural.h"

using Scrap::FirstScene::Happened;
using Scrap::Show::Sound;

namespace
{
	// How far a sound is heard as it is, and how much farther until it is gone, in cm. To be judged by ear.
	constexpr float Near = 3000.0f;
	constexpr float Fades = 12000.0f;
	constexpr float FlashLight = 60000.0f;
}

AScrapShow::AScrapShow()
{
	PrimaryActorTick.bCanEverTick = true;
	SetRootComponent(CreateDefaultSubobject<USceneComponent>(TEXT("Root")));
	Flash = CreateDefaultSubobject<UStaticMeshComponent>(TEXT("Flash"));
	Light = CreateDefaultSubobject<UPointLightComponent>(TEXT("Light"));
	Flash->SetMobility(EComponentMobility::Movable);
	Flash->SetCollisionProfileName(TEXT("NoCollision"));
	Flash->SetCastShadow(false);
	Flash->SetupAttachment(GetRootComponent());
	Flash->SetVisibility(false);
	Light->SetupAttachment(GetRootComponent());
	Light->SetMobility(EComponentMobility::Movable);
	Light->SetCastShadows(false);
	Light->SetLightColor(FLinearColor(1.0f, 0.62f, 0.28f));
	Light->SetAttenuationRadius(900.0f);
	Light->SetIntensity(0.0f);
}

void AScrapShow::ReadSounds(const FString& Folder)
{
	const auto Read = [&](const TCHAR* Name, Scrap::Show::Wave& Out)
	{
		TArray<uint8> File;
		const bool bRead = FFileHelper::LoadFileToArray(File, *FPaths::Combine(Folder, Name), FILEREAD_Silent)
			&& Scrap::Show::ReadWave(std::vector<std::uint8_t>(File.GetData(), File.GetData() + File.Num()), Out);
		if (!bRead)
		{
			UE_LOG(LogTemp, Warning, TEXT("First scene: no sound in %s"), Name);
		}
		return bRead;
	};
	const auto ReadTakes = [&](Sound For, const TCHAR* Name, int32 Many)
	{
		for (int32 Take = 1; Take <= Many; ++Take)
		{
			Scrap::Show::Wave One;
			if (Read(*FString::Printf(TEXT("%s_%d.wav"), Name, Take), One))
			{
				Takes.FindOrAdd(For).Add(MoveTemp(One));
			}
		}
	};
	Read(TEXT("audio/tank/b/idle.wav"), Engine);
	ReadTakes(Sound::Shot, TEXT("audio/tank/b/shot"), 3);
	ReadTakes(Sound::Steel, TEXT("game/data/audio/impact/impact_steel"), 4);
	ReadTakes(Sound::Concrete, TEXT("game/data/audio/impact/impact_concrete"), 4);
}

UAudioComponent* AScrapShow::Start(const Scrap::Show::Wave& What, const FVector& At, double Gain, bool bLoops)
{
	UAudioComponent* Voice = NewObject<UAudioComponent>(this);
	USoundWaveProcedural* Wave = NewObject<USoundWaveProcedural>(Voice);
	Wave->SetSampleRate(What.Rate);
	Wave->NumChannels = What.Channels;
	Wave->Duration = bLoops ? INDEFINITELY_LOOPING_DURATION : static_cast<float>(What.Seconds());
	Wave->QueueAudio(What.Samples.data(), static_cast<int32>(What.Samples.size()));
	Voice->bAutoActivate = false;
	Voice->bOverrideAttenuation = true;
	Voice->AttenuationOverrides.AttenuationShapeExtents = FVector(Near, 0.0, 0.0);
	Voice->AttenuationOverrides.FalloffDistance = Fades;
	Voice->SetSound(Wave);
	Voice->SetVolumeMultiplier(static_cast<float>(Gain));
	Voice->RegisterComponent();
	Voice->SetWorldLocation(At);
	Voice->Play();
	return Voice;
}

/** All that plays stops at once, but the tank's engine, which fades. */
void AScrapShow::Hush()
{
	for (const FPlaying& One : Playing)
	{
		if (UAudioComponent* Voice = One.Voice.Get())
		{
			Voice->DestroyComponent();
		}
	}
	Playing.Empty();
}

void AScrapShow::Play(const Scrap::FirstScene::Event& One, bool bSound)
{
	const FVector At = ScrapShapes::ToUnreal(One.At);
	if (One.Is == Happened::Restarted)
	{
		Hush();
		Clouds.Empty();
		FlashLeft = 0.0;
		SinceOff = Scrap::Show::SteelSeconds;
		return;
	}
	if (const Scrap::Show::Puff Looks = Scrap::Show::PuffOf(One); Looks.Grains > 0)
	{
		Clouds.Add(FCloud{ Looks, One.Is == Happened::TurretOff ? Ring : At });
	}
	if (One.Is == Happened::TurretOff)
	{
		CameOff = Ring;
		SinceOff = 0.0;
	}
	if (One.Is == Happened::ShotFired)
	{
		FlashLeft = Scrap::Show::FlashSeconds;
		// Longer than wide, the way the shell goes.
		Flash->SetWorldTransform(FTransform(ScrapShapes::ToUnreal(One.Direction).Rotation(), At, FVector(0.9, 0.35, 0.35)));
		// Over it, or it would light the flash only from within.
		Light->SetWorldLocation(At + FVector(0.0, 0.0, 60.0));
	}
	const Sound What = Scrap::Show::SoundOf(One);
	const TArray<Scrap::Show::Wave>* All = Takes.Find(What);
	if (!bSound || !All)
	{
		return;
	}
	const bool bShot = What == Sound::Shot;
	const Scrap::Show::Wave& Take = (*All)[bShot ? Shots++ % All->Num() : FMath::RandRange(0, All->Num() - 1)];
	Playing.Add(FPlaying{ Start(Take, At, bShot ? Scrap::Show::ShotGain : Scrap::Show::ImpactGain, false), Take.Seconds() + 0.2 });
}

bool AScrapShow::Follow(const AScrapTank& Tank, const AScrapDebris* Turret, bool bSound)
{
	// Where the last shell hit is too deep in the machine to be seen. The ring's place on the tank never
	// changes: it is worked out once, and not in every frame.
	static const FVector RingOnTank = ScrapShapes::ToUnreal(Scrap::Show::RingTop());
	Ring = Tank.GetActorTransform().TransformPosition(RingOnTank);
	// Only as it is turned off: what fades from then on is left to end.
	if (bWasOn && !bSound)
	{
		Hush();
	}
	bWasOn = bSound;
	const bool bRuns = bSound && !Engine.Samples.empty() && Tank.GetMachine() && Scrap::CoreHealth(*Tank.GetMachine()) > 0.0;
	UAudioComponent* Voice = EngineVoice.Get();
	if (bRuns && !Voice)
	{
		EngineVoice = Start(Engine, Tank.GetActorLocation() + FVector(0.0, 0.0, 100.0), Scrap::Show::EngineGain, true);
	}
	else if (!bRuns && Voice)
	{
		Voice->FadeOut(static_cast<float>(Scrap::Show::EngineFadeSeconds), 0.0f);
		Playing.Add(FPlaying{ Voice, Scrap::Show::EngineFadeSeconds + 0.1 });
		EngineVoice = nullptr;
	}
	else if (Voice)
	{
		// The same again, before it runs out.
		USoundWaveProcedural* Wave = Cast<USoundWaveProcedural>(Voice->Sound);
		if (Wave->GetAvailableAudioByteCount() < static_cast<int32>(Engine.Samples.size()) / 2)
		{
			Wave->QueueAudio(Engine.Samples.data(), static_cast<int32>(Engine.Samples.size()));
		}
	}
	if (Turret != Watched.Get())
	{
		Watched = Turret;
		Fall = Scrap::Show::Landing();
	}
	const UPrimitiveComponent* Body = Turret ? Cast<UPrimitiveComponent>(Turret->GetRootComponent()) : nullptr;
	return Body && Fall.Step(Body->GetPhysicsLinearVelocity().Z / 100.0);
}

void AScrapShow::Tick(float DeltaSeconds)
{
	Super::Tick(DeltaSeconds);
	FlashLeft = FMath::Max(FlashLeft - DeltaSeconds, 0.0);
	if (!Flash->GetStaticMesh())
	{
		UStaticMesh* Ball = LoadObject<UStaticMesh>(nullptr, TEXT("/Engine/BasicShapes/Sphere.Sphere"));
		Flash->SetStaticMesh(Ball);
		Flash->SetMaterial(0, ScrapShapes::Paint(Flash, Scrap::Rgb{ 1.0, 0.72, 0.35 }));
		Dust.Shape = Ball;
		Dust.Look = ScrapShapes::Paint(this, Scrap::Rgb{ 0.45, 0.43, 0.39 });
		UStaticMesh* Cube = LoadObject<UStaticMesh>(nullptr, TEXT("/Engine/BasicShapes/Cube.Cube"));
		Sparks.Shape = Cube;
		Sparks.Look = ScrapShapes::Paint(this, Scrap::Rgb{ 1.0, 0.72, 0.2 });
		Steel.Shape = Cube;
		// The tank's own steel, 554f4b.
		Steel.Look = ScrapShapes::Paint(this, Scrap::Rgb{ 0.333, 0.31, 0.294 });
	}
	Flash->SetVisibility(FlashLeft > 0.0);
	Light->SetIntensity(FlashLight * static_cast<float>(FlashLeft / Scrap::Show::FlashSeconds));
	DrawDust(DeltaSeconds);
	DrawChips(DeltaSeconds);
	for (FPlaying& One : Playing)
	{
		One.Left -= DeltaSeconds;
		if (UAudioComponent* Voice = One.Left <= 0.0 ? One.Voice.Get() : nullptr)
		{
			Voice->DestroyComponent();
		}
	}
	Playing.RemoveAll([](const FPlaying& One) { return One.Left <= 0.0; });
}

void AScrapShow::Draw(FScrapBits& Bits, const TArray<FTransform>& Places)
{
	while (Bits.Made.Num() < Places.Num())
	{
		UStaticMeshComponent* One = NewObject<UStaticMeshComponent>(this);
		One->SetMobility(EComponentMobility::Movable);
		One->SetStaticMesh(Bits.Shape);
		One->SetMaterial(0, Bits.Look);
		One->SetCollisionProfileName(TEXT("NoCollision"));
		One->SetCastShadow(false);
		One->SetupAttachment(GetRootComponent());
		One->RegisterComponent();
		Bits.Made.Add(One);
	}
	for (int32 Index = 0; Index < Bits.Made.Num(); ++Index)
	{
		if (Places.IsValidIndex(Index))
		{
			Bits.Made[Index]->SetWorldTransform(Places[Index]);
		}
		Bits.Made[Index]->SetVisibility(Places.IsValidIndex(Index));
	}
}

void AScrapShow::DrawChips(double Seconds)
{
	const std::vector<Scrap::Show::Chip> All = Scrap::Show::ChipsAt(SinceOff);
	SinceOff += Seconds;
	TArray<FTransform> Places[2];
	for (const Scrap::Show::Chip& One : All)
	{
		const FQuat Turned = FRotationMatrix::MakeFromX(ScrapShapes::ToUnreal(One.Along)).ToQuat() * FQuat(FVector::ForwardVector, One.Roll);
		Places[One.bSpark ? 0 : 1].Add(FTransform(Turned, CameOff + ScrapShapes::ToUnreal(One.At), FVector(One.Size.X, One.Size.Y, One.Size.Z)));
	}
	Draw(Sparks, Places[0]);
	Draw(Steel, Places[1]);
}

void AScrapShow::DrawDust(double Seconds)
{
	TArray<FTransform> Places;
	for (FCloud& Cloud : Clouds)
	{
		Cloud.Age += Seconds;
		for (int32 Index = 0; Index < Cloud.Looks.Grains; ++Index)
		{
			const Scrap::Show::Speck One = Scrap::Show::GrainAt(Cloud.Looks, Index, Cloud.Age);
			if (One.Size > 0.0)
			{
				Places.Add(FTransform(FQuat::Identity, Cloud.At + ScrapShapes::ToUnreal(One.At), FVector(One.Size)));
			}
		}
	}
	Clouds.RemoveAll([](const FCloud& Cloud) { return Cloud.Age >= Cloud.Looks.Seconds; });
	Draw(Dust, Places);
}
