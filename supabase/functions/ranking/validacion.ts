// Lógica pura para poder probar los datos sin acceso a Supabase.
export type Puntuacion = {
  nombre: string;
  id_partida: string;
  puntuacion: number;
  ronda: number;
  vida: number;
  victoria: boolean;
};

const uuidRE = /^[0-9a-f]{8}-[0-9a-f]{4}-[1-8][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i;
const caracteresNombre = /^[\p{L}\p{N} _.-]+$/u;

export function validarPuntuacion(valor: unknown): { ok: true; datos: Puntuacion } | { ok: false; error: string } {
  if (valor === null || typeof valor !== "object" || Array.isArray(valor)) {
    return { ok: false, error: "El cuerpo debe ser un objeto JSON" };
  }
  const body = valor as Record<string, unknown>;
  const nombre = typeof body.nombre === "string" ? body.nombre.trim() : "";
  if (nombre.length < 1 || nombre.length > 24 || !caracteresNombre.test(nombre)) {
    return { ok: false, error: "Alias inválido (1 a 24 caracteres)" };
  }
  if (typeof body.id_partida !== "string" || !uuidRE.test(body.id_partida)) {
    return { ok: false, error: "Identificador de partida inválido" };
  }
  if (typeof body.puntuacion !== "number" || !Number.isInteger(body.puntuacion) || body.puntuacion < 0 || body.puntuacion > 100000) {
    return { ok: false, error: "Puntuación inválida" };
  }
  if (typeof body.ronda !== "number" || !Number.isInteger(body.ronda) || body.ronda < 1 || body.ronda > 30) {
    return { ok: false, error: "Ronda inválida" };
  }
  if (typeof body.vida !== "number" || !Number.isInteger(body.vida) || body.vida < 0 || body.vida > 50) {
    return { ok: false, error: "Vida inválida" };
  }
  if (typeof body.victoria !== "boolean") {
    return { ok: false, error: "Resultado de partida inválido" };
  }
  return { ok: true, datos: { nombre, id_partida: body.id_partida, puntuacion: body.puntuacion, ronda: body.ronda, vida: body.vida, victoria: body.victoria } };
}

export function formatearRanking(registros: Array<Record<string, unknown>>): Array<Record<string, unknown>> {
  return registros.map((registro) => {
    const asociado = Array.isArray(registro.jugadores) ? registro.jugadores[0] : registro.jugadores;
    const jugador = (asociado ?? {}) as Record<string, unknown>;
    return {
      id_jugador: jugador.id_jugador,
      nombre: jugador.alias,  // Mantener la clave que espera la interfaz de Godot
      id_partida: registro.id_partida,
      puntuacion: registro.puntuacion,
      ronda: registro.nivel_alcanzado,
      vida: registro.vida,
      victoria: registro.victoria,
      creado_en: registro.fecha_partida,
    };
  });
}
