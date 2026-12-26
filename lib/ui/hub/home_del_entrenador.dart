/// La portada del entrenador: cuatro números.
///
/// Son cuentas, no juicios, y **ninguno mueve un plan de estado** (H18).
/// «Cuántos esperan aprobación» no dice si están bien; firmar sigue siendo un
/// acto suyo en la pantalla del plan, que es lo que el principio IV no delega.
///
/// Por eso aquí no hay ni un botón de aprobar, firmar, publicar o entregar.
library;

import 'package:flutter/material.dart';
import 'package:natacion_app/ui/presencial/devoluciones_pendientes.dart';
import 'package:natacion_app/dominio/presencial/peticion_de_devolucion.dart';
import 'package:natacion_app/dominio/encuentro/encuentro.dart';
import 'package:natacion_app/dominio/hub/resumen_del_entrenador.dart';
import 'package:natacion_app/ui/componentes/aviso.dart';
import 'package:natacion_app/ui/componentes/cuadro_de_icono.dart';
import 'package:natacion_app/ui/componentes/estado_vacio.dart';
import 'package:natacion_app/ui/componentes/tarjeta.dart';
import 'package:natacion_app/dominio/presencial/cita.dart';
import 'package:natacion_app/ui/presencial/horas_del_entrenador.dart';
import 'package:natacion_app/ui/encuentro/plazas_del_entrenador.dart';
import 'package:natacion_app/ui/tema/avisos.dart';
import 'package:natacion_app/ui/tema/espaciado.dart';
import 'package:natacion_app/ui/tema/tipografia.dart';

class HomeDelEntrenador extends StatelessWidget {
  const HomeDelEntrenador({
    super.key,
    required this.resumen,
    this.noSePudoContar,
    this.alMirar,
    this.ingresosEsperando,
    this.noSePudieronLeerLosIngresos,
    this.alVerLasSolicitudes,
    this.plazasDeEncuentro = const [],
    this.alOfrecerUnaPlaza,
    this.alRetirarUnaPlaza,
    this.horasAbiertas = const [],
    this.devolucionesPendientes = const [],
    this.alMarcarDevolucionResuelta,
    this.alAbrirUnaHora,
    this.alRetirarUnaHora,
    this.alNoPoderAsistir,

  });

  /// Nulo mientras se cuenta. No se enseñan ceros como si fueran datos.
  final ResumenDelEntrenador? resumen;

  /// Por qué no se pudo contar, si no se pudo.
  ///
  /// **Esto lo encontró la app en vivo.** Un documento con una forma que el
  /// cliente no esperaba lanza un error que no es ninguno de los fallos con
  /// nombre del proyecto, y la portada se quedaba girando para siempre. Girar
  /// sin fin no se distingue de «está tardando»: hay que decirlo.
  final String? noSePudoContar;

  /// Las medias horas que ha ofrecido (021).
  final List<PlazaDeEncuentro> plazasDeEncuentro;

  /// Como ofrece una. Nulo deja la seccion fuera.
  final void Function(DateTime empiezaEn, String enlace)? alOfrecerUnaPlaza;

  /// Como retira una.
  final void Function(String plazaId)? alRetirarUnaPlaza;

  /// Las horas abiertas para una sesión presencial (022).
  final List<HoraAbierta> horasAbiertas;

  /// **Las devoluciones que él debe** (029, FR-015c).
  ///
  /// Su marca de resuelta ausente es lo que las mantiene delante de él, y la
  /// SC-005b convierte quedarse sin resolver en fallo, no en un borde callado.
  final List<PeticionDeDevolucion> devolucionesPendientes;

  /// Cerrar una que ya resolvió a mano en la pasarela. **Nulo sin servidor**:
  /// un botón que no puede terminar lo que empieza no se enseña (H12).
  final void Function(String peticionId)? alMarcarDevolucionResuelta;

  final void Function(DateTime, String, int)? alAbrirUnaHora;
  final void Function(String horaId)? alRetirarUnaHora;

  /// **Solo él, y solo por su propia ausencia.** No hay vía del lado de ella.
  final void Function(CitaPresencial cita)? alNoPoderAsistir;


  /// Qué hacer cuando se toca un número: abrir esos planes en `Ver Plan`.
  final void Function(QueMirar)? alMirar;

  /// Cuántas solicitudes de ingreso esperan. Nulo si no se pudieron leer.
  ///
  /// Hallazgo 4 de la tanda de correcciones: su portada no decía nada de una
  /// solicitud nueva, así que la única forma de encontrar una era ir a buscarla
  /// a la sub-pestaña `Solicitudes` de `Generar`. Alguien que pide entrar y no
  /// recibe respuesta en días no sabe si lo pensó o lo ignoraron.
  ///
  /// **Llega aparte del resumen, y eso es el arreglo.** El resumen se construye
  /// de los planes, dentro del `try` de `_recargar`; si el recuento viviera ahí,
  /// un fallo al leer las solicitudes se llevaría la portada entera. La cola ya
  /// había aprendido esto: lee sus ingresos en su propio método, «aparte de
  /// `_cargar` a propósito», dice su comentario.
  final int? ingresosEsperando;

  /// Por qué no se pudieron leer las solicitudes, si no se pudieron.
  final String? noSePudieronLeerLosIngresos;

  /// Llevar a la cola, que es donde se deciden.
  final VoidCallback? alVerLasSolicitudes;

  /// El aviso de las solicitudes, que va **en las tres ramas de abajo**.
  ///
  /// Si solo fuera en la normal, un fallo contando planes lo escondería, y
  /// entonces leerlas aparte no habría servido de nada.
  List<Widget> _loDeLasSolicitudes() {
    final esperando = ingresosEsperando;
    final fallo = noSePudieronLeerLosIngresos;

    if (fallo != null) {
      return [
        Aviso(
          claveDelMensaje: const Key('home-ingresos-no-se-pudieron-leer'),
          tono: TonoDeAviso.error,
          icono: Icons.person_add_disabled_outlined,
          mensaje:
              'No se pudo leer si alguien quiere entrar en tu comunidad. '
              'Puede que haya alguien esperando.',
        ),
        const SizedBox(height: Espaciado.normal),
      ];
    }

    if (esperando == null || esperando == 0) return const [];

    return [
      Aviso(
        claveDelMensaje: const Key('home-ingresos-esperando'),
        tono: TonoDeAviso.informativo,
        icono: Icons.person_add_alt_outlined,
        mensaje: esperando == 1
            ? 'Alguien quiere entrar en tu comunidad.'
            : '$esperando personas quieren entrar en tu comunidad.',
        acciones: [
          if (alVerLasSolicitudes != null)
            TextButton(
              key: const Key('home-ver-solicitudes'),
              onPressed: alVerLasSolicitudes,
              child: const Text('Verlas'),
            ),
        ],
      ),
      const SizedBox(height: Espaciado.normal),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final cuentas = resumen;
    final fallo = noSePudoContar;

    if (fallo != null && cuentas == null) {
      return ListView(
        key: const Key('home-entrenador'),
        padding: const EdgeInsets.all(Espaciado.amplio),
        children: [
          ..._loDeLasSolicitudes(),
          Aviso(
            claveDelMensaje: const Key('home-no-se-pudo-contar'),
            tono: TonoDeAviso.error,
            icono: Icons.error_outline,
            mensaje:
                'No se pudieron contar tus planes. Lo que sigue funcionando '
                'es todo lo demás: puedes generar, revisar y entregar.',
          ),
          const SizedBox(height: Espaciado.normal),
          Text(fallo, style: Theme.of(context).textTheme.bodySmall),
        ],
      );
    }

    if (cuentas == null) {
      final solicitudes = _loDeLasSolicitudes();
      return ListView(
        key: const Key('home-entrenador'),
        padding: const EdgeInsets.all(Espaciado.amplio),
        children: [
          ...solicitudes,
          const Center(child: CircularProgressIndicator()),
        ],
      );
    }

    return ListView(
      key: const Key('home-entrenador'),
      padding: const EdgeInsets.all(Espaciado.amplio),
      children: [
        ..._loDeLasSolicitudes(),
        // **Las plazas del encuentro virtual (021).** Van en su portada y no
        // en la ficha de una nadadora porque una media hora no es de nadie
        // hasta que alguien la reserva.
        if (alOfrecerUnaPlaza != null) ...[
          PlazasDelEntrenador(
            plazas: plazasDeEncuentro,
            alOfrecer: alOfrecerUnaPlaza,
            alRetirar: alRetirarUnaPlaza,
          ),
          const SizedBox(height: Espaciado.amplio),
        ],
        // **Las horas de la sesión presencial (022).** Misma razón que las
        // plazas: una hora abierta no es de nadie hasta que alguien la paga.
        if (alAbrirUnaHora != null) ...[
          HorasDelEntrenador(
            horas: horasAbiertas,
            ahora: DateTime.now(),
            alAbrirUnaHora: alAbrirUnaHora!,
            alRetirarUnaHora: alRetirarUnaHora ?? (_) {},
            alNoPoderAsistir: alNoPoderAsistir,
          ),
          const SizedBox(height: Espaciado.amplio),
        ],
        // **Las devoluciones que él debe** (029). Va aquí, junto a sus horas,
        // porque es donde él mira lo de la sesión presencial. La devolución la
        // hace a mano en la pasarela: esto es que la petición le llegue y
        // **se le quede delante** hasta que la cierre (FR-015c).
        if (alAbrirUnaHora != null) ...[
          DevolucionesPendientes(
            peticiones: devolucionesPendientes,
            alMarcarResuelta: alMarcarDevolucionResuelta,
          ),
          const SizedBox(height: Espaciado.amplio),
        ],
        if (cuentas.sinNadaTodavia)
          const EstadoVacio(
            key: Key('home-sin-nada'),
            icono: Icons.auto_awesome_outlined,
            titulo: 'Todavía no has generado ningún plan',
            queHacer:
                'Empieza en «Generar»: declara los datos de la semana y '
                'la app devuelve el microciclo cuadrado para que lo revises.',
          )
        else ...[
          _Numero(
            clave: 'numero-planes',
            etiqueta: 'Planes generados',
            icono: Icons.description_outlined,
            valor: cuentas.planesGenerados,
            que: QueMirar.todos,
            alMirar: alMirar,
          ),
          const SizedBox(height: Espaciado.normal),
          _Numero(
            clave: 'numero-en-uso',
            etiqueta: 'En uso',
            detalle: 'Entregados, y su nadador ya respondió algo',
            icono: Icons.pool_outlined,
            valor: cuentas.enUso,
            que: QueMirar.enUso,
            alMirar: alMirar,
          ),
          const SizedBox(height: Espaciado.normal),
          _Numero(
            clave: 'numero-esperando',
            etiqueta: 'Esperando tu firma',
            detalle: 'Borradores sin nada que impida aprobarlos',
            icono: Icons.draw_outlined,
            valor: cuentas.esperandoAprobacion,
            que: QueMirar.esperandoFirma,
            alMirar: alMirar,
          ),
          const SizedBox(height: Espaciado.normal),
          // **El quinto, que antes no estaba.** Un borrador bloqueado no
          // aparecía en ningún número: no espera firma, y «planes generados»
          // no distingue. Parecía no existir, y es justo el que pide trabajo.
          _Numero(
            clave: 'numero-por-corregir',
            etiqueta: 'Con algo que corregir',
            detalle: 'Borradores que la auditoría todavía no deja firmar',
            icono: Icons.rule_outlined,
            valor: cuentas.porCorregir,
            que: QueMirar.porCorregir,
            alMirar: alMirar,
          ),
          const SizedBox(height: Espaciado.normal),
          _Numero(
            clave: 'numero-sin-asignar',
            etiqueta: 'Aprobados sin entregar',
            detalle: 'Firmados y todavía sin nadador',
            icono: Icons.inbox_outlined,
            valor: cuentas.aprobadosSinAsignar,
            que: QueMirar.aprobadosSinAsignar,
            alMirar: alMirar,
          ),
        ],
      ],
    );
  }
}

class _Numero extends StatelessWidget {
  const _Numero({
    required this.clave,
    required this.etiqueta,
    required this.icono,
    required this.valor,
    required this.que,
    required this.alMirar,
    this.detalle,
  });

  final String clave;
  final String etiqueta;
  final String? detalle;
  final IconData icono;
  final int valor;
  final QueMirar que;
  final void Function(QueMirar)? alMirar;

  @override
  Widget build(BuildContext context) {
    final textos = Theme.of(context).textTheme;
    final esquema = Theme.of(context).colorScheme;

    return Tarjeta(
      // **Contar sin poder ir a verlos deja al entrenador buscándolos a
      // mano.** Tocar el número abre esos planes, y solo esos. Un grupo vacío
      // no se toca: llevaría a una lista en blanco.
      alPulsar: valor == 0 || alMirar == null ? null : () => alMirar!(que),
      child: Row(
        children: [
          CuadroDeIcono(icono: icono),
          const SizedBox(width: Espaciado.amplio),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(etiqueta, style: textos.titleSmall),
                if (detalle != null) ...[
                  const SizedBox(height: Espaciado.minimo),
                  Text(
                    detalle!,
                    style: textos.bodySmall?.copyWith(
                      color: esquema.onSurfaceVariant,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: Espaciado.amplio),
          Text(
            '$valor',
            key: Key(clave),
            // Cifras tabulares: cuatro números en columna que no bailan al
            // cambiar de valor. Es el estilo que el tema de la 005 declara
            // para la notación, por la misma razón.
            style: textos.headlineSmall?.copyWith(
              fontFeatures: Tipografia.cifrasTabulares,
            ),
          ),
        ],
      ),
    );
  }
}
