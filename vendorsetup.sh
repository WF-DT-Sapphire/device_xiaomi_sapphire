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
        else
            error_exit "Launcher3/$name: conflito no packages/apps/Launcher3"
        fi
    done
}

losmg_apply_sepolicy_keys() {
    local top="$1"
    local p="$LOSMG_PATCHES_DIR/patches/system/sepolicy/0001-keys-conf-use-custom-bluetooth-cert.patch"
    local repo="$top/system/sepolicy"

    [ -f "$p" ] || error_exit "patch sepolicy não encontrado: $p"
    [ -d "$repo" ] || error_exit "repo ausente: $repo"

    if git -C "$repo" apply --reverse --check "$p" 2>/dev/null; then
        print_header "sepolicy/@BLUETOOTH já aplicado, skipping" "#" "$YELLOW"
    elif git -C "$repo" apply --check "$p" 2>/dev/null; then
        git -C "$repo" apply "$p" || error_exit "falha ao aplicar sepolicy/@BLUETOOTH"
        print_header "sepolicy/@BLUETOOTH aplicado" "#" "$GREEN"
    else
        error_exit "sepolicy/@BLUETOOTH: conflito no system/sepolicy"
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
    losmg_apply_sepolicy_keys "$top"
    losmg_apply_launcher3_recents "$top"

    echo -e "${GREEN}[LOSMG] concluído${RESET}"
)

# Para aplicar automaticamente no `source build/envsetup.sh`, descomente:
losmg_apply_all
