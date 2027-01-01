#include "ScrapHud.h"

#include "Engine/Canvas.h"
#include "Engine/Engine.h"
#include "Engine/World.h"
#include "ScrapGameMode.h"
#include "ScrapShapes.h"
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
		Rows.Add(TEXT("R start again, Esc quit"));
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
