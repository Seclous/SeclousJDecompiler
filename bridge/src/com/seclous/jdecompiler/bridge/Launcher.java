package com.seclous.jdecompiler.bridge;

import java.io.PrintStream;
import java.lang.reflect.Method;

/**
 * Entry point of the bridge jar. Compiled for Java 8 so that it still runs on an old JVM and can
 * report the version problem as a protocol message instead of an {@code UnsupportedClassVersionError}.
 * Everything else is compiled for Java 17 (Vineflower's minimum).
 */
public final class Launcher {
    static final int REQUIRED_JAVA = 17;

    private Launcher() {}

    public static void main(String[] args) throws Exception {
        int feature = featureVersion(System.getProperty("java.specification.version", "0"));
        if (feature < REQUIRED_JAVA) {
            PrintStream out = new PrintStream(System.out, true, "UTF-8");
            out.println("{\"event\":\"error\",\"error\":\"javaTooOld\",\"javaVersion\":" + feature
                    + ",\"requiredVersion\":" + REQUIRED_JAVA + "}");
            System.exit(3);
            return;
        }
        Class<?> bridge = Class.forName("com.seclous.jdecompiler.bridge.Bridge");
        Method main = bridge.getMethod("main", String[].class);
        main.invoke(null, (Object) args);
    }

    /** {@code 1.8} → 8, {@code 11} → 11, {@code 21} → 21. */
    static int featureVersion(String specification) {
        String s = specification.startsWith("1.") ? specification.substring(2) : specification;
        int end = 0;
        while (end < s.length() && Character.isDigit(s.charAt(end))) end++;
        return end == 0 ? 0 : Integer.parseInt(s.substring(0, end));
    }
}
