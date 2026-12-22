package de.snowfield.game;

import android.content.Context;
import android.content.SharedPreferences;
import android.net.Uri;
import java.io.ByteArrayOutputStream;
import java.io.File;
import java.io.FileInputStream;
import java.io.FileOutputStream;
import java.io.IOException;
import java.io.InputStream;
import java.net.HttpURLConnection;
import java.net.URL;
import java.security.MessageDigest;
import java.util.Iterator;
import java.util.Map;
import java.util.TreeMap;
import org.json.JSONObject;

/** Lädt neue Spieldateien von GitHub. Gleiche Versionsdatei wie bei der iPhone-App. */
class GameUpdater {
    static final String RAW = "https://raw.githubusercontent.com/amax8707-collab/ps1-classic/", MANIFEST = "game-version.json";
    interface Progress { void at(int i, int n); }

    static class Manifest {
        final long build; final String commit, raw; final Map<String, String> files = new TreeMap<>();
        Manifest(String json) throws Exception {
            JSONObject o = new JSONObject(json), f = o.getJSONObject("files");
            raw = json; build = o.getLong("build"); commit = o.getString("commit");
            if (!commit.matches("[0-9a-f]{40}") || !f.has("index.html")) throw new IOException("Versionsdatei ungültig");
            for (Iterator<String> it = f.keys(); it.hasNext(); ) {
                String k = it.next();
                if (!(k.equals("index.html") || k.startsWith("vendor/") || k.startsWith("news/")) || k.contains("..")) throw new IOException("Pfad ungültig");
                files.put(k, f.getJSONObject(k).getString("sha256"));
            }
        }
    }

    private final Context c;
    private final File base;
    private final SharedPreferences prefs;
    private volatile File dir;          // null = mitgelieferte Dateien
    private volatile Manifest current;

    GameUpdater(Context ctx) {
        c = ctx.getApplicationContext(); base = new File(c.getFilesDir(), "spiel"); prefs = c.getSharedPreferences("update", 0);
        try { current = new Manifest(new String(asset(MANIFEST), "UTF-8")); } catch (Exception ignored) { }
        String act = prefs.getString("commit", "");
        if (!act.isEmpty()) try {
            File d = new File(base, act);
            Manifest m = new Manifest(new String(file(new File(d, MANIFEST)), "UTF-8"));
            if (new File(d, "index.html").isFile() && (current == null || m.build > current.build)) { dir = d; current = m; }
        } catch (Exception ignored) { }
    }

    byte[] read(String path) throws IOException { File d = dir; return d != null ? file(new File(d, path)) : asset(path); }

    Manifest findUpdate() throws Exception {
        Manifest m = new Manifest(new String(get(RAW + "main/" + MANIFEST + "?t=" + System.currentTimeMillis()), "UTF-8"));
        return current == null || m.build > current.build ? m : null;
    }

    /** Erst alles in einen neuen Ordner laden und prüfen, dann umschalten: Bricht es ab, bleibt die alte Version unberührt. */
    void install(Manifest m, Progress p) throws Exception {
        File tmp = new File(base, "neu"), dst = new File(base, m.commit);
        wipe(tmp);
        int i = 0;
        for (Map.Entry<String, String> e : m.files.entrySet()) {
            p.at(++i, m.files.size());
            byte[] d = null;
            if (current != null && e.getValue().equals(current.files.get(e.getKey()))) try { d = read(e.getKey()); } catch (IOException ignored) { }
            if (d == null || !sha(d).equals(e.getValue())) d = get(RAW + m.commit + "/" + Uri.encode(e.getKey(), "/"));
            if (!sha(d).equals(e.getValue())) throw new IOException("Prüfsumme falsch: " + e.getKey());
            write(new File(tmp, e.getKey()), d);
        }
        write(new File(tmp, MANIFEST), m.raw.getBytes("UTF-8"));
        wipe(dst);
        if (!tmp.renameTo(dst)) throw new IOException("Umschalten fehlgeschlagen");
        if (!prefs.edit().putString("commit", m.commit).commit()) throw new IOException("Speichern fehlgeschlagen");
        dir = dst; current = m;
        File[] all = base.listFiles();
        if (all != null) for (File f : all) if (!f.equals(dst)) wipe(f);
    }

    private byte[] asset(String p) throws IOException { try (InputStream in = c.getAssets().open(p)) { return all(in); } }
    private static byte[] file(File f) throws IOException { try (InputStream in = new FileInputStream(f)) { return all(in); } }
    private static byte[] all(InputStream in) throws IOException {
        ByteArrayOutputStream o = new ByteArrayOutputStream(); byte[] b = new byte[65536]; int n;
        while ((n = in.read(b)) > 0) o.write(b, 0, n);
        return o.toByteArray();
    }
    private static byte[] get(String u) throws IOException {
        HttpURLConnection h = (HttpURLConnection) new URL(u).openConnection();
        h.setConnectTimeout(15000); h.setReadTimeout(30000); h.setUseCaches(false);
        try {
            if (h.getResponseCode() != 200) throw new IOException("HTTP " + h.getResponseCode());
            try (InputStream in = h.getInputStream()) { return all(in); }
        } finally { h.disconnect(); }
    }
    private static void write(File f, byte[] d) throws IOException {
        File p = f.getParentFile();
        if (!p.isDirectory() && !p.mkdirs()) throw new IOException("Ordner fehlt");
        try (FileOutputStream o = new FileOutputStream(f)) { o.write(d); o.getFD().sync(); }
    }
    private static void wipe(File f) { File[] l = f.listFiles(); if (l != null) for (File x : l) wipe(x); f.delete(); }
    private static String sha(byte[] d) throws Exception {
        StringBuilder s = new StringBuilder();
        for (byte b : MessageDigest.getInstance("SHA-256").digest(d)) s.append(String.format("%02x", b));
        return s.toString();
    }
}
