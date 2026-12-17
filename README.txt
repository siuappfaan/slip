Slip - build and release (phone-friendly)
Builds are signed with one permanent key kept in GitHub Secrets (KEYSTORE_BASE64 and KEYSTORE_PASSWORD).
Every push to main builds Slip and publishes a GitHub Release with Slip-v<version>.apk attached.
Install and update with the Obtainium app pointed at this repository.
To release an update: bump "version" in package.json (and What's new in www/index.html), then push.
Renaming the app: change appName (and appId if wanted) in capacitor.config.json; names follow automatically.
Logo: python3 icons/make_icons.py path/to/logo.jpg
Alternate app icons: scripts/aliases.py adds them to the manifest at build time; regenerate the artwork with python3 icons/make_alt_icons.py.
