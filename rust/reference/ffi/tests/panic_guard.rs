//! Every Rust function with a C ABI runs its body in a wrapper from
//! `src/guard.rs`: a panic that reaches the C ABI aborts the host process.
//! The body must be one call of such a wrapper, and its arguments must not
//! compute anything, since they are evaluated before `catch_unwind`.

#![allow(
    clippy::unwrap_used,
    clippy::expect_used,
    reason = "a source that cannot be read or parsed fails the test"
)]

use std::fs;
use std::path::{Path, PathBuf};

use syn::visit::{self, Visit};
use syn::{
    Abi, Block, Expr, ImplItemFn, ItemFn, ItemMod, Signature, Stmt, TraitItemFn,
};
use syn_inline_mod::InlinerBuilder;

#[derive(Default)]
struct CAbiFunctions {
    /// The modules around the visited item, the outermost first.
    modules: Vec<String>,
    /// Paths such as `abi::exports::engine_new`.
    unguarded: Vec<String>,
}

impl CAbiFunctions {
    fn check(&mut self, signature: &Signature, body: &Block) {
        if signature.abi.as_ref().is_some_and(has_c_abi) && !is_guarded(body) {
            let name = signature.ident.to_string();
            let path = [self.modules.as_slice(), &[name]].concat();
            self.unguarded.push(path.join("::"));
        }
    }
}

impl<'ast> Visit<'ast> for CAbiFunctions {
    fn visit_impl_item_fn(&mut self, function: &'ast ImplItemFn) {
        self.check(&function.sig, &function.block);
        visit::visit_impl_item_fn(self, function);
    }

    fn visit_item_fn(&mut self, function: &'ast ItemFn) {
        self.check(&function.sig, &function.block);
        visit::visit_item_fn(self, function);
    }

    fn visit_item_mod(&mut self, module: &'ast ItemMod) {
        let test_only = module.attrs.iter().any(|attribute| {
            attribute.path().is_ident("cfg")
                && attribute
                    .parse_args::<syn::Ident>()
                    .is_ok_and(|condition| condition == "test")
        });
        if !test_only {
            self.modules.push(module.ident.to_string());
            visit::visit_item_mod(self, module);
            self.modules.pop();
        }
    }

    fn visit_trait_item_fn(&mut self, function: &'ast TraitItemFn) {
        if let Some(body) = &function.default {
            self.check(&function.sig, body);
        }
        visit::visit_trait_item_fn(self, function);
    }
}

/// The functions with a C ABI in `file` whose body is not one call of a
/// wrapper, each with the path of its module. Test modules are skipped: their
/// callbacks never reach C.
fn unguarded(file: &syn::File) -> Vec<String> {
    let mut functions = CAbiFunctions::default();
    functions.visit_file(file);
    functions.unguarded
}

/// Whether C or C++ can call a function of this ABI. Every ABI counts except
/// the listed ones, so an ABI that the compiler gains later is checked too;
/// `extern` alone means "C".
fn has_c_abi(abi: &Abi) -> bool {
    /// "Rust" is the ABI of ordinary functions. Only a naked function has
    /// "custom", and there is no Rust code in its body to wrap.
    const NOT_CHECKED: &[&str] = &["Rust", "custom"];

    abi.name
        .as_ref()
        .is_none_or(|name| !NOT_CHECKED.contains(&name.value().as_str()))
}

/// Closures bound with `let`, then one call of a function from `guard`,
/// alone or as the only expression of an `unsafe` block, with or without a
/// semicolon, whose arguments are paths (parameters, functions) or closures.
/// Binding a closure runs no code of it, so nothing can panic before the
/// wrapper.
fn is_guarded(body: &Block) -> bool {
    let Some((last, bindings)) = body.stmts.split_last() else {
        return false;
    };
    bindings.iter().all(binds_a_closure) && is_wrapper_call(last)
}

fn binds_a_closure(statement: &Stmt) -> bool {
    let Stmt::Local(local) = statement else {
        return false;
    };
    local.init.as_ref().is_some_and(|init| {
        init.diverge.is_none() && matches!(init.expr.as_ref(), Expr::Closure(_))
    })
}

fn is_wrapper_call(statement: &Stmt) -> bool {
    /// The module of the wrappers. A wrapper is recognized by its module,
    /// not by its name alone: another module may have a function of the
    /// same name.
    const GUARD: &str = "guard";

    let Stmt::Expr(expression, _) = statement else {
        return false;
    };
    #[expect(
        clippy::wildcard_enum_match_arm,
        reason = "syn::Expr is non_exhaustive: every other expression passes through"
    )]
    let expression = match expression {
        Expr::Unsafe(block) => match block.block.stmts.as_slice() {
            [Stmt::Expr(inner, _)] => inner,
            _ => return false,
        },
        other => other,
    };
    let Expr::Call(call) = expression else {
        return false;
    };
    let Expr::Path(function) = call.func.as_ref() else {
        return false;
    };
    let in_guard = function
        .path
        .segments
        .iter()
        .rev()
        .nth(1)
        .is_some_and(|module| module.ident == GUARD);
    let computes_nothing = call
        .args
        .iter()
        .all(|argument| matches!(argument, Expr::Path(_) | Expr::Closure(_)));
    in_guard && computes_nothing
}

/// The `.rs` files under `directory`, at any depth.
fn sources(directory: &Path) -> Vec<PathBuf> {
    fs::read_dir(directory)
        .unwrap()
        .map(|entry| entry.unwrap().path())
        .flat_map(|path| {
            if path.is_dir() {
                sources(&path)
            } else {
                let source = path
                    .extension()
                    .is_some_and(|extension| extension == "rs")
                    .then_some(path);
                Vec::from_iter(source)
            }
        })
        .collect()
}

fn parsed(source: &str) -> syn::File {
    syn::parse_file(source).expect("the source parses")
}

#[test]
#[cfg_attr(miri, ignore = "parsing every source under Miri takes minutes")]
fn every_function_with_a_c_abi_runs_inside_a_wrapper() {
    let src = Path::new(env!("CARGO_MANIFEST_DIR")).join("src");
    let mut read = Vec::new();

    let library = InlinerBuilder::new()
        .inline_with_callback(&src.join("lib.rs"), |path, _| {
            read.push(fs::canonicalize(path).unwrap());
        })
        .expect("src/lib.rs is readable and parses");

    assert!(!library.has_errors(), "{library:#?}");
    // A `mod` inside a macro is not inlined, and the inliner reports nothing:
    // without this check the functions of that file would go unseen.
    let unread: Vec<PathBuf> = sources(&src)
        .into_iter()
        .filter(|path| !read.contains(&fs::canonicalize(path).unwrap()))
        .collect();
    assert_eq!(
        unread,
        Vec::<PathBuf>::new(),
        "files that are not reached from src/lib.rs"
    );
    assert_eq!(unguarded(library.output()), Vec::<String>::new());
}

#[test]
fn one_wrapper_call_is_guarded() {
    let source = r#"
        #[unsafe(no_mangle)]
        pub unsafe extern "C" fn clear(engine: *mut Engine) -> c_int {
            guard::call(engine, |rules| Ok(()))
        }
        unsafe extern "C" fn visit_entry(context: *mut c_void, name: *const c_char) {
            guard::visit(context, name, Visit::record);
        }
    "#;

    assert_eq!(unguarded(&parsed(source)), Vec::<String>::new());
}

#[test]
fn unsafe_wrapper_call_after_closure_bindings_is_guarded() {
    let source = r#"
        pub unsafe extern "C" fn add(engine: *mut Engine, rule: *const c_char) -> c_int {
            let add = |rules: &mut Rules| rules.add(unsafe { c_str(rule) }?);
            // SAFETY: as the caller guarantees.
            unsafe { guard::call(engine, add) }
        }
        pub unsafe extern "C" fn free(engine: *mut Engine) -> c_int {
            unsafe { guard::free(engine) }
        }
    "#;

    assert_eq!(unguarded(&parsed(source)), Vec::<String>::new());
}

#[test]
fn unsafe_block_with_more_than_the_wrapper_call_is_unguarded() {
    let source = r#"
        unsafe extern "C" fn free(engine: *mut Engine) -> c_int {
            unsafe { prepare(engine); guard::free(engine) }
        }
    "#;

    assert_eq!(unguarded(&parsed(source)), ["free"]);
}

#[test]
fn function_named_like_a_wrapper_in_another_module_is_unguarded() {
    let source = r#"extern "C" fn parse(out: *mut Out) -> c_int { run(out) }"#;

    assert_eq!(unguarded(&parsed(source)), ["parse"]);
}

#[test]
fn argument_computed_before_the_wrapper_is_unguarded() {
    let source = r#"
        extern "C" fn find(id: u32) -> c_int {
            guard::call(lookup(id), |rules| Ok(()))
        }
    "#;

    assert_eq!(unguarded(&parsed(source)), ["find"]);
}

#[test]
fn statement_before_the_wrapper_is_unguarded() {
    let source = r#"
        extern "C" fn close(engine: *mut Engine) -> c_int {
            let engine = engine.cast::<Engine>();
            guard::free(engine)
        }
    "#;

    assert_eq!(unguarded(&parsed(source)), ["close"]);
}

#[test]
fn bare_extern_and_an_abi_this_test_does_not_know_are_checked() {
    let source = r#"
        extern fn bare() { work(); }
        extern "abi-of-the-future" fn unknown() { work(); }
    "#;

    assert_eq!(unguarded(&parsed(source)), ["bare", "unknown"]);
}

#[test]
fn rust_abi_and_custom_abi_are_not_checked() {
    let source = r#"
        extern "Rust" fn ordinary() { work(); }
        #[unsafe(naked)]
        unsafe extern "custom" fn naked() { naked_asm!("ret") }
    "#;

    assert_eq!(unguarded(&parsed(source)), Vec::<String>::new());
}

#[test]
fn function_in_an_impl_block_is_checked() {
    let source =
        r#"impl Bridge { extern "C" fn callback(&self) { self.record(); } }"#;

    assert_eq!(unguarded(&parsed(source)), ["callback"]);
}

#[test]
fn trait_method_is_checked_when_it_has_a_body() {
    let source = r#"
        trait Bridge {
            extern "C" fn declared(&self);
            extern "C" fn with_a_body(&self) { self.record(); }
        }
    "#;

    assert_eq!(unguarded(&parsed(source)), ["with_a_body"]);
}

#[test]
fn functions_of_one_name_are_told_apart_by_their_modules() {
    let source = r#"
        mod engine {
            mod handle { extern "C" fn free() { release(); } }
            extern "C" fn free() { release(); }
        }
        extern "C" fn free() { release(); }
    "#;

    assert_eq!(
        unguarded(&parsed(source)),
        ["engine::handle::free", "engine::free", "free"]
    );
}

#[test]
fn rust_function_and_imported_c_function_are_not_checked() {
    let source = r#"
        fn helper() { first(); second(); }
        unsafe extern "C" { fn imported(); }
    "#;

    assert_eq!(unguarded(&parsed(source)), Vec::<String>::new());
}

#[test]
fn callback_in_a_test_module_is_not_checked() {
    let source = r#"
        #[cfg(test)]
        mod tests { extern "C" fn record(level: i32) { push(level); } }
    "#;

    assert_eq!(unguarded(&parsed(source)), Vec::<String>::new());
}
