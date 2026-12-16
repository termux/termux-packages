#!@TERMUX_PREFIX@/bin/sh

# Electron calls plain "xdg-open"; Termux ships it as "xdg-utils-xdg-open".
PATH="@TERMUX_PREFIX@/opt/opencode-desktop/bin:$PATH" \
GDK_BACKEND="${GDK_BACKEND:-x11}" \
ELECTRON_IS_DEV=0 \
exec "@TERMUX_PREFIX@/bin/electron43" "@TERMUX_PREFIX@/opt/opencode-desktop/resources/app.asar" "$@"
