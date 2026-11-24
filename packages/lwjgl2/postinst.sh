#!@TERMUX_PREFIX@/bin/sh

cat << EOF
NOTE: If you have installed this package for Prism Launcher, make sure you replaced the LWJGL metadata in your instance with the one this package serves.

Install the following package:

pkg install prismlauncher-lwjgl-metadata

Then, look for the metadata in "@TERMUX_PREFIX@/share/PrismLauncher/metadata/2.9.3" and put it to your instance data.
EOF
