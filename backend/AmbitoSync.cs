using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Storage;
using Npgsql;

namespace OfflineAnimales;

public sealed class AccesoFincaException : Exception;

public sealed class AmbitoSync
{
    public Guid Usuario { get; private set; }
    public Guid Finca { get; private set; }

    internal void Establecer(Guid usuario, Guid finca) => (Usuario, Finca) = (usuario, finca);

    internal async Task<bool> Aplicar(GanadoContext db, IDbContextTransaction tx,
        string[] tablas, bool escritura, CancellationToken ct)
    {
        if (Usuario == Guid.Empty || Finca == Guid.Empty) throw new AccesoFincaException();
        await using var cmd = (NpgsqlCommand)db.Database.GetDbConnection().CreateCommand();
        cmd.Transaction = (NpgsqlTransaction)tx.GetDbTransaction();
        cmd.CommandText = """
            SELECT pg_catalog.pg_has_role(current_user, 'ganado_sync', 'USAGE')
                AND NOT EXISTS (
                    SELECT 1 FROM unnest(@tablas) AS t(nombre)
                    WHERE NOT COALESCE(pg_catalog.row_security_active(
                        pg_catalog.to_regclass('public.sync_' || t.nombre)), false))
            """;
        cmd.Parameters.AddWithValue("tablas", tablas);
        if ((bool?)await cmd.ExecuteScalarAsync(ct) != true)
            throw new InvalidOperationException("La API requiere un rol con aislamiento RLS activo en todas las tablas.");

        cmd.CommandText = """
            SELECT pg_catalog.set_config('ganado.usuario', @usuario, true),
                   pg_catalog.set_config('ganado.finca', @finca, true),
                   pg_catalog.set_config('search_path', 'pg_catalog, public, pg_temp', true)
            """;
        cmd.Parameters.AddWithValue("usuario", Usuario.ToString());
        cmd.Parameters.AddWithValue("finca", Finca.ToString());
        await cmd.ExecuteNonQueryAsync(ct);

        cmd.CommandText = """
            SELECT public.ganado_permite(@id, false), public.ganado_permite(@id, true)
            """;
        cmd.Parameters.AddWithValue("id", Finca);
        await using var resultado = await cmd.ExecuteReaderAsync(ct);
        if (!await resultado.ReadAsync(ct) || resultado.IsDBNull(0) || !resultado.GetBoolean(0) ||
            (escritura && !resultado.GetBoolean(1)))
            throw new AccesoFincaException();
        return resultado.GetBoolean(1);
    }
}
