TERMUX_PKG_HOMEPAGE=https://gitlab.com/mdds/mdds
TERMUX_PKG_DESCRIPTION="A collection of multi-dimensional data structures and indexing algorithms"
TERMUX_PKG_LICENSE="MIT"
TERMUX_PKG_MAINTAINER="@termux"
TERMUX_PKG_VERSION="4.1.0"
TERMUX_PKG_SRCURL="https://gitlab.com/api/v4/projects/mdds%2Fmdds/packages/generic/source/${TERMUX_PKG_VERSION}/mdds-${TERMUX_PKG_VERSION}.tar.xz"
TERMUX_PKG_SHA256=698de9e64816422f6b5da1467c2487ab05c652de5e4b73000efca3b439dc5f0f
TERMUX_PKG_AUTO_UPDATE=true
TERMUX_PKG_PLATFORM_INDEPENDENT=true
# mdds 4.1.0 added AC_CHECK_DECL([malloc_usable_size]) in C mode. The
# undeclared-builtin detection conftest fails when cross-compiling
# because CPPFLAGS carries host -I/usr/include and -pedantic-errors,
# so configure aborts with "cannot make ... report undeclared
# builtins". Preset both cache variables; this also disables the
# flat_segment_tree perf benchmark, which is not needed in Termux.
TERMUX_PKG_EXTRA_CONFIGURE_ARGS="
ac_cv_c_undeclared_builtin_options=-fno-builtin
ac_cv_have_decl_malloc_usable_size=no
"
