#------------------------------------------------------------------------------------------------#
# Adiciona sufixo -MicroG
#------------------------------------------------------------------------------------------------#
patch_version_mk()
{
    local version_mk="vendor/lineage/config/version.mk"
    local marker="# LOSMG: MicroG suffix"

    [ -f "$version_mk" ] || error_exit "version.mk not found: $version_mk"

    # Idempotente: já tem o bloco?
    grep -qF "$marker" "$version_mk" && {
        print_header "MicroG suffix already present, skipping" "#" "$YELLOW"
        return 0
    }

    # Se LINEAGE_VERSION_SUFFIX existe, insere depois dela; senão, append no final
    if grep -q '^LINEAGE_VERSION_SUFFIX :=' "$version_mk"; then
        awk -v marker="$marker" '
            /^LINEAGE_VERSION_SUFFIX :=/ && !done {
                print
                print ""
                print marker
                print "# Add MICROG to suffix if WITH_GMS is true"
                print "ifeq ($(WITH_GMS),true)"
                print "    LINEAGE_VERSION_SUFFIX := $(LINEAGE_VERSION_SUFFIX)-MicroG"
                print "endif"
                print ""
                print "# Add custom build tag/feature to suffix if BUILD_TAG is defined"
                print "ifneq ($(BUILD_TAG),)"
                print "    LINEAGE_VERSION_SUFFIX := $(LINEAGE_VERSION_SUFFIX)-$(BUILD_TAG)"
                print "endif"
                done=1
                next
            }
            { print }
        ' "$version_mk" > "${version_mk}.tmp" \
            && mv -f "${version_mk}.tmp" "$version_mk"
    else
        cat >> "$version_mk" <<'EOF'

# LOSMG: MicroG suffix
# Add MICROG to suffix if WITH_GMS is true
ifeq ($(WITH_GMS),true)
    LINEAGE_VERSION_SUFFIX := $(LINEAGE_VERSION_SUFFIX)-MicroG
endif

# Add custom build tag/feature to suffix if BUILD_TAG is defined
ifneq ($(BUILD_TAG),)
    LINEAGE_VERSION_SUFFIX := $(LINEAGE_VERSION_SUFFIX)-$(BUILD_TAG)
endif
EOF
    fi

    # Validação
    grep -qF "$marker" "$version_mk" \
        || error_exit "MicroG suffix patch failed (marker not found after patch)"

    # Sanidade: a linha que define o sufixo deve existir agora
    grep -q 'LINEAGE_VERSION_SUFFIX' "$version_mk" \
        || error_exit "MicroG suffix patch failed (LINEAGE_VERSION_SUFFIX missing)"

    print_header "MicroG suffix patch applied" "#" "$GREEN"
}
