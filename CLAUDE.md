# ProjectTemplate - Claude Code Guidelines

## Project Overview

ProjectTemplate is a .NET 10 + Next.js application using PostgreSQL. The codebase prioritizes simplicity over abstraction.

**Tech Stack:**
- Backend: .NET 10, Dapper, PostgreSQL, DbUp migrations
- Frontend: Next.js 16, React 19, TypeScript, Tailwind CSS v4, shadcn/ui
- Infrastructure: .NET Aspire for local orchestration
- Testing: xUnit with Aspire.Hosting.Testing (real containers, no mocks); Playwright for frontend E2E

## Project Structure

```
ProjectTemplate/
├── ProjectTemplate.Api/           # REST API controllers
├── ProjectTemplate.Db/            # Entities, repositories, IoC registration
├── ProjectTemplate.DatabaseMigrator/  # DbUp SQL migrations
├── ProjectTemplate.Tests/         # Integration tests
├── ProjectTemplate.AppHost/       # Aspire orchestration
├── ProjectTemplate.ServiceDefaults/   # Shared infra (OpenTelemetry, health checks)
└── project-template.web/          # Next.js frontend
```

## Entities

- Define entities in `ProjectTemplate.Db` in a folder named after the domain (e.g., `Organisations/`)
- Use C# records with positional parameters:

```csharp
public record Organisation(Guid? Id, string Name);
```

- Keep entities simple - just properties, no methods or validation logic
- Use `Guid?` for Id to allow null during creation (API assigns the Id)

## API Controllers

- Controllers go in `ProjectTemplate.Api/Controllers/`
- Inject repositories directly via primary constructor - no service layer unless business logic requires it:

```csharp
public class CompanyController(OrganisationRepo organisationRepo) : ControllerBase
```

- Return entity types directly from GET endpoints - only create separate response DTOs when:
  - You need to hide internal fields
  - The response shape differs significantly from the entity
  - You're composing data from multiple sources

- Use `[ApiController]` and `[Route("[controller]")]` attributes
- All methods should be async

## Database Access

- Repositories go in `ProjectTemplate.Db` alongside their entities
- Use Dapper with raw SQL - no LINQ query builders:

```csharp
public class OrganisationRepo(NpgsqlDataSource dataSource)
{
    public async Task<IEnumerable<Organisation>> GetAllCompanies()
    {
        await using var conn = await dataSource.OpenConnectionAsync();
        const string sql = @"SELECT Id, Name FROM companies ORDER BY name;";
        return await conn.QueryAsync<Organisation>(sql);
    }
}
```

- Always use parameterized queries (never string concatenation)
- Register repositories in `ProjectTemplate.Api/IoC.cs`

## Database Migrations

- Add SQL scripts to `ProjectTemplate.DatabaseMigrator/Scripts/`
- Name format: `NNN_Description.sql` (e.g., `002_AddUsersTable.sql`)
- Scripts are embedded resources and run automatically via DbUp
- Write idempotent migrations where possible (`CREATE TABLE IF NOT EXISTS`)

## Testing

**Integration tests only - no unit tests with mocks.**

Tests run against real containers using Aspire.Hosting.Testing:

```csharp
[Collection("DistributedApp")]
public class CompanyTests
{
    private readonly DistributedApplicationFixture _fixture;

    public CompanyTests(DistributedApplicationFixture fixture)
    {
        _fixture = fixture;
    }

    [Fact]
    public async Task CreateCompanyThenGetCompanies()
    {
        var client = _fixture.Client;
        // Test against real API with real database
    }
}
```

- Use the existing `DistributedApplicationFixture` - it spins up Postgres, runs migrations, and starts the API
- Test full request/response cycles through the HTTP client
- Reuse entity types from `ProjectTemplate.Db` in tests (they're shared)
- Run tests with `dotnet test` from the `ProjectTemplate` directory

## Frontend (Next.js)

- Use App Router (`app/` directory)
- Components in `components/` - use `components/ui/` for shadcn primitives
- API calls go through `/api/*` which proxies to the backend
- Use existing shadcn/ui components before creating custom ones
- Client components need `'use client'` directive
- **Data fetching in useEffect must use the `ignore` cleanup pattern** to prevent React Strict Mode race conditions:

```typescript
useEffect(() => {
  let ignore = false;
  fetch(`/api/thing/${id}`)
    .then((res) => res.json())
    .then((data) => { if (!ignore) setState(data); });
  return () => { ignore = true; };
}, [id]);
```

## Frontend Testing (Playwright)

**E2E tests against the real running app - no mocks, same philosophy as backend tests.**

Tests live in `project-template.web/e2e/` and run against a real browser hitting the real API and database.

### Running frontend tests

```bash
# From project-template.web/ directory (app must be running via Aspire first)
npm run test:e2e           # Headless
npm run test:e2e:headed    # Watch the browser
npm run test:e2e:ui        # Interactive UI mode
```

### Running E2E tests autonomously (for Claude Code)

1. Start Aspire in background with `--Testing=true`: `dotnet run --project ProjectTemplate.AppHost -- --Testing=true`
2. Poll `http://localhost:3000` until it responds
3. Run `npm run test:e2e` from `project-template.web/`
4. Kill the background Aspire process

## General Principles

1. **Don't over-engineer** - No abstractions until you need them.
2. **No unnecessary layers** - Controller -> Repository is fine. Add a service layer only when business logic spans multiple repositories.
3. **No mocks in tests** - Use real containers.
4. **Async everywhere** - All database and HTTP operations must be async.
5. **Keep changes minimal** - Fix the bug, add the feature, nothing more.
6. **Delete unused code** - No backwards-compatibility shims, no commented-out code.
7. **Always run tests before finishing** - Run `dotnet test` and confirm all tests pass.

## Running the Application

```bash
# Start everything via Aspire (from ProjectTemplate/ directory)
dotnet run --project ProjectTemplate.AppHost

# Run backend integration tests
dotnet test

# Frontend only (from project-template.web/ directory)
npm run dev
```

## Adding a New Feature Checklist

1. Add migration script if schema changes needed
2. Add/update entity record in `ProjectTemplate.Db`
3. Add/update repository in `ProjectTemplate.Db`
4. Register repository in `ProjectTemplate.Api/IoC.cs`
5. Add/update controller in `ProjectTemplate.Api`
6. Add integration test in `ProjectTemplate.Tests`
7. Update frontend if user-facing
8. Add Playwright E2E tests for new user-facing flows

## Gotchas

- Aspire API should use `launchProfileName: "http"` to avoid HTTPS redirect issues with Next.js proxy
- Frontend port pinned to 3000 via `WithHttpEndpoint(port: 3000, env: "PORT")` in AppHost
- useEffect data fetching must use `ignore` cleanup pattern to prevent React Strict Mode race conditions
- Playwright: use `{ exact: true }` or `getByRole` to avoid strict mode violations with ambiguous text
- Playwright: icon-only buttons need `aria-label` for reliable locators
