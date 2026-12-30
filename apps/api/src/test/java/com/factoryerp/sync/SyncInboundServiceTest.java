package com.factoryerp.sync;

import tools.jackson.databind.json.JsonMapper;
import org.junit.jupiter.api.Test;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.web.server.ResponseStatusException;

import java.time.Instant;
import java.util.List;
import java.util.UUID;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.Mockito.*;

class SyncInboundServiceTest {
    @Test
    void rejectsEventsFromAnyNodeOtherThanConfiguredFactory() throws Exception {
        UUID approvedFactory = UUID.randomUUID();
        UUID unapprovedNode = UUID.randomUUID();
        UUID id = UUID.randomUUID();
        JsonMapper mapper = JsonMapper.builder().build();
        SyncEventEnvelope event = new SyncEventEnvelope(UUID.randomUUID(), 1, "public",
                "departments", "I", mapper.readTree("{\"id\":\"" + id + "\"}"),
                mapper.readTree("{\"id\":\"" + id + "\",\"code\":\"SYNC\",\"name\":\"Sync\"}"),
                Instant.now());
        JdbcTemplate jdbc = mock(JdbcTemplate.class);
        SyncInboundService service = new SyncInboundService(jdbc, approvedFactory.toString(), true);
        SyncBatchRequest batch = new SyncBatchRequest(unapprovedNode, List.of(event));

        ResponseStatusException failure = assertThrows(ResponseStatusException.class,
                () -> service.apply(batch));

        assertEquals(403, failure.getStatusCode().value());
        verifyNoInteractions(jdbc);
    }

    @Test
    void refusesInboundModeOnAWritableNode() {
        assertThrows(IllegalStateException.class,
                () -> new SyncInboundService(mock(JdbcTemplate.class), UUID.randomUUID().toString(), false));
    }

    @Test
    void requiresAnExplicitAllowedFactoryNodeId() {
        assertThrows(IllegalStateException.class,
                () -> new SyncInboundService(mock(JdbcTemplate.class), "", true));
    }
}
