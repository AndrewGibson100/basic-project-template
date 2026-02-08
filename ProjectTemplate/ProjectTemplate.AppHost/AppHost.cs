using ProjectTemplate.ServiceDefaults;

var builder = DistributedApplication.CreateBuilder(args);

var postgres = builder.AddPostgres(ResourceNames.Postgres);

if (builder.Configuration["Testing"] != "true")
{
    postgres.WithDataVolume("project-template-postgres-data")
            .WithLifetime(ContainerLifetime.Persistent);
}

var appdb = postgres.AddDatabase(ResourceNames.Db);

var migrator = builder.AddProject<Projects.ProjectTemplate_DatabaseMigrator>(ResourceNames.Migrator)
    .WithReference(appdb)
    .WaitFor(appdb);

var api = builder.AddProject<Projects.ProjectTemplate_Api>(ResourceNames.Api, launchProfileName: "http")
                 .WithReference(appdb)
                 .WaitForCompletion(migrator);

if (builder.Configuration["Testing"] == "true")
{
    api.WithEnvironment("Testing", "true");
}

// Runs "npm run dev" by default — port 3000 is pinned so Playwright E2E tests can target it
var web = builder.AddJavaScriptApp(ResourceNames.Web, "../project-template.web")
                 .WithHttpEndpoint(port: 3000, env: "PORT")
                 .WithReference(api)
                 .WaitFor(api);

builder.Build().Run();
