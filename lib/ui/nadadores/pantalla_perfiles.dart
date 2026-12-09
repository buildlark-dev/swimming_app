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
import 'package:natacion_app/ui/tema/espaciado.dart';

class PantallaPerfiles extends StatefulWidget {
  const PantallaPerfiles({
    super.key,
    required this.repositorio,
    this.alEmpezarUnMacrociclo,
    this.alVerSuMacrociclo,
    this.quienTieneMacrociclo = const {},
    this.alSacarDeLaComunidad,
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
  });

  final Nadador nadador;
  final void Function(Nadador)? alEmpezarUnMacrociclo;
  final void Function(Nadador)? alVerSuMacrociclo;
  final Future<void> Function(Nadador)? alSacarDeLaComunidad;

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
  Categoria? _categoria;
  Estilo? _estilo;

  @override
  void dispose() {
    _nombre.dispose();
    _prueba.dispose();
    super.dispose();
  }

  Nadador get _nadador => Nadador(
    nombre: _nombre.text.trim(),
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
              etiqueta: 'Nombre',
              controlador: _nombre,
              alCambiar: (_) => setState(() {}),
            ),
            const SizedBox(height: 8),
            CampoDeOpciones<Categoria>(
              etiqueta: 'Categoría',
              valor: _categoria,
              opciones: Categoria.values,
              nombreDe: (c) => c.nombre,
              alCambiar: (valor) => setState(() => _categoria = valor),
            ),
            const SizedBox(height: 8),
            CampoDeOpciones<Estilo>(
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
              etiqueta: 'Prueba objetivo',
              controlador: _prueba,
              pista: '100 Libre',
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
