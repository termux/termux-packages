TERMUX_SUBPKG_DESCRIPTION="Tkinter support for Python 3"
TERMUX_SUBPKG_DEPENDS="python"
TERMUX_SUBPKG_INCLUDE="
bin/idle*
lib/python3.*/idlelib
lib/python3.*/tkinter
lib/python3.*/turtle.py
lib/python3.*/turtledemo
lib/python3.*/lib-dynload/_tkinter.*.so
"
TERMUX_SUBPKG_BREAKS="python (<< 3.11.1-3)"
TERMUX_SUBPKG_REPLACES="python (<< 3.11.1-3)"
