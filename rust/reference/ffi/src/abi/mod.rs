//! The C ABI of the library. The items are re-exported here, so callers use
//! `abi::engine_new`.

mod exports;
#[cfg(test)]
mod test_support;
#[cfg(test)]
mod tests;

pub use exports::{
    DestroyUserData, Engine, EntryVisitor, ForEachEntry, HOST_OK, LogHandler,
    engine_add_rule, engine_clear_rules, engine_fold_case, engine_free,
    engine_new, engine_scan, engine_set_log_handler,
};
