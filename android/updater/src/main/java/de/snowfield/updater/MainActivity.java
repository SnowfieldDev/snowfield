package de.snowfield.updater;

import android.app.Activity;
import android.app.PendingIntent;
import android.content.Intent;
import android.content.pm.PackageInfo;
import android.content.pm.PackageInstaller;
import android.content.pm.PackageManager;
import android.content.pm.Signature;
import android.graphics.Typeface;
import android.net.Uri;
import android.os.Build;
import android.os.Bundle;
import android.provider.Settings;
import android.view.Gravity;
import android.widget.Button;
import android.widget.LinearLayout;
import android.widget.ScrollView;
import android.widget.TextView;
import java.io.ByteArrayOutputStream;
import java.io.File;
import java.io.FileInputStream;
import java.io.FileOutputStream;
import java.io.IOException;
import java.io.InputStream;
import java.io.OutputStream;
import java.net.HttpURLConnection;
import java.net.URL;
import java.security.MessageDigest;
import java.util.Arrays;
import org.json.JSONObject;

/** Prüft update.json auf der Snowfield-Website, lädt die Snowfield.apk, prüft sie und startet die Installation. */
public class MainActivity extends Activity {
    static final String GAME = "de.snowfield.game", SITE = "https://raw.githubusercontent.com/SnowfieldDev/snowfield/main/", DONE = "de.snowfield.updater.DONE";
    private TextView status;
    private Button go;
    private File ready;          // geprüfte APK
    private volatile boolean busy;

    @Override protected void onCreate(Bundle b) {
        super.onCreate(b);
        int p = (int) (24 * getResources().getDisplayMetrics().density);
        LinearLayout l = new LinearLayout(this);
        l.setOrientation(LinearLayout.VERTICAL); l.setGravity(Gravity.CENTER); l.setPadding(p, p, p, p);
        TextView t = new TextView(this);
        t.setText("SNOWFIELD Updater"); t.setTextSize(28); t.setTextColor(0xffffffff); t.setTypeface(Typeface.DEFAULT_BOLD); t.setGravity(Gravity.CENTER);
        status = new TextView(this);
        status.setTextSize(17); status.setTextColor(0xffc3d2e8); status.setGravity(Gravity.CENTER); status.setPadding(0, p, 0, p);
        go = new Button(this);
        l.addView(t); l.addView(status); l.addView(go);
        ScrollView s = new ScrollView(this);
        s.setFillViewport(true); s.setBackgroundColor(0xff08111f); s.addView(l);
        setContentView(s);
        search();
    }

    private void show(String text, String button, Runnable r) {
        runOnUiThread(() -> {
            status.setText(text);
            go.setVisibility(button == null ? android.view.View.GONE : android.view.View.VISIBLE);
            if (button != null) { go.setText(button); go.setOnClickListener(v -> r.run()); }
        });
    }

    private PackageInfo installed() {
        try { return getPackageManager().getPackageInfo(GAME, PackageManager.GET_SIGNATURES); } catch (PackageManager.NameNotFoundException e) { return null; }
    }
    @SuppressWarnings("deprecation") private static long code(PackageInfo i) { return Build.VERSION.SDK_INT >= 28 ? i.getLongVersionCode() : i.versionCode; }

    private void search() {
        if (busy) return;
        busy = true;
        show("Suche nach Updates …", null, null);
        new Thread(() -> {
            try {
                String js = new String(bytes(open(SITE + "update.json?t=" + System.currentTimeMillis())), "UTF-8");
                JSONObject o = new JSONObject(js.startsWith("\uFEFF") ? js.substring(1) : js);
                long vc = o.getLong("versionCode"); String vn = o.getString("versionName"), url = o.getString("apkUrl"), sha = o.getString("sha256").toLowerCase();
                if (!url.startsWith(SITE) || !sha.matches("[0-9a-f]{64}")) throw new IOException("Die Versionsdatei ist ungültig.");
                PackageInfo i = installed();
                if (i != null && code(i) >= vc) { show("Snowfield ist aktuell (Version " + i.versionName + ").\n\nNeue Spielversionen lädt die App beim Start selbst.", "Snowfield starten", this::startGame); return; }
                show((i == null ? "Snowfield ist noch nicht installiert." : "Installiert: Version " + i.versionName) + "\nVerfügbar: Version " + vn, i == null ? "Installieren" : "Aktualisieren", () -> load(url, sha, vc));
            } catch (Exception e) { fail(e); } finally { busy = false; }
        }).start();
    }

    private void load(String url, String sha, long vc) {
        if (busy) return;
        busy = true;
        show("Lade Snowfield …", null, null);
        new Thread(() -> {
            try {
                File f = new File(getCacheDir(), "snowfield.apk");
                MessageDigest md = MessageDigest.getInstance("SHA-256");
                HttpURLConnection h = open(url);
                long n = 0, all = h.getContentLength(); int last = -1;
                try (InputStream in = h.getInputStream(); OutputStream out = new FileOutputStream(f)) {
                    byte[] b = new byte[65536]; int k;
                    while ((k = in.read(b)) > 0) {
                        out.write(b, 0, k); md.update(b, 0, k); n += k;
                        int pc = all > 0 ? (int) (n * 100 / all) : 0;
                        if (pc != last) { last = pc; show("Lade Snowfield … " + pc + " %", null, null); }
                    }
                }
                StringBuilder s = new StringBuilder();
                for (byte x : md.digest()) s.append(String.format("%02x", x));
                if (!s.toString().equals(sha)) throw new IOException("Die Prüfung der Datei ist fehlgeschlagen.");
                PackageInfo a = getPackageManager().getPackageArchiveInfo(f.getPath(), PackageManager.GET_SIGNATURES);
                if (a == null || !GAME.equals(a.packageName) || code(a) != vc) throw new IOException("Die geladene Datei ist keine passende Snowfield-App.");
                ready = f;
                step();
            } catch (Exception e) { fail(e); } finally { busy = false; }
        }).start();
    }

    /** Nächster nötiger Schritt: alte App mit anderer Signatur entfernen, Erlaubnis holen oder installieren. */
    private void step() {
        PackageInfo i = installed(), a = getPackageManager().getPackageArchiveInfo(ready.getPath(), PackageManager.GET_SIGNATURES);
        Signature[] x = i == null ? null : i.signatures, y = a == null ? null : a.signatures;
        if (x != null && y != null && !Arrays.equals(x, y)) {
            show("Die alte Snowfield-App hat eine andere Signatur. Android kann sie deshalb nicht überschreiben.\n\nLösche sie einmal und tippe danach hier auf Weiter. Dein Konto bleibt online erhalten, du meldest dich nur neu an.", "Alte App löschen",
                () -> { startActivity(new Intent(Intent.ACTION_DELETE, Uri.parse("package:" + GAME))); show("Wenn die alte App gelöscht ist, geht es hier weiter.", "Weiter", this::step); });
        } else if (Build.VERSION.SDK_INT >= 26 && !getPackageManager().canRequestPackageInstalls()) {
            show("Erlaube dem Snowfield Updater das Installieren von Apps und tippe danach auf Weiter.", "Einstellungen öffnen",
                () -> { startActivity(new Intent(Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES, Uri.parse("package:" + getPackageName()))); show("Ist die Erlaubnis an, geht es hier weiter.", "Weiter", this::step); });
        } else show("Snowfield ist geladen und geprüft.", "Jetzt installieren", this::install);
    }

    private void install() {
        if (busy) return;
        busy = true;
        show("Installation wird vorbereitet …", null, null);
        new Thread(() -> {
            try {
                PackageInstaller pi = getPackageManager().getPackageInstaller();
                PackageInstaller.SessionParams sp = new PackageInstaller.SessionParams(PackageInstaller.SessionParams.MODE_FULL_INSTALL);
                sp.setAppPackageName(GAME);
                int id = pi.createSession(sp);
                try (PackageInstaller.Session s = pi.openSession(id)) {
                    try (OutputStream out = s.openWrite("snowfield", 0, ready.length()); InputStream in = new FileInputStream(ready)) {
                        byte[] b = new byte[65536]; int k;
                        while ((k = in.read(b)) > 0) out.write(b, 0, k);
                        s.fsync(out);
                    }
                    int fl = PendingIntent.FLAG_UPDATE_CURRENT | (Build.VERSION.SDK_INT >= 31 ? PendingIntent.FLAG_MUTABLE : 0);
                    s.commit(PendingIntent.getActivity(this, id, new Intent(this, MainActivity.class).setAction(DONE), fl).getIntentSender());
                }
            } catch (Exception e) { fail(e); } finally { busy = false; }
        }).start();
    }

    @SuppressWarnings("deprecation") @Override protected void onNewIntent(Intent i) {
        super.onNewIntent(i);
        if (!DONE.equals(i.getAction())) return;
        int st = i.getIntExtra(PackageInstaller.EXTRA_STATUS, PackageInstaller.STATUS_FAILURE);
        if (st == PackageInstaller.STATUS_PENDING_USER_ACTION) {
            Intent c = i.getParcelableExtra(Intent.EXTRA_INTENT);
            if (c != null) startActivity(c);
            show("Bestätige die Installation.", "Noch einmal versuchen", this::install);
        } else if (st == PackageInstaller.STATUS_SUCCESS) show("Snowfield ist installiert.", "Snowfield starten", this::startGame);
        else show("Die Installation wurde abgebrochen oder ist fehlgeschlagen.", "Noch einmal versuchen", this::step);
    }

    private void startGame() { Intent i = getPackageManager().getLaunchIntentForPackage(GAME); if (i != null) startActivity(i); }
    private void fail(Exception e) { show("Das hat nicht geklappt: " + e.getMessage() + "\n\nPrüfe deine Internetverbindung.", "Nach Updates suchen", this::search); }

    private static HttpURLConnection open(String u) throws IOException {
        HttpURLConnection h = (HttpURLConnection) new URL(u).openConnection();
        h.setConnectTimeout(15000); h.setReadTimeout(30000); h.setUseCaches(false);
        if (h.getResponseCode() != 200) throw new IOException("Die Website antwortet mit HTTP " + h.getResponseCode() + ".");
        return h;
    }
    private static byte[] bytes(HttpURLConnection h) throws IOException {
        try (InputStream in = h.getInputStream()) {
            ByteArrayOutputStream o = new ByteArrayOutputStream(); byte[] b = new byte[8192]; int n;
            while ((n = in.read(b)) > 0) { o.write(b, 0, n); if (o.size() > 100000) throw new IOException("Die Versionsdatei ist zu groß."); }
            return o.toByteArray();
        } finally { h.disconnect(); }
    }
}
