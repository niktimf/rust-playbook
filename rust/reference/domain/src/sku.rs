use std::fmt::{self, Display, Formatter};

#[derive(Clone, Debug, Eq, Ord, PartialEq, PartialOrd)]
pub struct Sku(String);

impl From<&str> for Sku {
    fn from(value: &str) -> Self {
        let code = value.to_owned();
        Self(code)
    }
}

impl Display for Sku {
    fn fmt(&self, formatter: &mut Formatter<'_>) -> fmt::Result {
        formatter.write_str(&self.0)
    }
}
