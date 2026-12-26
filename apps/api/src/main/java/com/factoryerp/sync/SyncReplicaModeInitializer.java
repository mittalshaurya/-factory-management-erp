package com.factoryerp.sync;

import org.springframework.beans.factory.InitializingBean;
import org.springframework.boot.autoconfigure.condition.ConditionalOnProperty;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Component;

/**
 * Enables database-enforced read-only mode before the web server begins
 * accepting traffic. Promotion back to a primary is deliberately manual.
 */
@Component
@ConditionalOnProperty(prefix = "erp.sync.replica", name = "read-only", havingValue = "true")
public class SyncReplicaModeInitializer implements InitializingBean {
    private final JdbcTemplate jdbc;

    public SyncReplicaModeInitializer(JdbcTemplate jdbc) {
        this.jdbc = jdbc;
    }

    @Override
    public void afterPropertiesSet() {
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
