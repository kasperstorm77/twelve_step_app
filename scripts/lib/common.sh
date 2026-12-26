# common.sh — sourced by the store scripts: output, the version in pubspec.yaml,
# the notes in release.md, and the sign-in to both stores. It expects the project
# root as the current folder, and runs in macOS's /bin/bash 3.2.

# ─── output ──────────────────────────────────────────────────────────────────
if [[ -t 1 ]]; then
  c_reset=$'\033[0m'; c_bold=$'\033[1m'
  c_red=$'\033[31m'; c_green=$'\033[32m'; c_yellow=$'\033[33m'; c_blue=$'\033[34m'; c_cyan=$'\033[36m'
else
  c_reset=""; c_bold=""; c_red=""; c_green=""; c_yellow=""; c_blue=""; c_cyan=""
fi
say()    { printf "%s→%s %s\n" "$c_blue"   "$c_reset" "$*"; }
ok()     { printf "%s✓%s %s\n" "$c_green"  "$c_reset" "$*"; }
warn()   { printf "%s!%s %s\n" "$c_yellow" "$c_reset" "$*"; }
err()    { printf "%s✗%s %s\n" "$c_red"    "$c_reset" "$*" >&2; }
header() { printf "\n%s%s%s\n" "$c_bold$c_cyan" "$1" "$c_reset"; printf "%s%s%s\n" "$c_bold$c_cyan" "────────────────────────────────────────────────────────────" "$c_reset"; }

usage() { # the calling script's own header comment
  awk 'NR > 1 { if (!/^#/) exit; sub(/^# ?/, ""); print }' "$0"
}

# ─── version and notes ───────────────────────────────────────────────────────
pubspec_field() { # $1 = 1 for X.Y.Z, 2 for BUILD
  local value
  value=$(sed -nE "s/^version:[[:space:]]*([0-9.]+)\+([0-9]+).*/\\$1/p" pubspec.yaml | head -1)
  [ -n "$value" ] || { err "Couldn't parse 'version: X.Y.Z+BUILD' from pubspec.yaml"; return 1; }
  printf '%s\n' "$value"
}
pubspec_version() { pubspec_field 1; }
pubspec_build()   { pubspec_field 2; }

notes_version() { # $1 = notes file → the version of its top block
  awk '/^[0-9]+\.[0-9]+\.[0-9]+ - /{print $1; exit}' "$1"
}

# Only the top version block is read: when it lacks a language, the next one
# down is an older version's text.
notes_block() { # $1 = notes file, $2 = tag (en-GB | da-DK) → its text, or nothing
  awk -v tag="$2" '
    /^[0-9]+\.[0-9]+\.[0-9]+ - / {if(top) exit; top=1; next}
    top && $0=="<" tag ">"       {grab=1; next}
    grab && $0=="</" tag ">"     {exit}
    grab                         {print}
  ' "$1"
}

# ─── the gate ────────────────────────────────────────────────────────────────
# Every script that sends a build or pictures towards customers calls this first,
# so a release that is not finished cannot leave, whoever starts the script. A
# store text alone may be corrected between releases.
release_gate() {
  header "May this be released?"
  bash scripts/release-preflight.sh --upload || { err "Nothing was sent."; exit 1; }
}

# ─── App Store Connect ───────────────────────────────────────────────────────
asc_credentials() { # exports what lib/asc.mjs reads; the Key ID is in the filename
  # Without a key `ls` fails, and pipefail would end the script without a word.
  ASC_KEY="${ASC_KEY:-$(ls local_files/AuthKey_*.p8 2>/dev/null | head -1 || true)}"
  [ -n "$ASC_KEY" ] && [ -f "$ASC_KEY" ] || { echo "local_files/AuthKey_<KEYID>.p8 not found" >&2; exit 1; }
  [ -f local_files/asc_issuer ] || { echo "./local_files/asc_issuer not found" >&2; exit 1; }
  command -v node >/dev/null 2>&1 || { echo "node 18+ required" >&2; exit 1; }
  ASC_KEY_ID="$(basename "$ASC_KEY" | sed -E 's/^AuthKey_(.+)\.p8$/\1/')"
  ASC_ISSUER_ID="$(tr -d ' \n\r' < local_files/asc_issuer)"
  export ASC_KEY ASC_KEY_ID ASC_ISSUER_ID
}

# ─── Google Play ─────────────────────────────────────────────────────────────
# Sets version, notes_en, notes_da, len_en and len_da, or ends the script: Play
# takes 500 characters per language, and stale notes must not go out.
read_play_notes() { # $1 = notes file
  local file="$1" pubspec pair
  [ -f "$file" ] || { err "release notes file not found: $file"; exit 1; }
  version=$(notes_version "$file")
  notes_en=$(notes_block "$file" "en-GB")
  notes_da=$(notes_block "$file" "da-DK")
  [ -n "$version" ]  || { err "Couldn't find a 'X.Y.Z - DATE:' version line in $file"; exit 1; }
  [ -n "$notes_en" ] || { err "No <en-GB>…</en-GB> block under the top version in $file"; exit 1; }
  [ -n "$notes_da" ] || { err "No <da-DK>…</da-DK> block under the top version in $file"; exit 1; }
  pubspec=$(pubspec_version) || exit 1
  if [ "$version" != "$pubspec" ]; then
    err "$file's top block is $version but pubspec.yaml is $pubspec — refusing to send stale notes."
    exit 1
  fi
  # Without a language set, wc counts bytes, and a Danish letter is two.
  len_en=$(printf '%s' "$notes_en" | LC_ALL=en_US.UTF-8 wc -m | tr -d ' ')
  len_da=$(printf '%s' "$notes_da" | LC_ALL=en_US.UTF-8 wc -m | tr -d ' ')
  for pair in "en-GB:$len_en" "da-DK:$len_da"; do
    if [ "${pair##*:}" -gt 500 ]; then
      err "${pair%%:*} release notes are ${pair##*:} chars — Play's limit is 500. Trim $file."
      exit 1
    fi
  done
}

# Service-account JWT → OAuth access token. Sets api, upload_api and auth.
play_sign_in() { # $1 = key file, $2 = package
  local key="$1" now client_email token_uri claim input signature response token
  header "Authenticate"
  now=$(date +%s)
  client_email=$(jq -r .client_email "$key")
  token_uri=$(jq -r '.token_uri // "https://oauth2.googleapis.com/token"' "$key")
  claim=$(jq -cn --arg iss "$client_email" --arg aud "$token_uri" --argjson iat "$now" \
    '{iss:$iss, scope:"https://www.googleapis.com/auth/androidpublisher", aud:$aud, iat:$iat, exp:($iat + 3600)}')
  pk_file=$(mktemp); trap 'rm -f "$pk_file"' EXIT
  jq -r .private_key "$key" > "$pk_file"
  input="$(printf '%s' '{"alg":"RS256","typ":"JWT"}' | b64url).$(printf '%s' "$claim" | b64url)"
  signature=$(printf '%s' "$input" | openssl dgst -sha256 -sign "$pk_file" | b64url)
  response=$(curl -sS -X POST "$token_uri" \
    --data-urlencode "grant_type=urn:ietf:params:oauth:grant-type:jwt-bearer" \
    --data-urlencode "assertion=$input.$signature")
  token=$(jq -r '.access_token // empty' <<<"$response" 2>/dev/null) || token=""
  if [ -z "$token" ]; then
    err "Token exchange failed:"
    jq . <<<"$response" >&2 2>/dev/null || printf '%s\n' "$response" >&2
    exit 1
  fi
  api="https://androidpublisher.googleapis.com/androidpublisher/v3/applications/$2"
  upload_api="https://androidpublisher.googleapis.com/upload/androidpublisher/v3/applications/$2"
  auth=(-H "Authorization: Bearer $token")
  ok "Access token acquired"
}
b64url() { openssl base64 -A | tr '+/' '-_' | tr -d '='; }

# Ends the script on an answer that is not 2xx. Inside "$(…)" that only ends the
# substitution, so a function that calls it there checks the status itself.
# A script may define explain_403 to say what a refusal means for it.
http() { # http METHOD URL [curl args…] → body on stdout
  local method="$1" url="$2"; shift 2
  local out code body
  out=$(curl -sS -X "$method" "${auth[@]}" "$@" -w $'\n%{http_code}' "$url")
  code=${out##*$'\n'}; body=${out%$'\n'*}
  if [[ "$code" != 2* ]]; then
    err "Play API $method ${url##*/} → HTTP $code"
    jq . <<<"$body" >&2 2>/dev/null || printf '%s\n' "$body" >&2
    if [ "$code" = "403" ] && declare -F explain_403 >/dev/null; then explain_403; fi
    exit 1
  fi
  printf '%s' "$body"
}
