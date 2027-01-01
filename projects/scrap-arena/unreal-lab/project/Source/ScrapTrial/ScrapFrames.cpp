#include "ScrapFrames.h"

FString DescribeFrames(TArray<double> Frames)
{
	constexpr double FrameBudget = 1000.0 / 60.0;
	if (Frames.IsEmpty())
	{
		return TEXT("{\"count\":0}");
	}
	Frames.Sort();
	int32 Within = 0;
	for (const double Each : Frames)
	{
		Within += Each <= FrameBudget ? 1 : 0;
	}
	const int32 Count = Frames.Num();
	return FString::Printf(TEXT("{\"count\":%d,\"within_percent\":%.2f,\"median_ms\":%.2f,\"p95_ms\":%.2f,\"worst_ms\":%.2f}"),
		Count, 100.0 * Within / Count, Frames[Count / 2], Frames[FMath::Min(Count * 95 / 100, Count - 1)], Frames.Last());
}
