set -e
for X in icons/res icons/splash.png android-src/SafPlugin.java; do [ -e "$X" ] || { echo "::error::Missing $X in the repo (it must sit next to build.sh)"; exit 1; }; done
P=android/app/src/main/java/$PKGPATH
sed "s/^package .*;/package $APPID;/" android-src/SafPlugin.java > $P/SafPlugin.java
cat > $P/IconPlugin.java <<'J'
package __APPID__;
import android.content.ComponentName;
import android.content.pm.PackageManager;
import com.getcapacitor.JSObject;
import com.getcapacitor.Plugin;
import com.getcapacitor.PluginCall;
import com.getcapacitor.PluginMethod;
import com.getcapacitor.annotation.CapacitorPlugin;
@CapacitorPlugin(name = "Icons")
public class IconPlugin extends Plugin {
  private static final String[][] ICONS = {
    {"default", "IconDefault"}, {"bold", "IconBold"}, {"gold", "IconGold"}, {"goldbold", "IconGoldBold"},
    {"sticky", "IconSticky"}, {"stickydark", "IconStickyDark"}
  };
  private ComponentName cn(String alias) {
    return new ComponentName(getContext().getPackageName(), "__APPID__." + alias);
  }
  @PluginMethod
  public void setIcon(PluginCall call) {
    String name = call.getString("name");
    String target = null;
    for (String[] i : ICONS) { if (i[0].equals(name)) target = i[1]; }
    if (target == null) { call.reject("Unknown icon"); return; }
    PackageManager pm = getContext().getPackageManager();
    try {
      pm.setComponentEnabledSetting(cn(target), PackageManager.COMPONENT_ENABLED_STATE_ENABLED, PackageManager.DONT_KILL_APP);
      for (String[] i : ICONS) {
        if (!i[1].equals(target)) {
          pm.setComponentEnabledSetting(cn(i[1]), PackageManager.COMPONENT_ENABLED_STATE_DISABLED, PackageManager.DONT_KILL_APP);
        }
      }
      call.resolve();
    } catch (Exception e) {
      call.reject("Could not change icon: " + e.getMessage());
    }
  }
  @PluginMethod
  public void getIcon(PluginCall call) {
    PackageManager pm = getContext().getPackageManager();
    String found = "default";
    for (String[] i : ICONS) {
      if (pm.getComponentEnabledSetting(cn(i[1])) == PackageManager.COMPONENT_ENABLED_STATE_ENABLED) { found = i[0]; break; }
    }
    JSObject r = new JSObject();
    r.put("name", found);
    call.resolve(r);
  }
}
J
sed -i "s/__APPID__/$APPID/g" $P/IconPlugin.java
cat > $P/AppActivity.java <<J
package $APPID;
import android.os.Bundle;
import com.getcapacitor.BridgeActivity;
public class AppActivity extends BridgeActivity {
  @Override public void onCreate(Bundle b) { registerPlugin(SafPlugin.class); registerPlugin(IconPlugin.class); super.onCreate(b); }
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
    for n,r,on in(('IconDefault','ic_launcher','true'),('IconBold','ic_launcher_bold','false'),('IconGold','ic_launcher_gold','false'),('IconGoldBold','ic_launcher_goldbold','false'),('IconSticky','ic_launcher_sticky','false'),('IconStickyDark','ic_launcher_stickydark','false')):
        al+='\n        <activity-alias android:name=".%s" android:targetActivity=".MainActivity" android:enabled="%s" android:exported="true" android:icon="@mipmap/%s" android:roundIcon="@mipmap/%s_round" android:label="@string/app_name">\n            <intent-filter>\n                <action android:name="android.intent.action.MAIN" />\n                <category android:name="android.intent.category.LAUNCHER" />\n            </intent-filter>\n        </activity-alias>\n'%(n,on,r,r)
    i=s.rindex('</application>');s=s[:i]+al+'    '+s[i:]
    open(p,'w',encoding='utf-8').write(s)
print('icon aliases added')
PY
for F in ic_launcher_bold ic_launcher_gold ic_launcher_goldbold ic_launcher_sticky ic_launcher_stickydark; do for D in android/app/src/main/res/mipmap-*; do [ -f $D/$F.png ] || { [ -f $D/ic_launcher.png ] && cp $D/ic_launcher.png $D/$F.png && echo "::warning::$F artwork missing, using the default icon instead"; }; done; done
for D in android/app/src/main/res/mipmap-*; do for F in ic_launcher ic_launcher_bold ic_launcher_gold ic_launcher_goldbold ic_launcher_sticky ic_launcher_stickydark; do [ -f $D/${F}_round.png ] || { [ -f $D/$F.png ] && cp $D/$F.png $D/${F}_round.png; }; done; done
for N in IconDefault IconBold IconGold IconGoldBold IconSticky IconStickyDark; do grep -q "android:name=\".$N\"" "$MAN" || { echo "::error::Icon alias $N missing from the manifest"; exit 1; }; done
for F in ic_launcher_bold ic_launcher_gold ic_launcher_goldbold ic_launcher_sticky ic_launcher_stickydark; do [ -f android/app/src/main/res/mipmap-xxhdpi/$F.png ] || { echo "::error::Icon artwork $F missing (copy the icons/res folder from the zip)"; exit 1; }; done
for F in ic_launcher_bold_round ic_launcher_gold_round ic_launcher_goldbold_round ic_launcher_sticky_round ic_launcher_stickydark_round; do [ -f android/app/src/main/res/mipmap-xxhdpi/$F.png ] || { echo "::error::Icon artwork $F missing"; ls android/app/src/main/res/mipmap-xxhdpi; exit 1; }; done
