using UnrealBuildTool;

public class LabG1 : ModuleRules
{
	public LabG1(ReadOnlyTargetRules Target) : base(Target)
	{
		PCHUsage = PCHUsageMode.UseExplicitOrSharedPCHs;
		PublicDependencyModuleNames.AddRange(new string[]
		{
			"Core", "CoreUObject", "Engine", "Chaos", "PhysicsCore",
			"ChaosVehiclesCore", "ChaosModularVehicle", "ChaosModularVehicleEngine"
		});
	}
}
