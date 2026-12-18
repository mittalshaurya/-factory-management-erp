package com.factoryerp.common;

import java.time.LocalDate;
import java.time.ZoneId;

/**
 * The factory's business calendar is India Standard Time, regardless of the
 * operating-system timezone used by the server.
 */
public final class FactoryBusinessDate {
    public static final ZoneId ZONE = ZoneId.of("Asia/Kolkata");

    private FactoryBusinessDate() {}

    public static LocalDate today() {
        return LocalDate.now(ZONE);
    }
}
