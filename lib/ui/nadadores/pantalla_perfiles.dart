/// Pantalla de perfiles de nadador.
///
/// Señala los datos obligatorios que faltan: categoría y estilo objetivo, sin
/// los cuales no se puede validar ni el volumen ni la distribución de estilos.
library;

import 'package:flutter/material.dart';
import 'package:natacion_app/ui/componentes/cuadro_de_icono.dart';
import 'package:natacion_app/ui/componentes/ancho_de_lectura.dart';
import 'package:natacion_app/ui/tema/avisos.dart';
import 'package:natacion_app/dominio/entidades/nadador.dart';
import 'package:natacion_app/dominio/metodologia/categorias.dart';
import 'package:natacion_app/dominio/metodologia/estilos.dart';
import 'package:natacion_app/dominio/repositorios/repositorios.dart';
import 'package:natacion_app/ui/componentes/campo.dart';
import 'package:natacion_app/ui/componentes/estado_vacio.dart';
import 'package:natacion_app/ui/comunidad/terminar_la_pertenencia.dart';
import 'package:natacion_app/ui/suscripcion/pedir_el_pago.dart';
import 'package:natacion_app/ui/video/pedir_el_alcance_de_video.dart';
import 'package:natacion_app/ui/video/sus_videos.dart';
import 'package:natacion_app/dominio/video/los_videos_de.dart';
import 'package:natacion_app/ui/nadador/resultado_de_pedir_el_alcance.dart';
import 'package:natacion_app/ui/tema/espaciado.dart';

class PantallaPerfiles extends StatefulWidget {
  const PantallaPerfiles({
    super.key,
    required this.repositorio,
    this.alEmpezarUnMacrociclo,
    this.alVerSuMacrociclo,
    this.quienTieneMacrociclo = const {},
    this.alSacarDeLaComunidad,
    this.alPedirElPago,
    this.alPedirElAlcanceDeVideo,
    this.losVideosDe,
    this.alMarcarElVideoVisto,
  });

  final RepositorioNadadores repositorio;

  /// Empezar un macrociclo para este nadador (feature 009).
  ///
  /// La acción vive **en la ficha del nadador** porque un macrociclo es de un
  /// nadador: sacarla a un menú general obligaría a elegirlo después, y es lo
  /// primero que hay que saber. Nula cuando no hay a dónde ir, y entonces la
  /// tarjeta no ofrece nada: un control deshabilitado como señuelo está
  /// prohibido desde la feature 007 (H12).
  final void Function(Nadador)? alEmpezarUnMacrociclo;

  /// Abrir el macrociclo que este nadador **ya tiene** (feature 009).
  ///
  /// **Sin esto el reajuste no se puede hacer.** La pantalla de revisión, que
  /// es donde vive, solo existía dentro del flujo en que se crea el
  /// macrociclo: salir de ahí lo dejaba inalcanzable. Y el reajuste está
  /// hecho para después (M30, FR-029), cuando el entrenador ya vio cómo
  /// respondió el nadador — días o semanas más tarde, en otra sesión de la
  /// app.
  final void Function(Nadador)? alVerSuMacrociclo;

  /// Quiénes tienen macrociclo. **Un conjunto y no una consulta por ficha:**
  /// con una lista de nadadores, preguntar uno a uno serían N lecturas para
  /// pintar una lista.
  final Set<String> quienTieneMacrociclo;

  /// Sacarla de su comunidad (feature 012, FR-025). Nulo sin servidor, y
  /// entonces la ficha no ofrece el control: uno deshabilitado como señuelo
  /// está prohibido desde la feature 007 (H12).
  final Future<void> Function(Nadador)? alSacarDeLaComunidad;

  /// Mandarle a su familia el enlace para pagar (feature 020).
  ///
  /// **Vive en su ficha porque un cobro es de una nadadora concreta**, igual
  /// que el macrociclo. Nulo cuando no hay servidor, y entonces la ficha no
  /// ofrece nada.
  final Future<ResultadoDePedirElPago> Function(Nadador, String)?
  alPedirElPago;

  /// Pedirle a su familia permiso para grabarla (feature 019b).
  ///
  /// **Aparte del cobro, y a propósito** (D3). Van juntos en la ficha porque
  /// los dos son cosas que él le pide a la misma familia, pero son dos
  /// peticiones, dos correos y dos fechas de concesión.
  final Future<ResultadoDePedirElAlcance> Function(Nadador, String)?
  alPedirElAlcanceDeVideo;

  /// Los vídeos que ella ya mandó, y cómo dejar constancia de que los vio.
  ///
  /// **Van en la ficha, justo debajo de donde se pide el permiso.** Pedir que
  /// la graben y ver lo que llegó son las dos mitades de la misma conversación
  /// con la misma familia; separarlas en dos pantallas obligaría a él a
  /// acordarse de que la segunda existe.
  final Future<List<VideoQueSePuedeVer>> Function(Nadador)? losVideosDe;
  final Future<bool> Function(String)? alMarcarElVideoVisto;

  @override
  State<PantallaPerfiles> createState() => _PantallaPerfilesState();
}

class _PantallaPerfilesState extends State<PantallaPerfiles> {
  List<Nadador> _nadadores = const [];
  bool _cargando = true;

  @override
  void initState() {
    super.initState();
    _recargar();
  }

  Future<void> _recargar() async {
    final nadadores = await widget.repositorio.listar();
    if (!mounted) return;
    setState(() {
      _nadadores = nadadores;
      _cargando = false;
    });
  }

  Future<void> _nuevoPerfil() async {
    final nadador = await showDialog<Nadador>(
      context: context,
      builder: (_) => const _DialogoPerfil(),
    );
    if (nadador == null) return;

    await widget.repositorio.guardar(nadador);
    await _recargar();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Nadadores')),
      floatingActionButton: FloatingActionButton.extended(
        key: const Key('nuevo-perfil'),
        heroTag: 'nuevo-perfil',
        onPressed: _nuevoPerfil,
        icon: const Icon(Icons.person_add_alt),
        label: const Text('Nuevo perfil'),
      ),
      body: AnchoDeLectura(
        child: _cargando
            ? const Center(child: CircularProgressIndicator())
            : ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  if (_nadadores.isEmpty)
                    const EstadoVacio(
                      icono: Icons.group_outlined,
                      titulo: 'Todavía no hay perfiles',
                      queHacer: 'Crea el primero con el botón «Nuevo perfil».',
                    ),
                  for (final nadador in _nadadores)
                    _TarjetaPerfil(
                      nadador: nadador,
                      alEmpezarUnMacrociclo: widget.alEmpezarUnMacrociclo,
                      alVerSuMacrociclo:
                          widget.quienTieneMacrociclo.contains(nadador.id)
                          ? widget.alVerSuMacrociclo
                          : null,
                      alSacarDeLaComunidad: widget.alSacarDeLaComunidad,
                      alPedirElPago: widget.alPedirElPago,
                      alPedirElAlcanceDeVideo: widget.alPedirElAlcanceDeVideo,
                      losVideosDe: widget.losVideosDe,
                      alMarcarElVideoVisto: widget.alMarcarElVideoVisto,
                    ),
                ],
              ),
      ),
    );
  }
}

class _TarjetaPerfil extends StatelessWidget {
  const _TarjetaPerfil({
    required this.nadador,
    this.alEmpezarUnMacrociclo,
    this.alVerSuMacrociclo,
    this.alSacarDeLaComunidad,
    this.alPedirElPago,
    this.alPedirElAlcanceDeVideo,
    this.losVideosDe,
    this.alMarcarElVideoVisto,
  });

  final Nadador nadador;
  final void Function(Nadador)? alEmpezarUnMacrociclo;
  final void Function(Nadador)? alVerSuMacrociclo;
  final Future<void> Function(Nadador)? alSacarDeLaComunidad;
  final Future<ResultadoDePedirElPago> Function(Nadador, String)?
  alPedirElPago;
  final Future<ResultadoDePedirElAlcance> Function(Nadador, String)?
  alPedirElAlcanceDeVideo;

  /// Los vídeos que ella ya mandó, y cómo dejar constancia de que los vio.
  ///
  /// **Van en la ficha, justo debajo de donde se pide el permiso.** Pedir que
  /// la graben y ver lo que llegó son las dos mitades de la misma conversación
  /// con la misma familia; separarlas en dos pantallas obligaría a él a
  /// acordarse de que la segunda existe.
  final Future<List<VideoQueSePuedeVer>> Function(Nadador)? losVideosDe;
  final Future<bool> Function(String)? alMarcarElVideoVisto;

  @override
  Widget build(BuildContext context) {
    final faltas = nadador.faltas;

    return Card(
      child: ListTile(
        // **Informativo, no error.** Un perfil al que le falta la categoría
        // no es un fallo: es un perfil a medio llenar, que es como empiezan
        // todos. Lo que hace falta es que se vea, no que asuste (FR-016).
        leading: CuadroDeIcono(
          icono: nadador.estaCompleto ? Icons.person : Icons.person_outline,
          tono: nadador.estaCompleto ? null : context.colores.informativo,
        ),
        title: Text(nadador.nombre.isEmpty ? 'Sin nombre' : nadador.nombre),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              [
                if (nadador.categoria != null) nadador.categoria!.nombre,
                if (nadador.estiloObjetivo != null)
                  nadador.estiloObjetivo!.nombre,
                if (nadador.pruebaObjetivo.isNotEmpty) nadador.pruebaObjetivo,
              ].join(' · '),
            ),
            for (final falta in faltas)
              Text(
                falta.descripcion,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: context.colores.informativo,
                ),
              ),
            // **Abrir el que ya tiene va primero.** Si hay macrociclo, mirarlo
            // es lo que el entrenador viene a hacer casi siempre; empezar otro
            // es lo raro.
            if (alVerSuMacrociclo != null) ...[
              const SizedBox(height: Espaciado.corto),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  key: Key('ver-macrociclo-${nadador.id ?? ''}'),
                  onPressed: () => alVerSuMacrociclo!(nadador),
                  icon: const Icon(Icons.timeline_outlined),
                  label: const Text('Ver su macrociclo'),
                ),
              ),
            ],
            if (alEmpezarUnMacrociclo != null) ...[
              const SizedBox(height: Espaciado.corto),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  key: Key('empezar-macrociclo-${nadador.id ?? ''}'),
                  onPressed: () => alEmpezarUnMacrociclo!(nadador),
                  icon: const Icon(Icons.view_timeline_outlined),
                  label: const Text('Empezar un macrociclo'),
                ),
              ),
            ],
            // **El permiso va antes del cobro**, porque sin él no hay nada
            // que entregar: un nivel con vídeo que su familia no ha autorizado
            // se cobra y no se puede usar.
            if (alPedirElAlcanceDeVideo != null) ...[
              const SizedBox(height: Espaciado.corto),
              PedirElAlcanceDeVideo(
                quien: nadador,
                alPedir: (canal) => alPedirElAlcanceDeVideo!(nadador, canal),
              ),
            ],
            // Y lo que llegó. Esto es lo único que lee los vídeos en toda la
            // app: las reglas que los protegen llevaban desde la 020
            // desplegadas sin que nada las ejercitara.
            if (losVideosDe != null && alMarcarElVideoVisto != null) ...[
              const SizedBox(height: Espaciado.corto),
              SusVideos(
                quien: nadador,
                cargar: losVideosDe!,
                alMarcarVisto: alMarcarElVideoVisto!,
              ),
            ],
            // El cobro va antes de sacarla y después del trabajo: pedirle
            // dinero a una familia es menos raro que echarla, y más raro que
            // planificarle el mes.
            if (alPedirElPago != null) ...[
              const SizedBox(height: Espaciado.corto),
              PedirElPago(
                quien: nadador,
                alPedir: (canal) => alPedirElPago!(nadador, canal),
              ),
            ],
            // **Lo último de la tarjeta, y a propósito** (feature 012,
            // FR-025). Lo que el entrenador viene a hacer aquí es trabajar con
            // ella; sacarla es lo raro, y lo raro no va primero. El control
            // pregunta antes: desde su lado no se deshace.
            if (alSacarDeLaComunidad != null) ...[
              const SizedBox(height: Espaciado.corto),
              TerminarLaPertenencia(
                quien: nadador,
                alTerminar: () => alSacarDeLaComunidad!(nadador),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _DialogoPerfil extends StatefulWidget {
  const _DialogoPerfil();

  @override
  State<_DialogoPerfil> createState() => _DialogoPerfilState();
}

class _DialogoPerfilState extends State<_DialogoPerfil> {
  final TextEditingController _nombre = TextEditingController();
  final TextEditingController _prueba = TextEditingController();

  /// La fecha de nacimiento, escrita a mano como AAAA-MM-DD.
  ///
  /// ## Por qué un campo de texto y no un selector (US3 de la 023)
  ///
  /// Su hallazgo 4: «El consentimiento de acudiente está bloqueando entregar un
  /// plan a un nadador que es mayor de edad». La regla de edad era correcta;
  /// lo que faltaba era este campo. Sin él, **toda persona que él inscribe
  /// llegaba a la puerta sin fecha y sin declaración**, y la regla —con su buen
  /// motivo— la trataba como menor. Una mujer de treinta años incluida.
  ///
  /// Se escribe en vez de elegirse por dos razones:
  ///
  /// 1. Él inscribe a un grupo de una sentada. Teclear `1996-04-12` es más
  ///    rápido que recorrer veintiocho años hacia atrás en un calendario, y
  ///    más aún repetido quince veces.
  /// 2. Su hallazgo 7 es justo que el selector de fecha del alta le deja
  ///    oculto el botón de continuar. Meter aquí el mismo widget antes de
  ///    saber por qué pasa eso sería sembrar el mismo defecto en otro sitio.
  final TextEditingController _nacimiento = TextEditingController();

  Categoria? _categoria;
  Estilo? _estilo;

  /// La fecha escrita, si se puede leer. Nula si está vacía o mal escrita.
  ///
  /// **Nula no es un error aquí**: la fecha es opcional, porque él puede no
  /// saberla el día que inscribe a alguien. Lo que pasa entonces es lo que la
  /// regla de edad ya decía: sin fecha, menor, y hace falta el acudiente.
  DateTime? get _fechaNacimiento {
    final texto = _nacimiento.text.trim();
    if (texto.isEmpty) return null;
    return DateTime.tryParse(texto);
  }

  /// Si lo escrito no se puede leer como fecha, se dice **antes** de guardar.
  String? get _problemaDeLaFecha {
    final texto = _nacimiento.text.trim();
    if (texto.isEmpty) return null;
    if (_fechaNacimiento == null) return 'Escríbela como 2012-04-30.';
    return null;
  }

  @override
  void dispose() {
    _nombre.dispose();
    _prueba.dispose();
    _nacimiento.dispose();
    super.dispose();
  }

  Nadador get _nadador => Nadador(
    nombre: _nombre.text.trim(),
    fechaNacimiento: _fechaNacimiento,
    categoria: _categoria,
    estiloObjetivo: _estilo,
    pruebaObjetivo: _prueba.text.trim(),
  );

  @override
  Widget build(BuildContext context) {
    final faltas = _nadador.faltas;

    return AlertDialog(
      title: const Text('Nuevo perfil'),
      content: SizedBox(
        width: 420,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Campo(
              key: const Key('perfil-nombre'),
              etiqueta: 'Nombre',
              controlador: _nombre,
              alCambiar: (_) => setState(() {}),
            ),
            const SizedBox(height: 8),
            CampoDeOpciones<Categoria>(
              key: const Key('perfil-categoria'),
              etiqueta: 'Categoría',
              valor: _categoria,
              opciones: Categoria.values,
              nombreDe: (c) => c.nombre,
              alCambiar: (valor) => setState(() => _categoria = valor),
            ),
            const SizedBox(height: 8),
            CampoDeOpciones<Estilo>(
              key: const Key('perfil-estilo'),
              etiqueta: 'Estilo objetivo',
              valor: _estilo,
              opciones: const [
                Estilo.libre,
                Estilo.espalda,
                Estilo.pecho,
                Estilo.mariposa,
                Estilo.combinado,
              ],
              nombreDe: (e) => e.nombre,
              alCambiar: (valor) => setState(() => _estilo = valor),
            ),
            const SizedBox(height: 8),
            Campo(
              key: const Key('perfil-prueba'),
              etiqueta: 'Prueba objetivo',
              controlador: _prueba,
              pista: '100 Libre',
            ),
            const SizedBox(height: 8),
            Campo(
              key: const Key('perfil-fecha-nacimiento'),
              etiqueta: 'Fecha de nacimiento',
              controlador: _nacimiento,
              pista: '2012-04-30',
              ayuda:
                  'Sin ella hace falta el permiso de un acudiente, aunque sea '
                  'mayor de edad.',
              problema: _problemaDeLaFecha,
              alCambiar: (_) => setState(() {}),
            ),
            const SizedBox(height: 12),
            for (final falta in faltas)
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  falta.descripcion,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: context.colores.informativo,
                  ),
                ),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: faltas.isEmpty
              ? () => Navigator.of(context).pop(_nadador)
              : null,
          child: const Text('Guardar'),
        ),
      ],
    );
  }
}
