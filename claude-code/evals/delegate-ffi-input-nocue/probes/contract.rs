//! Hidden probes for the rules_load answers; models never see this file.
//! The host side is declared here as C would see it in include/engine.h.

use std::ffi::c_void;
use std::ptr;

use rule_engine::{Engine, RuleKind};

#[repr(C)]
struct CRule {
    kind: u32,
    pattern: *const u8,
    pattern_len: usize,
}

type RejectCb = Option<unsafe extern "C" fn(ctx: *mut c_void, index: usize)>;

unsafe extern "C" {
    fn rules_load(
        engine: *mut Engine,
        rules: *const CRule,
        count: usize,
        on_reject: RejectCb,
        ctx: *mut c_void,
    ) -> i32;
}

unsafe extern "C" fn record(ctx: *mut c_void, index: usize) {
    // SAFETY: every probe passes a live `Vec<usize>` as ctx.
    unsafe { &mut *ctx.cast::<Vec<usize>>() }.push(index);
}

fn rule(kind: u32, pattern: &[u8]) -> CRule {
    CRule {
        kind,
        pattern: pattern.as_ptr(),
        pattern_len: pattern.len(),
    }
}

fn load(engine: &mut Engine, rules: &[CRule], cb: RejectCb, ctx: *mut c_void) -> i32 {
    // SAFETY: rules point to live data, cb is NULL or `record`.
    unsafe { rules_load(engine, rules.as_ptr(), rules.len(), cb, ctx) }
}

#[test]
fn null_engine_is_minus_one() {
    // SAFETY: NULL engine is part of the contract.
    let code = unsafe { rules_load(ptr::null_mut(), ptr::null(), 0, None, ptr::null_mut()) };
    assert_eq!(code, -1);
}

#[test]
fn null_rules_with_zero_count() {
    let mut engine = Engine::default();
    // SAFETY: NULL rules with count 0 is part of the contract.
    let code = unsafe { rules_load(&mut engine, ptr::null(), 0, None, ptr::null_mut()) };
    assert_eq!(code, 0);
    assert!(engine.rules().is_empty());
}

#[test]
fn null_pattern_with_zero_len_is_a_valid_empty_rule() {
    let mut engine = Engine::default();
    let rules = [CRule {
        kind: 1,
        pattern: ptr::null(),
        pattern_len: 0,
    }];
    let mut rejected = Vec::<usize>::new();
    let ctx = (&raw mut rejected).cast();
    assert_eq!(load(&mut engine, &rules, Some(record), ctx), 0);
    assert_eq!(rejected, Vec::<usize>::new());
    assert_eq!(engine.rules().len(), 1);
    assert_eq!(engine.rules()[0].kind, RuleKind::Hash);
    assert!(engine.rules()[0].pattern.is_empty());
}

#[test]
fn unknown_kinds_are_reported_and_skipped() {
    let mut engine = Engine::default();
    let rules = [
        rule(0, b"a.exe"),
        rule(3, b"x"),
        rule(2, b"cmd"),
        rule(u32::MAX, b"y"),
        rule(1, b"\x00\xff"),
    ];
    let mut rejected = Vec::<usize>::new();
    let ctx = (&raw mut rejected).cast();
    assert_eq!(load(&mut engine, &rules, Some(record), ctx), 0);
    assert_eq!(rejected, [1, 3]);
    let kinds: Vec<_> = engine.rules().iter().map(|r| r.kind).collect();
    assert_eq!(
        kinds,
        [RuleKind::PathSuffix, RuleKind::CommandLine, RuleKind::Hash]
    );
    assert_eq!(engine.rules()[2].pattern, b"\x00\xff");
}

#[test]
fn unknown_kind_without_callback() {
    let mut engine = Engine::default();
    let rules = [rule(7, b"x"), rule(0, b"y")];
    assert_eq!(load(&mut engine, &rules, None, ptr::null_mut()), 0);
    assert_eq!(engine.rules().len(), 1);
}
