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

clonar_hals() {
    local org=https://github.com/WF-DT-Sapphire
    local repo branch path remote_atual

    while IFS='|' read -r repo branch path; do
        [[ -n $path ]] || continue

        if [[ -d "$path/.git" ]]; then
            remote_atual="$(git -C "$path" remote get-url origin 2>/dev/null)"
            [[ $remote_atual == *WF-DT-Sapphire* ]] || \
                echo "${BOLD}aviso: $path existe mas o remote é $remote_atual${RESET}"
            continue
        fi

        echo "${BOLD}-> ${path}${RESET} (${repo} @ ${branch})"
        git clone -q --depth 1 -b "$branch" "$org/$repo.git" "$path" || \
            error_exit "falha ao clonar $path"
    done <<'EOF'
android_hardware_qcom-caf_common        lineage-23.2            hardware/qcom-caf/common
vendor_qcom_opensource_agm              lineage-23.2-caf-sm6225 hardware/qcom-caf/sm6225/audio/agm
vendor_qcom_opensource_arpal-lx         lineage-23.2-caf-sm6225 hardware/qcom-caf/sm6225/audio/pal
hardware_qcom_audio                     lineage-22.0-caf-sm6225 hardware/qcom-caf/sm6225/audio/primary-hal
hardware_qcom_media                     lineage-23.2-caf-sm6225 hardware/qcom-caf/sm6225/media
hardware_qcom_display                   lineage-22.0-caf-sm6225 hardware/qcom-caf/sm6225/display
vendor_qcom_opensource_data-ipa-cfg-mgr lineage-23.2-caf-sm6225 hardware/qcom-caf/sm6225/data-ipa-cfg-mgr
vendor_qcom_opensource_dataipa          lineage-23.2-caf-sm6225 hardware/qcom-caf/sm6225/dataipa
device_qcom_sepolicy_vndr               lineage-23.2-caf-sm6225 device/qcom/sepolicy_vndr/sm6225
EOF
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

    clonar_hals

    for entry in "${LOSMG_PATCHES[@]}"; do
        IFS='|' read -r repo patch nome <<< "$entry"
        apply_patch "$top/$repo" "$LOSMG_PATCHES_DIR/patches/$patch" "$nome"
    done

    setup_sepolicy_vndr "$top"
    apply_launcher3_recents "$top"
); apply_all
