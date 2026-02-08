using ProjectTemplate.DatabaseMigrator;
using ProjectTemplate.ServiceDefaults;
using Microsoft.Extensions.Configuration;

var config = new ConfigurationBuilder()
    .AddJsonFile("appsettings.json", optional: true)
    .AddEnvironmentVariables()
    .Build();

var connectionString = config.GetConnectionString(ResourceNames.Db)
    ?? throw new InvalidOperationException("Missing connection string 'appdb'.");

try
{
    MigrationRunner.Run(connectionString);
    Console.WriteLine("Database migrations applied successfully.");
}
catch (Exception ex)
{
    Console.Error.WriteLine(ex);
    Environment.ExitCode = -1;
}
