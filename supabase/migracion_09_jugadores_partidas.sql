-- KINGDOM DEFENSE - APARTADO 9: MIGRACION SEGURA A JUGADORES (1) - (N) PARTIDAS
-- Ejecutar UNA VEZ (tambien se puede repetir) en Supabase > SQL Editor.
-- NO elimina la tabla puntuaciones existente; copia sus registros al nuevo modelo.
-- Antes de ejecutar, exportar puntuaciones como CSV desde Table Editor.
BEGIN;

CREATE TABLE IF NOT EXISTS public.jugadores (
    id_jugador uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    alias varchar(24) NOT NULL CHECK (char_length(btrim(alias)) BETWEEN 1 AND 24),
    alias_clave text GENERATED ALWAYS AS (lower(btrim(alias))) STORED UNIQUE,
    fecha_registro timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS public.partidas (
    id_partida uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    id_jugador uuid NOT NULL REFERENCES public.jugadores(id_jugador),
    puntuacion integer NOT NULL CHECK (puntuacion BETWEEN 0 AND 100000),
    nivel_alcanzado smallint NOT NULL CHECK (nivel_alcanzado BETWEEN 1 AND 30),
    vida smallint NOT NULL CHECK (vida BETWEEN 0 AND 50),
    victoria boolean NOT NULL DEFAULT false,
    fecha_partida timestamptz NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS partidas_top_idx
    ON public.partidas(puntuacion DESC, fecha_partida ASC);
CREATE INDEX IF NOT EXISTS partidas_jugador_fecha_idx
    ON public.partidas(id_jugador, fecha_partida DESC);

-- Preservar todos los nombres previamente registrados. Variantes de mayusculas
-- y minusculas del mismo alias se consideran un solo jugador.
INSERT INTO public.jugadores(alias)
SELECT DISTINCT ON (lower(btrim(nombre))) btrim(nombre)
FROM public.puntuaciones
ORDER BY lower(btrim(nombre)), id
ON CONFLICT (alias_clave) DO NOTHING;

-- Importar las partidas antiguas con un UUID determinista por ID legado.
-- Esto evita duplicarlas si la migracion se ejecuta dos veces.
INSERT INTO public.partidas
    (id_partida, id_jugador, puntuacion, nivel_alcanzado, vida, victoria, fecha_partida)
SELECT md5('kingdom-defense-legado:' || p.id::text)::uuid,
       j.id_jugador, p.puntuacion, p.ronda, p.vida, p.victoria, p.creado_en
FROM public.puntuaciones p
JOIN public.jugadores j ON j.alias_clave = lower(btrim(p.nombre))
ON CONFLICT (id_partida) DO NOTHING;

-- Registrar jugador y partida en una sola transaccion; los reintentos del
-- mismo id_partida devuelven el mismo registro sin sumar una segunda partida.
CREATE OR REPLACE FUNCTION public.registrar_partida(
    p_alias text,
    p_id_partida uuid,
    p_puntuacion integer,
    p_ronda integer,
    p_vida integer,
    p_victoria boolean
)
RETURNS TABLE (jugador_id uuid, partida_id uuid, insertada boolean)
LANGUAGE plpgsql
SECURITY INVOKER
SET search_path = public
AS $$
DECLARE
    v_jugador uuid;
    v_insertada uuid;
    v_existente public.partidas%ROWTYPE;
BEGIN
    IF p_alias IS NULL OR char_length(btrim(p_alias)) NOT BETWEEN 1 AND 24
       OR p_id_partida IS NULL
       OR p_puntuacion IS NULL OR p_puntuacion NOT BETWEEN 0 AND 100000
       OR p_ronda IS NULL OR p_ronda NOT BETWEEN 1 AND 30
       OR p_vida IS NULL OR p_vida NOT BETWEEN 0 AND 50
       OR p_victoria IS NULL THEN
        RAISE EXCEPTION 'Datos de partida invalidos' USING ERRCODE = '22023';
    END IF;

    INSERT INTO public.jugadores(alias)
    VALUES (btrim(p_alias))
    ON CONFLICT (alias_clave) DO UPDATE SET alias = EXCLUDED.alias
    RETURNING id_jugador INTO v_jugador;

    INSERT INTO public.partidas(id_partida, id_jugador, puntuacion,
                                nivel_alcanzado, vida, victoria)
    VALUES(p_id_partida, v_jugador, p_puntuacion, p_ronda, p_vida, p_victoria)
    ON CONFLICT (id_partida) DO NOTHING
    RETURNING id_partida INTO v_insertada;

    IF v_insertada IS NULL THEN
        SELECT * INTO v_existente FROM public.partidas WHERE id_partida = p_id_partida;
        IF NOT FOUND OR v_existente.id_jugador <> v_jugador OR
           v_existente.puntuacion <> p_puntuacion OR
           v_existente.nivel_alcanzado <> p_ronda OR
           v_existente.vida <> p_vida OR
           v_existente.victoria <> p_victoria THEN
            RAISE EXCEPTION 'Identificador de partida ya utilizado para otros datos'
                USING ERRCODE = '23505';
        END IF;
        RETURN QUERY SELECT v_jugador, p_id_partida, false;
    ELSE
        RETURN QUERY SELECT v_jugador, v_insertada, true;
    END IF;
END;
$$;

-- Asegurar que los clientes no acceden directamente a estas tablas.
ALTER TABLE public.jugadores ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.partidas ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public.jugadores, public.partidas FROM anon, authenticated;
REVOKE ALL ON FUNCTION public.registrar_partida(text, uuid, integer, integer, integer, boolean)
    FROM PUBLIC, anon, authenticated;

-- Permisos explicitos para el rol del servidor: en proyectos con
-- 'Automatically expose new tables' deshabilitado hacen falta estos GRANT.
GRANT USAGE ON SCHEMA public TO service_role;
GRANT SELECT, INSERT, UPDATE ON public.jugadores TO service_role;
GRANT SELECT, INSERT ON public.partidas TO service_role;
GRANT EXECUTE ON FUNCTION public.registrar_partida(text, uuid, integer, integer, integer, boolean)
    TO service_role;
COMMIT;

-- Comprobacion manual, DESPUES de ejecutar:
-- SELECT count(*) FROM public.jugadores;
-- SELECT count(*) FROM public.partidas;
-- SELECT j.alias, p.puntuacion, p.nivel_alcanzado, p.fecha_partida
-- FROM public.partidas p JOIN public.jugadores j USING (id_jugador)
-- ORDER BY p.puntuacion DESC, p.fecha_partida ASC LIMIT 10;
