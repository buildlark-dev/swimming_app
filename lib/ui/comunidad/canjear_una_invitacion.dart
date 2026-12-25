/// **Ella canjea el código que le dieron** (feature 028, US3).
///
/// ## Las cinco negativas, y por qué son cinco y no una
///
/// Cada una dice **qué pasó de verdad**:
///
/// - `invitacion-caducada` — se pasó su ventana. **Nunca «no es válida»**
///   (FR-010c): quien la tiene no hizo nada mal, y decirle que el código está
///   mal la manda al entrenador con la pregunta equivocada.
/// - `invitacion-retirada` — él la retiró.
/// - `invitacion-no-encontrada` — no existe ninguna con ese código.
/// - `ya-perteneces-a-otra` — pertenece a otra comunidad (FR-012).
/// - Y la forma del código, que sí es un error de tecleo.
///
/// Son **mutuamente excluyentes** y se afirman juntas por un solo ayudante:
/// presencia de una con ausencia de las otras. Es la forma de la 022, y es la
/// que cazó el fallo de claves duplicadas del recorrido.
///
/// ## Y las dos que nunca se colapsan
///
/// `falta-que-acepte` y `falta-el-consentimiento` son cosas distintas que
/// faltan (FR-015). Confundirlas manda al entrenador a la persona equivocada,
/// que es la misma clase de error que el par `hora-ya-reservada` /
/// `hora-pasada` de la 022: mentía en las dos direcciones.
library;

import 'package:flutter/material.dart';
import 'package:natacion_app/dominio/comunidad/invitar_a_una_nadadora.dart';
import 'package:natacion_app/ui/componentes/tarjeta.dart';
import 'package:natacion_app/ui/tema/espaciado.dart';

class CanjearUnaInvitacion extends StatefulWidget {
  const CanjearUnaInvitacion({
    super.key,
    required this.alCanjear,
    this.noProspero,
    this.loQueFalta,
  });

  final Future<void> Function(String codigo) alCanjear;

  final ElCanjeNoProspero? noProspero;

  /// Qué falta para que la pertenencia empiece, cuando falta algo.
  final LoQueFalta? loQueFalta;

  @override
  State<CanjearUnaInvitacion> createState() => _EstadoCanjear();
}

class _EstadoCanjear extends State<CanjearUnaInvitacion> {
  final _codigo = TextEditingController();

  @override
  void dispose() {
    _codigo.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final falta = widget.loQueFalta;

    return Padding(
      key: const Key('canjear-invitacion'),
      padding: const EdgeInsets.all(Espaciado.amplio),
      child: Tarjeta(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Tengo un código',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: Espaciado.normal),
            TextField(
              key: const Key('codigo-de-invitacion'),
              controller: _codigo,
              decoration: const InputDecoration(labelText: 'El código'),
            ),
            const SizedBox(height: Espaciado.corto),
            FilledButton(
              key: const Key('usar-el-codigo'),
              onPressed: () => widget.alCanjear(_codigo.text),
              child: const Text('Entrar en su comunidad'),
            ),
            // **Una sola de estas aparece a la vez**, y el ayudante de las
            // pruebas afirma la ausencia de las otras.
            if (widget.noProspero == ElCanjeNoProspero.caduco)
              const Padding(
                key: Key('invitacion-caducada'),
                padding: EdgeInsets.only(top: Espaciado.normal),
                child: Tarjeta(
                  child: Text(
                    'Esa invitación ya caducó. Pídele otra a tu entrenador.',
                  ),
                ),
              ),
            if (widget.noProspero == ElCanjeNoProspero.laRetiraron)
              const Padding(
                key: Key('invitacion-retirada'),
                padding: EdgeInsets.only(top: Espaciado.normal),
                child: Tarjeta(
                  child: Text('El entrenador retiró esa invitación.'),
                ),
              ),
            if (widget.noProspero == ElCanjeNoProspero.noLaEncontramos ||
                widget.noProspero == ElCanjeNoProspero.noTieneFormaDeCodigo)
              const Padding(
                key: Key('invitacion-no-encontrada'),
                padding: EdgeInsets.only(top: Espaciado.normal),
                child: Tarjeta(child: Text('No encontramos esa invitación.')),
              ),
            if (widget.noProspero == ElCanjeNoProspero.yaPerteneceAOtra)
              const Padding(
                key: Key('ya-perteneces-a-otra'),
                padding: EdgeInsets.only(top: Espaciado.normal),
                child: Tarjeta(
                  child: Text(
                    'Ya perteneces a otra comunidad. Tienes que salir de ella '
                    'antes de entrar aquí.',
                  ),
                ),
              ),
            // **Las dos a la vez cuando las dos faltan.** Nunca una en lugar de
            // la otra (FR-015).
            if (falta != null && falta.laAceptacion)
              const Padding(
                key: Key('falta-que-acepte'),
                padding: EdgeInsets.only(top: Espaciado.normal),
                child: Tarjeta(
                  child: Text('Falta que ella acepte la invitación.'),
                ),
              ),
            if (falta != null && falta.elConsentimiento)
              const Padding(
                key: Key('falta-el-consentimiento'),
                padding: EdgeInsets.only(top: Espaciado.normal),
                child: Tarjeta(
                  child: Text('Falta el consentimiento de su acudiente.'),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
