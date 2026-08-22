using Azure.Identity;
using Serilog;

var builder = WebApplication.CreateBuilder(args);

// Secrets (DB connection strings, downstream API keys) come from Key Vault
// via managed identity / workload identity — never from appsettings.json
// or environment variables containing plaintext secrets.
// PCI Req 3.5 / HIPAA §164.312(a)(2)(iv).
var keyVaultUri = builder.Configuration["KeyVaultUri"];
if (!string.IsNullOrWhiteSpace(keyVaultUri))
{
    builder.Configuration.AddAzureKeyVault(
        new Uri(keyVaultUri),
        new DefaultAzureCredential());
}

// Structured logging with no PII/PHI/PAN in log templates. Every log
// statement in this service must use structured properties, never string
// interpolation of request bodies — see OrdersController for the pattern.
Log.Logger = new LoggerConfiguration()
    .ReadFrom.Configuration(builder.Configuration)
    .Enrich.FromLogContext()
    .CreateLogger();
builder.Host.UseSerilog();

builder.Services.AddControllers();
builder.Services.AddHealthChecks();

// Every inbound request must be authenticated — no anonymous endpoints
// except /healthz. In production this wires up Azure AD (Entra ID) JWT
// bearer validation; abbreviated here to keep the sample runnable.
builder.Services.AddAuthentication();
builder.Services.AddAuthorization(options =>
{
    options.FallbackPolicy = new Microsoft.AspNetCore.Authorization.AuthorizationPolicyBuilder()
        .RequireAuthenticatedUser()
        .Build();
});

var app = builder.Build();

app.UseHttpsRedirection();
app.UseAuthentication();
app.UseAuthorization();

app.MapHealthChecks("/healthz").AllowAnonymous();
app.MapControllers();

app.Run();
