using System.Data;
using System.Text.Json;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Storage;
using Npgsql;
using NpgsqlTypes;

namespace OfflineAnimales;

public sealed class ConflictoAnimalException(Guid id) : Exception("El animal cambió en el servidor.")
{
    public Guid Id { get; } = id;
}

public interface IConsultaRelacional
{
    Task<bool> PuedeEscribir(CancellationToken cancelacion);
    Task<Dictionary<string, List<Dictionary<string, object?>>>> ObtenerInstantanea(CancellationToken cancelacion);
    Task Enviar(Dictionary<string, List<Dictionary<string, JsonElement>>> lote, CancellationToken cancelacion);
}

/// Consulta consistente de las seis tablas. No modifica los registros.
public sealed class ConsultaRelacional(GanadoContext db, AmbitoSync ambito) : IConsultaRelacional
{
    private static readonly string[] Tablas =
    ["fincas", "usuarios", "asignaciones_finca", "animales", "eventos_reproductivos", "movimientos_inventario", "jornadas_sanitarias", "atenciones_animal", "ordenos", "evidencias_fotograficas"];

    private static readonly Dictionary<string, string[]> Columnas = new()
    {
        ["fincas"] = ["id", "nombre", "municipio", "comunidad", "descripcion", "updated_at_ms", "is_deleted"],
        ["usuarios"] = ["id", "nombre", "apellido", "telefono", "estado", "rol_general", "updated_at_ms", "is_deleted"],
        ["asignaciones_finca"] = ["id", "id_finca", "id_usuario", "rol_en_finca", "fecha_asignacion_ms", "estado", "updated_at_ms", "is_deleted"],
        ["animales"] = ["id", "id_finca_actual", "id_parto_origen", "codigo_interno", "nombre", "arete", "sexo", "categoria", "fecha_nacimiento_ms", "precision_fecha_nacimiento", "updated_at_ms", "is_deleted"],
        ["eventos_reproductivos"] = ["id", "id_hembra", "id_finca", "id_usuario_responsable", "tipo_evento", "fecha_evento_ms", "precision_fecha", "fecha_probable_parto_ms", "observaciones", "updated_at_ms", "is_deleted"],
        ["movimientos_inventario"] = ["id", "id_animal", "id_finca_origen", "id_finca_destino", "id_usuario_responsable", "tipo_movimiento", "fecha_movimiento_ms", "observaciones", "updated_at_ms", "is_deleted"],
        ["jornadas_sanitarias"] = ["id", "id_finca", "id_usuario_responsable", "tipo_atencion", "fecha_jornada_ms", "motivo", "observaciones", "updated_at_ms", "is_deleted"],
        ["atenciones_animal"] = ["id", "id_jornada", "id_animal", "estado_atencion", "fecha_realizacion_ms", "producto", "responsable_aplicacion", "fecha_proxima_indicada_ms", "observaciones", "updated_at_ms", "is_deleted"],
        ["ordenos"] = ["id", "id_vaca", "id_finca", "id_usuario_responsable", "fecha_ms", "turno", "litros", "observaciones", "updated_at_ms", "is_deleted"],
        ["evidencias_fotograficas"] = ["id", "id_animal", "id_atencion", "fecha_captura_ms", "descripcion", "contenido_base64", "updated_at_ms", "is_deleted"]
    };

    public async Task Enviar(Dictionary<string, List<Dictionary<string, JsonElement>>> lote, CancellationToken cancelacion)
    {
        if (lote.Keys.Any(k => !Columnas.ContainsKey(k))) throw new ArgumentException("Entidad desconocida.");
        await using var tx = await db.Database.BeginTransactionAsync(IsolationLevel.Serializable, cancelacion);
        await ambito.Aplicar(db, tx, Tablas, escritura: true, cancelacion);
        var versiones = new Dictionary<Guid, (long? Base, long? Anterior)>();
        var historialesModificados = new HashSet<Guid>();
        foreach (var tabla in Tablas)
        {
            if (!lote.TryGetValue(tabla, out var filas)) continue;
            if (filas.Count > 0 && tabla is "fincas" or "usuarios" or "asignaciones_finca")
                throw new AccesoFincaException();
            var columnas = Columnas[tabla];
            var ids = new HashSet<Guid>();
            foreach (var fila in filas)
            {
                if (fila.Count != columnas.Length + (tabla == "animales" ? 1 : 0) || columnas.Any(c => !fila.ContainsKey(c)) ||
                    (tabla == "animales" && (!fila.TryGetValue("version_base", out var versionBase) || (versionBase.ValueKind != JsonValueKind.Null && (versionBase.ValueKind != JsonValueKind.Number || !versionBase.TryGetInt64(out _))))) ||
                    !Guid.TryParse(fila["id"].ToString(), out var id) || id == Guid.Empty || !ids.Add(id))
                    throw new ArgumentException("Campos inválidos o identificador duplicado.");
                if (tabla == "evidencias_fotograficas" && !fila["is_deleted"].GetBoolean())
                {
                    var contenido = fila["contenido_base64"].GetString();
                    if (string.IsNullOrEmpty(contenido) || contenido.Length > 7 * 1024 * 1024)
                        throw new ArgumentException("Fotografía inválida o demasiado grande.");
                    try { if (Convert.FromBase64String(contenido).Length > 5 * 1024 * 1024) throw new ArgumentException("Fotografía demasiado grande."); }
                    catch (FormatException) { throw new ArgumentException("Fotografía inválida."); }
                }
                await using var cmd = (NpgsqlCommand)db.Database.GetDbConnection().CreateCommand();
                cmd.Transaction = (NpgsqlTransaction)tx.GetDbTransaction();
                var nombres = string.Join(",", columnas);
                var parametros = string.Join(",", columnas.Select(c => "@" + c));
                var actualizaciones = string.Join(",", columnas.Where(c => c != "id").Select(c => $"{c}=EXCLUDED.{c}"));
                cmd.CommandText = $"INSERT INTO sync_{tabla} ({nombres}) VALUES ({parametros}) ON CONFLICT (id) DO UPDATE SET {actualizaciones} WHERE sync_{tabla}.updated_at_ms < EXCLUDED.updated_at_ms";
                if (tabla == "animales")
                {
                    await using var consultarVersion = (NpgsqlCommand)db.Database.GetDbConnection().CreateCommand();
                    consultarVersion.Transaction = cmd.Transaction;
                    consultarVersion.CommandText = "SELECT version FROM sync_animales WHERE id = @id";
                    consultarVersion.Parameters.AddWithValue("id", id);
                    var anterior = (long?)await consultarVersion.ExecuteScalarAsync(cancelacion);
                    var baseVersion = fila["version_base"];
                    versiones[id] = (baseVersion.ValueKind == JsonValueKind.Null ? null : baseVersion.GetInt64(), anterior);
                    var datos = columnas.Where(c => c != "id" && c != "updated_at_ms").ToArray();
                    var iguales = string.Join(" AND ", datos.Select(c => $"sync_animales.{c} IS NOT DISTINCT FROM EXCLUDED.{c}"));
                    cmd.CommandText = $"INSERT INTO sync_animales ({nombres}) VALUES ({parametros}) ON CONFLICT (id) DO UPDATE SET {actualizaciones}, version = CASE WHEN {iguales} THEN sync_animales.version ELSE sync_animales.version + 1 END WHERE ({iguales}) OR sync_animales.version = @version_base";
                    cmd.Parameters.AddWithValue("version_base", NpgsqlDbType.Bigint, baseVersion.ValueKind == JsonValueKind.Null ? DBNull.Value : baseVersion.GetInt64());
                }
                if (tabla == "movimientos_inventario")
                {
                    var distintos = string.Join(" OR ", columnas.Where(c => c != "id" && c != "updated_at_ms")
                        .Select(c => $"sync_movimientos_inventario.{c} IS DISTINCT FROM EXCLUDED.{c}"));
                    var cambiosMovimiento = string.Join(",", columnas.Where(c => c != "id").Select(c => c == "updated_at_ms"
                        ? "updated_at_ms=GREATEST(EXCLUDED.updated_at_ms, sync_movimientos_inventario.updated_at_ms + 1)"
                        : $"{c}=EXCLUDED.{c}"));
                    cmd.CommandText = $"INSERT INTO sync_movimientos_inventario ({nombres}) VALUES ({parametros}) ON CONFLICT (id) DO UPDATE SET {cambiosMovimiento} WHERE {distintos}";
                }
                foreach (var col in columnas)
                {
                    var valor = fila[col];
                    var tipo = col == "id" || col.StartsWith("id_") ? NpgsqlDbType.Uuid :
                        col.EndsWith("_ms") ? NpgsqlDbType.Bigint : col == "is_deleted" ? NpgsqlDbType.Boolean : col == "litros" ? NpgsqlDbType.Double : NpgsqlDbType.Text;
                    object? dato = valor.ValueKind == JsonValueKind.Null ? null : tipo switch
                    {
                        NpgsqlDbType.Uuid => Guid.Parse(valor.GetString()!),
                        NpgsqlDbType.Bigint => valor.GetInt64(),
                        NpgsqlDbType.Boolean => valor.GetBoolean(),
                        NpgsqlDbType.Double => valor.GetDouble(),
                        _ => valor.GetString()
                    };
                    cmd.Parameters.AddWithValue(col, tipo, dato ?? DBNull.Value);
                }
                var modificados = await cmd.ExecuteNonQueryAsync(cancelacion);
                if (tabla == "animales" && modificados == 0)
                    throw new ConflictoAnimalException(id);
                if (tabla == "movimientos_inventario" && modificados != 0)
                {
                    var idAnimal = Guid.Parse(fila["id_animal"].GetString()!);
                    if (!versiones.TryGetValue(idAnimal, out var version))
                        throw new ArgumentException("Envía la ficha y su versión junto con sus movimientos.");
                    if (version.Base != version.Anterior)
                        throw new ConflictoAnimalException(idAnimal);
                    historialesModificados.Add(idAnimal);
                }
            }
        }
        foreach (var id in historialesModificados)
        {
            if (versiones[id].Anterior is null) continue;
            await using var versionar = (NpgsqlCommand)db.Database.GetDbConnection().CreateCommand();
            versionar.Transaction = (NpgsqlTransaction)tx.GetDbTransaction();
            versionar.CommandText = "UPDATE sync_animales SET version = version + 1 WHERE id = @id";
            versionar.Parameters.AddWithValue("id", id);
            await versionar.ExecuteNonQueryAsync(cancelacion);
        }
        await using (var validar = db.Database.GetDbConnection().CreateCommand())
        {
            validar.Transaction = tx.GetDbTransaction();
            validar.CommandText = """
                WITH movimientos AS (
                  SELECT m.*,
                    row_number() OVER (PARTITION BY id_animal ORDER BY fecha_movimiento_ms, id) AS n,
                    lag(fecha_movimiento_ms) OVER (PARTITION BY id_animal ORDER BY fecha_movimiento_ms, id) AS fecha_anterior,
                    lag(tipo_movimiento) OVER (PARTITION BY id_animal ORDER BY fecha_movimiento_ms, id) AS tipo_anterior,
                    lag(COALESCE(id_finca_destino,id_finca_origen)) OVER (PARTITION BY id_animal ORDER BY fecha_movimiento_ms, id) AS finca_anterior
                  FROM sync_movimientos_inventario m WHERE NOT is_deleted
                )
                SELECT EXISTS (
                  SELECT 1 FROM sync_animales a WHERE NOT a.is_deleted AND NOT EXISTS
                    (SELECT 1 FROM movimientos m WHERE m.id_animal = a.id)
                  UNION ALL
                  SELECT 1 FROM movimientos m JOIN sync_animales a ON a.id=m.id_animal
                  WHERE NOT a.is_deleted AND (
                    (m.n=1 AND (m.tipo_movimiento NOT IN ('altaInicial','compra','nacimiento') OR m.id_finca_origen IS NOT NULL OR m.id_finca_destino IS NULL)) OR
                    (m.n>1 AND (m.fecha_movimiento_ms <= m.fecha_anterior OR m.tipo_anterior IN ('venta','muerte') OR m.id_finca_origen IS DISTINCT FROM m.finca_anterior OR
                       NOT ((m.tipo_movimiento='traslado' AND m.id_finca_destino IS NOT NULL AND m.id_finca_destino<>m.id_finca_origen) OR
                            (m.tipo_movimiento IN ('venta','muerte') AND m.id_finca_destino IS NULL))))
                  )
                  UNION ALL
                  SELECT 1 FROM sync_animales a JOIN LATERAL
                    (SELECT * FROM movimientos m WHERE m.id_animal=a.id ORDER BY m.fecha_movimiento_ms DESC,m.id DESC LIMIT 1) m ON true
                  WHERE NOT a.is_deleted AND a.id_finca_actual IS DISTINCT FROM COALESCE(m.id_finca_destino,m.id_finca_origen)
                  UNION ALL
                  SELECT 1 FROM sync_animales a JOIN movimientos ingreso ON ingreso.id_animal=a.id AND ingreso.n=1
                  LEFT JOIN sync_eventos_reproductivos parto ON parto.id=a.id_parto_origen
                  WHERE NOT a.is_deleted AND (
                    (a.fecha_nacimiento_ms IS NOT NULL AND EXISTS
                      (SELECT 1 FROM movimientos m WHERE m.id_animal=a.id AND m.fecha_movimiento_ms<a.fecha_nacimiento_ms)) OR
                    (ingreso.tipo_movimiento='nacimiento' AND (
                      parto.id IS NULL OR parto.is_deleted OR lower(trim(parto.tipo_evento))<>'parto' OR
                      parto.id_hembra=a.id OR parto.id_finca IS DISTINCT FROM ingreso.id_finca_destino OR
                      a.fecha_nacimiento_ms IS NULL OR
                      (to_timestamp(parto.fecha_evento_ms / 1000.0) AT TIME ZONE 'UTC')::date <>
                      (to_timestamp(a.fecha_nacimiento_ms / 1000.0) AT TIME ZONE 'UTC')::date)) OR
                    (ingreso.tipo_movimiento<>'nacimiento' AND a.id_parto_origen IS NOT NULL)
                  )
                  UNION ALL
                  SELECT 1 FROM sync_eventos_reproductivos e
                  LEFT JOIN LATERAL (
                    SELECT m.tipo_movimiento,m.id_finca_destino FROM movimientos m
                    WHERE m.id_animal=e.id_hembra AND m.fecha_movimiento_ms<=e.fecha_evento_ms
                    ORDER BY m.fecha_movimiento_ms DESC,m.id DESC LIMIT 1
                  ) m ON true
                  WHERE NOT e.is_deleted AND (m.tipo_movimiento IS NULL OR m.tipo_movimiento IN ('venta','muerte') OR
                    m.id_finca_destino IS DISTINCT FROM e.id_finca)
                )
                """;
            if ((bool)(await validar.ExecuteScalarAsync(cancelacion))!)
                throw new ArgumentException("El lote deja un historial de inventario inconsistente.");
        }
        await tx.CommitAsync(cancelacion);
    }

    public async Task<Dictionary<string, List<Dictionary<string, object?>>>> ObtenerInstantanea(CancellationToken cancelacion)
    {
        await using var tx = await db.Database.BeginTransactionAsync(IsolationLevel.RepeatableRead, cancelacion);
        await ambito.Aplicar(db, tx, Tablas, escritura: false, cancelacion);
        var resultado = new Dictionary<string, List<Dictionary<string, object?>>>();
        foreach (var tabla in Tablas)
        {
            await using var comando = db.Database.GetDbConnection().CreateCommand();
            comando.Transaction = tx.GetDbTransaction();
            // El nombre siempre procede de Tablas, nunca de una entrada HTTP.
            var columnas = string.Join(",", Columnas[tabla]);
            if (tabla == "animales") columnas += ",version";
            comando.CommandText = $"SELECT {columnas} FROM public.sync_{tabla} ORDER BY id";
            await using var lector = await comando.ExecuteReaderAsync(cancelacion);
            var filas = new List<Dictionary<string, object?>>();
            while (await lector.ReadAsync(cancelacion))
            {
                var fila = new Dictionary<string, object?>();
                for (var i = 0; i < lector.FieldCount; i++)
                    fila[lector.GetName(i)] = await lector.IsDBNullAsync(i, cancelacion) ? null : lector.GetValue(i);
                filas.Add(fila);
            }
            resultado[tabla] = filas;
        }
        await tx.CommitAsync(cancelacion);
        return resultado;
    }

    public async Task<bool> PuedeEscribir(CancellationToken cancelacion)
    {
        await using var tx = await db.Database.BeginTransactionAsync(IsolationLevel.RepeatableRead, cancelacion);
        return await ambito.Aplicar(db, tx, Tablas, escritura: false, cancelacion);
    }
}

[ApiController]
[Route("api/sync/relacional")]
public sealed class ConsultaRelacionalController(IConsultaRelacional consulta, AmbitoSync ambito) : ControllerBase
{
    [HttpGet("contexto")]
    public async Task<IActionResult> Contexto(CancellationToken cancelacion)
    {
        try
        {
            var puedeEscribir = await consulta.PuedeEscribir(cancelacion);
            return Ok(new { usuario = ambito.Usuario, finca = ambito.Finca, puedeEscribir });
        }
        catch (AccesoFincaException) { return StatusCode(403); }
    }

    [HttpGet("pull")]
    public async Task<IActionResult> Pull(CancellationToken cancelacion)
    {
        try { return Ok(await consulta.ObtenerInstantanea(cancelacion)); }
        catch (AccesoFincaException) { return StatusCode(403); }
    }

    [HttpPost("push")]
    public async Task<IActionResult> Push([FromBody] Dictionary<string, List<Dictionary<string, JsonElement>>> lote, CancellationToken cancelacion)
    {
        for (var intento = 0; ; intento++)
        {
            try { await consulta.Enviar(lote, cancelacion); return Ok(await consulta.ObtenerInstantanea(cancelacion)); }
            catch (PostgresException e) when (e.SqlState == PostgresErrorCodes.SerializationFailure && intento < 2) { }
            catch (ConflictoAnimalException e) { return Conflict(new { codigo = "conflicto_animal", id = e.Id, error = e.Message }); }
            catch (AccesoFincaException) { return StatusCode(403); }
            catch (PostgresException e) when (e.SqlState is PostgresErrorCodes.InsufficientPrivilege
                or PostgresErrorCodes.ForeignKeyViolation or PostgresErrorCodes.UniqueViolation
                or PostgresErrorCodes.CheckViolation) { return StatusCode(403); }
            catch (ArgumentException e) { return BadRequest(new { error = e.Message }); }
        }
    }
}
