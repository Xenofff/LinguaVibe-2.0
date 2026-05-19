#!/bin/bash
set -euo pipefail

if [ ! -f .env ]; then
  echo "Error: .env file not found. Copy .env.example to .env and set APP_SECRET_KEY."
  exit 1
fi

source .env

if [ -z "${APP_SECRET_KEY:-}" ]; then
  echo "Error: APP_SECRET_KEY is empty in .env"
  exit 1
fi

echo "Building Android APK..."
flutter build apk --dart-define=APP_SECRET_KEY="$APP_SECRET_KEY"

echo "Building Android AppBundle..."
flutter build appbundle --dart-define=APP_SECRET_KEY="$APP_SECRET_KEY"

echo "Building iOS..."
flutter build ios --dart-define=APP_SECRET_KEY="$APP_SECRET_KEY"

echo "Done."
