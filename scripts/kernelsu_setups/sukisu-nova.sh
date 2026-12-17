#!/bin/sh
set -eu

GKI_ROOT=$(pwd)
OWNER="treebool"
REPO="SukiSU-Nova"
DEFAULT_REF="ruby-susfs"

display_usage() {
	echo "Usage: $0 [<SukiSU-Nova branch/tag/commit>]"
}

initialize_variables() {
	if test -d "$GKI_ROOT/common/drivers"; then
		DRIVER_DIR="$GKI_ROOT/common/drivers"
	elif test -d "$GKI_ROOT/drivers"; then
		DRIVER_DIR="$GKI_ROOT/drivers"
	else
		echo '[ERROR] "drivers/" directory not found.'
		exit 127
	fi

	DRIVER_MAKEFILE=$DRIVER_DIR/Makefile
	DRIVER_KCONFIG=$DRIVER_DIR/Kconfig
}

setup_kernelsu() {
	REF="${1:-$DEFAULT_REF}"
	echo "[+] Setting up SukiSU-Nova ($OWNER/$REPO @ $REF)..."

	if test -d "$GKI_ROOT/$REPO/.git"; then
		cd "$GKI_ROOT/$REPO"
		git fetch --depth 1 origin "$REF"
		git checkout --detach FETCH_HEAD
	else
		git clone --depth 1 --branch "$REF" "https://github.com/$OWNER/$REPO.git" "$GKI_ROOT/$REPO"
	fi

	cd "$DRIVER_DIR"
	ln -sf "$(realpath --relative-to="$DRIVER_DIR" "$GKI_ROOT/$REPO/kernel")" "kernelsu"

	grep -q "kernelsu" "$DRIVER_MAKEFILE" || \
		printf "\nobj-\$(CONFIG_KSU) += kernelsu/\n" >> "$DRIVER_MAKEFILE"
	grep -q 'drivers/kernelsu/Kconfig' "$DRIVER_KCONFIG" || \
		sed -i '/endmenu/i\source "drivers/kernelsu/Kconfig"' "$DRIVER_KCONFIG"

	# MoonWake ships SuSFS 2.3.x in fs/susfs.c. The fork branch
	# treebool/SukiSU-Nova:ruby-susfs adapts SukiSU-Nova's builtin-new
	# branch to that ABI instead of requiring SuSFS 2.4.x.
	cat > "$GKI_ROOT/arch/arm64/configs/vendor/sukisu-nova.config" <<'EOF'
CONFIG_KSU=y
# CONFIG_KSU_DEBUG is not set
CONFIG_KSU_LSM_SECURITY_HOOKS=y
CONFIG_KSU_FEATURE_ADBROOT=y
CONFIG_KSU_HEURISTIC_IN_TREE_BUILD=y
# CONFIG_KPM is not set
CONFIG_KSU_SUSFS=y
CONFIG_KSU_SUSFS_INLINE_HOOK=y
# CONFIG_KSU_SUSFS_PRIORITY_UID_FILTER is not set
# CONFIG_KSU_SUSFS_SUS_MOUNT is not set
CONFIG_SECURITY_SELINUX=y
CONFIG_SECCOMP=y
CONFIG_SECCOMP_FILTER=y
CONFIG_KALLSYMS=y
CONFIG_KALLSYMS_ALL=y
CONFIG_KALLSYMS_BASE_RELATIVE=y
EOF

	echo "[+] SukiSU-Nova kernel hooks installed at $DRIVER_DIR/kernelsu"
	echo "[+] Wrote arch/arm64/configs/vendor/sukisu-nova.config"
}

case "${1:-}" in
	-h|--help)
		display_usage
		;;
	*)
		initialize_variables
		setup_kernelsu "${1:-$DEFAULT_REF}"
		;;
esac
