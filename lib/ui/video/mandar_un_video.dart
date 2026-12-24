/// La pantalla con la que ella manda un vídeo de una sesión que nadó.
///
/// **Esto es lo que Premium vende y lo que no se podía gastar.** El caso de uso
/// estaba escrito y probado desde la 019, el adaptador también, y nada en la app
/// los construía: para subir un vídeo había que escribir en Firestore a mano.
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:natacion_app/dominio/video/guardar_un_video.dart';
import 'package:natacion_app/ui/tema/espaciado.dart';

/// Manda un vídeo. Devuelve qué pasó, o **nulo si canceló**.
typedef Mandar = Future<ResultadoDeGuardar?> Function();

class MandarUnVideo extends StatefulWidget {
  const MandarUnVideo({
    super.key,
    required this.alMandar,
    this.alRecuperarLoPerdido,
  });

  final Mandar alMandar;

  /// Qué hacer con un vídeo que Android se llevó por delante.
  ///
  /// **Se pregunta al construirse la pantalla, y ese es su único sitio**: el
  /// resultado perdido solo aparece si alguien pregunta, y si nadie pregunta
  /// el vídeo se pierde sin un solo error. Nulo donde no aplica.
  final Mandar? alRecuperarLoPerdido;

  @override
  State<MandarUnVideo> createState() => _MandarUnVideoState();
}

class _MandarUnVideoState extends State<MandarUnVideo> {
  bool _enVuelo = false;

  @override
  void initState() {
    super.initState();
    // Lo perdido se recoge al llegar, antes de que ella toque nada.
    final recuperar = widget.alRecuperarLoPerdido;
    if (recuperar != null) unawaited(_recuperar(recuperar));
  }

  Future<void> _recuperar(Mandar recuperar) async {
    final como = await recuperar();
    // Nulo es «no había nada perdido», que es el caso normal: no se pinta.
    if (como == null || !mounted) return;
    setState(() => _comoAcabo = como);
  }
  ResultadoDeGuardar? _comoAcabo;

  Future<void> _mandar() async {
    if (_enVuelo) return;
    setState(() {
      _enVuelo = true;
      // Lo de la vez anterior se va al empezar: un mensaje viejo junto a un
      // intento nuevo se lee como si fuera de este.
      _comoAcabo = null;
    });
    final como = await widget.alMandar();
    if (!mounted) return;
    setState(() {
      _enVuelo = false;
      _comoAcabo = como;
    });
  }

  /// La clave de lo que pasó. **Una sola de las siete, nunca dos.**
  String? _claveDe(ResultadoDeGuardar como) => switch (como) {
    SeGuardoElVideo() => 'video-mandado',
    SinElAlcanceDeVideo() => 'video-sin-consentimiento',
    ElNivelNoIncluyeVideo() => 'video-sin-cuota-del-nivel',
    SinCuotaEsteMes() => 'video-sin-cuota-este-mes',
    DemasiadoLargo() => 'video-demasiado-largo',
    SinDuracionLegible() => 'video-sin-duracion-legible',
    NoSePudoGuardar() => 'video-no-se-pudo-guardar',
  };

  String _textoDe(ResultadoDeGuardar como) => switch (como) {
    SeGuardoElVideo() =>
      'Vídeo mandado. Su entrenador lo verá y le responderá en la piscina.',
    // **La primera puerta, y la que manda.** Quien no tiene consentimiento ni
    // cuota oye hablar del consentimiento: decirle que el mes está gastado
    // implicaría que su familia ya autorizó, y no lo ha hecho.
    SinElAlcanceDeVideo() =>
      'Su familia todavía no ha autorizado que se la grabe. No se ha subido '
          'nada. Hable con su entrenador para que se lo pida.',
    ElNivelNoIncluyeVideo() =>
      'Su nivel no incluye vídeo. No se ha subido nada.',
    SinCuotaEsteMes(:final proximoMes) =>
      'Este mes ya gastó los vídeos de su nivel. No se ha subido nada. '
          'Podrá mandar otro a partir del '
          '${proximoMes.day}/${proximoMes.month}/${proximoMes.year}.',
    DemasiadoLargo(:final segundosPermitidos) =>
      'El vídeo dura más de ${segundosPermitidos ~/ 60} minutos. No se ha '
          'subido nada: recorte un trozo más corto y vuelva a intentarlo.',
    // **Propio, y no «demasiado largo».** Decirle que es largo cuando lo que
    // pasó es que no se pudo leer su longitud es una negativa falsa.
    SinDuracionLegible() =>
      'No se pudo leer cuánto dura ese archivo. No se ha subido nada: puede '
          'que no sea un vídeo, o que este teléfono no sepa leerlo.',
    NoSePudoGuardar() =>
      'No se pudo subir el vídeo. No se ha subido nada. Inténtelo otra vez en '
          'un momento.',
  };

  @override
  Widget build(BuildContext context) {
    final como = _comoAcabo;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            key: const Key('elegir-un-video'),
            // Se apaga en vuelo y no desaparece: un control que se va a mitad
            // de un toque deja a alguien sin saber si mandó algo.
            onPressed: _enVuelo ? null : _mandar,
            icon: const Icon(Icons.video_library_outlined),
            label: const Text('Mandar un vídeo de una sesión'),
          ),
        ),
        // Cancelar el selector no pinta nada, y por eso aquí se mira `como` y
        // no «si terminó»: donde no hay nada que decir no hay marca.
        if (como != null) ...[
          const SizedBox(height: Espaciado.corto),
          Text(
            key: Key(_claveDe(como)!),
            _textoDe(como),
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ],
    );
  }
}
