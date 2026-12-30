using System.Diagnostics;
using System.Text.Json;
using Microsoft.AspNetCore.Diagnostics.HealthChecks;
using Microsoft.Extensions.Diagnostics.HealthChecks;

var builder = WebApplication.CreateBuilder(args);

builder.Services.Configure<HostOptions>(options =>
{
    options.ShutdownTimeout = TimeSpan.FromSeconds(25);
});

builder.Services.AddHealthChecks()
    .AddCheck("self", () => HealthCheckResult.Healthy("Process is alive"), tags: ["live"])
    .AddCheck("readiness", () =>
    {
        var simDown = string.Equals(Environment.GetEnvironmentVariable("SIMULATE_NOT_READY"), "true", StringComparison.OrdinalIgnoreCase);
        return simDown
            ? HealthCheckResult.Unhealthy("Simulated readiness failure")
            : HealthCheckResult.Healthy("Ready to accept traffic");
    }, tags: ["ready"]);

var app = builder.Build();

var appVersion = Environment.GetEnvironmentVariable("APP_VERSION") ?? "v1.0.0-local";
var commitSha = Environment.GetEnvironmentVariable("GIT_COMMIT_SHA") ?? "local-dev";
var slotName = Environment.GetEnvironmentVariable("DEPLOYMENT_SLOT") ?? "stable";
var envName = Environment.GetEnvironmentVariable("APP_ENVIRONMENT") ?? "local";

long totalRequests = 0;
long errorRequests = 0;

app.MapHealthChecks("/health/live", new HealthCheckOptions
{
    Predicate = r => r.Tags.Contains("live"),
    ResponseWriter = WriteHealthJson
});

app.MapHealthChecks("/health/ready", new HealthCheckOptions
{
    Predicate = r => r.Tags.Contains("ready"),
    ResponseWriter = WriteHealthJson
});

app.MapGet("/api/version", () => Results.Ok(new
{
    version = appVersion,
    slot = slotName,
    environment = envName,
    commitSha,
    hostname = Environment.MachineName,
    timestampUtc = DateTime.UtcNow
}));

app.MapGet("/api/events", async (HttpContext ctx, CancellationToken ct) =>
{
    Interlocked.Increment(ref totalRequests);

    var latencyMs = int.TryParse(Environment.GetEnvironmentVariable("SIMULATE_LATENCY_MS"), out var parsedLatency)
        ? Math.Clamp(parsedLatency, 0, 10000)
        : 0;

    if (latencyMs > 0)
    {
        await Task.Delay(latencyMs, ct);
    }

    var errorRate = int.TryParse(Environment.GetEnvironmentVariable("CANARY_ERROR_RATE_PERCENT"), out var parsedRate)
        ? Math.Clamp(parsedRate, 0, 100)
        : 0;

    if (errorRate > 0 && Random.Shared.Next(1, 101) <= errorRate)
    {
        Interlocked.Increment(ref errorRequests);
        ctx.Response.Headers["X-TicketFlow-Slot"] = slotName;
        ctx.Response.Headers["X-TicketFlow-Version"] = appVersion;
        return Results.Problem(
            title: "Simulated Canary Fault",
            detail: $"Injected error on slot '{slotName}' ({appVersion}) at configured rate {errorRate}%.",
            statusCode: StatusCodes.Status500InternalServerError);
    }

    ctx.Response.Headers["X-TicketFlow-Slot"] = slotName;
    ctx.Response.Headers["X-TicketFlow-Version"] = appVersion;

    var events = new[]
    {
        new { Id = 1, Title = "DevOps Summit Cairo 2026", Category = "Tech", PriceUsd = 120, AvailableSeats = 42 },
        new { Id = 2, Title = "Zero-Downtime Architecture Live", Category = "Workshop", PriceUsd = 85, AvailableSeats = 18 },
        new { Id = 3, Title = "Symphony Night Live", Category = "Concert", PriceUsd = 65, AvailableSeats = 110 }
    };

    return Results.Ok(new
    {
        slot = slotName,
        version = appVersion,
        environment = envName,
        events
    });
});

app.MapGet("/metrics", () =>
{
    var total = Interlocked.Read(ref totalRequests);
    var errors = Interlocked.Read(ref errorRequests);
    var rate = total == 0 ? 0.0 : Math.Round((double)errors / total * 100.0, 2);
    var memMb = Math.Round(Process.GetCurrentProcess().WorkingSet64 / (1024.0 * 1024.0), 2);

    return Results.Ok(new
    {
        slot = slotName,
        version = appVersion,
        totalRequests = total,
        errorRequests = errors,
        errorRatePercent = rate,
        workingSetMb = memMb
    });
});

app.Run();

static Task WriteHealthJson(HttpContext context, HealthReport report)
{
    context.Response.ContentType = "application/json";
    var payload = JsonSerializer.Serialize(new
    {
        status = report.Status.ToString(),
        slot = Environment.GetEnvironmentVariable("DEPLOYMENT_SLOT") ?? "stable",
        version = Environment.GetEnvironmentVariable("APP_VERSION") ?? "v1.0.0-local",
        checks = report.Entries.ToDictionary(e => e.Key, e => e.Value.Status.ToString())
    });
    return context.Response.WriteAsync(payload);
}
