#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
KEY="keys/ctfbuilder_ed25519"; PORT=2212; HOST="ctfbuilder@127.0.0.1"
SSH_OPTS=(-i "$KEY" -p "$PORT" -o StrictHostKeyChecking=accept-new -o UserKnownHostsFile=/dev/null -o ConnectTimeout=60)
RELEASE_SECRET=$(cat ../organizer/release-secret.txt)
FLAG_PREFIX="${FLAG_PREFIX:-HLC}"
SSH() { ssh "${SSH_OPTS[@]}" "$HOST" "$@"; }
check() {
    local n="$1" got="$2" want
    want=$(python3 -c "
import hmac, hashlib
d = hmac.new('$RELEASE_SECRET'.encode(), f'pocketglass-expert-nativelib:$n'.encode(), hashlib.sha256).hexdigest()
print(f'$FLAG_PREFIX{{{d[:10]}}}')")
    if [ "$got" = "$want" ]; then echo "flag $n: OK ($got)"; else echo "flag $n: MISMATCH got='$got' want='$want'" >&2; exit 1; fi
}
jget() { python3 -c "import sys,json;print(json.load(sys.stdin)['$1'])"; }

echo "== Service status =="; SSH "systemctl is-active pocketglass.service"

R=$(SSH "curl -s http://127.0.0.1:5000/api/ping"); check 1 "$(echo "$R" | jget flag_1)"
R=$(SSH "curl -s http://127.0.0.1:5000/api/pro/symbols"); check 2 "$(echo "$R" | jget flag_2)"
R=$(SSH "curl -s -X POST http://127.0.0.1:5000/api/pro/license/attempt -H 'Content-Type: application/json' -d '{\"key\":\"wrong\"}'"); check 3 "$(echo "$R" | jget flag_3)"
R=$(SSH "curl -s -X POST http://127.0.0.1:5000/api/pro/license/attempt -H 'Content-Type: application/json' -d '{\"key\":\"DWP-LICENSE-8f2e\"}'"); check 4 "$(echo "$R" | jget flag_4)"
R=$(SSH "curl -s -X POST http://127.0.0.1:5000/api/pro/license/unlock -H 'Content-Type: application/json' -d '{\"key\":\"DWP-LICENSE-8f2e\"}'"); check 5 "$(echo "$R" | jget flag_5)"
R=$(SSH "curl -s -H 'X-License-Key: DWP-LICENSE-8f2e' http://127.0.0.1:5000/api/pro/features"); check 6 "$(echo "$R" | jget flag_6)"
R=$(SSH "curl -s -X POST http://127.0.0.1:5000/api/pro/vault/derive -H 'Content-Type: application/json' -d '{\"license_key\":\"DWP-LICENSE-8f2e\"}'"); check 7 "$(echo "$R" | jget flag_7)"
R=$(SSH "curl -s -H 'X-Vault-Token: e2f8-ESNECIL-PWD-VAULT' http://127.0.0.1:5000/api/pro/vault/status"); check 8 "$(echo "$R" | jget flag_8)"
R=$(SSH "curl -s -H 'X-Vault-Token: e2f8-ESNECIL-PWD-VAULT' http://127.0.0.1:5000/api/pro/vault/contents"); check 9 "$(echo "$R" | jget flag_9)"
R=$(SSH "curl -s -X POST -H 'X-Vault-Token: e2f8-ESNECIL-PWD-VAULT' http://127.0.0.1:5000/api/pro/vault/export"); check 10 "$(echo "$R" | jget root_flag)"

echo; echo "All 10 flags verified."
