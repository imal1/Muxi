#!/usr/bin/env bash
# A throwaway SSH host for testing Muxi on a phone: the end-to-end bench's
# image (OpenSSH, vim, nano, htop, mc, emacs, zsh, fish, ...) listening on this
# machine's LAN address, with test files already in the home directory.
# See docs/DEVICE-HANDOFF.md.
#
#   Scripts/device-host.sh start     build the image if needed, start, seed
#   Scripts/device-host.sh stop      stop and remove it
#   Scripts/device-host.sh status    whether it is running, and how to connect
#   Scripts/device-host.sh rekey     give it a new host key, to see Muxi's
#                                    changed-key warning
#
# The account is muxi / muxi-e2e. Anyone on the same network can log in with
# it while the host runs, so stop it when the session is over.

set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)"
IMAGE="${MUXI_E2E_IMAGE:-muxi-e2e:latest}"
NAME="muxi-device-host"
PORT="${MUXI_DEVICE_PORT:-2222}"

lan_address() {
  ipconfig getifaddr en0 2>/dev/null \
    || ipconfig getifaddr en1 2>/dev/null \
    || hostname -I 2>/dev/null | awk '{print $1}' \
    || echo "<this machine's LAN address>"
}

show() {
  local address
  address="$(lan_address)"
  cat <<EOF
Muxi device host is running.

  Host      ${address}
  Port      ${PORT}
  User      muxi
  Password  muxi-e2e

The host key comes with the image: it stays the same across restarts and
changes when the image is rebuilt or after "rekey". Muxi then shows its
"host key changed" screen; remove the entry under Known hosts to continue.
EOF
}

seed() {
  docker exec -i -u muxi "${NAME}" bash -s <<'SEED'
set -e
cd ~
rm -rf device && mkdir device && cd device

# Editing.
printf 'line %s: the quick brown fox\n' $(seq 1 40) > notes.txt
printf '%s\n' '中文第一行：光标、宽字符和换行都要对齐。' 'mixed 中文 and English 混排' 'emoji ✅ 🎉 😀 done' 'e\xcc\x81 combining acute' > cjk.txt
cat > sample.py <<'PY'
import sys

def greet(name: str) -> str:
    # A comment
    return f"hello, {name}!"

if __name__ == "__main__":
    print(greet(sys.argv[1] if len(sys.argv) > 1 else "world"))
PY
printf 'one\ntwo\nthree\nfour\n' > a.txt
printf 'one\n2\nthree\nfour\nfive 中文\n' > b.txt
seq 1 500 | sed 's/$/ some text 行/' > long.txt
(for i in $(seq 1 40); do printf '%s: ' "$i"; printf 'wide-%s ' $(seq 1 20); echo; done) > wide.txt

# A man page that needs nothing installed.
cat > demo.1 <<'MAN'
.TH DEMO 1 "2026" "Muxi" "Device Manual"
.SH NAME
demo \- a page for reading on a phone
.SH SYNOPSIS
.B demo
[\fB\-v\fR] [\fB\-\-width\fR=\fIcols\fR] \fIfile\fR ...
.SH DESCRIPTION
.B demo
reads each \fIfile\fR and does nothing with it, at length.
.SH 中文
支持中文段落，粗体\fB加粗\fR与\fI下划线\fR。
MAN

# A git history with a branch and a merge.
git -c init.defaultBranch=main init -q repo
cd repo
git config user.email device@muxi
git config user.name device
for i in $(seq 1 30); do echo "$i" > f; git add f; git commit -qm "commit number $i"; done
git checkout -qb side; echo s > s; git add s; git commit -qm 'side work 中文'
git checkout -q main; git merge -q --no-edit side
seq 1 60 | sed 's/^1/one/' > f
cd ..

# zsh and fish start without their first-run questions.
cat > ~/.zshrc <<'ZSH'
PROMPT='%n %# '
RPROMPT='[%?]'
autoload -U compinit; compinit -u
zstyle ':completion:*' menu select
ZSH
mkdir -p ~/.config/fish && echo 'set -g fish_greeting' > ~/.config/fish/config.fish
printf 'startup_message off\n' > ~/.screenrc
SEED
}

case "${1:-}" in
  start)
    if ! docker image inspect "${IMAGE}" >/dev/null 2>&1; then
      docker build -t "${IMAGE}" "${ROOT_DIR}/E2E/docker"
    fi
    docker rm -f "${NAME}" >/dev/null 2>&1 || true
    # The bench's sshd listens on loopback only; here it listens on every
    # interface so the phone can reach it.
    docker run -d --name "${NAME}" -p "${PORT}:2222" "${IMAGE}" bash -c \
      "sed -i 's/^ListenAddress .*/ListenAddress 0.0.0.0/' /etc/ssh/sshd_config.d/muxi-e2e.conf && exec /usr/sbin/sshd -D -e" >/dev/null
    seed
    show
    ;;
  rekey)
    docker exec "${NAME}" bash -c 'rm -f /etc/ssh/ssh_host_* && ssh-keygen -A >/dev/null && pkill -HUP -x sshd'
    echo "New host key. The next connection from Muxi should be refused with the changed-key warning."
    ;;
  stop)
    docker rm -f "${NAME}" >/dev/null 2>&1 || true
    echo "Muxi device host stopped."
    ;;
  status)
    if docker ps --format '{{.Names}}' | grep -qx "${NAME}"; then
      show
    else
      echo "Muxi device host is not running. Start it with: $0 start"
    fi
    ;;
  *)
    sed -n '2,14p' "$0"
    exit 2
    ;;
esac
