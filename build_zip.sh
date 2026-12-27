#!/bin/sh
# Packs the project into Wexxxy.zip next to this folder.
set -e
cd "$(dirname "$0")"
NAME="$(basename "$PWD")"
cd ..
rm -f Wexxxy.zip
zip -qr Wexxxy.zip "$NAME" -x "*/.git/*" "*/build/*" "*.DS_Store" "*/xcuserdata/*"
echo "created $PWD/Wexxxy.zip"
