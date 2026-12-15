Slip - how to build the APK (one-time setup, then just upload changed files)
1. Create a free account at github.com and a new repository (any name).
2. Upload everything in the zip, keeping the folders, including the hidden .github folder
   (if it is skipped: Add file > Create new file, name it .github/workflows/build.yml and paste the file's contents).
3. Open the Actions tab. The build starts by itself and takes about 5 minutes.
4. Open the finished run, download the Slip_v<version> file at the bottom, unzip it and install Slip-v<version>.apk.
Renaming the app later: change appName (and appId if wanted) in capacitor.config.json. The APK name, zip name,
in-app name and Android package all follow automatically. To change the logo, replace the image and run:
python3 icons/make_icons.py path/to/logo.jpg
