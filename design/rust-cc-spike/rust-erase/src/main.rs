//! awp-rust-erase, spike prototype (design/rust-cc.md §4.3 *A `DeepModel` for fields*, 7B1).
//!
//!     awp-rust-erase deep-model <file.rs> <Type>...
//!
//! Prints, for each named struct or enum of the file (searched at the top level and in inline
//! `mod`s), the generated `DeepModel` impl the gate compares byte for byte. The rules:
//! - `impl<P1: DeepModel, …> DeepModel for T<P1, …>`: the type's own generics, each type
//!   parameter bounded by `::creusot_std::model::DeepModel` and by nothing else (no `where`,
//!   no default); lifetimes and const parameters as declared, without bounds;
//! - one `type DeepModelTy` and one `#[::creusot_std::macros::logic] fn deep_model(self)`,
//!   with no `requires`, `ensures` or `variant`;
//! - a struct: `Int` for no field, `M1` for one, `(M1, (M2, …))` right-nested pairs, `Mi`
//!   being `<Fi as DeepModel>::DeepModelTy`, in declaration order;
//! - an enum: `(Int, R)`, the `Int` the variant's index in declaration order and `R` the
//!   right-nested pairs of one `Option<…>` per variant with fields (`Some` of its fields'
//!   model for the active variant, `None` for the others); `Int` alone when no variant has a
//!   field;
//! - refused: an enum with an explicit discriminant and a derived `PartialOrd` or `Ord`
//!   (`rust-context:bounded-impl <path:line> explicit-discriminant`); a field whose type is a
//!   projection through a type parameter (`T::A`, `<T as Tr>::A`), which the "bounded by
//!   `DeepModel` and by nothing else" rule cannot name (`… projection`, 9N1: fails closed);
//!   a union; a type not found.
//! Exit 0 when every type was printed; 3 on a refusal (the refusal line on stderr); 2 on a
//! usage or parse error.
//!
//!     awp-rust-erase deref-ghost <file.rs>
//!
//! Prints the first line (its attributes included) of each method where the form E9
//! `#[::creusot_std::macros::check(ghost)]` may stand (the person's decision of 2026-12-31): a
//! `fn deref` in an `impl … Deref for …`, or a `fn deref_mut` in an `impl … DerefMut for …`,
//! the trait named by a path whose last segment is `Deref`/`DerefMut`; at any depth of inline
//! `mod`s. Nothing else is printed.
//!
//! Not in this prototype: `compare`, `forms` (PR 4). The text uses `quote`'s token spacing for
//! the field types (`Vec < String >`), so the comparison is on this tool's own output.

use quote::ToTokens;
use std::fmt::Write as _;
use syn::{Fields, GenericParam, Generics, Item};

const DM: &str = "::creusot_std::model::DeepModel";
const INT: &str = "::creusot_std::logic::Int";
const OPT: &str = "::core::option::Option";

fn nest(xs: &[String]) -> String {
    match xs.len() {
        0 => unreachable!(),
        1 => xs[0].clone(),
        _ => format!("({}, {})", xs[0], nest(&xs[1..])),
    }
}

fn tokens<T: ToTokens>(t: &T) -> String {
    t.to_token_stream().to_string()
}

/// `impl<…>` text and the type's `<…>` arguments.
fn generics(g: &Generics) -> (String, String) {
    if g.params.is_empty() {
        return (String::new(), String::new());
    }
    let mut imp = Vec::new();
    let mut args = Vec::new();
    for p in &g.params {
        match p {
            GenericParam::Type(t) => {
                imp.push(format!("{}: {}", t.ident, DM));
                args.push(t.ident.to_string());
            }
            GenericParam::Lifetime(l) => {
                imp.push(tokens(&l.lifetime));
                args.push(tokens(&l.lifetime));
            }
            GenericParam::Const(c) => {
                imp.push(format!("const {}: {}", c.ident, tokens(&c.ty)));
                args.push(c.ident.to_string());
            }
        }
    }
    (format!("<{}>", imp.join(", ")), format!("<{}>", args.join(", ")))
}

fn model_ty(ty: &syn::Type) -> String {
    format!("<{} as {}>::DeepModelTy", tokens(ty), DM)
}

/// A projection through one of the type's parameters: `T::A` or `<T as Tr>::A`, at any depth.
fn projection(ty: &syn::Type, params: &[String]) -> bool {
    struct V<'a> {
        params: &'a [String],
        hit: bool,
    }
    impl<'ast, 'a> syn::visit::Visit<'ast> for V<'a> {
        fn visit_type_path(&mut self, t: &'ast syn::TypePath) {
            if t.qself.is_some() {
                self.hit = true;
            }
            let segs = &t.path.segments;
            if segs.len() > 1 && self.params.iter().any(|p| segs[0].ident == p) {
                self.hit = true;
            }
            syn::visit::visit_type_path(self, t);
        }
    }
    let mut v = V { params, hit: false };
    syn::visit::Visit::visit_type(&mut v, ty);
    v.hit
}

fn type_params(g: &Generics) -> Vec<String> {
    g.type_params().map(|t| t.ident.to_string()).collect()
}

fn refuse_projection<'a>(
    file: &str,
    g: &Generics,
    fields: impl Iterator<Item = &'a syn::Field>,
) -> Result<(), String> {
    let ps = type_params(g);
    for f in fields {
        if projection(&f.ty, &ps) {
            return Err(format!(
                "rust-context:bounded-impl {file}:{} projection",
                syn::spanned::Spanned::span(&f.ty).start().line
            ));
        }
    }
    Ok(())
}

fn field_list(f: &Fields) -> Vec<&syn::Field> {
    f.iter().collect()
}

fn derives(attrs: &[syn::Attribute]) -> Vec<String> {
    let mut out = Vec::new();
    for a in attrs {
        if a.path().is_ident("derive") {
            let _ = a.parse_nested_meta(|m| {
                if let Some(last) = m.path.segments.last() {
                    out.push(last.ident.to_string());
                }
                Ok(())
            });
        }
    }
    out
}

struct Found<'a> {
    item: &'a Item,
}

fn find<'a>(items: &'a [Item], name: &str) -> Option<Found<'a>> {
    for it in items {
        match it {
            Item::Struct(s) if s.ident == name => return Some(Found { item: it }),
            Item::Enum(e) if e.ident == name => return Some(Found { item: it }),
            Item::Union(u) if u.ident == name => return Some(Found { item: it }),
            Item::Mod(m) => {
                if let Some((_, inner)) = &m.content {
                    if let Some(f) = find(inner, name) {
                        return Some(f);
                    }
                }
            }
            _ => {}
        }
    }
    None
}

fn render(head: &str, ty: &str, body: &str) -> String {
    let mut s = String::new();
    writeln!(s, "{head} {{").unwrap();
    writeln!(s, "    type DeepModelTy = {ty};").unwrap();
    writeln!(s).unwrap();
    writeln!(s, "    #[::creusot_std::macros::logic]").unwrap();
    // a `#[logic]` body is Pearlite already; Creusot recognises the `pearlite!` macro by its
    // bare name only, so a full-path `::creusot_std::macros::pearlite!` is refused (s1c, first
    // run on win, 2026-12-31)
    writeln!(s, "    fn deep_model(self) -> Self::DeepModelTy {{").unwrap();
    for l in body.lines() {
        writeln!(s, "        {l}").unwrap();
    }
    writeln!(s, "    }}").unwrap();
    writeln!(s, "}}").unwrap();
    s
}

/// The pattern of a variant (or a struct, with `path` = `Self`) binding its fields f0, f1, …
fn pattern(path: &str, fields: &Fields) -> (String, Vec<String>) {
    let n = fields.len();
    let names: Vec<String> = (0..n).map(|i| format!("f{i}")).collect();
    let pat = match fields {
        Fields::Unit => path.to_string(),
        Fields::Unnamed(_) => format!("{path}({})", names.join(", ")),
        Fields::Named(f) => {
            let parts: Vec<String> = f
                .named
                .iter()
                .zip(&names)
                .map(|(fd, b)| format!("{}: {b}", fd.ident.as_ref().unwrap()))
                .collect();
            format!("{path} {{ {} }}", parts.join(", "))
        }
    };
    (pat, names)
}

fn deep_model(file: &str, src: &syn::File, name: &str) -> Result<String, String> {
    let f = find(&src.items, name).ok_or_else(|| format!("not-found {file} {name}"))?;
    match f.item {
        Item::Union(u) => Err(format!(
            "rust-context:bounded-impl {file}:{} union",
            u.union_token.span.start().line
        )),
        Item::Struct(s) => {
            refuse_projection(file, &s.generics, s.fields.iter())?;
            let (imp, args) = generics(&s.generics);
            let head = format!("impl{imp} {DM} for {}{args}", s.ident);
            let fs = field_list(&s.fields);
            if fs.is_empty() {
                return Ok(render(&head, INT, "0"));
            }
            let tys: Vec<String> = fs.iter().map(|f| model_ty(&f.ty)).collect();
            let (pat, names) = pattern("Self", &s.fields);
            let vals: Vec<String> = names.iter().map(|b| format!("{b}.deep_model()")).collect();
            let body = format!("match self {{\n    {pat} => {},\n}}", nest(&vals));
            Ok(render(&head, &nest(&tys), &body))
        }
        Item::Enum(e) => {
            let ds = derives(&e.attrs);
            let ordered = ds.iter().any(|d| d == "PartialOrd" || d == "Ord");
            if let Some(v) = e.variants.iter().find(|v| v.discriminant.is_some()) {
                if ordered {
                    return Err(format!(
                        "rust-context:bounded-impl {file}:{} explicit-discriminant",
                        v.ident.span().start().line
                    ));
                }
            }
            refuse_projection(file, &e.generics, e.variants.iter().flat_map(|v| v.fields.iter()))?;
            let (imp, args) = generics(&e.generics);
            let head = format!("impl{imp} {DM} for {}{args}", e.ident);
            let with: Vec<usize> =
                (0..e.variants.len()).filter(|&i| !e.variants[i].fields.is_empty()).collect();
            let mut arms = Vec::new();
            for (i, v) in e.variants.iter().enumerate() {
                let (pat, names) = pattern(&format!("Self::{}", v.ident), &v.fields);
                let val = if with.is_empty() {
                    format!("{i}")
                } else {
                    let opts: Vec<String> = with
                        .iter()
                        .map(|&w| {
                            if w == i {
                                let vals: Vec<String> =
                                    names.iter().map(|b| format!("{b}.deep_model()")).collect();
                                format!("{OPT}::Some({})", nest(&vals))
                            } else {
                                format!("{OPT}::None")
                            }
                        })
                        .collect();
                    format!("({i}, {})", nest(&opts))
                };
                arms.push(format!("    {pat} => {val},"));
            }
            let ty = if with.is_empty() {
                INT.to_string()
            } else {
                let opts: Vec<String> = with
                    .iter()
                    .map(|&w| {
                        let tys: Vec<String> =
                            e.variants[w].fields.iter().map(|f| model_ty(&f.ty)).collect();
                        format!("{OPT}<{}>", nest(&tys))
                    })
                    .collect();
                format!("({INT}, {})", nest(&opts))
            };
            let body = format!("match self {{\n{}\n}}", arms.join("\n"));
            Ok(render(&head, &ty, &body))
        }
        _ => unreachable!(),
    }
}

fn deref_lines(items: &[Item], out: &mut Vec<usize>) {
    for it in items {
        match it {
            Item::Impl(i) => {
                let Some((_, path, _)) = &i.trait_ else { continue };
                let Some(last) = path.segments.last() else { continue };
                let want = match last.ident.to_string().as_str() {
                    "Deref" => "deref",
                    "DerefMut" => "deref_mut",
                    _ => continue,
                };
                for ii in &i.items {
                    if let syn::ImplItem::Fn(f) = ii {
                        if f.sig.ident == want {
                            out.push(syn::spanned::Spanned::span(f).start().line);
                        }
                    }
                }
            }
            Item::Mod(m) => {
                if let Some((_, inner)) = &m.content {
                    deref_lines(inner, out);
                }
            }
            _ => {}
        }
    }
}

fn main() {
    let a: Vec<String> = std::env::args().collect();
    // `deref-ghost <file>`: where E9 may stand
    if a.len() == 3 && a[1] == "deref-ghost" {
        let text = std::fs::read_to_string(&a[2]).unwrap_or_else(|e| {
            eprintln!("awp-rust-erase: {}: {e}", a[2]);
            std::process::exit(2)
        });
        let src = syn::parse_file(&text).unwrap_or_else(|e| {
            eprintln!("awp-rust-erase: {}: parse: {e}", a[2]);
            std::process::exit(2)
        });
        let mut out = Vec::new();
        deref_lines(&src.items, &mut out);
        for l in out {
            println!("{l}");
        }
        return;
    }
    // `parse <file>...`: S8's "every file of the package parses with syn 2.0.119"
    if a.len() >= 3 && a[1] == "parse" {
        let mut bad = 0;
        for f in &a[2..] {
            let r = std::fs::read_to_string(f)
                .map_err(|e| e.to_string())
                .and_then(|t| syn::parse_file(&t).map(|_| ()).map_err(|e| e.to_string()));
            if let Err(e) = r {
                println!("parse-error {f}: {e}");
                bad += 1;
            }
        }
        println!("parsed {} files, {} errors", a.len() - 2, bad);
        std::process::exit(if bad == 0 { 0 } else { 3 });
    }
    if a.len() < 4 || a[1] != "deep-model" {
        eprintln!("usage: awp-rust-erase deep-model <file.rs> <Type>...");
        std::process::exit(2);
    }
    let file = &a[2];
    let text = std::fs::read_to_string(file).unwrap_or_else(|e| {
        eprintln!("awp-rust-erase: {file}: {e}");
        std::process::exit(2)
    });
    let src = syn::parse_file(&text).unwrap_or_else(|e| {
        eprintln!("awp-rust-erase: {file}: parse: {e}");
        std::process::exit(2)
    });
    let mut rc = 0;
    let mut first = true;
    for name in &a[3..] {
        match deep_model(file, &src, name) {
            Ok(t) => {
                if !first {
                    println!();
                }
                first = false;
                print!("{t}");
            }
            Err(r) => {
                eprintln!("{r}");
                rc = 3;
            }
        }
    }
    std::process::exit(rc);
}
