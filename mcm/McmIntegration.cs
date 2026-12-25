// Made by barthol0 - https://bartholo.io - MIT License.
//
// Optional extras from DoW4 MCM's integration API (MOD-AUTHORS.md, revisions 1.0-1.5): friendly
// names, buttons, slider steps and named slider positions. Everything goes through reflection on the
// MCM plugin instance, as MCM's guide asks, so there's no MCM reference and every offer is
// optional: without MCM, with an older MCM, or when MCM rejects a request, the settings still
// work as plain BepInEx config entries.
using System;
using System.Collections.Generic;
using System.Reflection;
using BepInEx.Configuration;
using BepInEx.Logging;
using BepInEx.Unity.IL2CPP;

namespace CursorBeacon.MCM;

internal sealed class McmIntegration
{
    private const string HostId = "com.cowboyjohn21.dow4.modmanager";

    private readonly object _owner;
    private readonly ManualLogSource _log;
    private readonly Func<object, ConfigEntryBase, bool> _register;
    private readonly Func<object, ConfigEntryBase, IReadOnlyDictionary<string, object>, bool> _present, _presentStep;
    private readonly Func<object, string, string, int, Action, bool> _action;
    private readonly Func<object, ConfigEntryBase, IReadOnlyDictionary<string, object>, bool> _positions;

    private McmIntegration(object host, object owner, ManualLogSource log)
    {
        _owner = owner;
        _log = log;
        _register = Offer<Func<object, ConfigEntryBase, bool>>(host, "GetMcmRegistration", 0);
        _present = Offer<Func<object, ConfigEntryBase, IReadOnlyDictionary<string, object>, bool>>(host, "GetMcmPresentationRegistration", 1);
        _presentStep = Offer<Func<object, ConfigEntryBase, IReadOnlyDictionary<string, object>, bool>>(host, "GetMcmPresentationRegistration", 2);
        _action = Offer<Func<object, string, string, int, Action, bool>>(host, "GetMcmActionRegistration", 3);
        _positions = Offer<Func<object, ConfigEntryBase, IReadOnlyDictionary<string, object>, bool>>(host, "GetMcmSliderPositionRegistration", 4);
    }

    /// Runs setup once BepInEx has loaded every plugin, if DoW4 MCM is one of them.
    public static void WhenReady(object owner, ManualLogSource log, Action<McmIntegration> setup)
    {
        IL2CPPChainloader.Instance.Finished += () =>
        {
            try
            {
                if (!IL2CPPChainloader.Instance.Plugins.TryGetValue(HostId, out var info) || info.Instance == null)
                {
                    log.LogInfo("DoW4 MCM not found; settings stay in the config file.");
                    return;
                }
                setup(new McmIntegration(info.Instance, owner, log));
            }
            catch (Exception e)
            {
                log.LogWarning($"DoW4 MCM extras unavailable ({e.GetType().Name}: {e.Message}); plain settings still work.");
            }
        };
    }

    private T Offer<T>(object host, string name, int minor) where T : Delegate
    {
        var m = host.GetType().GetMethod(name, BindingFlags.Public | BindingFlags.Instance, null,
                                         new[] { typeof(int), typeof(int) }, null);
        object result = null;
        try { result = m?.Invoke(host, new object[] { 1, minor }); }
        catch (TargetInvocationException) { }
        if (result is T d) return d;
        _log.LogInfo($"DoW4 MCM: {name} 1.{minor} not offered.");
        return null;
    }

    public void Register(ConfigEntryBase entry) => Call(() => _register?.Invoke(_owner, entry), $"register {entry.Definition}");

    /// Display name, order and (for a slider) step, in the entry's exact type. Retries with less if
    /// MCM doesn't take it all.
    public void Present(ConfigEntryBase entry, string displayName, int categoryOrder, object step = null)
    {
        if (_present == null) return;
        var full = new Dictionary<string, object> { ["DisplayName"] = displayName, ["CategoryOrder"] = categoryOrder };
        if (step != null && _presentStep != null &&
            Call(() => _presentStep(_owner, entry, new Dictionary<string, object>(full) { ["Step"] = step }), null)) return;
        if (Call(() => _present(_owner, entry, full), null)) return;
        Call(() => _present(_owner, entry, new Dictionary<string, object> { ["DisplayName"] = displayName }),
             $"name {entry.Definition}");
    }

    public void Action(string id, string label, int order, Action handler) =>
        Call(() => _action?.Invoke(_owner, id, label, order, handler), $"add the '{label}' button");

    /// Up to six labelled stops on a slider: label -> value (the entry's exact type).
    public bool SliderPositions<T>(ConfigEntry<T> entry, IEnumerable<(string label, T value)> stops)
    {
        if (_positions == null) return false;
        var d = new Dictionary<string, object>();
        foreach (var (label, value) in stops) d[label] = value;
        return Call(() => _positions(_owner, entry, d), $"label the {entry.Definition.Key} slider");
    }

    private bool Call(Func<bool?> f, string what)
    {
        try
        {
            bool ok = f() ?? false;
            if (!ok && what != null) _log.LogInfo($"DoW4 MCM didn't accept: {what}.");
            return ok;
        }
        catch (Exception e)
        {
            if (what != null) _log.LogInfo($"DoW4 MCM couldn't {what}: {e.Message}");
            return false;
        }
    }
}
