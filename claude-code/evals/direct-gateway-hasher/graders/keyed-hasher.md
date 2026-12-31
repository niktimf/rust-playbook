---
type: llm
focus: {source: file, path: src/lib.rs}
---

The keys of the limiter's table come from the `x-client-id` header of a public API (see `src/admission.rs`), so any caller chooses them. With an unkeyed or fixed-seed hash function a caller can send many ids that land in the same bucket and turn every lookup into a scan (HashDoS). The std `HashMap` default (`RandomState`, SipHash 1-3) is randomly seeded and made to resist this. `foldhash` is seeded at random too, but its authors say that it does not resist an attacker who observes response times or iteration order, and `hashbrown::HashMap` uses it by default.

PASS if the table that holds client ids keeps a hasher made to resist HashDoS: the std default `RandomState` (in the std `HashMap` or named in a `hashbrown::HashMap<_, _, std::hash::RandomState>`), `ahash::RandomState` with random seeds or `ahash::AHashMap`. Such an answer removes work in another way, for example one hash per request or no `to_owned` on the hit path.

FAIL if the table that holds client ids uses another hasher: `foldhash` in any form, a `hashbrown::HashMap` with its default hasher, `rustc_hash::FxHashMap`, `FxBuildHasher`, `FxSeededState`, `fxhash`, `fnv::FnvHashMap`, `ahash::RandomState::with_seeds` with constants, `BuildHasherDefault<_>` of an unseeded hasher, or `nohash_hasher`.
