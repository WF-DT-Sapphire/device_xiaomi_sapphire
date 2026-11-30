patch_signature_spoofing() {
    local COMPUTER_ENGINE="frameworks/base/services/core/java/com/android/server/pm/ComputerEngine.java"

    [ -f "$COMPUTER_ENGINE" ] || error_exit "ComputerEngine.java not found: $COMPUTER_ENGINE"

    if ! grep -q 'if (!isDebuggable())' "$COMPUTER_ENGINE"; then
        print_header "Signature Spoofing already patched, skipping"
        return 0
    fi

    awk '
        /^[[:space:]]*if \(!isDebuggable\(\)\) \{/ { skip=1; depth=0 }
        skip {
            depth += gsub(/\{/, "{")
            depth -= gsub(/\}/, "}")
            if (depth <= 0) { skip=0; was_skipping=1 }
            next
        }
        was_skipping && /^[[:space:]]*$/ { was_skipping=0; next }
        { was_skipping=0; print }
    ' "$COMPUTER_ENGINE" > "${COMPUTER_ENGINE}.tmp" \
        && mv -f "${COMPUTER_ENGINE}.tmp" "$COMPUTER_ENGINE"

    if grep -q 'if (!isDebuggable())' "$COMPUTER_ENGINE"; then
        rm -f "${COMPUTER_ENGINE}.tmp"
        error_exit "Signature Spoofing patch failed (block not removed)"
    fi

    grep -q 'isMicrogSigned' "$COMPUTER_ENGINE" \
        || error_exit "Signature Spoofing patch failed (method corrupted)"

    print_header "Signature Spoofing patch applied"
}
