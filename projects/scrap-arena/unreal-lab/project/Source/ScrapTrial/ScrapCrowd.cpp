#include "ScrapCrowd.h"

#include "Camera/CameraActor.h"
#include "Camera/CameraComponent.h"
#include "Engine/World.h"
#include "EngineUtils.h"
#include "GameFramework/PlayerController.h"
#include "HAL/PlatformTime.h"
#include "ScrapDebris.h"
#include "ScrapFrames.h"
#include "ScrapGameMode.h"
#include "ScrapShapes.h"
#include "ScrapShots.h"
#include "ScrapVehicle.h"

namespace
{
	// Seconds: they settle on their wheels, then a minute is timed.
	constexpr double SettlesFor = 3.0;
	constexpr double LastsFor = 63.0;
}

FScrapCrowd::FScrapCrowd(int32 Count)
{
	const std::vector<Scrap::Circle> Planned = Scrap::PlanCrowd(Count);
	Camera = Scrap::ViewOf(Planned);
	for (const Scrap::Circle& Each : Planned)
	{
		Places.AddDefaulted_GetRef().Round = Each;
	}
}

void FScrapCrowd::Spawn(UWorld& World)
{
	for (FPlace& Each : Places)
	{
		AScrapVehicle* Vehicle = World.SpawnActor<AScrapVehicle>();
		Vehicle->bOrdered = true;
		Vehicle->Build(Scrap::VehicleDesign(true), true, FTransform(ScrapShapes::Heading(Each.Round.Yaw), ScrapShapes::ToUnreal(Each.Round.At(Each.Round.Yaw))));
		Each.Vehicle = Vehicle;
	}
}

void FScrapCrowd::PlaceCamera(APlayerController& Player) const
{
	ACameraActor* Eye = Player.GetWorld()->SpawnActor<ACameraActor>(ScrapShapes::ToUnreal(Camera.At), FRotator(-FMath::RadiansToDegrees(Camera.Pitch), 0.0, 0.0));
	Eye->GetCameraComponent()->SetFieldOfView(static_cast<float>(FMath::RadiansToDegrees(2.0 * FMath::Atan(Scrap::HalfWidth))));
	Eye->GetCameraComponent()->PostProcessSettings.bOverride_AutoExposureBias = true;
	Eye->GetCameraComponent()->PostProcessSettings.AutoExposureBias = -0.3f;
	Player.SetViewTarget(Eye);
}

bool FScrapCrowd::FindOther(int32 Index, Scrap::Vec& Out) const
{
	const int32 Other = Index ^ 1;
	if (!Places.IsValidIndex(Other) || !Places[Other].Vehicle.IsValid())
	{
		return false;
	}
	Out = ScrapShapes::ToGame(Places[Other].Vehicle->MeasuredPose().GetLocation());
	return true;
}

bool FScrapCrowd::Step(AScrapGameMode& Mode, double Seconds)
{
	const double Wall = FPlatformTime::Seconds() * 1000.0;
	const bool bTimed = Total >= SettlesFor;
	if (bTimed)
	{
		Frames.Add(Wall - LastWall);
	}
	LastWall = Wall;
	Total += Seconds;

	int32 Loose = 0;
	for (TActorIterator<AScrapDebris> Each(Mode.GetWorld()); Each; ++Each)
	{
		++Loose;
	}
	MostLoose = FMath::Max(MostLoose, Loose);
	Fired = Mode.GetShots()->GetFired();

	for (int32 Index = 0; Index < Places.Num(); ++Index)
	{
		FPlace& Each = Places[Index];
		AScrapVehicle* Vehicle = Each.Vehicle.Get();
		const AScrapVehicle* Next = Places[(Index + 1) % Places.Num()].Vehicle.Get();
		if (!Vehicle || !Next)
		{
			continue;
		}
		const FTransform Pose = Vehicle->MeasuredPose();
		const Scrap::Vec At = ScrapShapes::ToGame(Pose.GetLocation());
		const double Speed = Vehicle->GetSpeed();
		Each.Driven += Speed * Seconds;
		if (bTimed)
		{
			Each.Seen += Scrap::Sees(Camera, At) ? 1 : 0;
			Each.Farthest = FMath::Max(Each.Farthest, FVector::Dist(Pose.GetLocation(), ScrapShapes::ToUnreal(Camera.At)) / 100.0);
		}
		Each.Lowest = FMath::Min(Each.Lowest, At.Y);
		Each.Highest = FMath::Max(Each.Highest, At.Y);
		Scrap::Vec Other;
		const bool bPaired = FindOther(Index, Other);
		const Scrap::Orders Now = bTimed ? Scrap::FollowCircle(Each.Round, At, -FMath::DegreesToRadians(Pose.Rotator().Yaw), Speed, bPaired ? &Other : nullptr) : Scrap::Orders();
		Vehicle->Order(Now.Throttle, Now.Steer, Next->GetMiddle(), bTimed);
	}
	return Total >= LastsFor;
}

bool FScrapCrowd::Strike(const FVector& From, const FVector& To, double Nearest, double Blow, double Blast, const AActor* Shooter)
{
	FPlace* Struck = nullptr;
	Scrap::Entry Where;
	Where.Share = Nearest;
	for (FPlace& Each : Places)
	{
		const AScrapVehicle* Vehicle = Each.Vehicle.Get();
		Scrap::Entry Met;
		if (Vehicle && Vehicle != Shooter && Vehicle->Meets(From, To, Met) && Met.Share < Where.Share)
		{
			Struck = &Each;
			Where = Met;
		}
	}
	if (!Struck)
	{
		return false;
	}
	++Struck->Hits;
	AScrapVehicle* Hit = Struck->Vehicle.Get();
	if (!Hit->Strike(Where, (To - From).GetSafeNormal(), Blow, Blast))
	{
		++Struck->Lost;
		Scrap::Vec Other;
		const bool bPaired = FindOther(static_cast<int32>(Struck - Places.GetData()), Other);
		const Scrap::Circle Again = Struck->Round.Back(bPaired ? &Other : nullptr);
		Hit->Build(Scrap::VehicleDesign(true), true, FTransform(ScrapShapes::Heading(Again.Yaw), ScrapShapes::ToUnreal(Again.At(Again.Yaw))));
	}
	return true;
}

FString FScrapCrowd::Describe(const FString& Machine) const
{
	FString All;
	for (const FPlace& Each : Places)
	{
		All += FString::Printf(TEXT("%s{\"driven_m\":%.1f,\"hits\":%d,\"lost\":%d,\"seen_percent\":%.1f,\"farthest_m\":%.1f,\"lowest_m\":%.2f,\"highest_m\":%.2f}"), All.IsEmpty() ? TEXT("") : TEXT(","),
			Each.Driven, Each.Hits, Each.Lost, 100.0 * Each.Seen / FMath::Max(Frames.Num(), 1), Each.Farthest, Each.Lowest, Each.Highest);
	}
	return FString::Printf(TEXT("{\"scenario\":\"crowd\",\"count\":%d,\"total_s\":%.2f,\"fired\":%d,\"most_loose\":%d,\"vehicles\":[%s],\"frames\":%s,%s,\"finished\":true}\n"),
		Places.Num(), Total, Fired, MostLoose, *All, *DescribeFrames(Frames), *Machine);
}
