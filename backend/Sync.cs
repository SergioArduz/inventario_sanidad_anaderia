using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;

namespace OfflineAnimales;

// La fecha se intercambia en milisegundos Epoch UTC; no se usa la zona local.
public record AnimalSyncDto(Guid Id, string IdFincaActual, string? IdPartoOrigen,
    string CodigoInterno, string? Nombre, string? Arete, string Sexo,
    string Categoria, long? FechaNacimientoMs, string PrecisionFechaNacimiento,
    long UpdatedAtMs, bool IsDeleted);

public class AnimalCentral
{
    public Guid Id { get; set; }
    public string IdFincaActual { get; set; } = "";
    public string? IdPartoOrigen { get; set; }
    public string CodigoInterno { get; set; } = "";
    public string? Nombre { get; set; }
    public string? Arete { get; set; }
    public string Sexo { get; set; } = "";
    public string Categoria { get; set; } = "";
    public long? FechaNacimientoMs { get; set; }
    public string PrecisionFechaNacimiento { get; set; } = "";
    public long UpdatedAtMs { get; set; }
    public bool IsDeleted { get; set; }
    public AnimalSyncDto ToDto() => new(Id, IdFincaActual, IdPartoOrigen, CodigoInterno,
        Nombre, Arete, Sexo, Categoria, FechaNacimientoMs, PrecisionFechaNacimiento, UpdatedAtMs, IsDeleted);
    public void Apply(AnimalSyncDto d) => (IdFincaActual, IdPartoOrigen, CodigoInterno, Nombre, Arete,
        Sexo, Categoria, FechaNacimientoMs, PrecisionFechaNacimiento, UpdatedAtMs, IsDeleted) =
        (d.IdFincaActual, d.IdPartoOrigen, d.CodigoInterno, d.Nombre, d.Arete,
         d.Sexo, d.Categoria, d.FechaNacimientoMs, d.PrecisionFechaNacimiento, d.UpdatedAtMs, d.IsDeleted);
}

public class GanadoContext(DbContextOptions<GanadoContext> options) : DbContext(options)
{
    public DbSet<AnimalCentral> Animales => Set<AnimalCentral>();
}

public interface ISyncRepository
{
    Task<List<AnimalSyncDto>> Pull(long since);
    Task<List<AnimalSyncDto>> Push(List<AnimalSyncDto> lote);
}

public class SyncRepository(GanadoContext db) : ISyncRepository
{
    public async Task<List<AnimalSyncDto>> Pull(long since) =>
        (await db.Animales.AsNoTracking().Where(a => a.UpdatedAtMs >= since).ToListAsync())
        .Select(a => a.ToDto()).ToList();

    public async Task<List<AnimalSyncDto>> Push(List<AnimalSyncDto> lote)
    {
        if (lote.Any(a => a.Id == Guid.Empty || a.UpdatedAtMs <= 0 ||
            string.IsNullOrWhiteSpace(a.IdFincaActual) || string.IsNullOrWhiteSpace(a.CodigoInterno) ||
            string.IsNullOrWhiteSpace(a.Sexo) || string.IsNullOrWhiteSpace(a.Categoria) ||
            string.IsNullOrWhiteSpace(a.PrecisionFechaNacimiento)) ||
            lote.Select(a => a.Id).Distinct().Count() != lote.Count)
            throw new ArgumentException("Lote inválido o con UUID repetidos.");
        // SERIALIZABLE evita que dos escrituras concurrentes sobrescriban un valor más nuevo.
        await using var tx = await db.Database.BeginTransactionAsync(System.Data.IsolationLevel.Serializable);
        var result = new List<AnimalSyncDto>();
        foreach (var dto in lote)
        {
            var actual = await db.Animales.FindAsync(dto.Id);
            if (actual is null) { actual = new AnimalCentral { Id = dto.Id }; actual.Apply(dto); db.Animales.Add(actual); }
            else if (dto.UpdatedAtMs > actual.UpdatedAtMs) actual.Apply(dto);
            result.Add(actual.ToDto()); // La versión ganadora confirma cada registro individualmente.
        }
        await db.SaveChangesAsync();
        await tx.CommitAsync();
        return result;
    }
}

[NonController]
[Route("api/sync/animales")]
public class SyncController(ISyncRepository repo) : ControllerBase
{
    [HttpGet("pull")]
    public async Task<ActionResult<List<AnimalSyncDto>>> Pull([FromQuery] long since = 0) => Ok(await repo.Pull(since));
    [HttpPost("push")]
    public async Task<ActionResult<List<AnimalSyncDto>>> Push([FromBody] List<AnimalSyncDto> lote)
    {
        try { return Ok(await repo.Push(lote)); }
        catch (ArgumentException e) { return BadRequest(e.Message); }
    }
}
