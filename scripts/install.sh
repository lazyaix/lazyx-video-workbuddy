#!/usr/bin/env bash
# LazyX CodeReel companion binary (`lazyx-video`) verified installer for macOS & Linux.
# Built on a 100% pure-OSI (MIT / Apache-2.0) stack, zero Node.js dependency.
# macOS binaries are Apple Developer ID signed & notarized; verified via SHA-256.
#
# Usage:
#   ./scripts/install.sh [--version 0.1.0] [--from-archive /path/to/archive.tar.gz]
#                        [--sha256 <hex>] [--install-dir <dir>] [--print-mcp] [--register-workbuddy]
#
# Environment overrides:
#   LAZYX_INSTALL_DIR       Target install directory (default: $HOME/.local/bin)
#   LAZYX_RELEASE_BASE_URL  Release download base URL (supports Mainland China COS/CNB mirrors)
#   WORKBUDDY_CONFIG_DIR    WorkBuddy config directory (default: $HOME/.workbuddy)

set -euo pipefail

VERSION="0.1.0"
FROM_ARCHIVE=""
EXPECTED_SHA256=""
PRINT_MCP="0"
REGISTER_WB="0"
INSTALL_DIR="${LAZYX_INSTALL_DIR:-$HOME/.local/bin}"
BASE_URL="${LAZYX_RELEASE_BASE_URL:-https://github.com/lazyaix/lazyx-video-workbuddy/releases/download}"
WB_CONFIG_DIR="${WORKBUDDY_CONFIG_DIR:-$HOME/.workbuddy}"

while [[ $# -gt 0 ]]; do
  case "$1" in
    --version) VERSION="$2"; shift 2 ;;
    --from-archive) FROM_ARCHIVE="$2"; shift 2 ;;
    --sha256) EXPECTED_SHA256="$2"; shift 2 ;;
    --install-dir) INSTALL_DIR="$2"; shift 2 ;;
    --print-mcp) PRINT_MCP="1"; shift ;;
    --register-workbuddy) REGISTER_WB="1"; shift ;;
    -h|--help)
      sed -n '2,14p' "$0"
      exit 0
      ;;
    *)
      echo "ERROR: unknown argument: $1" >&2
      exit 2
      ;;
  esac
done

detect_platform() {
  local os arch
  os="$(uname -s)"
  arch="$(uname -m)"
  case "$os" in
    Darwin) os="macos" ;;
    Linux) os="linux" ;;
    *) echo "ERROR: unsupported OS '$os' (use scripts/install.ps1 on Windows)" >&2; exit 1 ;;
  esac
  case "$arch" in
    arm64|aarch64) arch="arm64" ;;
    x86_64|amd64) arch="x64" ;;
    *) echo "ERROR: unsupported arch '$arch'" >&2; exit 1 ;;
  esac
  echo "${os}-${arch}"
}

compute_sha256() {
  local target="$1"
  if command -v shasum >/dev/null 2>&1; then
    shasum -a 256 "$target" | awk '{print tolower($1)}'
  elif command -v sha256sum >/dev/null 2>&1; then
    sha256sum "$target" | awk '{print tolower($1)}'
  else
    echo "ERROR: neither shasum nor sha256sum found for SHA-256 verification" >&2
    exit 1
  fi
}

PLATFORM="$(detect_platform)"
ARCHIVE_NAME="lazyx-video-v${VERSION}-${PLATFORM}.tar.gz"
TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"' EXIT

ARCHIVE_PATH=""
if [[ -n "$FROM_ARCHIVE" ]]; then
  if [[ ! -f "$FROM_ARCHIVE" ]]; then
    echo "ERROR: archive not found: $FROM_ARCHIVE" >&2
    exit 1
  fi
  ARCHIVE_PATH="$FROM_ARCHIVE"
  ARCHIVE_NAME="$(basename "$FROM_ARCHIVE")"
  SUMS_NEARBY="$(dirname "$FROM_ARCHIVE")/SHA256SUMS.txt"
  if [[ -z "$EXPECTED_SHA256" && -f "$SUMS_NEARBY" ]]; then
    EXPECTED_SHA256="$(awk -v name="$ARCHIVE_NAME" '$2 == name {print tolower($1)}' "$SUMS_NEARBY" | head -n 1)"
  fi
else
  ARCHIVE_PATH="${TMP_DIR}/${ARCHIVE_NAME}"
  SUMS_PATH="${TMP_DIR}/SHA256SUMS.txt"
  DL_PREFIX="${BASE_URL}/v${VERSION}"
  echo "Downloading ${ARCHIVE_NAME} from ${DL_PREFIX}..."
  curl -fsSL --retry 3 --retry-delay 2 --connect-timeout 20 "${DL_PREFIX}/${ARCHIVE_NAME}" -o "$ARCHIVE_PATH"
  if [[ -z "$EXPECTED_SHA256" ]]; then
    curl -fsSL --retry 3 --retry-delay 2 --connect-timeout 20 "${DL_PREFIX}/SHA256SUMS.txt" -o "$SUMS_PATH"
    EXPECTED_SHA256="$(awk -v name="$ARCHIVE_NAME" '$2 == name {print tolower($1)}' "$SUMS_PATH" | head -n 1)"
  fi
fi

if [[ -n "$EXPECTED_SHA256" ]]; then
  ACTUAL_SHA256="$(compute_sha256 "$ARCHIVE_PATH")"
  EXPECTED_LOWER="$(echo "$EXPECTED_SHA256" | tr '[:upper:]' '[:lower:]')"
  if [[ "$ACTUAL_SHA256" != "$EXPECTED_LOWER" ]]; then
    echo "ERROR: SHA-256 verification failed for ${ARCHIVE_NAME}" >&2
    echo "  expected: ${EXPECTED_LOWER}" >&2
    echo "  actual  : ${ACTUAL_SHA256}" >&2
    exit 1
  fi
  echo "OK: SHA-256 verified (${ACTUAL_SHA256})"
else
  echo "WARN: no SHA256SUMS.txt or --sha256 provided for local archive; skipping checksum check."
fi

tar -xzf "$ARCHIVE_PATH" -C "$TMP_DIR"
BIN_FOUND="$(find "$TMP_DIR" -maxdepth 3 -type f -name 'lazyx-video' | head -n 1)"
if [[ -z "$BIN_FOUND" ]]; then
  echo "ERROR: archive did not contain 'lazyx-video' binary" >&2
  exit 1
fi

mkdir -p "$INSTALL_DIR"
TMP_TARGET="${INSTALL_DIR}/.lazyx-video.tmp.$$"
cp "$BIN_FOUND" "$TMP_TARGET"
chmod +x "$TMP_TARGET"
if [[ "$(uname -s)" == "Darwin" ]] && command -v xattr >/dev/null 2>&1; then
  xattr -d com.apple.quarantine "$TMP_TARGET" >/dev/null 2>&1 || true
fi
mv -f "$TMP_TARGET" "${INSTALL_DIR}/lazyx-video"

echo "Installed: ${INSTALL_DIR}/lazyx-video"
"${INSTALL_DIR}/lazyx-video" --version

if [[ ":$PATH:" != *":${INSTALL_DIR}:"* ]]; then
  echo ""
  echo "Add to PATH (~/.zshrc or ~/.bashrc):"
  echo "  export PATH=\"${INSTALL_DIR}:\$PATH\""
fi

if [[ "$REGISTER_WB" == "1" ]]; then
  if command -v python3 >/dev/null 2>&1; then
    python3 - "$WB_CONFIG_DIR/mcp.json" "${INSTALL_DIR}/lazyx-video" <<'PYEOF'
import json, pathlib, sys
mcp_path = pathlib.Path(sys.argv[1])
bin_path = sys.argv[2]
mcp_path.parent.mkdir(parents=True, exist_ok=True)
data = {}
if mcp_path.is_file():
    data = json.loads(mcp_path.read_text(encoding="utf-8"))
if not isinstance(data, dict):
    data = {}
servers = data.setdefault("mcpServers", {})
servers["lazyx-video"] = {"command": bin_path, "args": ["mcp"]}
tmp = mcp_path.with_suffix(".json.tmp")
tmp.write_text(json.dumps(data, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
tmp.replace(mcp_path)
print(f"OK: registered lazyx-video MCP server in {mcp_path} (restart WorkBuddy to apply)")
PYEOF
  else
    echo "WARN: python3 not found; please add the MCP snippet manually to ${WB_CONFIG_DIR}/mcp.json" >&2
  fi
fi

if [[ "$PRINT_MCP" == "1" ]]; then
  cat <<EOF

WorkBuddy global MCP config (${WB_CONFIG_DIR}/mcp.json) or project .mcp.json:
{
  "mcpServers": {
    "lazyx-video": {
      "command": "${INSTALL_DIR}/lazyx-video",
      "args": ["mcp"]
    }
  }
}
EOF
fi
