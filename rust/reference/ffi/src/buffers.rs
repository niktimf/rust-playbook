//! Buffers from C turned into slices. Each helper checks null, alignment and
//! whether a slice can cover the length before it creates the slice;
//! validity, aliasing and lifetime are the caller's contract in `# Safety`.

use std::mem::MaybeUninit;
use std::slice;

use crate::raw::checked;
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
    let bytes = unsafe { slice::from_raw_parts(data.as_ptr(), len) };
    Ok(bytes)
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
    let bytes = unsafe {
        slice::from_raw_parts_mut(
            data.cast::<MaybeUninit<u8>>().as_ptr(),
            capacity,
        )
    };
    Ok(bytes)
}

/// The buffers of a call that may work in place. Equal pointers give one
/// buffer of `len` bytes; partially overlapping ones are refused before any
/// reference to them exists, since a `&[u8]` and a `&mut [u8]` over the same
/// bytes are undefined behavior.
///
/// # Safety
///
/// `input` is null with `len` zero or points to `len` readable bytes.
/// `output` is null with `capacity` zero or points to `capacity` writable
/// bytes. The two may overlap. During `'a` nothing else changes `input` or
/// accesses `output`.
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
        // SAFETY: non-null, at most isize::MAX bytes; `len` readable bytes
        // that lie in `output`, since `capacity` is not less, so they are
        // writable and nothing else accesses them, as the caller guarantees.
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
    // SAFETY: `len` readable bytes that nothing else changes, as the caller
    // guarantees; they do not overlap `output`, as checked above.
    let input_bytes = unsafe { self::input(input, len, "input") }?;
    // SAFETY: `capacity` writable bytes that nothing else accesses, as the
    // caller guarantees; they do not overlap `input`, as checked above.
    let output = unsafe { output_buffer(output, capacity, "output") }?;
    Ok(InOut::Separate {
        input: input_bytes,
        output,
    })
}

#[cfg(test)]
mod tests {
    use std::ptr;

    use super::*;

    #[test]
    fn input_longer_than_a_slice_is_refused_as_too_large() {
        let byte = 0_u8;

        // SAFETY: the length check fails before a slice is created, so no
        // byte past `byte` is read; the output buffer is empty.
        let result =
            unsafe { in_out(&raw const byte, usize::MAX, ptr::null_mut(), 0) };

        assert!(matches!(result, Err(EngineError::TooLarge("input"))));
    }

    #[test]
    fn in_place_buffer_longer_than_a_slice_is_refused() {
        let mut byte = 0_u8;
        let buffer = &raw mut byte;
        let len = usize::MAX;

        // SAFETY: the length check fails before a slice is created, so no
        // byte past `byte` is touched.
        let result = unsafe { in_out(buffer.cast_const(), len, buffer, len) };

        assert!(matches!(result, Err(EngineError::TooLarge("input"))));
    }
}
