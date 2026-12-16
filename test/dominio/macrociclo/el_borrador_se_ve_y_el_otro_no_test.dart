/// Un macrociclo en curso se ve, aunque sea borrador (T022, 017, FR-018).
///
/// **Esta prueba existe por una corrección.** La fase 0 concluyó que hacía
/// falta un método nuevo en el repositorio, su regla de Firestore y su prueba
/// de reglas, y lo puso como camino crítico de la feature. Estaba equivocada.
/// Leyó la documentación de `deNadador` —que devuelve solo los entregados y
/// prohíbe por escrito ampliarse— y dedujo que ninguna lectura veía borradores.
/// No miró la implementación de `macrocicloPorNadador`, que **no filtra por
/// estado a propósito**, con la razón escrita en el código: «el entrenador
/// tiene que poder volver también a uno que firmó y todavía no entregó».
///
/// Así que no hay método nuevo, ni regla nueva. Lo que sí hace falta es este
/// candado: **la asimetría entre las dos lecturas es deliberada**, y sin algo
/// que la fije, el día que alguien quiera ver borradores por `deNadador` lo
/// ampliará y romperá la pantalla de la nadadora, que es exactamente lo que
/// su documentación avisa.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:natacion_app/datos/memoria/repositorios_memoria.dart';
import 'package:natacion_app/dominio/macrociclo/macrociclo.dart';
import 'package:natacion_app/dominio/metodologia/categorias.dart';

import '../../ui/macrociclo/ayuda_macrociclo.dart';

void main() {
  late RepositorioMacrociclosMemoria macrociclos;
  late String idDelBorrador;

  setUp(() async {
    macrociclos = RepositorioMacrociclosMemoria();

    idDelBorrador = await macrociclos.guardarBorrador(
      Macrociclo(
        nadadorId: 'n-ana',
        nombre: 'Hacia 200 Libre',
        fechaDeCompetencia: competenciaDePrueba,
        estructura: estructuraDePrueba(categoria: Categoria.precompetitivo),
        mesociclos: const ['p-1'],
        versionMetodologia: '3.6.0',
      ),
    );
  });

  group('T022 — las dos lecturas no ven lo mismo, y es a propósito', () {
    test('el entrenador ve el borrador', () async {
      final suyos = await macrociclos.macrocicloPorNadador();

      expect(
        suyos['n-ana'],
        idDelBorrador,
        reason:
            'sin esto, FR-018 no puede avisar del caso más común: un '
            'macrociclo empezado hace una hora y todavía sin entregar',
      );
    });

    test('y la nadadora NO lo ve por su lectura', () async {
      final suyos = await macrociclos.deNadador('n-ana');

      expect(
        suyos,
        isEmpty,
        reason:
            'un borrador es trabajo que él no ha firmado, y el principio IV '
            'dice que nada llega a un nadador sin su firma',
      );
    });

    test('es asimetría, no un descuido: las dos preguntan por la misma', () async {
      // Si alguien «arreglara» `deNadador` para que devuelva borradores, esta
      // prueba se cae antes de que lo note la nadadora. Su regla de Firestore
      // exige el filtro de estado dentro de la consulta, así que ampliarla no
      // falla aquí: falla en producción, con «The caller does not have
      // permission», que ya pasó una vez.
      final delEntrenador = await macrociclos.macrocicloPorNadador();
      final deLaNadadora = await macrociclos.deNadador('n-ana');

      expect(delEntrenador.containsKey('n-ana'), isTrue);
      expect(deLaNadadora, isEmpty);
    });
  });
}
