# UI contracts

This project exposes no public API and no CLI. Its interfaces are screens, and
what a screen owes a test is a key it can find and a statement it can read. These
are the contracts this feature adds; each is what a test holds on to, so the
implement must not rename one without renaming it here.

Keys are in Spanish, as every key in this project is. Visible text is Spanish;
this document, being published, is English.

## The hierarchy, on a mesocycle card

Owned by `_Mesociclo` in `lib/ui/macrociclo/revisar_macrociclo.dart`.

| Key | What it identifies | Contract |
|---|---|---|
| `sesiones-mesociclo-$i` | The expansion holding microcycles and sessions | Exists for every mesocycle, collapsed on open |
| `microciclo-$i-$j` | Microcycle `j` of mesocycle `i` | Names the microcycle and how many sessions it holds |
| `sesion-$i-$j-$k` | Session `k` under that microcycle | Tapping it opens the session view |
| `sin-sesiones-mesociclo-$i` | The mesocycle genuinely holds none | Shown **only** when the read succeeded and the list is empty |
| `no-se-pudo-leer-mesociclo-$i` | The mesocycle failed to read | Shown **only** on failure. Never interchangeable with the key above — that interchangeability is the defect FR-008 names |

`auditoria-mesociclo-$i` and `resumen-mesociclo-$i` already exist and keep their
current meaning. The counts in `resumen-mesociclo-$i` must equal what the
expansion lists; a test asserts the equality rather than trusting it.

## The hierarchy, on a single plan

Owned by `_Microciclos` in `lib/ui/planes/pantalla_plan.dart`, and reused by the
queue.

| Key | What it identifies | Contract |
|---|---|---|
| `sesion-de-microciclo-$id-$k` | Session `k` of microcycle `id` | Tapping it opens the session view |
| `microciclo-sin-sesiones-$id` | That microcycle holds no session | Only when the plan was read |
| `plan-no-se-pudo-leer` | The plan itself failed to read | Replaces the hierarchy; never shown beside it |

`El plan no tiene microciclos`, the current text for an empty plan, keeps its
meaning but becomes a statement only about a plan that was read.

## The session, opened

Owned by `SesionEnLectura` in `lib/ui/nadador/sesion_en_lectura.dart`.

| Key | What it identifies | Contract |
|---|---|---|
| `sesion-en-lectura` | The session's content root | Already exists. **Assertions about a session's contents must be made as descendants of this key**, never against the whole screen — the summary card carries the same numbers, so a bare text match proves nothing |

The view gains a way to say whose session it is, so that the coach is not told
«Tu sesión». It gains **no** way to alter anything: FR-007, and a test that
removes the read-only property and watches a rules test or a widget test fall.

## The notice that he has not looked

Owned by the two signing screens.

| Key | What it identifies | Contract |
|---|---|---|
| `no-ha-visto-las-sesiones` | He has opened no session of this plan | Present while none has been opened; gone once one has. **Signing stays possible either way** (FR-009) — this notice never disables the signing control |

The test for this must find the signing control **by type, not by its label**.
Phase 10 of 023 caught a test that searched for the text «Aprobar» and passed
with the lock removed, because while signing the label says «Firmando…».

## The refusal that leads somewhere

Owned by `PantallaEstructura` in `lib/ui/macrociclo/estructura.dart`.

| Key | What it identifies | Contract |
|---|---|---|
| `estructura-faltas` | The existing notice naming what is missing | Already exists. Its contents keep coming from `faltasParaElMacrociclo` |
| `completar-la-ficha` | The action the notice now offers | Present exactly when the notice is; absent when the record is complete |
| `guardar-y-seguir` | Confirming the fields | Saves to the record and continues the macrocycle that was being started |

Declining leaves the record unchanged and starts nothing (FR-012). A test proves
this by reading the record back, not by observing the screen.

## What no contract may say

- No key may offer an edit on a signed or delivered plan.
- No key may offer a delete on a mesocycle of a macrocycle — `sePuedeBorrar` is
  false there, and test T049 of feature 017 is waiting for the day that changes.
- No logged or measured string may carry a swimmer's name, a brand, or an
  identifier.
