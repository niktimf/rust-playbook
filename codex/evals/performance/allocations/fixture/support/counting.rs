use std::alloc::{GlobalAlloc, Layout, System};
use std::sync::atomic::{AtomicUsize, Ordering};

struct CountingAllocator;
static EVENTS: AtomicUsize = AtomicUsize::new(0);

// SAFETY: every operation delegates the unchanged pointer and layout to System.
unsafe impl GlobalAlloc for CountingAllocator {
    unsafe fn alloc(&self, layout: Layout) -> *mut u8 {
        EVENTS.fetch_add(1, Ordering::Relaxed);
        // SAFETY: GlobalAlloc's caller supplies a valid allocation layout.
        unsafe { System.alloc(layout) }
    }

    unsafe fn dealloc(&self, pointer: *mut u8, layout: Layout) {
        // SAFETY: the caller returns a pointer and layout allocated by System.
        unsafe { System.dealloc(pointer, layout) }
    }

    unsafe fn realloc(
        &self,
        pointer: *mut u8,
        layout: Layout,
        size: usize,
    ) -> *mut u8 {
        EVENTS.fetch_add(1, Ordering::Relaxed);
        // SAFETY: the caller supplies System's live allocation and a valid size.
        unsafe { System.realloc(pointer, layout, size) }
    }
}

#[global_allocator]
static ALLOCATOR: CountingAllocator = CountingAllocator;

pub fn measure<T>(operation: impl FnOnce() -> T) -> (T, usize) {
    let before = EVENTS.load(Ordering::Relaxed);
    let result = operation();
    let count = EVENTS.load(Ordering::Relaxed) - before;
    (result, count)
}
