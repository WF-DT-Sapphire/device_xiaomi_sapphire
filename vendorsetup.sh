# LOSMG — patches para LineageOS 23.2 (árvore nova /serverhive/angelpro09devv1/LOSMG)
# Destino sugerido: device/xiaomi/sapphire/vendorsetup.sh
# As funções abaixo operam a partir da raiz do tree (gettop).

LOSMG_PATCHES_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

YELLOW='\033[1;33m'
GREEN='\033[0;32m'
RED='\033[0;31m'
RESET='\033[0m'

# As funções enviadas chamam error_exit / print_header.
# error_exit usa `exit 1`; por isso todo o conjunto roda dentro de um subshell
# em losmg_apply_all, para não fechar o shell interativo de quem der source.
error_exit() {
    echo -e "${RED}[LOSMG][ERRO] $*${RESET}" >&2
    exit 1
}

print_header() {
    local msg="$1" char="${2:--}" color="${3:-$GREEN}"
    echo -e "${color}[LOSMG] ${msg} ${char}${char}${char}${RESET}"
}


losmg_apply_signature_spoofing() {
    local top="$1"
    local p="$LOSMG_PATCHES_DIR/patches/frameworks/base/0001-signature-spoofing.patch"
    local repo="$top/frameworks/base"

    [ -f "$p" ] || error_exit "patch signature spoofing não encontrado: $p"
    [ -d "$repo" ] || error_exit "repo ausente: $repo"

    if git -C "$repo" apply --reverse --check "$p" 2>/dev/null; then
        :
    elif git -C "$repo" apply --check "$p" 2>/dev/null; then
        git -C "$repo" apply "$p" || error_exit "falha ao aplicar patch signature spoofing"
    else
        error_exit "conflito no patch signature spoofing"
    fi
}

losmg_apply_ime_navbar() {
    local top="$1"
    local p="$LOSMG_PATCHES_DIR/patches/frameworks/base/0002-ime-navbar.patch"
    local repo="$top/frameworks/base"

    [ -f "$p" ] || error_exit "patch IME navbar não encontrado: $p"
    [ -d "$repo" ] || error_exit "repo ausente: $repo"

    if git -C "$repo" apply --reverse --check "$p" 2>/dev/null; then
        :
    elif git -C "$repo" apply --check "$p" 2>/dev/null; then
        git -C "$repo" apply "$p" || error_exit "falha ao aplicar patch IME navbar"
    else
        error_exit "conflito no patch IME navbar"
    fi
}

losmg_apply_microg_suffix() {
    local top="$1"
    local p="$LOSMG_PATCHES_DIR/patches/vendor_lineage/0001-microg-suffix.patch"
    local repo="$top/vendor/lineage"

    [ -f "$p" ] || error_exit "patch sufixo MicroG não encontrado: $p"
    [ -d "$repo" ] || error_exit "repo ausente: $repo"

    if git -C "$repo" apply --reverse --check "$p" 2>/dev/null; then
        :
    elif git -C "$repo" apply --check "$p" 2>/dev/null; then
        git -C "$repo" apply "$p" || error_exit "falha ao aplicar patch sufixo MicroG"
    else
        error_exit "conflito no patch sufixo MicroG"
    fi
}

losmg_apply_safetynet() {
    local top="$1"
    local p="$LOSMG_PATCHES_DIR/patches/system_core/0001-Pass-SafetyNet.patch"
    local repo="$top/system/core"

    [ -f "$p" ] || error_exit "patch SafetyNet não encontrado: $p"
    [ -d "$repo" ] || error_exit "repo ausente: $repo"

    if git -C "$repo" apply --reverse --check "$p" 2>/dev/null; then
        :
    elif git -C "$repo" apply --check "$p" 2>/dev/null; then
        git -C "$repo" apply "$p" || error_exit "falha ao aplicar SafetyNet"
        :
    else
        error_exit "SafetyNet: conflito no system/core (branch diferente de lineage-23.2?)"
    fi
}

losmg_apply_launcher3_recents() {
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
            :
        elif git -C "$repo" apply --check "$p" 2>/dev/null; then
            git -C "$repo" apply "$p" || error_exit "falha ao aplicar Launcher3/$name"
            :
        elif git -C "$repo" ls-files --others --exclude-standard | grep -q 'RecentsLockUtils.java' \
             && grep -q 'LOCK_TOGGLE' "$repo/quickstep/src/com/android/quickstep/TaskOverlayFactory.java" 2>/dev/null; then
            :
        else
            error_exit "Launcher3/$name: conflito no packages/apps/Launcher3"
        fi
    done
}


losmg_apply_audio_service_voice_call_sync() {
    local top="$1"
    local p="$LOSMG_PATCHES_DIR/patches/frameworks/base/0011-audioservice-sync-voice-call-index.patch"
    local repo="$top/frameworks/base"

    [ -f "$p" ] || error_exit "patch AudioService voice call index não encontrado: $p"
    [ -d "$repo" ] || error_exit "repo ausente: $repo"

    if git -C "$repo" apply --reverse --check "$p" 2>/dev/null; then
        :
    elif git -C "$repo" apply --check "$p" 2>/dev/null; then
        git -C "$repo" apply "$p" || error_exit "falha ao aplicar patch AudioService voice call index"
    else
        error_exit "conflito no patch AudioService voice call index"
    fi
}

losmg_setup_sepolicy_vndr() {
    local top="$1"
    local f="$top/device/qcom/sepolicy_vndr/SEPolicy.mk"
    if [ ! -f "$f" ]; then
        mkdir -p "$(dirname "$f")"
        printf 'include hardware/qcom-caf/common/os_pickup_sepolicy_vndr.mk\n' > "$f"
        :
    else
        :
    fi
}

losmg_apply_disable_animated_actions() {
    local top="$1"
    local p="$LOSMG_PATCHES_DIR/patches/frameworks/base/0003-systemui-disable-animated-actions.patch"
    local repo="$top/frameworks/base"
    [ -f "$p" ] || error_exit "patch animated actions ausente: $p"
    if git -C "$repo" apply --reverse --check "$p" 2>/dev/null; then
        :
    elif git -C "$repo" apply --check "$p" 2>/dev/null; then
        git -C "$repo" apply "$p" || error_exit "falha ao desativar animated actions"
        :
    else
        error_exit "conflito no patch de animated actions"
    fi
}

losmg_apply_media_controller_leak() {
    local top="$1"
    local p="$LOSMG_PATCHES_DIR/patches/frameworks/base/0005-systemui-media-controller-leak.patch"
    local repo="$top/frameworks/base"
    [ -f "$p" ] || error_exit "patch media controller leak ausente: $p"
    if git -C "$repo" apply --reverse --check "$p" 2>/dev/null; then
        :
    elif git -C "$repo" apply --check "$p" 2>/dev/null; then
        git -C "$repo" apply "$p" || error_exit "falha ao aplicar media controller leak"
        :
    else
        error_exit "conflito no patch de media controller leak"
    fi
}

losmg_apply_block_power_menu_on_keyguard() {
    local top="$1"
    local p="$LOSMG_PATCHES_DIR/patches/frameworks/base/0007-systemui-block-power-menu-on-keyguard.patch"
    local repo="$top/frameworks/base"
    [ -f "$p" ] || error_exit "patch block power menu ausente: $p"
    if git -C "$repo" apply --reverse --check "$p" 2>/dev/null; then
        :
    elif git -C "$repo" apply --check "$p" 2>/dev/null; then
        git -C "$repo" apply "$p" || error_exit "falha ao bloquear power menu na keyguard"
        :
    else
        error_exit "conflito no patch de block power menu on keyguard"
    fi
}

losmg_apply_hide_keyguard_status_bar() {
    local top="$1"
    local p="$LOSMG_PATCHES_DIR/patches/frameworks/base/0009-systemui-hide-keyguard-status-bar.patch"
    local repo="$top/frameworks/base"
    [ -f "$p" ] || error_exit "patch hide keyguard status bar ausente: $p"
    if git -C "$repo" apply --reverse --check "$p" 2>/dev/null; then
        :
    elif git -C "$repo" apply --check "$p" 2>/dev/null; then
        git -C "$repo" apply "$p" || error_exit "falha ao ocultar status bar da keyguard"
        :
    else
        error_exit "conflito no patch de hide keyguard status bar"
    fi
}

losmg_apply_all() (
    local top
    top="$(gettop 2>/dev/null)"; top="${top:-$PWD}"
    cd "$top" || exit 1

:

    losmg_apply_signature_spoofing "$top"
    losmg_apply_microg_suffix "$top"
    losmg_apply_ime_navbar "$top"
    losmg_apply_safetynet "$top"
    losmg_apply_disable_animated_actions "$top"
    losmg_apply_media_controller_leak "$top"
    losmg_apply_block_power_menu_on_keyguard "$top"
    losmg_apply_hide_keyguard_status_bar "$top"
    losmg_apply_audio_service_voice_call_sync "$top"
    losmg_setup_sepolicy_vndr "$top"
    losmg_apply_launcher3_recents "$top"

:
)

# Para aplicar automaticamente no `source build/envsetup.sh`, descomente:
losmg_apply_all
