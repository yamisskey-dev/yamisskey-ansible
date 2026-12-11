#!/bin/bash
# 追跡対象の *.sops.yml が SOPS で暗号化済みか検証する（平文コミット防止）

set -euo pipefail

status=0
while IFS= read -r -d '' file; do
    [ -f "$file" ] || continue
    if ! grep -q '^sops:' "$file"; then
        echo "❌ Not SOPS-encrypted (no sops metadata): $file"
        status=1
        continue
    fi
    # sops: ブロックより前で、値を持つのに ENC[...] でない行を検出
    plain=$(awk '
        /^sops:/ { exit }
        /^[[:space:]]*(#|$)/ || /^---/ { next }
        /:[[:space:]]*$/ { next }
        /_unencrypted:/ { next }
        !/ENC\[AES256_GCM,/ { print NR }
    ' "$file")
    if [ -n "$plain" ]; then
        echo "❌ Plaintext value in $file at line(s): $(echo "$plain" | tr '\n' ' ')"
        status=1
    fi
done < <(git ls-files -z -- '*.sops.yml')

if [ "$status" -eq 0 ]; then
    echo "✅ All SOPS files are encrypted."
fi
exit "$status"
