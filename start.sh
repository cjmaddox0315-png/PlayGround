#!/usr/bin/env bash
set -euo pipefail

PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BUILD_DIR="$PROJECT_DIR/dist"
PORT="${PORT:-3000}"

run() {
  /usr/bin/time -p "$@"
}

cd "$PROJECT_DIR"
[[ "$PORT" =~ ^[0-9]+$ ]] || { echo "PORT must be a number: $PORT" >&2; exit 1; }

if [[ -f package.json ]]; then
  if [[ -f package-lock.json ]]; then
    run npm ci
  else
    run npm install
  fi
  if run node -e "const p=require('./package.json'); process.exit(p.scripts?.build ? 0 : 1)"; then
    run npm run build
  fi
else
  run test -f public/index.html
  run rm -rf "$BUILD_DIR"
  run mkdir -p "$BUILD_DIR"
  run cp -a public/. "$BUILD_DIR/"
fi

run test -f "$BUILD_DIR/index.html"
run mkdir -p "${OPENCODE_WEB_DIR:?}"
run /usr/bin/printf '{"project":"%s","directory":"%s"}\n' "$PROJECT_DIR" "$BUILD_DIR" > "$OPENCODE_WEB_DIR/deployment-output.json"
echo "Serving $BUILD_DIR on port $PORT"
run python3 -m http.server --bind 0.0.0.0 "$PORT" --directory "$BUILD_DIR"
