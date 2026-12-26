package com.factoryerp.sync;

import java.util.List;
import java.util.UUID;

public record SyncBatchRequest(UUID sourceNodeId, List<SyncEventEnvelope> events) {}
