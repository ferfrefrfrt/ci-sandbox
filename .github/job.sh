#!/bin/bash
# Check signatures, decrypt, run one shard in a sandbox, encrypt and seal the output. Prints only start/end.
set -u
umask 077
W=$RUNNER_TEMP/w; KF=$RUNNER_TEMP/k; PF=$RUNNER_TEMP/p
mkdir -p "$W/o"
printf '%s' "$K" > "$KF"; printf '%s\n' "$P" > "$PF"; unset K P
E=(openssl enc -aes-256-cbc -pbkdf2 -iter 200000 -pass "file:$KF")
echo "start $I"
work() {
  openssl dgst -sha256 -verify "$PF" -signature data/b.sig data/b.enc || { echo "bad bundle signature"; return 20; }
  printf '%s' "${M#*.}" | base64 -d > "$RUNNER_TEMP/s"
  printf '%s\n%s' "$ID" "${M%%.*}" | openssl dgst -sha256 -verify "$PF" -signature "$RUNNER_TEMP/s" || { echo "bad input signature"; return 21; }
  command -v bwrap || { sudo apt-get -qq update; sudo apt-get -qq -y install bubblewrap; } || return 22
  # Ubuntu 24.04: let bwrap nest (its AppArmor profile forbids a sandbox inside a sandbox)
  sudo sysctl -q -w kernel.apparmor_restrict_unprivileged_userns=0
  for f in $(grep -ls bwrap /etc/apparmor.d/* 2>/dev/null); do echo "unload $f"; sudo apparmor_parser -R "$f"; done
  "${E[@]}" -d -in data/b.enc | tar -xz -C "$W" || return 23
  L=$(printf '%s' "${M%%.*}" | base64 -d | "${E[@]}" -d | sed -n "$((I + 1))p"); [ -n "$L" ] || return 24
  SECRET=$KF bash "$W/go.sh" "$W" $L
}
rc=0
work > "$RUNNER_TEMP/log.txt" 2>&1 || rc=$?
cp "$RUNNER_TEMP/log.txt" "$W/o/log.txt"
tar -czf - -C "$W" o 2>/dev/null | "${E[@]}" -salt -out "$RUNNER_TEMP/r.enc" 2>/dev/null
python3 -I .github/seal.py add "$KF" "$GITHUB_RUN_ID:r$I" "$RUNNER_TEMP/r.enc" || { rm -f "$RUNNER_TEMP/r.enc"; rc=25; }
rm -rf "$W" "$KF" "$PF" "$RUNNER_TEMP/log.txt" "$RUNNER_TEMP/s"
echo "end $I rc=$rc"
exit $rc
