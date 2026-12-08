/// Una fila que se desplaza, **y que lo dice**.
///
/// **Lo encontró dos veces el mismo recorrido en el Pixel 7.** El selector del
/// generador tiene cuatro pestañas y en un teléfono normal no caben: la cuarta
/// —«Demostración»— queda cortada contra el borde. Se puede deslizar, y nada
/// en la pantalla dice que se pueda.
///
/// La feature 014 intentó arreglarlo quitando los iconos. La cuenta daba 331 px
/// contra 380 disponibles, la prueba se puso verde, y en el teléfono **seguía
/// cortada**: `SegmentedButton` añade su propio relleno y un ancho mínimo por
/// segmento que esa cuenta no tenía dentro. Medir el texto no basta cuando
/// quien decide el ancho es el componente.
///
/// Así que esto no intenta que quepa. **Hace visible que hay más**, que es lo
/// que faltaba: un degradado en el borde por el que todavía queda contenido, y
/// ninguno por el borde que ya se acabó. Vale para cualquier ancho y para
/// cualquier fila, sin depender de cuánto mida la letra — que es exactamente
/// la clase de cuenta que este proyecto ya se ha equivocado haciendo tres
/// veces.
///
/// Si todo cabe, no se pinta nada: un indicador que siempre está no indica.
library;

import 'package:flutter/material.dart';
import 'package:natacion_app/ui/tema/espaciado.dart';

class BarraDesplazable extends StatefulWidget {
  const BarraDesplazable({required this.child, super.key});

  final Widget child;

  @override
  State<BarraDesplazable> createState() => _BarraDesplazableState();
}

class _BarraDesplazableState extends State<BarraDesplazable> {
  final _control = ScrollController();

  bool _quedaIzquierda = false;
  bool _quedaDerecha = false;

  @override
  void initState() {
    super.initState();
    _control.addListener(_mirar);
    // Al primer cuadro todavía no hay posición que leer: el contenido no se ha
    // medido. Sin esto, la barra nace sin degradado y lo gana al primer
    // desplazamiento, que es justo cuando ya no hace falta.
    WidgetsBinding.instance.addPostFrameCallback((_) => _mirar());
  }

  @override
  void dispose() {
    _control.dispose();
    super.dispose();
  }

  void _mirar() {
    if (!_control.hasClients) return;

    final posicion = _control.position;
    final izquierda = posicion.extentBefore > 1;
    final derecha = posicion.extentAfter > 1;

    if (izquierda == _quedaIzquierda && derecha == _quedaDerecha) return;
    setState(() {
      _quedaIzquierda = izquierda;
      _quedaDerecha = derecha;
    });
  }

  @override
  Widget build(BuildContext context) {
    final fondo = Theme.of(context).colorScheme.surface;

    return NotificationListener<ScrollMetricsNotification>(
      // El contenido puede cambiar de ancho sin que nadie se desplace —al girar
      // el teléfono, o al cambiar el tamaño de la letra del sistema—, y
      // entonces el único aviso es éste.
      onNotification: (_) {
        _mirar();
        return false;
      },
      child: Stack(
        children: [
          SingleChildScrollView(
            controller: _control,
            scrollDirection: Axis.horizontal,
            child: widget.child,
          ),
          if (_quedaIzquierda)
            Positioned.fill(
              child: _Borde(fondo: fondo, alineacion: Alignment.centerLeft),
            ),
          if (_quedaDerecha)
            Positioned.fill(
              child: _Borde(fondo: fondo, alineacion: Alignment.centerRight),
            ),
        ],
      ),
    );
  }
}

class _Borde extends StatelessWidget {
  const _Borde({required this.fondo, required this.alineacion});

  final Color fondo;
  final Alignment alineacion;

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: Align(
      alignment: alineacion,
      child: Container(
        key: Key(
          alineacion == Alignment.centerLeft
              ? 'queda-a-la-izquierda'
              : 'queda-a-la-derecha',
        ),
        width: Espaciado.bordeQueSigue,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: alineacion == Alignment.centerLeft
                ? Alignment.centerLeft
                : Alignment.centerRight,
            end: alineacion == Alignment.centerLeft
                ? Alignment.centerRight
                : Alignment.centerLeft,
            colors: [fondo, fondo.withValues(alpha: 0)],
          ),
        ),
      ),
    ),
  );
}
