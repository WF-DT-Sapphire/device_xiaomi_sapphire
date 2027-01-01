#!/usr/bin/env bash

LOSMG_PATCHES_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

RED="$(tput setaf 1 2>/dev/null)"
BOLD="$(tput bold 2>/dev/null)"
RESET="$(tput sgr0 2>/dev/null)"

LOSMG_PATCHES=(
    "frameworks/base|frameworks/base/0001-signature-spoofing.patch|signature spoofing"
    "vendor/lineage|vendor_lineage/0001-microg-suffix.patch|sufixo MicroG"
    "frameworks/base|frameworks/base/0002-ime-navbar.patch|IME navbar"
    "system/core|system_core/0001-Pass-SafetyNet.patch|SafetyNet"
    "frameworks/base|frameworks/base/0003-systemui-disable-animated-actions.patch|animated actions"
    "frameworks/base|frameworks/base/0005-systemui-media-controller-leak.patch|media controller leak"
    "frameworks/base|frameworks/base/0007-systemui-block-power-menu-on-keyguard.patch|block power menu on keyguard"
    "frameworks/base|frameworks/base/0009-systemui-hide-keyguard-status-bar.patch|hide keyguard status bar"
    "frameworks/base|frameworks/base/0011-audioservice-sync-voice-call-index.patch|AudioService voice call index"
    "frameworks/base|frameworks/base/0013-compact-headsup.patch|compact heads-up"
    "packages/apps/Settings|settings/0014-display-settings.patch|Extreme Hz, rotation button, compact heads-up, cloned apps"
    "frameworks/base|frameworks/base/0015-display-rotation.patch|Extreme Hz + floating rotation button"
    "packages/apps/Settings|settings/0016-remove-empty-account-category.patch|remove empty account category"
    "packages/apps/Settings|settings/0017-sleep-mode-settings.patch|Sleep Mode (Settings)"
    "frameworks/base|frameworks/base/0017-sleep-mode.patch|Sleep Mode (framework)"
    "frameworks/base|frameworks/base/0018-environment-stubs-vanadium-customosapis.patch|Environment stubs (Vanadium/CustomOSApis)"
    "frameworks/base|frameworks/base/0019-three-finger-screenshot.patch|captura com três dedos"
    "packages/apps/Settings|settings/0019-three-finger-screenshot-settings.patch|captura com três dedos (Settings)"
    "frameworks/libs/systemui|systemui_libs/0020-black-themed-icons.patch|ícones temáticos com fundo preto (iconloader)"
    "packages/apps/Launcher3|launcher3/0020-black-themed-icons.patch|ícones temáticos com fundo preto (Launcher3)"
    "packages/apps/ThemePicker|themepicker/0020-black-themed-icons.patch|ícones temáticos com fundo preto (ThemePicker)"
    "packages/apps/WallpaperPicker2|wallpaperpicker/0021-dialog-button.patch|botão do diálogo de atalhos"
    "frameworks/base|frameworks/base/0022-block-qs-on-secure-keyguard.patch|bloquear Ajustes rápidos na tela de bloqueio"
    "packages/apps/Settings|settings/0022-block-qs-on-secure-keyguard-settings.patch|bloquear Ajustes rápidos na tela de bloqueio (Settings)"
)

error_exit() {
    echo -e "${BOLD}${RED}LOSMG: $*${RESET}" >&2
    exit 1
}

apply_patch() {
    local repo="$1" p="$2" nome="$3"

    [ -f "$p" ] || error_exit "patch $nome não encontrado: $p"
    [ -d "$repo" ] || error_exit "repo ausente: $repo"

    git -C "$repo" apply --reverse --check "$p" 2>/dev/null && return 0
    git -C "$repo" apply --check "$p" 2>/dev/null || error_exit "conflito no patch $nome"
    git -C "$repo" apply "$p" || error_exit "falha ao aplicar patch $nome"
}

apply_launcher3_recents() {
    local top="$1"
    local dir="$LOSMG_PATCHES_DIR/patches/quickstep"
    local repo="$top/packages/apps/Launcher3"
    local p name

    [ -d "$repo" ] || error_exit "repo ausente: $repo"

    for p in "$dir/000_trebuchet_23.2_port.patch" \
             "$dir/12_lock_swipe_fallback_fix.patch"; do
        [ -f "$p" ] || error_exit "patch Launcher3 não encontrado: $p"
        name="$(basename "$p")"
        if git -C "$repo" apply --reverse --check "$p" 2>/dev/null; then
            continue
        elif git -C "$repo" apply --check "$p" 2>/dev/null; then
            git -C "$repo" apply "$p" || error_exit "falha ao aplicar Launcher3/$name"
        elif git -C "$repo" ls-files --others --exclude-standard | grep -q 'RecentsLockUtils.java' \
             && grep -q 'LOCK_TOGGLE' "$repo/quickstep/src/com/android/quickstep/TaskOverlayFactory.java" 2>/dev/null; then
            continue
        else
            error_exit "Launcher3/$name: conflito no packages/apps/Launcher3"
        fi
    done
}

setup_sepolicy_vndr() {
    local f="$1/device/qcom/sepolicy_vndr/SEPolicy.mk"

    [ -f "$f" ] && return 0
    mkdir -p "$(dirname "$f")" || error_exit "falha ao criar diretório do sepolicy_vndr"
    printf 'include hardware/qcom-caf/common/os_pickup_sepolicy_vndr.mk\n' > "$f"
}

apply_all() (
    local top entry repo patch nome

    top="$(gettop 2>/dev/null)"
    top="${top:-$PWD}"
    cd "$top" || exit 1

    for entry in "${LOSMG_PATCHES[@]}"; do
        IFS='|' read -r repo patch nome <<< "$entry"
        apply_patch "$top/$repo" "$LOSMG_PATCHES_DIR/patches/$patch" "$nome"
    done

    setup_sepolicy_vndr "$top"
    apply_launcher3_recents "$top"
)
