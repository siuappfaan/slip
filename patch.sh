set -e
P=android/app/src/main/java/com/quicknote/app
cp android-src/SafPlugin.java $P/
cat > $P/MainActivity.java <<'J'
package com.quicknote.app;
import android.os.Bundle;
import com.getcapacitor.BridgeActivity;
public class MainActivity extends BridgeActivity {
  @Override public void onCreate(Bundle b) { registerPlugin(SafPlugin.class); super.onCreate(b); }
}
J
sed -i "/^dependencies {/a\    implementation 'androidx.documentfile:documentfile:1.0.1'" android/app/build.gradle
