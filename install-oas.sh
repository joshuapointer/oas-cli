#!/usr/bin/env bash
# OAS Bootstrap Installer
# =============================================================================
# Install the OAS CLI (Open Application Services) with a single command:
#
#   curl -sL https://raw.githubusercontent.com/joshuapointer/oas-cli/main/install-oas.sh | bash
#
# Or specify a custom repo URL:
#
#   curl -sL https://raw.githubusercontent.com/joshuapointer/oas-cli/main/install-oas.sh | bash -s -- --repo https://github.com/user/repo
#
# =============================================================================

set -euo pipefail

# ─── Colours ────────────────────────────────────────────────────────────────
c_red='\033[0;31m'
c_grn='\033[0;32m'
c_ylw='\033[0;33m'
c_cyn='\033[0;36m'
c_off='\033[0m'

info()  { printf '%b[*]%b %s\n' "$c_cyn" "$c_off" "$*"; }
ok()    { printf '%b[✓]%b %s\n' "$c_grn" "$c_off" "$*"; }
warn()  { printf '%b[!]%b %s\n' "$c_ylw" "$c_off" "$*" >&2; }
die()   { printf '%b[x]%b %s\n' "$c_red" "$c_off" "$*" >&2; exit 1; }

# ─── Defaults ───────────────────────────────────────────────────────────────
INSTALL_URL="${OAS_INSTALL_URL:-}"
REPO_URL="${OAS_REPO_URL:-https://github.com/nexu-io/open-design}"
BRANCH="${OAS_BRANCH:-main}"
INSTALL_DIR="${OAS_INSTALL_DIR:-$HOME/openacp-workspace}"
NPM_GLOBAL="${OAS_NPM_GLOBAL:-$HOME/.npm-global}"
BIN_DIR="${NPM_GLOBAL}/bin"
TARGET_BIN="${BIN_DIR}/oas"

# ─── Usage ──────────────────────────────────────────────────────────────────
usage() {
  cat <<EOF
Usage: $0 [options]
  --repo <url>       Git repo to clone (default: ${REPO_URL})
  --branch <name>    Git branch (default: ${BRANCH})
  --install-dir <path>  Working dir for the clone (default: ${INSTALL_DIR})
  --install-url <url>  Base URL for this script (used in self-update)
  --help             Show this help

Environment variables:
  OAS_REPO_URL       Git repo URL
  OAS_BRANCH         Git branch
  OAS_INSTALL_DIR    Working directory for clone
  OAS_INSTALL_URL    Base install URL
  OAS_NPM_GLOBAL     npm global prefix (default: ~/.npm-global)

Examples:
  curl -sL https://raw.githubusercontent.com/joshuapointer/oas-cli/main/install-oas.sh | bash
  curl -sL https://raw.githubusercontent.com/joshuapointer/oas-cli/main/install-oas.sh | bash -s -- --repo https://github.com/user/repo
EOF
}

# ─── Arg parsing ─────────────────────────────────────────────────────────────
while [[ $# -gt 0 ]]; do
  case "$1" in
    --repo)        REPO_URL="$2"; shift 2 ;;
    --branch)      BRANCH="$2";  shift 2 ;;
    --install-dir) INSTALL_DIR="$2"; shift 2 ;;
    --install-url) INSTALL_URL="$2"; shift 2 ;;
    --help)        usage; exit 0 ;;
    --*)           die "Unknown option: $1" ;;
    *)             die "Unexpected argument: $1" ;;
  esac
done

# ─── Prereq checks ───────────────────────────────────────────────────────────
info "Checking prerequisites…"
command -v git >/dev/null 2>&1 || die "git is required but not installed"
command -v node >/dev/null 2>&1 || die "node is required but not installed"

NODE_VERSION=$(node -v | sed 's/v//')
NODE_MAJOR=$(echo "$NODE_VERSION" | cut -d. -f1)
if (( NODE_MAJOR < 20 )); then
  die "Node.js >= 20 required (found $NODE_VERSION)"
fi
ok "Node.js $NODE_VERSION OK"

# ─── Clone / update repo ─────────────────────────────────────────────────────
if [[ -d "${INSTALL_DIR}/.git" ]]; then
  info "Repo already present at ${INSTALL_DIR} — updating"
  git -C "$INSTALL_DIR" fetch origin "$BRANCH"
  git -C "$INSTALL_DIR" reset --hard "origin/${BRANCH}"
else
  info "Cloning ${REPO_URL} (branch: ${BRANCH}) → ${INSTALL_DIR}"
  if [[ "$REPO_URL" == /* ]]; then
    # Local path — copy it (depth 1 clone not possible for local paths)
    mkdir -p "$(dirname "$INSTALL_DIR")"
    info "Copying local repo ${REPO_URL} → ${INSTALL_DIR}"
    cp -a "$REPO_URL" "$INSTALL_DIR"
  else
    git clone --depth 1 --branch "$BRANCH" "$REPO_URL" "$INSTALL_DIR"
  fi
fi

# ─── Install OAS binary ──────────────────────────────────────────────────────
info "Installing OAS binary → ${TARGET_BIN}"

# Ensure bin directory exists
mkdir -p "$BIN_DIR"

# Write the wrapper script with the correct INSTALL_DIR baked in.
# The wrapper delegates to the CLI in the cloned repo.
cat > "$TARGET_BIN" << 'WRAPPER'
#!/usr/bin/env bash
# OAS CLI wrapper — installed by the OAS bootstrap script
# INSTALL_DIR is baked in at install time.
set -euo pipefail
INSTALL_DIR="INSTALL_DIR_PLACEHOLDER"
exec node "${INSTALL_DIR}/apps/oas/dist/cli.js" "$@"
WRAPPER

# Now bake in the real INSTALL_DIR
sed -i "s|INSTALL_DIR_PLACEHOLDER|${INSTALL_DIR}|" "$TARGET_BIN"

chmod +x "$TARGET_BIN"
ok "Binary installed: ${TARGET_BIN}"

# ─── Verify ─────────────────────────────────────────────────────────────────
info "Verifying installation…"
# The wrapper has INSTALL_DIR baked in, so it should just work.
if "$TARGET_BIN" --help > /dev/null 2>&1; then
  ok "oas --help succeeded"
else
  die "oas --help failed — check that ${INSTALL_DIR}/apps/oas/dist/cli.js exists"
fi

# ─── Summary ─────────────────────────────────────────────────────────────────
cat <<EOF

${c_grn}OAS installed successfully!${c_off}

  Binary:     ${TARGET_BIN}
  Repo:       ${INSTALL_DIR}
  Version:    $("$TARGET_BIN" --help | head -1)

Quick start:
  oas --help       Show all commands
  oas status       Check service status
  oas start        Start the OAS daemon

To use from any shell, ensure ~/.npm-global/bin is in your PATH:
  export PATH="\$HOME/.npm-global/bin:\$PATH"

Add this to your ~/.bashrc or ~/.zshrc to make it permanent.

EOF
