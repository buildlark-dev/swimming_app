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
 */

import { initializeApp } from 'firebase-admin/app';

initializeApp();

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
