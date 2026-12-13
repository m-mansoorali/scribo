#!/usr/bin/env bash
# Gemini grammar/polish/translation with bounded retries.
set -euo pipefail
MODEL="${GEMINI_MODEL:-gemini-3.5-flash-lite}"
MODE=grammar
case "${1:-}" in grammar|polish|translate) MODE="$1"; shift;; esac
if (( $# > 0 )); then TEXT="$*"; elif [[ ! -t 0 ]]; then TEXT="$(cat)"; else echo 'Error: text required' >&2; exit 2; fi
[[ -n "${TEXT//[[:space:]]/}" ]] || { echo 'Error: empty text' >&2; exit 2; }
CONFIG="$HOME/.config/fix-grammar/gemini.env"
if [[ -z "${GEMINI_API_KEY:-}" && -f "$CONFIG" ]]; then source "$CONFIG"; fi
[[ -n "${GEMINI_API_KEY:-}" ]] || { echo 'Error: GEMINI_API_KEY missing' >&2; exit 2; }
case "$MODE" in
 grammar) INSTRUCTION='Correct grammar, spelling and punctuation. Preserve meaning, formatting and line breaks as much as possible. Return only corrected text.';;
 polish) INSTRUCTION='Rewrite this text to be clear, natural and professional. Preserve meaning and paragraph breaks. Return only rewritten text.';;
 translate) INSTRUCTION="Translate this text into ${TARGET_LANGUAGE:-English}. Preserve formatting and paragraph breaks. Return only the translation.";;
esac
PAYLOAD="$(jq -n --arg instruction "$INSTRUCTION" --arg text "$TEXT" '{systemInstruction:{parts:[{text:$instruction}]},contents:[{role:"user",parts:[{text:$text}]}],generationConfig:{maxOutputTokens:2048}}')"
BODY_FILE="$(mktemp)"; HEADERS_FILE="$(mktemp)"
trap 'rm -f "$BODY_FILE" "$HEADERS_FILE"' EXIT
# 3 total attempts, capped wait, retry only temporary failures.
MAX_ATTEMPTS="${GEMINI_MAX_ATTEMPTS:-3}"
[[ "$MAX_ATTEMPTS" =~ ^[1-9][0-9]*$ ]] || MAX_ATTEMPTS=3
(( MAX_ATTEMPTS <= 5 )) || MAX_ATTEMPTS=5
for ((attempt=1; attempt<=MAX_ATTEMPTS; attempt++)); do
  : > "$HEADERS_FILE"; : > "$BODY_FILE"
  if STATUS="$(curl -sS --connect-timeout 8 --max-time 45 -D "$HEADERS_FILE" -o "$BODY_FILE" -w '%{http_code}' \
    -X POST "https://generativelanguage.googleapis.com/v1beta/models/${MODEL}:generateContent" \
    -H "x-goog-api-key: $GEMINI_API_KEY" -H 'Content-Type: application/json' --data-binary "$PAYLOAD")"; then
    if [[ "$STATUS" == 200 ]]; then
      RESULT="$(jq -r '[.candidates[0].content.parts[]?.text] | join("")' "$BODY_FILE")"
      [[ -n "$RESULT" && "$RESULT" != null ]] || { echo 'Error: Gemini returned no text' >&2; exit 1; }
      printf '%s\n' "$RESULT"; exit 0
    fi
  else
    STATUS=000
  fi
  ERROR="$(jq -r '.error.message // "Request failed"' "$BODY_FILE" 2>/dev/null || echo 'Request failed')"
  case "$STATUS" in 000|408|429|500|502|503|504) ;; *) echo "Gemini API error (HTTP $STATUS): $ERROR" >&2; exit 1;; esac
  if (( attempt == MAX_ATTEMPTS )); then
    echo "Gemini API unavailable after $attempt attempt(s) (HTTP $STATUS): $ERROR" >&2
    exit 1
  fi
  # Retry-After seconds if present; otherwise exponential backoff: 2s, 4s, 8s...
  RETRY_AFTER="$(awk 'BEGIN{IGNORECASE=1} tolower($1)=="retry-after:" {gsub("\r", "", $2); print $2; exit}' "$HEADERS_FILE")"
  if [[ "$RETRY_AFTER" =~ ^[0-9]+$ ]]; then DELAY="$RETRY_AFTER"; else DELAY=$((2 ** attempt)); fi
  (( DELAY <= 30 )) || DELAY=30
  echo "Gemini temporarily unavailable (HTTP $STATUS); retry $((attempt+1))/$MAX_ATTEMPTS in ${DELAY}s" >&2
  sleep "$DELAY"
done
