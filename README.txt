QuickNote v1.0.0 - build the APK (one-time setup, about 10 minutes)
1. Create a free account at github.com, then a new repository (any name, public or private).
2. Upload everything in this zip, keeping the folders. On a computer: unzip, then drag the contents into the repo page.
   The hidden .github folder must be included. If it is not, use Add file > Create new file, type
   .github/workflows/build.yml as the name, and paste in the contents of that file.
3. Open the Actions tab. The build starts by itself (or press Run workflow). It takes about 5 minutes.
4. Open the finished run, download "QuickNote-apk" at the bottom, unzip it and install app-debug.apk on your phone
   (allow "install unknown apps" if asked).
5. Open QuickNote and choose your Obsidian Inbox folder.
