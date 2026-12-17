set -e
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
python3 scripts/aliases.py android/app/src/main/AndroidManifest.xml || echo "::warning::Alternate app icons were not enabled (manifest layout not recognised). The app still builds."
