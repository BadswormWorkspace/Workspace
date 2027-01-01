#pragma once

#include "CoreMinimal.h"
#include "GameFramework/HUD.h"
#include "ScrapHud.generated.h"

/** The keys and a few figures. Plain text: the trial has no designed interface. */
UCLASS()
class AScrapHud : public AHUD
{
	GENERATED_BODY()

public:
	virtual void DrawHUD() override;
};
