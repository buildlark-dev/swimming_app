/// **Él inscribe a una nadadora** (feature 028, US2).
///
/// La única dirección que no existía: hoy ella pide entrar y él acepta, y él no
/// podía invitar.
///
/// ## Dos controles, y cuál es el primario no es decoración
///
/// `invitar-con-codigo` es el **primario** y `invitar-por-correo` el
/// secundario, porque el camino del código **no guarda ningún dato de contacto
/// de ella**: él lo lee en voz alta al borde de la piscina y no queda ninguna
/// dirección que borrar después. El del correo alcanza a quien no está delante,
/// y el precio es guardar una forma de contactar a alguien que no ha consentido
/// nada —acotada a la vida de esa invitación y borrada al cerrarse (FR-009c)—.
///
/// La prueba lo afirma **por tipo** y no por posición: dónde cae un botón en la
/// pantalla cambia con el tamaño, y lo que aquí se promete es cuál pesa más.
///
/// ## Lo que esta pantalla NO hace
///
/// No sugiere a quién invitar, ni lista candidatas, ni importa a nadie en
/// bloque: a quién entrena es juicio suyo y el principio IV no lo delega.
library;

import 'package:flutter/material.dart';
import 'package:natacion_app/dominio/comunidad/invitar_a_una_nadadora.dart';
import 'package:natacion_app/ui/componentes/tarjeta.dart';
import 'package:natacion_app/ui/tema/espaciado.dart';

class PantallaInscribir extends StatefulWidget {
  const PantallaInscribir({
    super.key,
    required this.alCrearFicha,
    required this.alInvitarConCodigo,
    required this.alInvitarPorCorreo,
    this.fichaRecienCreada,
    this.codigoEmitido,
    this.noSePudo,
  });

  /// Crea la ficha y devuelve su **id de FICHA**. Nunca un id de cuenta: esta
  /// ficha existe antes que cualquier cuenta de ella.
  final Future<String> Function(String nombre) alCrearFicha;

  final Future<void> Function(String fichaId) alInvitarConCodigo;

  final Future<void> Function(String fichaId, String correo) alInvitarPorCorreo;

  /// El id de la ficha con la que se está trabajando, si ya hay una.
  final String? fichaRecienCreada;

  /// El código, para que él lo lea. Solo se enseña después de emitirlo.
  final String? codigoEmitido;

  final NoSePuedeInvitar? noSePudo;

  @override
  State<PantallaInscribir> createState() => _EstadoPantallaInscribir();
}

class _EstadoPantallaInscribir extends State<PantallaInscribir> {
  final _nombre = TextEditingController();
  final _correo = TextEditingController();

  // **Sin premarcar.** El canal del correo se abre porque él lo pide, no
  // porque la pantalla lo deje abierto.
  bool _pidiendoElCorreo = false;

  @override
  void dispose() {
    _nombre.dispose();
    _correo.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final fichaId = widget.fichaRecienCreada;

    return Padding(
      key: const Key('pantalla-inscribir'),
      padding: const EdgeInsets.all(Espaciado.amplio),
      // **Sobre una tarjeta y no sobre el suelo de la pantalla.** El banco lo
      // encontro en cuanto se le dieron estas pantallas: cuatro estaban asi
      // antes de la 016, y el contenido suelto se lee como texto en vez de como
      // algo con lo que se trabaja.
      child: Tarjeta(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Inscribir a una nadadora',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: Espaciado.normal),
            TextField(
              key: const Key('nombre-de-la-ficha'),
              controller: _nombre,
              decoration: const InputDecoration(labelText: 'Su nombre'),
            ),
            const SizedBox(height: Espaciado.corto),
            FilledButton(
              key: const Key('crear-ficha'),
              onPressed: () => widget.alCrearFicha(_nombre.text),
              child: const Text('Crear su ficha'),
            ),
            if (widget.noSePudo == NoSePuedeInvitar.yaEsDeOtraComunidad)
              Padding(
                key: const Key('ya-es-de-otra-comunidad'),
                padding: const EdgeInsets.only(top: Espaciado.normal),
                child: Tarjeta(
                  child: const Text(
                    'Ya es de otra comunidad. Tiene que salir de ella antes de '
                    'entrar aquí.',
                  ),
                ),
              ),
            const SizedBox(height: Espaciado.seccion),
            if (fichaId == null)
              const Padding(
                key: Key('sin-ficha-que-invitar'),
                padding: EdgeInsets.only(top: Espaciado.corto),
                child: Text(
                  'Crea primero su ficha. Puedes planificarle desde ya, aunque '
                  'todavía no tenga cuenta.',
                ),
              )
            else ...[
              // **El primario.** No guarda nada suyo.
              FilledButton(
                key: Key('invitar-con-codigo-$fichaId'),
                onPressed: () => widget.alInvitarConCodigo(fichaId),
                child: const Text('Darle un código en mano'),
              ),
              const SizedBox(height: Espaciado.corto),
              // **El secundario**, y por eso es un `OutlinedButton`: guarda una
              // dirección suya mientras la invitación vive.
              OutlinedButton(
                key: Key('invitar-por-correo-$fichaId'),
                onPressed: () => setState(() => _pidiendoElCorreo = true),
                child: const Text('Mandárselo por correo'),
              ),
              if (_pidiendoElCorreo) ...[
                const SizedBox(height: Espaciado.corto),
                TextField(
                  key: const Key('correo-de-la-invitacion'),
                  controller: _correo,
                  decoration: const InputDecoration(
                    labelText: 'Su correo',
                    helperText:
                        'Se guarda solo mientras la invitación esté pendiente, y '
                        'se borra al aceptarse, retirarse o caducar.',
                  ),
                ),
                const SizedBox(height: Espaciado.corto),
                OutlinedButton(
                  key: const Key('mandar-la-invitacion'),
                  onPressed: () =>
                      widget.alInvitarPorCorreo(fichaId, _correo.text),
                  child: const Text('Mandar la invitación'),
                ),
              ],
              if (widget.codigoEmitido != null)
                Padding(
                  key: const Key('el-codigo-emitido'),
                  padding: const EdgeInsets.only(top: Espaciado.normal),
                  child: Tarjeta(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          widget.codigoEmitido!,
                          style: Theme.of(context).textTheme.headlineSmall,
                        ),
                        const SizedBox(height: Espaciado.minimo),
                        const Text(
                          'Quien tenga este código puede usarlo, así que dáselo '
                          'solo a ella o a su acudiente.',
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }
}
