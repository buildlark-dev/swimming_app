// Derives the server's copy of the tiers from the single source of truth.
//
// **Why this exists.** The constitution requires every price, quota and cap to
// live in one place in the code, and that place is Dart:
// `lib/dominio/suscripcion/niveles.dart`. But the server needs them too — it
// decides how much to charge and whether a place is left, and neither of those
// may ever be taken from the client, which could send a price of one peso.
//
// Two authored homes would be the defect this project keeps paying for. So the
// server's copy is **generated**, not written, and a test regenerates it and
// compares: a figure changed in Dart without regenerating fails the suite. That
// makes the TypeScript a derivation of the Dart, the same relationship
// `microciclosDeUnMes` has with the month's length — a derivation cannot
// disagree with its source, because it has none of its own.
//
// Run:  node firebase/functions/tools/generar_niveles.js

const fs = require('node:fs');
const path = require('node:path');

const RAIZ = path.join(__dirname, '..', '..', '..');
const FUENTE = path.join(
  RAIZ, 'lib', 'dominio', 'suscripcion', 'niveles.dart');
const DESTINO = path.join(__dirname, '..', 'src', 'niveles.generado.ts');

/** Reads the const map out of the Dart source. */
function leerLosNiveles(dart) {
  const inicio = dart.indexOf('const Map<ClaveDeNivel, Nivel> niveles = {');
  if (inicio < 0) throw new Error('no se encontro el mapa `niveles` en el Dart');
  const cuerpo = dart.slice(inicio);
  const fin = cuerpo.indexOf('\n};');
  if (fin < 0) throw new Error('no se encontro el final del mapa `niveles`');
  const mapa = cuerpo.slice(0, fin);

  const niveles = [];
  const bloques = mapa.split('ClaveDeNivel.').slice(2);
  for (const bloque of bloques) {
    const campo = (nombre) => {
      const m = bloque.match(new RegExp(nombre + ':\\s*([0-9]+)'));
      return m ? Number(m[1]) : null;
    };
    const nombre = bloque.match(/nombre:\s*'([^']*)'/);
    const clave = bloque.match(/^([a-zA-Z]+)/);
    if (!clave || !nombre) continue;
    niveles.push({
      clave: clave[1],
      nombre: nombre[1],
      precioAlMes: campo('precioAlMes'),
      precioAlAno: campo('precioAlAno'),
      videosAlMes: campo('videosAlMes'),
      encuentrosAlMes: campo('encuentrosAlMes'),
      plazas: campo('plazas'),
    });
  }
  if (niveles.length === 0) throw new Error('no se leyo ningun nivel');
  for (const n of niveles) {
    for (const c of ['precioAlMes', 'precioAlAno', 'videosAlMes', 'encuentrosAlMes']) {
      if (n[c] === null) throw new Error('falta ' + c + ' en ' + n.clave);
    }
  }
  return niveles;
}

/**
 * El mismo agrupado de miles que `pesos` en el Dart, por una razon concreta:
 * el aviso previo al cobro lleva el importe, y el servidor no puede formatear
 * dinero por su cuenta sin que la app y el correo acaben diciendolo distinto.
 *
 * Asi que el servidor NO formatea: lee la cadena ya hecha de aqui, igual que
 * lee la cifra. La regla de formato vive dos veces —aqui y en el Dart— pero
 * su RESULTADO se genera, y la prueba del generador lo compara.
 */
function enPesos(valor) {
  const digitos = String(valor);
  const partes = [];
  let fin = digitos.length;
  while (fin > 0) {
    const comienzo = fin - 3 > 0 ? fin - 3 : 0;
    partes.unshift(digitos.slice(comienzo, fin));
    fin = comienzo;
  }
  return '$' + partes.join('.');
}

function generar(niveles) {
  const filas = niveles
    .map((n) => {
      const plazas = n.plazas === null ? 'null' : String(n.plazas);
      return [
        `  ${n.clave}: {`,
        `    clave: '${n.clave}',`,
        `    nombre: '${n.nombre}',`,
        `    precioAlMes: ${n.precioAlMes},`,
        `    precioAlAno: ${n.precioAlAno},`,
        `    precioAlMesEnPesos: '${enPesos(n.precioAlMes)}',`,
        `    precioAlAnoEnPesos: '${enPesos(n.precioAlAno)}',`,
        `    videosAlMes: ${n.videosAlMes},`,
        `    encuentrosAlMes: ${n.encuentrosAlMes},`,
        `    plazas: ${plazas},`,
        `  },`,
      ].join('\n');
    })
    .join('\n');

  return `/**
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
  /** Ya formateado, para que el servidor no formatee dinero. */
  precioAlMesEnPesos: string;
  precioAlAnoEnPesos: string;
  videosAlMes: number;
  encuentrosAlMes: number;
  plazas: number | null;
}

export const niveles: Record<string, NivelDelServidor> = {
${filas}
};
`;
}

const dart = fs.readFileSync(FUENTE, 'utf8').split('\r\n').join('\n');
const salida = generar(leerLosNiveles(dart));

if (require.main === module) {
  fs.writeFileSync(DESTINO, salida, 'utf8');
  console.log('generado: src/niveles.generado.ts');
}

module.exports = { salidaEsperada: () => salida, DESTINO };
