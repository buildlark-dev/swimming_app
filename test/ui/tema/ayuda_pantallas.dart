/// Las pantallas de la app, montadas para medirlas.
///
/// Las garantías V6 y V7 no se comprueban sobre un widget inventado: se
/// comprueban **sobre las pantallas que el nadador y el entrenador abren**. Un
/// banco de pruebas que mide un `Column` de juguete siempre pasa.
///
/// Vive en un archivo aparte porque lo usan dos pruebas —el tamaño de letra y
/// el área pulsable— y porque montar estas pantallas tiene suficiente
/// andamiaje como para no escribirlo dos veces.
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:natacion_app/dominio/presencial/peticion_de_devolucion.dart';
import 'package:natacion_app/ui/presencial/aviso_de_mi_cita.dart';
import 'package:natacion_app/ui/presencial/devoluciones_pendientes.dart';
import 'package:natacion_app/datos/memoria/repositorios_memoria.dart';
import 'package:natacion_app/datos/perfil/repositorio_perfil.dart';
import 'package:natacion_app/datos/recursos/recursos_iniciales.dart';
import 'package:natacion_app/dominio/consentimiento/consentimiento.dart';
import 'package:natacion_app/dominio/consentimiento/constancia.dart';
import 'package:natacion_app/dominio/datos_personales/derechos_del_titular.dart';
import 'package:natacion_app/dominio/suscripcion/cuota_del_mes.dart';
import 'package:natacion_app/dominio/suscripcion/niveles.dart';
import 'package:natacion_app/dominio/suscripcion/suscripcion.dart';
import 'package:natacion_app/ui/ajustes/pantalla_ajustes.dart';
import 'package:natacion_app/dominio/biblioteca/biblioteca.dart';
import 'package:natacion_app/dominio/biblioteca/ejercicio.dart';
import 'package:natacion_app/dominio/biblioteca/indice_terminos.dart';
import 'package:natacion_app/dominio/cuentas/cuenta.dart';
import 'package:natacion_app/ui/hub/hub.dart';
import 'package:natacion_app/dominio/entidades/envio_pendiente.dart';
import 'package:natacion_app/dominio/entidades/nadador.dart';
import 'package:natacion_app/dominio/entidades/parte.dart';
import 'package:natacion_app/dominio/entidades/plan.dart';
import 'package:natacion_app/dominio/entidades/registro_sesion.dart';
import 'package:natacion_app/dominio/entidades/serie.dart';
import 'package:natacion_app/dominio/entidades/sesion.dart';
import 'package:natacion_app/dominio/metodologia/categorias.dart';
import 'package:natacion_app/dominio/metodologia/estilos.dart';
import 'package:natacion_app/dominio/metodologia/fases_atr.dart';
import 'package:natacion_app/dominio/metodologia/zonas.dart';
import 'package:natacion_app/dominio/repositorios/repositorios.dart';
import 'package:natacion_app/dominio/sincronizacion/bandeja_salida.dart';
import 'package:natacion_app/ui/acceso/pantalla_acceso.dart';
import 'package:natacion_app/dominio/cuentas/perfil.dart';
import 'package:natacion_app/ui/alta/estado_alta.dart';
import 'package:natacion_app/ui/alta/pantalla_alta.dart';
import 'package:natacion_app/ui/consentimiento/pantalla_confirmacion.dart';
import 'package:natacion_app/ui/editor/estado_editor.dart';
import 'package:natacion_app/ui/editor/pantalla_editor.dart';
import 'package:natacion_app/ui/generacion/pantalla_peticion.dart';
import 'package:natacion_app/dominio/peticiones/peticion.dart';
import 'package:natacion_app/ui/nadador/estado_nadador.dart';
import 'package:natacion_app/ui/nadador/pantalla_mi_progreso.dart';
import 'package:natacion_app/ui/nadador/mi_macrociclo.dart';
import 'package:natacion_app/ui/nadador/pantalla_sesion_del_dia.dart';
import 'package:natacion_app/ui/nadadores/pantalla_perfiles.dart';
import 'package:natacion_app/ui/suscripcion/pedir_el_pago.dart';
import 'package:natacion_app/ui/nadador/resultado_de_pedir_el_alcance.dart';
import 'package:natacion_app/dominio/video/guardar_un_video.dart';
import 'package:natacion_app/ui/peticion/estado_de_mi_peticion.dart';
import 'package:natacion_app/ui/peticion/peticion_del_nadador.dart';
import 'package:natacion_app/ui/planes/pantalla_plan.dart';
import 'package:natacion_app/dominio/macrociclo/derivar_macrociclo.dart';
import 'package:natacion_app/dominio/macrociclo/esqueleto_propuesto.dart';
import 'package:natacion_app/dominio/macrociclo/guardar_macrociclo.dart';
import 'package:natacion_app/dominio/macrociclo/macrociclo.dart';
import 'package:natacion_app/dominio/peticiones/molestias_enlazadas.dart';
import 'package:natacion_app/ui/analisis/lectura_de_un_nadador.dart';
import 'package:natacion_app/ui/analisis/pantalla_analisis.dart';
import 'package:natacion_app/ui/macrociclo/estructura.dart';
import 'package:natacion_app/ui/macrociclo/revisar_macrociclo.dart';
import 'package:natacion_app/dominio/presencial/cita.dart';
import 'package:natacion_app/ui/presencial/calendario_de_citas.dart';
import 'package:natacion_app/ui/presencial/horas_del_entrenador.dart';
import 'package:natacion_app/dominio/comunidad/invitacion.dart';
import 'package:natacion_app/dominio/comunidad/invitar_a_una_nadadora.dart';
import 'package:natacion_app/ui/comunidad/canjear_una_invitacion.dart';
import 'package:natacion_app/ui/comunidad/invitaciones_pendientes.dart';
import 'package:natacion_app/ui/comunidad/pantalla_inscribir.dart';
import 'package:natacion_app/ui/suscripcion/pantalla_niveles.dart';
import 'package:natacion_app/ui/suscripcion/pantalla_suscripcion.dart';
import 'package:provider/provider.dart';

/// Una pantalla con nombre, para que el fallo diga cuál.
class PantallaMedible {
  const PantallaMedible(this.nombre, this.construir);

  final String nombre;
  final Widget Function() construir;

  @override
  String toString() => nombre;
}

String _nombreDePrueba(String fichaId) => 'Ana Maria Restrepo';

void _nadaQueRetirar(String fichaId) {}

final DateTime _hoy = DateTime(2026, 10, 20, 7);

Biblioteca _biblioteca() => Biblioteca.desdeJson(
  jsonDecode(File('assets/biblioteca/ejercicios.json').readAsStringSync())
      as Map<String, dynamic>,
);

/// Contenido real, no «abc».
///
/// Un texto corto nunca desborda. Lo que desborda es «Precompetitivo ·
/// 1800-2200 m · 3 sesiones» al 200%, y por eso lo que se monta aquí son las
/// cadenas que la app enseña de verdad.
Sesion _sesion({required String id, required DateTime fecha}) => Sesion(
  id: id,
  microcicloId: 'm1',
  fecha: fecha,
  objetivoTecnico: 'Técnica de eficiencia en Libre',
  objetivoFisiologico: 'Base aeróbica con énfasis en economía de nado',
  partes: [
    Parte(
      tipo: TipoParte.inicial,
      textoOriginal: "4x100 AL / 2'",
      series: [
        Serie(
          repeticiones: 4,
          distancia: 100,
          zona: Zona.a1,
          estilo: Estilo.libre,
        ),
      ],
    ),
    Parte(
      tipo: TipoParte.central,
      textoOriginal: '8x50 Libre máx / 1\'30"',
      series: [
        Serie(
          repeticiones: 8,
          distancia: 50,
          zona: Zona.resistenciaIntensiva,
          estilo: Estilo.libre,
        ),

        // **El bloque técnico que esta feature colapsa en una línea.**
        //
        // Lo pidió T034, con un motivo que resultó ser otro del escrito. La
        // tarea decía que este fixture «no muestra ninguna línea de serie,
        // están dentro de expansores cerrados». Medirlo dice que sí las
        // muestra: dos, una por parte. Lo que no tenía era un caso que esta
        // feature cambie — cada parte traía **una sola** serie, y el
        // invariante L4 deja una serie como una línea sin lista de nombres.
        //
        // La conclusión de T034 se sostiene; el motivo era distinto. Un
        // banco que no puede ver el comportamiento es cómo un control llega
        // a medir cero.
        //
        // Cuatro series consecutivas con las mismas repeticiones, la misma
        // distancia y la misma zona, cada una con el nombre de un ejercicio
        // de la Biblioteca. Es como él las escribe: `8×50 TEC E` y debajo
        // los cuatro ejercicios.
        //
        // **Y van detrás de una serie que NO comparte zona**, a propósito:
        // así el invariante L3 tiene que decidir de verdad dónde empieza la
        // tirada en vez de colapsar la parte entera.
        Serie(
          repeticiones: 8,
          distancia: 50,
          zona: Zona.a1,
          estilo: Estilo.libre,
          ejercicio: _deLaBiblioteca('PUNTO MUERTO'),
        ),
        Serie(
          repeticiones: 8,
          distancia: 50,
          zona: Zona.a1,
          estilo: Estilo.libre,
          ejercicio: _deLaBiblioteca('TOCAR AXILA'),
        ),
        Serie(
          repeticiones: 8,
          distancia: 50,
          zona: Zona.a1,
          estilo: Estilo.libre,
          ejercicio: _deLaBiblioteca('ROZAR SUPERFICIE'),
        ),
        Serie(
          repeticiones: 8,
          distancia: 50,
          zona: Zona.a1,
          estilo: Estilo.libre,
          ejercicio: _deLaBiblioteca('PUÑOS'),
        ),
      ],
    ),
    Parte(tipo: TipoParte.cierre),
  ],
);

Plan _plan() => Plan(
  id: 'p1',
  nombre: 'Microciclo de base aeróbica',
  categoria: Categoria.precompetitivo,
  estiloObjetivo: Estilo.libre,
  pruebaObjetivo: '800 Libre',
  estado: EstadoPlan.publicado,
  // **Con fase ATR a propósito.** Sin ella, `repartoPorZona` devuelve una
  // lista vacía y las siete filas de zonas —con su rampa de color— no se
  // pintan en ninguna prueba. El banco mediría una pantalla a la que le
  // falta justo lo que la fase 6 añadió.
  faseAtr: FaseAtr.acumulacion,
  versionMetodologia: '3.6.0',
  microciclos: const [
    Microciclo(
      id: 'm1',
      nombre: 'Semana 1',
      orden: 1,
      objetivo: 'Economía de nado',
    ),
  ],
  sesiones: [
    _sesion(id: 's1', fecha: _hoy),
    _sesion(id: 's2', fecha: _hoy.add(const Duration(days: 2))),
  ],
);

/// El alta, montada en el paso que se quiera mirar.
///
/// Los pasos del alta son pantallas distintas aunque compartan contenedor, y
/// medir solo el primero dejaría los otros cuatro sin medir — que es
/// exactamente el fallo que la feature 005 cometió dos veces.
Widget _alta(Perfil perfil, {int paso = 0}) {
  final estado = EstadoAlta(
    operaciones: null,
    correoDeLaCuenta: 'nadador@ejemplo.com',
    reloj: () => _hoy,
  );

  if (perfil.nombre.isNotEmpty) estado.escribirNombre(perfil.nombre);
  if (perfil.fechaNacimiento != null) {
    estado.escribirNacimiento(perfil.fechaNacimiento);
  }
  if (perfil.pais != null) estado.escribirPais(perfil.pais);
  if (perfil.terminos != null) estado.aceptarTerminos(aceptados: true);

  for (var i = 0; i < paso; i++) {
    estado.avanzar();
  }

  return ChangeNotifierProvider<EstadoAlta>.value(
    value: estado,
    child: PantallaAlta(alTerminar: (_) {}),
  );
}

EstadoNadador _estadoNadador() {
  final estado = EstadoNadador(
    // **Mandar un vídeo, para que el banco lo mida** (019b). Sin esto el
    // control no se pinta —nulo significa que la pantalla no lo ofrece— y la
    // única forma que ella tiene de mandar un vídeo no la mediría nadie.
    mandarUnVideo: () async => const SinDuracionLegible(),
    sincronizador: Sincronizador(
      registros: _RegistrosEnMemoria(),
      bandeja: _BandejaEnMemoria(),
      red: _SinRed(),
      transporte: _TransporteQuieto(),
      reloj: () => _hoy,
    ),
    reloj: () => _hoy,
  );
  estado.abrirComo(
    const Nadador(id: 'n1', nombre: 'Juan Esteban Restrepo'),
    plan: _plan(),
  );
  return estado;
}

/// Lo que la app carga al arrancar, con los dobles de este banco.
///
/// Sin Firestore a propósito: la pantalla principal cae entonces en los
/// repositorios de memoria, que es lo que permite medirla sin servidor.
RecursosIniciales _recursos() => RecursosIniciales(
  biblioteca: _biblioteca(),
  versionMetodologia: '3.6.0',
  indiceTerminos: IndiceTerminos.vacio(),
  red: _SinRed(),
  transporte: _TransporteQuieto(),
);

/// Las pantallas que se miden.
///
/// No están todas las de `lib/ui/`: están las que alguien abre y recorre. Los
/// paneles sueltos viajan dentro de ellas.
/// Una suscripción de verdad, para medir la pantalla con contenido y no con
/// un hueco.
Suscripcion _laSuya() => Suscripcion(
  nadadorId: 'n1',
  nivel: ClaveDeNivel.premium,
  comienza: DateTime(2026, 12, 1, 9),
  termina: DateTime(2027, 1, 1, 9),
  ciclo: CicloDeCobro.mensual,
);

/// **Como el hub las entrega.** El banco monta cada pantalla como `home:`, y
/// estas dos son fragmentos que viven dentro del desplazamiento del hub: sin
/// reproducir ese envoltorio el banco mediria un fragmento fuera del sitio donde
/// se entrega, que es medir otra cosa.
Widget _comoLoEnvuelveElHub(Widget dentro) =>
    Scaffold(body: SingleChildScrollView(child: dentro));

List<PantallaMedible> pantallasDeLaApp() => [
  // **Las pantallas de la sesión presencial (022), con SUS llamadas puestas.**
  //
  // La 021 reportó la cobertura de sus dos pantallas NO MEDIDA porque este banco
  // no les suministraba sus llamadas: sin ellas, una pantalla que se construye
  // sobre `if (alAlgo != null)` sale vacía y el banco mide un hueco. **Esta
  // feature arregla el instrumento en vez de repetir el informe.**
  //
  // Ojo con el pliegue de 800×600: el calendario con la hora elegida despliega
  // la cotización, las reglas y el botón de pagar, así que es la más alta de las
  // dos y es justo donde el desbordamiento aparecería.
  // **Las tres pantallas de inscribir (028), con SUS llamadas puestas.**
  //
  // La 021 reportó la cobertura de sus pantallas NO MEDIDA porque este banco no
  // les suministraba sus llamadas. La 022 arregló el instrumento y **encontró
  // dos defectos reales en sus propias pantallas en cuanto lo hizo**, ninguno
  // visible para una prueba unitaria. Repetir aquel informe sería elegir no
  // mirar.
  //
  // Ojo con el pliegue de 800×600: la de inscribir con el código emitido es la
  // más alta de las tres —nombre, crear, dos botones de invitar y la tarjeta del
  // código—, así que es justo donde el desbordamiento aparecería.
  PantallaMedible(
    'inscribir — sin ficha todavía',
    () => _comoLoEnvuelveElHub(PantallaInscribir(
      alCrearFicha: (_) async => 'ficha-banco',
      alInvitarConCodigo: (_) async {},
      alInvitarPorCorreo: (_, _) async {},
    )),
  ),
  PantallaMedible(
    'inscribir — con el código emitido',
    () => _comoLoEnvuelveElHub(PantallaInscribir(
      alCrearFicha: (_) async => 'ficha-banco',
      alInvitarConCodigo: (_) async {},
      alInvitarPorCorreo: (_, _) async {},
      fichaRecienCreada: 'ficha-banco',
      codigoEmitido: 'BCDFGHJKMN',
    )),
  ),
  PantallaMedible(
    'invitaciones pendientes',
    () => _comoLoEnvuelveElHub(InvitacionesPendientes(
      invitaciones: [
        Invitacion(
          fichaId: 'ficha-banco',
          origen: OrigenDelIngreso.invitacion,
          estado: EstadoDelIngreso.esperando,
          emitidaEn: DateTime(2026, 12, 25),
          caducaEn: DateTime(2027, 1, 24),
        ),
      ],
      nombrePorFicha: (_) => 'Ana María Restrepo',
      alRetirar: (_) {},
    )),
  ),
  PantallaMedible(
    'invitaciones pendientes — ninguna',
    () => _comoLoEnvuelveElHub(const InvitacionesPendientes(
      invitaciones: [],
      nombrePorFicha: _nombreDePrueba,
      alRetirar: _nadaQueRetirar,
    )),
  ),
  PantallaMedible(
    'canjear — con el código caducado',
    () => _comoLoEnvuelveElHub(CanjearUnaInvitacion(
      alCanjear: (_) async {},
      noProspero: ElCanjeNoProspero.caduco,
    )),
  ),
  PantallaMedible(
    'canjear — faltan la aceptación y el consentimiento',
    () => _comoLoEnvuelveElHub(CanjearUnaInvitacion(
      alCanjear: (_) async {},
      loQueFalta: const LoQueFalta(laAceptacion: true, elConsentimiento: true),
    )),
  ),
  PantallaMedible(
    'citas — una hora libre',
    () => _comoLoEnvuelveElHub(CalendarioDeCitas(
      horas: [
        HoraAbierta(
          id: 'h-banco',
          empiezaEn: DateTime(2026, 12, 30, 10),
          lugar: piscinaDeSiempre,
          centavosCotizados: sueloDeLaSesionPresencial + 15000,
        ),
      ],
      ahora: DateTime(2026, 12, 24, 12),
      alPedirLaHora: (_, _) {},
    )),
  ),
  PantallaMedible(
    'citas — sin horas abiertas',
    () => _comoLoEnvuelveElHub(CalendarioDeCitas(
      horas: const [],
      ahora: DateTime(2026, 12, 24, 12),
      alPedirLaHora: (_, _) {},
    )),
  ),
  PantallaMedible(
    'citas — la cita confirmada',
    () => _comoLoEnvuelveElHub(CalendarioDeCitas(
      horas: const [],
      ahora: DateTime(2026, 12, 24, 12),
      alPedirLaHora: (_, _) {},
      miCita: CitaPresencial(
        id: 'c-banco',
        horaId: 'h-banco',
        nadadorId: 'u-ana',
        centavosPagados: sueloDeLaSesionPresencial + 15000,
        lugar: piscinaDeSiempre,
        yaSeTraslado: false,
      ),
      alTrasladarLaCita: (_) {},
    )),
  ),
  PantallaMedible(
    'horas del entrenador — con una hora abierta',
    () => _comoLoEnvuelveElHub(HorasDelEntrenador(
      horas: [
        HoraAbierta(
          id: 'h-banco',
          empiezaEn: DateTime(2026, 12, 30, 10),
          lugar: piscinaDeSiempre,
          centavosCotizados: sueloDeLaSesionPresencial + 15000,
        ),
      ],
      ahora: DateTime(2026, 12, 24, 12),
      alAbrirUnaHora: (_, _, _) {},
      alRetirarUnaHora: (_) {},
    )),
  ),

  // **Los niveles de la 020, en sus dos estados que desbordan distinto.**
  //
  // Con contenido de verdad, que es lo que este banco pide: los precios salen
  // de la fuente única y las frases son las que ella lee. «Ahora mismo no
  // quedan plazas en Premium. Las plazas se liberan cuando alguien termina su
  // suscripción.» al 200% de letra es lo que desborda; «lleno» no desbordaría
  // nunca.
  //
  // Se miden los dos estados del cupo porque son dos disposiciones: con
  // plazas, una línea corta y un botón vivo; sin plazas, una frase larga y un
  // botón apagado, que además es el que hay que poder tocar para comprobar
  // que no hace nada.
  // **Con el control de guardar la tarjeta puesto**, que es nuevo y el banco
  // es quien mide si se puede tocar y si cabe al 200% de letra. Sin esto, el
  // único control añadido por el cableado del pago no lo medía nadie.
  PantallaMedible(
    'niveles — con plazas',
    () => PantallaNiveles(
      ciclo: CicloDeCobro.mensual,
      plazasOcupadas: 7,
      alSuscribirse: (_, _) {},
      alGuardarLaTarjeta: () {},
    ),
  ),
  // **Su suscripción, en los dos estados que dicen cosas distintas.**
  //
  // Activa con aviso de renovación es la pantalla más llena: nivel, cuota,
  // importe de la próxima renovación, los tres niveles y el botón de cancelar.
  // Vencida es la que lleva la frase larga —«Todo lo que anotaste, tu
  // historial y tus vídeos siguen aquí…»— que al 200% de letra es lo que
  // desborda, y la que ninguna prueba de área pulsable había visto.
  PantallaMedible(
    'suscripción — activa',
    () => PantallaSuscripcion(
      suscripcion: _laSuya(),
      cuota: cuotaDelMes(
        suscripcion: _laSuya(),
        gastadosEnElPeriodo: 1,
        ahora: DateTime(2026, 12, 15, 9),
      ),
      ahora: DateTime(2026, 12, 15, 9),
      plazasOcupadas: 9,
      renuevaPor: niveles[ClaveDeNivel.premium]!.precioAlMes,
      alSuscribirse: (_, _) {},
      alCancelar: () {},
    ),
  ),
  PantallaMedible(
    'suscripción — vencida',
    () => PantallaSuscripcion(
      suscripcion: _laSuya(),
      cuota: cuotaDelMes(
        suscripcion: _laSuya(),
        gastadosEnElPeriodo: 0,
        ahora: DateTime(2027, 3, 15, 9),
      ),
      ahora: DateTime(2027, 3, 15, 9),
      plazasOcupadas: 9,
      alSuscribirse: (_, _) {},
    ),
  ),
  PantallaMedible(
    'niveles — cupo lleno',
    () => PantallaNiveles(
      ciclo: CicloDeCobro.anual,
      plazasOcupadas: niveles[ClaveDeNivel.premium]!.plazas,
      alSuscribirse: (_, _) {},
    ),
  ),
  // **La pantalla que todo el mundo ve, y que nadie había medido.**
  //
  // `PantallaPrincipal` vivía en `main.dart`, fuera de `lib/ui/`, así que
  // el cerrojo A15 no la alcanzaba: la barra de pestañas no se había
  // comprobado ni al 200% de letra, ni en áreas pulsables, ni en oscuro.
  // Al mudarla a `lib/ui/hub/` en la feature 007, el cerrojo la encontró
  // en el primer `flutter test`.
  //
  // Se monta con los dos roles porque son dos disposiciones distintas: el
  // entrenador ve unos contenidos y el nadador otros, y medir solo uno
  // deja el otro sin medir.
  PantallaMedible(
    'hub — entrenador',
    () => PantallaPrincipal(
      recursos: _recursos(),
      cuenta: Cuenta(id: 'u1', rol: Rol.entrenador),
    ),
  ),
  PantallaMedible(
    'hub — nadador',
    () => PantallaPrincipal(
      recursos: _recursos(),
      cuenta: Cuenta(id: 'u2', rol: Rol.nadador, nadadorId: 'n1'),
    ),
  ),
  // La lista de seis preguntas de la feature 008. Se mide aparte del HUB
  // porque dentro de él solo aparece con servidor, y sin medirla nadie
  // comprueba que un nadador de nueve años pueda tocar sus chips al 200% de
  // letra. Ahí es donde vive SC-001.
  PantallaMedible(
    'petición — la lista de preguntas',
    () => PeticionDelNadador(
      nadadorId: 'n1',
      nadadores: _nadadores(),
      peticiones: _PeticionesDePrueba(),
      hoyParaPruebas: _hoy,
    ),
  ),
  PantallaMedible(
    'petición — en qué va la mía',
    () => EstadoDeMiPeticion(
      peticion: PeticionDePlan(
        nadadorId: 'n1',
        enviadaEn: _hoy,
        respuestas: RespuestasDePeticion(
          estiloObjetivo: Estilo.libre,
          pruebaObjetivo: '200 Libre',
          fechaDeCompetencia: _hoy.add(const Duration(days: 24)),
          diasDisponibles: [
            _hoy.add(const Duration(days: 1)),
            _hoy.add(const Duration(days: 3)),
          ],
          duracionSesionMinutos: 90,
          longitudPiscina: 25,
        ),
        estado: EstadoDePeticion.rechazada,
        // Un motivo de verdad, con la longitud que tendría uno de verdad: un
        // texto corto no mide el ajuste de línea que el real sí necesita.
        motivoDelRechazo:
            'Pediste cinco días y en Precompetitivo son tres. Te armo uno de '
            'tres y lo subimos cuando veamos cómo te sienta.',
        respondidaEn: _hoy.add(const Duration(days: 1)),
      ),
    ),
  ),
  PantallaMedible(
    'acceso',
    () => PantallaAcceso(
      alEnviar:
          ({
            required String correo,
            required String clave,
            required ModoDeAcceso modo,
          }) async => null,
    ),
  ),
  PantallaMedible(
    'sesión del día',
    () => ChangeNotifierProvider<EstadoNadador>.value(
      value: _estadoNadador(),
      child: const PantallaSesionDelDia(),
    ),
  ),
  PantallaMedible(
    'mi progreso',
    () => ChangeNotifierProvider<EstadoNadador>.value(
      value: _estadoNadador(),
      child: const PantallaMiProgreso(),
    ),
  ),
  PantallaMedible(
    'perfiles',
    () => PantallaPerfiles(
      repositorio: RepositorioNadadoresMemoria()
        ..guardar(
          const Nadador(
            id: 'n1',
            nombre: 'Juan Esteban Restrepo',
            categoria: Categoria.precompetitivo,
            estiloObjetivo: Estilo.libre,
            pruebaObjetivo: '800 Libre',
          ),
        ),
      // **Con el control de pedir el pago puesto**, que es nuevo y trae un
      // campo de texto además de un botón. El banco es quien mide si se puede
      // tocar y si cabe al 200% de letra; sin esto, lo único que el entrenador
      // usa para cobrar no lo medía nadie.
      alPedirElPago: (_, _) async => const SeMandoElEnlace(),
      // **Y el de pedir el permiso de grabación** (019b), que trae su propio
      // campo de texto. El banco es quien mide si se puede tocar y si cabe al
      // 200% de letra: sin esto, lo único con lo que una familia puede
      // autorizar que graben a su hija no lo mediría nadie.
      alPedirElAlcanceDeVideo: (_, _) async => const SePidioElAlcance(),
    ),
  ),
  PantallaMedible(
    'editor de sesión',
    () => ChangeNotifierProvider<EstadoEditor>(
      create: (_) => EstadoEditor(biblioteca: _biblioteca())
        ..cambiarObjetivoTecnico('Técnica de eficiencia en Libre')
        ..escribirParte(TipoParte.inicial, "4x100 AL / 2'"),
      child: const PantallaEditor(),
    ),
  ),
  PantallaMedible(
    'petición de plan',
    () => PantallaPeticion(biblioteca: _biblioteca(), alGenerar: (_) {}),
  ),
  PantallaMedible('alta — nombre', () => _alta(const Perfil())),
  PantallaMedible(
    'alta — términos',
    // El paso de los términos lleva el texto legal entero dentro, que es
    // el contenido más largo de toda la app. Si algo desborda, es aquí.
    () => _alta(
      Perfil(
        nombre: 'Juan Esteban Restrepo',
        fechaNacimiento: DateTime(1995, 4, 12),
        pais: 'CO',
      ),
      paso: 3,
    ),
  ),
  PantallaMedible(
    'alta — acudiente',
    // Solo aparece para menores, así que el perfil lleva una fecha de
    // menor a propósito: con una de adulto, este paso no existiría y la
    // pantalla no se mediría.
    () => _alta(
      Perfil(
        nombre: 'Ana María Restrepo',
        fechaNacimiento: DateTime(2014, 3, 10),
        pais: 'CO',
        terminos: AceptacionDeTerminos(version: 'v1', aceptadaEn: _hoy),
      ),
      paso: 4,
    ),
  ),
  PantallaMedible(
    'confirmación del acudiente',
    // La añadió la feature 006, y la encontró el cerrojo A15: llevaba
    // desde la 004 **sin que nadie la midiera**. Es la pantalla que un
    // acudiente abre en su teléfono para autorizar los datos de su hijo, y
    // nadie había comprobado que se lea con la letra grande.
    //
    // El texto informativo va largo a propósito: es lo que de verdad lleva
    // dentro, y un texto corto nunca desborda.
    () => PantallaConfirmacion(
      versionDelTexto: 'v1',
      textoInformativo:
          'Tratamiento de datos personales de menores de edad. '
          'La información que registra su hijo o hija —asistencia a las '
          'sesiones, esfuerzo percibido y molestias— se usa únicamente '
          'para que su entrenador ajuste el entrenamiento. No se comparte '
          'con terceros, no se usa con fines publicitarios y no se emplea '
          'para entrenar modelos. Puede retirar esta autorización cuando '
          'quiera, desde este mismo enlace y sin pasar por el entrenador.',
      alConfirmar: (_) async => null,
    ),
  ),
  PantallaMedible(
    'plan',
    () => PantallaPlan(
      plan: _plan(),
      versionMetodologia: '3.6.0',
      nadadores: const [
        Nadador(
          id: 'n1',
          nombre: 'Juan Esteban Restrepo',
          categoria: Categoria.precompetitivo,
          estiloObjetivo: Estilo.libre,
        ),
      ],
      conConsentimiento: const {'n1'},
    ),
  ),
  // Ajustes, de la feature 007. Es la pantalla más larga de la app y la que
  // lleva los textos legales dentro, así que si algo desborda al 200%, es
  // aquí. Se monta con el perfil de una menor **con constancia de
  // consentimiento**, que es el caso con más contenido: el de un adulto no
  // tiene esa sección y la dejaría sin medir.
  PantallaMedible(
    'ajustes',
    () => PantallaAjustes(
      uid: 'u1',
      nadadorId: 'n1',
      repositorioPerfil: _PerfilDePrueba(),
      constancias: _ConstanciaDePrueba(),
      derechos: DerechosDelTitular(
        nadadores: RepositorioNadadoresMemoria(),
        registros: _RegistrosEnMemoria(),
        asignaciones: RepositorioAsignacionesMemoria(),
      ),
    ),
  ),

  // Las dos pantallas del macrociclo (feature 009).
  //
  // **Montadas con contenido, no vacías.** La de estructura se abre con la
  // fecha puesta para que el banco mida los tres bloques editables con sus
  // razones, que es donde está el contenido largo: «Acumulación, las primeras
  // 8 semanas: es la base, y se queda con lo que no es transformación ni
  // afinación» al 200% de letra en un teléfono de 360 puntos.
  //
  // Montarla sin fecha habría medido una tarjeta y dos frases, y la 005 ya
  // enseñó lo que eso cuesta: con un plan sin fase ATR, media pantalla del
  // plan no se pintaba en ninguna prueba, y al añadir la fase aparecieron dos
  // desbordes que llevaban ahí desde la feature 002.
  PantallaMedible(
    'macrociclo — estructura',
    () => PantallaEstructura(
      ficha: _nadadorDePrueba,
      biblioteca: _biblioteca(),
      versionMetodologia: '3.6.0',
      hoy: _hoy,
      competenciaInicial: _hoy.add(const Duration(days: 97)),
      planes: RepositorioPlanesMemoria(),

      macrociclos: RepositorioMacrociclosMemoria(),
      alConfirmar: (_) {},
    ),
  ),
  // El `Ver Plan` del nadador, con un macrociclo de catorce semanas entregado
  // y algunas sesiones ya marcadas.
  //
  // **Es la pantalla más larga de la app** y la que más controles de plegado
  // lleva: catorce semanas, cuarenta y dos sesiones, cada una con su
  // `ExpansionTile`. Si uno de esos controles no alcanza el área pulsable al
  // 200% de letra, el contenido es alcanzable en teoría y no en la práctica
  // (M22). Y la lista de pendientes crece con lo que el nadador no marcó, así
  // que se monta con dos sin marcar para que ese aviso también se mida.
  PantallaMedible(
    'macrociclo — el del nadador',
    () => PantallaMiMacrociclo(
      nadadorId: 'n1',
      macrociclos: _MacrociclosDelBanco(),
      planes: _PlanesDelBanco(),
      registros: _RegistrosDelBanco(),
      // Dentro del segundo mesociclo, con sesiones pasadas sin marcar.
      hoy: _hoy.add(const Duration(days: 60)),
      sinMacrociclo: const SizedBox.shrink(),
    ),
  ),
  // El `Análisis` del entrenador (feature 010). Dos pantallas y las dos se
  // miden, porque son dos disposiciones distintas: la lista de nadadores con
  // su marca de molestia, y la lectura completa de una, que es larga.
  //
  // **La lectura se monta con una molestia a propósito.** Es el bloque con
  // más texto y el que lleva un `Aviso` con título, mensaje y detalle dentro
  // de una tarjeta ya anidada: si algo se sale al 200% de letra, se sale ahí.
  // `CabeceraSeccion` perdió un `Flexible` durante cuatro features porque
  // todos los títulos que el banco montaba eran cortos.
  PantallaMedible(
    'análisis — sus nadadores',
    () => PantallaAnalisis(
      nadadores: _nadadores(),
      macrociclos: _MacrociclosDelBanco(),
      planes: _PlanesDelBanco(),
      registros: _RegistrosConMolestiaDelBanco(),
      molestias: _MolestiasDelBanco(),
      hoy: _hoy.add(const Duration(days: 60)),
    ),
  ),
  PantallaMedible(
    'análisis — la lectura de una nadadora',
    () => LecturaDeUnNadador(
      nadador: _nadadorDePrueba,
      macrocicloId: 'macro-1',
      macrociclos: _MacrociclosDelBanco(),
      planes: _PlanesDelBanco(),
      registros: _RegistrosConMolestiaDelBanco(),
      hoy: _hoy.add(const Duration(days: 60)),
    ),
  ),
  PantallaMedible(
    'macrociclo — revisar',
    () => PantallaRevisarMacrociclo(
      guardado: _macrocicloParaElBanco(),
      hoy: _hoy,
      planes: RepositorioPlanesMemoria(),
      asignaciones: RepositorioAsignacionesMemoria(),
      macrociclos: RepositorioMacrociclosMemoria(),
    ),
  ),
  // **Al FINAL de la lista a propósito** (029). La guarda anti-vacía de
  // `area_pulsable_test.dart` mide `pantallasDeLaApp().first`, así que meter
  // delante una pantalla sin nada pulsable —el aviso es texto y nada más— la
  // hacía fallar. No era un defecto de la pantalla ni de la guarda: es que la
  // guarda depende del ORDEN de esta lista, y eso queda anotado en
  // research.md como F16.
  // **Las pantallas de la 029, con SUS llamadas puestas.**
  //
  // El banco mide una pantalla nueva **solo si se le suministran sus
  // llamadas**: la 022 lo arregló y encontró DOS defectos reales, y la 028 le
  // dio SEIS pantallas y encontró TRES más. Es historial, no promesa.
  //
  // Su ventana de 800×600 **no construye lo que queda bajo el pliegue**, y lo
  // que no alcance se reporta NO MEDIDO con su razón.
  PantallaMedible(
    'aviso de mi cita — sin nada pendiente',
    () => _comoLoEnvuelveElHub(const AvisoDeMiCita(
      tieneCita: false,
      horaConPagoEnCamino: null,
      horaQueSePerdio: null,
    )),
  ),
  PantallaMedible(
    'aviso de mi cita — el pago va en camino',
    () => _comoLoEnvuelveElHub(const AvisoDeMiCita(
      tieneCita: false,
      horaConPagoEnCamino: 'h-uno',
      horaQueSePerdio: null,
    )),
  ),
  // **La más larga de las cuatro, y por eso la que más interesa**: es el texto
  // que le dice que su dinero se quedó sin hora, y Flutter recorta en silencio.
  PantallaMedible(
    'aviso de mi cita — la hora se perdió',
    () => _comoLoEnvuelveElHub(const AvisoDeMiCita(
      tieneCita: false,
      horaConPagoEnCamino: null,
      horaQueSePerdio: 'h-uno',
    )),
  ),
  PantallaMedible(
    'devoluciones pendientes — ninguna',
    () => _comoLoEnvuelveElHub(const DevolucionesPendientes(peticiones: [])),
  ),
  // Dos peticiones, no una: **dos hijos con la misma clave tiran la pantalla
  // entera** con «Duplicate keys found», y con una sola eso no se ve.
  PantallaMedible(
    'devoluciones pendientes — dos por resolver',
    () => _comoLoEnvuelveElHub(DevolucionesPendientes(
      peticiones: [
        PeticionDeDevolucion(
          id: 'p-uno',
          nadadorId: 'ficha-ana',
          referencia: 'ficha-ana|cita|h-uno|1766750400000',
          horaQueNoAlcanzo: 'h-uno',
          pedidaEn: _hoy,
        ),
        PeticionDeDevolucion(
          id: 'p-dos',
          nadadorId: 'ficha-camila',
          referencia: 'ficha-camila|cita|h-dos|1766754000000',
          horaQueNoAlcanzo: 'h-dos',
          pedidaEn: _hoy,
        ),
      ],
      alMarcarResuelta: (_) {},
    )),
  ),
];

/// La ficha con la que se mide: completa y con anotaciones del entrenador, que
/// es el caso con más texto en los dos modelos.
const Nadador _nadadorDePrueba = Nadador(
  id: 'n1',
  nombre: 'Ana María Restrepo Vélez',
  categoria: Categoria.precompetitivo,
  estiloObjetivo: Estilo.libre,
  pruebaObjetivo: '200 Libre',
  diagnosticoTecnico: [
    'pierde el agarre al fatigarse',
    'respiración tardía en el segundo 50',
  ],
);

/// Un macrociclo derivado de verdad, para medir la pantalla de revisión.
///
/// Se construye sin tocar repositorios: `derivarMacrociclo` es síncrono y puro,
/// y `MacrocicloGuardado` es un objeto de valor. El banco necesita
/// constructores síncronos, así que los identificadores se ponen a mano — es
/// lo único que el almacenamiento habría añadido.
MacrocicloGuardado _macrocicloParaElBanco() {
  final competencia = _hoy.add(const Duration(days: 97));

  final propuesto = esqueletoParaMacrociclo(
    fechaDeCompetencia: competencia,
    hoy: _hoy,
    categoria: Categoria.precompetitivo,
  );

  final derivado =
      derivarMacrociclo(
            estructura: EstructuraConfirmada(
              modeloDeLaPrueba:
                  '200 libre: umbral alto sostenido, viraje rápido y los '
                  'últimos 25 sin perder la frecuencia.',
              modeloDelNadador:
                  'Crol dominante, pierde el agarre al fatigarse, recupera '
                  'bien entre series y responde a los retos cortos.',
              bloques: propuesto.bloques,
              confirmadaEn: _hoy,
              diasPorSemana: const [1, 3, 5],
              duracionSesionMinutos: 90,
              longitudPiscina: 25,
            ),
            ficha: _nadadorDePrueba,
            biblioteca: _biblioteca(),
            versionMetodologia: '3.6.0',
            nombre: 'Hacia el Departamental de fin de año',
            fechaDeCompetencia: competencia,
          )
          as MacrocicloDerivado;

  const ids = ['p1', 'p2', 'p3'];

  return MacrocicloGuardado(
    macrociclo: derivado.macrocicloConLosIds(ids).copiarCon(id: 'macro-1'),
    mesociclos: [
      for (var i = 0; i < derivado.mesociclos.length; i++)
        derivado.mesociclos[i].copiarCon(id: ids[i], macrocicloId: 'macro-1'),
    ],
  );
}

class _PerfilDePrueba implements RepositorioPerfil {
  @override
  Future<Perfil> obtener(String uid) async => Perfil(
    nombre: 'Ana María Restrepo Vélez',
    fechaNacimiento: DateTime(2014, 3, 7),
    pais: 'CO',
    terminos: AceptacionDeTerminos(version: 'v1', aceptadaEn: _hoy),
  );
}

class _ConstanciaDePrueba implements LectorDeConstancias {
  @override
  Future<ConstanciaDeConsentimiento?> de(String nadadorId) async =>
      ConstanciaDeConsentimiento(
        vigente: true,
        alcances: const {Alcance.datosDeEntrenamiento},
        versionDelTexto: 'v1',
        otorgadoEn: _hoy,
      );
}

// ---------------------------------------------------------------------------
// Dobles. Lo mínimo para que las pantallas se pinten.
// ---------------------------------------------------------------------------

/// El macrociclo del banco, ya entregado y con identificadores.
///
/// Los tres dobles de abajo responden **al instante y sin `Future` pendiente**:
/// el banco monta las pantallas con dos bombeos, y un doble que tardara dejaría
/// la pantalla midiendo su `CircularProgressIndicator` en lugar de su
/// contenido. Eso es la trampa que la feature 005 documenta: un banco que mide
/// un `Column` de juguete siempre pasa.
MacrocicloGuardado _entregadoParaElBanco() {
  final guardado = _macrocicloParaElBanco();

  return MacrocicloGuardado(
    macrociclo: guardado.macrociclo.copiarCon(estado: EstadoPlan.publicado),
    mesociclos: [
      for (final mesociclo in guardado.mesociclos)
        mesociclo.copiarCon(estado: EstadoPlan.publicado),
    ],
  );
}

class _MacrociclosDelBanco implements RepositorioMacrociclos {
  @override
  Future<List<Macrociclo>> deNadador(String nadadorId) async => [
    _entregadoParaElBanco().macrociclo,
  ];

  @override
  Future<Macrociclo?> obtener(String id) async =>
      _entregadoParaElBanco().macrociclo;

  @override
  Future<Map<String, String>> macrocicloPorNadador() async => {
    _entregadoParaElBanco().macrociclo.nadadorId: 'macro-1',
  };

  @override
  Future<String> guardarBorrador(Macrociclo macrociclo) async => 'macro-1';

  @override
  Future<void> guardarAprobado(Macrociclo m, Map<String, dynamic> a) async {}

  @override
  Future<void> publicar(String id) async {}

  @override
  Future<void> anunciarElReajuste(
    String id, {
    required List<String> mesociclos,
    required ReajusteAnunciado aviso,
  }) async {}

  @override
  Future<Map<String, dynamic>> exportar(String id) async => {};
}

class _PlanesDelBanco implements RepositorioPlanes {
  @override
  Future<Plan?> obtener(String id) async {
    for (final mesociclo in _entregadoParaElBanco().mesociclos) {
      if (mesociclo.id == id) return mesociclo;
    }
    return null;
  }

  @override
  Future<List<Plan>> listar({Categoria? categoria, EstadoPlan? estado}) async =>
      _entregadoParaElBanco().mesociclos;

  @override
  Future<String> guardarBorrador(Plan plan) async => plan.id ?? 'p1';

  @override
  Future<void> guardarAprobado(Plan p, Map<String, dynamic> a) async {}

  @override
  Future<void> publicar(String id) async {}

  @override
  Future<Plan> crearVersionDesde(String id) async =>
      _entregadoParaElBanco().mesociclos.first;

  @override
  Future<Map<String, dynamic>> exportar(String id) async => {};

  @override
  Future<void> borrar(String id) async =>
      throw UnimplementedError('este doble no borra planes');
}

/// Dos sesiones marcadas del primer mesociclo, para que la portada enseñe una
/// adherencia de verdad y la lista de pendientes no llegue vacía.
class _RegistrosDelBanco implements RepositorioRegistros {
  @override
  Future<List<RegistroDeSesion>> obtenerDePlan(
    String nadadorId,
    String planId,
  ) async {
    if (planId != 'p1') return const [];

    final sesiones = _entregadoParaElBanco().mesociclos.first.sesiones;
    return [
      for (final sesion in sesiones.take(2))
        RegistroDeSesion(
          nadadorId: nadadorId,
          planId: planId,
          sesionId: sesion.id ?? '',
          versionDePlan: '3.6.0',
          realizada: true,
          registradoEn: _hoy,
          rpePercibido: 6,
          observaciones: 'Me costó el último 100, pero lo saqué.',
        ),
    ];
  }

  @override
  Future<RegistroDeSesion?> obtener(String id) async => null;

  @override
  Future<void> guardar(RegistroDeSesion registro) async {}

  @override
  Future<Map<String, dynamic>> exportar(String nadadorId) async => {};

  @override
  Future<void> eliminarDe(String nadadorId) async {}

  @override
  Future<Map<String, Set<String>>> nadadoresConRegistros() async => {'n1': {'p1'}};
}

/// Como `_RegistrosDelBanco`, **y con una molestia**.
///
/// El `Análisis` de la feature 010 enseña la molestia en dos sitios —arriba,
/// junta, y dentro de la sesión que la produjo—, y ese es el bloque con más
/// texto de la pantalla. Sin una molestia sembrada, el banco mediría la
/// pantalla sin su caso más largo, que es exactamente el error que la feature
/// 005 cometió con el plan sin fase ATR.
class _RegistrosConMolestiaDelBanco implements RepositorioRegistros {
  @override
  Future<List<RegistroDeSesion>> obtenerDePlan(
    String nadadorId,
    String planId,
  ) async {
    if (planId != 'p1') return const [];

    final sesiones = _entregadoParaElBanco().mesociclos.first.sesiones;

    return [
      for (final (indice, sesion) in sesiones.take(3).indexed)
        RegistroDeSesion(
          nadadorId: nadadorId,
          planId: planId,
          sesionId: sesion.id ?? '',
          versionDePlan: '3.6.0',
          realizada: indice != 1,
          registradoEn: _hoy,
          rpePercibido: 6 + indice,
          observaciones: 'Me costó el último 100, pero lo saqué.',
          molestia: indice == 0
              ? const ReporteDeMolestia(
                  descripcion:
                      'Me molesta el hombro derecho cuando salgo del viraje '
                      'y aprieto el primer 50.',
                  zonaDelCuerpo: 'Hombro derecho',
                )
              : null,
        ),
    ];
  }

  @override
  Future<RegistroDeSesion?> obtener(String id) async => null;

  @override
  Future<void> guardar(RegistroDeSesion registro) async {}

  @override
  Future<Map<String, dynamic>> exportar(String nadadorId) async => {};

  @override
  Future<void> eliminarDe(String nadadorId) async {}

  @override
  Future<Map<String, Set<String>>> nadadoresConRegistros() async => {'n1': {'p1'}};
}

/// Quién contó una molestia, para que la lista la marque.
class _MolestiasDelBanco implements LectorDeMolestias {
  @override
  Future<List<MolestiaEnlazada>> recientesDe(
    String nadadorId, {
    required DateTime desde,
  }) async => const [];

  @override
  Future<Set<String>> quienesReportaron({required DateTime desde}) async => {
    'n1',
  };
}

class _RegistrosEnMemoria implements RepositorioRegistros {
  @override
  Future<Map<String, Set<String>>> nadadoresConRegistros() async {
    final porNadador = <String, Set<String>>{};
    for (final registro in _guardados.values) {
      porNadador
          .putIfAbsent(registro.nadadorId, () => <String>{})
          .add(registro.planId);
    }
    return porNadador;
  }

  final Map<String, RegistroDeSesion> _guardados = {};

  @override
  Future<RegistroDeSesion?> obtener(String id) async => _guardados[id];

  @override
  Future<List<RegistroDeSesion>> obtenerDePlan(String n, String p) async =>
      _guardados.values.toList();

  @override
  Future<void> guardar(RegistroDeSesion registro) async =>
      _guardados[registro.id] = registro;

  @override
  Future<Map<String, dynamic>> exportar(String nadadorId) async => {};

  @override
  Future<void> eliminarDe(String nadadorId) async => _guardados.clear();
}

class _BandejaEnMemoria implements BandejaDeSalida {
  final Map<String, EnvioPendiente> _envios = {};

  @override
  Future<void> encolar(String id) async =>
      _envios[id] = EnvioPendiente(registroId: id);

  @override
  Future<List<EnvioPendiente>> pendientes() async =>
      _envios.values.where((e) => e.esperaEnvio).toList();

  @override
  Future<EnvioPendiente?> estadoDe(String id) async => _envios[id];

  @override
  Future<void> actualizar(EnvioPendiente envio) async =>
      _envios[envio.registroId] = envio;
}

class _SinRed implements EstadoDeRed {
  @override
  Future<bool> hayConexion() async => false;

  @override
  Stream<bool> get cambios => const Stream<bool>.empty();
}

class _TransporteQuieto implements EnvioDeRegistros {
  @override
  Future<DateTime> enviar(RegistroDeSesion registro) async => _hoy;
}

/// La ficha con la que se mide la lista de preguntas. Completa: sin categoría
/// la pantalla enseñaría el aviso en lugar de las seis preguntas, y mediríamos
/// un cartel.
RepositorioNadadores _nadadores() {
  final repositorio = RepositorioNadadoresMemoria();
  unawaited(
    repositorio.guardar(
      const Nadador(
        id: 'n1',
        nombre: 'Juan Esteban Restrepo',
        // Pertenece al grupo de su entrenador: desde el hallazgo 1-a la pantalla
        // de pedir lo comprueba, y sin esto estas pantallas se miden vacías.
        comunidadId: 'c-entrenador',
        categoria: Categoria.precompetitivo,
        estiloObjetivo: Estilo.libre,
        pruebaObjetivo: '200 Libre',
      ),
    ),
  );
  return repositorio;
}

/// Sin petición mandada, para que lo que se mida sea la lista.
class _PeticionesDePrueba implements RepositorioPeticiones {
  @override
  Future<PeticionDePlan?> miPeticion(String nadadorId) async => null;

  @override
  Future<List<PeticionDePlan>> cola() async => const [];

  @override
  Future<void> enviar({
    required String nadadorId,
    required RespuestasDePeticion respuestas,
  }) async {}

  @override
  Future<void> marcarEnRevision(String nadadorId) async {}
}

/// Un ejercicio de la Biblioteca **de verdad**, por su nombre exacto.
///
/// **No se inventan nombres aquí.** El FR-004 de la 002 exige los nombres de la
/// Biblioteca carácter por carácter, y lo que US3 de la 016 promete es que
/// colapsar cuatro series en una línea no pierde ninguno. Un fixture con
/// nombres inventados mediría que no se pierden cuatro cadenas cualesquiera, no
/// que no se pierde la Biblioteca.
///
/// Falla ruidosamente si el nombre no está: un banco que monta un ejercicio que
/// no existe prueba algo que la app no hace.
Ejercicio _deLaBiblioteca(String nombre) {
  final resultado = _biblioteca().buscar(nombre, estilo: Estilo.libre);
  return switch (resultado) {
    EjercicioEncontrado(:final ejercicio) => ejercicio,
    EjercicioAmbiguo() => throw StateError(
      '«$nombre» es ambiguo en la Biblioteca: el banco tiene que decir el '
      'estilo',
    ),
    EjercicioNoEncontrado() => throw StateError(
      '«$nombre» no está en la Biblioteca. Un fixture que monta un ejercicio '
      'inexistente mide algo que la app no hace',
    ),
  };
}

/// La sesión que monta el banco, para mirarla desde una prueba.
///
/// **Es la misma instancia de datos que la pantalla**, no una copia parecida:
/// la promesa de US3 de la 016 es que la pantalla enseña una línea y el dominio
/// conserva las cuatro series, y comprobar eso contra otra sesión no comprobaría
/// nada.
Sesion sesionDelBanco() => _sesion(id: 's1', fecha: _hoy);
