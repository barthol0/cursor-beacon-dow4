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
// The colour editor (ColourEditor.cs) mirrors the web editor: a hex field, colour-name
// swatches and Hue/Saturation/Brightness sliders kept in step, plus its presets as MCM
// buttons (McmIntegration.cs). The "Updates" settings are read by the updater (updater/),
// a BepInEx preloader patcher that runs before this plugin loads.
using System;
using System.Collections.Generic;
using System.Globalization;
using System.IO;
using System.Reflection;
using System.Runtime.InteropServices;
using BepInEx;
using BepInEx.Configuration;
using BepInEx.Unity.IL2CPP;

[assembly: AssemblyMetadata("Author", "barthol0 (bartholo.io)")]

namespace CursorBeacon.MCM;

public enum CursorMode { Tint, System, File }

[BepInPlugin(Guid, Name, Version)]
public class Plugin : BasePlugin
{
    public const string Guid = "com.barthol0.cursorbeacon";
    public const string Name = "CursorBeacon";
    public const string Version = CbVersion.Value;   // from src/cursorbeacon.c, see Version.targets

    // MCM shows "applies immediately" for these (MOD-AUTHORS.md).
    private const string Live = "DoW4.MCM.AppliesImmediately";

    [UnmanagedFunctionPointer(CallingConvention.Winapi, CharSet = CharSet.Unicode)]
    private delegate void SetFn(string key, string value);
    [UnmanagedFunctionPointer(CallingConvention.Winapi)]
    private delegate void ApplyFn();

    [DllImport("kernel32", CharSet = CharSet.Unicode)]
    private static extern IntPtr GetModuleHandleW(string name);

    private SetFn _set;
    private ApplyFn _apply;
    private bool _batch;   // applying a preset: push once at the end
    private readonly List<(string Key, Func<string> Value)> _values = new();

    private ConfigEntry<bool> _enabled, _forceVisible, _autoUpdate;
    private ConfigEntry<string> _color, _outlineColor, _file;
    private ConfigEntry<Swatch> _colorSwatch, _outlineSwatch;
    private ConfigEntry<int> _strength, _outline, _fileSize, _hue, _saturation, _brightness, _checkHours;
    private ConfigEntry<float> _scale;
    private ConfigEntry<CursorMode> _mode;

    // The web editor's presets (site/index.html PRESETS), on top of the mod's defaults.
    private static readonly (string Id, string Label, string Color, float Scale, int Outline, string OutlineColor)[] Presets =
    {
        ("preset.default", "Preset: Mod default", "#FFEE00", 1.0f, 0, "#000000"),
        ("preset.screens", "Preset: Cyan + magenta", "#00E1FF", 1.5f, 1, "#FF00E5"),
        ("preset.bold", "Preset: Big green", "#00FF66", 1.5f, 2, "#000000"),
        ("preset.white", "Preset: White + black edge", "#FFFFFF", 1.2f, 1, "#000000"),
    };

    public override void Load()
    {
        BindSettings();
        McmIntegration.WhenReady(this, Log, SetUpMcm);
        if (!LoadNative()) return;
        Push();
        Log.LogInfo("CursorBeacon ready. Change its settings in MODS from the main menu.");
    }

    private void BindSettings()
    {
        _enabled = Bind("Enabled", Config.Bind("Cursor", "Enabled", true, Desc(
            "Turn the mod on or off.")));
        _color = Bind("Color", Config.Bind("Cursor", "Color", "#FFEE00", Desc(
            "New colour for all the game's cursors (normal, attack, move, hover...). Shapes are kept.\n" +
            "#RRGGBB (paste one from the web editor), or a name: yellow green cyan magenta pink red orange lime blue white.\n" +
            "The swatch and the colour mixer below change this too.")));
        _colorSwatch = Config.Bind("Cursor", "ColorSwatch", Swatch.Yellow, Desc(
            "Pick one of the colours the mod knows by name. Custom = whatever Color says."));
        _strength = Bind("Strength", Config.Bind("Cursor", "Strength", 100, Desc(
            "How much of the new colour to apply: 100 = full, 50 = half-way blend.",
            new AcceptableValueRange<int>(0, 100))));
        _scale = Bind("Scale", Config.Bind("Cursor", "Scale", 1.0f, Desc(
            "Cursor size. 1.0 = original size.",
            new AcceptableValueRange<float>(0.5f, 4.0f))));

        // The colour picker: hue around the colour wheel, then how vivid and how bright.
        _hue = Config.Bind("Colour mixer", "Hue", 56, Desc(
            "Colour around the colour wheel: 0 = red, 60 = yellow, 120 = green, 180 = cyan, 240 = blue, 300 = magenta.",
            new AcceptableValueRange<int>(0, 359)));
        _saturation = Config.Bind("Colour mixer", "Saturation", 100, Desc(
            "How vivid the colour is: 100 = full colour, 0 = grey/white.",
            new AcceptableValueRange<int>(0, 100)));
        _brightness = Config.Bind("Colour mixer", "Brightness", 100, Desc(
            "How bright the colour is: 100 = brightest, 0 = black.",
            new AcceptableValueRange<int>(0, 100)));

        _outline = Bind("Outline", Config.Bind("Outline", "Outline", 0, Desc(
            "Border around the cursor in pixels. 0 = off.",
            new AcceptableValueRange<int>(0, 4))));
        _outlineColor = Bind("OutlineColor", Config.Bind("Outline", "OutlineColor", "#000000", Desc(
            "Colour of the outline: #RRGGBB or a colour name. The swatch below changes this too.")));
        _outlineSwatch = Config.Bind("Outline", "OutlineSwatch", Swatch.Black, Desc(
            "Pick a named outline colour. Custom = whatever OutlineColor says."));

        _mode = Bind("Mode", Config.Bind("Advanced", "Mode", CursorMode.Tint, Desc(
            "Tint = recolour the game's cursors.\n" +
            "System = use your OS pointer instead (loses hover shapes).\n" +
            "File = use the .cur/.ani file below.")));
        _file = Bind("File", Config.Bind("Advanced", "File", "", Desc(
            "Cursor file for Mode = File: a full path, or a file name in this plugin's folder.")));
        _fileSize = Bind("FileSize", Config.Bind("Advanced", "FileSize", 0, Desc(
            "Size in pixels for Mode = File. 0 = the file's own size.",
            new AcceptableValueRange<int>(0, 256))));
        _forceVisible = Bind("ForceVisible", Config.Bind("Advanced", "ForceVisible", false, Desc(
            "Show the pointer even when the game hides it. Normally keep off.")));

        // Read by the updater at the next game start; nothing to send to the native code.
        _autoUpdate = UpdateSettings.BindAutoUpdate(Config);
        _checkHours = UpdateSettings.BindCheckHours(Config);

        // Keep each colour's hex field, swatch and (for the cursor colour) sliders in step.
        new ColourControl(_color, _colorSwatch, _hue, _saturation, _brightness);
        new ColourControl(_outlineColor, _outlineSwatch);
    }

    private static ConfigDescription Desc(string text, AcceptableValueBase range = null) =>
        new(text, range, Live);

    private ConfigEntry<T> Bind<T>(string key, ConfigEntry<T> entry)
    {
        _values.Add((key, () => Format(entry.Value)));
        entry.SettingChanged += (_, _) => Push();
        return entry;
    }

    private static string Format(object v) => v switch
    {
        bool b => b ? "1" : "0",
        float f => f.ToString("0.00", CultureInfo.InvariantCulture),
        int i => i.ToString(CultureInfo.InvariantCulture),
        CursorMode m => m.ToString().ToLowerInvariant(),
        _ => v?.ToString() ?? "",
    };

    // ---------------------------------------------------------------- DoW4 MCM extras

    private void SetUpMcm(McmIntegration mcm)
    {
        // Friendly names, and the order of the groups: Cursor, Colour mixer, Outline, Advanced, Updates.
        var names = new (ConfigEntryBase Entry, string Name, int Order)[]
        {
            (_enabled, "Enabled", 0), (_color, "Colour", 0), (_colorSwatch, "Colour swatch", 0),
            (_strength, "Strength", 0), (_scale, "Size", 0),
            (_hue, "Hue", 1), (_saturation, "Saturation", 1), (_brightness, "Brightness", 1),
            (_outline, "Outline width", 2), (_outlineColor, "Outline colour", 2), (_outlineSwatch, "Outline swatch", 2),
            (_mode, "Mode", 3), (_file, "Cursor file", 3), (_fileSize, "Cursor file size", 3), (_forceVisible, "Always show pointer", 3),
            (_autoUpdate, "Auto-update", 4), (_checkHours, "Check every (hours)", 4),
        };
        foreach (var (entry, name, order) in names)
        {
            mcm.Register(entry);
            mcm.Present(entry, name, order);
        }

        // Clickable stops on the hue slider, at the mod's own named colours.
        var stops = new List<(string, int)>();
        foreach (var sw in new[] { Swatch.Red, Swatch.Yellow, Swatch.Green, Swatch.Cyan, Swatch.Blue, Swatch.Magenta })
            stops.Add((sw.ToString(), Colours.ToHsv(Colours.Named[sw]).h));
        mcm.SliderPositions(_hue, stops);

        // The web editor's presets, as buttons. Higher order shows first.
        int order2 = Presets.Length;
        foreach (var p in Presets)
            mcm.Action(p.Id, p.Label, order2--, () => ApplyPreset(p.Color, p.Scale, p.Outline, p.OutlineColor));

        Log.LogInfo("DoW4 MCM extras set up: colour editor, presets and names.");
    }

    private void ApplyPreset(string color, float scale, int outline, string outlineColor)
    {
        _batch = true;
        try
        {
            _mode.Value = CursorMode.Tint;
            _strength.Value = 100;
            _color.Value = color;
            _scale.Value = scale;
            _outline.Value = outline;
            _outlineColor.Value = outlineColor;
        }
        finally { _batch = false; }
        Push();
    }

    // ---------------------------------------------------------------- native code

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

    // Send every setting and apply. Cheap: a dozen strings and a cache flush.
    private void Push()
    {
        if (_set == null || _batch) return;
        foreach (var (key, value) in _values) _set(key, value());
        _apply();
    }
}
