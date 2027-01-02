#include "ScrapTimes.h"

#include "ScrapFrames.h"

void FScrapTimes::ProcessFrame(const FFrameData& Frame)
{
	Since += Frame.TrueDeltaSeconds;
	if (Since <= After)
	{
		return;
	}
	// In ms, as DescribeFrames wants them.
	Game.Add(Frame.GameThreadTimeSeconds * 1000.0);
	Render.Add(Frame.RenderThreadTimeSeconds * 1000.0);
	Driver.Add(Frame.RHIThreadTimeSeconds * 1000.0);
	Card.Add(Frame.GPUTimeSeconds * 1000.0);
}

FString FScrapTimes::Describe() const
{
	return FString::Printf(TEXT("{\"game\":%s,\"render\":%s,\"driver\":%s,\"gpu\":%s}"), *DescribeFrames(Game), *DescribeFrames(Render), *DescribeFrames(Driver), *DescribeFrames(Card));
}
