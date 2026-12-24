// The auto-update settings, shared by the plugin (so DoW4 MCM shows them) and the updater
// (which reads them before the plugin loads). Both bind them in the plugin's own config file,
// BepInEx/config/com.barthol0.cursorbeacon.cfg, with the same descriptions.
using BepInEx.Configuration;

namespace CursorBeacon;

internal static class UpdateSettings
{
    public const string ConfigFileName = "com.barthol0.cursorbeacon.cfg";

    // MCM shows "requires restart" for these: the updater reads them when the game starts.
    private const string Restart = "DoW4.MCM.RequiresRestart";

    public static ConfigEntry<bool> BindAutoUpdate(ConfigFile config) =>
        config.Bind("Updates", "AutoUpdate", true, new ConfigDescription(
            "Check GitHub for a new CursorBeacon version when the game starts, and install it " +
            "before the mod loads. Takes effect at the next start.", null, Restart));

    public static ConfigEntry<int> BindCheckHours(ConfigFile config) =>
        config.Bind("Updates", "CheckHours", 6, new ConfigDescription(
            "Hours between update checks.",
            new AcceptableValueRange<int>(1, 168), Restart));
}
