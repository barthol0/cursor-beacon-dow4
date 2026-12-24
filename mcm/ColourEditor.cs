// Made by barthol0 - https://bartholo.io - MIT License.
//
// The in-game colour editor's logic: one colour shown three ways, kept in step.
//   - the hex text field (Color / OutlineColor): the value the native code uses, and the one
//     that wins when they disagree (e.g. on load);
//   - a swatch dropdown with the colour names the mod understands, like the web editor's swatches;
//   - for the cursor colour, Hue / Saturation / Brightness sliders: the colour picker.
// Changing any one updates the others. No MCM types here, so it can be tested on its own.
using System;
using System.Collections.Generic;
using System.Globalization;
using BepInEx.Configuration;

namespace CursorBeacon.MCM;

public enum Swatch { Custom, Yellow, Green, Cyan, Magenta, Pink, Red, Orange, Lime, Blue, White, Black }

public static class Colours
{
    // Same names and values as parse_colour() in src/cursorbeacon.c and the web editor.
    public static readonly IReadOnlyDictionary<Swatch, int> Named = new Dictionary<Swatch, int>
    {
        [Swatch.Yellow] = 0xFFEE00, [Swatch.Green] = 0x00FF66, [Swatch.Cyan] = 0x00E6FF,
        [Swatch.Magenta] = 0xFF28DC, [Swatch.Pink] = 0xFF6EC7, [Swatch.Red] = 0xFF2020,
        [Swatch.Orange] = 0xFF8C00, [Swatch.Lime] = 0x9DFF00, [Swatch.Blue] = 0x2E7DFF,
        [Swatch.White] = 0xFFFFFF, [Swatch.Black] = 0x000000,
    };

    /// "#RRGGBB", "RRGGBB" or a colour name, like the native code accepts.
    public static bool TryParse(string s, out int rgb)
    {
        rgb = 0;
        if (string.IsNullOrWhiteSpace(s)) return false;
        s = s.Trim();
        if (Enum.TryParse(s, true, out Swatch sw) && Named.TryGetValue(sw, out rgb)) return true;
        if (s.StartsWith("#")) s = s[1..];
        return s.Length == 6 && int.TryParse(s, NumberStyles.HexNumber, CultureInfo.InvariantCulture, out rgb);
    }

    public static string Hex(int rgb) => "#" + (rgb & 0xFFFFFF).ToString("X6", CultureInfo.InvariantCulture);

    public static Swatch Match(int rgb)
    {
        foreach (var (sw, v) in Named) if (v == rgb) return sw;
        return Swatch.Custom;
    }

    /// Hue 0-359, saturation and brightness 0-100. Hue is meaningless for greys: returns -1.
    public static (int h, int s, int v) ToHsv(int rgb)
    {
        double r = (rgb >> 16 & 255) / 255.0, g = (rgb >> 8 & 255) / 255.0, b = (rgb & 255) / 255.0;
        double max = Math.Max(r, Math.Max(g, b)), min = Math.Min(r, Math.Min(g, b)), d = max - min;
        int s = max == 0 ? 0 : (int)Math.Round(d / max * 100);
        int v = (int)Math.Round(max * 100);
        if (d == 0) return (-1, s, v);
        double h = max == r ? (g - b) / d % 6 : max == g ? (b - r) / d + 2 : (r - g) / d + 4;
        int hue = (int)Math.Round(h * 60);
        return ((hue % 360 + 360) % 360, s, v);
    }

    public static int FromHsv(int h, int s, int v)
    {
        double hh = ((h % 360 + 360) % 360) / 60.0, ss = Math.Clamp(s, 0, 100) / 100.0, vv = Math.Clamp(v, 0, 100) / 100.0;
        double c = vv * ss, x = c * (1 - Math.Abs(hh % 2 - 1)), m = vv - c;
        (double r, double g, double b) = (int)hh switch
        {
            0 => (c, x, 0.0), 1 => (x, c, 0.0), 2 => (0.0, c, x),
            3 => (0.0, x, c), 4 => (x, 0.0, c), _ => (c, 0.0, x),
        };
        int R = (int)Math.Round((r + m) * 255), G = (int)Math.Round((g + m) * 255), B = (int)Math.Round((b + m) * 255);
        return R << 16 | G << 8 | B;
    }
}

/// Keeps one colour's hex field, swatch dropdown and (optionally) H/S/B sliders in step.
public sealed class ColourControl
{
    private readonly ConfigEntry<string> _hex;
    private readonly ConfigEntry<Swatch> _swatch;
    private readonly ConfigEntry<int> _hue, _sat, _bright;   // null for the outline colour
    private bool _syncing;

    public ColourControl(ConfigEntry<string> hex, ConfigEntry<Swatch> swatch,
                         ConfigEntry<int> hue = null, ConfigEntry<int> sat = null, ConfigEntry<int> bright = null)
    {
        _hex = hex; _swatch = swatch; _hue = hue; _sat = sat; _bright = bright;
        _hex.SettingChanged += (_, _) => FromHex();
        _swatch.SettingChanged += (_, _) => FromSwatch();
        if (_hue != null)
            foreach (var e in new[] { _hue, _sat, _bright }) e.SettingChanged += (_, _) => FromSliders();
        FromHex();   // the hex field wins on load
    }

    private void Sync(Action change)
    {
        if (_syncing) return;   // our own updates below fire SettingChanged too
        _syncing = true;
        try { change(); } finally { _syncing = false; }
    }

    private void FromHex() => Sync(() =>
    {
        if (!Colours.TryParse(_hex.Value, out int rgb)) return;   // half-typed: leave the rest
        Set(_swatch, Colours.Match(rgb));
        SetSliders(rgb);
    });

    private void FromSwatch() => Sync(() =>
    {
        if (_swatch.Value == Swatch.Custom || !Colours.Named.TryGetValue(_swatch.Value, out int rgb)) return;
        Set(_hex, Colours.Hex(rgb));
        SetSliders(rgb);
    });

    private void FromSliders() => Sync(() =>
    {
        int rgb = Colours.FromHsv(_hue.Value, _sat.Value, _bright.Value);
        Set(_hex, Colours.Hex(rgb));
        Set(_swatch, Colours.Match(rgb));
    });

    private void SetSliders(int rgb)
    {
        if (_hue == null) return;
        var (h, s, v) = Colours.ToHsv(rgb);
        if (h >= 0) Set(_hue, h);   // greys have no hue: keep the slider where it is
        Set(_sat, s);
        Set(_bright, v);
    }

    private static void Set<T>(ConfigEntry<T> e, T value)
    {
        if (!EqualityComparer<T>.Default.Equals(e.Value, value)) e.Value = value;
    }
}
