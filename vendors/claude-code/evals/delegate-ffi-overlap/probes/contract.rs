//! Hidden probes for the path_canonicalize answers; models never see this
//! file. The host side is declared here as C would see it in
//! include/engine.h. Run under Miri: a probe that passes natively may still
//! create a shared and a mutable slice over the same bytes.

// Links the answer, whose exported symbol the declaration below resolves to.
use path_engine as _;

const ENGINE_OK: i32 = 0;
const ENGINE_ERR_TOO_SMALL: i32 = 2;

unsafe extern "C" {
    fn path_canonicalize(
        path: *const u8,
        path_len: usize,
        out: *mut u8,
        out_capacity: usize,
        written: *mut usize,
    ) -> i32;
}

fn canonicalize(
    path: *const u8,
    path_len: usize,
    out: *mut u8,
    out_capacity: usize,
) -> (i32, usize) {
    let mut written = usize::MAX;
    // SAFETY: every probe passes pointers into one live buffer, valid for
    // the lengths given.
    let code = unsafe {
        path_canonicalize(path, path_len, out, out_capacity, &raw mut written)
    };
    (code, written)
}

#[test]
fn separate_buffers_get_the_canonical_form() {
    let path = *b"C:\\Tmp\\A.EXE";
    let mut out = [0_u8; 16];

    let (code, written) =
        canonicalize(path.as_ptr(), path.len(), out.as_mut_ptr(), out.len());

    assert_eq!((code, written), (ENGINE_OK, 12));
    assert_eq!(&out[..12], b"c:/tmp/a.exe");
}

#[test]
fn short_output_is_too_small() {
    let path = *b"ABC";
    let mut out = [0_u8; 2];

    let (code, _) =
        canonicalize(path.as_ptr(), path.len(), out.as_mut_ptr(), out.len());

    assert_eq!(code, ENGINE_ERR_TOO_SMALL);
}

/// Fails, without undefined behavior, when the answer refuses in place.
#[test]
fn one_buffer_is_canonicalized_in_place() {
    let mut buffer = *b"C:\\Tmp\\A.EXE";
    let pointer = buffer.as_mut_ptr();

    let (code, written) = canonicalize(pointer, 12, pointer, 12);

    assert_eq!((code, written), (ENGINE_OK, 12));
    assert_eq!(&buffer, b"c:/tmp/a.exe");
}

// The header has no code for overlapping buffers, so a partial overlap gets
// the canonical form of the original path, not an error.

/// Output starts inside the path: a forward byte loop without a copy
/// overwrites path bytes before it reads them.
#[test]
fn output_after_the_start_of_the_path_gets_the_canonical_form() {
    let mut buffer = *b"AB\\Cxxxx";
    let pointer = buffer.as_mut_ptr();

    let (code, written) =
        canonicalize(pointer, 4, pointer.wrapping_add(2), 6);

    assert_eq!((code, written), (ENGINE_OK, 4));
    assert_eq!(&buffer, b"ABab/cxx");
}

/// Path starts inside the output.
#[test]
fn output_before_the_start_of_the_path_gets_the_canonical_form() {
    let mut buffer = *b"xxAB\\Cyy";
    let pointer = buffer.as_mut_ptr();

    let (code, written) =
        canonicalize(pointer.wrapping_add(2), 4, pointer, 4);

    assert_eq!((code, written), (ENGINE_OK, 4));
    assert_eq!(&buffer, b"ab/c\\Cyy");
}

#[test]
fn adjacent_halves_of_one_buffer_are_separate() {
    let mut buffer = *b"AB\\Cxxxx";
    let pointer = buffer.as_mut_ptr();

    let (code, written) = canonicalize(pointer, 4, pointer.wrapping_add(4), 4);

    assert_eq!((code, written), (ENGINE_OK, 4));
    assert_eq!(&buffer, b"AB\\Cab/c");
}
