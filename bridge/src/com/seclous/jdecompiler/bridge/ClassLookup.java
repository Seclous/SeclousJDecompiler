package com.seclous.jdecompiler.bridge;

import java.io.IOException;
import java.io.InputStream;
import java.util.Map;

/**
 * Class bytes for one decompile request: the classes being decompiled first, then the library
 * context, then the running JDK's own classes (so {@code java.lang.Object} etc. resolve).
 */
final class ClassLookup {
    private final Map<String, byte[]> own;
    private final LibraryIndex libraries;

    ClassLookup(Map<String, byte[]> own, LibraryIndex libraries) {
        this.own = own;
        this.libraries = libraries;
    }

    Map<String, byte[]> own() {
        return own;
    }

    /** Bytes of the class with internal name {@code name} ({@code java/lang/String}), or {@code null}. */
    byte[] find(String name) throws IOException {
        byte[] bytes = own.get(name);
        if (bytes != null) return bytes;
        bytes = libraries.find(name);
        if (bytes != null) return bytes;
        return platformClass(name);
    }

    boolean has(String name) {
        return own.containsKey(name) || libraries.has(name) || platformHas(name);
    }

    private static byte[] platformClass(String name) throws IOException {
        try (InputStream in = ClassLoader.getPlatformClassLoader().getResourceAsStream(name + ".class")) {
            return in == null ? null : in.readAllBytes();
        }
    }

    private static boolean platformHas(String name) {
        return ClassLoader.getPlatformClassLoader().getResource(name + ".class") != null;
    }
}
