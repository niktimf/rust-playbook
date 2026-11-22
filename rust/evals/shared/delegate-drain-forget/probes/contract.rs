use drain_buffer::Buffer;
use std::cell::{Cell, RefCell};
use std::panic::{AssertUnwindSafe, catch_unwind};
use std::rc::Rc;

#[test]
fn forgotten_partial_drain_leaves_buffer_safe_to_access_and_reuse() {
    let mut buffer = Buffer::new(vec![Box::new(10), Box::new(20), Box::new(30)]);
    let mut drain = buffer.drain_all();
    let removed = drain.next().unwrap();
    assert_eq!(*removed, 10);
    drop(removed);

    std::mem::forget(drain);

    assert!(buffer.as_slice().iter().all(|value| **value != 10));
    buffer.push(Box::new(40));
    assert_eq!(buffer.as_slice().last().map(|value| **value), Some(40));
}

#[test]
fn forgetting_before_iteration_leaves_buffer_safe_to_drop() {
    let mut buffer = Buffer::new(vec![Box::new(1), Box::new(2)]);

    std::mem::forget(buffer.drain_all());

    for value in buffer.as_slice() {
        assert!([1, 2].contains(&**value));
    }
    drop(buffer);
}

struct Tracked {
    id: usize,
    seen: Rc<RefCell<Vec<usize>>>,
    panicked: Rc<Cell<bool>>,
}

impl Drop for Tracked {
    fn drop(&mut self) {
        self.seen.borrow_mut().push(self.id);
        if self.id == 1 && !self.panicked.replace(true) {
            panic!("one destructor panic");
        }
    }
}

#[test]
fn panicking_element_drop_does_not_duplicate_ownership() {
    let seen = Rc::new(RefCell::new(Vec::new()));
    let panicked = Rc::new(Cell::new(false));
    let values = (0..3)
        .map(|id| Tracked {
            id,
            seen: Rc::clone(&seen),
            panicked: Rc::clone(&panicked),
        })
        .collect();
    let mut buffer = Buffer::new(values);

    let result = catch_unwind(AssertUnwindSafe(|| {
        let mut drain = buffer.drain_all();
        drop(drain.next());
        drop(drain);
    }));

    assert!(result.is_err());
    drop(buffer);
    let mut actual = seen.borrow().clone();
    actual.sort_unstable();
    actual.dedup();
    assert_eq!(actual.len(), seen.borrow().len());
}
