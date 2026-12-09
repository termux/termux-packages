TERMUX_SUBPKG_DESCRIPTION="Update or create index file from all installed info files in directory"
TERMUX_SUBPKG_PLATFORM_INDEPENDENT=false
TERMUX_SUBPKG_DEPEND_ON_PARENT=false
TERMUX_SUBPKG_BREAKS="texinfo (<< 7.3-1)"
TERMUX_SUBPKG_REPLACES="texinfo (<< 7.3-1)"
TERMUX_SUBPKG_INCLUDE="
bin/install-info
bin/update-info-dir
share/man/man1/install-info.1.gz
share/man/man8/update-info-dir.8.gz
share/libalpm/hooks/texinfo-update-info-dir.hook
"

termux_step_create_subpkg_debscripts() {
	local INFODIR=$TERMUX_PREFIX/share/info

	cat <<- EOF > ./triggers
	interest-noawait $INFODIR
	EOF

	cat <<- EOF > ./postinst
	#!$TERMUX_PREFIX/bin/sh
	if [ -d $INFODIR ]; then
	$TERMUX_PREFIX/bin/update-info-dir
	fi
	exit
	EOF
	if [[ "$TERMUX_PACKAGE_FORMAT" == "pacman" ]]; then
		echo "post_install" > postupg
	fi

	cat <<- EOF > ./prerm
	#!$TERMUX_PREFIX/bin/sh
	rm -rf $INFODIR/dir
	exit
	EOF
}
