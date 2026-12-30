namespace DgDevelopment.Identity.Server.UnitTests.IdentityPlatform;

using DgDevelopment.Identity.Client.Blazor;
using Microsoft.JSInterop;
using Xunit;

public sealed class BrowserSessionStorageTests
{
    // IJSRuntime has no trivial built-in fake - this is the standard minimal stand-in, configured
    // to either return a canned value or throw, like the real RemoteJSRuntime/StaticJSRuntime does
    // for any call made before a circuit is attached (the exact wording - "JavaScript interop
    // calls cannot be issued at this time... statically rendered" - is what BrowserSessionStorage
    // itself pattern-matches on).
    private sealed class FakeJSRuntime(object? result = null, Exception? throws = null) : IJSRuntime
    {
        public ValueTask<TValue> InvokeAsync<TValue>(string identifier, object?[]? args) =>
            InvokeAsync<TValue>(identifier, CancellationToken.None, args);

        public ValueTask<TValue> InvokeAsync<TValue>(string identifier, CancellationToken cancellationToken, object?[]? args)
        {
            if (throws != null)
            {
                throw throws;
            }

            return ValueTask.FromResult((TValue)result!);
        }
    }

    private static InvalidOperationException PrerenderingException() =>
        new("JavaScript interop calls cannot be issued at this time. This is because the component is being statically rendered.");

    [Fact]
    public async Task GetItemAsyncReturnsDefaultDuringPrerendering()
    {
        var storage = new BrowserSessionStorage(new FakeJSRuntime(throws: PrerenderingException()));

        var result = await storage.GetItemAsync<string>("pkce_verifier");

        Assert.Null(result);
    }

    [Fact]
    public async Task SetItemAsyncNoOpsDuringPrerendering()
    {
        var storage = new BrowserSessionStorage(new FakeJSRuntime(throws: PrerenderingException()));

        var exception = await Record.ExceptionAsync(() => storage.SetItemAsync("key", "value"));

        Assert.Null(exception);
    }

    [Fact]
    public async Task RemoveItemAsyncNoOpsDuringPrerendering()
    {
        var storage = new BrowserSessionStorage(new FakeJSRuntime(throws: PrerenderingException()));

        var exception = await Record.ExceptionAsync(() => storage.RemoveItemAsync("key"));

        Assert.Null(exception);
    }

    [Fact]
    public async Task GetItemAsyncReturnsStoredValueOnceInteractive()
    {
        var storage = new BrowserSessionStorage(new FakeJSRuntime(result: "\"stored-value\""));

        var result = await storage.GetItemAsync<string>("key");

        Assert.Equal("stored-value", result);
    }

    [Fact]
    public async Task GetItemAsyncReturnsDefaultWhenNothingStored()
    {
        var storage = new BrowserSessionStorage(new FakeJSRuntime(result: null));

        var result = await storage.GetItemAsync<string>("key");

        Assert.Null(result);
    }

    [Fact]
    public async Task GetItemAsyncPropagatesUnrelatedExceptions()
    {
        var storage = new BrowserSessionStorage(new FakeJSRuntime(throws: new InvalidOperationException("some other failure")));

        await Assert.ThrowsAsync<InvalidOperationException>(() => storage.GetItemAsync<string>("key"));
    }
}
