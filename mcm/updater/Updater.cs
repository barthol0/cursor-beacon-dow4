// Made by barthol0 - https://bartholo.io - MIT License.
//
// CursorBeacon's auto-updater: a BepInEx 6 preloader patcher in
// BepInEx/patchers/CursorBeacon/. It patches nothing; it only uses the earliest point BepInEx
// offers, before any plugin is loaded, so the plugin DLL can still be replaced. The check
// itself is in UpdateCheck.cs. Turned off with Updates > AutoUpdate in MCM, or in
// BepInEx/config/com.barthol0.cursorbeacon.cfg.
//
// Based on the auto-updater design of Uriel1339's DoW4Painter.com Integration:
// https://github.com/Uriel1339/dow4painter-ingame
using System;
using System.IO;
using BepInEx;
using BepInEx.Configuration;
using BepInEx.Preloader.Core.Patching;

namespace CursorBeacon.Updater;

[PatcherPluginInfo("com.barthol0.cursorbeacon.updater", "CursorBeacon Updater", CbVersion.Value)]
public class Updater : BasePatcher
{
    public override void Initialize()
    {
        try
        {
            // The plugin's own config file, so MCM's toggle is the one that counts.
            var config = new ConfigFile(Path.Combine(Paths.ConfigPath, UpdateSettings.ConfigFileName), true);
            var autoUpdate = UpdateSettings.BindAutoUpdate(config);
            var checkHours = UpdateSettings.BindCheckHours(config);
            if (!autoUpdate.Value)
            {
                Log.LogInfo("Auto-update is off (Updates > AutoUpdate)");
                return;
            }

            new UpdateCheck
            {
                GameRoot = Paths.GameRootPath,
                StampFile = Path.Combine(Paths.BepInExRootPath, "cache", "cursorbeacon-update-check.txt"),
                Interval = TimeSpan.FromHours(Math.Clamp(checkHours.Value, 1, 168)),
                Info = s => Log.LogInfo(s),
                Warn = s => Log.LogWarning(s),
            }.Run();
        }
        catch (Exception e)
        {
            // Never stop the game from starting.
            Log.LogWarning($"CursorBeacon updater failed: {e.Message}");
        }
    }
}
