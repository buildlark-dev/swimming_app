/// El mes de demostración **en su dispositivo**.
///
/// **Esto es lo que hace cierto SC-007.** Una menor cuyo acudiente no ha
/// autorizado nada entrena su mes completo sin que un solo campo suyo salga del
/// teléfono (FR-026, decisión D1). Es también la razón por la que `armarElMes`
/// es una función pura del dominio y no una función del servidor: si el mes se
/// compusiera allí habría que mandarle su categoría antes de que nadie
/// autorizara, y eso es justo lo que el principio V prohíbe.
///
/// Un documento por nadadora, con su identificador por clave, **la misma forma
/// que usa `RegistrosLocales`**: el plan serializado con sus sesiones dentro
/// —aquí no hay subcolecciones— más los campos propios del mes.
///
/// ## Lo que no está aquí, y por qué
///
/// **El catálogo.** Las tres estructuras son la firma del entrenador y viven en
/// el servidor; leerlas no manda ningún dato suyo, así que no hace falta
/// guardarlas y guardarlas crearía una copia que puede quedarse vieja.
library;

import 'package:natacion_app/datos/local/almacen_local.dart';
import 'package:natacion_app/datos/serializacion.dart';
import 'package:natacion_app/dominio/biblioteca/biblioteca.dart';
import 'package:natacion_app/dominio/demostracion/catalogo_de_demostracion.dart';
import 'package:natacion_app/dominio/demostracion/mes_de_demostracion.dart';
import 'package:natacion_app/dominio/metodologia/categorias.dart';
import 'package:natacion_app/dominio/repositorios/repositorios.dart';

/// Dónde vive su mes en el dispositivo.
const String coleccionMesLocal = 'mesDeDemostracion';

class RepositorioDemostracionLocal implements RepositorioDemostracion {
  const RepositorioDemostracionLocal(this.almacen, this.biblioteca);

  final AlmacenLocal almacen;

  /// Para reconstruir el plan: las series se guardan por nombre y es la
  /// biblioteca la que dice qué ejercicio es cada uno.
  final Biblioteca biblioteca;

  /// **Aquí no hay catálogo** (FR-004, FR-005).
  ///
  /// No se devuelve una lista vacía, que diría «tu categoría no tiene mes de
  /// prueba»: lo que pasa es que no se pudo leer, porque el catálogo está en el
  /// servidor y aquí no hay servidor. Son dos pantallas distintas y el defecto
  /// que este proyecto ya pagó cuatro veces.
  @override
  Future<CatalogoDeDemostracion> catalogoDe(Categoria categoria) async =>
      const NoSePudoLeer(
        'El catálogo lo firma el entrenador y vive en el servidor: en este '
        'dispositivo no hay una copia.',
      );

  @override
  Future<MesDeDemostracion?> elMioDe(String nadadorId) async {
    final documento = await almacen.leer(coleccionMesLocal, nadadorId);
    // **Nulo solo cuando no está.** Un fallo de lectura del dispositivo sube
    // como excepción desde `almacen.leer`, que es lo correcto: garantía D4.
    if (documento == null) return null;

    return _desde(documento, nadadorId);
  }

  @override
  Future<void> guardarElMes(MesDeDemostracion mes) async {
    // **Uno y solo uno, también aquí** (FR-033). En el servidor lo hace la
    // regla porque el identificador del documento es ella; en el dispositivo
    // no hay regla, así que se comprueba.
    final existente = await elMioDe(mes.nadadorId);
    if (existente != null) {
      throw YaTieneSuMes(
        estructuraId: existente.estructuraId,
        empezo: existente.empieza,
      );
    }

    // Un fallo aquí **sí** se propaga (garantía S8 de la feature 003): si el
    // dispositivo rechaza la escritura, su mes se perdería, y con la puerta
    // cerrada este es el único sitio donde existe.
    await almacen.escribir(coleccionMesLocal, mes.nadadorId, _aJson(mes));
  }

  /// Lo borra del dispositivo.
  ///
  /// Se llama cuando su mes ya subió: dos copias del mismo mes acabarían
  /// discrepando el día que algo del servidor cambie.
  Future<void> olvidar(String nadadorId) =>
      almacen.borrar(coleccionMesLocal, nadadorId);

  Map<String, dynamic> _aJson(MesDeDemostracion mes) => <String, dynamic>{
    'nadadorId': mes.nadadorId,
    'estructuraId': mes.estructuraId,
    'estructuraVersion': mes.estructuraVersion,
    'confirmadaPor': mes.confirmadaPor,
    'componenteAcentuado': mes.componenteAcentuado,
    'empieza': mes.empieza.toIso8601String().split('T').first,
    'longitudPiscina': mes.longitudPiscina,
    'versionMetodologia': mes.versionMetodologia,
    'auditoria': mes.auditoria,
    // **Con las sesiones dentro**, y aquí sí: en el dispositivo no hay
    // subcolecciones, así que el plan entero es un documento. `termina` sigue
    // sin guardarse, igual que en el servidor (FR-029).
    'plan': <String, dynamic>{
      ...planAJson(mes.plan),
      // **El identificador de cada sesión viaja dentro**, y no lo hace
      // `sesionAJson`: allí la sesión es un documento y su identificador es la
      // clave. Aquí no hay clave que lo lleve, y sin él los registros de ella
      // apuntarían a `sesionId: ''` —el defecto que cazó T045—.
      'sesiones': [
        for (final sesion in mes.plan.sesiones)
          <String, dynamic>{
            ...sesionAJson(sesion),
            if (sesion.id != null) 'id': sesion.id,
          },
      ],
    },
  };

  MesDeDemostracion _desde(Map<String, dynamic> datos, String nadadorId) {
    final empieza = DateTime.tryParse(datos['empieza'] as String? ?? '');
    final plan = datos['plan'];

    if (empieza == null || plan is! Map) {
      throw FalloDeDatos(
        'El mes de prueba guardado en este dispositivo no se pudo '
        'reconstruir ($nadadorId).',
      );
    }

    final crudo = Map<String, dynamic>.from(plan);
    final sesiones = [
      for (final sesion
          in (crudo['sesiones'] as List<dynamic>?) ?? const <dynamic>[])
        sesionDesdeJson(
          Map<String, dynamic>.from(sesion as Map),
          biblioteca,
          // El identificador va dentro de cada sesión aquí, porque no es la
          // clave de ningún documento.
          id: (sesion)['id'] as String?,
        ),
    ];

    return MesDeDemostracion(
      nadadorId: nadadorId,
      estructuraId: datos['estructuraId'] as String? ?? '',
      estructuraVersion: (datos['estructuraVersion'] as num?)?.toInt() ?? 1,
      confirmadaPor: datos['confirmadaPor'] as String? ?? '',
      componenteAcentuado: datos['componenteAcentuado'] as String? ?? '',
      empieza: empieza,
      plan: planDesdeJson(crudo, biblioteca, id: nadadorId, sesiones: sesiones),
      longitudPiscina: (datos['longitudPiscina'] as num?)?.toInt() ?? 0,
      versionMetodologia: datos['versionMetodologia'] as String? ?? '',
      auditoria: Map<String, dynamic>.from(
        (datos['auditoria'] as Map?) ?? const <String, dynamic>{},
      ),
    );
  }
}
