package com.seclous.jdecompiler.bridge;

import java.io.File;
import java.io.IOException;
import java.io.InputStream;
import java.util.ArrayList;
import java.util.Enumeration;
import java.util.HashMap;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.zip.ZipEntry;
import java.util.zip.ZipFile;

/**
 * Library context (F4.4): which archive holds which class, built once from the central directories of
 * the workspace's archives; class bytes are read only when a decompiler asks for them. The first
 * archive that contains a class wins. A small LRU keeps recently used archives open.
 */
final class LibraryIndex implements AutoCloseable {
    private static final int MAX_OPEN = 32;

    private final List<File> archives = new ArrayList<>();

    /** Internal class name → index into {@link #archives}. */
    private final Map<String, Integer> classes = new HashMap<>();

    private final Map<Integer, ZipFile> open = new LinkedHashMap<>(16, 0.75f, true) {
        @Override
        protected boolean removeEldestEntry(Map.Entry<Integer, ZipFile> eldest) {
            if (size() <= MAX_OPEN) return false;
            closeQuietly(eldest.getValue());
            return true;
        }
    };

    static final LibraryIndex EMPTY = new LibraryIndex();

    /** Indexes {@code paths}; unreadable archives are skipped (the scan already reported them). */
    static LibraryIndex build(List<String> paths) {
        LibraryIndex index = new LibraryIndex();
        for (String path : paths) {
            File file = new File(path);
            try (ZipFile zip = new ZipFile(file)) {
                int id = index.archives.size();
                index.archives.add(file);
                Enumeration<? extends ZipEntry> entries = zip.entries();
                while (entries.hasMoreElements()) {
                    String name = entries.nextElement().getName();
                    if (!name.endsWith(".class") || name.startsWith("META-INF/")) continue;
                    // Spring Boot / WAR layouts keep classes below a prefix.
                    String className = stripLayoutPrefix(name.substring(0, name.length() - 6));
                    index.classes.putIfAbsent(className, id);
                }
            } catch (IOException | RuntimeException e) {
                // Skip; a corrupt archive must not break decompilation of everything else.
            }
        }
        return index;
    }

    static String stripLayoutPrefix(String name) {
        for (String prefix : new String[] {"BOOT-INF/classes/", "WEB-INF/classes/"}) {
            if (name.startsWith(prefix)) return name.substring(prefix.length());
        }
        return name;
    }

    int archiveCount() {
        return archives.size();
    }

    int classCount() {
        return classes.size();
    }

    boolean has(String name) {
        return classes.containsKey(name);
    }

    synchronized byte[] find(String name) throws IOException {
        Integer id = classes.get(name);
        if (id == null) return null;
        ZipFile zip = open.get(id);
        if (zip == null) {
            zip = new ZipFile(archives.get(id));
            open.put(id, zip);
        }
        for (String prefix : new String[] {"", "BOOT-INF/classes/", "WEB-INF/classes/"}) {
            ZipEntry entry = zip.getEntry(prefix + name + ".class");
            if (entry == null) continue;
            try (InputStream in = zip.getInputStream(entry)) {
                return in.readAllBytes();
            }
        }
        return null;
    }

    @Override
    public synchronized void close() {
        for (ZipFile zip : open.values()) closeQuietly(zip);
        open.clear();
    }

    private static void closeQuietly(ZipFile zip) {
        try {
            zip.close();
        } catch (IOException e) {
            // Nothing to do.
        }
    }
}
