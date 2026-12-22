//! Pointers from C turned into references. Each helper checks what can be
//! checked, null and alignment, before it creates the reference; what cannot
//! be checked (validity, aliasing, lifetime) is the caller's contract in
//! `# Safety`.

use std::ffi::{CStr, c_char};
use std::mem::MaybeUninit;
use std::ptr::NonNull;

use crate::status::EngineError;

/// `pointer`, unless it is null or not aligned for `T`.
pub(crate) fn checked<T>(
    pointer: *mut T,
    name: &'static str,
) -> Result<NonNull<T>, EngineError> {
    let pointer = NonNull::new(pointer).ok_or(EngineError::Null(name))?;
    if !pointer.is_aligned() {
        return Err(EngineError::Misaligned(name));
    }
    Ok(pointer)
}

/// A shared reference to one object, such as a handle the host owns.
///
/// # Safety
///
/// `pointer` is null, misaligned, or points to a live `T` that nothing
/// changes during `'a` except through interior mutability.
pub(crate) unsafe fn shared<'a, T>(
    pointer: *const T,
    name: &'static str,
) -> Result<&'a T, EngineError> {
    let pointer = checked(pointer.cast_mut(), name)?;
    // SAFETY: non-null and aligned; live and only shared during `'a`, as
    // the caller guarantees.
    let shared = unsafe { pointer.as_ref() };
    Ok(shared)
}

/// A unique reference to one initialized object, such as a context the
/// host hands back to a callback.
///
/// # Safety
///
/// `pointer` is null, misaligned, or points to a live `T` that nothing else
/// accesses during `'a`.
pub(crate) unsafe fn unique<'a, T>(
    pointer: *mut T,
    name: &'static str,
) -> Result<&'a mut T, EngineError> {
    let mut pointer = checked(pointer, name)?;
    // SAFETY: non-null and aligned; live and unaliased during `'a`, as the
    // caller guarantees.
    let unique = unsafe { pointer.as_mut() };
    Ok(unique)
}

/// A slot for one output value. The host may pass memory it has not
/// initialized, so the slot is `MaybeUninit`.
///
/// # Safety
///
/// `pointer` is null, misaligned, or valid for writing one `T` that nothing
/// else accesses during `'a`.
pub(crate) unsafe fn output<'a, T>(
    pointer: *mut T,
    name: &'static str,
) -> Result<&'a mut MaybeUninit<T>, EngineError> {
    let pointer = checked(pointer, name)?;
    // SAFETY: non-null and aligned; writable and unaliased during `'a`, as
    // the caller guarantees.
    let slot = unsafe { pointer.cast::<MaybeUninit<T>>().as_mut() };
    Ok(slot)
}

/// A NUL-terminated C string.
///
/// # Safety
///
/// `pointer` is null or points to a NUL-terminated string that stays
/// unchanged during `'a`.
pub(crate) const unsafe fn c_str<'a>(
    pointer: *const c_char,
    name: &'static str,
) -> Result<&'a CStr, EngineError> {
    if pointer.is_null() {
        return Err(EngineError::Null(name));
    }
    // SAFETY: non-null; NUL-terminated and unchanged during `'a`, as the
    // caller guarantees.
    let string = unsafe { CStr::from_ptr(pointer) };
    Ok(string)
}

#[cfg(test)]
mod tests {
    use std::ptr;

    use super::*;

    #[test]
    fn null_is_refused_with_the_name_of_the_argument() {
        const NAME: &str = "engine";

        // SAFETY: the null check fails before the pointer is used.
        let result = unsafe { shared(ptr::null::<u64>(), NAME) };

        assert!(matches!(result, Err(EngineError::Null(NAME))));
    }

    #[test]
    fn misaligned_output_is_refused_before_it_is_written() {
        const NAME: &str = "matched";
        let mut storage = [0_u64; 2];
        let misaligned = storage.as_mut_ptr().wrapping_byte_add(1);

        // SAFETY: the alignment check fails before the pointer is used.
        let result = unsafe { output(misaligned, NAME) };

        assert!(matches!(result, Err(EngineError::Misaligned(NAME))));
    }
}
