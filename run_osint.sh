#!/bin/bash

# Resolve the directory this script lives in, so sibling scripts and configs
# are found no matter where the repo is cloned or what user runs it.
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

if [ -z "$1" ]; then
    echo "Usage: $0 <path_to_email.eml>"
    exit 1
fi

EML_FILE="$1"
# Work in the current directory by default; override with OSINT_REPORT_BASE
BASE_DIR="${OSINT_REPORT_BASE:-$PWD}"

if [ ! -f "$EML_FILE" ]; then
    echo "[-] Error: File '$EML_FILE' not found."
    exit 1
fi

BASENAME=$(basename "$EML_FILE" .eml)
REPORT_DIR="$BASE_DIR/${BASENAME}_report"

echo "=================================================="
echo " Starting Full Email OSINT Pipeline"
echo " Target: $EML_FILE"
echo "=================================================="

# Verify required tools exist before starting (portable across distros/macOS)
MISSING=""
for tool in perl dig whois sha256sum; do
    command -v "$tool" >/dev/null 2>&1 || MISSING="$MISSING $tool"
done
if [ -n "$MISSING" ]; then
    echo "[-] Missing required tools:$MISSING"
    echo "    Debian/Ubuntu/Kali: sudo apt install dnsutils whois perl coreutils"
    echo "    Fedora/RHEL:        sudo dnf install bind-utils whois perl coreutils"
    echo "    macOS (Homebrew):   brew install bind whois coreutils"
    exit 1
fi

"$SCRIPT_DIR/01_eml_prep.sh" "$EML_FILE" || exit 1
"$SCRIPT_DIR/02_domain_dig.sh" "$REPORT_DIR"
"$SCRIPT_DIR/03_ip_whois.sh" "$REPORT_DIR"
"$SCRIPT_DIR/04_file_triage.sh" "$REPORT_DIR"
"$SCRIPT_DIR/05_build_report.sh" "$REPORT_DIR"

echo "=================================================="
echo " [+] All modules complete! Reports saved to:"
echo "     $REPORT_DIR/"
echo "=================================================="
