set -e
P=android/app/src/main/java/$PKGPATH
sed "s/^package .*;/package $APPID;/" android-src/SafPlugin.java > $P/SafPlugin.java
cat > $P/MainActivity.java <<J
package $APPID;
import android.os.Bundle;
import com.getcapacitor.BridgeActivity;
public class MainActivity extends BridgeActivity {
  @Override public void onCreate(Bundle b) { registerPlugin(SafPlugin.class); super.onCreate(b); }
}
J
sed -i "/^dependencies {/a\    implementation 'androidx.documentfile:documentfile:1.0.1'" android/app/build.gradle
cp -r icons/res/* android/app/src/main/res/
find android/app/src/main/res -name 'splash.png' -exec cp icons/splash.png {} \;
sed -i 's/#303F9F/#101214/g;s/#3F51B5/#101214/g' android/app/src/main/res/values/colors.xml 2>/dev/null || true
