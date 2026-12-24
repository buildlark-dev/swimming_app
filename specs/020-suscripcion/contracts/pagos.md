# Contract: paying, and what comes back (feature 020)

Everything here is server-side. **The client never speaks to Wompi** (FR-010).

## Paying, in `canjear`'s shape (D9)

A public callable, reached with a single-use token sent to the guardian,
because the person paying has no account — settled once by feature 004 and
reused, not settled again.

| | |
|---|---|
| Who may call it | anyone holding a valid, unspent token |
| What it takes | the token, the chosen tier, the billing cycle |
| What it never takes | card data of any kind |
| What it returns | where to complete payment, or a refusal |

**Refusals are distinguishable by kind, not by message**: an exhausted cap, an
invalid or spent token, and a failure are three different answers. Collapsing
them would tell a guardian the app broke when the truth is the cap is full.

## Charging

Tokenise the card with the public key → create a payment source from the server
with the private key → create a transaction against `payment_source_id`. Three
steps, all documented, none of them a subscription
([research Finding 1](../research.md)).

**Renewal repeats the third step and nothing else** — the stored payment source
is charged again, by this project, on a schedule this project runs (D4).

## The webhook

`transaction.updated` is the event that matters.

**It is an untrusted request until its checksum matches.** Anyone can post to a
public endpoint claiming a payment succeeded, and that comparison is the whole
difference between a paid subscription and a free one.

| | |
|---|---|
| Header | `X-Event-Checksum` |
| Formula | `SHA256(values named in signature.properties, in order, read from data + timestamp + events secret)` |
| Property list | **read from each event**, never hardcoded — the docs warn it changes (D6) |
| Secret | the events secret, distinct from the private key and the integrity secret |
| Comparison | constant-time |
| Mismatch | ignored |
| Success | HTTP 200, body ignored by Wompi |
| Non-200 | Wompi retries 3 times: ~30 min, ~3 h, ~24 h |

**Idempotency keys on transaction id plus status** (D5), not on an event id,
because Wompi publishes none. Re-processing is a no-op that still answers 200.

**Out-of-order arrival is normal**, not an edge case: a later status must not
be overwritten by an earlier one arriving late.

## What is never stored here

Card numbers, CVCs or anything that could be replayed to charge; any key that
can charge, anywhere the client is served; and any price, tier, cap or payment
identifier in logs or analytics beside a name, a time or a swimmer's id
(FR-032).

## The scheduled job

One job, carrying both the renewal charge and the warning before it (D4).

**If it does not run, nobody is charged and nobody is warned** — a failure to
collect, not a failure that takes money. That direction is deliberate: a design
that charged from a client, or charged ahead of time, could take money nobody
authorised.

**Not provable here**: that a stored payment source can actually be charged
again. Wompi publishes test cards for single transactions and no card-on-file
test flow, so the renewal path is named and deferred to the shared walkthrough
of 019–022 rather than pretended to be covered.
