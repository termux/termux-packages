#!@TERMUX_PREFIX@/bin/sh

GDK_BACKEND="${GDK_BACKEND:-x11}" \
ELECTRON_IS_DEV=0 \
exec "@TERMUX_PREFIX@/bin/electron43" "@TERMUX_PREFIX@/opt/pgadmin4/resources/app.asar" "$@"
