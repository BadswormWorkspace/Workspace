#pragma once

#include "ChartCreation.h"
#include "CoreMinimal.h"

/**
 * How long the processor and the graphics card worked at each frame, apart: the engine hands it over,
 * and this keeps it for the log. By Epic's page on FFrameData the time of the card is often worked out
 * and not read.
 */
class FScrapTimes : public IPerformanceDataConsumer
{
public:
	/** The frames of the first seconds are left out: starting up is not playing. */
	explicit FScrapTimes(double InAfter) : After(InAfter) {}

	virtual void ProcessFrame(const FFrameData& Frame) override;
	virtual void StartCharting() override {}
	virtual void StopCharting() override {}

	/** One description for each of them, as DescribeFrames writes it, as a JSON object. */
	FString Describe() const;

private:
	double After = 0.0;
	double Since = 0.0;
	TArray<double> Game;
	TArray<double> Render;
	TArray<double> Driver;
	TArray<double> Card;
};
