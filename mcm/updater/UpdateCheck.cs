// Made by barthol0 - https://bartholo.io - MIT License.
//
// One update check for the CursorBeacon MCM edition. Plain .NET with no BepInEx types, so it
// can be tested on its own; Updater.cs runs it from the BepInEx preloader.
//
// The design (a preloader patcher that updates before plugins load, an exact asset name and
// URL, a SHA-256 from the release notes, and the .new/.old swap for loaded DLLs) comes from
// Uriel1339's DoW4Painter.com Integration: https://github.com/Uriel1339/dow4painter-ingame
// (DoW4Painter.Updater). This file is CursorBeacon's own implementation of it.
//
// 1. Skip if the last check was less than Interval ago (a timestamp file).
// 2. Read the installed version from the plugin DLL's assembly version.
// 3. Ask GitHub for the latest release (short timeout). Not newer: done.
// 4. Take only the asset with the exact expected name and download URL.
// 5. Require a SHA-256 for it: from the release notes, or GitHub's asset digest.
// 6. Download, check size and hash.
// 7. Check every zip entry stays in our two folders, then swap the files in
//    (write .new, rename the current file to .old, rename .new into place: Windows
//    won't overwrite a loaded DLL, but it will rename one). Leftovers go next start.
//
// Any failure is logged and leaves the installed version as it was. Run() never throws.
using System;
using System.Collections.Generic;
using System.IO;
using System.IO.Compression;
using System.Net.Http;
using System.Reflection;
using System.Security.Cryptography;
using System.Text.Json;
using System.Text.RegularExpressions;

namespace CursorBeacon.Updater;

public sealed class UpdateCheck
{
    public const string Repo = "barthol0/cursor-beacon-dow4";
    public const string PluginDir = "BepInEx/plugins/CursorBeacon";
    public const string PatcherDir = "BepInEx/patchers/CursorBeacon";
    public const string PluginDll = PluginDir + "/CursorBeacon.MCM.dll";
    public const string UpdaterDll = PatcherDir + "/CursorBeacon.Updater.dll";
    private const long MaxZipBytes = 32L << 20;        // the release zip is ~50 KB
    private const long MaxUnpackedBytes = 64L << 20;

    public enum Result { Skipped, UpToDate, Updated, Failed }

    public string GameRoot { get; init; }
    public string StampFile { get; init; }
    public TimeSpan Interval { get; init; } = TimeSpan.FromHours(6);
    public Action<string> Info { get; init; } = _ => { };
    public Action<string> Warn { get; init; } = _ => { };

    // Overridable for tests only; the real ones are GitHub's.
    public string ApiUrl { get; init; } = $"https://api.github.com/repos/{Repo}/releases/latest";
    public string DownloadPrefix { get; init; } = $"https://github.com/{Repo}/releases/download/";
    public TimeSpan ApiTimeout { get; init; } = TimeSpan.FromSeconds(3);
    public TimeSpan DownloadTimeout { get; init; } = TimeSpan.FromSeconds(60);
    public Func<DateTime> UtcNow { get; init; } = () => DateTime.UtcNow;

    public Result Run()
    {
        try
        {
            CleanLeftovers();
            return RunCore();
        }
        catch (OperationCanceledException)
        {
            Warn("Update check: GitHub didn't answer in time (offline?). Keeping the installed version.");
            return Result.Failed;
        }
        catch (Exception e)
        {
            Warn($"Update check failed, keeping the installed version: {e.GetType().Name}: {e.Message}");
            return Result.Failed;
        }
    }

    private Result RunCore()
    {
        if (!DueForCheck()) return Result.Skipped;
        WriteStamp();   // before the network, so being offline doesn't mean a check every start

        string pluginPath = Full(PluginDll);
        if (!File.Exists(pluginPath)) return Fail($"{PluginDll} not found, nothing to update");
        Version installed = Three(AssemblyName.GetAssemblyName(pluginPath).Version);

        using var http = new HttpClient();
        http.DefaultRequestHeaders.UserAgent.ParseAdd($"CursorBeacon-Updater/{installed}");
        http.DefaultRequestHeaders.Accept.ParseAdd("application/vnd.github+json");

        string json;
        using (var cts = new System.Threading.CancellationTokenSource(ApiTimeout))
        {
            using var resp = http.GetAsync(ApiUrl, cts.Token).GetAwaiter().GetResult();
            if (!resp.IsSuccessStatusCode)
                return Fail($"GitHub answered {(int)resp.StatusCode} {resp.ReasonPhrase}");
            json = resp.Content.ReadAsStringAsync(cts.Token).GetAwaiter().GetResult();
        }

        using var doc = JsonDocument.Parse(json);
        var rel = doc.RootElement;
        if (Bool(rel, "draft") || Bool(rel, "prerelease")) return UpToDate(installed);
        string tag = Str(rel, "tag_name");
        if (tag == null || !tag.StartsWith("v") || !Version.TryParse(tag[1..], out var latestRaw) || latestRaw.Build < 0)
            return Fail($"latest release has an unexpected tag '{tag}'");
        Version latest = Three(latestRaw);
        if (latest <= installed) return UpToDate(installed);

        string name = $"CursorBeacon-DoW4-MCM-v{latest}.zip";
        string expectedUrl = $"{DownloadPrefix}{tag}/{name}";
        JsonElement? asset = null;
        if (rel.TryGetProperty("assets", out var assets) && assets.ValueKind == JsonValueKind.Array)
            foreach (var a in assets.EnumerateArray())
                if (Str(a, "name") == name) { asset = a; break; }
        if (asset == null) return Fail($"release {tag} has no {name}");
        if (Str(asset.Value, "browser_download_url") != expectedUrl)
            return Fail($"{name} isn't at the expected address, not installing it");
        if (asset.Value.TryGetProperty("size", out var size) && size.TryGetInt64(out var bytes) && bytes > MaxZipBytes)
            return Fail($"{name} is unexpectedly large ({bytes} bytes), not installing it");

        string fromNotes = null, fromDigest = null;
        var m = Regex.Match(Str(rel, "body") ?? "", "`" + Regex.Escape(name) + "`\\s*:\\s*`([0-9A-Fa-f]{64})`");
        if (m.Success) fromNotes = m.Groups[1].Value.ToLowerInvariant();
        string digest = Str(asset.Value, "digest");
        if (digest != null && digest.StartsWith("sha256:") && digest.Length == 7 + 64) fromDigest = digest[7..].ToLowerInvariant();
        if (fromNotes != null && fromDigest != null && fromNotes != fromDigest)
            return Fail($"the release notes and GitHub disagree on the SHA-256 of {name}, not installing it");
        string sha = fromNotes ?? fromDigest;
        if (sha == null) return Fail($"no SHA-256 published for {name}, not installing it");

        Info($"CursorBeacon {latest} is available (installed: {installed}), downloading {name}");
        byte[] zip;
        using (var cts = new System.Threading.CancellationTokenSource(DownloadTimeout))
        {
            using var resp = http.GetAsync(expectedUrl, HttpCompletionOption.ResponseHeadersRead, cts.Token).GetAwaiter().GetResult();
            if (!resp.IsSuccessStatusCode)
                return Fail($"download answered {(int)resp.StatusCode} {resp.ReasonPhrase}");
            if (resp.Content.Headers.ContentLength > MaxZipBytes) return Fail($"{name} is unexpectedly large, not installing it");
            zip = resp.Content.ReadAsByteArrayAsync(cts.Token).GetAwaiter().GetResult();
        }
        if (zip.LongLength > MaxZipBytes) return Fail($"{name} is unexpectedly large, not installing it");
        string got = Convert.ToHexString(SHA256.HashData(zip)).ToLowerInvariant();
        if (got != sha) return Fail($"SHA-256 of the download doesn't match the release, not installing it");

        var files = ReadZip(zip, out string problem);
        if (files == null) return Fail($"{name} {problem}, not installing it");

        Install(files);
        Info($"Updated CursorBeacon {installed} -> {latest} ({files.Count} files). The new version loads now.");
        return Result.Updated;
    }

    // ---------------------------------------------------------------- zip checks + install

    // Every entry must be a file under one of our two folders, with a clean relative path that
    // stays inside the game folder. Both DLLs must be there. Returns null (and why) otherwise.
    private Dictionary<string, byte[]> ReadZip(byte[] zip, out string problem)
    {
        problem = null;
        var files = new Dictionary<string, byte[]>(StringComparer.OrdinalIgnoreCase);
        string root = Path.GetFullPath(GameRoot).TrimEnd(Path.DirectorySeparatorChar, Path.AltDirectorySeparatorChar) + Path.DirectorySeparatorChar;
        long total = 0;
        try
        {
            using var archive = new ZipArchive(new MemoryStream(zip), ZipArchiveMode.Read);
            foreach (var e in archive.Entries)
            {
                string rel = e.FullName.Replace('\\', '/');
                if (rel.EndsWith("/")) continue;                         // directory entry
                if (!(rel.StartsWith(PluginDir + "/") || rel.StartsWith(PatcherDir + "/")))
                { problem = $"has a file outside CursorBeacon's folders ({rel})"; return null; }
                foreach (var part in rel.Split('/'))
                    if (part.Length == 0 || part == "." || part == ".." || part.IndexOfAny(new[] { ':', '\0' }) >= 0)
                    { problem = $"has an unsafe path ({rel})"; return null; }
                string full = Path.GetFullPath(Path.Combine(root, rel));
                if (!full.StartsWith(root, StringComparison.OrdinalIgnoreCase))
                { problem = $"has a path outside the game folder ({rel})"; return null; }
                total += e.Length;
                if (e.Length > MaxUnpackedBytes || total > MaxUnpackedBytes)
                { problem = "unpacks to an unexpected size"; return null; }
                using var s = e.Open();
                using var ms = new MemoryStream();
                s.CopyTo(ms);
                files[rel] = ms.ToArray();
            }
        }
        catch (InvalidDataException ex) { problem = $"isn't a valid zip ({ex.Message})"; return null; }

        if (!files.ContainsKey(PluginDll) || !files.ContainsKey(UpdaterDll))
        { problem = "is missing the plugin or the updater"; return null; }
        return files;
    }

    // Write every .new first (a failure here changes nothing), then swap each into place.
    private void Install(Dictionary<string, byte[]> files)
    {
        var written = new List<string>();
        try
        {
            foreach (var (rel, data) in files)
            {
                string path = Full(rel);
                Directory.CreateDirectory(Path.GetDirectoryName(path)!);
                File.WriteAllBytes(path + ".new", data);
                written.Add(path);
            }
        }
        catch
        {
            foreach (var path in written) TryDelete(path + ".new");
            throw;
        }

        foreach (var path in written)
        {
            if (File.Exists(path))
            {
                TryDelete(path + ".old");
                File.Move(path, path + ".old");   // a loaded DLL can't be overwritten, but it can be renamed
            }
            File.Move(path + ".new", path);
        }
    }

    private void CleanLeftovers()
    {
        foreach (var dir in new[] { PluginDir, PatcherDir })
        {
            string full = Full(dir);
            if (!Directory.Exists(full)) continue;
            foreach (var f in Directory.EnumerateFiles(full, "*", SearchOption.AllDirectories))
                if (f.EndsWith(".old", StringComparison.OrdinalIgnoreCase) || f.EndsWith(".new", StringComparison.OrdinalIgnoreCase))
                    TryDelete(f);
        }
    }

    // ---------------------------------------------------------------- helpers

    private bool DueForCheck()
    {
        try
        {
            if (!File.Exists(StampFile)) return true;
            if (!DateTime.TryParse(File.ReadAllText(StampFile).Trim(), null,
                    System.Globalization.DateTimeStyles.RoundtripKind, out var last)) return true;
            var since = UtcNow() - last.ToUniversalTime();
            if (since < TimeSpan.Zero || since >= Interval) return true;   // clock went backwards: check
            // Say so, or a skipped check looks like a broken updater.
            var next = Interval - since;
            Info($"Last update check {Ago(since)} ago; next one in {Ago(next)} (Updates > Check every). " +
                 $"Delete {Path.GetFileName(StampFile)} in BepInEx/cache to check at the next start.");
            return false;
        }
        catch (IOException) { return true; }
    }

    private static string Ago(TimeSpan t) =>
        t.TotalMinutes < 1 ? "less than a minute"
        : t.TotalHours < 1 ? $"{(int)t.TotalMinutes} min"
        : $"{(int)t.TotalHours} h {t.Minutes} min";

    private void WriteStamp()
    {
        Directory.CreateDirectory(Path.GetDirectoryName(StampFile)!);
        File.WriteAllText(StampFile, UtcNow().ToString("o"));
    }

    private Result UpToDate(Version installed)
    {
        Info($"CursorBeacon {installed} is up to date");
        return Result.UpToDate;
    }

    private Result Fail(string why)
    {
        Warn($"Update check: {why}. Keeping the installed version.");
        return Result.Failed;
    }

    private string Full(string rel) => Path.GetFullPath(Path.Combine(GameRoot, rel));

    private static Version Three(Version v) => new(v.Major, v.Minor, Math.Max(v.Build, 0));

    private static string Str(JsonElement e, string name) =>
        e.TryGetProperty(name, out var v) && v.ValueKind == JsonValueKind.String ? v.GetString() : null;

    private static bool Bool(JsonElement e, string name) =>
        e.TryGetProperty(name, out var v) && v.ValueKind == JsonValueKind.True;

    private static void TryDelete(string path)
    {
        try { File.Delete(path); } catch { /* still in use: next start */ }
    }
}
