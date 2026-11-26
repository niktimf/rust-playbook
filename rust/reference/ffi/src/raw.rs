//! Pointers from C turned into references. Each helper checks what can be
//! checked, null and alignment, before it creates the reference; what cannot
//! be checked (validity, aliasing, lifetime) is the caller's contract in
//! `# Safety`.

use std::ffi::{CStr, c_char};
use std::mem::MaybeUninit;
use std::ptr::NonNull;
use std::slice;

use crate::status::EngineError;

/// An input and an output buffer from C: one buffer for a call that works in
/// place, or two that do not overlap.
#[derive(Debug)]
pub(crate) enum InOut<'a> {
    /// `input == output`: the result replaces the input.
    InPlace(&'a mut [u8]),
    Separate {
        input: &'a [u8],
        output: &'a mut [MaybeUninit<u8>],
    },
}

/// `pointer`, unless it is null or not aligned for `T`.
fn checked<T>(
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
    Ok(unsafe { pointer.as_ref() })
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
    Ok(unsafe { pointer.as_mut() })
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
    Ok(unsafe { pointer.cast::<MaybeUninit<T>>().as_mut() })
}

/// A NUL-terminated C string.
///
/// # Safety
///
/// `pointer` is null or points to a NUL-terminated string that stays
/// unchanged during `'a`.
pub(crate) unsafe fn c_str<'a>(
    pointer: *const c_char,
    name: &'static str,
) -> Result<&'a CStr, EngineError> {
    let pointer =
        NonNull::new(pointer.cast_mut()).ok_or(EngineError::Null(name))?;
    // SAFETY: non-null; NUL-terminated and unchanged during `'a`, as the
    // caller guarantees.
    Ok(unsafe { CStr::from_ptr(pointer.as_ptr()) })
}

/// The buffers of a call that may work in place. Equal pointers give one
/// buffer of `len` bytes; partially overlapping ones are refused before any
/// reference exists, since a `&[u8]` and a `&mut [u8]` over the same bytes
/// are undefined behavior.
///
/// # Safety
///
/// `input` is null with `len` zero or points to `len` readable bytes,
/// writable too when it equals `output`. `output` is null with `capacity`
/// zero or points to `capacity` writable bytes. Nothing else accesses them
/// during `'a`.
pub(crate) unsafe fn in_out<'a>(
    input: *const u8,
    len: usize,
    output: *mut u8,
    capacity: usize,
) -> Result<InOut<'a>, EngineError> {
    if len > 0 && input == output.cast_const() {
        if capacity < len {
            return Err(EngineError::TooSmall);
        }
        let output = checked(output, "output")?;
        fits_a_slice(len, "input")?;
        // SAFETY: non-null, at most isize::MAX bytes; `len` readable and
        // writable bytes that nothing else accesses, as the caller
        // guarantees.
        let output = unsafe { slice::from_raw_parts_mut(output.as_ptr(), len) };
        return Ok(InOut::InPlace(output));
    }
    let overlap = len > 0
        && capacity > 0
        && input.addr() < output.addr().saturating_add(capacity)
        && output.addr() < input.addr().saturating_add(len);
    if overlap {
        return Err(EngineError::Overlap);
    }
    // SAFETY: `len` readable bytes that nothing changes, as the caller
    // guarantees; they do not overlap `output`.
    let input_bytes = unsafe { self::input(input, len, "input") }?;
    // SAFETY: `capacity` writable bytes, as the caller guarantees; they do
    // not overlap `input`.
    let output = unsafe { output_buffer(output, capacity, "output") }?;
    Ok(InOut::Separate {
        input: input_bytes,
        output,
    })
}

/// Refuses a length that no slice can cover: a slice spans at most
/// `isize::MAX` bytes, and a host on a 32-bit target can allocate more.
const fn fits_a_slice(
    len: usize,
    name: &'static str,
) -> Result<(), EngineError> {
    if len > isize::MAX.unsigned_abs() {
        Err(EngineError::TooLarge(name))
    } else {
        Ok(())
    }
}

/// A C input buffer as a slice.
///
/// # Safety
///
/// `data` is null with `len` zero or points to `len` readable bytes that
/// nothing changes during `'a`.
unsafe fn input<'a>(
    data: *const u8,
    len: usize,
    name: &'static str,
) -> Result<&'a [u8], EngineError> {
    if len == 0 {
        return Ok(&[]);
    }
    let data = checked(data.cast_mut(), name)?;
    fits_a_slice(len, name)?;
    // SAFETY: non-null, at most isize::MAX bytes, readable and unchanged
    // during `'a`, as the caller guarantees.
    Ok(unsafe { slice::from_raw_parts(data.as_ptr(), len) })
}

/// A C output buffer as a slice of possibly uninitialized bytes.
///
/// # Safety
///
/// `data` is null with `capacity` zero or points to `capacity` writable
/// bytes that nothing else accesses during `'a`.
unsafe fn output_buffer<'a>(
    data: *mut u8,
    capacity: usize,
    name: &'static str,
) -> Result<&'a mut [MaybeUninit<u8>], EngineError> {
    if capacity == 0 {
        return Ok(&mut []);
    }
    let data = checked(data, name)?;
    fits_a_slice(capacity, name)?;
    // SAFETY: non-null, at most isize::MAX bytes, writable and unaliased
    // during `'a`, as the caller guarantees.
    Ok(unsafe {
        slice::from_raw_parts_mut(
            data.cast::<MaybeUninit<u8>>().as_ptr(),
            capacity,
        )
    })
}

#[cfg(test)]
mod tests {
    use std::ptr;

    use super::*;

    #[test]
    fn null_is_refused_with_the_name_of_the_argument() {
        // SAFETY: the null check fails before the pointer is used.
        let result = unsafe { shared(ptr::null::<u64>(), "engine") };

        assert!(matches!(result, Err(EngineError::Null("engine"))));
    }

    #[test]
    fn misaligned_output_is_refused_before_it_is_written() {
        let mut storage = [0_u64; 2];
        let misaligned = storage.as_mut_ptr().wrapping_byte_add(1);

        // SAFETY: the alignment check fails before the pointer is used.
        let result = unsafe { output(misaligned, "matched") };

        assert!(matches!(result, Err(EngineError::Misaligned("matched"))));
    }

    #[test]
    fn input_longer_than_a_slice_is_refused_as_too_large() {
        let byte = 0_u8;

        // SAFETY: the length check fails before a slice is created, so no
        // byte past `byte` is read.
        let result = unsafe { input(&raw const byte, usize::MAX, "input") };

        assert!(matches!(result, Err(EngineError::TooLarge("input"))));
    }

    #[test]
    fn in_place_buffer_longer_than_a_slice_is_refused() {
        let mut byte = 0_u8;
        let buffer = &raw mut byte;

        // SAFETY: the length check fails before a slice is created, so no
        // byte past `byte` is touched.
        let result = unsafe {
            in_out(buffer.cast_const(), usize::MAX, buffer, usize::MAX)
        };

        assert!(matches!(result, Err(EngineError::TooLarge("input"))));
    }
}
