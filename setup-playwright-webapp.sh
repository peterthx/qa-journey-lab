#!/usr/bin/env bash
set -euo pipefail

# ANSI color codes for readable output
BOLD='\033[1m'
GREEN='\033[0;32m'
BLUE='\033[0;34m'
YELLOW='\033[0;33m'
RED='\033[0;31m'
NC='\033[0m' # No Color

# Disable colors if stdout is not a TTY or NO_COLOR is set
if [[ ! -t 1 ]] || [[ -n "${NO_COLOR:-}" ]]; then
  BOLD=''
  GREEN=''
  BLUE=''
  YELLOW=''
  RED=''
  NC=''
fi

log_info() {
  echo -e "${BLUE}${BOLD}[INFO]${NC} $1"
}

log_success() {
  echo -e "${GREEN}${BOLD}[SUCCESS]${NC} $1"
}

log_warn() {
  echo -e "${YELLOW}${BOLD}[WARN]${NC} $1"
}

log_error() {
  echo -e "${RED}${BOLD}[ERROR]${NC} $1" >&2
}

show_help() {
  cat << EOF
Usage: $(basename "$0") [OPTIONS] [PLAYWRIGHT_OPTIONS...]

Sets up dependencies and runs Playwright Web App tests.

Options:
  -h, --help           Show this help message and exit
  --install-only       Install npm dependencies and Playwright browser without running tests
  --skip-install       Skip npm install and browser install, run tests directly

Playwright Options:
  Any extra arguments are forwarded directly to 'npx playwright test'.
  Examples:
    $(basename "$0") --headed
    $(basename "$0") tests/auth/LoginSuccess.spec.ts
    $(basename "$0") --grep "TS001"
    $(basename "$0") --ui

Environment Variables:
  PW_TEST_HTML_REPORT_OPEN   Controls HTML report behavior on failure (default: 'never' in script)
  BROWSER                    Filter test project by browser (e.g., chromium)
EOF
}

# 1. Parse command line options
INSTALL_ONLY=false
SKIP_INSTALL=false
PLAYWRIGHT_ARGS=()

while [[ $# -gt 0 ]]; do
  case "$1" in
    -h|--help)
      show_help
      exit 0
      ;;
    --install-only|--setup-only)
      INSTALL_ONLY=true
      shift
      ;;
    --skip-install)
      SKIP_INSTALL=true
      shift
      ;;
    *)
      PLAYWRIGHT_ARGS+=("$1")
      shift
      ;;
  esac
done

# 2. Resolve directory and navigate to playwrightWebApp
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TARGET_DIR="${SCRIPT_DIR}/playwrightWebApp"

if [[ ! -d "$TARGET_DIR" ]]; then
  log_error "Target directory not found: $TARGET_DIR"
  exit 1
fi

cd "$TARGET_DIR"

# 3. Verify prerequisites
if ! command -v node &> /dev/null; then
  log_error "node could not be found. Please install Node.js before running this script."
  exit 1
fi

if ! command -v npm &> /dev/null; then
  log_error "npm could not be found. Please install npm before running this script."
  exit 1
fi

# 4. Install dependencies and browser binaries
if [[ "$SKIP_INSTALL" == false ]]; then
  log_info "[1/3] Installing npm dependencies..."
  npm install

  log_info "[2/3] Installing Playwright Chromium browser..."
  npx playwright install chromium
else
  log_info "Skipping dependency and browser installation..."
fi

if [[ "$INSTALL_ONLY" == true ]]; then
  log_success "Setup completed successfully (--install-only specified)."
  exit 0
fi

# 5. Prevent HTML reporter from hanging the process on test failure unless overridden
export PW_TEST_HTML_REPORT_OPEN="${PW_TEST_HTML_REPORT_OPEN:-never}"

# 6. Run Playwright tests
log_info "[3/3] Running Playwright Web tests..."
if [[ ${#PLAYWRIGHT_ARGS[@]} -gt 0 ]]; then
  log_info "Forwarding options to Playwright: ${PLAYWRIGHT_ARGS[*]}"
  npx playwright test "${PLAYWRIGHT_ARGS[@]}"
else
  npx playwright test
fi

log_success "Playwright Web tests finished successfully!"
