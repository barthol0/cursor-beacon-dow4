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
// swatches and Hue/Saturation/Brightness sliders kept in step, plus its presets as a dropdown
// (Presets.cs). McmIntegration.cs adds names, buttons and slider stops. The "Updates" settings
// are read by the updater (updater/), a BepInEx preloader patcher that runs before this plugin loads.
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

public enum PreviewMode { Off, WhileEditing, Always }

[BepInPlugin(Guid, Name, Version)]
public class Plugin : BasePlugin
{
    public const string Guid = "com.barthol0.cursorbeacon";
    public const string Name = "CursorBeacon";
    public const string Version = CbVersion.Value;   // from src/cursorbeacon.c, see Directory.Build.props

    // MCM shows "applies immediately" for these (MOD-AUTHORS.md).
    private const string Live = "DoW4.MCM.AppliesImmediately";

    [UnmanagedFunctionPointer(CallingConvention.Winapi, CharSet = CharSet.Unicode)]
    private delegate void SetFn(string key, string value);
    [UnmanagedFunctionPointer(CallingConvention.Winapi)]
    private delegate void ApplyFn();

    [UnmanagedFunctionPointer(CallingConvention.Winapi)]
    private delegate void ShowPreviewFn(int ms);

    [DllImport("kernel32", CharSet = CharSet.Unicode)]
    private static extern IntPtr GetModuleHandleW(string name);

    [DllImport("shell32", CharSet = CharSet.Unicode)]
    private static extern IntPtr ShellExecuteW(IntPtr hwnd, string op, string file, string args, string dir, int show);

    public const string WebEditor = "https://barthol0.github.io/cursor-beacon-dow4/";

    private SetFn _set;
    private ApplyFn _apply;
    private ShowPreviewFn _showPreview;   // null with an older standalone version.dll
    private bool _batch;   // applying a preset: push once at the end
    private readonly List<(string Key, Func<string> Value)> _values = new();

    private ConfigEntry<bool> _enabled, _forceVisible, _autoUpdate;
    private PresetControl _presets;
    private ConfigEntry<string> _preset, _color, _outlineColor, _file;
    private ConfigEntry<Swatch> _colorSwatch, _outlineSwatch;
    private ConfigEntry<int> _strength, _outline, _fileSize, _hue, _saturation, _brightness, _checkHours;
    private ConfigEntry<float> _scale;
    private ConfigEntry<CursorMode> _mode;
    private ConfigEntry<PreviewMode> _preview;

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
        _preset = Config.Bind("Cursor", "Preset", Preset.All[0].Name, Desc(
            "A ready-made look: sets the colour, size and outline in one go. " +
            "Custom = your own mix of the settings below.",
            new AcceptableValueList<string>(Preset.Names)));
        _scale = Bind("Scale", Config.Bind("Cursor", "Scale", 1.0f, Desc(
            "Cursor size. 1 = the game's own size.",
            new AcceptableValueRange<float>(0.5f, 8.0f))));
        _colorSwatch = Config.Bind("Cursor", "ColorSwatch", Swatch.Yellow, Desc(
            "Pick a colour for all the game's cursors. Custom = the colour code below. " +
            "For any other colour, use the colour mixer."));
        _color = Bind("Color", Config.Bind("Cursor", "Color", "#FFEE00", Desc(
            "The exact colour as #RRGGBB, for example pasted from the web editor. Also takes a name: " +
            "yellow green cyan magenta pink red orange lime blue white black.")));
        _strength = Bind("Strength", Config.Bind("Cursor", "Strength", 100, Desc(
            "How much of the new colour to apply: 100 = full, 50 = half-way blend.",
            new AcceptableValueRange<int>(0, 100))));
        _preview = Bind("Preview", Config.Bind("Cursor", "Preview", PreviewMode.WhileEditing, Desc(
            "A small panel in the corner of the game showing your cursor recoloured on a dark and a light " +
            "background, with the colour and outline swatches.\n" +
            "WhileEditing = for a few seconds after each change, Always = all the time, Off = never " +
            "(the Show preview button still works). Hide preview hides it until your next change.")));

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
            new AcceptableValueRange<int>(0, 8))));
        _outlineSwatch = Config.Bind("Outline", "OutlineSwatch", Swatch.Black, Desc(
            "Pick a colour for the outline. Custom = the outline colour code below."));
        _outlineColor = Bind("OutlineColor", Config.Bind("Outline", "OutlineColor", "#000000", Desc(
            "The exact outline colour: #RRGGBB or a colour name.")));

        _mode = Bind("Mode", Config.Bind("Advanced", "Mode", CursorMode.Tint, Desc(
            "Tint = recolour the game's cursors.\n" +
            "System = use your OS pointer instead (loses hover shapes).\n" +
            "File = use the .cur/.ani file below.")));
        _file = Bind("File", Config.Bind("Advanced", "File", "", Desc(
            "Cursor file for Cursor type = File: a full path, or a file name in this plugin's folder.")));
        _fileSize = Bind("FileSize", Config.Bind("Advanced", "FileSize", 0, Desc(
            "Size in pixels for Cursor type = File. 0 = the file's own size.",
            new AcceptableValueRange<int>(0, 256))));
        _forceVisible = Bind("ForceVisible", Config.Bind("Advanced", "ForceVisible", false, Desc(
            "Show the pointer even when the game hides it. Normally keep off.")));

        // Read by the updater at the next game start; nothing to send to the native code.
        // Only when the updater is installed: the Vortex / Nexus Mods package leaves it out
        // (Vortex handles updates there), and a toggle that does nothing would only confuse.
        if (File.Exists(Path.Combine(Paths.BepInExRootPath, "patchers", "CursorBeacon", "CursorBeacon.Updater.dll")))
        {
            _autoUpdate = UpdateSettings.BindAutoUpdate(Config);
            _checkHours = UpdateSettings.BindCheckHours(Config);
        }

        // Keep each colour's hex field, swatch and (for the cursor colour) sliders in step.
        new ColourControl(_color, _colorSwatch, _hue, _saturation, _brightness);
        new ColourControl(_outlineColor, _outlineSwatch);
        _presets = new PresetControl(_preset,
            () => _mode.Value == CursorMode.Tint
                ? Preset.Match(_color.Value, _strength.Value, _scale.Value, _outline.Value, _outlineColor.Value)
                : Preset.Custom,
            ApplyPreset);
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
        PreviewMode p => p.ToString().ToLowerInvariant(),
        _ => v?.ToString() ?? "",
    };

    // ---------------------------------------------------------------- DoW4 MCM extras

    private void SetUpMcm(McmIntegration mcm)
    {
        // Friendly names, and the order of the groups: Cursor, Colour mixer, Outline, Advanced, Updates.
        // Within a group, the order of BindSettings: what players change most comes first. The sections
        // and keys in the config file never change, so nobody loses their settings.
        var names = new (ConfigEntryBase Entry, string Name, int Order)[]
        {
            (_enabled, "Enabled", 0), (_preset, "Preset", 0), (_scale, "Size", 0), (_colorSwatch, "Colour", 0),
            (_color, "Colour code", 0), (_strength, "Colour strength", 0), (_preview, "Preview panel", 0),
            (_hue, "Hue", 1), (_saturation, "Saturation", 1), (_brightness, "Brightness", 1),
            (_outline, "Outline width", 2), (_outlineSwatch, "Outline colour", 2), (_outlineColor, "Outline colour code", 2),
            (_mode, "Cursor type", 3), (_file, "Cursor file", 3), (_fileSize, "Cursor file size", 3), (_forceVisible, "Always show pointer", 3),
            (_autoUpdate, "Auto-update", 4), (_checkHours, "Check every (hours)", 4),
        };
        foreach (var (entry, name, order) in names)
        {
            if (entry == null) continue;   // the Updates settings without the updater
            mcm.Register(entry);
            mcm.Present(entry, name, order);
        }

        // Clickable stops on the hue slider, at the mod's own named colours.
        var stops = new List<(string, int)>();
        foreach (var sw in new[] { Swatch.Red, Swatch.Yellow, Swatch.Green, Swatch.Cyan, Swatch.Blue, Swatch.Magenta })
            stops.Add((sw.ToString(), Colours.ToHsv(Colours.Named[sw]).h));
        mcm.SliderPositions(_hue, stops);

        // Size moves in steps of 0.1, with stops to click. MCM only takes stops that land on a step, so
        // if it finds 0.1 too inexact, use quarters.
        var sizes = new (string, float)[] { ("1x", 1f), ("2x", 2f), ("3x", 3f), ("4x", 4f), ("6x", 6f), ("8x", 8f) };
        mcm.Present(_scale, "Size", 0, step: 0.1f);
        if (!mcm.SliderPositions(_scale, sizes))
        {
            mcm.Present(_scale, "Size", 0, step: 0.25f);
            mcm.SliderPositions(_scale, sizes);
        }

        // Buttons, higher order first.
        mcm.Action("preview.show", "Show preview", 3, () => _showPreview?.Invoke(15000));
        mcm.Action("preview.hide", "Hide preview", 2, () => _showPreview?.Invoke(0));
        mcm.Action("web.open", "Open web editor", 1, OpenWebEditor);

        Log.LogInfo("DoW4 MCM extras set up: colour editor, presets and names.");
    }

    private void ApplyPreset(Preset p)
    {
        _batch = true;
        try
        {
            _mode.Value = CursorMode.Tint;
            _strength.Value = 100;
            _color.Value = p.Color;
            _scale.Value = p.Scale;
            _outline.Value = p.Outline;
            _outlineColor.Value = p.OutlineColor;
        }
        finally { _batch = false; }
        Push();
    }

    /// The web editor with the current look filled in (it reads these from the link).
    public string WebEditorLink()
    {
        static string Hex(string v, string fallback) =>
            (Colours.TryParse(v, out int rgb) ? Colours.Hex(rgb) : fallback).TrimStart('#');
        var inv = CultureInfo.InvariantCulture;
        return $"{WebEditor}?color={Hex(_color.Value, "#FFEE00")}&strength={_strength.Value}" +
               $"&scale={_scale.Value.ToString("0.##", inv)}&outline={_outline.Value}" +
               $"&ocolor={Hex(_outlineColor.Value, "#000000")}#preview";
    }

    private void OpenWebEditor()
    {
        string url = WebEditorLink();
        Log.LogInfo($"Opening the web editor: {url}");
        // Off the UI thread: the browser can take a moment to start (under Proton, via winebrowser).
        System.Threading.Tasks.Task.Run(() =>
        {
            try { ShellExecuteW(IntPtr.Zero, "open", url, null, null, 1); }
            catch (Exception e) { Log.LogWarning($"Couldn't open the browser ({e.Message}). The address: {url}"); }
        });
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
        if (NativeLibrary.TryGetExport(lib, "CB_ShowPreview", out IntPtr show))
            _showPreview = Marshal.GetDelegateForFunctionPointer<ShowPreviewFn>(show);
        return true;
    }

    // Send every setting and apply. Cheap: a dozen strings and a cache flush.
    private void Push()
    {
        if (_batch) return;
        _presets?.Sync();
        if (_set == null) return;
        foreach (var (key, value) in _values) _set(key, value());
        _apply();
    }
}
