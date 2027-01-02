#include "ScrapHud.h"

#include "Engine/Canvas.h"
#include "Engine/Engine.h"
#include "Engine/World.h"
#include "Rules/GameData.h"
#include "ScrapDebris.h"
#include "ScrapFirstScene.h"
#include "ScrapGameMode.h"
#include "ScrapShapes.h"
#include "ScrapShow.h"
#include "ScrapVehicle.h"

namespace
{
	FString Figures(const Scrap::Motion& Now)
	{
		return FString::Printf(TEXT("%.0f kg, %.1f m/s"), Now.Mass, Now.TopSpeed * Now.Mobility);
	}
}

void AScrapHud::Write(const FString& Row, float X, float Y, const FLinearColor& Color)
{
	DrawText(Row, FLinearColor::Black, X + 2.0f, Y + 2.0f, GEngine->GetMediumFont(), 1.4f);
	DrawText(Row, Color, X, Y, GEngine->GetMediumFont(), 1.4f);
}

void AScrapHud::DrawHUD()
{
	Super::DrawHUD();
	const AScrapVehicle* Vehicle = Cast<AScrapVehicle>(GetOwningPawn());
	const AScrapGameMode* Mode = GetWorld()->GetAuthGameMode<AScrapGameMode>();
	if (!Vehicle || !Vehicle->GetDriving() || !Mode || Mode->IsOnlyWatched())
	{
		return;
	}
	// First, so that everything else is over them.
	if (Vehicle->IsInSeat() && Scrap::GunnerSeat::HasEdges(Vehicle->GetSeat(), Vehicle->GetDriving()->Machine))
	{
		DrawCabin(Vehicle->GetSeat().Color);
	}
	if (Mode->GetFirstScene())
	{
		DrawFirstScene(*Mode, *Vehicle);
		return;
	}
	const Scrap::Motion& Now = Vehicle->GetDriving()->Machine.GetMotion();
	TArray<FString> Rows;
	Rows.Add(FString::Printf(TEXT("%.1f m/s of %.1f    %.0f kg    scrap %d"), Vehicle->GetSpeed(), Now.TopSpeed * Now.Mobility, Now.Mass, Mode->GetStock().Scrap));
	if (Now.bDrags)
	{
		Rows.Add(Now.Curvature > 0.0 ? TEXT("It pulls to the left") : TEXT("It pulls to the right"));
	}
	if (!Mode->IsGarageOpen())
	{
		Rows.Add(TEXT("W A S D drive, the mouse aims, its left button fires"));
		Rows.Add(TEXT("E opens the workshop, on the blue ground"));
		Rows.Add(TEXT("The building falls when its pillars go: the heavy cannon cuts them"));
		Rows.Add(TEXT("1 lose the left wheels, 2 the right ones"));
		Rows.Add(Vehicle->IsByForces() ? TEXT("Driven by forces. F drive by the game's formula") : TEXT("Driven by the game's formula. F drive by forces"));
		Rows.Add(TEXT("V the gunner's seat and back, R start again, Esc quit"));
	}
	float Y = 24.0f;
	for (const FString& Row : Rows)
	{
		Write(Row, 24.0f, Y, FLinearColor::White);
		Y += 26.0f;
	}
	const float MiddleX = Canvas->ClipX / 2.0f;
	const float MiddleY = Canvas->ClipY / 2.0f;
	if (!Mode->GetMessage().IsEmpty())
	{
		Write(Mode->GetMessage(), MiddleX - Mode->GetMessage().Len() * 5.0f, Canvas->ClipY * 0.2f, FLinearColor::Yellow);
	}
	if (Mode->IsGarageOpen())
	{
		DrawWorkshop(*Mode, *Vehicle, Y + 20.0f);
		return;
	}
	if (!Vehicle->CanFire())
	{
		Write(TEXT("The gun does not reach there"), MiddleX + 24.0f, MiddleY + 10.0f, FLinearColor(1.0f, 0.55f, 0.2f));
	}
	// Orange where the gun cannot fire.
	const FLinearColor Cross = Vehicle->CanFire() ? FLinearColor::White : FLinearColor(1.0f, 0.35f, 0.05f);
	for (const float Side : { -1.0f, 1.0f })
	{
		DrawLine(MiddleX + Side * 5.0f, MiddleY, MiddleX + Side * 16.0f, MiddleY, Cross, 2.0f);
		DrawLine(MiddleX, MiddleY + Side * 5.0f, MiddleX, MiddleY + Side * 16.0f, Cross, 2.0f);
	}
}

/** The edges of the gunner's cabin: four plain bars, until there is a model. */
void AScrapHud::DrawCabin(const Scrap::Rgb& Color)
{
	using namespace Scrap::GunnerSeat;
	const float Wide = Canvas->ClipX;
	const float High = Canvas->ClipY;
	const float Post = Wide * static_cast<float>(PostShare);
	const float Roof = High * static_cast<float>(RoofShare);
	const float Lower = High * static_cast<float>(LowerShare);
	const FLinearColor Steel(static_cast<float>(Color.R), static_cast<float>(Color.G), static_cast<float>(Color.B));
	DrawRect(Steel, 0.0f, 0.0f, Post, High);
	DrawRect(Steel, Wide - Post, 0.0f, Post, High);
	DrawRect(Steel, Post, 0.0f, Wide - 2.0f * Post, Roof);
	DrawRect(Steel, Post, High - Lower, Wide - 2.0f * Post, Lower);
}

float AScrapHud::WriteBacked(const FString& Row, float X, float Y, float Share, const FLinearColor& Color)
{
	// A line of text is 24 high at 900 lines: its letters are then 16 or more.
	const float Unit = Canvas->ClipY / 900.0f;
	UFont* Font = GEngine->GetMediumFont();
	float Wide = 0.0f;
	float High = 0.0f;
	GetTextSize(Row, Wide, High, Font, 1.0f);
	const float Scale = 24.0f * Unit / FMath::Max(High, 1.0f);
	const float Left = X - Wide * Scale * Share;
	const float Edge = 6.0f * Unit;
	DrawRect(FLinearColor(0.0f, 0.0f, 0.0f, 0.75f), Left - Edge, Y - Edge, Wide * Scale + 2.0f * Edge, 24.0f * Unit + 2.0f * Edge);
	DrawText(Row, Color, Left, Y, Font, Scale);
	return 24.0f * Unit + 2.0f * Edge;
}

/** Four arms, or a struck circle where the gun cannot reach. White on black, to be seen on anything. */
void AScrapHud::DrawCross(float X, float Y, bool bStruck)
{
	const float Unit = Canvas->ClipY / 900.0f;
	for (const bool bEdge : { true, false })
	{
		const FLinearColor Color = bEdge ? FLinearColor::Black : FLinearColor::White;
		const float Thick = (bEdge ? 5.0f : 2.0f) * Unit;
		const auto Line = [&](float FromX, float FromY, float ToX, float ToY)
		{
			DrawLine(X + FromX * Unit, Y + FromY * Unit, X + ToX * Unit, Y + ToY * Unit, Color, Thick);
		};
		if (!bStruck)
		{
			for (const float Side : { -1.0f, 1.0f })
			{
				Line(Side * 5.0f, 0.0f, Side * 16.0f, 0.0f);
				Line(0.0f, Side * 5.0f, 0.0f, Side * 16.0f);
			}
			continue;
		}
		constexpr int32 Sides = 24;
		constexpr float Radius = 16.0f;
		for (int32 Side = 0; Side < Sides; ++Side)
		{
			const float From = UE_TWO_PI * Side / Sides;
			const float To = UE_TWO_PI * (Side + 1) / Sides;
			Line(Radius * FMath::Cos(From), Radius * FMath::Sin(From), Radius * FMath::Cos(To), Radius * FMath::Sin(To));
		}
		Line(-Radius * UE_INV_SQRT_2, Radius * UE_INV_SQRT_2, Radius * UE_INV_SQRT_2, -Radius * UE_INV_SQRT_2);
	}
}

void AScrapHud::DrawFirstScene(const AScrapGameMode& Mode, const AScrapVehicle& Vehicle)
{
	using Scrap::FirstScene::Because;
	using EPhase = Scrap::FirstScene::Step;
	const FScrapFirstScene& Scene = *Mode.GetFirstScene();
	const EPhase Phase = Scene.Rules.GetStep();
	const FLinearColor White = FLinearColor::White;
	const float Unit = Canvas->ClipY / 900.0f;
	const float MiddleX = Canvas->ClipX / 2.0f;
	const float MiddleY = Canvas->ClipY / 2.0f;
	const float Left = 30.0f * Unit;

	// What to do, and until the first shot with which keys.
	float Y = 30.0f * Unit;
	if (!Scene.HasFired())
	{
		Y += WriteBacked(TEXT("WASD drive \u00B7 Mouse aim \u00B7 Left fire \u00B7 V view"), Left, Y, 0.0f, White) + 4.0f * Unit;
	}
	if (Phase == EPhase::Cut || Phase == EPhase::Collect)
	{
		WriteBacked(Phase == EPhase::Cut ? TEXT("Cut off the tank's turret") : TEXT("Collect the turret"), Left, Y, 0.0f, White);
	}

	// Only where there is something to hear.
	if (Mode.GetShow()->HasSounds())
	{
		WriteBacked(Scene.Rules.IsSoundOn() ? TEXT("M  Sound: on") : TEXT("M  Sound: off"), Canvas->ClipX - Left, 30.0f * Unit, 1.0f, White);
	}

	// The turret on the ground, by its name.
	if (const AScrapDebris* Turret = Scene.GetTurret())
	{
		const FBox Around = Turret->GetComponentsBoundingBox();
		const FVector At = Project(FVector(Around.GetCenter().X, Around.GetCenter().Y, Around.Max.Z + 60.0));
		if (At.Z > 0.0)
		{
			const float X = static_cast<float>(At.X);
			const float Top = static_cast<float>(At.Y);
			const float Half = 9.0f * Unit;
			for (const bool bEdge : { true, false })
			{
				const FLinearColor Color = bEdge ? FLinearColor::Black : White;
				const float Thick = (bEdge ? 5.0f : 2.0f) * Unit;
				DrawLine(X - Half, Top, X, Top - Half, Color, Thick);
				DrawLine(X, Top - Half, X + Half, Top, Color, Thick);
				DrawLine(X + Half, Top, X, Top + Half, Color, Thick);
				DrawLine(X, Top + Half, X - Half, Top, Color, Thick);
			}
			WriteBacked(TEXT("Turret"), X + Half + 14.0f * Unit, Top - 12.0f * Unit, 0.0f, White);
		}
	}

	// Not while the turret is only on its way there: then the gun will reach.
	const Scrap::Reach Reach = Vehicle.GetReach();
	DrawCross(MiddleX, MiddleY, Reach != Scrap::Reach::Ok);
	// The words only while there is something to cut: close to the turret they would say it all the time.
	if (Reach != Scrap::Reach::Ok && Phase == EPhase::Cut)
	{
		WriteBacked(Reach == Scrap::Reach::Low ? TEXT("Too low for your gun") : Reach == Scrap::Reach::High ? TEXT("Too high for your gun") : TEXT("Your gun cannot turn that far"),
			MiddleX, MiddleY + 40.0f * Unit, 0.5f, White);
	}

	// How it went.
	const FString Notice = Phase == EPhase::Done ? (Scene.Rules.CanRestart() ? TEXT("Done \u00B7 Enter to play again") : TEXT("Turret recovered"))
		: Phase != EPhase::Failed ? TEXT("")
		: Scene.Rules.WhyFailed() == Because::CoreFirst ? TEXT("The tank's core went first \u00B7 Enter to try again")
		: TEXT("The turret broke \u00B7 Enter to try again");
	if (!Notice.IsEmpty())
	{
		WriteBacked(Notice, MiddleX, 660.0f * Unit, 0.5f, White);
	}

	// The machine, and its gun between two shots.
	const auto Bar = [&](float X, float Share)
	{
		DrawRect(FLinearColor(0.0f, 0.0f, 0.0f, 0.75f), X - 6.0f * Unit, 834.0f * Unit, 212.0f * Unit, 20.0f * Unit);
		DrawRect(White, X, 838.0f * Unit, 200.0f * Unit * static_cast<float>(FMath::Clamp(Share, 0.0f, 1.0f)), 12.0f * Unit);
	};
	const double Whole = Scrap::CoreHealthWhenWhole();
	const double Core = Scrap::CoreHealth(Vehicle.GetDriving()->Machine);
	WriteBacked(FString::Printf(TEXT("CORE  %d / %d"), FMath::CeilToInt32(Core), FMath::CeilToInt32(Whole)), Left, 800.0f * Unit, 0.0f, White);
	Bar(Left, static_cast<float>(Core / Whole));
	const float Ready = static_cast<float>(Vehicle.GetReadiness());
	const float GunX = Left + 260.0f * Unit;
	WriteBacked(Ready >= 1.0f ? TEXT("HEAVY CANNON  ready") : TEXT("HEAVY CANNON"), GunX, 800.0f * Unit, 0.0f, White);
	Bar(GunX, Ready);
}

/** The slots, the parts that go in the chosen one, and what the vehicle becomes with each. */
void AScrapHud::DrawWorkshop(const AScrapGameMode& Mode, const AScrapVehicle& Vehicle, float Y)
{
	const Scrap::Robot& Machine = Vehicle.GetDriving()->Machine;
	const std::vector<Scrap::Placement> Design = Scrap::DesignOf(Machine);
	const FLinearColor Green(0.3f, 1.0f, 0.55f);
	Write(TEXT("WORKSHOP    W S choose a place, 1 2 mount a part, E leave"), 24.0f, Y, FLinearColor::White);
	Y += 36.0f;
	for (const Scrap::Slot& Place : Scrap::VehicleSlots())
	{
		const bool bChosen = &Place == &Mode.GetSlot();
		const FLinearColor Color = bChosen ? FLinearColor::Yellow : FLinearColor::White;
		const Scrap::Placement* Has = Scrap::InSlot(Design, Place);
		const FString Name = Has ? ScrapShapes::Words(Scrap::FindType(Has->Type).Name) : FString(TEXT("empty"));
		int32 Ready = 0;
		for (const Scrap::Placement& One : Place.Takes)
		{
			Ready += Mode.GetStock().CountOf(One.Type);
		}
		Write(FString::Printf(TEXT("%s %s: %s%s"), bChosen ? TEXT(">") : TEXT("  "), *ScrapShapes::Words(Place.Name), *Name, Ready > 0 ? TEXT("    + a part to mount") : TEXT("")), 24.0f, Y, Color);
		Y += 26.0f;
		for (const Scrap::PartPtr& One : Machine.GetParts())
		{
			if (bChosen && Has && One->Type.Id == Has->Type)
			{
				const FVector At = Project(Vehicle.MeasuredPose().TransformPosition(ScrapShapes::ToUnreal(One->Middle())));
				Write(ScrapShapes::Words(Place.Name).ToUpper(), static_cast<float>(At.X), static_cast<float>(At.Y), Color);
			}
		}
	}
	Y += 10.0f;
	Write(FString::Printf(TEXT("Now: %s"), *Figures(Machine.GetMotion())), 24.0f, Y, FLinearColor::White);
	Y += 26.0f;
	const std::vector<std::string> Choices = Mode.GetChoices();
	for (std::size_t Index = 0; Index < Choices.size(); ++Index)
	{
		const Scrap::Robot With(Scrap::WithPart(Design, Mode.GetSlot(), Choices[Index]));
		Write(FString::Printf(TEXT("%d  %s: %s"), static_cast<int32>(Index) + 1, *ScrapShapes::Words(Scrap::FindType(Choices[Index]).Name), *Figures(With.GetMotion())), 24.0f, Y, Green);
		Y += 26.0f;
	}
	if (Choices.empty())
	{
		Write(TEXT("No collected part goes here"), 24.0f, Y, FLinearColor::White);
	}
}
