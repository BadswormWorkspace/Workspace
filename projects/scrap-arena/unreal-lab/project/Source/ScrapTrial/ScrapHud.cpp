#include "ScrapHud.h"

#include "Engine/Engine.h"
#include "ScrapVehicle.h"

void AScrapHud::DrawHUD()
{
	Super::DrawHUD();
	const AScrapVehicle* Vehicle = Cast<AScrapVehicle>(GetOwningPawn());
	if (!Vehicle || !Vehicle->GetDriving())
	{
		return;
	}
	const Scrap::Driving& Driving = *Vehicle->GetDriving();
	const Scrap::Motion& Now = Driving.Machine.GetMotion();
	TArray<FString> Rows;
	Rows.Add(FString::Printf(TEXT("%.1f m/s of %.1f    %.0f kg"), Vehicle->GetSpeed(), Now.TopSpeed * Now.Mobility, Now.Mass));
	if (Now.bDrags)
	{
		Rows.Add(Now.Curvature > 0.0 ? TEXT("It pulls to the left") : TEXT("It pulls to the right"));
	}
	Rows.Add(TEXT("W A S D drive, the mouse looks"));
	Rows.Add(TEXT("1 lose the left wheels, 2 the right ones"));
	Rows.Add(Vehicle->HasCannon() ? TEXT("3 whole again, with the light gun") : TEXT("3 whole again, with the heavy cannon"));
	Rows.Add(Vehicle->IsByForces() ? TEXT("Driven by forces. F drive by the game's formula") : TEXT("Driven by the game's formula. F drive by forces"));
	Rows.Add(TEXT("R start again, Esc quit"));
	float Y = 24.0f;
	for (const FString& Row : Rows)
	{
		DrawText(Row, FLinearColor::Black, 26.0f, Y + 2.0f, GEngine->GetMediumFont(), 1.4f);
		DrawText(Row, FLinearColor::White, 24.0f, Y, GEngine->GetMediumFont(), 1.4f);
		Y += 26.0f;
	}
}
