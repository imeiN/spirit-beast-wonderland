using UnrealBuildTool;
public class SpiritBeastEditorTarget : TargetRules
{
    public SpiritBeastEditorTarget(TargetInfo Target) : base(Target)
    {
        Type = TargetType.Editor;
        DefaultBuildSettings = BuildSettingsVersion.Latest;
        IncludeOrderVersion = EngineIncludeOrderVersion.Latest;
        ExtraModuleNames.Add("SpiritBeast");
    }
}
