using System.Net.Http.Json;
using System.Text.Json;
using DgDevelopment.Identity.Client.Core;
using Microsoft.JSInterop;

namespace DgDevelopment.Identity.Client.Blazor;

public sealed class BrowserSessionStorage : ISessionStorageService
{
    private readonly IJSRuntime _jsRuntime;

    public BrowserSessionStorage(IJSRuntime jsRuntime)
    {
        _jsRuntime = jsRuntime;
    }

    public async Task<T?> GetItemAsync<T>(string key)
    {
        try
        {
            var json = await _jsRuntime.InvokeAsync<string>("sessionStorage.getItem", key).ConfigureAwait(false);
            return json == null ? default : JsonSerializer.Deserialize<T>(json);
        }
        catch (InvalidOperationException ex) when (IsPrerendering(ex))
        {
            // No JS interop is available yet during static prerendering (InteractiveAuto/Server
            // render first without a circuit) - there is no stored value to read at that point,
            // same as a real cache miss, so callers (SessionStorageTokenStore, the callback's own
            // PKCE verifier read) retry once the interactive render re-runs this lifecycle method.
            return default;
        }
    }

    public async Task SetItemAsync<T>(string key, T value)
    {
        try
        {
            var json = JsonSerializer.Serialize(value);
            await _jsRuntime.InvokeVoidAsync("sessionStorage.setItem", key, json).ConfigureAwait(false);
        }
        catch (InvalidOperationException ex) when (IsPrerendering(ex))
        {
            // Same prerendering race as GetItemAsync - nothing to write to yet, and the
            // interactive render that follows doesn't need the value to have been saved.
        }
    }

    public async Task RemoveItemAsync(string key)
    {
        try
        {
            await _jsRuntime.InvokeVoidAsync("sessionStorage.removeItem", key).ConfigureAwait(false);
        }
        catch (InvalidOperationException ex) when (IsPrerendering(ex))
        {
            // Same prerendering race as GetItemAsync - nothing to remove yet.
        }
    }

    // RemoteJSRuntime/StaticJSRuntime throw plain InvalidOperationException for any JS call
    // attempted before a circuit is attached - there's no dedicated exception type for it, so this
    // checks the message the framework itself uses rather than swallowing every
    // InvalidOperationException regardless of cause.
    private static bool IsPrerendering(Exception ex) =>
        ex.Message.Contains("JavaScript interop calls cannot be issued", StringComparison.Ordinal);
}
