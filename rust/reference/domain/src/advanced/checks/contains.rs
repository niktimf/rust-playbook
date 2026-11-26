use std::marker::PhantomData;

use super::hlist::HCons;

/// The list contains `C`; `Index` says where, and the compiler infers it.
pub trait Contains<C, Index> {}

/// Index of an element at the head of the list.
#[derive(Debug)]
pub struct Here;

/// Index of an element in the tail of the list.
#[derive(Debug)]
pub struct There<Index>(PhantomData<Index>);

impl<C, Tail> Contains<C, Here> for HCons<C, Tail> {}

impl<C, Head, Tail, Index> Contains<C, There<Index>> for HCons<Head, Tail> where
    Tail: Contains<C, Index>
{
}
