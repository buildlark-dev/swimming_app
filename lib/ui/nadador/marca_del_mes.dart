/// La marca que dice que lo que está entrenando es su mes de prueba (FR-003).
///
/// ## Por qué no es otro aviso
///
/// `AvisoDelMesDePrueba` se calla a mitad de mes **a propósito**, y la razón
/// está escrita en su archivo: «un aviso pegado para siempre deja de leerse
/// justo cuando empieza a importar». Ese razonamiento es correcto y esta
/// feature no lo deroga. Un segundo cartel permanente encima sería el mismo
/// error con otro nombre.
///
/// Lo que falta no es un aviso: es que lo que se le enseña **diga lo que es**.
/// Así que esto es una marca —un recuadro con icono y palabra, al lado de lo
/// que califica—, la misma forma que la feature 026 construyó para `MarcaDeSesion`
/// y por la misma razón: dice lo que se sabe, en una línea, sin ocupar la
/// pantalla.
///
/// ## Dónde va, y lo que midiéndolo cambió
///
/// El plan de esta feature decía «al lado del nombre del plan». Midiendo salió
/// que **sus pantallas no nombran el plan en ninguna parte mientras entrena el
/// mes**: el nombre solo aparece en `elegir_el_mes.dart`, antes de aceptarlo,
/// donde ya está clarísimo que es una prueba. Con el mes aceptado, `Ver Plan`
/// cae en `PantallaSesionDelDia` —un mes de prueba no tiene macrociclo— y esa
/// pantalla titula el objetivo técnico de la sesión, no el plan.
///
/// Tampoco va en la barra: ese archivo ya pagó que «al día hasta el 20/10 a las
/// 07:00» **se saliera 279 píxeles por la derecha** con la letra al 200%, y
/// quien agranda la letra es justo quien necesita leer esto.
///
/// Así que va **a la cabeza de lo que se le presenta**, en las dos pantallas
/// que se lo presentan: su portada y su sesión del día.
///
/// ## Qué la enciende
///
/// Lo que conteste `queLeTocaHoy`, y nada más. **No lee el mes directamente**:
/// la respuesta ya lleva el caso encima, y preguntarle al mes sería una segunda
/// regla de «qué plan manda hoy» —el defecto de la 009 que este proyecto lleva
/// pagando—. `la_demostracion_esta_cableada_test.dart` falla si alguien la
/// reimplementa.
///
/// Con el plan de su entrenador mandando, **no hay marca**: ausente, no una
/// marca que diga «no».
library;

import 'package:flutter/material.dart';
import 'package:natacion_app/ui/nadador/estado_nadador.dart';
import 'package:natacion_app/ui/tema/espaciado.dart';
import 'package:provider/provider.dart';

class MarcaDelMesDePrueba extends StatelessWidget {
  const MarcaDelMesDePrueba({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<EstadoNadador>(
      builder: (context, estado, _) {
        if (!estado.loQueEntrenaEsElMesDePrueba) {
          return const SizedBox.shrink();
        }

        final colores = Theme.of(context).colorScheme;

        return Align(
          alignment: Alignment.centerLeft,
          child: Container(
            key: const Key('es-tu-mes-de-prueba'),
            padding: const EdgeInsets.symmetric(
              horizontal: Espaciado.corto,
              vertical: Espaciado.minimo,
            ),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(Espaciado.radioCorto),
              border: Border.all(color: colores.primary),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.science_outlined,
                  size: 14,
                  color: colores.primary,
                ),
                const SizedBox(width: Espaciado.minimo),
                Flexible(
                  child: Text(
                    'Tu mes de prueba',
                    style: Theme.of(
                      context,
                    ).textTheme.labelSmall?.copyWith(color: colores.primary),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
