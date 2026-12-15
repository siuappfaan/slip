# Builds the APK. The app name, version and id are read from capacitor.config.json and package.json,
# so renaming the app or bumping the version never needs a change to this script or the workflow.
set -e
NAME=$(node -p "require('./capacitor.config.json').appName")
APPID=$(node -p "require('./capacitor.config.json').appId")
VER=$(node -p "require('./package.json').version")
CODE=$(node -p "const v=require('./package.json').version.split('.').map(Number);v[0]*10000+v[1]*100+v[2]")
export APPID PKGPATH=$(echo "$APPID" | tr . /)
sed -i "s/__VER__/$VER/g;s/__NAME__/$NAME/g" www/index.html
npm install
npx cap add android
bash scripts/patch.sh
npx cap sync android
sed -i "s/versionName \".*\"/versionName \"$VER\"/;s/versionCode [0-9]*/versionCode $CODE/" android/app/build.gradle
mkdir -p ~/.android && cp signing/debug.keystore ~/.android/debug.keystore
(cd android && ./gradlew assembleDebug)
mkdir -p dist
cp android/app/build/outputs/apk/debug/app-debug.apk "dist/$NAME-v$VER.apk"
echo "n=${NAME}_v${VER}" >> "$GITHUB_OUTPUT"
