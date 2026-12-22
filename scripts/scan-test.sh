#!/bin/sh
# Proves the scan blocks: plants one leak of each kind in a throwaway repo. The parts are split so this file stays clean.
set -eu
src=$(cd "$(dirname "$0")/.." && pwd); t=$(mktemp -d); trap 'rm -rf "$t"' EXIT
export HOME="$t/home"; mkdir -p "$HOME/.config/mokh"; echo "Quiet Harbour Lane" > "$HOME/.config/mokh/private-terms.txt"
git init -q "$t/r"; cd "$t/r"; mkdir scripts; cp "$src/scripts/scan.sh" scripts/; cp "$src/.gitleaks.toml" .
git config user.name t; git config user.email "1+t@users.noreply.github.com"
git add -A; git commit -qm start; bad=0
try() { # try <blocked|allowed> <what> <file> <text>
  mkdir -p "$(dirname "$3")"; printf '%s\n' "$4" > "$3"; git add -f "$3"
  if scripts/scan.sh staged >/dev/null 2>&1; then got=allowed; else got=blocked; fi
  [ $got = "$1" ] && echo "ok   $1: $2" || { echo "FAIL $got, wanted $1: $2"; bad=1; }
  git rm -qf --cached "$3"; rm -f "$3"
}
try blocked "an email address"  a.md "write to someone@""gmail.com"
try blocked "a home folder"     a.sh "cd /Users""/somebody/work"
try blocked "a phone number"    a.md "call +""1 604 555 0143 today"
try blocked "an Apple team ID"  a.txt "DEVELOPMENT_TEAM = ""AB12CD34EF;"
try blocked "a private key"     a.txt "$(printf -- '-----BEGIN %s KEY-----\n%s\n-----END %s KEY-----' PRIVATE "$(head -c 300 /dev/urandom | base64)" PRIVATE)"
try blocked "a GitHub token"    a.txt "t = ghp_""$(head -c 400 /dev/urandom | base64 | tr -dc 'A-Za-z0-9' | head -c 36)"
try blocked "a private term"    a.md "12 quiet harbour lane"
try blocked "a key file"        AuthKey.p8 "x"
try blocked "a CLAUDE.md"       CLAUDE.md "x"
try allowed "the support email" a.md "write to monder@tamzeni.com"
try allowed "ordinary code"     a.swift 'let sum = 844 + 22 // icon@2x.png, $ASC_KEY_ID'
echo "hi someone@""gmail.com" > m; if scripts/scan.sh message m >/dev/null 2>&1; then echo "FAIL allowed: an email in a message"; bad=1; else echo "ok   blocked: an email in a message"; fi
git config user.email "someone@""gmail.com"; if scripts/scan.sh staged >/dev/null 2>&1; then echo "FAIL allowed: a real author email"; bad=1; else echo "ok   blocked: a real author email"; fi
exit $bad
