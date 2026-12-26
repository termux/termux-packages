TERMUX_SUBPKG_INCLUDE="lib/jvm/java-25-openjdk/lib/src.zip"
TERMUX_SUBPKG_DESCRIPTION="Source files for openjdk-25"
TERMUX_SUBPKG_PLATFORM_INDEPENDENT=true
# src.zip contains generated arch-specific sources (e.g. PlatformProps.java,
# UnixConstants.java, X11 wrappers) and omits jdk.internal.vm.ci / graal on arm.
TERMUX_SUBPKG_SKIP_PLATFORM_INDEPENDENT_CHECK=true
TERMUX_SUBPKG_DEPEND_ON_PARENT=false
