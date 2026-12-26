package com.factoryerp.masterdata.integration;

import com.factoryerp.integration.masterdata.ProductionItemClassificationLookup;
import com.factoryerp.masterdata.repository.ItemRepository;
import org.springframework.stereotype.Component;
import org.springframework.transaction.annotation.Transactional;

import java.util.Optional;
import java.util.UUID;

/** Master Data owns item identity, classification and base unit. */
@Component
public class ProductionItemClassificationAdapter implements ProductionItemClassificationLookup {
    private final ItemRepository items;

    public ProductionItemClassificationAdapter(ItemRepository items) {
        this.items = items;
    }

    @Override
    @Transactional(readOnly = true)
    public Optional<ItemClassificationSnapshot> findActiveItem(UUID itemId) {
        if (itemId == null) return Optional.empty();
        return items.findById(itemId).filter(item -> item.isActive()).map(item ->
                new ItemClassificationSnapshot(item.getId(), item.getCode(), item.getName(),
                        item.getItemType() == null ? null : item.getItemType().name(),
                        item.getBaseUnit().getCode(), true));
    }
}
