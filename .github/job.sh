#!/bin/bash
# Decrypt, run one shard, encrypt the output. Prints only start/end; everything else goes to an encrypted file.
set -u
umask 077
W=$RUNNER_TEMP/w; KF=$RUNNER_TEMP/k
mkdir -p "$W/o"
printf '%s' "$K" > "$KF"; unset K
E=(openssl enc -aes-256-cbc -pbkdf2 -iter 200000 -pass "file:$KF")
echo "start $I"
rc=0
{ "${E[@]}" -d -in data/b.enc | tar -xz -C "$W" \
  && L=$(printf '%s' "$M" | base64 -d | "${E[@]}" -d | sed -n "$((I + 1))p") \
  && [ -n "$L" ] && bash "$W/go.sh" "$W" $L; } > "$W/o/log.txt" 2>&1 || rc=$?
tar -czf - -C "$W" o 2>/dev/null | "${E[@]}" -salt -out "$RUNNER_TEMP/r.enc" 2>/dev/null
rm -rf "$W" "$KF"
echo "end $I rc=$rc"
exit $rc
