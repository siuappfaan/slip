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
  @Override public void onCreate(Bundle b) { registerPlugin(SafPlugin.class); registerPlugin(IconPlugin.class); registerPlugin(ShareInPlugin.class); registerPlugin(BackupPlugin.class); registerPlugin(QuickPlugin.class); super.onCreate(b); ShareInPlugin.deliver(getIntent()); QuickPlugin.deliver(getIntent()); }
  @Override protected void onNewIntent(Intent i) { super.onNewIntent(i); ShareInPlugin.deliver(i); QuickPlugin.deliver(i); }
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
# share sheet entry gets its own icon
python3 - "$MAN" <<'PY'
import re,sys
p=sys.argv[1];s=open(p,encoding='utf-8').read()
if '@mipmap/ic_share' not in s:
    s,n=re.subn(r'<activity\b(?=[^>]*android:name="\.MainActivity")',lambda m:m.group(0)+' android:icon="@mipmap/ic_share" android:roundIcon="@mipmap/ic_share"',s)
    if not n: sys.exit('MainActivity not found for share icon')
    open(p,'w',encoding='utf-8').write(s)
PY
# quick capture: launcher shortcuts and Quick Settings tile
cat > $P/QuickPlugin.java <<'J'
package __APPID__;
import android.content.Context;
import android.content.Intent;
import android.view.inputmethod.InputMethodManager;
import android.webkit.WebView;
import com.getcapacitor.JSObject;
import com.getcapacitor.Plugin;
import com.getcapacitor.PluginCall;
import com.getcapacitor.PluginMethod;
import com.getcapacitor.annotation.CapacitorPlugin;
@CapacitorPlugin(name = "Quick")
public class QuickPlugin extends Plugin {
  private static QuickPlugin inst = null;
  private static boolean listening = false;
  private static String pending = null;
  @Override
  public void load() { inst = this; listening = false; }
  static void deliver(Intent i) {
    if (i == null) return;
    String a = i.getStringExtra("slip_quick");
    i.removeExtra("slip_quick");
    if (a == null || (i.getFlags() & Intent.FLAG_ACTIVITY_LAUNCHED_FROM_HISTORY) != 0) return;
    if (inst != null && listening) {
      JSObject d = new JSObject();
      d.put("action", a);
      inst.notifyListeners("quick", d, true);
    } else { pending = a; }
  }
  @PluginMethod
  public void ready(PluginCall call) {
    listening = true;
    JSObject r = new JSObject();
    if (pending != null) r.put("action", pending);
    pending = null;
    call.resolve(r);
  }
  @PluginMethod
  public void keyboard(PluginCall call) {
    getActivity().runOnUiThread(() -> {
      WebView w = getBridge().getWebView();
      w.requestFocus();
      InputMethodManager m = (InputMethodManager) getContext().getSystemService(Context.INPUT_METHOD_SERVICE);
      m.showSoftInput(w, InputMethodManager.SHOW_IMPLICIT);
      call.resolve();
    });
  }
}
J
cat > $P/QuickActivity.java <<'J'
package __APPID__;
import android.app.Activity;
import android.content.Intent;
import android.os.Bundle;
public class QuickActivity extends Activity {
  @Override
  protected void onCreate(Bundle b) {
    super.onCreate(b);
    String a = getIntent().getAction();
    Intent i = new Intent(this, MainActivity.class);
    i.putExtra("slip_quick", a != null && a.endsWith("NEW_CHECK") ? "check" : "note");
    i.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK | Intent.FLAG_ACTIVITY_CLEAR_TOP | Intent.FLAG_ACTIVITY_SINGLE_TOP);
    startActivity(i);
    finish();
  }
}
J
cat > $P/QuickTileService.java <<'J'
package __APPID__;
import android.annotation.SuppressLint;
import android.annotation.TargetApi;
import android.app.PendingIntent;
import android.content.Intent;
import android.os.Build;
import android.service.quicksettings.Tile;
import android.service.quicksettings.TileService;
@TargetApi(24)
public class QuickTileService extends TileService {
  @Override
  public void onStartListening() {
    Tile t = getQsTile();
    if (t == null) return;
    t.setState(Tile.STATE_INACTIVE);
    t.updateTile();
  }
  @Override
  public void onClick() {
    if (isLocked()) unlockAndRun(this::open); else open();
  }
  @SuppressLint("StartActivityAndCollapseDeprecated")
  @SuppressWarnings("deprecation")
  private void open() {
    Intent i = new Intent(this, QuickActivity.class);
    i.setAction(getPackageName() + ".NEW_NOTE");
    i.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK | Intent.FLAG_ACTIVITY_CLEAR_TASK);
    if (Build.VERSION.SDK_INT >= 34) {
      startActivityAndCollapse(PendingIntent.getActivity(this, 0, i, PendingIntent.FLAG_IMMUTABLE | PendingIntent.FLAG_UPDATE_CURRENT));
    } else {
      startActivityAndCollapse(i);
    }
  }
}
J
for F in QuickPlugin QuickActivity QuickTileService; do sed -i "s/__APPID__/$APPID/g" $P/$F.java; done
RES=android/app/src/main/res
mkdir -p $RES/xml $RES/drawable $RES/values
cat > $RES/values/quick_strings.xml <<'X'
<?xml version="1.0" encoding="utf-8"?>
<resources>
  <string name="q_note">New note</string>
  <string name="q_check">New checklist</string>
</resources>
X
vec() { # file, size, extra first path, stroke colour, glyph
  cat > $RES/drawable/$1.xml <<X
<vector xmlns:android="http://schemas.android.com/apk/res/android" android:width="${2}dp" android:height="${2}dp" android:viewportWidth="24" android:viewportHeight="24">
  $3
  <group android:scaleX="$6" android:scaleY="$6" android:pivotX="12" android:pivotY="12">
    <path android:pathData="$5" android:strokeColor="$4" android:strokeWidth="1.9" android:strokeLineCap="round" android:strokeLineJoin="round" android:fillColor="#00000000" />
  </group>
</vector>
X
}
NOTE="M6,3h8l5,5v13H6z M14,3v5h5 M9,13h6 M9,17h4"
CHECK="M4,7l2,2l3,-4 M12,7h8 M4,16l2,2l3,-4 M12,16h8"
BG='<path android:pathData="M12,0a12,12 0,1 1,0 24a12,12 0,1 1,0 -24z" android:fillColor="#FFFFFF" />'
vec ic_q_note 48 "$BG" "#2F6FE4" "$NOTE" 0.6
vec ic_q_check 48 "$BG" "#2F6FE4" "$CHECK" 0.6
vec ic_q_tile 24 "" "#FFFFFF" "M7,3H17A4,4 0,0 1,21 7V14.5L14.5,21H7A4,4 0,0 1,3 17V7A4,4 0,0 1,7 3Z M21,14.5H17A2.5,2.5 0,0 0,14.5 17V21 M7.5,8.5H15.5 M7.5,12.25H12.5" 1
sc() { echo "  <shortcut android:shortcutId=\"$1\" android:icon=\"@drawable/ic_q_$2\" android:shortcutShortLabel=\"@string/q_$2\" android:shortcutLongLabel=\"@string/q_$2\"><intent android:action=\"$APPID.$3\" android:targetPackage=\"$APPID\" android:targetClass=\"$APPID.QuickActivity\" /></shortcut>"; }
{ echo '<?xml version="1.0" encoding="utf-8"?>'
  echo '<shortcuts xmlns:android="http://schemas.android.com/apk/res/android">'
  sc new_note note NEW_NOTE
  sc new_check check NEW_CHECK
  echo '</shortcuts>'; } > $RES/xml/shortcuts.xml
python3 - "$MAN" <<'PY'
import re,sys
p=sys.argv[1];s=open(p,encoding='utf-8').read()
if 'QuickTileService' not in s:
    s,n=re.subn(r'(\s*</activity-alias>)',r'\n            <meta-data android:name="android.app.shortcuts" android:resource="@xml/shortcuts" />\1',s)
    if not n: sys.exit('No launcher aliases found')
    add="""    <activity android:name=".QuickActivity" android:exported="false" android:taskAffinity="" android:excludeFromRecents="true" android:theme="@android:style/Theme.NoDisplay" />
        <service android:name=".QuickTileService" android:exported="true" android:label="@string/q_note" android:icon="@drawable/ic_q_tile" android:permission="android.permission.BIND_QUICK_SETTINGS_TILE">
            <intent-filter>
                <action android:name="android.service.quicksettings.action.QS_TILE" />
            </intent-filter>
        </service>
    """
    i=s.rindex('</application>');s=s[:i]+add+s[i:]
    open(p,'w',encoding='utf-8').write(s)
print('quick capture added')
PY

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

# share sheet icon: a copy of the light blue artwork, on pure white
for D in android/app/src/main/res/mipmap-*; do
  for E in png xml; do
    if [ -f "$D/ic_launcher_blue_light.$E" ]; then cp "$D/ic_launcher_blue_light.$E" "$D/ic_share.$E"; fi
  done
done

# default app icon: light blue
for D in android/app/src/main/res/mipmap-*; do
  for S in "" _round _foreground; do
    for E in png xml; do
      if [ -f "$D/ic_launcher_blue_light$S.$E" ]; then cp "$D/ic_launcher_blue_light$S.$E" "$D/ic_launcher$S.$E"; fi
    done
  done
done
