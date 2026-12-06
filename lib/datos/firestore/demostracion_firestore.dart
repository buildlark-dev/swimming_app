/// El mes de demostración sobre Firestore (feature 013).
///
/// Dos colecciones y ninguna parecida a las demás:
///
/// - `estructurasDeDemostracion` es **el escaparate**. La lee cualquiera que
///   haya entrado, porque la nadadora a la que sirve no pertenece a ninguna
///   comunidad —es justo su estado— y ningún predicado de pertenencia la puede
///   admitir. No la escribe ningún cliente, tampoco el del entrenador: lo que
///   guarda es su firma, y una firma que el cliente pueda escribir no es una
///   firma (garantías R1 y R2).
/// - `mesesDeDemostracion/{nadadorId}` es **el mes de ella**, y el
///   identificador del documento es el suyo. Así «uno y solo uno por cuenta»
///   es un hecho de la clave y no un contador que alguien tenga que mantener
///   (FR-034), y borrar la cuenta no deja residuo que contar.
///
/// ---
///
/// **La línea que importa de este archivo.** Una lectura que no se pudo hacer
/// devuelve [NoSePudoLeer], nunca una lista vacía. El proyecto ha pagado cuatro
/// veces por el mismo defecto —`alVolverLaRed`, `sinContestar`,
/// `molestias_firestore`, la lista de pendientes— y es siempre el mismo:
///
/// > un valor que no se pudo leer no es un valor ausente.
///
/// Aquí, confundirlos le diría a una nadadora «todavía no hay nada que
/// ofrecerte» cuando lo que pasa es que su teléfono no alcanzó el catálogo. Lo
/// primero es definitivo y lo segundo se arregla esperando, y son dos pantallas
/// distintas (FR-005, decisión D2).
library;

import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:natacion_app/datos/firestore/lo_que_haya.dart';
import 'package:natacion_app/datos/serializacion.dart';
import 'package:natacion_app/dominio/biblioteca/biblioteca.dart';
import 'package:natacion_app/dominio/entidades/sesion.dart';
import 'package:natacion_app/dominio/demostracion/catalogo_de_demostracion.dart';
import 'package:natacion_app/dominio/demostracion/estructura_de_demostracion.dart';
import 'package:natacion_app/dominio/demostracion/mes_de_demostracion.dart';
import 'package:natacion_app/dominio/metodologia/categorias.dart';
import 'package:natacion_app/dominio/metodologia/estilos.dart';
import 'package:natacion_app/dominio/metodologia/fases_atr.dart';
import 'package:natacion_app/dominio/repositorios/repositorios.dart';

const String coleccionEstructurasDemostracion = 'estructurasDeDemostracion';
const String coleccionMesesDemostracion = 'mesesDeDemostracion';

/// La subcoleccion de sesiones del mes. El mismo nombre que cuelga de un plan
/// en `planes/{id}/sesiones`, para que la regla del dia de la sesion pueda
/// leer las dos con la misma forma de ruta (tarea T051).
const String coleccionSesionesDemostracion = 'sesiones';

class RepositorioDemostracionFirestore implements RepositorioDemostracion {
  RepositorioDemostracionFirestore(this._db, this._biblioteca);

  final FirebaseFirestore _db;

  /// Hace falta para reconstruir el plan guardado: las series se guardan por
  /// nombre y es la biblioteca la que dice que ejercicio es cada uno.
  final Biblioteca _biblioteca;

  CollectionReference<Map<String, dynamic>> get _estructuras =>
      _db.collection(coleccionEstructurasDemostracion);

  CollectionReference<Map<String, dynamic>> get _meses =>
      _db.collection(coleccionMesesDemostracion);

  CollectionReference<Map<String, dynamic>> _sesionesDe(String nadadorId) =>
      _meses.doc(nadadorId).collection(coleccionSesionesDemostracion);

  @override
  Future<CatalogoDeDemostracion> catalogoDe(Categoria categoria) async {
    try {
      // Los dos filtros que hace la app, y los mismos dos que miden las
      // pruebas de reglas: por categoría y por vigente. Una consulta sin el
      // segundo traería las versiones retiradas y el catálogo contaría mal.
      final instantanea = await _estructuras
          .where('categoria', isEqualTo: categoria.name)
          .where('vigente', isEqualTo: true)
          .leerLoQueHaya();

      final leidas = <EstructuraDeDemostracion>[];
      for (final documento in instantanea.docs) {
        final estructura = _desde(documento.data(), documento.id, categoria);
        if (estructura == null) {
          // **Una estructura ilegible no se descarta, se dice.**
          //
          // Aquí no se hace lo que hace `lasQueSePuedenOfrecer` con una
          // comunidad corrupta —seguir con las otras—, y la diferencia es el
          // número tres: descartar una de tres dejaría dos, el catálogo no se
          // ofrecería, y ella leería «todavía no hay nada» sobre algo que él
          // sí firmó. Un catálogo roto es un catálogo roto.
          return NoSePudoLeer(
            'Una de las estructuras guardadas no se pudo reconstruir '
            '(${documento.id}).',
          );
        }
        leidas.add(estructura);
      }

      // Contar es del dominio: él decide si tres son tres, si faltan o si
      // sobran. Aquí solo se entrega lo que se leyó.
      return CatalogoDeDemostracion.desde(leidas);
    } on FirebaseException catch (e) {
      // **La línea.** Ni lista vacía ni `NoHaySuficientes(0)`.
      return NoSePudoLeer(
        'No se pudo leer el catálogo: ${e.message ?? e.code}',
      );
    } on TimeoutException catch (_) {
      // `leerLoQueHaya` ya cae a la caché cuando se agota el plazo, y un fallo
      // de caché llega como `FirebaseException`. Esto está por si algún día
      // deja de serlo: lo que no puede pasar es que un plazo agotado se
      // confunda con un catálogo vacío.
      return const NoSePudoLeer(
        'No se pudo leer el catálogo: el servidor no contestó.',
      );
    }
  }

  @override
  Future<MesDeDemostracion?> elMioDe(String nadadorId) async {
    try {
      final documento = await _meses.doc(nadadorId).leerLoQueHaya();
      final datos = documento.data();

      // **El único `null` de este método**, y dice una sola cosa: el documento
      // no está, así que ella todavía no ha elegido. De aquí para abajo todo
      // lanza (garantía D4). Devolver `null` tras un fallo de lectura le
      // ofrecería un segundo mes a quien ya tiene uno, y el servidor se lo
      // negaría después de haberla hecho elegir otra vez.
      if (datos == null) return null;

      final instantanea = await _sesionesDe(nadadorId)
          // Por identificador, que es por posición: los identificadores van
          // rellenos de ceros justo para esto.
          .orderBy(FieldPath.documentId)
          .leerLoQueHaya();

      final sesiones = <Sesion>[
        for (final sesion in instantanea.docs)
          sesionDesdeJson(sesion.data(), _biblioteca, id: sesion.id),
      ];

      // **Un mes sin una sola sesión no es un mes.**
      //
      // Si el documento está y su subcolección vuelve vacía, lo que hay es una
      // lectura a medias, y entregarlo le pondría delante un mes en el que no
      // hay nada que nadar —con la pantalla de «hoy no toca» cuatro semanas
      // seguidas—. Es el defecto del encabezado de este archivo una capa más
      // abajo: lo que no se pudo leer no es lo que no hay.
      //
      // Escribir el mes es un solo lote atómico, así que un mes guardado sin
      // sesiones no puede existir: si se ve uno, no se leyó bien.
      if (sesiones.isEmpty) {
        throw FalloDeDatos(
          'Su mes de demostración está guardado pero no se pudo leer ninguna '
          'de sus sesiones ($nadadorId).',
        );
      }

      return _mesDesde(datos, nadadorId, sesiones);
    } on FirebaseException catch (e) {
      // **Lanza, no devuelve nulo.** La diferencia es toda la garantía D4.
      throw FalloDeDatos(
        'No se pudo leer su mes de demostración: ${e.message ?? e.code}',
      );
    } on TimeoutException catch (_) {
      throw const FalloDeDatos(
        'No se pudo leer su mes de demostración: el servidor no contestó.',
      );
    }
  }

  @override
  Future<void> guardarElMes(MesDeDemostracion mes) async {
    final documento = _meses.doc(mes.nadadorId);

    try {
      // Se mira antes, **para poder explicárselo**.
      //
      // El guardia de verdad es la regla: el identificador del documento es
      // ella, así que un `create` contra uno que ya existe falla por
      // definición y esta lectura no tiene ninguna carrera que ganar. Lo que
      // aporta es con qué decirle que no —cuál eligió y qué día—, porque
      // FR-021 pide una negativa que diga por qué y no un botón gris.
      final ya = (await documento.leerLoQueHaya()).data();
      if (ya != null) throw _yaTieneSuMes(ya);

      // **Un solo lote.** El mes y sus sesiones entran juntos o no entra
      // ninguno (garantía D5): un mes escrito a medias sería un mes sin
      // sesiones, y `elMioDe` no tiene forma de distinguirlo de una lectura
      // que se quedó corta. Caben de sobra —cuarenta y una escrituras en el
      // peor caso, Alto Rendimiento, contra el límite de quinientas—.
      final lote = _db.batch();
      lote.set(documento, _aJson(mes));

      final sesiones = mes.plan.sesiones;
      for (var cual = 0; cual < sesiones.length; cual++) {
        lote.set(
          // **El que ya trae la sesión.** Lo pone el dominio al componer el
          // mes, así que es el mismo antes y después de guardarlo: el
          // respaldo de aquí no debería dispararse nunca.
          _sesionesDe(
            mes.nadadorId,
          ).doc(sesiones[cual].id ?? idDeSesionDeDemostracion(cual)),
          sesionAJson(sesiones[cual]),
        );
      }

      await lote.commit();
    } on FirebaseException catch (e) {
      // La regla niega el segundo mes como un `permission-denied`, porque para
      // ella escribir sobre lo que existe es un update y los updates están
      // cerrados. Traducirlo tal cual le diría «no tienes permiso» a quien lo
      // que pasa es que ya eligió, así que se vuelve a mirar: si el documento
      // está, la negativa es la que se puede explicar.
      if (e.code == 'permission-denied') {
        final ya = await _siAcasoYaTiene(mes.nadadorId);
        if (ya != null) throw _yaTieneSuMes(ya);
      }
      throw FalloDeDatos(
        'No se pudo guardar su mes de demostración: ${e.message ?? e.code}',
      );
    } on TimeoutException catch (_) {
      throw const FalloDeDatos(
        'No se pudo guardar su mes de demostración: el servidor no contestó.',
      );
    }
  }

  /// Lo guardado, o nulo si tampoco se pudo mirar.
  ///
  /// Solo se usa para **mejorar un mensaje de error que ya se va a dar**, así
  /// que aquí un nulo no afirma nada: quien llama sigue adelante con
  /// [FalloDeDatos]. Es la única forma de este archivo en la que un fallo de
  /// lectura puede volver como nulo sin mentir.
  Future<Map<String, dynamic>?> _siAcasoYaTiene(String nadadorId) async {
    try {
      return (await _meses.doc(nadadorId).leerLoQueHaya()).data();
    } catch (_) {
      return null;
    }
  }

  YaTieneSuMes _yaTieneSuMes(Map<String, dynamic> datos) => YaTieneSuMes(
    estructuraId: datos['estructuraId'] as String? ?? '',
    // Si la fecha guardada no se puede leer, la negativa sigue en pie: lo que
    // se pierde es el día, no el hecho. Un `DateTime.now()` aquí le diría que
    // eligió hoy.
    empezo: _fecha(datos['empieza']) ?? DateTime(1970),
  );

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
    // El plan sin sus sesiones: cada sesión es un documento aparte, igual que
    // bajo `planes/{id}`. La forma de ruta es la misma a propósito, para que
    // el respaldo del día de la sesión pueda leer las dos (T051).
    'plan': planAJson(mes.plan),
    // **`termina` no se guarda, y es la decisión de la que cuelga FR-029.**
    // Es `empieza` más veintiocho días y lo deriva el dominio. Guardarlo sería
    // una segunda fuente de verdad sobre cuándo se acaba, y «ya venció»
    // quedaría dicho en dos sitios que pueden discrepar. Tampoco hay
    // `terminado`: al vencer no se escribe nada, que es justo lo que hace que
    // «solo lectura» no necesite que nadie se acuerde de ponerlo.
  };

  /// Reconstruye el mes, o lanza. **Nunca devuelve algo a medias.**
  MesDeDemostracion _mesDesde(
    Map<String, dynamic> datos,
    String nadadorId,
    List<Sesion> sesiones,
  ) {
    try {
      final empieza = _fecha(datos['empieza']);
      if (empieza == null) {
        throw FalloDeDatos(
          'Su mes de demostración no tiene una fecha de inicio legible '
          '($nadadorId), así que no se puede saber cuándo se acaba.',
        );
      }

      final plan = datos['plan'];
      if (plan is! Map) {
        throw FalloDeDatos(
          'Su mes de demostración está guardado sin plan ($nadadorId).',
        );
      }

      return MesDeDemostracion(
        // **De la ruta, no del cuerpo.** El identificador del documento es lo
        // que la regla comprueba, así que es lo que manda; un `nadadorId`
        // dentro que dijera otra cosa sería el dato equivocado.
        nadadorId: nadadorId,
        estructuraId: datos['estructuraId'] as String? ?? '',
        estructuraVersion: (datos['estructuraVersion'] as num?)?.toInt() ?? 1,
        confirmadaPor: datos['confirmadaPor'] as String? ?? '',
        componenteAcentuado: datos['componenteAcentuado'] as String? ?? '',
        empieza: empieza,
        plan: planDesdeJson(
          Map<String, dynamic>.from(plan),
          _biblioteca,
          // **El plan de un mes de demostración se identifica por ella.**
          //
          // No hay documento en `planes/` que le corresponda —el plan vive
          // dentro del mes—, y sus registros tienen que llevar un `planId` que
          // alguien pueda encontrar. El del mes es el suyo, así que el del
          // plan también: con eso, el respaldo de la regla del día de la
          // sesión sabe dónde mirar (T051) y FR-023 se cumple por el camino
          // que ya existe, sin una colección nueva.
          id: nadadorId,
          sesiones: sesiones,
        ),
        longitudPiscina: (datos['longitudPiscina'] as num?)?.toInt() ?? 0,
        versionMetodologia: datos['versionMetodologia'] as String? ?? '',
        auditoria: Map<String, dynamic>.from(
          (datos['auditoria'] as Map?) ?? const <String, dynamic>{},
        ),
      );
    } on FalloDeDatos {
      rethrow;
    } catch (e) {
      // Las invariantes de `MesDeDemostracion` son aserciones, y una aserción
      // que salta en manos de una nadadora es una pantalla en blanco. Aquí se
      // convierte en un fallo que la pantalla sabe contar.
      throw FalloDeDatos(
        'Su mes de demostración está guardado en una forma que no se pudo '
        'reconstruir ($nadadorId): $e',
      );
    }
  }

  /// Reconstruye una estructura, o devuelve null si lo guardado no lo permite.
  ///
  /// Null es «esto no se puede reconstruir», no «no hay nada»: quien llama lo
  /// traduce a [NoSePudoLeer]. Se atrapa cualquier error de construcción porque
  /// las invariantes de [EstructuraDeDemostracion] son aserciones, y una
  /// aserción que salta en manos de una nadadora es una pantalla en blanco.
  EstructuraDeDemostracion? _desde(
    Map<String, dynamic> datos,
    String id,
    Categoria categoriaPedida,
  ) {
    try {
      final categoria = Categoria.porNombre(
        datos['categoria'] as String? ?? '',
      );
      // Si la consulta trajo otra categoría, algo va mal en un sitio en el que
      // no se puede seguir adelante a ciegas.
      if (categoria == null || categoria != categoriaPedida) return null;

      final estilo = Estilo.porNombre(datos['estiloObjetivo'] as String? ?? '');
      if (estilo == null) return null;

      final confirmadaEn = _fecha(datos['confirmadaEn']);
      if (confirmadaEn == null) return null;

      return EstructuraDeDemostracion(
        id: id,
        categoria: categoria,
        componenteAcentuado: datos['componenteAcentuado'] as String? ?? '',
        // `porNombre` devuelve null cuando no hay fase, que es justo lo que
        // significa en las categorías que no usan ATR. La estructura afirma
        // que las dos cosas cuadran.
        faseAtr: FaseAtr.porNombre(datos['faseAtr'] as String? ?? ''),
        titulo: datos['titulo'] as String? ?? '',
        paraQueSirve: datos['paraQueSirve'] as String? ?? '',
        estiloObjetivo: estilo,
        pruebaObjetivo: datos['pruebaObjetivo'] as String? ?? '',
        diasPorSemana: (datos['diasPorSemana'] as num?)?.toInt() ?? 0,
        duracionSesionMinutos:
            (datos['duracionSesionMinutos'] as num?)?.toInt() ?? 0,
        confirmadaPor: datos['confirmadaPor'] as String? ?? '',
        confirmadaEn: confirmadaEn,
        version: (datos['version'] as num?)?.toInt() ?? 1,
        vigente: datos['vigente'] as bool? ?? false,
        versionAnterior: datos['versionAnterior'] as String?,
        versionMetodologia: datos['versionMetodologia'] as String? ?? '',
      );
    } catch (_) {
      return null;
    }
  }

  /// El servidor escribe la firma como texto ISO; una `Timestamp` también se
  /// acepta, porque el emulador y los scripts pueden dejar cualquiera de las
  /// dos y la pantalla no debería distinguirlas.
  DateTime? _fecha(Object? valor) {
    if (valor is Timestamp) return valor.toDate();
    if (valor is DateTime) return valor;
    if (valor is String) return DateTime.tryParse(valor);
    return null;
  }
}
