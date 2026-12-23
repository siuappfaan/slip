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
  private static final String[] COLORS = {"yellow", "orange", "red", "purple", "green", "teal", "blue", "grey", "pink"};
  private static final String[] MODES = {"light", "dark"};
  private static String cap(String s) { return s.substring(0, 1).toUpperCase() + s.substring(1); }
  private ComponentName cn(String color, String mode) {
    return new ComponentName(getContext().getPackageName(), "__APPID__.Icon" + cap(color) + cap(mode));
  }
  @PluginMethod
  public void setIcon(PluginCall call) {
    String name = call.getString("name");
    String[] parts = name == null ? new String[0] : name.split("_");
    String tc = null, tm = null;
    if (parts.length == 2) {
      for (String c : COLORS) { if (c.equals(parts[0])) tc = c; }
      for (String m : MODES) { if (m.equals(parts[1])) tm = m; }
    }
    if (tc == null || tm == null) { call.reject("Unknown icon"); return; }
    PackageManager pm = getContext().getPackageManager();
    try {
      pm.setComponentEnabledSetting(cn(tc, tm), PackageManager.COMPONENT_ENABLED_STATE_ENABLED, PackageManager.DONT_KILL_APP);
      for (String c : COLORS) {
        for (String m : MODES) {
          if (c.equals(tc) && m.equals(tm)) continue;
          pm.setComponentEnabledSetting(cn(c, m), PackageManager.COMPONENT_ENABLED_STATE_DISABLED, PackageManager.DONT_KILL_APP);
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
    String found = "blue_light";
    for (String c : COLORS) {
      for (String m : MODES) {
        if (pm.getComponentEnabledSetting(cn(c, m)) == PackageManager.COMPONENT_ENABLED_STATE_ENABLED) { found = c + "_" + m; }
      }
    }
    JSObject r = new JSObject();
    r.put("name", found);
    call.resolve(r);
  }
}
J
sed -i "s/__APPID__/$APPID/g" $P/IconPlugin.java
cat > $P/ShareInPlugin.java <<'J'
package __APPID__;
import android.content.Intent;
import com.getcapacitor.JSObject;
import com.getcapacitor.Plugin;
import com.getcapacitor.PluginCall;
import com.getcapacitor.PluginMethod;
import com.getcapacitor.annotation.CapacitorPlugin;
@CapacitorPlugin(name = "ShareIn")
public class ShareInPlugin extends Plugin {
  private static ShareInPlugin inst = null;
  private static boolean listening = false;
  private static String pendingText = null;
  private static String pendingSubject = null;
  @Override
  public void load() { inst = this; }
  static void deliver(Intent i) {
    if (i == null || !Intent.ACTION_SEND.equals(i.getAction())) return;
    String t = i.getStringExtra(Intent.EXTRA_TEXT);
    String s = i.getStringExtra(Intent.EXTRA_SUBJECT);
    i.removeExtra(Intent.EXTRA_TEXT);
    i.removeExtra(Intent.EXTRA_SUBJECT);
    if (t == null && s == null) return;
    if (inst != null && listening) { inst.fire(t, s); } else { pendingText = t; pendingSubject = s; }
  }
  private void fire(String t, String s) {
    JSObject d = new JSObject();
    d.put("text", t == null ? "" : t);
    d.put("subject", s == null ? "" : s);
    notifyListeners("shared", d, true);
  }
  @PluginMethod
  public void ready(PluginCall call) {
    listening = true;
    JSObject r = new JSObject();
    if (pendingText != null || pendingSubject != null) {
      r.put("text", pendingText == null ? "" : pendingText);
      r.put("subject", pendingSubject == null ? "" : pendingSubject);
    }
    pendingText = null;
    pendingSubject = null;
    call.resolve(r);
  }
}
J
sed -i "s/__APPID__/$APPID/g" $P/ShareInPlugin.java
cat > $P/BackupPlugin.java <<'J'
package __APPID__;
import android.app.Activity;
import android.content.Intent;
import android.net.Uri;
import android.util.Base64;
import androidx.activity.result.ActivityResult;
import com.getcapacitor.JSObject;
import com.getcapacitor.Plugin;
import com.getcapacitor.PluginCall;
import com.getcapacitor.PluginMethod;
import com.getcapacitor.annotation.ActivityCallback;
import com.getcapacitor.annotation.CapacitorPlugin;
import java.io.ByteArrayOutputStream;
import java.io.InputStream;
import java.io.OutputStream;
@CapacitorPlugin(name = "Backup")
public class BackupPlugin extends Plugin {
  @PluginMethod
  public void save(PluginCall call) {
    if (call.getString("data") == null) { call.reject("No data"); return; }
    Intent i = new Intent(Intent.ACTION_CREATE_DOCUMENT);
    i.addCategory(Intent.CATEGORY_OPENABLE);
    i.setType("application/zip");
    i.putExtra(Intent.EXTRA_TITLE, call.getString("name", "Slip-backup.zip"));
    startActivityForResult(call, i, "saveDone");
  }
  @ActivityCallback
  private void saveDone(PluginCall call, ActivityResult result) {
    if (call == null) return;
    JSObject r = new JSObject();
    if (result.getResultCode() != Activity.RESULT_OK || result.getData() == null || result.getData().getData() == null) {
      r.put("saved", false);
      call.resolve(r);
      return;
    }
    Uri u = result.getData().getData();
    try {
      byte[] b = Base64.decode(call.getString("data"), Base64.DEFAULT);
      OutputStream os = getContext().getContentResolver().openOutputStream(u);
      if (os == null) { call.reject("Could not open the file"); return; }
      try { os.write(b); os.flush(); } finally { os.close(); }
      r.put("saved", true);
      call.resolve(r);
    } catch (Exception e) {
      call.reject("Could not save the backup: " + e.getMessage());
    }
  }
  @PluginMethod
  public void pick(PluginCall call) {
    Intent i = new Intent(Intent.ACTION_OPEN_DOCUMENT);
    i.addCategory(Intent.CATEGORY_OPENABLE);
    i.setType("*/*");
    i.putExtra(Intent.EXTRA_MIME_TYPES, new String[]{"application/zip", "application/x-zip-compressed", "application/octet-stream"});
    startActivityForResult(call, i, "pickDone");
  }
  @ActivityCallback
  private void pickDone(PluginCall call, ActivityResult result) {
    if (call == null) return;
    JSObject r = new JSObject();
    if (result.getResultCode() != Activity.RESULT_OK || result.getData() == null || result.getData().getData() == null) {
      call.resolve(r);
      return;
    }
    Uri u = result.getData().getData();
    try {
      InputStream in = getContext().getContentResolver().openInputStream(u);
      if (in == null) { call.reject("Could not open the file"); return; }
      ByteArrayOutputStream out = new ByteArrayOutputStream();
      byte[] buf = new byte[65536];
      int n;
      long total = 0;
      try {
        while ((n = in.read(buf)) > 0) {
          total += n;
          if (total > 150L * 1024L * 1024L) { call.reject("That file is too large"); return; }
          out.write(buf, 0, n);
        }
      } finally { in.close(); }
      r.put("data", Base64.encodeToString(out.toByteArray(), Base64.NO_WRAP));
      call.resolve(r);
    } catch (Exception e) {
      call.reject("Could not read the file: " + e.getMessage());
    }
  }
}
J
sed -i "s/__APPID__/$APPID/g" $P/BackupPlugin.java
cat > $P/AppActivity.java <<J
package $APPID;
import android.content.Intent;
import android.os.Bundle;
import com.getcapacitor.BridgeActivity;
public class AppActivity extends BridgeActivity {
  @Override public void onCreate(Bundle b) { registerPlugin(SafPlugin.class); registerPlugin(IconPlugin.class); registerPlugin(ShareInPlugin.class); registerPlugin(BackupPlugin.class); super.onCreate(b); ShareInPlugin.deliver(getIntent()); }
  @Override protected void onNewIntent(Intent i) { super.onNewIntent(i); ShareInPlugin.deliver(i); }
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
if 'android:name=".IconBlueDark"' not in s:
    m=re.search(r'<activity\b(?:(?!</activity>).)*?android:name="\.MainActivity"(?:(?!</activity>).)*?</activity>',s,re.S)
    if not m: sys.exit('MainActivity not found in manifest')
    a=m.group(0)
    a2=re.sub(r'\s*<intent-filter>(?:(?!</intent-filter>).)*?android\.intent\.category\.LAUNCHER(?:(?!</intent-filter>).)*?</intent-filter>','',a,flags=re.S)
    if a2==a: sys.exit('LAUNCHER entry not found')
    a2=a2.replace('</activity>','''    <intent-filter>
                <action android:name="android.intent.action.SEND" />
                <category android:name="android.intent.category.DEFAULT" />
                <data android:mimeType="text/plain" />
            </intent-filter>
        </activity>''',1)
    s=s.replace(a,a2);al=''
    for n,r,on in [('Icon'+c.capitalize()+m.capitalize(),'ic_launcher_%s_%s'%(c,m),'true' if (c,m)==('blue','light') else 'false') for c in 'yellow orange red purple green teal blue grey pink'.split() for m in ('light','dark')]:
        al+='\n        <activity-alias android:name=".%s" android:targetActivity=".MainActivity" android:enabled="%s" android:exported="true" android:icon="@mipmap/%s" android:roundIcon="@mipmap/%s_round" android:label="@string/app_name">\n            <intent-filter>\n                <action android:name="android.intent.action.MAIN" />\n                <category android:name="android.intent.category.LAUNCHER" />\n            </intent-filter>\n        </activity-alias>\n'%(n,on,r,r)
    i=s.rindex('</application>');s=s[:i]+al+'    '+s[i:]
    open(p,'w',encoding='utf-8').write(s)
print('icon aliases added')
PY
grep -q 'android.intent.action.SEND' "$MAN" || { echo "::error::Share entry missing from the manifest"; exit 1; }
cap() { echo "$(echo ${1:0:1} | tr a-z A-Z)${1:1}"; }
for C in yellow orange red purple green teal blue grey pink; do
  for M in light dark; do
    N="ic_launcher_${C}_${M}"
    grep -q "android:name=\".Icon$(cap $C)$(cap $M)\"" "$MAN" || { echo "::error::Icon alias Icon$(cap $C)$(cap $M) missing from the manifest"; exit 1; }
    for S in "" _round _foreground; do
      [ -f android/app/src/main/res/mipmap-xxhdpi/$N$S.png ] || { echo "::error::Icon artwork $N$S missing (replace the whole icons folder with the one from the zip)"; exit 1; }
    done
  done
done
for F in ic_launcher ic_launcher_round ic_launcher_foreground ic_launcher_mono; do [ -f android/app/src/main/res/mipmap-xxhdpi/$F.png ] || { echo "::error::Icon artwork $F missing (replace the whole icons folder with the one from the zip)"; exit 1; }; done

# default app icon: light blue
for D in android/app/src/main/res/mipmap-*; do
  for S in "" _round _foreground; do
    for E in png xml; do
      if [ -f "$D/ic_launcher_blue_light$S.$E" ]; then cp "$D/ic_launcher_blue_light$S.$E" "$D/ic_launcher$S.$E"; fi
    done
  done
done
