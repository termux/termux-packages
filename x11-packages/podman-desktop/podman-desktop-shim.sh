#!@TERMUX_PREFIX@/bin/sh

# docker-compose is installed as a CLI plugin, outside the default PATH
export PATH="$PATH:@TERMUX_PREFIX@/libexec/docker/cli-plugins"

GDK_BACKEND="${GDK_BACKEND:-x11}" \
exec "@TERMUX_PREFIX@/bin/electron43" "@TERMUX_PREFIX@/opt/podman-desktop/resources/app.asar" "$@"
