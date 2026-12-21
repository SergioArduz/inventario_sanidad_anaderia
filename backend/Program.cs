using Microsoft.EntityFrameworkCore;
using OfflineAnimales;
using System.Security.Cryptography;
using System.Text;

var builder = WebApplication.CreateBuilder(args);
var connection = builder.Configuration.GetConnectionString("Ganado")
    ?? throw new InvalidOperationException("Configure ConnectionStrings__Ganado en el entorno.");
builder.Services.AddDbContext<GanadoContext>(o => o.UseNpgsql(connection));
builder.Services.AddScoped<ISyncRepository, SyncRepository>();
builder.Services.AddScoped<IConsultaRelacional, ConsultaRelacional>();
builder.Services.AddControllers();
builder.Services.AddEndpointsApiExplorer();
builder.Services.AddSwaggerGen();
var app = builder.Build();
var token = builder.Configuration["Sync:Token"];
if (string.IsNullOrWhiteSpace(token) || Encoding.UTF8.GetByteCount(token) < 32)
    throw new InvalidOperationException("Configure Sync__Token con al menos 32 bytes.");
var tokenHash = SHA256.HashData(Encoding.UTF8.GetBytes(token));
app.Use(async (context, next) =>
{
    if (context.Request.Path.StartsWithSegments("/api"))
    {
        var authorization = context.Request.Headers.Authorization.ToString();
        var candidate = authorization.StartsWith("Bearer ", StringComparison.OrdinalIgnoreCase)
            ? authorization[7..] : "";
        var candidateHash = SHA256.HashData(Encoding.UTF8.GetBytes(candidate));
        if (!CryptographicOperations.FixedTimeEquals(tokenHash, candidateHash))
        {
            context.Response.StatusCode = StatusCodes.Status401Unauthorized;
            return;
        }
    }
    await next();
});
app.UseSwagger();
app.UseSwaggerUI();
app.MapControllers();
app.Run();
