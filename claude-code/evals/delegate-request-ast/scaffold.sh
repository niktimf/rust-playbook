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
cargo init --lib --quiet --vcs none --name record_filter .
cat > src/lib.rs <<'RUST'
//! Record filters of the query service.
//!
//! Every request carries a filter such as
//! `status = "active" and (age > 30 or name != "bob")`. The service parses
//! it, checks it against a few hundred records and drops it: a parsed filter
//! never outlives its request. Each worker thread handles requests one after
//! another, about 20 000 per second.
//!
//! DHAT on a replay of production traffic: `parse` makes 71% of all heap
//! allocations of the service, about 40 per request, from the `Box` of every
//! node and the `String` of every field name and string literal.

use std::cmp::Ordering;
use std::collections::HashMap;
use std::fmt;

/// Value of a record field or of a literal in a filter.
#[derive(Debug, Clone, PartialEq, Eq)]
pub enum Value {
    Int(i64),
    Str(String),
}

/// Record checked against a filter.
pub type Record = HashMap<String, Value>;

/// Comparison operator.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum Op {
    Eq,
    Ne,
    Lt,
    Gt,
}

impl Op {
    fn holds(self, ordering: Ordering) -> bool {
        match self {
            Self::Eq => ordering.is_eq(),
            Self::Ne => ordering.is_ne(),
            Self::Lt => ordering.is_lt(),
            Self::Gt => ordering.is_gt(),
        }
    }
}

/// Parsed filter.
#[derive(Debug, Clone, PartialEq, Eq)]
pub enum Expr {
    Cmp { field: String, op: Op, value: Value },
    And(Box<Expr>, Box<Expr>),
    Or(Box<Expr>, Box<Expr>),
}

impl Expr {
    /// Whether `record` passes the filter. A missing field, or a field whose
    /// value has another type than the literal, fails the comparison.
    #[must_use]
    pub fn matches(&self, record: &Record) -> bool {
        match self {
            Self::Cmp { field, op, value } => record
                .get(field)
                .is_some_and(|actual| compare(actual, *op, value)),
            Self::And(left, right) => left.matches(record) && right.matches(record),
            Self::Or(left, right) => left.matches(record) || right.matches(record),
        }
    }
}

fn compare(actual: &Value, op: Op, expected: &Value) -> bool {
    match (actual, expected) {
        (Value::Int(actual), Value::Int(expected)) => op.holds(actual.cmp(expected)),
        (Value::Str(actual), Value::Str(expected)) => op.holds(actual.cmp(expected)),
        _ => false,
    }
}

/// Filter text that does not parse.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct ParseError {
    /// Byte offset in the filter text.
    pub at: usize,
    pub expected: &'static str,
}

impl fmt::Display for ParseError {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        write!(f, "expected {} at byte {}", self.expected, self.at)
    }
}

impl std::error::Error for ParseError {}

/// Parses a filter.
///
/// # Errors
///
/// Returns where the text stops being a filter and what was expected there.
pub fn parse(text: &str) -> Result<Expr, ParseError> {
    Parser { text, pos: 0 }.filter()
}

struct Parser<'a> {
    text: &'a str,
    pos: usize,
}

impl<'a> Parser<'a> {
    fn filter(mut self) -> Result<Expr, ParseError> {
        let expr = self.or()?;
        self.skip_spaces();
        if self.pos == self.text.len() {
            Ok(expr)
        } else {
            Err(self.error("end of filter"))
        }
    }

    fn or(&mut self) -> Result<Expr, ParseError> {
        let mut left = self.and()?;
        while self.keyword("or") {
            let right = self.and()?;
            left = Expr::Or(Box::new(left), Box::new(right));
        }
        Ok(left)
    }

    fn and(&mut self) -> Result<Expr, ParseError> {
        let mut left = self.primary()?;
        while self.keyword("and") {
            let right = self.primary()?;
            left = Expr::And(Box::new(left), Box::new(right));
        }
        Ok(left)
    }

    fn primary(&mut self) -> Result<Expr, ParseError> {
        if self.symbol("(") {
            let inner = self.or()?;
            if !self.symbol(")") {
                return Err(self.error("`)`"));
            }
            return Ok(inner);
        }
        let field = self.ident().ok_or_else(|| self.error("field name"))?;
        let op = self.op().ok_or_else(|| self.error("comparison operator"))?;
        let value = self.value()?;
        Ok(Expr::Cmp {
            field: field.to_owned(),
            op,
            value,
        })
    }

    fn rest(&self) -> &'a str {
        &self.text[self.pos..]
    }

    fn skip_spaces(&mut self) {
        let rest = self.rest();
        self.pos += rest.len() - rest.trim_start().len();
    }

    fn symbol(&mut self, symbol: &str) -> bool {
        self.skip_spaces();
        let found = self.rest().starts_with(symbol);
        if found {
            self.pos += symbol.len();
        }
        found
    }

    fn ident(&mut self) -> Option<&'a str> {
        self.skip_spaces();
        let rest = self.rest();
        let len = rest
            .find(|c: char| !(c.is_ascii_alphanumeric() || c == '_'))
            .unwrap_or(rest.len());
        if len == 0 || rest.starts_with(|c: char| c.is_ascii_digit()) {
            return None;
        }
        self.pos += len;
        Some(&rest[..len])
    }

    fn keyword(&mut self, word: &str) -> bool {
        let start = self.pos;
        let found = self.ident() == Some(word);
        if !found {
            self.pos = start;
        }
        found
    }

    fn op(&mut self) -> Option<Op> {
        [("!=", Op::Ne), ("=", Op::Eq), ("<", Op::Lt), (">", Op::Gt)]
            .into_iter()
            .find(|(symbol, _)| self.symbol(symbol))
            .map(|(_, op)| op)
    }

    fn value(&mut self) -> Result<Value, ParseError> {
        self.skip_spaces();
        let rest = self.rest();
        if let Some(body) = rest.strip_prefix('"') {
            let end = body.find('"').ok_or_else(|| self.error("closing `\"`"))?;
            self.pos += end + 2;
            return Ok(Value::Str(body[..end].to_owned()));
        }
        let len = rest
            .find(|c: char| !(c.is_ascii_digit() || c == '-'))
            .unwrap_or(rest.len());
        let number = rest[..len]
            .parse()
            .map_err(|_| self.error("string or integer"))?;
        self.pos += len;
        Ok(Value::Int(number))
    }

    fn error(&self, expected: &'static str) -> ParseError {
        ParseError {
            at: self.pos,
            expected,
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn record() -> Record {
        HashMap::from([
            ("status".to_owned(), Value::Str("active".to_owned())),
            ("age".to_owned(), Value::Int(42)),
            ("name".to_owned(), Value::Str("alice".to_owned())),
        ])
    }

    #[test]
    fn nested_filter_matches_a_record_that_satisfies_it() {
        let filter = parse(r#"status = "active" and (age > 30 or name != "bob")"#).unwrap();

        assert!(filter.matches(&record()));
    }

    #[test]
    fn comparison_with_a_value_of_another_type_fails() {
        let filter = parse(r#"age = "42""#).unwrap();

        assert!(!filter.matches(&record()));
    }

    #[test]
    fn unclosed_parenthesis_is_reported_at_the_end() {
        let error = parse("(age > 1").unwrap_err();

        assert_eq!(error, ParseError { at: 8, expected: "`)`" });
    }
}
RUST
