/// Las frases de diagnóstico que la app puede ofrecer, sacadas del catálogo.
///
/// Hallazgo 9 de la tanda de correcciones: el diagnóstico técnico era un campo
/// de texto libre, y el índice de términos **no deduce** —una frase que no esté
/// declarada se reporta como vacío de Biblioteca y no se resuelve con un
/// ejercicio aproximado (regla R2)—. Así que escribir «codo caído» cuando el
/// índice dice «codo caido» no prescribía nada, y la pantalla no daba ninguna
/// pista de qué frases existen.
///
/// Él decidió el 2026-12-09 qué se ofrece: **«error que corrige» más los
/// términos**, y con texto libre.
///
/// ## Dos registros distintos, y se dice cuál es cuál
///
/// Las dos fuentes no son la misma clase de frase:
///
/// - Los **términos declarados** son como él lo dice: `codo bajo`,
///   `cabeza alta`, `no gira la cadera`. Treinta y nueve.
/// - Los **«error que corrige»** son la prosa de la Biblioteca sobre lo que
///   arregla cada ejercicio: «Recobro con brazo extendido / codo caído;
///   corrige recobro alto con codo elevado». Sesenta y ocho.
///
/// Mezclarlas sin decir nada haría una lista desconcertante, así que cada
/// entrada lleva de dónde sale. Y **la frase va tal cual**: no se recorta por
/// el punto y coma ni se reescribe. Lo que llega al motor tiene que ser la
/// frase del catálogo, porque si la pantalla la retocara volveríamos al
/// problema de partida —una frase que el índice no reconoce—.
///
/// ## Esto vive en el dominio y no en la pantalla
///
/// Principio II: la pantalla no decide nada. Aquí se decide qué se ofrece y en
/// qué orden; allí solo se pinta y se devuelve lo elegido.
library;

import 'package:natacion_app/dominio/biblioteca/biblioteca.dart';
import 'package:natacion_app/dominio/biblioteca/indice_terminos.dart';
import 'package:natacion_app/dominio/metodologia/estilos.dart';

/// De dónde sale una frase ofrecida.
enum OrigenDelDiagnostico {
  /// Un término que él declaró en `terminos_diagnostico.json`.
  terminoDeclarado('Término declarado'),

  /// El «error que corrige» de un ejercicio de la Biblioteca.
  biblioteca('Biblioteca');

  const OrigenDelDiagnostico(this.nombre);

  final String nombre;
}

/// Una frase que se le puede ofrecer, con de dónde viene.
class DiagnosticoOfrecido {
  const DiagnosticoOfrecido({
    required this.frase,
    required this.origen,
    this.deQuien = '',
  });

  /// La frase **tal cual está en el catálogo**. Es lo que se pasa al motor.
  final String frase;

  final OrigenDelDiagnostico origen;

  /// El estilo del término, o el ejercicio del que sale el «error que
  /// corrige». Sirve para que él sepa por qué se le ofrece esto.
  final String deQuien;

  @override
  String toString() => frase;
}

/// Todo lo que el catálogo sabe nombrar, los términos primero.
///
/// Los términos van delante porque son cómo él lo dice: más cortos y más
/// fáciles de encontrar en una lista. Dentro de cada grupo, orden alfabético,
/// que es estable y no depende de cómo estén escritos los archivos.
///
/// **No se filtra por estilo.** Una nadadora de libre puede tener un defecto
/// de espalda, y esconderlo porque su prueba objetivo es otra sería la app
/// decidiendo qué defecto puede tener.
List<DiagnosticoOfrecido> diagnosticosOfrecidos({
  required IndiceTerminos indice,
  required Biblioteca biblioteca,
}) {
  final vistas = <String>{};
  final terminos = <DiagnosticoOfrecido>[];
  final deLaBiblioteca = <DiagnosticoOfrecido>[];

  for (final estilo in Estilo.values) {
    for (final frase in indice.frasesDe(estilo)) {
      if (frase.trim().isEmpty) continue;
      if (!vistas.add(_clave(frase))) continue;
      terminos.add(
        DiagnosticoOfrecido(
          frase: frase,
          origen: OrigenDelDiagnostico.terminoDeclarado,
          deQuien: estilo.nombre,
        ),
      );
    }
  }

  for (final ejercicio in biblioteca.todos) {
    final frase = ejercicio.errorQueCorrige.trim();
    if (frase.isEmpty) continue;
    // Si ya lo declaró como término, su forma gana: es más corta y es la suya.
    if (!vistas.add(_clave(frase))) continue;
    deLaBiblioteca.add(
      DiagnosticoOfrecido(
        frase: frase,
        origen: OrigenDelDiagnostico.biblioteca,
        deQuien: ejercicio.nombreBase,
      ),
    );
  }

  terminos.sort((a, b) => _clave(a.frase).compareTo(_clave(b.frase)));
  deLaBiblioteca.sort((a, b) => _clave(a.frase).compareTo(_clave(b.frase)));

  return [...terminos, ...deLaBiblioteca];
}

String _clave(String texto) =>
    texto.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');
