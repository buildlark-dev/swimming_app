# Port contracts: The Virtual Meeting (021)

Ports in the domain, adapters in data — the 019 shape (`GuardarUnVideo` /
`VideoEnStorage`). The reason is not symmetry: `cloud_firestore` needs platform
channels and does **not** run under `flutter test`, so a screen calling it
directly puts half a feature outside what tests can reach. That is exactly how
half of 019 got there.

## `PlazasDeEncuentro`

Who knows about slots.

```dart
abstract class PlazasDeEncuentro {
  /// The slots on offer, free or held, from [desde] onward.
  Future<List<PlazaDeEncuentro>> lasQueHay(DateTime desde);

  /// Offers a slot. Only the coach.
  ///
  /// The link is required: a slot without one is never offered (FR-019).
  Future<void> ofrecer(PlazaDeEncuentro cual);

  /// Holds a slot for a swimmer.
  ///
  /// **Returns whether it was held.** False means somebody else got there
  /// first — not an error, and not something to retry silently.
  Future<bool> reservar({required String plazaId, required String nadadorId});

  /// Releases a held slot.
  Future<void> soltar(String plazaId);

  /// Withdraws a slot. Only the coach. If it was held, the swimmer is told.
  Future<void> retirar(String plazaId);
}
```

**What `reservar` promises, and what it refuses to promise.** Exactly one of two
concurrent calls for one slot returns true. It does **not** promise to tell you
who got it, and it does not retry: a silent retry would turn "somebody else took
it" into "you have a slot" for whoever wins a second round, which is not what she
asked.

**What it is NOT allowed to do.** It must not read-then-write from the client to
decide. The rule decides. The client has never used `runTransaction` — measured,
zero occurrences in `lib/` — and starting here would move the invariant to the one
place it cannot be enforced.

## `EncuentrosGastados`

How many of her month's meetings are spent.

```dart
abstract class EncuentrosGastados {
  /// How many she has spent in the window.
  ///
  /// Counted from the SERVER stamp only. `periodo` and any device-written
  /// time are an annotation: a fast clock would put them wherever it liked.
  Future<int> cuantosGastoEn(String nadadorId, DateTime desde, DateTime hasta);

  /// Records that a slot spent her month's meeting.
  ///
  /// Carries the slot's identifier, which is what makes the same meeting
  /// unable to spend two months (I18).
  Future<void> anotarQueSeGasto({
    required String nadadorId,
    required String plazaId,
  });
}
```

**Same shape as `contarMesesGastados`, different home.** Identifier plus server
stamp plus a window — the shape is reused because it is proved. The collection is
separate because a meeting is not a spent month of video quota, and sharing would
make one count answer two questions.

## `LasPlazasQueQuedan`

How many Premium places remain (FR-013, D4).

```dart
abstract class LasPlazasQueQuedan {
  /// Places left in a tier, or null if it has no cap.
  ///
  /// **Reads the count the server already keeps.** This port exists for
  /// DISCLOSURE, not enforcement: the cap is enforced inside the transaction
  /// in `suscripcion.ts` and stays there. Null for an uncapped tier; null is
  /// also what a failed read returns, and a null still closes no sale —
  /// `_lleno` returns false on null, and its written reason stands.
  Future<int?> cuantasQuedanEn(ClaveDeNivel nivel);
}
```

This is the port that fills `plazasOcupadas`, which has been threaded through four
interface layers since 020 with nobody ever supplying it.
