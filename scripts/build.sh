# Builds a signed release APK. Name, version and id come from capacitor.config.json and package.json.
# versionCode comes from the GitHub run number so every build is newer than the last one.
set -e
NAME=$(node -p "require('./capacitor.config.json').appName")
APPID=$(node -p "require('./capacitor.config.json').appId")
VER=$(node -p "require('./package.json').version")
CODE=${GITHUB_RUN_NUMBER:-1}
if [ -z "$KEYSTORE_BASE64" ] || [ -z "$KEYSTORE_PASSWORD" ]; then
  echo "::error::Signing secrets are missing. Add KEYSTORE_BASE64 and KEYSTORE_PASSWORD under Settings > Secrets and variables > Actions."
  exit 1
fi
export KEYSTORE_PATH="${RUNNER_TEMP:-/tmp}/slip-release.keystore" KEY_ALIAS=slip
trap 'rm -f "$KEYSTORE_PATH"' EXIT
echo "$KEYSTORE_BASE64" | base64 -d > "$KEYSTORE_PATH"
export APPID PKGPATH=$(echo "$APPID" | tr . /)
sed -i "s/__VER__/$VER/g;s/__NAME__/$NAME/g" www/index.html
npm install
npx cap add android
bash scripts/patch.sh
npx cap sync android
python3 scripts/sign-gradle.py
sed -i "s/versionName \".*\"/versionName \"$VER\"/;s/versionCode [0-9]*/versionCode $CODE/" android/app/build.gradle
(cd android && ./gradlew assembleRelease)
APK=android/app/build/outputs/apk/release/app-release.apk
[ -f "$APK" ] || { echo "::error::Signed APK was not produced"; exit 1; }
AS=$(ls "${ANDROID_HOME:-/usr/local/lib/android/sdk}"/build-tools/*/apksigner 2>/dev/null | sort -V | tail -1 || true)
[ -n "$AS" ] && "$AS" verify --print-certs "$APK" | grep -E "Signer #1 certificate SHA-256|Verifies" || true
mkdir -p dist
cp "$APK" "dist/$NAME-v$VER.apk"
OUT=${GITHUB_OUTPUT:-/dev/null}
echo "n=${NAME}_v${VER}" >> "$OUT"
echo "ver=$VER" >> "$OUT"
echo "name=$NAME" >> "$OUT"
echo "Built $NAME v$VER (versionCode $CODE)"
