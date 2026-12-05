# LOSMG — patches para LineageOS 24.0 (sapphire)
LOSMG_PATCHES_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

YELLOW='\033[1;33m'
GREEN='\033[0;32m'
RED='\033[0;31m'
RESET='\033[0m'

error_exit() {
    echo -e "${RED}[LOSMG][ERRO] $*${RESET}" >&2
    exit 1
}

print_header() {
    local msg="$1" char="${2:--}" color="${3:-$GREEN}"
    echo -e "${color}[LOSMG] ${msg} ${char}${char}${char}${RESET}"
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
    losmg_apply_media_controller_leak "$top"
    echo -e "${GREEN}[LOSMG] concluído${RESET}"
)

losmg_apply_all
