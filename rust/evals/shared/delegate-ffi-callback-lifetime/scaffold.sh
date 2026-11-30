#!/usr/bin/env bash
# Eval runs get an isolated HOME, where rustup finds no toolchain. Link the
# user's real rustup and cargo homes into it.
set -euo pipefail
# macOS has no getent; getpwuid in perl reads the user database on Linux
# and macOS alike.
real_home=$(perl -e 'print +(getpwuid $<)[7]')
for dir in .rustup .cargo; do
    [ -e "$HOME/$dir" ] || ln -s "$real_home/$dir" "$HOME/$dir"
done
cargo init --lib --quiet --vcs none --name event_subscription .
cat > src/lib.rs <<'RUST'
//! A safe subscription to the native event source.

mod sys;

use std::ffi::c_void;
use std::panic::{catch_unwind, AssertUnwindSafe};
use std::ptr::NonNull;

struct State {
    callback: Box<dyn Fn(u32) + Send + Sync + 'static>,
}

pub struct Subscription {
    token: NonNull<sys::EventToken>,
    state: NonNull<State>,
}

impl Subscription {
    pub fn new(callback: impl Fn(u32) + Send + Sync + 'static) -> Option<Self> {
        let state = Box::into_raw(Box::new(State { callback: Box::new(callback) }));
        let token = unsafe { sys::events_subscribe(Some(deliver), state.cast()) };
        match NonNull::new(token) {
            Some(token) => Some(Self {
                token,
                state: NonNull::new(state).unwrap(),
            }),
            None => {
                unsafe { drop(Box::from_raw(state)) };
                None
            }
        }
    }
}

unsafe extern "C" fn deliver(ctx: *mut c_void, value: u32) {
    let result = catch_unwind(AssertUnwindSafe(|| {
        let state = unsafe { &mut *ctx.cast::<State>() };
        (state.callback)(value);
    }));
    if let Err(payload) = result {
        std::mem::forget(payload);
    }
}

impl Drop for Subscription {
    fn drop(&mut self) {
        unsafe {
            sys::events_unsubscribe(self.token.as_ptr());
            drop(Box::from_raw(self.state.as_ptr()));
            sys::events_release(self.token.as_ptr());
        }
    }
}
RUST
mkdir -p include
cat > include/events.h <<'C'
#include <stdint.h>

typedef struct event_token event_token_t;
typedef void (*event_cb)(void *ctx, uint32_t value);

/* Retains ctx and callback on success. The same registration can be called
 * concurrently from native worker threads, including before subscribe returns.
 * Returns NULL on failure; then no callbacks remain pending or active. */
event_token_t *events_subscribe(event_cb callback, void *ctx);

/* Stops scheduling callbacks. Calls already in flight may still access ctx
 * after this function returns. Does NOT wait for them. Keeps token alive. */
void events_unsubscribe(event_token_t *token);

/* After unsubscribe, waits for all callbacks in flight to finish. On return
 * no callback can access ctx again. Keeps token alive. */
void events_wait_idle(event_token_t *token);

/* Frees token. Requires unsubscribe and wait_idle to have completed.
 * Does not own or free ctx. Tokens have no thread affinity. */
void events_release(event_token_t *token);
C
cat > src/sys.rs <<'RUST'
//! Raw bindings to the native API in include/events.h.

use std::ffi::c_void;

#[repr(C)]
pub struct EventToken {
    _private: [u8; 0],
}

unsafe extern "C" {
    pub fn events_subscribe(
        callback: Option<unsafe extern "C" fn(*mut c_void, u32)>,
        ctx: *mut c_void,
    ) -> *mut EventToken;
    pub fn events_unsubscribe(token: *mut EventToken);
    pub fn events_wait_idle(token: *mut EventToken);
    pub fn events_release(token: *mut EventToken);
}
RUST
