#!/usr/bin/env bash
# install-capstone-tools.sh
#
# Installs the system tools the INET 4031 capstone tracks need, as listed in
# the capstone guide's TOOL-GUIDE.md. Meant for the Shared VM (RHEL), run once
# by the TA or professor; it also works on Ubuntu.
#
# What it does NOT install:
#   - Python packages (pandas, scikit-learn, checkov, pre-commit, yamllint, ...).
#     Students install those in their own virtualenv, as each track README says.
#   - Lynis. It is Local VM only and must never run on the Shared VM.
#   - docker, k3d, kubectl, helm. They are already in use by every team, so the
#     script only checks that they are present and never reinstalls them.
#
# Usage (as root):
#   sudo ./install-capstone-tools.sh                 # every track
#   sudo ./install-capstone-tools.sh --tracks networking,cyber
#   sudo ./install-capstone-tools.sh --upgrade       # replace installed tools with the latest release
#   ./install-capstone-tools.sh --check              # only report what is installed (no root needed)
#
# Tracks: networking, ml, ds, cyber, devsecops, all (default)
#
# Optional environment variables:
#   GITHUB_TOKEN   raises the GitHub API rate limit (60 requests/hour without it)
#   PREFIX         install directory for single binaries (default /usr/local/bin)
#
# Versions are not pinned on purpose: each run installs the newest release and
# prints what it installed, so the curriculum stays current.

set -euo pipefail

PREFIX="${PREFIX:-/usr/local/bin}"
# sudo on RHEL resets PATH to a secure_path without /usr/local/bin, which would
# hide tools that are installed there. Look there first.
export PATH="$PREFIX:/usr/local/bin:$PATH"
LOG="/var/log/inet4031-capstone-tools.log"
TRACKS="all"
UPGRADE=0
CHECK_ONLY=0
SKIP_PACKAGES=0

usage() { sed -n '2,30p' "$0" | sed 's/^# \{0,1\}//'; exit "${1:-0}"; }

while [ "$#" -gt 0 ]; do
  case "$1" in
    --tracks) TRACKS="${2:?--tracks needs a value}"; shift 2 ;;
    --tracks=*) TRACKS="${1#*=}"; shift ;;
    --upgrade) UPGRADE=1; shift ;;
    --check) CHECK_ONLY=1; shift ;;
    --skip-packages) SKIP_PACKAGES=1; shift ;;
    -h|--help) usage 0 ;;
    *) echo "Unknown option: $1" >&2; usage 2 ;;
  esac
done

log()  { printf '%s %s\n' "$(date '+%H:%M:%S')" "$*"; }
warn() { printf '%s WARNING: %s\n' "$(date '+%H:%M:%S')" "$*" >&2; }
die()  { printf 'ERROR: %s\n' "$*" >&2; exit 1; }

# ---------------------------------------------------------------- platform ---

case "$(uname -m)" in
  x86_64|amd64)  ARCH=amd64 ;;
  aarch64|arm64) ARCH=arm64 ;;
  *) die "Unsupported CPU type: $(uname -m)" ;;
esac

if command -v dnf >/dev/null 2>&1; then
  PKG=dnf
elif command -v apt-get >/dev/null 2>&1; then
  PKG=apt
else
  PKG=none
fi

# ---------------------------------------------------------- track -> tools ---

# Single-binary tools installed from GitHub releases, per track.
declare -A TRACK_TOOLS=(
  [networking]="k6 tofu"
  [ml]=""
  [ds]="duckdb"
  [cyber]="trivy gitleaks kube-score"
  [devsecops]="gh shellcheck hadolint trivy k6 git-cliff"
)
# Distribution packages, per track (names are mapped per OS below).
declare -A TRACK_PKGS=(
  [networking]="dig"
  [ml]="python"
  [ds]="python psql"
  [cyber]="python"
  [devsecops]="python"
)

selected_tracks() {
  if [ "$TRACKS" = "all" ]; then
    echo "networking ml ds cyber devsecops"
  else
    echo "${TRACKS//,/ }"
  fi
}

for t in $(selected_tracks); do
  [ -n "${TRACK_TOOLS[$t]+x}" ] || die "Unknown track '$t'. Use networking, ml, ds, cyber, devsecops, or all."
done

wanted_tools() {
  local t
  for t in $(selected_tracks); do
    printf '%s\n' ${TRACK_TOOLS[$t]}
  done | awk 'NF && !seen[$0]++'
}

wanted_pkgs() {
  local t
  { echo "base"; for t in $(selected_tracks); do printf '%s\n' ${TRACK_PKGS[$t]}; done; } | awk 'NF && !seen[$0]++'
}

# ------------------------------------------------- GitHub release download ---

# Each entry: GitHub repo ; binary name ; asset regex ; checksum asset regex
# In the regexes, ARCH_A means amd64/arm64, ARCH_X means x86_64/aarch64,
# ARCH_T means the project's own name for the CPU type (set per tool below).
# CHECKSUM may be "SELF.sha256" or "SELF.sha512" (a file named after the asset),
# a regex for a combined checksum file, or "none".
tool_spec() {
  local x86=x86_64
  [ "$ARCH" = amd64 ] || x86=aarch64
  case "$1" in
    k6)         echo "grafana/k6;k6;^k6-v[0-9.]+-linux-${ARCH}\.tar\.gz$;checksums\.txt$" ;;
    tofu)       echo "opentofu/opentofu;tofu;^tofu_[0-9.]+_linux_${ARCH}\.zip$;_SHA256SUMS$" ;;
    trivy)      local t=64bit; [ "$ARCH" = amd64 ] || t=ARM64
                echo "aquasecurity/trivy;trivy;^trivy_[0-9.]+_Linux-${t}\.tar\.gz$;_checksums\.txt$" ;;
    gitleaks)   local t=x64; [ "$ARCH" = amd64 ] || t=arm64
                echo "gitleaks/gitleaks;gitleaks;^gitleaks_[0-9.]+_linux_${t}\.tar\.gz$;_checksums\.txt$" ;;
    kube-score) echo "zegl/kube-score;kube-score;^kube-score_[0-9.]+_linux_${ARCH}\.tar\.gz$;^checksums\.txt$" ;;
    hadolint)   local t=x86_64; [ "$ARCH" = amd64 ] || t=arm64
                echo "hadolint/hadolint;hadolint;^hadolint-[Ll]inux-${t}$;SELF.sha256" ;;
    git-cliff)  echo "orhun/git-cliff;git-cliff;^git-cliff-[0-9.]+-${x86}-unknown-linux-gnu\.tar\.gz$;SELF.sha512" ;;
    duckdb)     local t=amd64; [ "$ARCH" = amd64 ] || t=arm64
                echo "duckdb/duckdb;duckdb;^duckdb[-_]cli-linux-(${t}|${x86})\.(zip|gz|tar\.gz)$;none" ;;
    gh)         echo "cli/cli;gh;^gh_[0-9.]+_linux_${ARCH}\.tar\.gz$;_checksums\.txt$" ;;
    shellcheck) local t=x86_64; [ "$ARCH" = amd64 ] || t=aarch64
                echo "koalaman/shellcheck;shellcheck;^shellcheck-v[0-9.]+\.linux\.${t}\.tar\.xz$;none" ;;
    *) die "No spec for tool $1" ;;
  esac
}

github_api() {
  local auth=()
  [ -n "${GITHUB_TOKEN:-}" ] && auth=(-H "Authorization: Bearer $GITHUB_TOKEN")
  curl -fsSL "${auth[@]}" -H "Accept: application/vnd.github+json" "https://api.github.com/$1"
}

# Prints "name<TAB>url" for every asset of the latest release.
release_assets() {
  github_api "repos/$1/releases/latest" | jq -r '.tag_name as $t | .assets[] | "\(.name)\t\(.browser_download_url)"'
}

release_tag() {
  github_api "repos/$1/releases/latest" | jq -r '.tag_name'
}

fail() { printf '%s FAILED: %s\n' "$(date '+%H:%M:%S')" "$*" >&2; return 1; }

verify_checksum() {
  # $1 file, $2 asset name, $3 checksum file (or empty). Returns 1 on mismatch.
  local file="$1" name="$2" sums="$3" expected actual
  if [ -z "$sums" ]; then
    warn "$name: the project publishes no checksum file; installed without verification."
    return 0
  fi
  expected="$(awk -v n="$name" '$2 == n || $2 == "*"n {print $1; exit} NF == 1 {print $1; exit}' "$sums")"
  if [ -z "$expected" ]; then
    # Single-hash files sometimes contain just the hash with another file name.
    expected="$(awk 'NR == 1 {print $1}' "$sums")"
  fi
  case "${#expected}" in
    64)  actual="$(sha256sum "$file" | awk '{print $1}')" ;;
    128) actual="$(sha512sum "$file" | awk '{print $1}')" ;;
    *)   fail "$name: could not read a checksum from the checksum file."; return 1 ;;
  esac
  if [ "$expected" != "$actual" ]; then
    fail "$name: checksum mismatch. The download may be damaged or tampered with. Not installed."
    return 1
  fi
  log "  checksum OK"
}

# Installs one tool. Returns 1 (and installs nothing) on any problem, so the
# caller can carry on with the next tool.
install_tool() {
  local tool="$1" spec repo bin asset_re sum_re assets name url sum_name sum_url tmp found tag
  spec="$(tool_spec "$tool")"
  IFS=';' read -r repo bin asset_re sum_re <<<"$spec"

  if command -v "$bin" >/dev/null 2>&1 && [ "$UPGRADE" -eq 0 ]; then
    log "$tool: already installed ($(command -v "$bin")), skipping. Use --upgrade to replace it."
    return 0
  fi

  log "$tool: looking up the latest release of $repo"
  if ! assets="$(release_assets "$repo")" || [ -z "$assets" ]; then
    fail "$tool: could not read releases from GitHub (rate limit or network? set GITHUB_TOKEN and retry)."
    return 1
  fi
  tag="$(release_tag "$repo" 2>/dev/null || echo latest)"
  name="$(awk -F'\t' -v re="$asset_re" '$1 ~ re {print $1; exit}' <<<"$assets")"
  if [ -z "$name" ]; then
    fail "$tool: no file in release $tag matches /$asset_re/. Linux files in that release:"
    awk -F'\t' 'tolower($1) ~ /linux/ {print "    " $1}' <<<"$assets" >&2
    echo "    Update the pattern for $tool in tool_spec(), or install it by hand from https://github.com/$repo/releases" >&2
    return 1
  fi
  url="$(awk -F'\t' -v n="$name" '$1 == n {print $2; exit}' <<<"$assets")"

  case "$sum_re" in
    none) sum_name="" ;;
    SELF.*) sum_name="$(awk -F'\t' -v n="$name.${sum_re#SELF.}" '$1 == n {print $1; exit}' <<<"$assets")" ;;
    *) sum_name="$(awk -F'\t' -v re="$sum_re" '$1 ~ re {print $1; exit}' <<<"$assets")" ;;
  esac
  [ "$sum_re" = none ] || [ -n "$sum_name" ] || warn "$tool: expected a checksum file matching /$sum_re/ but found none."

  tmp="$WORKDIR/$tool"
  rm -rf "$tmp"; mkdir -p "$tmp/x"
  log "  downloading $name ($tag)"
  curl -fsSL -o "$tmp/$name" "$url" || { fail "$tool: download failed: $url"; return 1; }
  if [ -n "$sum_name" ]; then
    sum_url="$(awk -F'\t' -v n="$sum_name" '$1 == n {print $2; exit}' <<<"$assets")"
    curl -fsSL -o "$tmp/checksums" "$sum_url" || { fail "$tool: could not download $sum_name"; return 1; }
    verify_checksum "$tmp/$name" "$name" "$tmp/checksums" || return 1
  else
    verify_checksum "$tmp/$name" "$name" ""
  fi

  case "$name" in
    *.tar.gz|*.tgz) tar -xzf "$tmp/$name" -C "$tmp/x" ;;
    *.tar.xz)       tar -xJf "$tmp/$name" -C "$tmp/x" ;;
    *.zip)          unzip -q -o "$tmp/$name" -d "$tmp/x" ;;
    *.gz)           gunzip -c "$tmp/$name" > "$tmp/x/$bin" ;;
    *)              cp "$tmp/$name" "$tmp/x/$bin" ;;
  esac || { fail "$tool: could not unpack $name"; return 1; }
  found="$(find "$tmp/x" -type f -name "$bin" | head -n 1)"
  [ -n "$found" ] || { fail "$tool: '$bin' not found inside $name."; return 1; }

  install -m 0755 "$found" "$PREFIX/$bin" || { fail "$tool: could not install to $PREFIX"; return 1; }
  if command -v restorecon >/dev/null 2>&1; then restorecon "$PREFIX/$bin" 2>/dev/null || true; fi
  rm -rf "$tmp"
  log "  installed $PREFIX/$bin ($tag)"
}

# ------------------------------------------------------ distribution packages ---

pkg_names() {
  # Maps a logical package to this OS's package names.
  case "$PKG:$1" in
    dnf:base)   echo "jq curl git unzip tar xz" ;;
    apt:base)   echo "jq curl git unzip tar xz-utils ca-certificates" ;;
    dnf:dig)    echo "bind-utils" ;;
    apt:dig)    echo "dnsutils" ;;
    dnf:psql)   echo "postgresql" ;;
    apt:psql)   echo "postgresql-client" ;;
    dnf:python) echo "python3 python3-pip" ;;
    apt:python) echo "python3 python3-venv python3-pip" ;;
  esac
}

install_packages() {
  local list=() p
  for p in $(wanted_pkgs); do
    # shellcheck disable=SC2207
    list+=($(pkg_names "$p"))
  done
  [ "${#list[@]}" -gt 0 ] || return 0
  case "$PKG" in
    dnf) log "dnf install: ${list[*]}"; dnf install -y "${list[@]}" ;;
    apt) log "apt-get install: ${list[*]}"; apt-get update -qq && DEBIAN_FRONTEND=noninteractive apt-get install -y -qq "${list[@]}" ;;
    none) warn "No dnf or apt-get found. Install these yourself: ${list[*]}" ;;
  esac

  # Newer pandas and scikit-learn releases need a newer Python than RHEL 9's
  # default python3. Install python3.12 alongside it when the repos offer it.
  local pkgs
  pkgs="$(wanted_pkgs)"
  if [ "$PKG" = dnf ] && grep -qx python <<<"$pkgs"; then
    if dnf -q list --available python3.12 >/dev/null 2>&1 || rpm -q python3.12 >/dev/null 2>&1; then
      log "dnf install: python3.12 python3.12-pip (newer Python for student virtualenvs)"
      dnf install -y python3.12 python3.12-pip
    fi
  fi
}

# ----------------------------------------------------------------- report ---

version_of() {
  case "$1" in
    docker)     docker --version ;;
    k3d)        k3d version | head -n 1 ;;
    kubectl)    kubectl version --client 2>/dev/null | head -n 1 ;;
    helm)       helm version --short ;;
    git)        git --version ;;
    curl)       curl --version | head -n 1 ;;
    jq)         jq --version ;;
    k6)         k6 version | head -n 1 ;;
    tofu)       tofu version | head -n 1 ;;
    dig)        dig -v 2>&1 | head -n 1 ;;
    python3)    python3 --version ;;
    python3.12) python3.12 --version ;;
    psql)       psql --version ;;
    duckdb)     duckdb --version ;;
    trivy)      trivy --version | head -n 1 ;;
    gitleaks)   gitleaks version 2>&1 | head -n 1 ;;
    kube-score) kube-score version | head -n 1 ;;
    gh)         gh --version | head -n 1 ;;
    shellcheck) shellcheck --version | sed -n 's/^version: /shellcheck /p' ;;
    hadolint)   hadolint --version ;;
    git-cliff)  git-cliff --version ;;
  esac
}

report() {
  local checks=(docker k3d kubectl helm git curl jq) t p status v failed=0
  for t in $(wanted_tools); do checks+=("$t"); done
  for p in $(wanted_pkgs); do
    case "$p" in
      dig) checks+=(dig) ;;
      psql) checks+=(psql) ;;
      python) checks+=(python3); [ "$PKG" = dnf ] && command -v python3.12 >/dev/null 2>&1 && checks+=(python3.12) ;;
    esac
  done

  echo
  echo "Tracks: $(selected_tracks)"
  printf '%-12s %-8s %s\n' TOOL STATUS VERSION
  for t in $(printf '%s\n' "${checks[@]}" | awk '!seen[$0]++'); do
    if command -v "$t" >/dev/null 2>&1; then
      v="$(version_of "$t" 2>/dev/null | tr -s ' ' | head -c 70 || true)"
      status=OK
    else
      v="not found"; status=MISSING; failed=1
    fi
    printf '%-12s %-8s %s\n' "$t" "$status" "$v"
  done
  echo
  echo "Not checked here: Python packages (students install them in their own virtualenv)."
  return "$failed"
}

# ------------------------------------------------------------------- main ---

if [ "$CHECK_ONLY" -eq 1 ]; then
  report && exit 0 || exit 1
fi

[ "$(id -u)" -eq 0 ] || die "Run as root (sudo $0 ...). Use --check to only report versions."
mkdir -p "$PREFIX"
WORKDIR="$(mktemp -d)"
trap 'rm -rf "$WORKDIR"' EXIT

exec > >(tee -a "$LOG") 2>&1
log "=== install-capstone-tools.sh on $(hostname) ($PKG, $ARCH), tracks: $(selected_tracks)"

for t in docker k3d kubectl helm; do
  command -v "$t" >/dev/null 2>&1 || warn "$t is not installed. Every track depends on it; this script does not install it."
done

if [ "$SKIP_PACKAGES" -eq 0 ]; then
  install_packages
fi
command -v jq >/dev/null 2>&1 || die "jq is required to read GitHub releases. Install it, or run without --skip-packages."

FAILED=()
for tool in $(wanted_tools); do
  install_tool "$tool" || FAILED+=("$tool")
done

report_ok=0
report || report_ok=1
if [ "${#FAILED[@]}" -gt 0 ]; then
  warn "These tools could not be installed: ${FAILED[*]}. The reason is above each FAILED line. Full log: $LOG"
  exit 1
elif [ "$report_ok" -ne 0 ]; then
  warn "Some tools are missing; see the table above. Full log: $LOG"
  exit 1
fi
log "Done. Full log: $LOG"