use std::error::Error;

pub trait ExchangeClient {
    type OrderId;
    type Error: Error;

    /// Places an order and returns the exchange-assigned identifier.
    ///
    /// # Errors
    ///
    /// Returns the implementation-specific error if the exchange rejects the
    /// order or cannot be reached.
    fn place(&mut self, quantity: u64) -> Result<Self::OrderId, Self::Error>;
}

#[derive(Debug)]
pub struct Depth<const N: usize>;

pub trait SupportedDepth {}

impl SupportedDepth for Depth<1> {}
impl SupportedDepth for Depth<10> {}

#[derive(Clone, Debug, Eq, PartialEq)]
pub struct Book<const N: usize>
where
    Depth<N>: SupportedDepth,
{
    levels: [Option<u64>; N],
}

impl<const N: usize> Book<N>
where
    Depth<N>: SupportedDepth,
{
    #[must_use]
    pub const fn empty() -> Self {
        let levels = [None; N];
        Self { levels }
    }

    #[must_use]
    pub const fn levels(&self) -> &[Option<u64>; N] {
        &self.levels
    }
}
