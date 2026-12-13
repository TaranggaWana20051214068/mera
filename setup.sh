#!/usr/bin/env bash
# Setup sekali jalan: scaffold Android, pasang ikon, generate adapter, analyze & test.
# Prasyarat: Flutter SDK sudah ada di PATH.
set -euo pipefail
cd "$(dirname "$0")"

# flutter create bisa menimpa file; amankan source dulu.
bk=$(mktemp -d)
cp -r lib test pubspec.yaml analysis_options.yaml "$bk"/
flutter create --platforms=android --project-name mera --org id.mera .
rm -rf lib test
cp -r "$bk"/lib "$bk"/test .
cp "$bk"/pubspec.yaml "$bk"/analysis_options.yaml .

# Ikon launcher Android dari assets/images/AppIcons/android
res=android/app/src/main/res
for d in mdpi hdpi xhdpi xxhdpi xxxhdpi; do
  cp "assets/images/AppIcons/android/mipmap-$d/ic_launcher.png" "$res/mipmap-$d/ic_launcher.png"
done

flutter pub get
dart run build_runner build --delete-conflicting-outputs
flutter analyze
flutter test
echo "Selesai. Lanjutkan patch Android sesuai README.md (notifikasi)."
