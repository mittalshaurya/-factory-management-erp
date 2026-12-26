package com.factoryerp.integration.masterdata;

import java.util.Optional;
import java.util.UUID;

/** Read-only Master Data item classification used by Sales product mapping and Production BOM planning. */
public interface ProductionItemClassificationLookup {
    Optional<ItemClassificationSnapshot> findActiveItem(UUID itemId);

    record ItemClassificationSnapshot(
            UUID id,
            String code,
            String name,
            String itemType,
            String baseUnitCode,
            boolean active) {}
}
