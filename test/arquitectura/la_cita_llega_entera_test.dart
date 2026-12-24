/// La compuerta de la 022: que cada mecanismo de la cita presencial tenga SUS
/// DOS EXTREMOS.
///
/// **PREDICCIÓN, ESCRITA ANTES DE CORRERLA (T002).** Esta feature AÑADE, como la
/// 019, la 020, la 019b y la 021, así que no hay defecto que reproducir: la
/// compuerta afirma algo sobre el sistema TAL Y COMO ESTÁ y falla sobre su propia
/// afirmación, dentro de código que YA EXISTE.
///
/// Se predice que falla por la primera entrada, `HoraAbierta`, que hoy no está
/// declarada en ningún sitio, **y por eso esa entrada NO vale como medición**:
/// una prueba que falla porque falta un fichero no mide nada, es un error de
/// compilación disfrazado de prueba, y la 027 ya lo pagó. Por eso la compuerta NO
/// importa nada de `lib/presencial/`: lee la FUENTE como texto.
///
/// Lo que sí mide, y es la afirmación de verdad: **el suelo de la sesión
/// presencial y la piscina fija están en la fuente única y hoy NADIE LOS LEE.**
/// Igual que `encuentrosAlMes` en la 021, que se enseñaba y no se entregaba.
///
/// Tres cosas que esta compuerta hace distinto de la de la 021, cada una porque
/// aquella las pagó:
///   1. **Compara el NOMBRE ENTERO del archivo, nunca `endsWith`.** La de la 021
///      decía `endsWith('niveles.dart')` y `pantalla_niveles.dart` también
///      termina así, así que falló por la razón correcta y acusó al archivo
///      equivocado.
///   2. **Quita las líneas de comentario antes de mirar.** La prueba de «no usa
///      runTransaction» de la 021 falló sobre su propia prosa explicando por qué
///      no la usa.
///   3. **Cada entrada empareja una DECLARACIÓN DE CLASE con SU CONSTRUCCIÓN**,
///      nunca una anotación de tipo. La de la 019b no disparó dos veces por eso.
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Lo que un mecanismo necesita para estar entero: quien lo declara y quien lo
/// construye. **Nunca un tipo mencionado**: una anotación no es un cable.
typedef Mecanismo = ({String declara, String usa, String porque});

const _losMecanismos = <Mecanismo>[
  (
    declara: 'class HoraAbierta',
    usa: 'HoraAbierta(',
    porque: 'una hora que nadie construye no se puede abrir ni reservar',
  ),
  (
    declara: 'class CitaPresencial',
    usa: 'CitaPresencial(',
    porque: 'una cita que nadie construye no es una compra, es un campo',
  ),
  (
    declara: 'class CitasEnFirestore',
    usa: 'CitasEnFirestore(',
    porque: 'un adaptador que nadie construye no guarda nada',
  ),
  (
    declara: 'class CalendarioDeCitas',
    usa: 'CalendarioDeCitas(',
    porque: 'un calendario que nadie construye no lo ve ninguna familia',
  ),
  (
    declara: 'class HorasDelEntrenador',
    usa: 'HorasDelEntrenador(',
    porque: 'sin su pantalla no hay ni una hora que reservar',
  ),
];

/// Las cifras de la fuente única que esta feature tiene que ENTREGAR y no solo
/// declarar. Es la afirmación que falla hoy sobre código que ya existe.
const _lasCifras = <String>[
  'suelo',
  'piscina',
  'ventanaDeRetencion',
];

List<File> _lasFuentes() => Directory('lib')
    .listSync(recursive: true)
    .whereType<File>()
    .where((f) => f.path.endsWith('.dart'))
    .toList();

/// Quita las líneas de comentario. **Sin esto, la compuerta mide la prosa que
/// explica por qué algo no se hace** —el mordisco exacto de la 021—.
String _sinComentarios(File archivo) => archivo
    .readAsLinesSync()
    .where((l) {
      final t = l.trimLeft();
      return !t.startsWith('//') && !t.startsWith('*') && !t.startsWith('/*');
    })
    .join('\n');

/// El nombre del archivo, entero. **No `endsWith` sobre la ruta**: así fue como
/// la compuerta de la 021 acusó a `pantalla_niveles.dart` de ser `niveles.dart`.
String _nombre(File archivo) =>
    archivo.path.replaceAll(r'\', '/').split('/').last;

void main() {
  test('cada mecanismo de la cita tiene sus dos extremos', () {
    final fuentes = _lasFuentes();
    expect(
      fuentes.length,
      greaterThan(100),
      reason: 'no se leyó lib/: la compuerta estaría midiendo el vacío',
    );

    final cuerpos = {for (final f in fuentes) f: _sinComentarios(f)};

    final sueltos = <String>[];
    for (final m in _losMecanismos) {
      final declarantes = cuerpos.entries
          .where((e) => e.value.contains(m.declara))
          .map((e) => _nombre(e.key))
          .toList();

      if (declarantes.isEmpty) {
        sueltos.add(
          '${m.declara} no está declarado en ningún sitio — ${m.porque}',
        );
        continue;
      }

      // El archivo que declara no cuenta como uso de sí mismo. Esto solo vale
      // porque lo declarado y lo construido son LA MISMA clase: la entrada de la
      // 019b declaraba el puerto y usaba el adaptador, así que el archivo del
      // adaptador contaba como uso propio y la guarda no servía.
      final constructores = cuerpos.entries
          .where((e) => !declarantes.contains(_nombre(e.key)))
          .where((e) => e.value.contains(m.usa))
          .map((e) => _nombre(e.key))
          .toList();

      if (constructores.isEmpty) {
        sueltos.add(
          '${m.declara} se declara en ${declarantes.join(", ")} y NADIE LO '
          'CONSTRUYE — ${m.porque}',
        );
      }
    }

    expect(
      sueltos,
      isEmpty,
      reason: 'mecanismos que llegan a un solo extremo:\n  ${sueltos.join("\n  ")}',
    );
  });

  test('lo que la constitución vende, el código tiene dónde ponerlo', () {
    // **ESTA es la afirmación que mide algo**, y la primera prueba de este
    // archivo no: aquella falla porque faltan clases, y una prueba que falla
    // porque falta un fichero es un error de compilación disfrazado de prueba
    // —lo que la 027 pagó—. Esta falla sobre un documento que YA EXISTE.
    //
    // La constitución, en su principio VI, vende «servicios sueltos que no son
    // suscripción —la sesión presencial, cotizada según el desplazamiento—». Esa
    // frase lleva ahí desde la 2.1.0 y **el código no tiene dónde poner ni una
    // de sus cifras**: ni el suelo, ni el lugar, ni la ventana. Es la misma
    // forma que `encuentrosAlMes` en la 021: algo que el producto promete y
    // tiene un solo extremo.
    final constitucion = File('.specify/memory/constitution.md');
    expect(
      constitucion.existsSync(),
      isTrue,
      reason: 'sin la constitución esta prueba no mide nada',
    );
    final texto = constitucion.readAsStringSync();
    expect(
      texto.length,
      greaterThan(1000),
      reason: 'la constitución salió vacía: la compuerta mediría el vacío',
    );
    expect(
      texto.contains('la sesión presencial'),
      isTrue,
      reason: 'la constitución ya no vende la sesión presencial: si se quitó a '
          'propósito, esta compuerta sobra y hay que decirlo en research.md',
    );

    final fuentes = _lasFuentes();
    expect(fuentes.length, greaterThan(100), reason: 'no se leyó lib/');

    final fuenteUnica = fuentes.firstWhere(
      (f) => _nombre(f) == 'niveles.dart',
      orElse: () => throw StateError('no existe niveles.dart'),
    );
    final declarado = _sinComentarios(fuenteUnica);

    final otras = fuentes.where((f) => _nombre(f) != 'niveles.dart');
    final cuerposAjenos = {
      for (final f in otras) _nombre(f): _sinComentarios(f),
    };

    final sinLeer = <String>[];
    for (final cifra in _lasCifras) {
      final declaraciones = RegExp(
        'const\\s+\\w+\\s+(\\w*' + cifra + '\\w*)\\s*=',
        caseSensitive: false,
      ).allMatches(declarado).map((m) => m.group(1)!).toList();

      if (declaraciones.isEmpty) {
        sinLeer.add(
          'la constitución vende la sesión presencial y la fuente única no '
          'declara nada llamado «$cifra»: se cobra sin tener de dónde sacar la '
          'cifra, que es la mitad del defecto que esta feature cierra',
        );
        continue;
      }

      for (final nombre in declaraciones) {
        final lectores = cuerposAjenos.entries
            .where((e) => e.value.contains(nombre))
            .map((e) => e.key);
        if (lectores.isEmpty) {
          sinLeer.add(
            '«$nombre» está en la fuente única y NO LO LEE NADIE fuera de ella: '
            'una cifra que solo se declara es la otra mitad del defecto',
          );
        }
      }
    }

    expect(
      sinLeer,
      isEmpty,
      reason: 'lo que se vende y no tiene dónde vivir:\n  ${sinLeer.join("\n  ")}',
    );
  });}
