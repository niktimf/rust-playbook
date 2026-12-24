#[derive(Clone, Debug, Eq, PartialEq)]
pub struct RawLabel(String);

impl std::str::FromStr for RawLabel {
    type Err = !;

    fn from_str(value: &str) -> Result<Self, Self::Err> {
        let label = value.to_owned();
        Ok(Self(label))
    }
}
