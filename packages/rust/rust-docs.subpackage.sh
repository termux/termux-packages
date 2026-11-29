TERMUX_SUBPKG_DESCRIPTION="Rust documentation"
TERMUX_SUBPKG_DEPEND_ON_PARENT=false
# The docs are packed for every target the build is made for, and target names differ between architectures.
TERMUX_SUBPKG_PLATFORM_INDEPENDENT=false
TERMUX_SUBPKG_INCLUDE="
share/doc/rust/html
"
