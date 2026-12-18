set -e
for X in icons/res icons/splash.png android-src/SafPlugin.java; do [ -e "$X" ] || { echo "::error::Missing $X in the repo (it must sit next to build.sh)"; exit 1; }; done
P=android/app/src/main/java/$PKGPATH
sed "s/^package .*;/package $APPID;/" android-src/SafPlugin.java > $P/SafPlugin.java
cat > $P/AppActivity.java <<J
package $APPID;
import android.os.Bundle;
import com.getcapacitor.BridgeActivity;
public class AppActivity extends BridgeActivity {
  @Override public void onCreate(Bundle b) { registerPlugin(SafPlugin.class); super.onCreate(b); }
}
J
cat > $P/MainActivity.java <<J
package $APPID;
public class MainActivity extends AppActivity {}
J
sed -i "/^dependencies {/a\    implementation 'androidx.documentfile:documentfile:1.0.1'" android/app/build.gradle
cp -r icons/res/* android/app/src/main/res/
find android/app/src/main/res -name 'splash.png' -exec cp icons/splash.png {} \;
sed -i 's/#303F9F/#202124/g;s/#3F51B5/#202124/g' android/app/src/main/res/values/colors.xml 2>/dev/null || true
MAN=android/app/src/main/AndroidManifest.xml
python3 - "$MAN" <<'PY'
import re,sys
p=sys.argv[1];s=open(p,encoding='utf-8').read()
if 'android:name=".IconDefault"' not in s:
    m=re.search(r'<activity\b(?:(?!</activity>).)*?android:name="\.MainActivity"(?:(?!</activity>).)*?</activity>',s,re.S)
    if not m: sys.exit('MainActivity not found in manifest')
    a=m.group(0)
    a2=re.sub(r'\s*<intent-filter>(?:(?!</intent-filter>).)*?android\.intent\.category\.LAUNCHER(?:(?!</intent-filter>).)*?</intent-filter>','',a,flags=re.S)
    if a2==a: sys.exit('LAUNCHER entry not found')
    s=s.replace(a,a2);al=''
    for n,r,on in(('IconDefault','ic_launcher','true'),('IconBold','ic_launcher_bold','false'),('IconGold','ic_launcher_gold','false'),('IconGoldBold','ic_launcher_goldbold','false')):
        al+='\n        <activity-alias android:name=".%s" android:targetActivity=".MainActivity" android:enabled="%s" android:exported="true" android:icon="@mipmap/%s" android:roundIcon="@mipmap/%s_round" android:label="@string/app_name">\n            <intent-filter>\n                <action android:name="android.intent.action.MAIN" />\n                <category android:name="android.intent.category.LAUNCHER" />\n            </intent-filter>\n        </activity-alias>\n'%(n,on,r,r)
    i=s.rindex('</application>');s=s[:i]+al+'    '+s[i:]
    open(p,'w',encoding='utf-8').write(s)
print('icon aliases added')
PY
for F in ic_launcher_bold ic_launcher_gold ic_launcher_goldbold; do for D in android/app/src/main/res/mipmap-*; do [ -f $D/$F.png ] || { [ -f $D/ic_launcher.png ] && cp $D/ic_launcher.png $D/$F.png && echo "::warning::$F artwork missing, using the default icon instead"; }; done; done
for D in android/app/src/main/res/mipmap-*; do for F in ic_launcher ic_launcher_bold ic_launcher_gold ic_launcher_goldbold; do [ -f $D/${F}_round.png ] || { [ -f $D/$F.png ] && cp $D/$F.png $D/${F}_round.png; }; done; done
for N in IconDefault IconBold IconGold IconGoldBold; do grep -q "android:name=\".$N\"" "$MAN" || { echo "::error::Icon alias $N missing from the manifest"; exit 1; }; done
for F in ic_launcher_bold ic_launcher_gold ic_launcher_goldbold; do [ -f android/app/src/main/res/mipmap-xxhdpi/$F.png ] || { echo "::error::Icon artwork $F missing (copy the icons/res folder from the zip)"; exit 1; }; done
for F in ic_launcher_bold_round ic_launcher_gold_round ic_launcher_goldbold_round; do [ -f android/app/src/main/res/mipmap-xxhdpi/$F.png ] || { echo "::error::Icon artwork $F missing"; ls android/app/src/main/res/mipmap-xxhdpi; exit 1; }; done
