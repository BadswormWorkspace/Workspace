#pragma once

#include "CoreMinimal.h"

class AScrapGameMode;
class AScrapTank;
class APlayerController;

/**
 * Looks at the tank's heavy cannon, then fires shells of the same kind at one of its cubes until
 * something comes off. Played twice, with the real shapes and with plain boxes. It notes what is
 * drawn before and after, and judges nothing: check-model.mjs does.
 */
class FScrapModelScene
{
public:
	/** With a path ending in .png it takes two pictures, -before and -after. */
	explicit FScrapModelScene(const FString& InPicture);

	void PlaceCamera(APlayerController& Player, const AScrapTank& Tank) const;
	/** One frame. True when it is over. */
	bool Step(AScrapGameMode& Mode, double Seconds);
	FString Describe() const;

private:
	enum class EStep : uint8 { Stand, Fire, Look, Over };

	void Next(EStep To);
	void Picture(const TCHAR* Name) const;
	/** The cannon's cubes that stand and what is drawn of them, as one JSON object. */
	FString Note(const AScrapTank& Tank);

	FString PicturePath;
	EStep Now = EStep::Stand;
	double InStep = 0.0;
	double SinceShot = 0.0;
	int32 Shells = 0;
	FString At;
	FString Before;
	FString After;
	FString Failed;
};
