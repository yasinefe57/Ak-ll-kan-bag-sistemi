#!/usr/bin/env bash
set -euo pipefail

FLUTTER_DIR="${HOME}/flutter"
if [ ! -d "${FLUTTER_DIR}" ]; then
  git clone https://github.com/flutter/flutter.git -b stable --depth 1 "${FLUTTER_DIR}"
fi
export PATH="${FLUTTER_DIR}/bin:${PATH}"

flutter --version
flutter config --enable-web --no-analytics
flutter pub get

API_URL="${API_BASE_URL:-https://akilli-kan-bagisi-api.vercel.app}"
flutter build web --release \
  --dart-define="API_BASE_URL=${API_URL}" \
  --dart-define="ENABLE_DEMO_MODE=true" \
  --dart-define="DEMO_MODE=true"
