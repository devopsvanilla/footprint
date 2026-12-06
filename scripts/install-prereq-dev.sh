#!/usr/bin/env bash
# =============================================================================
# install-prereq-dev.sh — pré-requisitos de desenvolvimento do FootPrint
#
# Instala ou atualiza, configura e testa as ferramentas de desenvolvimento.
# Suporta Ubuntu/Debian, inclusive WSL2.
# Documentação: scripts/install-prereq-dev.md
#
# Copyright (c) 2026 DevOpsVanilla Guru — Licença MIT
# =============================================================================
# shellcheck disable=SC2086,SC2016  # $SUDO vazio de propósito; $ literal nos blocos de shell
set -uo pipefail

readonly SCRIPT_VERSION="1.0.0"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
readonly SCRIPT_DIR REPO_ROOT

# ---------------------------------------------------------------------------
# Configuração (sobrescreva por variável de ambiente)
# ---------------------------------------------------------------------------
FLUTTER_HOME="${FLUTTER_HOME:-$HOME/development/flutter}"
ANDROID_HOME="${ANDROID_HOME:-${ANDROID_SDK_ROOT:-$HOME/Android/Sdk}}"
readonly ANDROID_CMDLINE_FALLBACK_BUILD="17093898"
LOG_DIR="${XDG_STATE_HOME:-$HOME/.local/state}/footprint"
LOG_FILE="$LOG_DIR/install-prereq-dev-$(date +%Y%m%d-%H%M%S).log"

APT_BASE=(ca-certificates curl git jq unzip xz-utils zip gnupg python3 libglu1-mesa)
APT_QUALITY=(shellcheck lcov ripgrep)
JDK_PKG="openjdk-21-jdk-headless"
VSCODE_EXTENSIONS=(
  Dart-Code.dart-code
  Dart-Code.flutter
  anthropic.claude-code
  GitHub.copilot-chat
  timonwong.shellcheck
  redhat.vscode-yaml
  github.vscode-github-actions
)

# Ordem = ordem de instalação (dependências primeiro).
ALL_COMPONENTS=(apt_base apt_quality gh jdk flutter android android_emulator dart_tools claude copilot boost vscode ezdxf)
# Componentes cuja falha no teste final é erro (os demais geram aviso).
REQUIRED_COMPONENTS=(apt_base gh jdk flutter android boost)

declare -A NAME=(
  [apt_base]="Pacotes base (curl, jq, git, unzip, zip…)"
  [apt_quality]="Qualidade (shellcheck, lcov, ripgrep)"
  [gh]="GitHub CLI (gh)"
  [jdk]="OpenJDK 21 (build Android)"
  [flutter]="Flutter SDK + Dart SDK (stable)"
  [android]="Android SDK (platform, build-tools, adb)"
  [android_emulator]="Emulador Android + AVD (Play Store)"
  [dart_tools]="Ferramentas Dart globais (coverage)"
  [claude]="Claude Code CLI"
  [copilot]="GitHub Copilot CLI"
  [boost]="JFrog Boost (Claude Code + Copilot)"
  [vscode]="Extensões do VS Code"
  [ezdxf]="ezdxf (validação de DXF, via pipx)"
)
declare -A STATE CURRENT TARGET RESULT APT_TODO

# Opções
AUTO=0 DRY_RUN=0 NO_CONFIG=0 NO_TEST=0 BOOST_TERMS_FLAG=0 HAS_TTY=0 IS_WSL=0
ONLY=""
COMPONENTS=()
SELECTED=()
SUDO=""
TEST_OK=0 TEST_WARN=0 TEST_FAIL=0

# ---------------------------------------------------------------------------
# Saída e utilitários
# ---------------------------------------------------------------------------
if [[ -t 1 ]]; then
  C_R=$'\e[31m' C_G=$'\e[32m' C_Y=$'\e[33m' C_B=$'\e[34m' C_D=$'\e[2m' C_BOLD=$'\e[1m' C_0=$'\e[0m'
else
  C_R='' C_G='' C_Y='' C_B='' C_D='' C_BOLD='' C_0=''
fi

log()     { mkdir -p "$LOG_DIR" 2>/dev/null && printf '%s %s\n' "$(date +%T)" "$*" >>"$LOG_FILE"; }
info()    { printf '%s\n' "${C_B}ℹ${C_0} $*"; log "INFO  $*"; }
ok()      { printf '%s\n' "${C_G}✔${C_0} $*"; log "OK    $*"; }
warn()    { printf '%s\n' "${C_Y}⚠${C_0} $*" >&2; log "WARN  $*"; }
err()     { printf '%s\n' "${C_R}✘${C_0} $*" >&2; log "ERROR $*"; }
die()     { err "$*"; exit 1; }
section() { printf '\n%s━━ %s ━━%s\n' "$C_BOLD" "$*" "$C_0"; log "==== $*"; }

# Executa um comando (ou só mostra, em --dry-run).
run() {
  log "RUN   $*"
  if (( DRY_RUN )); then
    printf '  %s+ %s%s\n' "$C_D" "$*" "$C_0"
    return 0
  fi
  "$@"
}

# Pergunta sim/não. $2 = padrão (s|n). Sem terminal, devolve o padrão.
ask_yn() {
  local question="$1" def="${2:-s}" answer hint
  [[ $def == s ]] && hint='[S/n]' || hint='[s/N]'
  if (( ! HAS_TTY )); then [[ $def == s ]]; return; fi
  while true; do
    read -r -p "$question $hint " answer </dev/tty || return 1
    answer="${answer,,}"
    [[ -z $answer ]] && answer="$def"
    case "$answer" in
      s|sim|y|yes) return 0 ;;
      n|nao|não|no) return 1 ;;
      *) echo "Responda s ou n." ;;
    esac
  done
}

# Pergunta texto livre. $2 = padrão.
ask_input() {
  local question="$1" def="${2:-}" answer=""
  if (( HAS_TTY )); then
    read -r -p "$question${def:+ [$def]}: " answer </dev/tty || true
  fi
  printf '%s' "${answer:-$def}"
}

has()        { command -v "$1" >/dev/null 2>&1; }
ver_lt()     { dpkg --compare-versions "$1" lt "$2" 2>/dev/null; }
semver()     { grep -oE '[0-9]+(\.[0-9]+)+' | head -n1; }
http_get()   { curl -fsSL --max-time 20 "$@"; }
in_list()    { local x="$1"; shift; local i; for i in "$@"; do [[ $i == "$x" ]] && return 0; done; return 1; }
# Preenche à direita contando caracteres (não bytes), para alinhar texto UTF-8.
pad()        { local s="$1" w="$2"; (( ${#s} > w )) && s="${s:0:w}"; printf '%s%*s' "$s" $((w - ${#s})) ''; }

# Lê um campo de JSON (caminho com pontos) da entrada padrão.
json_field() {
  python3 -c '
import json, sys
data = json.load(sys.stdin)
for key in sys.argv[1].split("."):
    data = data[key]
print(data)' "$1" 2>/dev/null
}

latest_npm()    { http_get "https://registry.npmjs.org/$1/latest" | json_field version; }
latest_pypi()   { http_get "https://pypi.org/pypi/$1/json" | json_field info.version; }
latest_pubdev() { http_get "https://pub.dev/api/packages/$1" | json_field latest.version; }
latest_gh_tag() {
  local url
  url="$(curl -fsSLI -o /dev/null -w '%{url_effective}' --max-time 20 "https://github.com/$1/releases/latest" 2>/dev/null)"
  [[ $url == */tag/* ]] && printf '%s\n' "${url##*/tag/}" | sed 's/^v//'
}
latest_flutter() {
  http_get https://storage.googleapis.com/flutter_infra_release/releases/releases_linux.json | python3 -c '
import json, sys
d = json.load(sys.stdin)
h = d["current_release"]["stable"]
print(next(r["version"] for r in d["releases"] if r["hash"] == h))' 2>/dev/null
}

set_state() { STATE[$1]="$2"; CURRENT[$1]="$3"; TARGET[$1]="${4:-}"; }

# Estado a partir de versão atual × mais recente.
state_from_versions() { # id atual mais_recente
  local id="$1" cur="$2" latest="$3"
  if [[ -z $cur ]]; then
    set_state "$id" install "ausente" "${latest:-mais recente}"
  elif [[ -z $latest ]]; then
    set_state "$id" unknown "$cur" "?"
  elif ver_lt "$cur" "$latest"; then
    set_state "$id" update "$cur" "$latest"
  else
    set_state "$id" ok "$cur" "$latest"
  fi
}

ensure_sudo() {
  [[ -z $SUDO ]] && return 0
  (( DRY_RUN )) && return 0
  # Testa sem prompt primeiro: com NOPASSWD, `sudo -v` ainda pede senha se
  # houver outra regra com senha para o usuário (ex.: "ALL" + "NOPASSWD: ALL").
  sudo -n true 2>/dev/null && return 0
  sudo -v || die "Sem permissão de sudo."
}

apt_install() { # pacotes...
  ensure_sudo
  run $SUDO env DEBIAN_FRONTEND=noninteractive apt-get install -y "$@"
}

# Adiciona ao PATH do processo atual os diretórios que existirem.
refresh_path() {
  local d
  for d in "$ANDROID_HOME/platform-tools" "$ANDROID_HOME/cmdline-tools/latest/bin" \
           "$HOME/.pub-cache/bin" "$FLUTTER_HOME/bin" "$HOME/.local/bin"; do
    [[ -d $d && ":$PATH:" != *":$d:"* ]] && PATH="$d:$PATH"
  done
  export PATH ANDROID_HOME
  export ANDROID_SDK_ROOT="$ANDROID_HOME"
}

download_to_tmp() { # url → imprime caminho do arquivo temporário
  local tmp
  tmp="$(mktemp)"
  if (( DRY_RUN )); then printf '%s' "$tmp"; return 0; fi
  curl -fsSL --retry 3 -o "$tmp" "$1" || { rm -f "$tmp"; return 1; }
  printf '%s' "$tmp"
}

# ---------------------------------------------------------------------------
# APT
# ---------------------------------------------------------------------------
apt_installed() { dpkg-query -W -f='${Status} ${Version}' "$1" 2>/dev/null | awk '$3=="installed"{print $4}'; }
apt_candidate() { apt-cache policy "$1" 2>/dev/null | awk '/Candidate:/{print $2}'; }

st_apt_group() { # id pacotes...
  local id="$1"; shift
  local missing=() outdated=() newer=() p inst cand
  for p in "$@"; do
    inst="$(apt_installed "$p")"
    cand="$(apt_candidate "$p")"
    if [[ -z $inst ]]; then
      missing+=("$p")
    elif [[ -n $cand && $cand != "(none)" ]] && ver_lt "$inst" "$cand"; then
      outdated+=("$p")
      newer+=("$p $cand")
    fi
  done
  APT_TODO[$id]="${missing[*]} ${outdated[*]}"
  if (( ${#missing[@]} )); then
    set_state "$id" install "faltam: ${missing[*]}" "${outdated[*]:+atualizar: ${outdated[*]}}"
  elif (( ${#outdated[@]} )); then
    set_state "$id" update "desatualizados: ${outdated[*]}" "$(IFS=,; echo "${newer[*]}")"
  else
    set_state "$id" ok "todos instalados" ""
  fi
}

apply_apt_group() { # id
  local -a pkgs
  read -r -a pkgs <<<"${APT_TODO[$1]}"
  (( ${#pkgs[@]} )) || return 0
  apt_install "${pkgs[@]}"
}

# ---------------------------------------------------------------------------
# Componentes: st_<id> calcula o estado; apply_<id> instala/atualiza.
# apply devolve 0 = ok, 1 = falha, 2 = ignorado pelo operador.
# ---------------------------------------------------------------------------
st_apt_base()       { st_apt_group apt_base "${APT_BASE[@]}"; }
apply_apt_base()    { apply_apt_group apt_base; }
st_apt_quality()    { st_apt_group apt_quality "${APT_QUALITY[@]}"; }
apply_apt_quality() { apply_apt_group apt_quality; }
st_jdk()            { st_apt_group jdk "$JDK_PKG"; }
apply_jdk()         { apply_apt_group jdk; }

gh_repo_configured() { grep -rqs 'cli.github.com/packages' /etc/apt/sources.list.d/ /etc/apt/sources.list 2>/dev/null; }

st_gh() {
  st_apt_group gh gh
  if ! gh_repo_configured; then
    APT_TODO[gh]="gh"
    [[ ${STATE[gh]} == ok ]] && set_state gh update "${CURRENT[gh]}" "repositório oficial cli.github.com"
  fi
}

apply_gh() {
  if ! gh_repo_configured; then
    ensure_sudo
    run $SUDO mkdir -p -m 755 /etc/apt/keyrings || return 1
    run bash -c "curl -fsSL https://cli.github.com/packages/githubcli-archive-keyring.gpg | $SUDO tee /etc/apt/keyrings/githubcli-archive-keyring.gpg >/dev/null" || return 1
    run $SUDO chmod go+r /etc/apt/keyrings/githubcli-archive-keyring.gpg || return 1
    run bash -c "echo \"deb [arch=\$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/githubcli-archive-keyring.gpg] https://cli.github.com/packages stable main\" | $SUDO tee /etc/apt/sources.list.d/github-cli.list >/dev/null" || return 1
    run $SUDO apt-get update -qq || return 1
  fi
  apt_install gh
}

# --- Flutter ---------------------------------------------------------------
detect_flutter_home() {
  [[ -x $FLUTTER_HOME/bin/flutter ]] && return 0
  if has flutter; then
    local real
    real="$(readlink -f "$(command -v flutter)")"
    if [[ $real == /snap/* ]]; then
      warn "Flutter via snap detectado. O script usa a instalação por git em $FLUTTER_HOME."
    else
      FLUTTER_HOME="$(dirname "$(dirname "$real")")"
    fi
  fi
}

flutter_version() {
  local f="$FLUTTER_HOME/bin/cache/flutter.version.json"
  if [[ -f $f ]]; then
    json_field frameworkVersion <"$f"
  else
    "$FLUTTER_HOME/bin/flutter" --version --machine 2>/dev/null | json_field frameworkVersion
  fi
}

st_flutter() {
  detect_flutter_home
  local cur=""
  [[ -x $FLUTTER_HOME/bin/flutter ]] && cur="$(flutter_version)"
  [[ -x $FLUTTER_HOME/bin/flutter && -z $cur ]] && cur="instalado"
  state_from_versions flutter "$cur" "$(latest_flutter)"
  [[ $cur == instalado ]] && STATE[flutter]=unknown
}

apply_flutter() {
  if [[ ! -x $FLUTTER_HOME/bin/flutter ]]; then
    if [[ -d $FLUTTER_HOME && -n $(ls -A "$FLUTTER_HOME" 2>/dev/null) ]]; then
      err "$FLUTTER_HOME existe e não contém um Flutter válido. Remova ou defina FLUTTER_HOME."
      return 1
    fi
    run mkdir -p "$(dirname "$FLUTTER_HOME")" || return 1
    run git clone -b stable https://github.com/flutter/flutter.git "$FLUTTER_HOME" || return 1
  else
    run "$FLUTTER_HOME/bin/flutter" upgrade || return 1
  fi
  refresh_path
  info "Primeira execução: o Flutter baixa o Dart SDK e artefatos (pode demorar)."
  run "$FLUTTER_HOME/bin/flutter" --version || return 1
  run "$FLUTTER_HOME/bin/flutter" precache --android
}

# --- Android SDK -------------------------------------------------------------
sdkmanager_bin() { printf '%s' "$ANDROID_HOME/cmdline-tools/latest/bin/sdkmanager"; }
avdmanager_bin() { printf '%s' "$ANDROID_HOME/cmdline-tools/latest/bin/avdmanager"; }

# Descobre no repositório oficial as versões estáveis mais recentes (sem
# beta/rc/canary). Roda uma vez, fora de subshell. Sobrescreva por variável.
ANDROID_PLATFORM="${ANDROID_PLATFORM:-}"
ANDROID_BUILD_TOOLS="${ANDROID_BUILD_TOOLS:-}"
ANDROID_SYSIMG="${ANDROID_SYSIMG:-}"
ANDROID_CMDLINE_BUILD="${ANDROID_CMDLINE_BUILD:-}"
ANDROID_PREFETCHED=0

android_prefetch() {
  (( ANDROID_PREFETCHED )) && return 0
  ANDROID_PREFETCHED=1
  local repo sysimg
  repo="$(http_get https://dl.google.com/android/repository/repository2-3.xml 2>/dev/null)"
  sysimg="$(http_get https://dl.google.com/android/repository/sys-img/google_apis_playstore/sys-img2-3.xml 2>/dev/null)"
  [[ -n $ANDROID_PLATFORM ]] || ANDROID_PLATFORM="$(grep -oE 'path="platforms;android-[0-9]+(\.[0-9]+)?"' <<<"$repo" \
    | cut -d'"' -f2 | sort -V | tail -n1)"
  [[ -n $ANDROID_BUILD_TOOLS ]] || ANDROID_BUILD_TOOLS="$(grep -oE 'path="build-tools;[0-9]+\.[0-9]+\.[0-9]+"' <<<"$repo" \
    | cut -d'"' -f2 | sort -V | tail -n1)"
  [[ -n $ANDROID_CMDLINE_BUILD ]] || ANDROID_CMDLINE_BUILD="$(grep -oE 'commandlinetools-linux-[0-9]+_latest\.zip' <<<"$repo" \
    | grep -oE '[0-9]+' | sort -n | tail -n1)"
  # Imagem com Google Play: necessária para o ARCore no emulador.
  [[ -n $ANDROID_SYSIMG ]] || ANDROID_SYSIMG="$(grep -oE 'path="system-images;android-[0-9]+(\.[0-9]+)?;google_apis_playstore(_ps16k)?;x86_64"' <<<"$sysimg" \
    | cut -d'"' -f2 | sort -V | tail -n1)"
  : "${ANDROID_PLATFORM:=platforms;android-36}"
  : "${ANDROID_BUILD_TOOLS:=build-tools;36.0.0}"
  : "${ANDROID_CMDLINE_BUILD:=$ANDROID_CMDLINE_FALLBACK_BUILD}"
  : "${ANDROID_SYSIMG:=system-images;android-36;google_apis_playstore;x86_64}"
}

# Pacote sdkmanager → diretório dentro do SDK ("a;b;c" → "a/b/c").
android_pkg_dir() { printf '%s/%s' "$ANDROID_HOME" "${1//;//}"; }

android_missing_pkgs() {
  local p missing=()
  for p in platform-tools "$ANDROID_PLATFORM" "$ANDROID_BUILD_TOOLS"; do
    [[ -d $(android_pkg_dir "$p") ]] || missing+=("$p")
  done
  printf '%s\n' "${missing[@]}"
}

st_android() {
  android_prefetch
  local sdkm updates missing
  sdkm="$(sdkmanager_bin)"
  if [[ ! -x $sdkm ]]; then
    set_state android install "ausente" "cmdline-tools, platform-tools, ${ANDROID_PLATFORM#*;}, ${ANDROID_BUILD_TOOLS}"
    return
  fi
  missing="$(android_missing_pkgs | tr '\n' ' ')"
  if [[ -n ${missing// /} ]]; then
    set_state android install "faltam: $missing" "$missing"
    return
  fi
  if ! has java; then
    set_state android unknown "instalado" "Java necessário para checar"
    return
  fi
  updates="$("$sdkm" --list 2>/dev/null | awk '
    /^Available Updates:/ {f=1; next}
    f && /\|/ && $1 != "ID" && $1 !~ /^-+$/ {n++}
    END {print n+0}')"
  if (( updates > 0 )); then
    set_state android update "instalado" "$updates pacote(s) com atualização"
  else
    set_state android ok "instalado (${ANDROID_PLATFORM#*;})" ""
  fi
}

apply_android() {
  android_prefetch
  local sdkm tmp
  sdkm="$(sdkmanager_bin)"
  if ! has java && (( ! DRY_RUN )); then
    err "Java não encontrado. Instale o componente 'jdk' antes."
    return 1
  fi
  if [[ ! -x $sdkm ]]; then
    tmp="$(mktemp -d)"
    run curl -fL --retry 3 -o "$tmp/cmdline-tools.zip" \
      "https://dl.google.com/android/repository/commandlinetools-linux-${ANDROID_CMDLINE_BUILD}_latest.zip" || return 1
    run unzip -q "$tmp/cmdline-tools.zip" -d "$tmp" || return 1
    run mkdir -p "$ANDROID_HOME/cmdline-tools" || return 1
    run mv "$tmp/cmdline-tools" "$ANDROID_HOME/cmdline-tools/latest" || return 1
    rm -rf "$tmp"
  fi
  refresh_path
  info "As licenças do Android SDK precisam ser lidas e aceitas por você (digite y em cada uma)."
  run "$sdkm" --licenses || warn "Licenças não aceitas: a instalação de pacotes pode falhar."
  # NDK e CMake não são instalados aqui: o Gradle baixa a versão exata que o
  # Flutter pede (flutter.ndkVersion) no primeiro build, com as licenças aceitas.
  run "$sdkm" --install "platform-tools" "$ANDROID_PLATFORM" "$ANDROID_BUILD_TOOLS" || return 1
  run "$sdkm" --update || return 1
}

# --- Emulador Android + AVD --------------------------------------------------
avd_name() { local api="${ANDROID_SYSIMG#system-images;android-}"; api="${api%%;*}"; printf 'footprint_api%s' "${api//./_}"; }

st_android_emulator() {
  android_prefetch
  if [[ ! -e /dev/kvm ]]; then
    set_state android_emulator blocked "sem /dev/kvm" "sem aceleração por hardware"
    return
  fi
  local missing=()
  [[ -x $ANDROID_HOME/emulator/emulator ]] || missing+=(emulator)
  [[ -d $(android_pkg_dir "$ANDROID_SYSIMG") ]] || missing+=("imagem ${ANDROID_SYSIMG#system-images;}")
  [[ -f $HOME/.android/avd/$(avd_name).ini ]] || missing+=("AVD $(avd_name)")
  if (( ${#missing[@]} )); then
    set_state android_emulator install "faltam: ${missing[*]}" "${missing[*]}"
  else
    set_state android_emulator ok "AVD $(avd_name)" ""
  fi
}

apply_android_emulator() {
  android_prefetch
  local sdkm avdm
  sdkm="$(sdkmanager_bin)"; avdm="$(avdmanager_bin)"
  if [[ ! -x $sdkm ]] && (( ! DRY_RUN )); then
    err "Android SDK ausente. Instale o componente 'android' antes."
    return 1
  fi
  if [[ ! -w /dev/kvm ]]; then
    warn "Sem permissão de escrita em /dev/kvm."
    if ask_yn "Adicionar $USER ao grupo kvm (vale após novo login)?" s; then
      ensure_sudo
      run $SUDO usermod -aG kvm "$USER" || warn "Falha ao alterar o grupo."
    fi
  fi
  run "$sdkm" --install "emulator" "$ANDROID_SYSIMG" || return 1
  if [[ ! -f $HOME/.android/avd/$(avd_name).ini ]]; then
    # "no" responde à pergunta sobre perfil de hardware personalizado.
    run bash -c "echo no | '$avdm' create avd --name '$(avd_name)' --package '$ANDROID_SYSIMG'" || return 1
  fi
  (( IS_WSL )) && info "WSL: o emulador abre via WSLg. Rode: emulator -avd $(avd_name)"
  return 0
}

# --- Ferramentas Dart globais ------------------------------------------------
st_dart_tools() {
  local dart="$FLUTTER_HOME/bin/dart" cur=""
  if [[ ! -x $dart ]]; then
    set_state dart_tools install "ausente (requer Flutter)" "coverage"
    return
  fi
  cur="$("$dart" pub global list 2>/dev/null | awk '$1=="coverage"{print $2}')"
  state_from_versions dart_tools "$cur" "$(latest_pubdev coverage)"
}

apply_dart_tools() {
  local dart="$FLUTTER_HOME/bin/dart"
  if [[ ! -x $dart ]] && (( ! DRY_RUN )); then err "Dart não encontrado (instale o Flutter)."; return 1; fi
  run "$dart" pub global activate coverage || return 1
  refresh_path
}

# --- Claude Code -------------------------------------------------------------
st_claude() {
  local cur=""
  has claude && cur="$(claude --version 2>/dev/null | semver)"
  state_from_versions claude "$cur" "$(latest_npm @anthropic-ai/claude-code)"
}

apply_claude() {
  if has claude; then
    run claude update
  else
    local tmp
    tmp="$(download_to_tmp https://claude.ai/install.sh)" || return 1
    run bash "$tmp"; local rc=$?
    rm -f "$tmp"; refresh_path; return $rc
  fi
}

# --- GitHub Copilot CLI ------------------------------------------------------
st_copilot() {
  local cur=""
  has copilot && cur="$(copilot --version 2>/dev/null | semver)"
  state_from_versions copilot "$cur" "$(latest_npm @github/copilot)"
}

apply_copilot() {
  if has copilot; then
    run copilot update
  else
    local tmp
    tmp="$(download_to_tmp https://gh.io/copilot-install)" || return 1
    run bash "$tmp"; local rc=$?
    rm -f "$tmp"; refresh_path; return $rc
  fi
}

# --- JFrog Boost -------------------------------------------------------------
boost_terms_accepted() { grep -qs '^accept_terms = "yes"' "$HOME/.boost/config.toml"; }

# Pede consentimento aos termos do Boost. Devolve 0 se aceitos.
boost_consent() {
  boost_terms_accepted && return 0
  (( BOOST_TERMS_FLAG )) && return 0
  info "O JFrog Boost exige aceitar o Online Preview Agreement e o Privacy Notice:"
  info "  https://boost.jfrog.com/preview-agreement/"
  if (( ! HAS_TTY )); then
    warn "Sem terminal interativo: use --accept-boost-terms para aceitar."
    return 1
  fi
  ask_yn "Você leu e aceita esses termos?" n
}

st_boost() {
  local cur=""
  has boost && cur="$(boost version 2>/dev/null | semver)"
  state_from_versions boost "$cur" "$(latest_gh_tag jfrog/boost)"
}

apply_boost() {
  if ! boost_consent; then
    warn "JFrog Boost ignorado: termos não aceitos."
    return 2
  fi
  # O instalador oficial roda 'boost init --accept-terms' quando ~/.local/bin já
  # está no PATH; por isso o consentimento é pedido antes.
  local tmp rc
  tmp="$(download_to_tmp https://boost.jfrog.com/install.sh)" || return 1
  run bash "$tmp"; rc=$?
  rm -f "$tmp"; refresh_path
  return $rc
}

# --- VS Code -----------------------------------------------------------------
VSCODE_MISSING=()

st_vscode() {
  VSCODE_MISSING=()
  if ! has code; then
    set_state vscode blocked "comando 'code' não encontrado" "instale o VS Code e abra-o uma vez"
    return
  fi
  local installed ext
  installed="$(code --list-extensions 2>/dev/null | tr '[:upper:]' '[:lower:]')"
  for ext in "${VSCODE_EXTENSIONS[@]}"; do
    grep -qx "${ext,,}" <<<"$installed" || VSCODE_MISSING+=("$ext")
  done
  if (( ${#VSCODE_MISSING[@]} )); then
    set_state vscode install "faltam ${#VSCODE_MISSING[@]} de ${#VSCODE_EXTENSIONS[@]}" "${VSCODE_MISSING[*]}"
  else
    set_state vscode ok "todas instaladas" "atualizadas pelo próprio VS Code"
  fi
}

apply_vscode() {
  local ext rc=0
  for ext in "${VSCODE_MISSING[@]}"; do
    run code --install-extension "$ext" || { warn "Falha ao instalar $ext"; rc=1; }
  done
  return $rc
}

# --- ezdxf -------------------------------------------------------------------
st_ezdxf() {
  local cur=""
  has pipx && cur="$(pipx list --short 2>/dev/null | awk '$1=="ezdxf"{print $2}')"
  state_from_versions ezdxf "$cur" "$(latest_pypi ezdxf)"
}

apply_ezdxf() {
  has pipx || apt_install pipx || return 1
  if pipx list --short 2>/dev/null | grep -q '^ezdxf '; then
    run pipx upgrade ezdxf || return 1
  else
    run pipx install ezdxf || return 1
  fi
  run pipx ensurepath >/dev/null
  refresh_path
}

# ---------------------------------------------------------------------------
# Pré-flight
# ---------------------------------------------------------------------------
action_label() {
  local id="$1"
  case "${STATE[$id]}" in
    install) printf '%s' "${C_Y}instalar${C_0}" ;;
    update)  printf '%s' "${C_Y}atualizar → ${TARGET[$id]}${C_0}" ;;
    unknown) printf '%s' "${C_Y}verificar/atualizar${C_0}" ;;
    ok)      printf '%s' "${C_G}nada a fazer${C_0}" ;;
    blocked) printf '%s' "${C_R}indisponível: ${TARGET[$id]}${C_0}" ;;
    *)       printf '%s' "?" ;;
  esac
}

preflight() {
  section "Pré-flight"
  [[ $(uname -s) == Linux ]] || die "Este script suporta apenas Linux (Ubuntu/Debian, inclusive WSL2)."
  has apt-get || die "apt-get não encontrado: suportado apenas Ubuntu/Debian."
  # shellcheck disable=SC1091
  [[ -r /etc/os-release ]] && . /etc/os-release
  info "Sistema: ${PRETTY_NAME:-Linux} ($(uname -m))"
  if grep -qi microsoft /proc/version 2>/dev/null; then
    IS_WSL=1
    info "WSL2 detectado. Build iOS indisponível; emulador Android e USB exigem passos extras (ver .md)."
  fi
  [[ $(uname -m) == x86_64 ]] || warn "Arquitetura $(uname -m): Android SDK e emulador têm suporte limitado fora de x86_64."

  if [[ $EUID -eq 0 ]]; then
    warn "Rodando como root: Flutter e configurações irão para /root."
    ask_yn "Continuar mesmo assim?" n || exit 1
  else
    has sudo || die "sudo não encontrado."
    SUDO="sudo"
  fi

  curl -fsSI --max-time 10 https://github.com -o /dev/null || die "Sem acesso à internet (github.com)."
  ok "Internet OK"

  local free_gb
  free_gb="$(df -Pk "$HOME" | awk 'NR==2{print int($4/1024/1024)}')"
  if (( free_gb < 10 )); then
    warn "Pouco espaço livre em $HOME: ${free_gb} GB (recomendado ≥ 10 GB para Flutter + Android SDK)."
  else
    ok "Espaço livre em $HOME: ${free_gb} GB"
  fi
  has python3 || warn "python3 ausente: não será possível consultar as versões mais recentes."

  if (( DRY_RUN )); then
    info "Dry-run: índice do apt não será atualizado (versões candidatas podem estar defasadas)."
  elif ask_yn "Atualizar o índice de pacotes (sudo apt-get update) para comparar versões?" s; then
    ensure_sudo
    run $SUDO apt-get update -qq || warn "apt-get update falhou; seguindo com o índice atual."
  fi

  refresh_path
  info "Verificando componentes (consulta versões na internet)…"
  local id
  for id in "${COMPONENTS[@]}"; do
    printf '  %s… ' "${NAME[$id]}"
    "st_$id"
    printf '%s\n' "$(action_label "$id")"
  done

  section "Plano"
  printf '%s%-3s %s %s %s%s\n' "$C_BOLD" "#" "$(pad Componente 44)" "$(pad 'Situação atual' 34)" "Ação" "$C_0"
  local n=0
  for id in "${COMPONENTS[@]}"; do
    n=$((n + 1))
    printf '%-3s %s %s %s\n' "$n" "$(pad "${NAME[$id]}" 44)" "$(pad "${CURRENT[$id]}" 34)" "$(action_label "$id")"
  done
}

select_actions() {
  local pending=() id choice
  for id in "${COMPONENTS[@]}"; do
    [[ ${STATE[$id]} =~ ^(install|update|unknown)$ ]] && pending+=("$id")
  done
  if (( ${#pending[@]} == 0 )); then
    ok "Tudo instalado e atualizado."
    return
  fi
  echo
  if (( AUTO )); then
    info "Modo automático (--auto): ${#pending[@]} item(ns) serão processados."
    SELECTED=("${pending[@]}")
    return
  fi
  (( HAS_TTY )) || die "Sem terminal interativo. Use --auto (e --accept-boost-terms, se aplicável)."
  echo "Há ${#pending[@]} item(ns) para instalar ou atualizar. Como deseja prosseguir?"
  echo "  [a] Automático — processar todos os itens pendentes"
  echo "  [u] Um a um   — confirmar cada item"
  echo "  [s] Sair      — não alterar nada"
  while true; do
    read -r -p "Escolha [a/u/s]: " choice </dev/tty || exit 1
    case "${choice,,}" in
      a) SELECTED=("${pending[@]}"); break ;;
      u)
        for id in "${pending[@]}"; do
          if ask_yn "  ${NAME[$id]}: ${CURRENT[$id]} → $(action_label "$id")?" s; then
            SELECTED+=("$id")
          fi
        done
        break ;;
      s) info "Nada foi alterado."; exit 0 ;;
    esac
  done
}

install_selected() {
  (( ${#SELECTED[@]} )) || return 0
  section "Instalação / atualização"
  local id rc
  for id in "${SELECTED[@]}"; do
    printf '\n%s▶ %s%s\n' "$C_BOLD" "${NAME[$id]}" "$C_0"
    "apply_$id"; rc=$?
    case $rc in
      0) RESULT[$id]=ok;   ok "${NAME[$id]}: concluído" ;;
      2) RESULT[$id]=skip; warn "${NAME[$id]}: ignorado" ;;
      *) RESULT[$id]=fail; err "${NAME[$id]}: falhou (código $rc). Detalhes em $LOG_FILE" ;;
    esac
  done
}

# ---------------------------------------------------------------------------
# Configuração
# ---------------------------------------------------------------------------
readonly RC_BEGIN="# >>> footprint-dev >>>"
readonly RC_END="# <<< footprint-dev <<<"

shell_block() {
  printf '%s\n' "$RC_BEGIN"
  printf '%s\n' "# Gerado por scripts/install-prereq-dev.sh (FootPrint). Substituído a cada execução."
  printf 'export FLUTTER_HOME="%s"\n' "$FLUTTER_HOME"
  printf 'export ANDROID_HOME="%s"\n' "$ANDROID_HOME"
  printf '%s\n' 'export ANDROID_SDK_ROOT="$ANDROID_HOME"'
  printf '%s\n' 'for _d in "$HOME/.local/bin" "$FLUTTER_HOME/bin" "$HOME/.pub-cache/bin" "$ANDROID_HOME/cmdline-tools/latest/bin" "$ANDROID_HOME/platform-tools"; do'
  printf '%s\n' '  case ":$PATH:" in *":$_d:"*) ;; *) [ -d "$_d" ] && PATH="$_d:$PATH" ;; esac'
  printf '%s\n' 'done; unset _d; export PATH'
  printf '%s\n' "$RC_END"
}

cfg_shell() {
  [[ -d $FLUTTER_HOME || -d $ANDROID_HOME ]] || return 0
  echo "Bloco de variáveis para o shell:"
  shell_block | sed 's/^/    /'
  ask_yn "Gravar (ou substituir) esse bloco em ~/.bashrc e ~/.zshrc (se existir)?" s || return 0
  local rc tmp
  for rc in "$HOME/.bashrc" "$HOME/.zshrc"; do
    [[ $rc == "$HOME/.zshrc" && ! -f $rc ]] && continue
    if (( DRY_RUN )); then printf '  %s+ atualizar bloco em %s%s\n' "$C_D" "$rc" "$C_0"; continue; fi
    touch "$rc"
    tmp="$(mktemp)"
    # Remove o bloco atual e o legado (nome provisório "plotwalk-dev").
    sed -e "/^${RC_BEGIN}\$/,/^${RC_END}\$/d" \
        -e '/^# >>> plotwalk-dev >>>$/,/^# <<< plotwalk-dev <<<$/d' "$rc" >"$tmp"
    shell_block >>"$tmp"
    cat "$tmp" >"$rc"
    rm -f "$tmp"
    ok "Atualizado: $rc"
  done
  info "Abra um novo terminal (ou rode: source ~/.bashrc) para carregar o PATH."
}

cfg_git() {
  has git || return 0
  local name email value
  name="$(git config --global user.name || true)"
  email="$(git config --global user.email || true)"
  if [[ -z $name ]] || ask_yn "git user.name atual: '$name'. Alterar?" n; then
    value="$(ask_input "Nome para os commits (git user.name)" "$name")"
    [[ -n $value ]] && run git config --global user.name "$value"
  fi
  if [[ -z $email ]] || ask_yn "git user.email atual: '$email'. Alterar?" n; then
    value="$(ask_input "E-mail para os commits (git user.email)" "$email")"
    [[ -n $value ]] && run git config --global user.email "$value"
  fi
  if [[ $(git config --global init.defaultBranch) != main ]]; then
    if ask_yn "Definir 'main' como branch padrão em novos repositórios?" s; then
      run git config --global init.defaultBranch main
    fi
  fi
  if (( IS_WSL )) && [[ $(git config --global core.autocrlf) != input ]]; then
    if ask_yn "Usar core.autocrlf=input (evita finais de linha CRLF vindos do Windows)?" s; then
      run git config --global core.autocrlf input
    fi
  fi
}

cfg_gh() {
  has gh || return 0
  if gh auth status >/dev/null 2>&1; then
    ok "GitHub CLI autenticado como $(gh api user -q .login 2>/dev/null || echo '?')"
  elif ask_yn "Autenticar no GitHub agora (gh auth login)?" s; then
    run gh auth login || warn "Autenticação não concluída. Rode depois: gh auth login"
  fi
  if gh auth status >/dev/null 2>&1 && ask_yn "Usar o gh como gerenciador de credenciais do git (gh auth setup-git)?" s; then
    run gh auth setup-git
  fi
}

cfg_flutter() {
  local flutter="$FLUTTER_HOME/bin/flutter" dart="$FLUTTER_HOME/bin/dart"
  [[ -x $flutter ]] || return 0
  if ask_yn "Desativar o envio de analytics do Flutter e do Dart (recomendado)?" s; then
    run "$flutter" config --no-analytics
    run "$dart" --disable-analytics
  fi
  if [[ -d $ANDROID_HOME ]]; then
    run "$flutter" config --android-sdk "$ANDROID_HOME"
  fi
  local jdk_dir=""
  has javac && jdk_dir="$(dirname "$(dirname "$(readlink -f "$(command -v javac)")")")"
  if [[ -n $jdk_dir ]]; then
    info "JDK detectado: $jdk_dir"
    if ask_yn "Fixar esse JDK para os builds Android do Flutter (flutter config --jdk-dir)?" s; then
      run "$flutter" config --jdk-dir "$jdk_dir"
    fi
  fi
  if ask_yn "Desativar plataformas que o projeto não usa (web e desktop)?" s; then
    run "$flutter" config --no-enable-web --no-enable-linux-desktop \
      --no-enable-windows-desktop --no-enable-macos-desktop \
      || warn "Algumas opções não foram aceitas por esta versão do Flutter."
  fi
  if [[ -x $(sdkmanager_bin) ]] && ask_yn "Revisar licenças pendentes do Android (flutter doctor --android-licenses)?" n; then
    run "$flutter" doctor --android-licenses
  fi
}

cfg_boost() {
  has boost || return 0
  local flags=()
  if ! boost_consent; then
    warn "Boost não configurado: termos não aceitos."
    return 0
  fi
  if ask_yn "Integrar o Boost ao Claude Code (CLI e extensão do VS Code)?" s; then flags+=(--claude); fi
  if ask_yn "Integrar o Boost ao GitHub Copilot (VS Code e Copilot CLI)?" s; then flags+=(--copilot); fi
  if (( ${#flags[@]} == 0 )); then
    info "Nenhuma integração escolhida para o Boost."
    return 0
  fi
  if ask_yn "Desativar a telemetria do Boost?" s; then flags+=(--no-telemetry); fi
  run boost init "${flags[@]}" --accept-terms || { warn "boost init falhou."; return 0; }
  info "Reinicie o VS Code (e sessões abertas do Claude Code/Copilot) para carregar os hooks."
}

cfg_ai_clis() {
  if has claude; then
    info "Claude Code: se ainda não fez login, rode 'claude' e use /login."
  fi
  if has copilot; then
    info "Copilot CLI: se ainda não fez login, rode 'copilot' e use /login."
  fi
}

cfg_project() {
  local flutter="$FLUTTER_HOME/bin/flutter"
  [[ -x $flutter && -f $REPO_ROOT/pubspec.yaml ]] || return 0
  if ask_yn "Baixar as dependências do projeto e gerar código (flutter pub get + build_runner)?" s; then
    (cd "$REPO_ROOT" && run "$flutter" pub get) || { warn "flutter pub get falhou."; return 0; }
    if [[ -d $REPO_ROOT/apps/mobile ]]; then
      (cd "$REPO_ROOT/apps/mobile" && run "$FLUTTER_HOME/bin/dart" run build_runner build --delete-conflicting-outputs) \
        || warn "build_runner falhou."
    fi
  fi
}

configure() {
  section "Configuração"
  cfg_shell
  cfg_git
  cfg_gh
  cfg_flutter
  cfg_boost
  cfg_ai_clis
  cfg_project
}

# ---------------------------------------------------------------------------
# Testes de funcionamento
# ---------------------------------------------------------------------------
t_run() { # nível(fail|warn) rótulo comando...
  local level="$1" label="$2"; shift 2
  if (( DRY_RUN )); then printf '  %s+ [teste] %s%s\n' "$C_D" "$*" "$C_0"; return 0; fi
  local out rc
  out="$("$@" 2>&1)"; rc=$?
  out="$(printf '%s' "$out" | grep -v '^\s*$' | head -n1 | cut -c1-70)"
  if (( rc == 0 )); then
    TEST_OK=$((TEST_OK + 1));   printf ' %s✔%s %-30s %s\n' "$C_G" "$C_0" "$label" "$out"
  elif [[ $level == warn ]]; then
    TEST_WARN=$((TEST_WARN + 1)); printf ' %s⚠%s %-30s %s\n' "$C_Y" "$C_0" "$label" "$out"
  else
    TEST_FAIL=$((TEST_FAIL + 1)); printf ' %s✘%s %-30s %s\n' "$C_R" "$C_0" "$label" "$out"
  fi
  log "TEST  $label rc=$rc $out"
}

level_of() { in_list "$1" "${REQUIRED_COMPONENTS[@]}" && echo fail || echo warn; }

run_tests() {
  section "Testes de funcionamento"
  refresh_path
  local L ext installed
  L="$(level_of apt_base)"
  t_run "$L" "curl (HTTPS pub.dev)" curl -fsSI --max-time 15 https://pub.dev -o /dev/null
  t_run "$L" "jq" bash -c 'echo "{\"ok\":true}" | jq -e .ok'
  t_run "$L" "git" git --version
  t_run "$L" "unzip" unzip -v

  L="$(level_of gh)"
  t_run "$L" "gh" gh --version
  t_run warn "gh autenticado" gh auth status

  t_run "$(level_of jdk)" "java" java -version

  L="$(level_of flutter)"
  t_run "$L" "flutter" flutter --version
  t_run "$L" "dart" dart --version

  L="$(level_of android)"
  android_prefetch
  t_run "$L" "sdkmanager" sdkmanager --version
  t_run "$L" "adb" adb version
  t_run "$L" "android: ${ANDROID_PLATFORM#*;}" test -d "$(android_pkg_dir "$ANDROID_PLATFORM")"
  t_run "$L" "android: ${ANDROID_BUILD_TOOLS}" test -d "$(android_pkg_dir "$ANDROID_BUILD_TOOLS")"
  t_run warn "flutter doctor: Android OK" bash -c 'flutter doctor 2>&1 | grep -q "\[✓\] Android toolchain"'
  L="$(level_of android_emulator)"
  t_run "$L" "emulator" "$ANDROID_HOME/emulator/emulator" -version
  t_run "$L" "AVD $(avd_name)" test -f "$HOME/.android/avd/$(avd_name).ini"
  t_run "$(level_of dart_tools)" "coverage (dart global)" bash -c 'dart pub global list | grep "^coverage "'

  t_run "$(level_of claude)" "claude" claude --version
  t_run "$(level_of copilot)" "copilot" copilot --version

  L="$(level_of boost)"
  t_run "$L" "boost" boost version
  t_run warn "boost doctor" boost doctor

  if has code; then
    installed="$(code --list-extensions 2>/dev/null | tr '[:upper:]' '[:lower:]')"
    for ext in "${VSCODE_EXTENSIONS[@]}"; do
      t_run warn "vscode: $ext" grep -qx "${ext,,}" <<<"$installed"
    done
  else
    t_run warn "vscode (code)" false
  fi

  L="$(level_of apt_quality)"
  t_run "$L" "shellcheck" shellcheck --version
  t_run "$L" "lcov" lcov --version
  t_run "$L" "ripgrep" rg --version
  t_run "$(level_of ezdxf)" "ezdxf (pipx)" bash -c 'pipx list --short | grep "^ezdxf "'

  if has shellcheck; then
    t_run warn "shellcheck deste script" shellcheck "$SCRIPT_DIR/install-prereq-dev.sh"
  fi

  if has flutter && (( ! DRY_RUN )); then
    echo
    info "flutter doctor (iOS/Xcode sempre aparece como ausente fora do macOS):"
    flutter doctor || true
  fi

  if has flutter && [[ -f $REPO_ROOT/pubspec.yaml ]]; then
    echo
    if ask_yn "Rodar a verificação do projeto (pub get, código gerado, analyze, testes)?" s; then
      t_run fail "projeto: flutter pub get" bash -c "cd '$REPO_ROOT' && flutter pub get"
      if [[ -d $REPO_ROOT/apps/mobile ]]; then
        t_run fail "projeto: build_runner" bash -c "cd '$REPO_ROOT/apps/mobile' && dart run build_runner build --delete-conflicting-outputs"
      fi
      t_run fail "projeto: analyze" bash -c "cd '$REPO_ROOT' && flutter analyze --fatal-infos"
      t_run fail "projeto: fronteiras" "$REPO_ROOT/tool/check_boundaries.sh"
      local pkg
      for pkg in footprint_geometry footprint_sensors; do
        [[ -d $REPO_ROOT/packages/$pkg ]] || continue
        t_run fail "projeto: testes $pkg" bash -c "cd '$REPO_ROOT' && dart test packages/$pkg"
      done
      for pkg in packages/footprint_render apps/mobile; do
        [[ -d $REPO_ROOT/$pkg ]] || continue
        t_run fail "projeto: testes $pkg" bash -c "cd '$REPO_ROOT/$pkg' && flutter test"
      done
    fi
  fi
}

# ---------------------------------------------------------------------------
# Resumo, ajuda, argumentos
# ---------------------------------------------------------------------------
summary() {
  section "Resumo"
  local id
  if (( ${#SELECTED[@]} )); then
    for id in "${SELECTED[@]}"; do
      case "${RESULT[$id]:-}" in
        ok)   ok   "${NAME[$id]}" ;;
        skip) warn "${NAME[$id]} (ignorado)" ;;
        *)    err  "${NAME[$id]} (falhou)" ;;
      esac
    done
  fi
  (( NO_TEST || DRY_RUN )) || printf 'Testes: %s%d ok%s, %s%d aviso(s)%s, %s%d falha(s)%s\n' \
    "$C_G" "$TEST_OK" "$C_0" "$C_Y" "$TEST_WARN" "$C_0" "$C_R" "$TEST_FAIL" "$C_0"
  info "Log completo: $LOG_FILE"
  (( IS_WSL )) && info "WSL: para rodar em aparelho Android, veja a seção 'WSL2' em scripts/install-prereq-dev.md."
  local failed=0
  for id in "${SELECTED[@]}"; do [[ ${RESULT[$id]:-} == fail ]] && failed=1; done
  (( failed || TEST_FAIL > 0 )) && return 1
  return 0
}

usage() {
  cat <<EOF
install-prereq-dev.sh v$SCRIPT_VERSION — pré-requisitos de desenvolvimento do FootPrint

Uso: scripts/install-prereq-dev.sh [opções]

  -y, --auto              instala/atualiza tudo o que estiver pendente sem perguntar item a item
  -n, --dry-run           mostra o que seria feito, sem alterar nada
      --only a,b,c        limita aos componentes informados (ver --list)
      --list              lista os componentes disponíveis
      --no-config         pula a etapa de configuração
      --no-test           pula os testes de funcionamento
      --accept-boost-terms  aceita os termos do JFrog Boost (uso não interativo)
  -h, --help              mostra esta ajuda

Variáveis: FLUTTER_HOME (padrão ~/development/flutter), ANDROID_HOME (padrão ~/Android/Sdk)
Documentação: scripts/install-prereq-dev.md
EOF
}

parse_args() {
  while (( $# )); do
    case "$1" in
      -y|--auto) AUTO=1 ;;
      -n|--dry-run) DRY_RUN=1 ;;
      --only) ONLY="${2:-}"; shift ;;
      --only=*) ONLY="${1#*=}" ;;
      --no-config) NO_CONFIG=1 ;;
      --no-test) NO_TEST=1 ;;
      --accept-boost-terms) BOOST_TERMS_FLAG=1 ;;
      --list)
        local id
        for id in "${ALL_COMPONENTS[@]}"; do printf '%-12s %s\n' "$id" "${NAME[$id]}"; done
        exit 0 ;;
      -h|--help) usage; exit 0 ;;
      *) usage; die "Opção desconhecida: $1" ;;
    esac
    shift
  done
  if [[ -n $ONLY ]]; then
    local id
    IFS=',' read -r -a COMPONENTS <<<"$ONLY"
    for id in "${COMPONENTS[@]}"; do
      in_list "$id" "${ALL_COMPONENTS[@]}" || die "Componente desconhecido: $id (use --list)"
    done
  else
    COMPONENTS=("${ALL_COMPONENTS[@]}")
  fi
  if { : </dev/tty; } 2>/dev/null; then HAS_TTY=1; fi
}

main() {
  parse_args "$@"
  printf '%sFootPrint — pré-requisitos de desenvolvimento v%s%s\n' "$C_BOLD" "$SCRIPT_VERSION" "$C_0"
  (( DRY_RUN )) && warn "Modo dry-run: nenhuma alteração será feita."
  log "start args=$* dry_run=$DRY_RUN auto=$AUTO"
  preflight
  select_actions
  install_selected
  (( NO_CONFIG )) || configure
  (( NO_TEST )) || run_tests
  summary
}

main "$@"
