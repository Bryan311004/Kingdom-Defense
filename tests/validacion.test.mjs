import test from 'node:test';
import assert from 'node:assert/strict';
import { validarPuntuacion, formatearRanking } from '../supabase/functions/ranking/validacion.ts';

const base = () => ({ nombre: 'Jugador Uno', id_partida: 'a5e021d5-09d3-4d1f-93fe-9cb64e5121be', puntuacion: 120, ronda: 3, vida: 28, victoria: false });
const valido = (p) => validarPuntuacion(p).ok;

test('P-01 puntuación válida', () => { assert.equal(valido(base()), true); });
test('P-02 alias recortado y normalizado', () => { const p=base(); p.nombre='  Ana  '; assert.deepEqual(validarPuntuacion(p), {ok:true, datos:{...p,nombre:'Ana'}}); });
test('P-03 alias vacío rechazado', () => { const p=base(); p.nombre='   '; assert.equal(valido(p), false); });
test('P-04 alias de más de 24 rechazado', () => { const p=base(); p.nombre='X'.repeat(25); assert.equal(valido(p), false); });
test('P-05 alias con etiquetas rechazado', () => { const p=base(); p.nombre='<script>'; assert.equal(valido(p), false); });
test('P-06 puntuación negativa rechazada', () => { const p=base(); p.puntuacion=-1; assert.equal(valido(p), false); });
test('P-07 puntuación no numérica rechazada', () => { const p=base(); p.puntuacion='500'; assert.equal(valido(p), false); });
test('P-08 puntuación fraccionaria rechazada', () => { const p=base(); p.puntuacion=14.3; assert.equal(valido(p), false); });
test('P-09 puntuación fuera de límite rechazada', () => { const p=base(); p.puntuacion=100001; assert.equal(valido(p), false); });
test('P-10 UUID inválido rechazado', () => { const p=base(); p.id_partida='no-uuid'; assert.equal(valido(p), false); });
test('P-11 ronda cero rechazada', () => { const p=base(); p.ronda=0; assert.equal(valido(p), false); });
test('P-12 ronda máxima aceptada', () => { const p=base(); p.ronda=30; assert.equal(valido(p), true); });
test('P-13 vida fuera de rango rechazada', () => { const p=base(); p.vida=51; assert.equal(valido(p), false); });
test('P-14 tipo victoria validado', () => { const p=base(); p.victoria='false'; assert.equal(valido(p), false); });
test('P-15 carga no objeto rechazada', () => { assert.equal(valido(null), false); assert.equal(valido([]), false); });
test('P-16 alias con caracteres españoles aceptado', () => { const p=base(); p.nombre='Muñoz_2'; assert.equal(valido(p), true); });
test('P-17 transformación de ranking compatible con Godot', () => {
 const registros=[{id_partida:'abc',puntuacion:120,nivel_alcanzado:3,vida:28,victoria:false,fecha_partida:'2026-11-23',jugadores:{id_jugador:'xyz',alias:'Ana'}}];
 assert.deepEqual(formatearRanking(registros), [{id_jugador:'xyz',nombre:'Ana',id_partida:'abc',puntuacion:120,ronda:3,vida:28,victoria:false,creado_en:'2026-11-23'}]);
});
test('P-18 relación embebida como arreglo', () => {
 const resultado=formatearRanking([{id_partida:'abc',puntuacion:0,nivel_alcanzado:1,vida:50,victoria:false,fecha_partida:'2026-11-23',jugadores:[{id_jugador:'j1',alias:'Carlos'}]}]);
 assert.equal(resultado[0].nombre, 'Carlos');
});
