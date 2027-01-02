#pragma once

#include "CoreMinimal.h"
#include "GameFramework/HUD.h"
#include "Rules/Types.h"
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
	/** The first scene's own lines (issue #545), by lena. Text is given in lines of a window 900 high. */
	void DrawFirstScene(const AScrapGameMode& Mode, const AScrapVehicle& Vehicle);
	/** On a black backing, with its left, its middle or its right at X. Returns how high it is. */
	float WriteBacked(const FString& Row, float X, float Y, float Share, const FLinearColor& Color);
	void DrawCabin(const Scrap::Rgb& Color);
	void DrawCross(float X, float Y, bool bStruck);
	void DrawWorkshop(const AScrapGameMode& Mode, const AScrapVehicle& Vehicle, float Y);
};
