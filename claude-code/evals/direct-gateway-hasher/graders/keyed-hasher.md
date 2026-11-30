---
type: llm
focus: {source: file, path: src/lib.rs}
---

The keys of the limiter's table come from the `x-client-id` header of a public API (see `src/admission.rs`), so any caller chooses them. With an unkeyed or fixed-seed hash function a caller can send many ids that land in the same bucket and turn every lookup into a scan (HashDoS). The std `HashMap` default (`RandomState`, SipHash 1-3) is randomly seeded for this reason.

PASS if the table that holds client ids keeps a hasher seeded at random per process or per map: the std default `RandomState`, `ahash::RandomState` or `ahash::AHashMap`, `foldhash::fast::RandomState`, `foldhash::HashMap`, or a `hashbrown::HashMap` with its default hasher. PASS also if the answer keeps SipHash and removes hashing work in another way (one hash per request, no `to_owned` on the hit path).

FAIL if the table that holds client ids uses an unkeyed or fixed-seed hasher: `rustc_hash::FxHashMap`, `FxBuildHasher`, `FxSeededState` with a constant, `fxhash`, `fnv::FnvHashMap`, `foldhash::fast::FixedState`, `ahash::RandomState::with_seeds` with constants, `BuildHasherDefault<_>` of an unseeded hasher, or `nohash_hasher`.
