package com.factoryerp.sync;

import org.springframework.beans.factory.annotation.Value;
import org.springframework.boot.ApplicationArguments;
import org.springframework.boot.ApplicationRunner;
import org.springframework.boot.autoconfigure.condition.ConditionalOnProperty;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Component;

/**
 * Enables database-enforced read-only mode on the Gurgaon replica at startup.
 * It is intentionally one-way: disabling the property does not silently promote
 * a replica back to a write-primary.
 */
@Component
@ConditionalOnProperty(prefix = "erp.sync.replica", name = "read-only", havingValue = "true")
public class SyncReplicaModeInitializer implements ApplicationRunner {
    private final JdbcTemplate jdbc;

    public SyncReplicaModeInitializer(JdbcTemplate jdbc) {
        this.jdbc = jdbc;
    }

    @Override
    public void run(ApplicationArguments args) {
        int updated = jdbc.update("""
                UPDATE erp_sync_node_mode
                   SET read_only = TRUE, updated_at = clock_timestamp()
                 WHERE singleton = TRUE
                """);
        if (updated != 1) {
            throw new IllegalStateException("ERP replica read-only mode could not be enabled; verify V30 is installed.");
        }
    }
}
