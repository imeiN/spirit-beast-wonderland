using UnrealBuildTool;
public class SpiritBeastTarget : TargetRules
{
    public SpiritBeastTarget(TargetInfo Target) : base(Target)
    {
        Type = TargetType.Game;
        DefaultBuildSettings = BuildSettingsVersion.Latest;
        IncludeOrderVersion = EngineIncludeOrderVersion.Latest;
        ExtraModuleNames.Add("SpiritBeast");
    }
}
