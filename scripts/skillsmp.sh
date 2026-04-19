#!/usr/bin/env bash
# SkillsMP REST API wrapper.
# Reads API key from ../config.json, outputs JSON body to stdout,
# HTTP status + rate-limit header summary to stderr.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CONFIG="$SCRIPT_DIR/../config.json"

usage() {
  cat >&2 <<'EOF'
Usage:
  skillsmp.sh search <query> [--page N] [--limit N] [--sort stars|recent]
                             [--category SLUG] [--occupation SLUG]
  skillsmp.sh ai <query>

Reads API key from ~/.claude/skills/skillsmp/config.json.
Body -> stdout (JSON).  Diagnostic (HTTP + rate limit) -> stderr.
Exits non-zero on non-2xx HTTP.
EOF
  exit 2
}

(( $# >= 1 )) || usage
SUBCMD="$1"; shift
case "$SUBCMD" in search|ai) ;; *) usage ;; esac
(( $# >= 1 )) || usage
QUERY="$1"; shift

if [[ ! -r "$CONFIG" ]]; then
  cat >&2 <<EOF
skillsmp: config not found at $CONFIG

First-time setup:
  1. cp "$SCRIPT_DIR/../config.example.json" "$CONFIG"
  2. Edit "$CONFIG" and paste your SkillsMP API key
     (get one at https://skillsmp.com/zh/docs/api — optional for keyword
      search, required for AI semantic search)
  3. chmod 600 "$CONFIG"
EOF
  exit 3
fi
API_KEY=$(python3 -c 'import json,sys;print(json.load(open(sys.argv[1])).get("api_key",""))' "$CONFIG")
BASE_URL=$(python3 -c 'import json,sys;print(json.load(open(sys.argv[1])).get("base_url","https://skillsmp.com/api/v1"))' "$CONFIG")

PAGE=""; LIMIT=""; SORT=""; CATEGORY=""; OCCUPATION=""
while (( $# )); do
  case "$1" in
    --page)       PAGE="$2"; shift 2 ;;
    --limit)      LIMIT="$2"; shift 2 ;;
    --sort)       SORT="$2"; shift 2 ;;
    --category)   CATEGORY="$2"; shift 2 ;;
    --occupation) OCCUPATION="$2"; shift 2 ;;
    *) echo "Unknown option: $1" >&2; usage ;;
  esac
done

if [[ "$SUBCMD" == "search" ]]; then
  URL="$BASE_URL/skills/search"
else
  URL="$BASE_URL/skills/ai-search"
fi

ARGS=( -sS -G --data-urlencode "q=$QUERY" )
if [[ "$SUBCMD" == "search" ]]; then
  [[ -n "$PAGE"       ]] && ARGS+=( --data-urlencode "page=$PAGE" )
  [[ -n "$LIMIT"      ]] && ARGS+=( --data-urlencode "limit=$LIMIT" )
  [[ -n "$SORT"       ]] && ARGS+=( --data-urlencode "sortBy=$SORT" )
  [[ -n "$CATEGORY"   ]] && ARGS+=( --data-urlencode "category=$CATEGORY" )
  [[ -n "$OCCUPATION" ]] && ARGS+=( --data-urlencode "occupation=$OCCUPATION" )
fi
[[ -n "$API_KEY" ]] && ARGS+=( -H "Authorization: Bearer $API_KEY" )

HDR=$(mktemp); BODY=$(mktemp)
trap 'rm -f "$HDR" "$BODY"' EXIT

CODE=$(curl "${ARGS[@]}" -D "$HDR" -o "$BODY" -w '%{http_code}' "$URL")

DAILY=$(awk 'BEGIN{IGNORECASE=1} /^x-ratelimit-daily-limit:/{print $2}' "$HDR" | tr -d '\r')
REMAIN=$(awk 'BEGIN{IGNORECASE=1} /^x-ratelimit-daily-remaining:/{print $2}' "$HDR" | tr -d '\r')

cat "$BODY"
echo >&2
echo "[skillsmp] endpoint=$SUBCMD http=$CODE daily_limit=${DAILY:-?} remaining=${REMAIN:-?}" >&2

if (( CODE < 200 || CODE >= 300 )); then
  exit 1
fi
