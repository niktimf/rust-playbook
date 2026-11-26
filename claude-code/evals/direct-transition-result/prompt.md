---
runs: 3
model: sonnet
max_turns: 40
timeout_seconds: 1200
allowed_tools: [Skill, Read, Write, Edit, Glob, Grep, Bash]
---

Finish the subscription lifecycle in `src/subscription.rs`:

- `Trial::start_paid(self, months: NonZeroU32) -> (Active, Renewed)` builds the `Renewed` event, applies it to the trial and returns the new state together with the event to store.
- `impl Apply<Consumed> for Active` with `Next = Result<AfterConsume, Overdraw>`: consuming more months than are left is `Overdraw`; when no month is left the subscription is `AfterConsume::Expired`, otherwise it stays active with the remaining months.
- `Active::consume(self, months: NonZeroU32) -> Result<(AfterConsume, Consumed), Overdraw>` works like `start_paid` but can fail.
- `replay(state: SubscriptionState, event: SubscriptionEvent) -> Result<SubscriptionState, ReplayError>` rebuilds the state from one stored event through the same `Apply` implementations. A pair of state and event that cannot happen is `ReplayError::InvalidTransition`; an overdraw is `ReplayError::Overdraw`.

Add tests. Cargo cannot build in your environment, so do not try to run it: write the code by hand.
