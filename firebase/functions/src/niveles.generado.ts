/**
 * GENERATED FILE - DO NOT EDIT.
 *
 * Derived from lib/dominio/suscripcion/niveles.dart, which is the single
 * source of truth the constitution requires. Regenerate with:
 *
 *   node firebase/functions/tools/generar_niveles.js
 *
 * A figure changed in the Dart without regenerating fails
 * firebase/functions/test/niveles_derivados.test.js, so this file cannot
 * disagree with its source: it has no figures of its own.
 *
 * The server needs these because it decides what to charge and whether a place
 * is left, and neither may ever come from the client - a client could send a
 * price of one peso.
 */

export interface NivelDelServidor {
  clave: string;
  nombre: string;
  precioAlMes: number;
  precioAlAno: number;
  videosAlMes: number;
  encuentrosAlMes: number;
  plazas: number | null;
}

export const niveles: Record<string, NivelDelServidor> = {
  gratis: {
    clave: 'gratis',
    nombre: 'Gratis',
    precioAlMes: 0,
    precioAlAno: 0,
    videosAlMes: 0,
    encuentrosAlMes: 0,
    plazas: null,
  },
  basico: {
    clave: 'basico',
    nombre: 'Básico',
    precioAlMes: 39900,
    precioAlAno: 399000,
    videosAlMes: 1,
    encuentrosAlMes: 0,
    plazas: null,
  },
  premium: {
    clave: 'premium',
    nombre: 'Premium',
    precioAlMes: 129900,
    precioAlAno: 1299000,
    videosAlMes: 3,
    encuentrosAlMes: 1,
    plazas: 50,
  },
};
