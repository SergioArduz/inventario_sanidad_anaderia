using Microsoft.EntityFrameworkCore;
using OfflineAnimales;
using System.Security.Cryptography;
using System.Text;

var builder = WebApplication.CreateBuilder(args);
var connection = builder.Configuration.GetConnectionString("Ganado")
    ?? throw new InvalidOperationException("Configure ConnectionStrings__Ganado en el entorno.");
builder.Services.AddDbContext<GanadoContext>(o => o.UseNpgsql(connection));
builder.Services.AddScoped<AmbitoSync>();
builder.Services.AddScoped<IConsultaRelacional, ConsultaRelacional>();
builder.Services.AddControllers();
builder.Services.AddEndpointsApiExplorer();
builder.Services.AddSwaggerGen();
var app = builder.Build();
var credenciales = new List<(Guid Usuario, byte[] Huella)>();
foreach (var entrada in builder.Configuration.GetSection("Sync:Credenciales").GetChildren())
{
    if (!Guid.TryParse(entrada.Key, out var usuario) || usuario == Guid.Empty ||
        entrada.Value is not string token || Encoding.UTF8.GetByteCount(token) < 32)
        throw new InvalidOperationException("Configure credenciales individuales aleatorias de al menos 32 bytes.");
    var huella = SHA256.HashData(Encoding.UTF8.GetBytes(token));
    if (credenciales.Any(c => CryptographicOperations.FixedTimeEquals(c.Huella, huella)))
        throw new InvalidOperationException("Cada usuario requiere una credencial distinta.");
    credenciales.Add((usuario, huella));
}
if (credenciales.Count == 0)
    throw new InvalidOperationException("Configure Sync__Credenciales__<uuid_usuario>.");
app.Use(async (context, next) =>
{
    if (context.Request.Path.StartsWithSegments("/api/sync/relacional"))
    {
        var authorization = context.Request.Headers.Authorization.ToString();
        var candidate = authorization.StartsWith("Bearer ", StringComparison.OrdinalIgnoreCase)
            ? authorization[7..] : "";
        var candidateHash = SHA256.HashData(Encoding.UTF8.GetBytes(candidate));
        var usuario = Guid.Empty;
        foreach (var credencial in credenciales)
            if (CryptographicOperations.FixedTimeEquals(credencial.Huella, candidateHash))
                usuario = credencial.Usuario;
        if (usuario == Guid.Empty)
        {
            context.Response.StatusCode = StatusCodes.Status401Unauthorized;
            return;
        }
        if (context.Request.Headers["X-Finca-Id"].Count != 1 ||
            !Guid.TryParse(context.Request.Headers["X-Finca-Id"].ToString(), out var finca) ||
            finca == Guid.Empty)
        {
            context.Response.StatusCode = StatusCodes.Status400BadRequest;
            return;
        }
        context.RequestServices.GetRequiredService<AmbitoSync>().Establecer(usuario, finca);
    }
    await next();
});
app.UseSwagger();
app.UseSwaggerUI();
app.MapControllers();
app.Run();
