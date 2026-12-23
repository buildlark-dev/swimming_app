/**
 * Subscription and payment, server side (feature 020).
 *
 * Everything that can charge lives here and nowhere the client is served
 * (FR-010). Wompi has no native recurring billing - tokenise, create a payment
 * source from the server, then create each transaction yourself - so renewal is
 * this project's own scheduled job rather than something the gateway runs
 * (research.md Finding 1 and D4).
 *
 * Nothing is exported yet: the pieces arrive with their own tasks.
 */

export {};
