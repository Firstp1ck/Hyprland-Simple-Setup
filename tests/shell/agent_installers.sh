#!/usr/bin/env bash
set -euo pipefail

# shellcheck source=tests/shell/roles_testlib.sh
source "$(dirname -- "${BASH_SOURCE[0]}")/roles_testlib.sh"

fixture=$(mktemp -d)
trap 'rm -rf -- "$fixture"' EXIT
setup_role_fixture "$fixture"
set_role_defaults

bin="$fixture/agent-bin"
mkdir -p "$bin" "$fixture/run-tmp"
for command in env readlink tail tar gzip bzip2 unzip openssl; do
  ln -s "$(command -v "$command")" "$bin/$command"
done
ln -s /bin/bash "$bin/bash"
ln -s "${HSS_TEST_INSTALLER_SH:-/bin/sh}" "$bin/sh"

cat > "$bin/id" <<'STUB'
#!/bin/bash
if [[ -f $HOME/root-mode ]]; then
  [[ ${1:-} == -u ]] && printf '0\n' || printf 'root\n'
elif [[ ${1:-} == -u ]]; then
  printf '1000\n'
else
  printf 'fixture-user\n'
fi
STUB
cat > "$bin/node" <<'STUB'
#!/bin/bash
[[ ! -f $HOME/old-node ]]
STUB
cat > "$bin/npm" <<'STUB'
#!/bin/bash
exit 0
STUB
cat > "$bin/setsid" <<'STUB'
#!/bin/bash
printf 'setsid' >> "$HOME/runner.log"
printf ' <%s>' "$@" >> "$HOME/runner.log"
printf '\n' >> "$HOME/runner.log"
[[ ${1:-} != --wait ]] || shift
exec "$@"
STUB
cat > "$bin/timeout" <<'STUB'
#!/bin/bash
printf 'timeout' >> "$HOME/runner.log"
printf ' <%s>' "$@" >> "$HOME/runner.log"
printf '\n' >> "$HOME/runner.log"
if [[ -f $HOME/timeout-mode ]]; then
  exit 124
fi
[[ ${1:-} != --kill-after=10s ]] || shift
[[ ${1:-} != 600s ]] || shift
exec "$@"
STUB
cat > "$bin/curl" <<'STUB'
#!/bin/bash
set -euo pipefail
original=("$@")
if [[ -f $HOME/.curlrc && ${1:-} != --disable ]]; then
  printf 'mock curl loaded ambient configuration\n' >&2
  exit 93
fi
output=
url=
while (($#)); do
  case $1 in
    --output) output=$2; shift 2 ;;
    https://*) url=$1; shift ;;
    *) shift ;;
  esac
done
[[ -n $output && -n $url ]]
printf '%s\n' "$url" >> "$HOME/curl.log"
{
  printf 'curl'
  printf ' <%s>' "${original[@]}"
  printf ' <url=%s>\n' "$url"
} >> "$HOME/curl-argv.log"
case $url in
  https://pi.dev/install.sh) id=pi; executable=pi; destination="$HOME/.local/bin/pi" ;;
  https://opencode.ai/install) id=opencode; executable=opencode; destination="$HOME/.opencode/bin/opencode" ;;
  https://claude.ai/install.sh) id=claude-code; executable=claude; destination="$HOME/.local/bin/claude" ;;
  https://chatgpt.com/codex/install.sh) id=codex-cli; executable=codex; destination="$HOME/.local/bin/codex" ;;
  https://cursor.com/install) id=cursor-cli; executable=cursor-agent; destination="$HOME/.local/bin/cursor-agent" ;;
  https://antigravity.google/cli/install.sh) id=antigravity-cli; executable=agy; destination="$HOME/.local/bin/agy" ;;
  https://gh.io/copilot-install) id=copilot-cli; executable=copilot; destination="$HOME/.local/bin/copilot" ;;
  https://ampcode.com/install.sh) id=amp; executable=amp; destination="$HOME/.local/bin/amp" ;;
  https://app.factory.ai/cli) id=droid; executable=droid; destination="$HOME/.local/bin/droid" ;;
  https://cli.kiro.dev/install) id=kiro-cli; executable=kiro-cli; destination="$HOME/.local/bin/kiro-cli" ;;
  https://kilo.ai/cli/install) id=kilo; executable=kilo; destination="$HOME/.kilo/bin/kilo" ;;
  https://github.com/aaif-goose/goose/releases/download/stable/download_cli.sh) id=goose; executable=goose; destination="$HOME/.local/bin/goose" ;;
  https://omp.sh/install) id=omp; executable=omp; destination="$HOME/.local/bin/omp" ;;
  https://code.kimi.com/kimi-code/install.sh) id=kimi-code; executable=kimi; destination="$HOME/.kimi-code/bin/kimi" ;;
  *) exit 90 ;;
esac
# The runner invokes this fixture with either sh or bash, regardless of shebang.
/bin/cat > "$output" <<INSTALLER
#!/bin/sh
set -eu
{
  printf 'id=%s\\n' '$id'
  printf 'argv='
  printf '<%s>' "\$@"
  printf '\\nPATH=%s\\n' "\$PATH"
  printf 'NPM_CONFIG_PREFIX=%s\\n' "\${NPM_CONFIG_PREFIX-}"
  printf 'CODEX_NON_INTERACTIVE=%s\\n' "\${CODEX_NON_INTERACTIVE-}"
  printf 'HOME=%s\\n' "\$HOME"
  printf 'PWD=%s\\n' "\$(pwd)"
  printf 'CONFIGURE=%s\\n' "\${CONFIGURE-}"
  printf 'KIMI_NO_MODIFY_PATH=%s\\n' "\${KIMI_NO_MODIFY_PATH-}"
  printf 'SUDO_PASSWORD=%s\\n' "\${SUDO_PASSWORD-unset}"
  printf 'OPENAI_API_KEY=%s\\n' "\${OPENAI_API_KEY-unset}"
  printf 'ANTHROPIC_API_KEY=%s\\n' "\${ANTHROPIC_API_KEY-unset}"
} > '$HOME/installer-$id.log'
[ ! -f "\$HOME/nonzero-$id" ] || exit 42
if [ ! -f "\$HOME/no-executable-$id" ]; then
  /bin/mkdir -p '${destination%/*}'
  printf '#!/bin/sh\\nexit 0\\n' > '$destination'
  /bin/chmod 700 '$destination'
fi
INSTALLER
STUB
chmod +x "$bin/id" "$bin/node" "$bin/npm" "$bin/setsid" "$bin/timeout" "$bin/curl"

export HSS_TEST_MODE=1
export HSS_AGENT_SYSTEM_PATH="$bin"
export DRY_RUN=false
export SUDO_PASSWORD='must-not-leak'
export OPENAI_API_KEY='must-not-leak'
export ANTHROPIC_API_KEY='must-not-leak'

# shellcheck source=setup.sh
source "$repo_root/setup.sh"
PATH=/usr/bin:/bin
HSS_RUN_ACTIVE=false
HSS_RUN_DIR="$fixture/run"
HSS_RUN_TMP_DIR="$HSS_RUN_DIR/tmp"
HSS_MANIFEST="$HSS_RUN_DIR/manifest.tsv"
mkdir -p "$HSS_RUN_TMP_DIR" "$HSS_RUN_DIR/backup"
: > "$HSS_MANIFEST"
: > "$HSS_RUN_DIR/meta"
resolve_package_registry
printf 'insecure\nheader = "Authorization: Bearer synthetic-value"\nurl = "https://example.invalid/unapproved"\n' > "$HOME/.curlrc"
HOME="$fixture/home [literal]#path" validate_official_agent_registry
printf 'ok - official metadata validation treats HOME literally, not as a regex\n'

reset_agent_state() {
  ROLE_SELECTIONS_LOADED=false
  PACKAGE_SELECTIONS_PREPARED=false
  SELECTED_PACMAN_LIST=()
  SELECTED_AUR_LIST=()
  SELECTED_ALL_PACKAGES=()
  AGENT_EXECUTABLES=()
  AGENT_EXECUTABLES_JSON='{}'
}

set_role_defaults
export ROLE_AGENT=pi
all_agents='pi opencode claude-code codex-cli cursor-cli antigravity-cli copilot-cli amp droid kiro-cli kilo goose omp kimi-code'
export ROLE_AGENT_PACKAGES=$all_agents
reset_agent_state
load_role_selections
prepare_package_selections
for prerequisite in curl nodejs npm tar gzip bzip2 unzip openssl; do
  [[ " ${SELECTED_PACMAN_LIST[*]} " == *" $prerequisite "* ]]
done
[[ " ${SELECTED_PACMAN_LIST[*]} " != *' pi '* ]]
[[ " ${SELECTED_AUR_LIST[*]} " != *' opencode '* ]]
HSS_RUN_ACTIVE=true
install_official_agents

[[ $(wc -l < "$HOME/curl.log") -eq 14 ]]
for endpoint in \
  https://pi.dev/install.sh \
  https://opencode.ai/install \
  https://claude.ai/install.sh \
  https://chatgpt.com/codex/install.sh \
  https://cursor.com/install \
  https://antigravity.google/cli/install.sh \
  https://gh.io/copilot-install \
  https://ampcode.com/install.sh \
  https://app.factory.ai/cli \
  https://cli.kiro.dev/install \
  https://kilo.ai/cli/install \
  https://github.com/aaif-goose/goose/releases/download/stable/download_cli.sh \
  https://omp.sh/install \
  https://code.kimi.com/kimi-code/install.sh; do
  grep -Fqx "$endpoint" "$HOME/curl.log"
done
grep -Fq 'argv=<--no-modify-path>' "$HOME/installer-opencode.log"
grep -Fq "NPM_CONFIG_PREFIX=$HOME/.local" "$HOME/installer-pi.log"
grep -Fq 'CODEX_NON_INTERACTIVE=true' "$HOME/installer-codex-cli.log"
grep -Fqx "argv=<--dir><$HOME/.local/bin>" "$HOME/installer-antigravity-cli.log"
grep -Fqx "HOME=$HSS_RUN_TMP_DIR" "$HOME/installer-antigravity-cli.log"
grep -Fqx 'argv=<--no-modify-path>' "$HOME/installer-kiro-cli.log"
grep -Fqx 'argv=<--no-modify-path>' "$HOME/installer-kilo.log"
grep -Fqx 'argv=<--binary>' "$HOME/installer-omp.log"
grep -Fqx 'CONFIGURE=false' "$HOME/installer-goose.log"
grep -Fqx 'KIMI_NO_MODIFY_PATH=1' "$HOME/installer-kimi-code.log"
for log in "$HOME"/installer-*.log; do
  grep -Fqx "PWD=$HSS_RUN_TMP_DIR" "$log"
  grep -Fqx "PATH=$HOME/.local/bin:$HOME/.opencode/bin:$bin" "$log"
  grep -Fq 'SUDO_PASSWORD=unset' "$log"
  grep -Fq 'OPENAI_API_KEY=unset' "$log"
  grep -Fq 'ANTHROPIC_API_KEY=unset' "$log"
done
for id in $all_agents; do
  shell=bash
  [[ " pi codex-cli droid omp " != *" $id "* ]] || shell='sh'
  runner_log="$HOME/runner.log"
  # Its HOME is the run directory, so the stubs write their log there.
  [[ $id != antigravity-cli ]] || runner_log="$HSS_RUN_TMP_DIR/runner.log"
  bounded="<--kill-after=10s> <600s> <$bin/$shell> <$HSS_RUN_TMP_DIR/agent-$id."
  grep -Fq "setsid <--wait> <$bin/timeout> $bounded" "$runner_log"
  grep -Fq "timeout $bounded" "$runner_log"
done
grep -Fq '<url=https://pi.dev/install.sh>' "$HOME/curl-argv.log"
grep -Fq '<url=https://cursor.com/install>' "$HOME/curl-argv.log"
grep -Fq "curl <--disable> <--proto> <=https> <--proto-redir> <=https> <--location>" "$HOME/curl-argv.log"
grep -Fq '<--connect-timeout> <10> <--max-time> <120> <--retry> <2>' "$HOME/curl-argv.log"
jq -e --arg ids "$all_agents" 'keys == ($ids | split(" ") | sort)
  and all(.[]; startswith("/"))' <<< "$AGENT_EXECUTABLES_JSON" >/dev/null
generate_roles_json
jq -e --arg ids "$all_agents" '.roles.agent.package == "pi"
  and ([.selected.agent[].package] == ($ids | split(" ")))
  and (.agent_executables | keys == ($ids | split(" ") | sort))' \
  "$HOME/.config/hypr/roles.json" >/dev/null
printf 'ok - all official endpoints, argv, selected prerequisites, isolation, runner bounds, and executable metadata\n'

curl_lines=$(wc -l < "$HOME/curl.log")
install_official_agents
[[ $(wc -l < "$HOME/curl.log") -eq curl_lines ]]
printf 'ok - verified existing executables are reused without download or execution\n'

# Keeps an OpenCode installed on the host out of the result.
mkdir "$fixture/log-tools"
ln -s "$(command -v date)" "$(command -v uname)" "$fixture/log-tools/"
duplicate_report() { PATH="$bin:$fixture/log-tools" report_duplicate_opencode; }
export ROLE_AGENT=opencode ROLE_AGENT_PACKAGES=opencode
install_official_agents
[[ -z $(duplicate_report) ]]
printf '#!/bin/sh\nexit 0\n' > "$bin/opencode"
chmod 700 "$bin/opencode"
install_official_agents
[[ $(duplicate_report) == *'installed more than once'* ]]
# The desktop app alone also brings the pacman copy.
export ROLE_AGENT='' ROLE_AGENT_PACKAGES='' ROLE_ADE_PACKAGES=opencode-desktop
install_official_agents
duplicate_report > "$fixture/duplicate.log"
grep -Fq "$HOME/.opencode/bin/opencode, $bin/opencode" "$fixture/duplicate.log"
[[ ${SUMMARY_WARNINGS[*]} == *'OpenCode is installed more than once'* ]]
export ROLE_ADE_PACKAGES=
[[ -z $(duplicate_report) ]]
export ROLE_AGENT=opencode ROLE_AGENT_PACKAGES=opencode
mv "$HOME/.opencode/bin/opencode" "$fixture/opencode-official"
install_official_agents > "$fixture/reuse.log"
grep -Fq "Reusing existing opencode executable: $bin/opencode" "$fixture/reuse.log"
[[ -z $(duplicate_report) ]]
mkdir "$fixture/local-bin"
cp "$bin/opencode" "$fixture/local-bin/opencode"
[[ $(HSS_AGENT_SYSTEM_PATH="$fixture/local-bin:$bin" duplicate_report) == *"$fixture/local-bin/opencode"* ]]
ln -s "$bin/opencode" "$HOME/.opencode/bin/opencode"
install_official_agents
[[ -z $(duplicate_report) ]]
rm -f "$HOME/.opencode/bin/opencode"
[[ $(wc -l < "$HOME/curl.log") -eq curl_lines ]]
rm -f "$bin/opencode"
mv "$fixture/opencode-official" "$HOME/.opencode/bin/opencode"
export ROLE_AGENT=pi ROLE_AGENT_PACKAGES=$all_agents
printf 'ok - OpenCode from pacman is reused, and a second copy is reported\n'

mv "$HOME/.local/bin/pi" "$fixture/pi-version-one"
ln -s "$fixture/pi-version-one" "$HOME/.local/bin/pi"
install_official_agents
[[ ${AGENT_EXECUTABLES[pi]} == "$HOME/.local/bin/pi" ]]
printf '#!/bin/sh\nexit 0\n' > "$fixture/pi-version-two"
chmod 700 "$fixture/pi-version-two"
ln -sfn "$fixture/pi-version-two" "$HOME/.local/bin/pi"
[[ $(readlink -f "${AGENT_EXECUTABLES[pi]}") == "$fixture/pi-version-two" ]]
[[ $(wc -l < "$HOME/curl.log") -eq curl_lines ]]
printf 'ok - executable metadata preserves stable vendor symlinks across self-updates\n'

saved_path=$PATH
custom_bin="$fixture/custom-bin"
mkdir -p "$custom_bin"
rm -f "$HOME/.local/bin/pi"
printf '#!/bin/sh\nexit 0\n' > "$custom_bin/pi"
chmod 700 "$custom_bin/pi"
PATH="$custom_bin:$PATH"
export ROLE_AGENT=pi
export ROLE_AGENT_PACKAGES=pi
install_official_agents
[[ ${AGENT_EXECUTABLES[pi]} == "$custom_bin/pi" ]]
[[ $(wc -l < "$HOME/curl.log") -eq curl_lines ]]
PATH=$saved_path
rm -rf "$custom_bin"
printf 'ok - nonstandard executable paths found on PATH are verified and recorded\n'

printf '#!/bin/sh\nexit 0\n' > "$bin/amp"
chmod 700 "$bin/amp"
mv "$HOME/.local/bin/amp" "$fixture/amp-official"
export ROLE_AGENT=amp ROLE_AGENT_PACKAGES=amp
install_official_agents > "$fixture/amp.log"
grep -Fq "Another command named amp exists at $bin/amp" "$fixture/amp.log"
[[ ${AGENT_EXECUTABLES[amp]} == "$HOME/.local/bin/amp" ]]
[[ $(wc -l < "$HOME/curl.log") -eq $((curl_lines + 1)) ]]
curl_lines=$((curl_lines + 1))
install_official_agents > "$fixture/amp.log"
grep -Fq "Reusing existing amp executable: $HOME/.local/bin/amp" "$fixture/amp.log"
rm -f "$bin/amp"
printf 'ok - an unrelated command with the same name does not count as the agent\n'

export ROLE_AGENT=
export ROLE_AGENT_PACKAGES=
install_official_agents
[[ $(wc -l < "$HOME/curl.log") -eq curl_lines ]]

rm -f "$HOME/.local/bin/pi"
export ROLE_AGENT=pi
export ROLE_AGENT_PACKAGES=pi
DRY_RUN=true
install_official_agents
DRY_RUN=false
[[ $(wc -l < "$HOME/curl.log") -eq curl_lines ]]
printf 'ok - None and dry-run perform no download or installer execution\n'

rm -f "$HOME/.opencode/bin/opencode" "$bin/tar"
export ROLE_AGENT=opencode
export ROLE_AGENT_PACKAGES=opencode
install_official_agents
[[ $(wc -l < "$HOME/curl.log") -eq curl_lines ]]
ln -s "$(command -v tar || printf /usr/bin/tar)" "$bin/tar"
printf 'ok - missing selected prerequisites skip before download\n'

rm -f "$HOME/.local/bin/codex" "$HOME/.local/bin/cursor-agent"
touch "$HOME/nonzero-codex-cli"
export ROLE_AGENT=codex-cli
export ROLE_AGENT_PACKAGES=codex-cli
install_official_agents
[[ ! -v 'AGENT_EXECUTABLES[codex-cli]' ]]
rm -f "$HOME/nonzero-codex-cli"
touch "$HOME/timeout-mode"
export ROLE_AGENT=cursor-cli
export ROLE_AGENT_PACKAGES=cursor-cli
install_official_agents
[[ ! -v 'AGENT_EXECUTABLES[cursor-cli]' ]]
rm -f "$HOME/timeout-mode"
printf 'ok - nonzero and timeout exits are bounded soft failures\n'

rm -f "$HOME/.local/bin/claude"
touch "$HOME/no-executable-claude-code"
export ROLE_AGENT=claude-code
export ROLE_AGENT_PACKAGES=claude-code
install_official_agents
[[ ! -v 'AGENT_EXECUTABLES[claude-code]' ]]
rm -f "$HOME/no-executable-claude-code"
printf 'ok - installer success without a verified executable is rejected\n'

rm -f "$HOME/.local/bin/pi"
touch "$HOME/root-mode"
export ROLE_AGENT=pi
export ROLE_AGENT_PACKAGES=pi
install_official_agents
[[ $(wc -l < "$HOME/curl.log") -eq $((curl_lines + 3)) ]]
rm -f "$HOME/root-mode"
printf 'ok - root execution is refused before download\n'

touch "$HOME/old-node"
install_official_agents
[[ $(wc -l < "$HOME/curl.log") -eq $((curl_lines + 3)) ]]
rm -f "$HOME/old-node"
printf 'ok - Pi requires Node.js 22.19.0 or newer before download\n'

invalid_registry="$fixture/packages-invalid.json"
jq '(.roles.agent.options[] | select(.package == "pi") | .installer.url) = "https://example.invalid/install"' \
  "$repo_root/packages.json" > "$invalid_registry"
PACKAGE_REGISTRY=$invalid_registry
if install_official_agents; then
  printf 'not ok - altered official installer metadata was accepted\n' >&2
  exit 1
fi
[[ $(wc -l < "$HOME/curl.log") -eq $((curl_lines + 3)) ]]
printf 'ok - altered installer metadata fails before side effects\n'
