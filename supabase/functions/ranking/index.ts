// Kingdom Defense - APARTADOS 9/10. API pública HTTPS, secreto solo en servidor.
// Crear tablas con migracion_09_jugadores_partidas.sql antes de desplegar.
import { createClient } from "npm:@supabase/supabase-js@2";
import { validarPuntuacion, formatearRanking } from "./validacion.ts";

const cabeceras = { "content-type": "application/json; charset=utf-8", "cache-control": "no-store" };
const responder = (datos: unknown, estado = 200) => new Response(JSON.stringify(datos), { status: estado, headers: cabeceras });
const url = Deno.env.get("SUPABASE_URL") ?? "";
const clave = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY") ?? "";

Deno.serve(async (solicitud) => {
  try {
    if (solicitud.method !== "GET" && solicitud.method !== "POST") return responder({ error: "Método no permitido" }, 405);
    if (!url || !clave) return responder({ error: "Servicio temporalmente no disponible" }, 503);
    const db = createClient(url, clave, { auth: { persistSession: false, autoRefreshToken: false } });

    if (solicitud.method === "GET") {
      const { data, error } = await db.from("partidas")
        .select("id_partida,puntuacion,nivel_alcanzado,vida,victoria,fecha_partida,jugadores!inner(id_jugador,alias)")
        .order("puntuacion", { ascending: false })
        .order("fecha_partida", { ascending: true })
        .limit(10);
      if (error) {
        console.error("Error de consulta:", error.code);
        return responder({ error: "No fue posible consultar el ranking" }, 500);
      }
      return responder({ ranking: formatearRanking((data ?? []) as Array<Record<string, unknown>>) });
    }

    if (!(solicitud.headers.get("content-type") ?? "").toLowerCase().includes("application/json")) {
      return responder({ error: "Se requiere application/json" }, 415);
    }
    if (Number(solicitud.headers.get("content-length") ?? "0") > 2048) return responder({ error: "Solicitud demasiado grande" }, 413);
    let cuerpo: unknown;
    try {
      const texto = await solicitud.text();
      if (new TextEncoder().encode(texto).length > 2048) return responder({ error: "Solicitud demasiado grande" }, 413);
      cuerpo = JSON.parse(texto);
    } catch {
      return responder({ error: "JSON inválido" }, 400);
    }
    const validacion = validarPuntuacion(cuerpo);
    if (!validacion.ok) return responder({ error: validacion.error }, 400);
    const p = validacion.datos;
    const { data, error } = await db.rpc("registrar_partida", {
      p_alias: p.nombre,
      p_id_partida: p.id_partida,
      p_puntuacion: p.puntuacion,
      p_ronda: p.ronda,
      p_vida: p.vida,
      p_victoria: p.victoria,
    });
    if (error) {
      console.error("Error de registro:", error.code);
      if (error.code === "23505") return responder({ error: "ID de partida usado con datos diferentes" }, 409);
      if (error.code === "22023" || error.code === "23514") return responder({ error: "Datos fuera de rango" }, 400);
      return responder({ error: "No fue posible guardar la puntuación" }, 500);
    }
    const registro = Array.isArray(data) ? data[0] : data;
    return responder({ guardado: true, duplicado: registro?.insertada === false,
      id_jugador: registro?.jugador_id, id_partida: registro?.partida_id }, registro?.insertada === false ? 200 : 201);
  } catch (error) {
    console.error("Error inesperado de ranking:", error instanceof Error ? error.name : "desconocido");
    return responder({ error: "Error temporal del servicio" }, 500);
  }
});
