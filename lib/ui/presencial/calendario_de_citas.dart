/// El calendario de citas presenciales, el de ella.
///
/// Los cuatro pasos de la D0: entrar aquí → pedir y organizar la cita → pagarla
/// → que la app confirme la asignación.
///
/// **La cotización y las reglas van JUNTAS y ANTES del botón de pagar** (FR-013,
/// FR-014): una regla que una familia conoce solo cuando ya le costó algo es el
/// patrón que el principio VI prohíbe, y una cotización por desplazamiento es
/// justo donde más fácil se esconde el importe final.
library;

import 'package:flutter/material.dart';
import 'package:natacion_app/dominio/presencial/cita.dart';
import 'package:natacion_app/ui/componentes/tarjeta.dart';
import 'package:natacion_app/dominio/suscripcion/niveles.dart';

class CalendarioDeCitas extends StatefulWidget {
  const CalendarioDeCitas({
    required this.horas,
    required this.ahora,
    required this.alPedirLaHora,
    this.miCita,
    this.alTrasladarLaCita,
    this.noSePudoLeer = false,
    this.miCuentaId,
    this.horaConPagoEnCamino,
    this.horaQueSePerdio,
    this.horaQueOtraPersonaTomo,
    this.alEscogerOtroHorario,
    this.alPedirLaDevolucion,
    this.devolucionPedida = false,
    super.key,
  });

  final List<HoraAbierta> horas;
  final DateTime ahora;
  final void Function(HoraAbierta hora, String? direccion) alPedirLaHora;
  final CitaPresencial? miCita;
  final void Function(CitaPresencial cita)? alTrasladarLaCita;

  /// **La lectura falló**, que NO es «el entrenador no ha abierto ninguna».
  ///
  /// Sin esto, las dos cosas se veían iguales y la pantalla afirmaba la
  /// segunda. Es el mismo defecto que tenía el enlace del acudiente: un fallo
  /// indistinguible de un estado legítimo, y la familia sin saber a quién
  /// preguntar.
  final bool noSePudoLeer;

  /// Quién es ella, **para no decirle que otra familia tomó lo que apartó ella**.
  ///
  /// Es el id de la cuenta, que es lo que queda escrito en `sostenidaPor`. Sin
  /// esto, apartar una hora hacía que la pantalla contestara «Esa hora ya la
  /// tomó otra familia» sobre la hora que ella misma acababa de apartar, un
  /// segundo antes. Lo vio el recorrido del 2026-12-24.
  final String? miCuentaId;
  /// **La hora cuyo pago va en camino** (029, FR-016).
  ///
  /// Sale de la solicitud de pago y **nunca de un campo de la cita**: una cita
  /// que no se ha confirmado no debe existir (FR-012). Llega desde el mismo
  /// `EstadoNadador` que lee el aviso donde ella entra (FR-011).
  final String? horaConPagoEnCamino;

  /// **La hora que se perdió con su dinero ya pagado** (FR-015).
  ///
  /// **Nunca es lo mismo que [horaQueOtraPersonaTomo]**: esta dice que pagó y
  /// perdió la hora, y aquella que no ha pagado nada. Confundirlas le dice a
  /// una familia que perdió dinero cuando no, o que no cuando sí.
  final String? horaQueSePerdio;

  /// **La hora que otra persona tomó, negada antes del formulario** (FR-014b).
  final String? horaQueOtraPersonaTomo;

  /// **Ya pidió la devolución** (FR-015d). Se le dice que la hace él y que
  /// no es inmediata, para que nadie espere algo automático que no viene.
  final bool devolucionPedida;

  /// Qué hacer con un pago que se quedó sin hora: las dos salidas.
  ///
  /// **Se ofrecen juntas y ninguna viene preseleccionada.**
  final void Function(String horaId)? alEscogerOtroHorario;
  final void Function()? alPedirLaDevolucion;

  @override
  State<CalendarioDeCitas> createState() => _CalendarioDeCitasState();
}

class _CalendarioDeCitasState extends State<CalendarioDeCitas> {
  final TextEditingController _direccion = TextEditingController();
  bool _enMiCasa = false;
  HoraAbierta? _elegida;

  @override
  void dispose() {
    _direccion.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cita = widget.miCita;
    if (cita != null) return _laCitaQueTengo(cita);

    // **Las tres situaciones de un pago, y NUNCA se colapsan entre sí.**
    //
    // Van antes que el calendario porque cada una le dice a la familia algo que
    // tiene que leer ahora: su dinero va en camino, su dinero se quedó sin
    // hora, o la hora se la llevó otra persona y **no se le ha cobrado nada**.
    final enCamino = widget.horaConPagoEnCamino;
    if (enCamino != null) {
      return Tarjeta(
        key: Key('pago-en-camino-$enCamino'),
        child: const Text(
          'Tu pago va en camino. En cuanto se confirme verás aquí tu cita. '
          'La hora queda apartada mientras tanto.',
        ),
      );
    }

    // **Ya la pidió, y se le dice qué pasa ahora** (FR-015d).
    //
    // La D2 metió a una persona en este camino a propósito, así que la app no
    // puede dejarle creer que el dinero vuelve solo. Decirlo en voz alta es lo
    // único honesto: **nadie debe esperar algo automático que no viene**.
    if (widget.devolucionPedida) {
      return const Tarjeta(
        key: Key('devolucion-pedida'),
        child: Text(
          'Pedimos tu devolución. La hace tu entrenador a mano, por el mismo '
          'medio con el que pagaste, así que no es inmediata: puede tardar '
          'unos días. No tienes que hacer nada más.',
        ),
      );
    }

    final perdida = widget.horaQueSePerdio;
    if (perdida != null) {
      return Tarjeta(
        key: Key('la-hora-se-perdio-$perdida'),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Tu pago llegó cuando esa hora ya la había tomado otra persona. '
              'Tu dinero no se perdió: escoge otro horario con lo que ya '
              'pagaste, o pide que te lo devolvamos.',
            ),
            const SizedBox(height: 12),
            // **Las dos juntas, y ninguna preseleccionada.** Premarcar una
            // sería elegir por ella qué hacer con su dinero.
            FilledButton(
              key: const Key('escoger-otro-horario'),
              onPressed: widget.alEscogerOtroHorario == null
                  ? null
                  : () => widget.alEscogerOtroHorario!(perdida),
              child: const Text('Escoger otro horario'),
            ),
            const SizedBox(height: 8),
            OutlinedButton(
              key: const Key('pedir-la-devolucion'),
              onPressed: widget.alPedirLaDevolucion,
              child: const Text('Pedir la devolución'),
            ),
          ],
        ),
      );
    }

    final tomada = widget.horaQueOtraPersonaTomo;
    if (tomada != null) {
      return Tarjeta(
        key: Key('espacio-ya-tomado-$tomada'),
        // **Carácter a carácter, y es la redacción del entrenador.** Flutter
        // recorta en silencio, así que esta frase se afirma entera en la
        // prueba. Dice que NO se le ha cobrado nada, que es lo que la FR-014b
        // permite prometer porque se le niega antes del formulario.
        child: const Text(
          'Este espacio ya fue tomado por otra persona, escoge otro horario',
        ),
      );
    }

    // **Primero el fallo, y antes que el vacío.** Si no se pudo leer, no se
    // sabe si hay horas o no, así que afirmar que no hay sería inventarse una
    // respuesta. El orden de estas dos puertas ES la corrección.
    if (widget.noSePudoLeer) {
      return const Tarjeta(
        key: Key('no-se-pudieron-leer-las-horas'),
        child: Text(
          'No se pudieron cargar las horas para una sesión presencial. '
          'Puede ser la conexión; vuelve a entrar en un rato.',
        ),
      );
    }

    if (widget.horas.isEmpty) {
      // **Se dice en palabras, no se pinta una rejilla vacía** (FR-004).
      return const Tarjeta(
        key: Key('sin-horas-abiertas'),
        child: Text(
          'Todavía no hay horas abiertas para una sesión presencial. '
          'El entrenador las abre cuando sabe de qué semana dispone.',
        ),
      );
    }

    return Column(
      key: const Key('calendario-de-citas'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final hora in widget.horas) _unaHora(hora),
        if (_elegida != null) ..._loQueSeDiceAntesDePagar(_elegida!),
      ],
    );
  }

  Widget _unaHora(HoraAbierta hora) {
    // **Estas dos claves llevan la hora, y es obligatorio que la lleven.**
    //
    // Eran fijas, y con dos horas en el mismo estado el `Column` acababa con
    // dos hijos de la misma clave: Flutter lanza «Duplicate keys found» y
    // **la pantalla entera se queda en blanco**. Pasó en el recorrido del
    // 2026-12-24 en cuanto una familia apartó una hora habiendo otra tomada.
    // Las claves de pantalla —`sin-horas-abiertas` y las demás— siguen fijas
    // porque de esas solo puede haber una.
    if (hora.yaPaso(widget.ahora)) {
      // **Que pasó va ANTES que estar tomada.** Decirle a una familia que se la
      // tomaron implicaría que si no la habría podido tener, y eso es falso.
      return Tarjeta(
        key: Key('hora-pasada-${hora.id}'),
        child: const Text('Esa hora ya pasó.'),
      );
    }
    if (!hora.estaLibre(widget.ahora)) {
      // **Y antes de culpar a otra familia, se mira si fue ella.** Decirle que
      // se la tomó otra cuando la apartó ella misma es mentirle sobre algo que
      // acaba de hacer, y la deja sin saber qué pasó con su reserva.
      final suya = widget.miCuentaId != null &&
          hora.sostenidaPor == widget.miCuentaId &&
          hora.sigueSostenida(widget.ahora);
      if (suya) {
        return Tarjeta(
          key: Key('hora-apartada-por-ti-${hora.id}'),
          child: const Text(
            'Tienes esta hora apartada un rato mientras se paga. Si no se '
            'paga, vuelve a quedar libre para cualquiera.',
          ),
        );
      }
      return Tarjeta(
        key: Key('hora-ya-reservada-${hora.id}'),
        child: const Text('Esa hora ya la tomó otra familia.'),
      );
    }
    return Tarjeta(
      child: ListTile(
      key: Key('hora-libre-${hora.id}'),
      title: Text(_cuando(hora.empiezaEn)),
      subtitle: Text(
        hora.lugar,
        key: const Key('lugar-de-la-cita'),
      ),
      onTap: () => setState(() => _elegida = hora),
      ),
    );
  }

  List<Widget> _loQueSeDiceAntesDePagar(HoraAbierta hora) => [
        // **El importe completo, antes de cualquier campo de pago** (FR-013).
        // Y nunca el suelo donde pueda leerse como el precio (FR-010).
        Tarjeta(
          child: ListTile(
          key: const Key('cotizacion-de-la-cita'),
          title: Text('Esta sesión cuesta ${pesos(hora.centavosCotizados)}.'),
          subtitle: const Text(
            'Es la cotización de este viaje, no un precio de lista: incluye el '
            'desplazamiento hasta el lugar acordado.',
          ),
          ),
        ),
        // **Las tres reglas de la D2, antes de pagar y en el mismo sitio que el
        // precio** (FR-014).
        const Tarjeta(
          child: ListTile(
          key: Key('reglas-antes-de-pagar'),
          title: Text('Antes de pagar, lo que hay que saber'),
          subtitle: Text(
            'Esta cita se puede trasladar una sola vez a otra hora libre, sin '
            'coste. Si faltas a la cita ya trasladada, hay que pagar una cita '
            'nueva. El dinero solo se devuelve si el entrenador no puede '
            'asistir y no queda ninguna fecha que sirva.',
          ),
          ),
        ),
        CheckboxListTile(
          key: const Key('pedir-en-mi-casa'),
          // **Sin premarcar.** Lo prohíbe el principio VI.
          value: _enMiCasa,
          title: const Text('Prefiero que sea en mi casa o mi unidad'),
          onChanged: (v) => setState(() => _enMiCasa = v ?? false),
        ),
        if (_enMiCasa)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: TextField(
              key: const Key('direccion-de-la-cita'),
              controller: _direccion,
              decoration: const InputDecoration(
                labelText: 'Dirección para esta cita',
                helperText:
                    'Se usa solo para esta cita y no queda guardada: la '
                    'siguiente vuelve a preguntarla.',
              ),
            ),
          ),
        Padding(
          padding: const EdgeInsets.all(16),
          child: FilledButton(
            key: const Key('pagar-la-cita'),
            onPressed: () => widget.alPedirLaHora(
              hora,
              _enMiCasa ? _direccion.text.trim() : null,
            ),
            child: const Text('Pagar y reservar esta hora'),
          ),
        ),
      ];

  Widget _laCitaQueTengo(CitaPresencial cita) => Column(
        key: Key('mi-cita-${cita.id}'),
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Tarjeta(
            child: ListTile(
            key: Key('cita-confirmada-${cita.id}'),
            title: const Text('Tu sesión presencial está confirmada'),
            subtitle: Text(
              '${cita.lugar}. Pagaste ${pesos(cita.centavosPagados)}.',
            ),
            ),
          ),
          if (cita.sePuedeTrasladar && widget.alTrasladarLaCita != null)
            // **Se QUITA y no se deshabilita** cuando ya se trasladó: un señuelo
            // apagado está prohibido desde la 007 (H12).
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: OutlinedButton(
                key: Key('trasladar-la-cita-${cita.id}'),
                onPressed: () => widget.alTrasladarLaCita!(cita),
                child: const Text('Trasladar esta cita'),
              ),
            )
          else if (cita.yaSeTraslado)
            const Tarjeta(
              child: ListTile(
              key: Key('ya-se-traslado-una-vez'),
              title: Text('Esta cita ya se trasladó una vez.'),
              subtitle: Text(
                'Una sesión se traslada una sola vez. Si no puedes asistir a '
                'esta, habrá que pedir una cita nueva.',
              ),
              ),
            ),
        ],
      );

  String _cuando(DateTime cuando) =>
      '${cuando.day}/${cuando.month} a las '
      '${cuando.hour.toString().padLeft(2, '0')}:'
      '${cuando.minute.toString().padLeft(2, '0')}';
}
