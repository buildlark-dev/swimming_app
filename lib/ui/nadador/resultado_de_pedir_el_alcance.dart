/// Qué pasó al pedirle a su familia el alcance de vídeo (feature 019, US1).
///
/// Un sellado y no un `bool`, por lo mismo que `ResultadoDeElegir` de la 013:
/// la pantalla tiene que poder decir **qué** no se pudo, y «false» obliga a
/// inventarse el motivo o a callárselo. Las tres negativas de aquí se le dicen
/// de maneras distintas y ninguna es un fallo técnico.
library;

sealed class ResultadoDePedirElAlcance {
  const ResultadoDePedirElAlcance();
}

/// Salió. Su acudiente recibirá el enlace.
class SePidioElAlcance extends ResultadoDePedirElAlcance {
  const SePidioElAlcance();
}

/// No hay a quién pedírselo, o no se pudo.
///
/// **Las dos cosas juntas a propósito.** Desde la pantalla de ella no se
/// distinguen: en ambos casos lo que procede es decirle que no salió y que
/// puede volver a intentarlo, no explicarle si falta un servidor.
class NoSeLePudoPedir extends ResultadoDePedirElAlcance {
  const NoSeLePudoPedir();
}

/// No dio una dirección a la que mandarlo.
///
/// Se distingue de [NoSeLePudoPedir] porque **esta la puede arreglar ella**,
/// escribiendo el correo. Confundirlas dejaría a alguien reintentando contra
/// un campo vacío.
class SinCanalAQuienPedir extends ResultadoDePedirElAlcance {
  const SinCanalAQuienPedir();
}

/// Ya hay una en vuelo.
///
/// Que no se le manden dos correos al mismo acudiente por tocar dos veces.
class YaSeEstaPidiendo extends ResultadoDePedirElAlcance {
  const YaSeEstaPidiendo();
}
