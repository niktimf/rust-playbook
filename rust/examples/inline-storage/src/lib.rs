#[derive(Clone, Debug, PartialEq, Eq)]
pub struct Label(String);

impl Label {
    pub fn new(value: &str) -> Self {
        let text = value.to_owned();
        Self(text)
    }

    pub fn as_str(&self) -> &str {
        &self.0
    }
}
