use std::path::{Path, PathBuf};

use rust_playbook_reference_domain::value_types::ConfigPath;

#[test]
fn config_path_keeps_the_path_it_was_built_from() {
    let source = "/etc/credits.toml";
    let sut = ConfigPath::from(PathBuf::from(source));

    let path = sut.as_path();

    assert_eq!(path, Path::new(source));
}
