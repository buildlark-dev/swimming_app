import 'dart:convert';
import 'dart:io';

import 'package:natacion_app/dominio/biblioteca/biblioteca.dart';
import 'package:natacion_app/dominio/biblioteca/indice_terminos.dart';
import 'package:natacion_app/dominio/notacion/analizador.dart';
import 'package:natacion_app/dominio/entidades/sesion.dart';
import 'package:natacion_app/dominio/generacion/generador.dart';
import 'package:natacion_app/dominio/generacion/peticion.dart';
import 'package:natacion_app/dominio/generacion/resultado.dart';
import 'package:natacion_app/dominio/metodologia/categorias.dart';
import 'package:natacion_app/dominio/metodologia/estilos.dart';
import 'package:natacion_app/dominio/metodologia/fases_atr.dart';

/// Biblioteca real del proyecto, cargada desde el recurso empaquetado.
///
/// Las pruebas del analizador se hacen contra la biblioteca de verdad, no
/// contra una inventada: la regla de no invención solo se puede comprobar
/// frente a la fuente normativa.
Biblioteca cargarBibliotecaReal() {
  final json =
      jsonDecode(File('assets/biblioteca/ejercicios.json').readAsStringSync())
          as Map<String, dynamic>;
  return Biblioteca.desdeJson(json);
}

/// Índice de términos real, el mismo que empaqueta la app.
///
/// Las pruebas de generación lo usan para que lo que se prueba sea lo que el
/// entrenador va a ver. Con un índice inventado, una correspondencia que él
/// confirmó podría romperse sin que ninguna prueba se enterara.
IndiceTerminos cargarIndiceReal() {
  final json =
      jsonDecode(
            File(
              'assets/biblioteca/terminos_diagnostico.json',
            ).readAsStringSync(),
          )
          as Map<String, dynamic>;
  return IndiceTerminos.desdeJson(json);
}

Analizador crearAnalizador() => Analizador(biblioteca: cargarBibliotecaReal());

/// Una sesión generada de verdad, para las pruebas que necesitan contenido
/// real en vez de un fixture escrito a mano.
///
/// **Existe porque un fixture no sirve para lo que la 025 mide.** Las cifras
/// que esta feature corrige se escriben al leer una sesión, así que una sesión
/// inventada con los números ya puestos a mano pasaría cualquier prueba. Esto
/// genera con el generador de verdad y la Biblioteca de verdad.
///
/// Dos cosas que cuestan un rato descubrir y aquí están resueltas: Iniciación
/// va **sin** `faseAtr`, porque no usa el modelo ATR y el generador lanza
/// `GeneracionImposible`; y hacen falta al menos tres días disponibles.
Sesion sesionGenerada({
  required Categoria categoria,
  FaseAtr? fase,
  int longitudPiscina = 25,
  int duracionSesionMinutos = 90,
}) {
  final generador = Generador(
    biblioteca: cargarBibliotecaReal(),
    indice: cargarIndiceReal(),
  );
  final resultado = generador.generar(
    PeticionGeneracion(
      categoria: categoria,
      estiloObjetivo: Estilo.libre,
      pruebaObjetivo: '100 Libre',
      faseAtr: fase,
      componenteAcentuado: 'Técnica de eficiencia',
      diasDisponibles: List.generate(3, (i) => DateTime(2026, 10, 5 + i)),
      longitudPiscina: longitudPiscina,
      duracionSesionMinutos: duracionSesionMinutos,
    ),
  );
  if (resultado is! MicrocicloGenerado) {
    throw StateError(
      'No se pudo generar ${categoria.nombre}/${fase?.nombre}: '
      '${resultado is GeneracionImposible ? resultado.resumen : resultado}',
    );
  }
  return resultado.plan.sesiones.first;
}

/// Los tres casos que generan de verdad, con su nombre para los mensajes.
///
/// **Competitivo/Acumulación a 90 minutos NO está** y no es un olvido: sale
/// `GeneracionImposible`, así que no sirve de caso.
const casosQueGeneran = <(String, Categoria, FaseAtr?)>[
  ('Iniciación', Categoria.iniciacion, null),
  ('Precompetitivo/Acumulación', Categoria.precompetitivo, FaseAtr.acumulacion),
  (
    'Precompetitivo/Transformación',
    Categoria.precompetitivo,
    FaseAtr.transformacion,
  ),
];
