namespace ProjectTemplate.Api
{
    public static class IoC
    {
        public static IServiceCollection AddAppServices(this IServiceCollection services)
        {
            // Register repositories and services here
            return services;
        }
    }
}
