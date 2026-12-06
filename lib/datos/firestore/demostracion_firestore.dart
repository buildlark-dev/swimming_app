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
import 'package:natacion_app/dominio/demostracion/catalogo_de_demostracion.dart';
import 'package:natacion_app/dominio/demostracion/estructura_de_demostracion.dart';
import 'package:natacion_app/dominio/demostracion/mes_de_demostracion.dart';
import 'package:natacion_app/dominio/metodologia/categorias.dart';
import 'package:natacion_app/dominio/metodologia/estilos.dart';
import 'package:natacion_app/dominio/metodologia/fases_atr.dart';
import 'package:natacion_app/dominio/repositorios/repositorios.dart';

const String coleccionEstructurasDemostracion = 'estructurasDeDemostracion';
const String coleccionMesesDemostracion = 'mesesDeDemostracion';

class RepositorioDemostracionFirestore implements RepositorioDemostracion {
  RepositorioDemostracionFirestore(this._db);

  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> get _estructuras =>
      _db.collection(coleccionEstructurasDemostracion);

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
  Future<MesDeDemostracion?> elMioDe(String nadadorId) {
    // Llega en T040, con la feature 013 US2. **No se devuelve `null`
    // provisionalmente**: `null` significa «ella no tiene mes», y decirlo sin
    // haber leído nada sería exactamente el defecto que el encabezado de este
    // archivo describe.
    throw UnimplementedError(
      'elMioDe llega con US2 (T040). Hasta entonces nada debe llamarlo: '
      'devolver null aquí diría que no tiene mes sin haberlo mirado.',
    );
  }

  @override
  Future<void> guardarElMes(MesDeDemostracion mes) {
    // Llega en T040. Guardar el mes y sus sesiones es una escritura que tiene
    // que fallar con `YaTieneSuMes` si ya hay uno, y a medias no sirve.
    throw UnimplementedError('guardarElMes llega con US2 (T040).');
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
