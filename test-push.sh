#!/usr/bin/env bash
# Sends the same request Proxmox VE sends after a backup job,
# so you can check your Pushimo API key before you touch Proxmox.
#
# Usage:
#   PUSHIMO_API_KEY=pak_live_... ./test-push.sh          # a "Backup failed" test push
#   PUSHIMO_API_KEY=pak_live_... ./test-push.sh ok       # a "Backup OK" test push
set -euo pipefail

KEY="${PUSHIMO_API_KEY:-}"
URL="${PUSHIMO_URL:-https://api.pushimo.com/v1/push}"
if [[ -z "$KEY" ]]; then
  echo "Set your key first: PUSHIMO_API_KEY=pak_live_... ./test-push.sh" >&2
  exit 1
fi

NODE="$(hostname -s 2>/dev/null || echo pve1)"
if [[ "${1:-failed}" == "ok" ]]; then
  BODY="{\"source\":\"Proxmox\",\"title\":\"Backup OK on $NODE\",\"message\":\"vzdump backup status ($NODE): backup successful\",\"priority\":\"normal\"}"
else
  BODY="{\"source\":\"Proxmox\",\"title\":\"Backup failed on $NODE\",\"message\":\"vzdump backup status ($NODE): backup failed\",\"priority\":\"high\"}"
fi

ANSWER="$(mktemp)"
trap 'rm -f "$ANSWER"' EXIT
STATUS=$(curl -sS -o "$ANSWER" -w '%{http_code}' "$URL" \
  -H "Authorization: Bearer $KEY" \
  -H "Content-Type: application/json" \
  -d "$BODY")

case "$STATUS" in
  202) echo "OK: Pushimo answered 202. Look at your phone." ;;
  401) echo "Error 401: the API key is wrong or was deleted." >&2; exit 1 ;;
  402) echo "Error 402: no sends left this month. See https://pushimo.com/pricing/" >&2; exit 1 ;;
  *)   echo "Pushimo answered $STATUS:" >&2; cat "$ANSWER" >&2; echo >&2; exit 1 ;;
esac
