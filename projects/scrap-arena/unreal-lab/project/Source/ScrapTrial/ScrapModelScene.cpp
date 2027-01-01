#include "ScrapModelScene.h"

#include "AssetCompilingManager.h"
#include "Camera/CameraActor.h"
#include "Camera/CameraComponent.h"
#include "Components/InstancedStaticMeshComponent.h"
#include "Engine/World.h"
#include "GameFramework/PlayerController.h"
#include "Rules/Robot.h"
#include "ScrapGameMode.h"
#include "ScrapModels.h"
#include "ScrapShapes.h"
#include "ScrapShots.h"
#include "ScrapTank.h"
#include "UnrealClient.h"

namespace
{
	const char* const ShownPart = "heavy_cannon";
	// A cube half way along, on the side the camera looks at.
	constexpr Scrap::Cell ShownCube{ 1, 0, 3 };
	constexpr int32 MostAtCannon = 8;
	// Seconds.
	constexpr double ShownFor = 3.0;
	// What breaks off has gone by then.
	constexpr double ShownAfter = 6.0;

	Scrap::PartPtr FindCannon(const AScrapTank& Tank)
	{
		for (const Scrap::PartPtr& One : Tank.GetMachine()->GetParts())
		{
			if (One->Type.Id == ShownPart)
			{
				return One;
			}
		}
		return nullptr;
	}
}

FScrapModelScene::FScrapModelScene(const FString& InPicture)
	: PicturePath(InPicture)
{
}

void FScrapModelScene::PlaceCamera(APlayerController& Player, const AScrapTank& Tank) const
{
	// Ahead of the tank, to its right and a little above, looking at the middle of the cannon.
	const FVector From = Tank.GetActorTransform().TransformPosition(FVector(520.0, 400.0, 340.0));
	const FVector To = Tank.GetActorTransform().TransformPosition(FVector(300.0, 0.0, 225.0));
	ACameraActor* Camera = Player.GetWorld()->SpawnActor<ACameraActor>(From, (To - From).Rotation());
	Camera->GetCameraComponent()->SetFieldOfView(50.0f);
	Player.SetViewTarget(Camera);
}

void FScrapModelScene::Next(EStep To)
{
	Now = To;
	InStep = 0.0;
}

void FScrapModelScene::Picture(const TCHAR* Name) const
{
	if (!PicturePath.IsEmpty())
	{
		FScreenshotRequest::RequestScreenshot(PicturePath.Replace(TEXT(".png"), *FString::Printf(TEXT("-%s.png"), Name)), false, false);
	}
}

FString FScrapModelScene::Note(const AScrapTank& Tank)
{
	const Scrap::PartPtr Cannon = FindCannon(Tank);
	const UInstancedStaticMeshComponent* Boxes = Cannon ? Tank.GetDrawing().Find(Cannon.get()) : nullptr;
	if (!Boxes)
	{
		return TEXT("{}");
	}
	At = FString::Printf(TEXT("%d,%d,%d"), Cannon->From.At.X, Cannon->From.At.Y, Cannon->From.At.Z);
	FString Cubes;
	for (const Scrap::Cube& Cube : Cannon->Cubes)
	{
		Cubes += FString::Printf(TEXT("%s\"%d_%d_%d\""), Cubes.IsEmpty() ? TEXT("") : TEXT(","), Cube.Offset.X, Cube.Offset.Y, Cube.Offset.Z);
	}
	return FString::Printf(TEXT("{\"cubes\":[%s],%s}"), *Cubes, *ScrapModels::Describe(Tank, *Boxes));
}

bool FScrapModelScene::Step(AScrapGameMode& Mode, double Seconds)
{
	const AScrapTank& Tank = *Mode.GetTank();
	const Scrap::PartPtr Cannon = FindCannon(Tank);
	InStep += Seconds;
	SinceShot += Seconds;
#if WITH_EDITOR
	// What was just imported is drawn grey until its shaders are made: the pictures wait for them.
	FAssetCompilingManager::Get().FinishAllCompilation();
#endif
	switch (Now)
	{
	case EStep::Stand:
		if (InStep >= ShownFor)
		{
			Before = Note(Tank);
			Picture(TEXT("before"));
			Next(EStep::Fire);
		}
		break;
	case EStep::Fire:
	{
		if (!Cannon || Cannon->Cubes.size() < Cannon->Footprint.size())
		{
			Next(EStep::Look);
			break;
		}
		const Scrap::PartType& Gun = Scrap::FindType(ShownPart);
		if (SinceShot < Gun.FireInterval)
		{
			break;
		}
		if (Shells >= MostAtCannon)
		{
			Failed = TEXT("no cube came off");
			Next(EStep::Look);
			break;
		}
		for (const Scrap::Cube& Cube : Cannon->Cubes)
		{
			if (Cube.Offset == ShownCube)
			{
				// Straight at it from the right, and a little from above.
				const FVector Aim = ScrapShapes::ToUnreal(Scrap::CellCentre(Cube.At));
				const FTransform Pose = Tank.GetActorTransform();
				const FVector From = Pose.TransformPosition(Aim + FVector(0.0, 800.0, 80.0));
				Mode.GetShots()->Fire(From, Pose.TransformPosition(Aim) - From, Gun, nullptr);
				++Shells;
				SinceShot = 0.0;
			}
		}
		break;
	}
	case EStep::Look:
		if (InStep >= ShownAfter)
		{
			After = Note(Tank);
			Picture(TEXT("after"));
			Next(EStep::Over);
		}
		break;
	case EStep::Over:
		// A few frames later, for the last picture.
		return InStep > 0.1;
	}
	return false;
}

FString FScrapModelScene::Describe() const
{
	return FString::Printf(TEXT("{\"scenario\":\"model\",\"failed\":\"%s\",\"at\":[%s],\"shells\":%d,\"before\":%s,\"after\":%s,\"finished\":%s}\n"),
		*Failed, *At, Shells, *Before, *After, Failed.IsEmpty() ? TEXT("true") : TEXT("false"));
}
