package com.slip.app;
import android.app.Activity;
import android.content.ComponentName;
import android.content.Intent;
import android.content.pm.PackageManager;
import android.net.Uri;
import android.provider.DocumentsContract;
import androidx.activity.result.ActivityResult;
import androidx.documentfile.provider.DocumentFile;
import com.getcapacitor.*;
import com.getcapacitor.annotation.*;
import java.io.*;

// Safety by design: the only delete is remove(), which the app calls solely from the Archive folder after a confirmation.
@CapacitorPlugin(name = "Saf")
public class SafPlugin extends Plugin {
  private static final int RW = Intent.FLAG_GRANT_READ_URI_PERMISSION | Intent.FLAG_GRANT_WRITE_URI_PERMISSION;
  private DocumentFile f(String u) { return DocumentFile.fromTreeUri(getContext(), Uri.parse(u)); }
  private JSObject uri(Uri u) { JSObject o = new JSObject(); o.put("uri", u.toString()); return o; }
  private Uri doc(String s) {
    Uri u = Uri.parse(s);
    return DocumentsContract.isDocumentUri(getContext(), u) ? u
      : DocumentsContract.buildDocumentUriUsingTree(u, DocumentsContract.getTreeDocumentId(u));
  }

  @PluginMethod public void pick(PluginCall c) {
    Intent i = new Intent(Intent.ACTION_OPEN_DOCUMENT_TREE);
    i.addFlags(RW | Intent.FLAG_GRANT_PERSISTABLE_URI_PERMISSION);
    startActivityForResult(c, i, "picked");
  }
  @ActivityCallback private void picked(PluginCall c, ActivityResult r) {
    if (c == null) return;
    if (r.getResultCode() != Activity.RESULT_OK || r.getData() == null) { c.reject("cancelled"); return; }
    Uri u = r.getData().getData();
    getContext().getContentResolver().takePersistableUriPermission(u, RW);
    c.resolve(uri(u));
  }
  @PluginMethod public void list(PluginCall c) {
    try {
      JSArray a = new JSArray();
      for (DocumentFile d : f(c.getString("uri")).listFiles()) {
        JSObject o = uri(d.getUri()); o.put("name", d.getName()); o.put("dir", d.isDirectory()); o.put("mtime", d.lastModified()); a.put(o);
      }
      JSObject r = new JSObject(); r.put("files", a); c.resolve(r);
    } catch (Exception e) { c.reject(String.valueOf(e.getMessage())); }
  }
  @PluginMethod public void read(PluginCall c) {
    try (InputStream s = getContext().getContentResolver().openInputStream(Uri.parse(c.getString("uri")))) {
      ByteArrayOutputStream b = new ByteArrayOutputStream(); byte[] k = new byte[8192]; int n;
      while ((n = s.read(k)) > 0) b.write(k, 0, n);
      JSObject r = new JSObject(); r.put("text", b.toString("UTF-8")); c.resolve(r);
    } catch (Exception e) { c.reject(String.valueOf(e.getMessage())); }
  }
  @PluginMethod public void write(PluginCall c) {
    try (OutputStream s = getContext().getContentResolver().openOutputStream(Uri.parse(c.getString("uri")), "wt")) {
      s.write(c.getString("text", "").getBytes("UTF-8")); c.resolve();
    } catch (Exception e) { c.reject(String.valueOf(e.getMessage())); }
  }
  @PluginMethod public void create(PluginCall c) {
    try {
      DocumentFile p = f(c.getString("parent")), d = Boolean.TRUE.equals(c.getBoolean("dir", false))
        ? p.createDirectory(c.getString("name")) : p.createFile("application/octet-stream", c.getString("name"));
      c.resolve(uri(d.getUri()));
    } catch (Exception e) { c.reject(String.valueOf(e.getMessage())); }
  }
  @PluginMethod public void rename(PluginCall c) {
    try { DocumentFile d = f(c.getString("uri")); d.renameTo(c.getString("name")); c.resolve(uri(d.getUri())); }
    catch (Exception e) { c.reject(String.valueOf(e.getMessage())); }
  }
  @PluginMethod public void move(PluginCall c) {
    try {
      Uri r = DocumentsContract.moveDocument(getContext().getContentResolver(), doc(c.getString("uri")), doc(c.getString("parent")), doc(c.getString("target")));
      if (r == null) throw new Exception("Moving is not supported here");
      c.resolve(uri(r));
    } catch (Exception e) { c.reject(String.valueOf(e.getMessage())); }
  }

  @PluginMethod public void remove(PluginCall c) {
    try {
      DocumentFile d = f(c.getString("uri"));
      if (d == null || !d.exists()) throw new Exception("Not found");
      if (!d.delete()) throw new Exception("Could not delete");
      c.resolve();
    } catch (Exception e) { c.reject(String.valueOf(e.getMessage())); }
  }

  // Launcher icon options: each is an activity-alias added to the manifest by scripts/aliases.py.
  private static final String[] ICONS = {"default", "bold", "gold", "goldbold"};
  private static final String[] ALIAS = {"IconDefault", "IconBold", "IconGold", "IconGoldBold"};
  private ComponentName alias(int i) { return new ComponentName(getContext().getPackageName(), getContext().getPackageName() + "." + ALIAS[i]); }
  private boolean aliasOn(int i) {
    int s = getContext().getPackageManager().getComponentEnabledSetting(alias(i));
    return s == PackageManager.COMPONENT_ENABLED_STATE_ENABLED || (s == PackageManager.COMPONENT_ENABLED_STATE_DEFAULT && i == 0);
  }
  @PluginMethod public void setIcon(PluginCall c) {
    try {
      String n = c.getString("name", "default"); int want = -1;
      for (int i = 0; i < ICONS.length; i++) if (ICONS[i].equals(n)) want = i;
      if (want < 0) throw new Exception("Unknown icon");
      PackageManager pm = getContext().getPackageManager();
      pm.setComponentEnabledSetting(alias(want), PackageManager.COMPONENT_ENABLED_STATE_ENABLED, PackageManager.DONT_KILL_APP);
      for (int i = 0; i < ICONS.length; i++) if (i != want) pm.setComponentEnabledSetting(alias(i), PackageManager.COMPONENT_ENABLED_STATE_DISABLED, PackageManager.DONT_KILL_APP);
      c.resolve();
    } catch (Exception e) { c.reject(String.valueOf(e.getMessage())); }
  }
  @PluginMethod public void getIcon(PluginCall c) {
    try {
      JSObject r = new JSObject(); r.put("name", "default");
      for (int i = 0; i < ICONS.length; i++) if (aliasOn(i)) r.put("name", ICONS[i]);
      c.resolve(r);
    } catch (Exception e) { c.reject(String.valueOf(e.getMessage())); }
  }
}
