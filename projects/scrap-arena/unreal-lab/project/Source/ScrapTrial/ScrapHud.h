#pragma once

#include "CoreMinimal.h"
#include "GameFramework/HUD.h"
#include "ScrapHud.generated.h"

class AScrapGameMode;
class AScrapVehicle;

/** The keys, a few figures and the workshop. Plain text: the trial has no designed interface. */
UCLASS()
class AScrapHud : public AHUD
{
	GENERATED_BODY()

public:
	virtual void DrawHUD() override;

private:
	void Write(const FString& Row, float X, float Y, const FLinearColor& Color);
	void DrawWorkshop(const AScrapGameMode& Mode, const AScrapVehicle& Vehicle, float Y);
};
