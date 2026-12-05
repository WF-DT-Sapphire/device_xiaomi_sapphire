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

for _losmg_fn in 001_signature_spoofing.sh 002_version_mk.sh 003_ime_navbar.sh; do
    _losmg_src="$LOSMG_PATCHES_DIR/patches/functions/$_losmg_fn"
    [ -f "$_losmg_src" ] \
        || echo -e "${RED}[LOSMG] faltando patches/functions/$_losmg_fn${RESET}" >&2
    # shellcheck source=/dev/null
    source "$_losmg_src" 2>/dev/null \
        || echo -e "${RED}[LOSMG] falha ao carregar $_losmg_fn${RESET}" >&2
done
unset _losmg_fn _losmg_src

losmg_apply_safetynet() {
    local top="$1"
    local p="$LOSMG_PATCHES_DIR/patches/system_core/0001-Pass-SafetyNet.patch"
    local repo="$top/system/core"

    [ -f "$p" ] || error_exit "patch SafetyNet não encontrado: $p"
    [ -d "$repo" ] || error_exit "repo ausente: $repo"

    if git -C "$repo" apply --reverse --check "$p" 2>/dev/null; then
        print_header "SafetyNet (lineageos4microg) já aplicado, skipping" "#" "$YELLOW"
    elif git -C "$repo" apply --check "$p" 2>/dev/null; then
        git -C "$repo" apply "$p" || error_exit "falha ao aplicar SafetyNet"
        print_header "SafetyNet (lineageos4microg) aplicado" "#" "$GREEN"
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
            print_header "Launcher3/$name já aplicado, skipping" "#" "$YELLOW"
        elif git -C "$repo" apply --check "$p" 2>/dev/null; then
            git -C "$repo" apply "$p" || error_exit "falha ao aplicar Launcher3/$name"
            print_header "Launcher3/$name aplicado" "#" "$GREEN"
        elif git -C "$repo" ls-files --others --exclude-standard | grep -q 'RecentsLockUtils.java' \
             && grep -q 'LOCK_TOGGLE' "$repo/quickstep/src/com/android/quickstep/TaskOverlayFactory.java" 2>/dev/null; then
            print_header "Launcher3/$name já aplicado (working tree), skipping" "#" "$YELLOW"
        else
            error_exit "Launcher3/$name: conflito no packages/apps/Launcher3"
        fi
    done
}

losmg_setup_sepolicy_vndr() {
    local top="$1"
    local f="$top/device/qcom/sepolicy_vndr/SEPolicy.mk"
    if [ ! -f "$f" ]; then
        mkdir -p "$(dirname "$f")"
        printf 'include hardware/qcom-caf/common/os_pickup_sepolicy_vndr.mk\n' > "$f"
        print_header "sepolicy_vndr SEPolicy.mk criado" "#" "$GREEN"
    else
        print_header "sepolicy_vndr SEPolicy.mk já existe, skipping" "#" "$YELLOW"
    fi
}

losmg_apply_titanium() {
    local top="$1"
    local d="$top/device/xiaomi/sapphire/prebuilt/titanium"
    local mk="$top/device/xiaomi/sapphire/device.mk"

    [ -x "$d/download.sh" ] || error_exit "download.sh do Titanium ausente"
    bash "$d/download.sh" || error_exit "falha ao baixar Titanium.apk"

    # O Android.bp le o APK de packages/apps/Titanium, mas o download salva
    # em device/xiaomi/sapphire/prebuilt/titanium. Copia sempre (idempotente)
    # para sobreviver a um repo sync que recria a pasta do app.
    local app="$top/packages/apps/Titanium"
    mkdir -p "$app"
    if [ -f "$app/Titanium.apk" ] && cmp -s "$d/Titanium.apk" "$app/Titanium.apk"; then
        print_header "Titanium.apk ja copiado, skipping" "#" "$YELLOW"
    else
        cp -f "$d/Titanium.apk" "$app/Titanium.apk" || error_exit "falha ao copiar Titanium.apk"
        print_header "Titanium.apk copiado para packages/apps" "#" "$GREEN"
    fi

    if grep -qxF 'PRODUCT_PACKAGES += Titanium' "$mk"; then
        print_header "Titanium ja registrado no device.mk, skipping" "#" "$YELLOW"
    else
        printf '\nPRODUCT_PACKAGES += Titanium\n' >> "$mk"
        print_header "Titanium registrado no device.mk" "#" "$GREEN"
    fi
}

losmg_apply_gramophone() {
    local top="$1"
    local d="$top/device/xiaomi/sapphire/prebuilt/gramophone"
    local mk="$top/device/xiaomi/sapphire/device.mk"

    [ -x "$d/download.sh" ] || error_exit "download.sh do Gramophone ausente"
    bash "$d/download.sh" || error_exit "falha ao baixar Gramophone.apk"

    # O Android.bp le o APK de packages/apps/Gramophone, mas o download salva
    # em device/xiaomi/sapphire/prebuilt/gramophone. Copia sempre (idempotente)
    # para sobreviver a um repo sync que recria a pasta do app.
    local app="$top/packages/apps/Gramophone"
    mkdir -p "$app"
    if [ -f "$app/Gramophone.apk" ] && cmp -s "$d/Gramophone.apk" "$app/Gramophone.apk"; then
        print_header "Gramophone.apk ja copiado, skipping" "#" "$YELLOW"
    else
        cp -f "$d/Gramophone.apk" "$app/Gramophone.apk" || error_exit "falha ao copiar Gramophone.apk"
        print_header "Gramophone.apk copiado para packages/apps" "#" "$GREEN"
    fi

    if grep -qxF 'PRODUCT_PACKAGES += Gramophone' "$mk"; then
        print_header "Gramophone ja registrado no device.mk, skipping" "#" "$YELLOW"
    else
        printf '\nPRODUCT_PACKAGES += Gramophone\n' >> "$mk"
        print_header "Gramophone registrado no device.mk" "#" "$GREEN"
    fi
}

losmg_apply_disable_animated_actions() {
    local top="$1"
    local p="$LOSMG_PATCHES_DIR/patches/frameworks/base/0003-systemui-disable-animated-actions.patch"
    local repo="$top/frameworks/base"
    [ -f "$p" ] || error_exit "patch animated actions ausente: $p"
    if git -C "$repo" apply --reverse --check "$p" 2>/dev/null; then
        print_header "Animated actions ja desativados, skipping" "#" "$YELLOW"
    elif git -C "$repo" apply --check "$p" 2>/dev/null; then
        git -C "$repo" apply "$p" || error_exit "falha ao desativar animated actions"
        print_header "Animated actions desativados" "#" "$GREEN"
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
        print_header "Media controller leak ja corrigido, skipping" "#" "$YELLOW"
    elif git -C "$repo" apply --check "$p" 2>/dev/null; then
        git -C "$repo" apply "$p" || error_exit "falha ao aplicar media controller leak"
        print_header "Media controller leak corrigido" "#" "$GREEN"
    else
        error_exit "conflito no patch de media controller leak"
    fi
}

losmg_apply_all() (
    local top
    top="$(gettop 2>/dev/null)"; top="${top:-$PWD}"
    cd "$top" || exit 1

    echo -e "${GREEN}[LOSMG] aplicando patches em $top${RESET}"

    patch_signature_spoofing
    patch_version_mk
    patch_ime_navbar
    losmg_apply_safetynet "$top"
    losmg_apply_disable_animated_actions "$top"
    losmg_apply_media_controller_leak "$top"
    losmg_apply_titanium "$top"
    losmg_apply_gramophone "$top"
    losmg_setup_sepolicy_vndr "$top"
    losmg_apply_launcher3_recents "$top"

    echo -e "${GREEN}[LOSMG] concluído${RESET}"
)

# Para aplicar automaticamente no `source build/envsetup.sh`, descomente:
losmg_apply_all
