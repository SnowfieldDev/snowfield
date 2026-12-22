package de.snowfield.game;

import android.app.Activity;
import android.app.AlertDialog;
import android.content.Intent;
import android.net.Uri;
import android.os.Build;
import android.os.Bundle;
import android.os.Handler;
import android.os.Looper;
import android.view.View;
import android.view.WindowManager;
import android.webkit.RenderProcessGoneDetail;
import android.webkit.WebChromeClient;
import android.webkit.WebResourceRequest;
import android.webkit.WebResourceResponse;
import android.webkit.WebSettings;
import android.webkit.WebView;
import android.webkit.WebViewClient;
import java.io.ByteArrayInputStream;
import java.io.File;
import java.io.IOException;
import java.util.HashMap;
import java.util.Map;

/** Zeigt das Spiel im Vollbild. Die Dateien kommen aus der App oder aus dem zuletzt geladenen Update. */
public class MainActivity extends Activity {
    static final String HOST = "appassets.androidplatform.net";
    static final String START = "https://" + HOST + "/assets/index.html";
    private final Handler ui = new Handler(Looper.getMainLooper());
    private WebView web;
    private GameUpdater updater;
    private volatile boolean busy, asking, resumed;
    private volatile GameUpdater.Manifest pending;
    private long lastCheck;

    @Override protected void onCreate(Bundle b) {
        super.onCreate(b);
        getWindow().addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON);
        if (Build.VERSION.SDK_INT >= 28)
            getWindow().getAttributes().layoutInDisplayCutoutMode = WindowManager.LayoutParams.LAYOUT_IN_DISPLAY_CUTOUT_MODE_SHORT_EDGES;
        updater = new GameUpdater(this);
        makeWeb();
        ui.postDelayed(tick, 15000);
    }

    private void makeWeb() {
        web = new WebView(this);
        web.setBackgroundColor(0xff000000);
        WebSettings s = web.getSettings();
        s.setJavaScriptEnabled(true);
        s.setDomStorageEnabled(true);
        s.setMediaPlaybackRequiresUserGesture(false);
        s.setAllowFileAccess(false);
        s.setAllowContentAccess(false);
        web.setOverScrollMode(View.OVER_SCROLL_NEVER);
        web.setWebChromeClient(new WebChromeClient());
        web.setWebViewClient(new WebViewClient() {
            @Override public WebResourceResponse shouldInterceptRequest(WebView v, WebResourceRequest r) { return serve(r); }
            @Override public boolean shouldOverrideUrlLoading(WebView v, WebResourceRequest r) {
                if (HOST.equals(r.getUrl().getHost())) return false;
                String sch = r.getUrl().getScheme();
                if ("https".equals(sch) || "http".equals(sch))
                    try { startActivity(new Intent(Intent.ACTION_VIEW, r.getUrl())); } catch (Exception ignored) { }
                return true;
            }
            @Override public boolean onRenderProcessGone(WebView v, RenderProcessGoneDetail d) {
                if (v == web) { v.destroy(); makeWeb(); } // zu wenig Speicher: neu starten statt schwarzem Bild
                return true;
            }
        });
        setContentView(web);
        web.loadUrl(START);
    }

    /** Liefert /assets/… aus; unterstützt Teilabrufe, damit Videos spulen können. */
    private WebResourceResponse serve(WebResourceRequest r) {
        Uri u = r.getUrl();
        if (!HOST.equals(u.getHost())) return null;
        String path = u.getPath() == null ? "" : u.getPath();
        Map<String, String> h = new HashMap<>();
        try {
            if (!path.startsWith("/assets/") || path.contains("..")) throw new IOException("ungültig");
            path = path.substring(8);
            byte[] d = updater.read(path);
            String mime = mime(path), enc = mime.startsWith("text/") ? "utf-8" : null;
            h.put("Accept-Ranges", "bytes");
            h.put("Cache-Control", "no-store");
            String range = null;
            for (Map.Entry<String, String> e : r.getRequestHeaders().entrySet()) if ("range".equalsIgnoreCase(e.getKey())) range = e.getValue();
            if (range != null && range.matches("bytes=\\d+-\\d*")) {
                String[] p = range.substring(6).split("-", -1);
                int a = Integer.parseInt(p[0]), z = p[1].isEmpty() ? d.length - 1 : Math.min(d.length - 1, Integer.parseInt(p[1]));
                if (a <= z) {
                    h.put("Content-Range", "bytes " + a + "-" + z + "/" + d.length);
                    h.put("Content-Length", String.valueOf(z - a + 1));
                    return new WebResourceResponse(mime, enc, 206, "Partial Content", h, new ByteArrayInputStream(d, a, z - a + 1));
                }
            }
            h.put("Content-Length", String.valueOf(d.length));
            return new WebResourceResponse(mime, enc, 200, "OK", h, new ByteArrayInputStream(d));
        } catch (Exception e) {
            return new WebResourceResponse("text/plain", "utf-8", 404, "Not Found", h, new ByteArrayInputStream(new byte[0]));
        }
    }

    private static String mime(String p) {
        if (p.endsWith(".html")) return "text/html";
        if (p.endsWith(".js")) return "text/javascript";
        if (p.endsWith(".css")) return "text/css";
        if (p.endsWith(".json")) return "application/json";
        if (p.endsWith(".jpg") || p.endsWith(".jpeg")) return "image/jpeg";
        if (p.endsWith(".png")) return "image/png";
        if (p.endsWith(".mp4")) return "video/mp4";
        return "application/octet-stream";
    }

    // ---------- Updates ----------
    private final Runnable tick = new Runnable() { public void run() { offer(); ui.postDelayed(this, 15000); } };

    private void check() {
        long now = System.currentTimeMillis();
        if (busy || pending != null || now - lastCheck < 300000) return;
        lastCheck = now;
        new Thread(() -> {
            try {
                GameUpdater.Manifest m = updater.findUpdate();
                if (m != null) ui.post(() -> { pending = m; offer(); });
            } catch (Exception e) { lastCheck = 0; } // offline: beim nächsten Öffnen erneut versuchen
        }).start();
    }

    private void offer() {
        if (pending == null || busy || asking || !resumed) return;
        // Nie mitten in einer Runde stören
        web.evaluateJavascript("(function(){try{return mode==='menu'?1:0}catch(e){return 1}})()", v -> {
            if (pending == null || busy || asking || !resumed || "0".equals(v)) return;
            asking = true;
            new AlertDialog.Builder(this, android.R.style.Theme_DeviceDefault_Dialog_Alert).setTitle("Update verfügbar")
                .setMessage("Es gibt eine neue Version von SNOWFIELD.").setCancelable(false)
                .setNegativeButton("Später", (d, w) -> { pending = null; asking = false; fullscreen(); })
                .setPositiveButton("Jetzt aktualisieren", (d, w) -> { asking = false; install(); }).show();
        });
    }

    private void install() {
        GameUpdater.Manifest m = pending;
        if (m == null) return;
        busy = true;
        AlertDialog p = new AlertDialog.Builder(this, android.R.style.Theme_DeviceDefault_Dialog_Alert).setTitle("Update wird geladen")
            .setMessage("Bitte kurz warten …").setCancelable(false).show();
        new Thread(() -> {
            boolean ok;
            try { updater.install(m, (i, n) -> ui.post(() -> p.setMessage("Datei " + i + " von " + n))); ok = true; } catch (Exception e) { ok = false; }
            final boolean done = ok;
            ui.post(() -> {
                busy = false; pending = null;
                if (isFinishing() || isDestroyed()) return;
                p.dismiss(); fullscreen();
                if (done) web.loadUrl(START);
                else new AlertDialog.Builder(this, android.R.style.Theme_DeviceDefault_Dialog_Alert).setTitle("Update nicht geladen")
                    .setMessage("Prüfe deine Internetverbindung und öffne die App noch einmal. Du kannst mit der bisherigen Version weiterspielen.")
                    .setPositiveButton("OK", null).show();
            });
        }).start();
    }

    // ---------- Vollbild ----------
    private void fullscreen() {
        getWindow().getDecorView().setSystemUiVisibility(View.SYSTEM_UI_FLAG_IMMERSIVE_STICKY | View.SYSTEM_UI_FLAG_FULLSCREEN
            | View.SYSTEM_UI_FLAG_HIDE_NAVIGATION | View.SYSTEM_UI_FLAG_LAYOUT_STABLE
            | View.SYSTEM_UI_FLAG_LAYOUT_FULLSCREEN | View.SYSTEM_UI_FLAG_LAYOUT_HIDE_NAVIGATION);
    }
    @Override public void onWindowFocusChanged(boolean f) { super.onWindowFocusChanged(f); if (f) fullscreen(); }
    @Override protected void onResume() { super.onResume(); resumed = true; web.onResume(); fullscreen(); check(); }
    @Override protected void onPause() { resumed = false; web.onPause(); super.onPause(); }
    @Override protected void onDestroy() { ui.removeCallbacksAndMessages(null); web.destroy(); super.onDestroy(); }
    @Override public void onBackPressed() {
        new AlertDialog.Builder(this, android.R.style.Theme_DeviceDefault_Dialog_Alert).setMessage("SNOWFIELD beenden?")
            .setNegativeButton("Abbrechen", null).setPositiveButton("Beenden", (d, w) -> finish()).show();
    }
}
