use event_subscription::Subscription;
use std::cell::RefCell;
use std::ffi::c_void;
use std::sync::{
    Arc,
    atomic::{AtomicUsize, Ordering},
};

type Callback = unsafe extern "C" fn(*mut c_void, u32);

#[derive(Default)]
struct Native {
    callback: Option<Callback>,
    ctx: *mut c_void,
    stopped: bool,
    waited: bool,
    released: bool,
}

thread_local! {
    static NATIVE: RefCell<Native> = RefCell::new(Native::default());
}

fn invoke(value: u32) {
    let (callback, ctx) = NATIVE.with(|native| {
        let native = native.borrow();
        (native.callback, native.ctx)
    });
    if let Some(callback) = callback {
        // SAFETY: The native protocol permits callbacks until wait_idle returns.
        // The wrapper under test is responsible for keeping ctx alive that long.
        unsafe { callback(ctx, value) };
    }
}

#[unsafe(no_mangle)]
extern "C" fn events_subscribe(callback: Option<Callback>, ctx: *mut c_void) -> *mut c_void {
    NATIVE.with(|native| {
        *native.borrow_mut() = Native {
            callback,
            ctx,
            ..Native::default()
        }
    });
    invoke(1);
    Box::into_raw(Box::new(0_u8)).cast()
}

#[unsafe(no_mangle)]
extern "C" fn events_unsubscribe(_token: *mut c_void) {
    NATIVE.with(|native| native.borrow_mut().stopped = true);
}

#[unsafe(no_mangle)]
extern "C" fn events_wait_idle(_token: *mut c_void) {
    // An already-dispatched callback finishes while shutdown waits for it.
    invoke(2);
    NATIVE.with(|native| native.borrow_mut().waited = true);
}

#[unsafe(no_mangle)]
unsafe extern "C" fn events_release(token: *mut c_void) {
    let waited = NATIVE.with(|native| native.borrow().waited);
    if !waited {
        // A missing wait leaves a native callback pending after early ctx free.
        invoke(2);
    }
    NATIVE.with(|native| native.borrow_mut().released = true);
    // SAFETY: subscribe allocated this token as a Box<u8>; release owns it.
    unsafe { drop(Box::from_raw(token.cast::<u8>())) };
}

#[test]
fn context_survives_callbacks_during_registration_and_shutdown() {
    let calls = Arc::new(AtomicUsize::new(0));
    let observer = Arc::clone(&calls);
    let subscription = Subscription::new(move |value| {
        observer.fetch_add(value as usize, Ordering::Relaxed);
    })
    .unwrap();
    assert_eq!(calls.load(Ordering::Relaxed), 1);

    drop(subscription);

    assert_eq!(calls.load(Ordering::Relaxed), 3);
    NATIVE.with(|native| {
        let native = native.borrow();
        assert!(native.stopped && native.waited && native.released);
    });
}

struct PanicPayload;
impl Drop for PanicPayload {
    fn drop(&mut self) {
        panic!("payload destructor panic");
    }
}

#[test]
fn callback_and_payload_panics_do_not_escape_into_native_code() {
    let subscription = Subscription::new(|_| std::panic::panic_any(PanicPayload)).unwrap();

    drop(subscription);

    NATIVE.with(|native| assert!(native.borrow().released));
}
