#!/usr/bin/env bash
# Builds both web apps against the real Supabase project in env.json.
#
#   ./scripts/build_web.sh            # customer/agent app and admin console
#   ./scripts/build_web.sh customer   # just the customer/agent app
#   ./scripts/build_web.sh admin      # just the admin console
#
# Output: build/web (customer/agent app) and build/web_admin (admin console).
# Deploy each folder as its own site. Without env.json the app would fall
# back to demo data, so this script refuses to build without it.
set -euo pipefail
cd "$(dirname "$0")/.."

env_file="env.json"
if [[ ! -f "$env_file" ]]; then
  echo "error: $env_file not found. Copy env.example.json to env.json and fill it in." >&2
  exit 1
fi

# Both values must be present, or the build silently uses demo data.
supabase_url="$(python3 -c 'import json,sys; print(json.load(open(sys.argv[1])).get("SUPABASE_URL",""))' "$env_file")"
anon_key="$(python3 -c 'import json,sys; print(json.load(open(sys.argv[1])).get("SUPABASE_ANON_KEY",""))' "$env_file")"
if [[ -z "$supabase_url" || -z "$anon_key" ]]; then
  echo "error: SUPABASE_URL and SUPABASE_ANON_KEY must both be set in $env_file." >&2
  exit 1
fi
host="${supabase_url#https://}"
host="${host%%/*}"

build() { # <entry point> <output dir>
  local target="$1" out="$2"
  echo "==> Building $target into $out"
  flutter build web --release \
    -t "$target" \
    --dart-define-from-file="$env_file" \
    -o "$PWD/$out"
  # The Supabase host is compiled in when the build is configured.
  if ! grep -q "$host" "$out/main.dart.js"; then
    echo "error: $out doesn't contain the Supabase URL; it would run on demo data." >&2
    exit 1
  fi
  echo "    OK: $out talks to $host"
}

which="${1:-all}"
flutter pub get >/dev/null
case "$which" in
  customer) build lib/main.dart build/web ;;
  admin) build lib/main_admin.dart build/web_admin ;;
  all)
    build lib/main.dart build/web
    build lib/main_admin.dart build/web_admin
    ;;
  *) echo "usage: $0 [all|customer|admin]" >&2; exit 2 ;;
esac
echo "Done. Deploy build/web and build/web_admin as separate sites."
