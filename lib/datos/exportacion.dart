/// Exportación de planes y perfiles.
///
/// Principio V de la constitución: el usuario puede exportar sus datos en un
/// formato legible. Es la garantía de portabilidad y el seguro contra la
/// dependencia de un proveedor.
///
/// El resultado debe poder leerse **sin la app**.
library;

import 'dart:convert';

import 'package:natacion_app/datos/serializacion.dart';
import 'package:natacion_app/dominio/demostracion/mes_de_demostracion.dart';
import 'package:natacion_app/dominio/entidades/nadador.dart';
import 'package:natacion_app/dominio/entidades/plan.dart';
import 'package:natacion_app/dominio/entidades/registro_sesion.dart';
import 'package:natacion_app/dominio/video/video.dart';

const String formatoExportacion = 'natacion-app/v1';

class Exportacion {
  const Exportacion();

  /// Plan completo con sus sesiones embebidas, en un único documento.
  Map<String, dynamic> plan(Plan plan, {String? versionMetodologia}) {
    return <String, dynamic>{
      'formato': formatoExportacion,
      'exportadoEl': DateTime.now().toIso8601String(),
      'versionMetodologia': ?versionMetodologia,
      'plan': planAJson(plan, conSesiones: true),
    };
  }

  /// Perfil de nadador con los planes que le corresponden.
  Map<String, dynamic> nadador(
    Nadador nadador, {
    List<Plan> planes = const [],
  }) {
    return <String, dynamic>{
      'formato': formatoExportacion,
      'exportadoEl': DateTime.now().toIso8601String(),
      'nadador': nadadorParaExportar(nadador),
      'planes': planes.map((p) => planAJson(p, conSesiones: true)).toList(),
    };
  }

  /// La copia que el nadador se lleva (feature 003).
  ///
  /// El plan con sus sesiones **más sus propios registros**. Reutiliza este
  /// formato en lugar de inventar otro: la constitución recuerda que la
  /// descarga «es una copia para archivo o impresión, **no el producto**»
  /// (decisión D5).
  ///
  /// Sirve además al derecho de portabilidad del principio V: el nadador puede
  /// llevarse lo que él mismo generó, y se lee sin la app.
  Map<String, dynamic> paraElNadador(
    Plan plan, {
    List<RegistroDeSesion> registros = const [],
    String? versionMetodologia,
    List<Video> videos = const [],
    DateTime? ahora,
  }) {
    // **Solo los que todavía existen** (FR-019, feature 019).
    //
    // Un vídeo vencido o destruido NO se nombra en la exportación. Nombrarlo
    // sería prometer un archivo que ya no se puede recuperar, y quien abra
    // esto dentro de dos años buscaría una ruta que no lleva a ninguna parte.
    //
    // Y lo que se exporta es **dónde estuvo y cuándo**, no el vídeo: el
    // archivo legible sin la app no puede llevar los bytes dentro, y meter una
    // miniatura «para el registro» sería el mismo dato de una menor en un
    // archivo más pequeño.
    final cuando = ahora ?? DateTime.now();
    final suyos = videos.where((v) => v.siguePudiendoVerse(cuando)).toList();
    return <String, dynamic>{
      'formato': formatoExportacion,
      'exportadoEl': DateTime.now().toIso8601String(),
      'versionMetodologia': ?versionMetodologia,
      'plan': planAJson(plan, conSesiones: true),
      // Separados del plan a propósito: el plan es carga externa y los
      // registros son carga interna, y el principio VIII pide no mezclarlos.
      'misRegistros': registros.map(registroAJson).toList(),
      // Ausente cuando no hay ninguno: donde no hay nada que contar no se
      // escribe una clave vacía que haga pensar que algo se perdió.
      if (suyos.isNotEmpty)
        'misVideos': [
          for (final video in suyos)
            <String, dynamic>{
              'id': video.id,
              'deLaPeticion': video.peticionId,
              'subidoEl': video.subidoEn.toIso8601String(),
              'seGuardaHasta': video.terminaEn.toIso8601String(),
              if (video.vistoEn != null)
                'loVioElEntrenadorEl': video.vistoEn!.toIso8601String(),
            },
        ],
    };
  }

  /// El mes de demostración que ella se lleva (feature 013, FR-030).
  ///
  /// **El mismo formato que la copia de un plan**, y a propósito: lo monta
  /// [paraElNadador], que la feature 003 escribió con su razón —la descarga «es
  /// una copia para archivo o impresión, no el producto»—. Un formato propio
  /// para esto sería un segundo formato que mantener, y ella no distingue su
  /// mes de prueba de un mesociclo de su entrenador ni tiene por qué.
  ///
  /// Lo que se añade es una clave con los hechos que solo tiene un mes de
  /// demostración: de quién es el diseño, qué acentúa, cuándo empezó y cuándo
  /// se acabó, y la aclaración de que es un plan para su categoría y no para
  /// ella. **Quien abra el archivo dentro de dos años tiene derecho a saber qué
  /// era esto**, y en ese momento ya no hay pantalla que se lo explique.
  Map<String, dynamic> mesDeDemostracion(
    MesDeDemostracion mes, {
    List<RegistroDeSesion> registros = const [],
  }) {
    return <String, dynamic>{
      ...paraElNadador(
        mes.plan,
        registros: registros,
        versionMetodologia: mes.versionMetodologia,
      ),
      'mesDeDemostracion': <String, dynamic>{
        'estructuraId': mes.estructuraId,
        'estructuraVersion': mes.estructuraVersion,
        // FR-009a: el nombre, nunca un identificador.
        'confirmadaPor': mes.confirmadaPor,
        'componenteAcentuado': mes.componenteAcentuado,
        'empieza': _soloFecha(mes.empieza),
        // **Derivado al exportar, y no guardado.** En el documento sería una
        // segunda fuente de verdad sobre cuándo se acaba (FR-029); en un
        // archivo que es una foto de un instante, es solo la cuenta ya hecha
        // para quien lo lea sin la app.
        'termina': _soloFecha(mes.termina),
        'longitudPiscina': mes.longitudPiscina,
        // FR-013 y SC-006, también aquí.
        'paraLaCategoria': mes.plan.categoria.nombre,
        'aclaracion':
            'Es un plan para ${mes.plan.categoria.nombre}, diseñado por '
            '${mes.confirmadaPor}. No está hecho para ti en particular.',
        // La misma instantánea que lleva un plan firmado (FR-012).
        'auditoria': mes.auditoria,
      },
    };
  }

  /// Texto JSON con sangrado, listo para guardar en un archivo.
  String aTexto(Map<String, dynamic> documento) =>
      const JsonEncoder.withIndent('  ').convert(documento);

  /// El día, sin la hora: lo mismo que hace `sesionAJson` con las fechas de
  /// las sesiones, para que el archivo las escriba todas igual.
  String _soloFecha(DateTime fecha) => fecha.toIso8601String().split('T').first;
}
