#!/bin/sh
# Builds the web app and publishes it to Vercel together with api/.
set -e
cd "$(dirname "$0")/.."
flutter build web
out="${TMPDIR:-/tmp}/intechat-web"
rm -rf "$out"
cp -r build/web "$out"
mkdir "$out/api"
cp api/*.js "$out/api/"
# Vercel installs the function's dependencies from the root.
cp api/package.json "$out/package.json"
cd "$out"
vercel link --yes --project intechat-web
vercel deploy --prod --yes
