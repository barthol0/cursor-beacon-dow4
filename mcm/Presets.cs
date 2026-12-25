// The ready-made looks, and the Preset dropdown that applies them. No MCM or game code here, so it
// can be tested with plain ConfigFile entries, like ColourEditor.cs.
using System;
using System.Linq;
using BepInEx.Configuration;

namespace CursorBeacon.MCM;

public sealed record Preset(string Name, string Color, float Scale, int Outline, string OutlineColor)
{
    public const string Custom = "Custom";   // shown when the settings don't match a preset

    // The web editor's presets (site/index.html PRESETS): same names, order and values, on top of
    // the mod's defaults. Keep the two lists in step.
    public static readonly Preset[] All =
    {
        new("Mod default", "#FFEE00", 1.0f, 0, "#000000"),
        new("Cyan + magenta", "#00E1FF", 1.5f, 1, "#FF00E5"),
        new("Big green", "#00FF66", 1.5f, 2, "#000000"),
        new("White + black edge", "#FFFFFF", 1.2f, 1, "#000000"),
        new("Yellow + black edge", "#FFEE00", 1.5f, 2, "#000000"),
        new("Cyan + yellow edge", "#00E6FF", 2.0f, 2, "#FFEE00"),
        new("Magenta + white edge", "#FF28DC", 1.5f, 1, "#FFFFFF"),
        new("Red + white edge", "#FF2020", 1.5f, 1, "#FFFFFF"),
        new("Orange + black edge", "#FF8C00", 1.5f, 2, "#000000"),
        new("Pink + black edge", "#FF6EC7", 1.5f, 1, "#000000"),
        new("Lime, no outline", "#9DFF00", 1.3f, 0, "#000000"),
        new("Huge cyan", "#00E6FF", 3.0f, 3, "#000000"),
        new("Blue + white edge", "#2E7DFF", 1.5f, 1, "#FFFFFF"),
        new("Blue + gold edge", "#2E7DFF", 1.5f, 2, "#FFC800"),
        new("Red + gold edge", "#FF2020", 1.5f, 2, "#FFC800"),
        new("Yellow + magenta edge", "#FFEE00", 1.5f, 1, "#FF28DC"),
        new("White + red edge", "#FFFFFF", 1.5f, 2, "#FF2020"),
        new("Dark + white edge", "#303030", 1.5f, 2, "#FFFFFF"),
        new("Big lime + black edge", "#9DFF00", 2.0f, 2, "#000000"),
        new("Huge yellow", "#FFEE00", 3.0f, 3, "#000000"),
    };

    public static string[] Names => All.Select(p => p.Name).Prepend(Custom).ToArray();

    /// The preset these settings look like, or Custom. The outline colour only counts with an outline.
    public static string Match(string color, int strength, float scale, int outline, string outlineColor) =>
        All.FirstOrDefault(p => strength == 100 && Math.Abs(p.Scale - scale) < 0.005f && p.Outline == outline &&
                                Same(p.Color, color) && (outline == 0 || Same(p.OutlineColor, outlineColor)))?.Name ?? Custom;

    private static bool Same(string a, string b) =>
        Colours.TryParse(a, out int x) && Colours.TryParse(b, out int y) && x == y;
}

/// Keeps the Preset dropdown in step: picking one applies it, and other changes update what it shows.
public sealed class PresetControl
{
    private readonly ConfigEntry<string> _entry;
    private readonly Func<string> _current;
    private bool _syncing;

    public PresetControl(ConfigEntry<string> entry, Func<string> current, Action<Preset> apply)
    {
        _entry = entry; _current = current;
        _entry.SettingChanged += (_, _) =>
        {
            if (_syncing) return;   // our own update below
            var preset = Preset.All.FirstOrDefault(p => p.Name == _entry.Value);
            if (preset != null) apply(preset);   // Custom changes nothing
        };
        Sync();   // on load the settings win, not the saved preset name
    }

    public void Sync()
    {
        string now = _current();
        if (_syncing || _entry.Value == now) return;
        _syncing = true;
        try { _entry.Value = now; } finally { _syncing = false; }
    }
}
