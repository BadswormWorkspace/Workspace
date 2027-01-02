using UnrealBuildTool;

public class ScrapTrialTarget : TargetRules
{
	public ScrapTrialTarget(TargetInfo Target) : base(Target)
	{
		Type = TargetType.Game;
		// The engine's own game target has these: with older ones 5.9 does not package.
		DefaultBuildSettings = BuildSettingsVersion.V8;
		IncludeOrderVersion = EngineIncludeOrderVersion.Unreal5_8;
		ExtraModuleNames.Add("ScrapTrial");
	}
}
