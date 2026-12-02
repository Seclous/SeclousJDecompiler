package com.seclous.jdecompiler.bridge;

import java.io.IOException;
import java.util.Collection;
import java.util.Collections;
import java.util.List;
import java.util.Map;
import org.benf.cfr.reader.api.CfrDriver;
import org.benf.cfr.reader.api.ClassFileSource;
import org.benf.cfr.reader.api.OutputSinkFactory;
import org.benf.cfr.reader.api.SinkReturns;
import org.benf.cfr.reader.bytecode.analysis.parse.utils.Pair;

/** Fallback decompiler (F4.5): CFR over the same in-memory classes and library context. */
final class CfrEngine {
    private CfrEngine() {}

    static String decompile(String name, ClassLookup lookup) {
        StringBuilder java = new StringBuilder();
        StringBuilder errors = new StringBuilder();

        OutputSinkFactory sinks = new OutputSinkFactory() {
            @Override
            public List<SinkClass> getSupportedSinks(SinkType type, Collection<SinkClass> available) {
                if (type == SinkType.JAVA && available.contains(SinkClass.DECOMPILED)) return List.of(SinkClass.DECOMPILED);
                if (type == SinkType.EXCEPTION && available.contains(SinkClass.EXCEPTION_MESSAGE)) {
                    return List.of(SinkClass.EXCEPTION_MESSAGE);
                }
                return List.of(SinkClass.STRING);
            }

            @Override
            @SuppressWarnings("unchecked")
            public <T> Sink<T> getSink(SinkType type, SinkClass sinkClass) {
                if (type == SinkType.JAVA && sinkClass == SinkClass.DECOMPILED) {
                    return t -> java.append(((SinkReturns.Decompiled) t).getJava());
                }
                if (type == SinkType.EXCEPTION) {
                    return t -> {
                        if (errors.length() > 0) return;
                        errors.append(t instanceof SinkReturns.ExceptionMessage m ? m.getMessage() : String.valueOf(t));
                    };
                }
                return t -> {};
            }
        };

        ClassFileSource source = new ClassFileSource() {
            @Override
            public void informAnalysisRelativePathDetail(String usePath, String classFilePath) {}

            @Override
            public Collection<String> addJar(String jarPath) {
                return Collections.emptyList();
            }

            @Override
            public String getPossiblyRenamedPath(String path) {
                return path;
            }

            @Override
            public Pair<byte[], String> getClassFileContent(String path) throws IOException {
                String className = path.endsWith(".class") ? path.substring(0, path.length() - 6) : path;
                byte[] bytes = lookup.find(className);
                if (bytes == null) throw new IOException("No such class: " + className);
                return Pair.make(bytes, path);
            }
        };

        CfrDriver driver = new CfrDriver.Builder()
                .withOverrideClassFileSource(source)
                .withOutputSink(sinks)
                .withOptions(Map.of("showversion", "false", "silent", "true"))
                .build();
        driver.analyse(List.of(name + ".class"));

        if (java.length() == 0) {
            throw new IllegalStateException(errors.length() > 0 ? errors.toString() : "CFR produced no output");
        }
        return java.toString();
    }
}
