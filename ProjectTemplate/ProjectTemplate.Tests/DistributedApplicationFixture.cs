using System;
using System.Net.Http;
using System.Threading.Tasks;
using Aspire.Hosting.Testing;
using ProjectTemplate.ServiceDefaults;
using Xunit;

namespace ProjectTemplate.Tests
{
    [CollectionDefinition("DistributedApp")]
    public class DistributedAppCollection : ICollectionFixture<DistributedApplicationFixture>
    {
    }

    public class DistributedApplicationFixture : IAsyncLifetime
    {
        private IAsyncDisposable? _hostLifetime;
        private HttpClient? _client;

        public HttpClient Client => _client ?? throw new InvalidOperationException("Distributed application not initialized.");

        public async Task InitializeAsync()
        {
            var app = await DistributedApplicationTestingBuilder.CreateAsync<Projects.ProjectTemplate_Api>(
                args: ["--Testing=true"]
            );
            var host = await app.BuildAsync();

            _hostLifetime = host;

            await host.StartAsync();

            _client = host.CreateHttpClient(ResourceNames.Api);
        }

        public async Task DisposeAsync()
        {
            _client?.Dispose();

            if (_hostLifetime is not null)
            {
                await _hostLifetime.DisposeAsync();
            }
        }
    }
}
