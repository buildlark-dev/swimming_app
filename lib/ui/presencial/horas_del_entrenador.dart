/// La pantalla del entrenador: abrir horas, cotizarlas y verlas como ella.
///
/// **Por qué no hay ningún control de devolución del lado de ella:** la D2 no le
/// da ninguna vía, así que ofrecerle una muerta sería una promesa falsa. Una
/// familia que falta ya gastó su único traslado o perdió el dinero, por una regla
/// que le dijeron antes de pagar.
///
/// **Y por qué esto NO convierte al entrenador en árbitro**, que es justo lo que
/// la D2 de la 021 se eligió para evitar: **la única culpa que se juzga aquí es
/// la suya propia**. Él no dictamina si la excusa de una familia basta; registra
/// que él no pudo ir. Un entrenador diciendo que no pudo asistir no está
/// juzgando a nadie más.
///
/// **El suelo nunca se pinta como si fuera el precio** (FR-010): aparece solo
/// como el mínimo que él no puede bajar, en su propio campo, y jamás en lo que ve
/// una familia.
library;

import 'package:flutter/material.dart';
import 'package:natacion_app/dominio/presencial/cita.dart';
import 'package:natacion_app/ui/componentes/tarjeta.dart';
import 'package:natacion_app/dominio/suscripcion/niveles.dart';

class HorasDelEntrenador extends StatefulWidget {
  const HorasDelEntrenador({
    required this.horas,
    required this.ahora,
    required this.alAbrirUnaHora,
    required this.alRetirarUnaHora,
    this.citas = const <CitaPresencial>[],
    this.alNoPoderAsistir,
    super.key,
  });

  final List<HoraAbierta> horas;
  final DateTime ahora;
  final void Function(DateTime empiezaEn, String lugar, int cotizacion)
      alAbrirUnaHora;
  final void Function(String horaId) alRetirarUnaHora;
  final List<CitaPresencial> citas;
  final void Function(CitaPresencial cita)? alNoPoderAsistir;

  @override
  State<HorasDelEntrenador> createState() => _HorasDelEntrenadorState();
}

class _HorasDelEntrenadorState extends State<HorasDelEntrenador> {
  final TextEditingController _lugar =
      TextEditingController(text: piscinaDeSiempre);
  final TextEditingController _cotizacion = TextEditingController();
  bool _bajoElSuelo = false;

  @override
  void dispose() {
    _lugar.dispose();
    _cotizacion.dispose();
    super.dispose();
  }

  void _abrir() {
    final valor = int.tryParse(_cotizacion.text.trim()) ?? 0;
    if (valor < sueloDeLaSesionPresencial) {
      setState(() => _bajoElSuelo = true);
      return;
    }
    setState(() => _bajoElSuelo = false);
    widget.alAbrirUnaHora(
      widget.ahora.add(const Duration(days: 1)),
      _lugar.text.trim().isEmpty ? piscinaDeSiempre : _lugar.text.trim(),
      valor,
    );
  }

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Tarjeta(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: TextField(
              key: const Key('lugar-de-la-hora'),
              controller: _lugar,
              decoration: const InputDecoration(
                labelText: 'Dónde será',
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: TextField(
              key: const Key('cotizacion-de-la-hora'),
              controller: _cotizacion,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: 'Cuánto cobras por este viaje',
                // El suelo aparece aquí, en SU campo, y nunca donde una familia
                // pueda leerlo como el precio.
                helperText: 'No puede ser menos de '
                    '${pesos(sueloDeLaSesionPresencial)}.',
              ),
            ),
          ),
          if (_bajoElSuelo)
            Tarjeta(
              key: const Key('cotizacion-bajo-el-suelo'),
              child: Text(
                'Esa cotización está por debajo de '
                '${pesos(sueloDeLaSesionPresencial)}.',
              ),
            ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: FilledButton(
              key: const Key('abrir-una-hora'),
              onPressed: _abrir,
              child: const Text('Abrir esta hora'),
            ),
          ),
              ],
            ),
          ),
          for (final hora in widget.horas) _unaHoraSuya(hora),
          for (final cita in widget.citas) _unaCitaSuya(cita),
        ],
      );

  Widget _unaHoraSuya(HoraAbierta hora) => Tarjeta(
        child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ListTile(
            // **Exactamente lo que verá la familia, carácter por carácter**
            // (FR-011): la validación que la app no puede hacer se compensa con
            // la mirada que sí.
            key: Key('ver-la-hora-${hora.id}'),
            title: Text(hora.lugar),
            subtitle: Text(pesos(hora.centavosCotizados)),
          ),
          // **Ausente en cuanto está pagada** (FR-006): una cita comprada no es
          // suya para borrarla.
          if (hora.reservadaPor == null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: TextButton(
                key: Key('retirar-la-hora-${hora.id}'),
                onPressed: () => widget.alRetirarUnaHora(hora.id),
                child: const Text('Retirar esta hora'),
              ),
            ),
        ],
        ),
      );

  Widget _unaCitaSuya(CitaPresencial cita) {
    if (cita.devueltaEn != null || widget.alNoPoderAsistir == null) {
      return const SizedBox.shrink();
    }
    return Tarjeta(
      child: TextButton(
        key: Key('no-pude-asistir-${cita.id}'),
        onPressed: () => widget.alNoPoderAsistir!(cita),
        child: const Text('No pude asistir: devolver el dinero'),
      ),
    );
  }
}
