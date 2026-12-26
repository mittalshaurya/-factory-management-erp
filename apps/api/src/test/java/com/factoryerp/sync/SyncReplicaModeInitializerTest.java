package com.factoryerp.sync;

import org.junit.jupiter.api.Test;
import org.springframework.jdbc.core.JdbcTemplate;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.Mockito.*;

class SyncReplicaModeInitializerTest {
    @Test
    void enablesDatabaseEnforcedReadOnlyModeBeforeStartup() {
        JdbcTemplate jdbc = mock(JdbcTemplate.class);
        when(jdbc.update(anyString())).thenReturn(1);
        SyncReplicaModeInitializer initializer = new SyncReplicaModeInitializer(jdbc);

        assertDoesNotThrow(initializer::afterPropertiesSet);
        verify(jdbc).update(contains("UPDATE erp_sync_node_mode"));
    }

    @Test
    void failsStartupIfReplicaModeSchemaIsMissing() {
        JdbcTemplate jdbc = mock(JdbcTemplate.class);
        when(jdbc.update(anyString())).thenReturn(0);
        SyncReplicaModeInitializer initializer = new SyncReplicaModeInitializer(jdbc);

        assertThrows(IllegalStateException.class, initializer::afterPropertiesSet);
    }
}
