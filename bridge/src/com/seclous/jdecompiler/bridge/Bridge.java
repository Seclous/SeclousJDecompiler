package com.seclous.jdecompiler.bridge;

import java.io.BufferedReader;
import java.io.InputStreamReader;
import java.io.OutputStreamWriter;
import java.io.PrintWriter;
import java.io.StringWriter;
import java.io.Writer;
import java.nio.charset.StandardCharsets;
import java.util.ArrayList;
import java.util.Base64;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

/**
 * Long-lived decompiler bridge (F4.6): JSON-lines over stdin/stdout, one request at a time.
 *
 * <pre>
 * → {"id":1,"op":"libraries","paths":["/a.jar", …]}                 ← {"id":1,"ok":true,"archives":n,"classes":n}
 * → {"id":2,"op":"decompile","engine":"vineflower"|"cfr","name":"com/acme/Foo",
 *    "classes":{"com/acme/Foo":"&lt;base64&gt;","com/acme/Foo$1":"&lt;base64&gt;"}}   ← {"id":2,"ok":true,"source":"…"}
 * → {"id":3,"op":"shutdown"}                                         ← {"id":3,"ok":true}, then exit
 * Errors: {"id":n,"ok":false,"error":"…"}. On start: {"event":"ready","protocol":1,"javaVersion":"21.0.1"}.
 * </pre>
 *
 * The bridge exits when stdin closes, so it never outlives the app. Timeouts are enforced by the app,
 * which kills and restarts the process (a hanging decompiler thread cannot be stopped safely).
 */
public final class Bridge {
    static final int PROTOCOL = 1;

    /** Decompilers recurse deeply on large methods. */
    private static final long WORKER_STACK = 512L * 1024 * 1024;

    private final Writer out;
    private LibraryIndex libraries = LibraryIndex.EMPTY;

    private Bridge(Writer out) {
        this.out = out;
    }

    public static void main(String[] args) throws Exception {
        Writer out = new OutputStreamWriter(System.out, StandardCharsets.UTF_8);
        // Decompilers occasionally print to stdout; keep the protocol channel clean.
        System.setOut(System.err);
        Bridge bridge = new Bridge(out);
        Thread worker = new Thread(null, bridge::run, "sjd-bridge", WORKER_STACK);
        worker.start();
        worker.join();
        System.exit(0);
    }

    private void run() {
        Map<String, Object> ready = new LinkedHashMap<>();
        ready.put("event", "ready");
        ready.put("protocol", PROTOCOL);
        ready.put("javaVersion", System.getProperty("java.version"));
        send(ready);

        try (BufferedReader in = new BufferedReader(new InputStreamReader(System.in, StandardCharsets.UTF_8))) {
            String line;
            while ((line = in.readLine()) != null) {
                if (line.isBlank()) continue;
                if (!handle(line)) break;
            }
        } catch (Exception e) {
            System.err.println("sjd-bridge: " + e);
        } finally {
            libraries.close();
        }
    }

    /** Returns {@code false} after a shutdown request. */
    @SuppressWarnings("unchecked")
    private boolean handle(String line) {
        Object id = null;
        try {
            Map<String, Object> request = (Map<String, Object>) Json.parse(line);
            id = request.get("id");
            String op = (String) request.get("op");
            Map<String, Object> response = new LinkedHashMap<>();
            response.put("id", id);
            response.put("ok", true);
            switch (op == null ? "" : op) {
                case "libraries" -> {
                    List<String> paths = new ArrayList<>();
                    for (Object p : (List<Object>) request.getOrDefault("paths", List.of())) paths.add((String) p);
                    libraries.close();
                    libraries = LibraryIndex.build(paths);
                    response.put("archives", libraries.archiveCount());
                    response.put("classes", libraries.classCount());
                }
                case "decompile" -> response.put("source", decompile(request));
                case "shutdown" -> {
                    send(response);
                    return false;
                }
                default -> throw new IllegalArgumentException("Unknown op: " + op);
            }
            send(response);
        } catch (Throwable t) {
            // Includes StackOverflowError / OutOfMemoryError from pathological classes.
            Map<String, Object> response = new LinkedHashMap<>();
            response.put("id", id);
            response.put("ok", false);
            response.put("error", describe(t));
            send(response);
        }
        return true;
    }

    @SuppressWarnings("unchecked")
    private String decompile(Map<String, Object> request) throws Exception {
        String name = (String) request.get("name");
        String engine = (String) request.getOrDefault("engine", "vineflower");
        Map<String, byte[]> own = new LinkedHashMap<>();
        Base64.Decoder decoder = Base64.getDecoder();
        for (Map.Entry<String, Object> e : ((Map<String, Object>) request.get("classes")).entrySet()) {
            own.put(e.getKey(), decoder.decode((String) e.getValue()));
        }
        if (name == null || !own.containsKey(name)) throw new IllegalArgumentException("Class bytes missing for " + name);
        ClassLookup lookup = new ClassLookup(own, libraries);
        return switch (engine) {
            case "vineflower" -> VineflowerEngine.decompile(name, lookup);
            case "cfr" -> CfrEngine.decompile(name, lookup);
            default -> throw new IllegalArgumentException("Unknown engine: " + engine);
        };
    }

    private static String describe(Throwable t) {
        String message = t.getMessage();
        String text = t.getClass().getSimpleName() + (message == null ? "" : ": " + message);
        if (t instanceof StackOverflowError || t instanceof OutOfMemoryError) return text;
        StringWriter trace = new StringWriter();
        t.printStackTrace(new PrintWriter(trace));
        String[] lines = trace.toString().split("\\R");
        StringBuilder sb = new StringBuilder(text);
        for (int i = 1; i < Math.min(lines.length, 6); i++) sb.append('\n').append(lines[i]);
        return sb.toString();
    }

    private synchronized void send(Map<String, Object> message) {
        try {
            out.write(Json.write(message));
            out.write('\n');
            out.flush();
        } catch (Exception e) {
            // stdout closed: the app is gone.
            System.exit(0);
        }
    }
}
