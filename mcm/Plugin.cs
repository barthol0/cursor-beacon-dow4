// CursorBeacon for DoW4 MCM.
// Made by barthol0 - https://bartholo.io - MIT License.
//
// A thin BepInEx plugin: it owns the settings as normal BepInEx config entries
// (which DoW4 MCM discovers on its own and shows under MODS in the main menu),
// and hands every change to the native recolouring code in
// CursorBeacon.native.dll through CB_Set / CB_Apply. Changes apply live.
//
// The native code is the same as the standalone version.dll. If that is also
// installed, this plugin drives it instead of loading a second copy.
//
// The "Updates" settings are read by the updater (updater/), a BepInEx preloader
// patcher that runs before this plugin loads. They live here so MCM shows them.
using System;
using System.Collections.Generic;
using System.Globalization;
using System.IO;
using System.Runtime.InteropServices;
using BepInEx;
using BepInEx.Configuration;
using BepInEx.Unity.IL2CPP;

namespace CursorBeacon.MCM;

public enum CursorMode { Tint, System, File }

[BepInPlugin(Guid, Name, Version)]
public class Plugin : BasePlugin
{
    public const string Guid = "com.barthol0.cursorbeacon";
    public const string Name = "CursorBeacon";
    public const string Version = CbVersion.Value;   // from src/cursorbeacon.c, see Version.targets

    [UnmanagedFunctionPointer(CallingConvention.Winapi, CharSet = CharSet.Unicode)]
    private delegate void SetFn(string key, string value);
    [UnmanagedFunctionPointer(CallingConvention.Winapi)]
    private delegate void ApplyFn();

    [DllImport("kernel32", CharSet = CharSet.Unicode)]
    private static extern IntPtr GetModuleHandleW(string name);

    private SetFn _set;
    private ApplyFn _apply;
    private readonly List<(string Key, Func<string> Value)> _values = new();

    public override void Load()
    {
        BindSettings();
        if (!LoadNative()) return;
        Push();
        Log.LogInfo("CursorBeacon ready. Change its settings in MODS from the main menu.");
    }

    private void BindSettings()
    {
        Bind("Enabled", Config.Bind("Cursor", "Enabled", true,
            "Turn the mod on or off. Takes effect right away."));
        Bind("Color", Config.Bind("Cursor", "Color", "#FFEE00",
            "New colour for all the game's cursors (normal, attack, move, hover...). Shapes are kept.\n" +
            "#RRGGBB, or a name: yellow green cyan magenta pink red orange lime blue white"));
        Bind("Strength", Config.Bind("Cursor", "Strength", 100, new ConfigDescription(
            "How much of the new colour to apply: 100 = full, 50 = half-way blend.",
            new AcceptableValueRange<int>(0, 100))));
        Bind("Scale", Config.Bind("Cursor", "Scale", 1.0f, new ConfigDescription(
            "Cursor size. 1.0 = original size.",
            new AcceptableValueRange<float>(0.5f, 4.0f))));

        Bind("Outline", Config.Bind("Outline", "Outline", 0, new ConfigDescription(
            "Border around the cursor in pixels. 0 = off.",
            new AcceptableValueRange<int>(0, 4))));
        Bind("OutlineColor", Config.Bind("Outline", "OutlineColor", "#000000",
            "Colour of the outline: #RRGGBB or a colour name."));

        Bind("Mode", Config.Bind("Advanced", "Mode", CursorMode.Tint,
            "Tint = recolour the game's cursors.\n" +
            "System = use your OS pointer instead (loses hover shapes).\n" +
            "File = use the .cur/.ani file below."));
        Bind("File", Config.Bind("Advanced", "File", "",
            "Cursor file for Mode = File: a full path, or a file name in this plugin's folder."));
        Bind("FileSize", Config.Bind("Advanced", "FileSize", 0, new ConfigDescription(
            "Size in pixels for Mode = File. 0 = the file's own size.",
            new AcceptableValueRange<int>(0, 256))));
        Bind("ForceVisible", Config.Bind("Advanced", "ForceVisible", false,
            "Show the pointer even when the game hides it. Normally keep off."));

        // Read by the updater at the next game start; nothing to send to the native code.
        UpdateSettings.BindAutoUpdate(Config);
        UpdateSettings.BindCheckHours(Config);
    }

    private void Bind<T>(string key, ConfigEntry<T> entry)
    {
        _values.Add((key, () => Format(entry.Value)));
        entry.SettingChanged += (_, _) => Push();
    }

    private static string Format(object v) => v switch
    {
        bool b => b ? "1" : "0",
        float f => f.ToString("0.00", CultureInfo.InvariantCulture),
        int i => i.ToString(CultureInfo.InvariantCulture),
        CursorMode m => m.ToString().ToLowerInvariant(),
        _ => v?.ToString() ?? "",
    };

    private bool LoadNative()
    {
        // Standalone CursorBeacon (version.dll) already loaded? Drive that one.
        IntPtr lib = GetModuleHandleW("version.dll");
        if (lib != IntPtr.Zero && NativeLibrary.TryGetExport(lib, "CB_Apply", out _))
        {
            Log.LogWarning("The standalone CursorBeacon (version.dll) is also installed. " +
                           "Using it with the MCM settings; you can uninstall the standalone version.");
        }
        else
        {
            string dir = Path.GetDirectoryName(typeof(Plugin).Assembly.Location) ?? Paths.PluginPath;
            string path = Path.Combine(dir, "CursorBeacon.native.dll");
            if (!NativeLibrary.TryLoad(path, out lib))
            {
                Log.LogError($"Couldn't load {path}. Reinstall CursorBeacon for MCM.");
                return false;
            }
        }

        if (!NativeLibrary.TryGetExport(lib, "CB_Set", out IntPtr set) ||
            !NativeLibrary.TryGetExport(lib, "CB_Apply", out IntPtr apply))
        {
            Log.LogError("CursorBeacon native library is missing CB_Set/CB_Apply. Reinstall CursorBeacon for MCM.");
            return false;
        }
        _set = Marshal.GetDelegateForFunctionPointer<SetFn>(set);
        _apply = Marshal.GetDelegateForFunctionPointer<ApplyFn>(apply);
        return true;
    }

    // Send every setting and apply. Cheap: ten strings and a cache flush.
    private void Push()
    {
        if (_set == null) return;
        foreach (var (key, value) in _values) _set(key, value());
        _apply();
    }
}
