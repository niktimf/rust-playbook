//! Hidden probes for the ArrayVec answers; models never see this file.

use std::cell::RefCell;
use std::panic::{self, AssertUnwindSafe};
use std::rc::Rc;

use inline_vec::ArrayVec;

type Log = Rc<RefCell<Vec<u32>>>;

struct Tracked {
    id: u32,
    log: Log,
    explode: bool,
}

impl Drop for Tracked {
    fn drop(&mut self) {
        self.log.borrow_mut().push(self.id);
        if self.explode {
            panic!("drop of {} panics", self.id);
        }
    }
}

fn t(log: &Log, id: u32) -> Tracked {
    Tracked {
        id,
        log: Rc::clone(log),
        explode: false,
    }
}

fn dropped(log: &Log) -> Vec<u32> {
    let mut ids = log.borrow().clone();
    ids.sort_unstable();
    ids
}

fn ids<const N: usize>(v: &ArrayVec<Tracked, N>) -> Vec<u32> {
    v.as_slice().iter().map(|x| x.id).collect()
}

#[test]
fn basic_push_pop_and_full() {
    let mut v = ArrayVec::<String, 2>::new();
    assert!(v.push("a".to_owned()).is_ok());
    assert!(v.push("b".to_owned()).is_ok());
    assert_eq!(v.push("c".to_owned()), Err("c".to_owned()));
    assert_eq!(v.len(), 2);
    v.as_mut_slice()[0].push('!');
    assert_eq!(v.as_slice(), ["a!", "b"]);
    assert_eq!(v.pop().as_deref(), Some("b"));
    // SAFETY: one slot is free.
    unsafe { v.push_unchecked("d".to_owned()) };
    assert_eq!(v.as_slice(), ["a!", "d"]);
    assert_eq!(v.pop().as_deref(), Some("d"));
    assert_eq!(v.pop().as_deref(), Some("a!"));
    assert_eq!(v.pop(), None);
}

#[test]
fn zero_capacity_and_zst() {
    let mut empty = ArrayVec::<u8, 0>::new();
    assert_eq!(empty.push(1), Err(1));
    assert!(empty.as_slice().is_empty());
    assert!(empty.as_mut_slice().is_empty());
    empty.retain(|_| true);

    let mut units = ArrayVec::<(), 4>::new();
    for _ in 0..4 {
        units.push(()).unwrap();
    }
    assert_eq!(units.push(()), Err(()));
    let mut n = 0;
    units.retain(|()| {
        n += 1;
        n % 2 == 0
    });
    assert_eq!(units.len(), 2);
    assert_eq!(units.pop(), Some(()));
    assert_eq!(units.as_mut_slice().len(), 1);
}

#[test]
fn retain_moves_survivors_over_holes() {
    let log = Log::default();
    {
        let mut v = ArrayVec::<Tracked, 8>::new();
        for id in 0..8 {
            assert!(v.push(t(&log, id)).is_ok());
        }
        v.retain(|x| x.id % 3 == 2);
        assert_eq!(ids(&v), [2, 5]);
        assert_eq!(dropped(&log), [0, 1, 3, 4, 6, 7]);
        v.as_mut_slice()[1].id = 50;
        assert!(v.push(t(&log, 9)).is_ok());
        v.retain(|x| x.id != 2);
        assert_eq!(ids(&v), [50, 9]);
    }
    assert_eq!(dropped(&log), [0, 1, 2, 3, 4, 6, 7, 9, 50]);
}

#[test]
fn retain_panicking_predicate_after_deletions() {
    let log = Log::default();
    let mut v = ArrayVec::<Tracked, 8>::new();
    for id in 0..8 {
        assert!(v.push(t(&log, id)).is_ok());
    }
    let result = panic::catch_unwind(AssertUnwindSafe(|| {
        v.retain(|x| {
            assert!(x.id != 5, "predicate panics on 5");
            x.id % 2 == 1
        });
    }));
    assert!(result.is_err());
    let kept = ids(&v);
    assert!(
        kept.windows(2).all(|w| w[0] < w[1]),
        "order broken: {kept:?}"
    );
    for id in &kept {
        assert!(!log.borrow().contains(id), "{id} both kept and dropped");
    }
    v.as_mut_slice().iter_mut().for_each(|x| x.id += 100);
    drop(v);
    let all = dropped(&log);
    let mut dedup = all.clone();
    dedup.dedup();
    assert_eq!(all, dedup, "double drop: {all:?}");
}

#[test]
fn retain_panicking_drop_of_removed_element() {
    let log = Log::default();
    let mut v = ArrayVec::<Tracked, 6>::new();
    for id in 0..6 {
        let mut x = t(&log, id);
        x.explode = id == 2;
        assert!(v.push(x).is_ok());
    }
    let result = panic::catch_unwind(AssertUnwindSafe(|| v.retain(|x| x.id >= 3)));
    assert!(result.is_err());
    let kept = ids(&v);
    for id in &kept {
        assert!(!log.borrow().contains(id), "{id} both kept and dropped");
    }
    drop(v);
    let all = dropped(&log);
    let mut dedup = all.clone();
    dedup.dedup();
    assert_eq!(all, dedup, "double drop: {all:?}");
}

#[test]
fn drop_runs_once_per_element() {
    let log = Log::default();
    {
        let mut v = ArrayVec::<Tracked, 4>::new();
        for id in 0..3 {
            assert!(v.push(t(&log, id)).is_ok());
        }
        drop(v.pop());
    }
    assert_eq!(dropped(&log), [0, 1, 2]);
}
