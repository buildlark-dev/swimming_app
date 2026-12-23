/// Lo que cuesta, entero, antes de pedir nada (feature 020, US1).
///
/// **Todas las cifras salen de la fuente única de verdad** y ninguna está
/// escrita aquí: cambiar un precio o el cupo tiene que costar una línea en
/// `lib/dominio/suscripcion/niveles.dart` y nada más. Un cerrojo lee `lib/` y
/// falla si una aparece copiada.
///
/// ## Lo que esta pantalla no hace, y es la mitad de su valor
///
/// No pide un solo dato de pago (FR-005). Enseñar el precio y pedir la tarjeta
/// son dos momentos, y juntarlos es la forma más barata de que alguien acabe
/// pagando sin haber leído qué compra. Lo que se le pide se le pide después,
/// en la pasarela, y la llave que cobra no está ni puede estar aquí (FR-010).
///
/// Tampoco hay cuenta atrás, ni «quedan pocas plazas», ni casilla premarcada.
/// El cupo que se enseña es **el que hay** (FR-007): la constitución prohíbe
/// la escasez inventada, y un cupo adornado es exactamente eso.
library;

import 'package:flutter/material.dart';
import 'package:natacion_app/dominio/suscripcion/niveles.dart';
import 'package:natacion_app/ui/componentes/ancho_de_lectura.dart';
import 'package:natacion_app/ui/componentes/boton.dart';
import 'package:natacion_app/ui/componentes/cabecera_seccion.dart';
import 'package:natacion_app/ui/componentes/tarjeta.dart';
import 'package:natacion_app/ui/tema/espaciado.dart';

/// Los niveles, con su precio y su contenido, **como pantalla entera**.
///
/// Scaffold y desplazamiento propios, y no es ceremonia: el banco de pantallas
/// de la 016 la montó en un teléfono y **desbordó 68 píxeles por abajo**. Tres
/// tarjetas con precio, cuota y cupo no caben en una pantalla de teléfono, y
/// sin desplazamiento el tercer nivel —el que tiene cupo, el que hay que leer
/// entero antes de pagar— quedaba debajo del pliegue sin forma de llegar.
///
/// Lo encontró un cerrojo que existía desde la 016. Al 200% de letra habría
/// sido peor.
class PantallaNiveles extends StatelessWidget {
  const PantallaNiveles({
    super.key,
    required this.ciclo,
    this.plazasOcupadas,
    this.alSuscribirse,
    this.alGuardarLaTarjeta,
  });

  /// Guardar la tarjeta para que se renueve sola. **Nulo cuando no se ofrece**,
  /// y entonces no hay marca: donde no hay nada que decir no se dice nada.
  final VoidCallback? alGuardarLaTarjeta;

  /// Si se enseñan los precios al mes o al año.
  ///
  /// **Es lo que se cobra, no lo que se mide**: el plan anual entrega un vídeo
  /// al mes igual que el mensual, y eso se dice aquí abajo para que nadie lo
  /// deduzca mal.
  final CicloDeCobro ciclo;

  /// Cuántas plazas de un nivel con cupo están ocupadas, o nulo si no se sabe.
  ///
  /// Nulo no es cero: sin servidor nadie lo ha contado, y decir «quedan 50»
  /// sin haberlo mirado sería inventarse el dato en la dirección que más
  /// vende. Cuando no se sabe, no se promete capacidad y tampoco se niega.
  final int? plazasOcupadas;

  /// Qué hacer al pedir un nivel. Nulo deja los botones apagados.
  final void Function(ClaveDeNivel nivel, CicloDeCobro ciclo)? alSuscribirse;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Niveles')),
      body: AnchoDeLectura(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(Espaciado.amplio),
          child: ListaDeNiveles(
            ciclo: ciclo,
            plazasOcupadas: plazasOcupadas,
            alSuscribirse: alSuscribirse,
            alGuardarLaTarjeta: alGuardarLaTarjeta,
          ),
        ),
      ),
    );
  }
}

/// Los niveles sin pantalla alrededor, para montarlos dentro de otra cosa.
class ListaDeNiveles extends StatelessWidget {
  const ListaDeNiveles({
    super.key,
    required this.ciclo,
    this.plazasOcupadas,
    this.alSuscribirse,
    this.alGuardarLaTarjeta,
  });

  final VoidCallback? alGuardarLaTarjeta;

  final CicloDeCobro ciclo;
  final int? plazasOcupadas;
  final void Function(ClaveDeNivel nivel, CicloDeCobro ciclo)? alSuscribirse;

  @override
  Widget build(BuildContext context) {
    final texto = Theme.of(context).textTheme;

    return Column(
      key: const Key('niveles'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const CabeceraSeccion(titulo: 'Qué incluye cada nivel'),
        const SizedBox(height: Espaciado.corto),

        for (final nivel in niveles.values)
          Padding(
            padding: const EdgeInsets.only(bottom: Espaciado.normal),
            child: _TarjetaDeNivel(
              nivel: nivel,
              ciclo: ciclo,
              plazasOcupadas: plazasOcupadas,
              alSuscribirse: alSuscribirse,
            ),
          ),

        // **Antes de cobrar, no después** (FR-006). Que una cuota no usada no
        // pase al mes siguiente es una condición de lo que se compra, y
        // dejarla para los términos que se aceptan al pagar sería esconderla
        // donde nadie la lee.
        Padding(
          padding: const EdgeInsets.only(top: Espaciado.corto),
          child: Text(
            key: const Key('no-se-acumula'),
            'Las cuotas no se acumulan: un vídeo o un encuentro que no uses '
            'este mes no pasa al siguiente.',
            style: texto.bodySmall,
          ),
        ),

        // **Guardar la tarjeta es opcional y se dice que lo es.**
        //
        // Sin ella, cada periodo se paga a mano con un enlace nuevo: es una
        // elección legítima, no un error que haya que empujar a corregir. Ni
        // casilla premarcada ni cuenta atrás (FR-005).
        if (alGuardarLaTarjeta != null) ...[
          const SizedBox(height: Espaciado.normal),
          TextButton(
            key: const Key('guardar-la-tarjeta'),
            onPressed: alGuardarLaTarjeta,
            child: const Text(
              'Guardar la tarjeta para que se renueve sola (opcional)',
            ),
          ),
        ],
      ],
    );
  }
}

class _TarjetaDeNivel extends StatelessWidget {
  const _TarjetaDeNivel({
    required this.nivel,
    required this.ciclo,
    required this.plazasOcupadas,
    required this.alSuscribirse,
  });

  final Nivel nivel;
  final CicloDeCobro ciclo;
  final int? plazasOcupadas;
  final void Function(ClaveDeNivel nivel, CicloDeCobro ciclo)? alSuscribirse;

  /// Si este nivel tiene cupo y no queda ninguna plaza.
  ///
  /// Con [plazasOcupadas] nulo es falso: nadie lo ha contado, y cerrar la
  /// venta por un dato que no se tiene sería tan inventado como abrirla.
  bool get _lleno {
    final plazas = nivel.plazas;
    final ocupadas = plazasOcupadas;
    if (plazas == null || ocupadas == null) return false;
    return ocupadas >= plazas;
  }

  @override
  Widget build(BuildContext context) {
    final texto = Theme.of(context).textTheme;
    final clave = nivel.clave.enLaClave;
    final esGratis = nivel.precioAlMes == 0 && nivel.precioAlAno == 0;

    return Tarjeta(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(nivel.nombre, style: texto.titleMedium),
          const SizedBox(height: Espaciado.minimo),

          Text(
            key: Key('precio-$clave'),
            esGratis
                ? 'Gratis'
                : '${pesos(nivel.precioEn(ciclo))} '
                      '${ciclo == CicloDeCobro.mensual ? 'al mes' : 'al año'}',
            style: texto.headlineSmall,
          ),

          const SizedBox(height: Espaciado.corto),

          // La cuota de vídeo va siempre, incluso cuando es cero: «ninguno» es
          // una respuesta y dejarla en blanco obligaría a deducirla.
          Text(
            key: Key('cuota-de-video-$clave'),
            switch (nivel.videosAlMes) {
              0 => 'Sin vídeos de análisis',
              1 => '1 vídeo de análisis al mes',
              final n => '$n vídeos de análisis al mes',
            },
            style: texto.bodyMedium,
          ),

          if (nivel.encuentrosAlMes > 0) ...[
            const SizedBox(height: Espaciado.minimo),
            Text(
              key: Key('cuota-de-encuentro-$clave'),
              nivel.encuentrosAlMes == 1
                  ? '1 encuentro virtual al mes'
                  : '${nivel.encuentrosAlMes} encuentros virtuales al mes',
              style: texto.bodyMedium,
            ),
          ],

          // **El cupo que hay, con su número** (FR-007). Sin cuenta atrás y
          // sin «quedan pocas»: se dice cuántas quedan o se dice que no queda
          // ninguna.
          if (nivel.tieneCupo && plazasOcupadas != null) ...[
            const SizedBox(height: Espaciado.corto),
            if (_lleno)
              Text(
                key: Key('cupo-lleno-$clave'),
                'Ahora mismo no quedan plazas en ${nivel.nombre}. Las plazas '
                'se liberan cuando alguien termina su suscripción.',
                style: texto.bodySmall,
              )
            else
              Text(
                key: Key('plazas-de-$clave'),
                'Quedan ${nivel.plazas! - plazasOcupadas!} plazas de '
                '${nivel.plazas}.',
                style: texto.bodySmall,
              ),
          ],

          if (!esGratis) ...[
            const SizedBox(height: Espaciado.normal),
            BotonPrincipal(
              clave: Key('suscribirse-$clave'),
              etiqueta: 'Suscribirse a ${nivel.nombre}',
              alPulsar: _lleno || alSuscribirse == null
                  ? null
                  : () => alSuscribirse!(nivel.clave, ciclo),
            ),
          ],
        ],
      ),
    );
  }
}

/// Cuántas plazas le quedan libres, para él (FR-031).
///
/// **Es su semana lo que mide el cupo.** El cupo existe porque entregar
/// Premium consume horas suyas, así que quien tiene que poder mirarlo es él, y
/// no como un adorno de venta sino como el estado de su propia carga.
class PlazasLibres extends StatelessWidget {
  const PlazasLibres({super.key, required this.plazasOcupadas});

  /// Nulo si no se pudo contar: se dice eso y no un número inventado.
  final int? plazasOcupadas;

  @override
  Widget build(BuildContext context) {
    final texto = Theme.of(context).textTheme;
    final premium = niveles[ClaveDeNivel.premium]!;
    final plazas = premium.plazas!;
    final ocupadas = plazasOcupadas;

    return Text(
      key: const Key('plazas-libres'),
      ocupadas == null
          ? 'No se pudo contar cuántas plazas de ${premium.nombre} quedan.'
          : 'Quedan ${plazas - ocupadas} de $plazas plazas de '
                '${premium.nombre}.',
      style: texto.bodyMedium,
    );
  }
}
