package com.seclous.jdecompiler.bridge;

import java.io.ByteArrayInputStream;
import java.io.IOException;
import java.io.InputStream;
import java.util.ArrayList;
import java.util.HashMap;
import java.util.List;
import java.util.Map;
import java.util.jar.Manifest;
import org.jetbrains.java.decompiler.main.Fernflower;
import org.jetbrains.java.decompiler.main.extern.IContextSource;
import org.jetbrains.java.decompiler.main.extern.IFernflowerLogger;
import org.jetbrains.java.decompiler.main.extern.IResultSaver;

/** Decompiles one class (plus its nested classes) with Vineflower, using the library context lazily. */
final class VineflowerEngine {
    private VineflowerEngine() {}

    static String decompile(String name, ClassLookup lookup) throws Exception {
        Map<String, Object> options = new HashMap<>();
        options.put("dgs", "1"); // decompile generic signatures
        options.put("ind", "    ");
        options.put("log", "ERROR");
        options.put("thr", "1"); // one thread: the bridge handles one request at a time

        ErrorLogger logger = new ErrorLogger();
        Fernflower fernflower = new Fernflower(NoSaver.INSTANCE, options, logger);
        Output output = new Output(name);
        try {
            fernflower.addSource(new OwnSource(lookup, output));
            fernflower.addLibrary(new LibrarySource(lookup));
            fernflower.decompileContext();
        } finally {
            fernflower.clearContext();
        }
        if (output.content == null || output.content.isEmpty()) {
            throw new IllegalStateException(logger.firstError != null ? logger.firstError : "Vineflower produced no output");
        }
        return output.content;
    }

    /** Receives the decompiled top-level class. */
    private static final class Output {
        final String name;
        String content;

        Output(String name) {
            this.name = name;
        }
    }

    /** The classes being decompiled. */
    private static final class OwnSource implements IContextSource {
        private final ClassLookup lookup;
        private final Output output;

        OwnSource(ClassLookup lookup, Output output) {
            this.lookup = lookup;
            this.output = output;
        }

        @Override
        public String getName() {
            return "sjd-own";
        }

        @Override
        public Entries getEntries() {
            List<Entry> classes = new ArrayList<>();
            for (String name : lookup.own().keySet()) classes.add(Entry.atBase(name));
            return new Entries(classes, List.of(), List.of());
        }

        @Override
        public InputStream getInputStream(String resource) {
            String name = resource.endsWith(CLASS_SUFFIX) ? resource.substring(0, resource.length() - CLASS_SUFFIX.length()) : resource;
            byte[] bytes = lookup.own().get(name);
            return bytes == null ? null : new ByteArrayInputStream(bytes);
        }

        @Override
        public IOutputSink createOutputSink(IResultSaver saver) {
            return new IOutputSink() {
                @Override
                public void begin() {}

                @Override
                public void acceptClass(String qualifiedName, String fileName, String content, int[] mapping) {
                    if (output.content == null || qualifiedName.equals(output.name)) output.content = content;
                }

                @Override
                public void acceptDirectory(String directory) {}

                @Override
                public void acceptOther(String path) {}

                @Override
                public void close() {}
            };
        }
    }

    /** The library context: answers lookups by class name only when Vineflower asks. */
    private static final class LibrarySource implements IContextSource {
        private final ClassLookup lookup;

        LibrarySource(ClassLookup lookup) {
            this.lookup = lookup;
        }

        @Override
        public String getName() {
            return "sjd-libraries";
        }

        @Override
        public boolean isLazy() {
            return true;
        }

        @Override
        public Entries getEntries() {
            return Entries.EMPTY;
        }

        @Override
        public boolean hasClass(String name) {
            return !lookup.own().containsKey(name) && lookup.has(name);
        }

        @Override
        public byte[] getClassBytes(String name) throws IOException {
            return lookup.own().containsKey(name) ? null : lookup.find(name);
        }

        @Override
        public InputStream getInputStream(String resource) throws IOException {
            String name = resource.endsWith(CLASS_SUFFIX) ? resource.substring(0, resource.length() - CLASS_SUFFIX.length()) : resource;
            byte[] bytes = getClassBytes(name);
            return bytes == null ? null : new ByteArrayInputStream(bytes);
        }
    }

    private static final class ErrorLogger extends IFernflowerLogger {
        String firstError;

        @Override
        public void writeMessage(String message, Severity severity) {
            if (severity == Severity.ERROR && firstError == null) firstError = message;
        }

        @Override
        public void writeMessage(String message, Severity severity, Throwable t) {
            if (severity == Severity.ERROR && firstError == null) firstError = message + (t == null ? "" : ": " + t);
        }
    }

    /** Output goes through {@link OwnSource#createOutputSink}; nothing is written to disk. */
    private enum NoSaver implements IResultSaver {
        INSTANCE;

        @Override public void saveFolder(String path) {}
        @Override public void copyFile(String source, String path, String entryName) {}
        @Override public void saveClassFile(String path, String qualifiedName, String entryName, String content, int[] mapping) {}
        @Override public void createArchive(String path, String archiveName, Manifest manifest) {}
        @Override public void saveDirEntry(String path, String archiveName, String entryName) {}
        @Override public void copyEntry(String source, String path, String archiveName, String entry) {}
        @Override public void saveClassEntry(String path, String archiveName, String qualifiedName, String entryName, String content) {}
        @Override public void closeArchive(String path, String archiveName) {}
    }
}
