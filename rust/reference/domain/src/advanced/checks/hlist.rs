#[derive(Debug)]
pub struct HNil;

#[derive(Debug)]
pub struct HCons<Head, Tail> {
    pub head: Head,
    pub tail: Tail,
}

pub trait HListLength {
    const LENGTH: usize;
}

impl HListLength for HNil {
    const LENGTH: usize = 0;
}

impl<Head, Tail: HListLength> HListLength for HCons<Head, Tail> {
    const LENGTH: usize = 1 + Tail::LENGTH;
}
