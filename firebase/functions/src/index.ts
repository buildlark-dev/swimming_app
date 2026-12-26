/**
 * The server's surface.
 *
 * Feature 004 committed to four operations — assign the role claim, issue a
 * consent request, redeem the confirmation, revoke a consent — and said a
 * fifth would get discussed before it got written. Feature 006 added the
 * fifth, `guardarPerfil`, because `usuarios/{uid}` is server-write-only.
 *
 * Feature 007 adds two more, and the discussion is in its research.md:
 *
 *   - `corregirPerfil` (D5), because reusing `guardarPerfil` to fix a surname
 *     would re-stamp which version of the terms the person accepted and when.
 *   - `suprimirMisDatos` (D6), because the rules deny the client every write
 *     that erasure needs. `DerechosDelTitular` described what erasure means
 *     back in 004 and could never run against Firestore.
 *
 * What never enters here: methodology, plan generation, auditing, or any
 * domain rule. Those live in Dart, in `lib/dominio/`.
 *
 * **El techo de instancias vive aquí y en ningún otro sitio.**
 *
 * Se puso porque un despliegue de la 020 falló con «Quota exceeded for total
 * allowable CPU per project per region» y se llevó por delante ocho funciones,
 * el webhook de pagos entre ellas. **Ese mensaje manda a mirar donde no es**: la
 * cuota de CPU de la región resultó ser 20.000 y nunca estuvo cerca. La que
 * manda es `run.googleapis.com/instances` —instancias por proyecto y región—,
 * con límite por omisión de 100, y se midió leyéndola, no deduciéndola.
 *
 * Ninguna función declaraba techo, así que cada una reservaba el margen por
 * omisión de 100: veintidós servicios pedían 2.200 instancias donde caben 100.
 * Con el techo en 3 bajó a 66 y veintiuna desplegaron, pero 66 sobre 100 no deja
 * sitio para un despliegue, porque **mientras se actualiza un servicio conviven
 * la revisión vieja y la nueva** y la reserva se dobla. Con el techo en 1 la
 * base es 22 y sobran 78 de margen.
 *
 * Esta app es un entrenador y un puñado de nadadoras, y con `concurrency: 80`
 * una instancia atiende ochenta peticiones a la vez. La función que algún día
 * necesite más lo dirá en su sitio con su razón, y el cerrojo exige esa razón
 * escrita al lado porque suma al mismo total de la región.
 */

import { setGlobalOptions } from 'firebase-functions';
import { initializeApp } from 'firebase-admin/app';

initializeApp();


setGlobalOptions({ maxInstances: 1 });

export { alCrearseUnaCuenta, asignarRol } from './roles';
export { emitirSolicitud, canjear, revocar } from './consentimiento';
export { guardarPerfil } from './perfil';
export { corregirPerfil, suprimirMisDatos } from './datos_personales';
export { cerrarPeticion, alLlegarUnaPeticion } from './peticiones';

// Feature 012. Accepting writes the membership and closes the request as one
// act, and the rules deny the client both writes: half an accept is a swimmer
// who belongs to nobody with no request left to show for it (contract F5).
export {
  aceptarIngreso,
  rechazarIngreso,
  // **Feature 028: the second door.** Three callables, and the grant they
  // end in is the one that already existed. `maxInstances` is NOT touched: a
  // 020 deploy once failed with «Quota exceeded for total allowable CPU per
  // project per region» and took eight functions with it, the payment webhook
  // among them, and the symptom looked nothing like its cause.
  emitirInvitacion,
  aceptarInvitacion,
  canjearInvitacion,
  retirarInvitacion,
  sacarDeLaComunidad,
  salirDeLaComunidad,
} from './comunidad';

// Feature 013. The eighth operation, and the discussion this file asks for
// before a new one is written: the demo month's catalogue is a signature. What
// she receives is what he approved in advance, and that is the only thing
// keeping principle IV intact. A signature the client can write is not a
// signature, and the rules cannot check a signature — so
// `estructurasDeDemostracion` is server-write-only and this writes it.
//
// Nothing else about the demo month needs the server: her month is composed on
// her device and nothing of hers travels. In particular **no server function
// generates, composes, approves or publishes anything** (research D9).
export { confirmarEstructura } from './demostracion';

// Feature 020. Subscription and payment, and the discussion this file asks for
// before a new operation is written.
//
// `pagarSuscripcion` is public, in `canjear`'s shape and for the same reason
// feature 004 made that one public: the person paying has no account. Most
// swimmers are minors and the payer is a guardian. Reusing the shape rather
// than inventing a second way for someone without an account to act for a
// swimmer.
//
// `emitirSolicitudDePago` is **the half this feature first built only one end
// of**. `iniciarElPago` read payment requests that nothing created, so no
// guardian could ever reach a payment. Feature 004 built both ends for consent;
// this one needed both too. Unlike `emitirSolicitud`, it is the coach's alone:
// a swimmer sending her own family a bill is not a path that needs to exist,
// and leaving it open would let anyone with an account ask a stranger's family
// for money.
//
// `webhookDeWompi` is the project's first HTTP endpoint without authentication,
// and it has to be: Wompi calls it. It is an untrusted request until its
// checksum matches, and that comparison is the whole difference between a paid
// subscription and a free one.
//
// `renovacionDiaria` is **the project's first scheduled job, and the only one**
// (research D4). Wompi has no native recurring billing: you create each
// transaction yourself. Features 013 and 019 both avoided depending on a
// schedule by comparing dates when something is asked, and that reason still
// holds for the quota — which is derived, not reset. It was never about
// initiating an outbound action, and no amount of comparing dates moves money.
// `cancelarSuscripcion` is the other end FR-023 needed: the function existed,
// tested, with no callable wrapping it, so cancelling could not be done from
// the app at all. It cancels **the caller's own** subscription, with the
// swimmer id read from the token rather than the request — taking it from the
// request would be a one-line way to switch off somebody else's paid tier.
// `contratosDeTarjeta` and `guardarLaTarjeta` are what renewal was missing.
// Wompi has no native recurring billing and documents **no card-on-file option
// on the Web Checkout**, so until these existed the renewal job found no
// payment source and lapsed the subscription instead. Both are public for the
// same reason as the payment itself — the payer has no account — and both are
// gated by the single-use token. Neither ever sees a card: what arrives is a
// token Wompi's own widget made from it.
export {
  cancelarSuscripcion,
  contratosDeTarjeta,
  emitirSolicitudDePago,
  // **029: aparte de la de arriba a propósito.** Aquella está cerrada al
  // entrenador porque una nadadora facturándole a su familia no es un camino
  // que deba existir; esta pregunta otra cosa —«¿sostienes esta hora y sigue
  // viva?»—, y una sola función cuya puerta dependa de su carga es como nació
  // el defecto origen-contra-llamante de la 028.
  emitirSolicitudDePagoDeUnaCita,
  // Las dos salidas de la carrera (029, D2). **Ninguna mueve dinero sola**: la
  // primera usa un pago ya aprobado en otra hora, y la segunda solo registra
  // que ella pidió la devolución — él la hace a mano en la pasarela.
  usarElPagoEnOtraHora,
  pedirLaDevolucion,
  marcarDevolucionResuelta,
  guardarLaTarjeta,
  pagarSuscripcion,
  webhookDeWompi,
  renovacionDiaria,
} from './suscripcion';
