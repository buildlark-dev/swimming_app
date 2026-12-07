/// Los repositorios que el HUB usa, en un solo sitio.
///
/// Estaban como campos `late final` dentro del estado de la pantalla
/// principal, cada uno con su «si hay Firestore, el de Firestore; si no, el de
/// memoria». Salen aquí por dos razones:
///
/// 1. Esa decisión es una sola y se lee de un tirón.
/// 2. **Se pueden sembrar.** Con los repositorios dentro del estado no había
///    forma de montar el HUB en una prueba con un nadador, un plan y unos
///    registros, así que el recorrido del nadador no se podía comprobar.
library;

import 'package:natacion_app/datos/demostracion/con_plazo.dart';
import 'package:natacion_app/datos/demostracion/con_puerta.dart';
import 'package:natacion_app/datos/local/demostracion_local.dart';
import 'package:natacion_app/datos/firestore/comunidades_firestore.dart';
import 'package:natacion_app/datos/firestore/demostracion_firestore.dart';
import 'package:natacion_app/datos/firestore/solicitudes_firestore.dart';
import 'package:natacion_app/datos/firestore/consentimientos.dart';
import 'package:natacion_app/datos/registros_de_las_dos_partes.dart';
import 'package:natacion_app/datos/firestore/mis_nadadores.dart';
import 'package:natacion_app/datos/firestore/macrociclos_firestore.dart';
import 'package:natacion_app/datos/firestore/peticiones_feedback_firestore.dart';
import 'package:natacion_app/datos/firestore/peticiones_firestore.dart';
import 'package:natacion_app/datos/peticiones/peticiones_de_las_dos_partes.dart';
import 'package:natacion_app/datos/local/peticiones_feedback_locales.dart';
import 'package:natacion_app/datos/peticiones/peticiones_con_puerta.dart';
import 'package:natacion_app/datos/firestore/registros_firestore.dart';
import 'package:natacion_app/datos/firestore/repositorios_firestore.dart';
import 'package:natacion_app/datos/local/almacen_local.dart';
import 'package:natacion_app/datos/local/repositorios_locales.dart';
import 'package:natacion_app/datos/memoria/repositorios_memoria.dart';
import 'package:natacion_app/datos/recursos/recursos_iniciales.dart';
import 'package:natacion_app/dominio/repositorios/repositorios.dart';

class RepositoriosDelHub {
  const RepositoriosDelHub({
    required this.planes,
    required this.sesiones,
    required this.nadadores,
    required this.asignaciones,
    required this.macrociclos,
    required this.registrosLocales,
    this.registrosDelServidor,
    this.peticiones,
    this.peticionesDeFeedback,
    this.comunidades,
    this.solicitudes,
    this.demostracion,
  });

  /// Los de verdad: con servidor persisten; sin él, no.
  ///
  /// Hasta la feature 004 `main.dart` usaba los de memoria **aunque los de
  /// Firestore existieran desde la 001**: estaban escritos y nadie los
  /// llamaba, y el trabajo del entrenador se perdía al recargar.
  /// [miComunidadId] es la comunidad de quien abre, cuando es un entrenador
  /// (feature 012). **Las cinco consultas del entrenador dependen de ella**:
  /// desde que la pertenencia es la frontera, una consulta sin filtro la
  /// rechaza el servidor entera. Nula en el recorrido de la nadadora, que no
  /// lista a nadie.
  factory RepositoriosDelHub.de(
    RecursosIniciales recursos,
    AlmacenLocal almacen, {
    String? miComunidadId,
  }) {
    final db = recursos.firestore;

    final mios = db == null || miComunidadId == null
        ? null
        : MisNadadores(db: db, comunidadId: miComunidadId);

    final sesiones = db == null
        ? RepositorioSesionesMemoria()
        : RepositorioSesionesFirestore(db, recursos.biblioteca);

    return RepositoriosDelHub(
      planes: db == null
          // Con el mismo repositorio de sesiones que el resto, para que
          // guardar un plan y leer sus sesiones hablen del mismo sitio —como
          // en Firestore.
          ? RepositorioPlanesMemoria(sesiones: sesiones)
          : RepositorioPlanesFirestore(db, recursos.biblioteca, sesiones),
      sesiones: sesiones,
      nadadores: db == null
          ? RepositorioNadadoresMemoria()
          : RepositorioNadadoresFirestore(db, comunidadId: miComunidadId),
      asignaciones: db == null
          ? RepositorioAsignacionesMemoria()
          : RepositorioAsignacionesFirestore(db, mios: mios),
      // El nivel de encima del plan (feature 009). Sin servidor va en memoria,
      // igual que los planes: se puede trabajar en local y no persiste.
      macrociclos: db == null
          ? RepositorioMacrociclosMemoria()
          : RepositorioMacrociclosFirestore(db, mios: mios),
      registrosLocales: RegistrosLocales(almacen),
      // Para saber quién ha respondido algo hace falta leer la colección del
      // servidor, no el almacén de este dispositivo. Sin servidor no hay a
      // quién preguntar y el resumen cuenta con lo local.
      registrosDelServidor: db == null
          ? null
          : RegistrosFirestore(db, mios: mios),
      // Sin servidor no hay peticiones: no hay a quien pedirle nada ni donde
      // guardarlo. La pantalla lo dice en lugar de ofrecer una lista que no
      // lleva a ninguna parte.
      // **Pasando por la puerta del menor.** No es un tercer camino para
      // salir del dispositivo: es el mismo que la 003 montó para los
      // registros, con la puerta que la 004 construyó.
      // Lo que los nadadores preguntan sobre una sesión (feature 010).
      peticionesDeFeedback: db == null
          ? null
          : PeticionesDeLasDosPartes(
              local: PeticionesFeedbackLocales(almacen),
              servidor: PeticionesFeedbackFirestore(db),
            ),
      comunidades: db == null ? null : RepositorioComunidadesFirestore(db),
      // El catálogo del mes de demostración (feature 013). Nulo sin servidor:
      // lo que se guarda ahí es la firma del entrenador, y confirmarla pasa
      // por una función del servidor. En modo local se dice eso en lugar de
      // ofrecerle un catálogo que no podría llenar.
      // **Con plazo y con puerta**, y los dos envoltorios tienen su razón:
      //
      // - el plazo, porque sin red el SDK de Firestore no lanza —deja el
      //   Future abierto— y su pantalla se quedaría buscando para siempre
      //   (FR-024);
      // - la puerta, porque una menor cuyo acudiente no ha autorizado nada
      //   entrena su mes completo **sin que un campo suyo salga del teléfono**
      //   (FR-026, SC-007). Con la puerta cerrada su mes vive en el
      //   dispositivo, y sube cuando el acudiente autoriza.
      //
      // La puerta va fuera: lo que decide si algo sale tiene que ver la
      // operación entera, plazo incluido.
      demostracion: db == null
          ? null
          : DemostracionConPuerta(
              servidor: DemostracionConPlazo(
                RepositorioDemostracionFirestore(db, recursos.biblioteca),
              ),
              local: RepositorioDemostracionLocal(almacen, recursos.biblioteca),
              puerta: PuertaFirestore(db),
            ),
      solicitudes: db == null ? null : RepositorioSolicitudesFirestore(db),
      peticiones: db == null
          ? null
          : PeticionesConPuerta(
              servidor: PeticionesFirestore(db, mios: mios),
              puerta: PuertaFirestore(db),
              almacen: almacen,
            ),
    );
  }

  final RepositorioPlanes planes;
  final RepositorioSesiones sesiones;
  final RepositorioNadadores nadadores;
  final RepositorioAsignaciones asignaciones;

  /// Los macrociclos (feature 009). **No hay uno de mesociclos**: un mesociclo
  /// es un `Plan` y lo guarda `planes`, con el ciclo de vida y el linaje de
  /// versiones que ya tiene probados (decisión D1).
  final RepositorioMacrociclos macrociclos;

  /// Donde el nadador escribe. **Primero el dispositivo**, siempre.
  final RepositorioRegistros registrosLocales;

  /// Donde el entrenador mira quién ha respondido. Nulo sin servidor.
  final RepositorioRegistros? registrosDelServidor;

  /// Lo que los nadadores piden (feature 008). Nulo sin servidor.
  final RepositorioPeticiones? peticiones;

  /// Lo que los nadadores preguntan sobre una sesión (feature 010, US4).
  ///
  /// **Las dos partes**, como los registros desde la 009: la pregunta nace en
  /// su dispositivo y sube después, así que preguntar no espera a la red
  /// (garantía G1). Lo que no gana lo local es el `vistaEn`, que lo escribe el
  /// entrenador y vive solo en el servidor.
  ///
  /// Nulo sin servidor: no hay a quién pedirle nada ni dónde guardarlo, y la
  /// pantalla calla en lugar de ofrecer un botón que no termina lo que empieza.
  final RepositorioPeticionesDeFeedback? peticionesDeFeedback;

  /// Donde el entrenador nombra lo suyo, y de donde sale el letrero que una
  /// nadadora ve al darse de alta (feature 012). Nulo sin servidor.
  final RepositorioComunidades? comunidades;

  /// Las tres estructuras que él confirma por categoría, y el mes que ella
  /// recibe (feature 013). Nulo sin servidor.
  ///
  /// **Leer vive aquí; confirmar no.** Lo que se guarda es su firma, y una
  /// firma que escribe el cliente no es una firma: las reglas tienen esta
  /// colección en `allow create: if false` para todo cliente, también el suyo
  /// (garantía R2), así que confirmar es un acto del servidor y va por
  /// `OperacionesDelServidor`.
  final RepositorioDemostracion? demostracion;

  /// Quién ha pedido entrar (feature 012). Nulo sin servidor.
  ///
  /// **Leer y pedir viven aquí; resolver no.** Aceptar escribe además la
  /// pertenencia, y las dos cosas tienen que pasar juntas o ninguna, así que
  /// eso es un acto del servidor y va por `OperacionesDelServidor`.
  final RepositorioSolicitudes? solicitudes;

  /// Si lo que mandó un nadador sigue retenido en el dispositivo.
  Future<bool> estaRetenida(String nadadorId) async {
    final repo = peticiones;
    return repo is PeticionesConPuerta ? repo.estaRetenida(nadadorId) : false;
  }

  /// Vuelve a intentar mandar lo retenido, por si ya hay consentimiento.
  Future<void> reintentarLoRetenido(String nadadorId) async {
    final repo = peticiones;
    if (repo is PeticionesConPuerta) await repo.reintentarLoRetenido(nadadorId);
  }

  /// Sube el mes de prueba que quedó retenido, por si ya se puede.
  ///
  /// Con la puerta del acudiente cerrada el mes vive en su dispositivo y no
  /// sube (FR-026). Cuando el acudiente autoriza, alguien tiene que llamar a
  /// esto: **la revisión encontró que `subirLoRetenido` estaba escrito, probado
  /// y sin un solo llamador**, que es el defecto que `alVolverLaRed` ya costó
  /// siete features. Lo llama `hub.dart` al abrir su perfil, que es el mismo
  /// momento en que `peticion_del_nadador` reintenta lo suyo.
  ///
  /// No propaga: si no se puede subir, el mes sigue en el dispositivo y ella
  /// sigue entrenando. Lo que no puede es romper la apertura de su perfil.
  Future<void> subirElMesRetenido(String nadadorId) async {
    final repo = demostracion;
    if (repo is! DemostracionConPuerta) return;
    try {
      await repo.subirLoRetenido(nadadorId);
    } on Object {
      return;
    }
  }

  /// Lo que el resumen del entrenador consulta para contar «en uso».
  RepositorioRegistros get registrosParaContar =>
      registrosDelServidor ?? registrosLocales;

  /// Lo que el **entrenador** lee de sus nadadores: el servidor, a secas
  /// (feature 010, decisión D3).
  ///
  /// **No es `RegistrosDeLasDosPartes`**, y la diferencia no es de
  /// eficiencia. Ese lector existe para el nadador porque lo que él escribe
  /// está primero en su propio aparato y puede seguir en la bandeja de
  /// salida, así que lo local gana. En el teléfono del entrenador no hay nada
  /// que ganar: su dispositivo nunca escribió las respuestas de ella.
  ///
  /// Y si hubiera algo, sería peor. El entrenador que prueba la app como su
  /// propio nadador —que es exactamente como se probó la feature 003— deja
  /// registros locales suyos en ese almacén, y «gana lo local» los mezclaría
  /// con los de la nadadora que está leyendo.
  ///
  /// Sin servidor cae en lo local, que es lo único que hay: dejarlo nulo
  /// convertiría cada lectura del `Análisis` en modo local en un fallo.
  RepositorioRegistros get registrosParaElEntrenador =>
      registrosDelServidor ?? registrosLocales;

  /// Lo que el **nadador** lee de sí mismo: su teléfono y el servidor.
  ///
  /// Hasta la feature 009 esto era `registrosLocales` a secas, y su historial
  /// se quedaba en el aparato donde lo escribió: cambiar de móvil o
  /// reinstalar le dejaba la cuenta en cero, con el dato a salvo en el
  /// servidor y debajo de una frase que dice «Lo que ya habías anotado sigue
  /// ahí».
  ///
  /// Sin servidor se queda en lo local, que es lo único que hay.
  RepositorioRegistros get registrosDelNadador {
    final remoto = registrosDelServidor;
    return remoto == null
        ? registrosLocales
        : RegistrosDeLasDosPartes(local: registrosLocales, servidor: remoto);
  }
}
