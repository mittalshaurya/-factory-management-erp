package com.factoryerp.masterdata.service;

import com.factoryerp.audit.AuditService;
import com.factoryerp.common.ConflictException;
import com.factoryerp.common.NotFoundException;
import com.factoryerp.masterdata.domain.*;
import com.factoryerp.masterdata.repository.*;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.math.BigDecimal;
import java.math.RoundingMode;
import java.time.Instant;
import java.util.*;

@Service
public class MasterDataService {
    private final UnitOfMeasureRepository units;
    private final ItemRepository items;
    private final ItemUnitConversionRepository conversions;
    private final StorageLocationRepository locations;
    private final AuditService audit;

    public MasterDataService(UnitOfMeasureRepository units,
                             ItemRepository items,
                             ItemUnitConversionRepository conversions,
                             StorageLocationRepository locations,
                             AuditService audit) {
        this.units = units;
        this.items = items;
        this.conversions = conversions;
        this.locations = locations;
        this.audit = audit;
    }

    @Transactional(readOnly = true)
    public List<UnitView> listUnits() {
        return units.findAllByOrderByCodeAsc().stream().map(this::unitView).toList();
    }

    @Transactional
    public UnitView createUnit(UnitRequest input, UUID actorId) {
        String code = normalizeCode(input.code(), 32);
        if (units.findByCodeIgnoreCase(code).isPresent()) {
            throw new ConflictException("A unit with this code already exists.");
        }
        String name = requiredText(input.name(), 100, "Unit name");
        int decimals = decimalPlaces(input.decimalPlaces());
        UnitOfMeasure unit = units.save(new UnitOfMeasure(code, name, decimals));
        audit.record(actorId, "MASTER_UNIT_CREATED", "UNIT_OF_MEASURE", unit.getId(),
                "Unit of measure created", null, unitSnapshot(unit));
        return unitView(unit);
    }

    @Transactional
    public UnitView updateUnit(UUID id, UnitRequest input, UUID actorId) {
        UnitOfMeasure unit = findUnit(id);
        String code = normalizeCode(input.code(), 32);
        units.findByCodeIgnoreCase(code).filter(existing -> !existing.getId().equals(id))
                .ifPresent(existing -> { throw new ConflictException("A unit with this code already exists."); });
        String name = requiredText(input.name(), 100, "Unit name");
        int decimals = decimalPlaces(input.decimalPlaces());
        boolean active = input.active() == null || input.active();

        Map<String, Object> before = unitSnapshot(unit);
        if (unit.isActive() && !active) {
            if (items.countByBaseUnit_IdAndActiveTrue(id) > 0
                    || conversions.countByUnit_IdAndItem_ActiveTrue(id) > 0) {
                throw new ConflictException("This unit is used by an active item or conversion and cannot be deactivated.");
            }
        }
        unit.update(code, name, decimals, active);
        audit.record(actorId, "MASTER_UNIT_UPDATED", "UNIT_OF_MEASURE", id,
                active ? "Unit of measure updated" : "Unit of measure deactivated",
                before, unitSnapshot(unit));
        return unitView(unit);
    }

    @Transactional(readOnly = true)
    public List<ItemView> listItems() {
        return items.findAllByOrderByCodeAsc().stream().map(this::itemView).toList();
    }

    @Transactional
    public ItemView createItem(ItemRequest input, UUID actorId) {
        String code = normalizeCode(input.code(), 64);
        if (items.findByCodeIgnoreCase(code).isPresent()) {
            throw new ConflictException("An item with this code already exists.");
        }
        String name = requiredText(input.name(), 180, "Item name");
        UnitOfMeasure baseUnit = requireActiveUnit(input.baseUnitId());
        Item item = items.save(new Item(code, name, optionalText(input.category(), 100), input.itemType(),
                baseUnit, optionalText(input.specificationNotes(), 20000),
                input.active() == null || input.active()));
        conversions.save(new ItemUnitConversion(item, baseUnit, BigDecimal.ONE.setScale(6), true));
        audit.record(actorId, "MASTER_ITEM_CREATED", "ITEM", item.getId(),
                "Item master created", null, itemSnapshot(item));
        return itemView(item);
    }

    @Transactional
    public ItemView updateItem(UUID id, ItemRequest input, UUID actorId) {
        Item item = findItem(id);
        String code = normalizeCode(input.code(), 64);
        items.findByCodeIgnoreCase(code).filter(existing -> !existing.getId().equals(id))
                .ifPresent(existing -> { throw new ConflictException("An item with this code already exists."); });
        String name = requiredText(input.name(), 180, "Item name");
        UnitOfMeasure newBaseUnit = requireActiveUnit(input.baseUnitId());
        boolean active = input.active() == null || input.active();

        Map<String, Object> before = itemSnapshot(item);
        if (!item.getBaseUnit().getId().equals(newBaseUnit.getId())) {
            List<ItemUnitConversion> existingConversions =
                    conversions.findAllByItem_IdOrderByUnit_CodeAsc(id);
            if (existingConversions.stream().anyMatch(conversion -> !conversion.isBaseUnit())) {
                throw new ConflictException("The base unit cannot change after alternate conversions have been defined.");
            }
            ItemUnitConversion baseConversion = conversions.findByItem_IdAndBaseUnitTrue(id)
                    .orElseThrow(() -> new IllegalStateException("The item is missing its base-unit conversion."));
            baseConversion.changeBaseUnit(newBaseUnit);
        }

        item.update(code, name, optionalText(input.category(), 100), input.itemType(), newBaseUnit,
                optionalText(input.specificationNotes(), 20000), active);
        audit.record(actorId, "MASTER_ITEM_UPDATED", "ITEM", id,
                active ? "Item master updated" : "Item master deactivated",
                before, itemSnapshot(item));
        return itemView(item);
    }

    @Transactional(readOnly = true)
    public List<ConversionView> listConversions(UUID itemId) {
        findItem(itemId);
        return conversions.findAllByItem_IdOrderByUnit_CodeAsc(itemId).stream()
                .map(this::conversionView).toList();
    }

    @Transactional
    public ConversionView addConversion(UUID itemId, ConversionRequest input, UUID actorId) {
        Item item = findItem(itemId);
        if (!item.isActive()) {
            throw new ConflictException("Conversions cannot be added to an inactive item.");
        }
        UnitOfMeasure unit = requireActiveUnit(input.unitId());
        if (unit.getId().equals(item.getBaseUnit().getId())) {
            throw new ConflictException("The item's base unit already has a conversion factor of one.");
        }
        if (conversions.existsByItem_IdAndUnit_Id(itemId, unit.getId())) {
            throw new ConflictException("A conversion for this item and unit already exists.");
        }
        BigDecimal factor = positiveFactor(input.factorToBase());
        ItemUnitConversion conversion = conversions.save(
                new ItemUnitConversion(item, unit, factor, false));
        audit.record(actorId, "MASTER_ITEM_CONVERSION_CREATED", "ITEM_UNIT_CONVERSION",
                conversion.getId(), "Item-specific unit conversion created", null,
                conversionSnapshot(conversion));
        return conversionView(conversion);
    }

    @Transactional(readOnly = true)
    public List<LocationView> listLocations() {
        return locations.findAllByOrderByCodeAsc().stream().map(this::locationView).toList();
    }

    @Transactional
    public LocationView createLocation(LocationRequest input, UUID actorId) {
        String code = normalizeCode(input.code(), 40);
        if (locations.findByCodeIgnoreCase(code).isPresent()) {
            throw new ConflictException("A storage location with this code already exists.");
        }
        String name = requiredText(input.name(), 120, "Location name");
        String type = requiredText(input.locationType(), 60, "Location type");
        StorageLocation parent = input.parentId() == null ? null : requireActiveLocation(input.parentId());
        StorageLocation location = locations.save(new StorageLocation(code, name, type, parent,
                optionalText(input.description(), 20000), input.active() == null || input.active()));
        audit.record(actorId, "MASTER_LOCATION_CREATED", "STORAGE_LOCATION", location.getId(),
                "Storage location created", null, locationSnapshot(location));
        return locationView(location);
    }

    @Transactional
    public LocationView updateLocation(UUID id, LocationRequest input, UUID actorId) {
        StorageLocation location = findLocation(id);
        String code = normalizeCode(input.code(), 40);
        locations.findByCodeIgnoreCase(code).filter(existing -> !existing.getId().equals(id))
                .ifPresent(existing -> { throw new ConflictException("A storage location with this code already exists."); });
        String name = requiredText(input.name(), 120, "Location name");
        String type = requiredText(input.locationType(), 60, "Location type");
        StorageLocation parent = input.parentId() == null ? null : requireActiveLocation(input.parentId());
        boolean active = input.active() == null || input.active();

        if (parent != null) {
            ensureNoLocationCycle(id, parent);
        }
        Map<String, Object> before = locationSnapshot(location);
        if (location.isActive() && !active && locations.countByParent_IdAndActiveTrue(id) > 0) {
            throw new ConflictException("A location with active child locations cannot be deactivated.");
        }
        location.update(code, name, type, parent, optionalText(input.description(), 20000), active);
        audit.record(actorId, "MASTER_LOCATION_UPDATED", "STORAGE_LOCATION", id,
                active ? "Storage location updated" : "Storage location deactivated",
                before, locationSnapshot(location));
        return locationView(location);
    }

    private void ensureNoLocationCycle(UUID locationId, StorageLocation proposedParent) {
        Set<UUID> visited = new HashSet<>();
        StorageLocation current = proposedParent;
        while (current != null) {
            if (current.getId().equals(locationId)) {
                throw new ConflictException("A storage location cannot be placed beneath itself or one of its descendants.");
            }
            if (!visited.add(current.getId())) {
                throw new ConflictException("The existing storage-location hierarchy contains a cycle.");
            }
            current = current.getParent();
        }
    }

    private UnitOfMeasure requireActiveUnit(UUID id) {
        UnitOfMeasure unit = findUnit(id);
        if (!unit.isActive()) {
            throw new ConflictException("An active unit of measure is required.");
        }
        return unit;
    }

    private StorageLocation requireActiveLocation(UUID id) {
        StorageLocation parent = findLocation(id);
        if (!parent.isActive()) {
            throw new ConflictException("A new active location must use an active parent location.");
        }
        return parent;
    }

    private UnitOfMeasure findUnit(UUID id) {
        return units.findById(id).orElseThrow(() -> new NotFoundException("Unit of measure not found."));
    }

    private Item findItem(UUID id) {
        return items.findById(id).orElseThrow(() -> new NotFoundException("Item not found."));
    }

    private StorageLocation findLocation(UUID id) {
        return locations.findById(id).orElseThrow(() -> new NotFoundException("Storage location not found."));
    }

    private static String normalizeCode(String value, int maxLength) {
        String code = requiredText(value, maxLength, "Code").toUpperCase(Locale.ROOT);
        if (!code.matches("[A-Z0-9][A-Z0-9._/-]*")) {
            throw new IllegalArgumentException("Codes may contain letters, numbers, dot, underscore, slash and hyphen only.");
        }
        return code;
    }

    private static String requiredText(String value, int maxLength, String label) {
        if (value == null || value.isBlank()) {
            throw new IllegalArgumentException(label + " is required.");
        }
        String trimmed = value.trim();
        if (trimmed.length() > maxLength) {
            throw new IllegalArgumentException(label + " must not exceed " + maxLength + " characters.");
        }
        return trimmed;
    }

    private static String optionalText(String value, int maxLength) {
        if (value == null || value.isBlank()) {
            return null;
        }
        String trimmed = value.trim();
        if (trimmed.length() > maxLength) {
            throw new IllegalArgumentException("Text must not exceed " + maxLength + " characters.");
        }
        return trimmed;
    }

    private static int decimalPlaces(Integer value) {
        int places = value == null ? 2 : value;
        if (places < 0 || places > 6) {
            throw new IllegalArgumentException("Unit decimal places must be between 0 and 6.");
        }
        return places;
    }

    private static BigDecimal positiveFactor(BigDecimal value) {
        if (value == null || value.compareTo(BigDecimal.ZERO) <= 0) {
            throw new IllegalArgumentException("Conversion factor must be greater than zero.");
        }
        try {
            return value.setScale(6, RoundingMode.UNNECESSARY);
        } catch (ArithmeticException exception) {
            throw new IllegalArgumentException("Conversion factor supports at most six decimal places.");
        }
    }

    private UnitView unitView(UnitOfMeasure unit) {
        return new UnitView(unit.getId(), unit.getCode(), unit.getName(), unit.getDecimalPlaces(),
                unit.isActive(), unit.getCreatedAt(), unit.getUpdatedAt());
    }

    private ItemView itemView(Item item) {
        return new ItemView(item.getId(), item.getCode(), item.getName(), item.getCategory(),
                item.getItemType() == null ? null : item.getItemType().name(), item.getBaseUnit().getId(), item.getBaseUnit().getCode(), item.getBaseUnit().getName(),
                item.getSpecificationNotes(), item.isActive(), item.getCreatedAt(), item.getUpdatedAt());
    }

    private ConversionView conversionView(ItemUnitConversion conversion) {
        return new ConversionView(conversion.getId(), conversion.getItem().getId(),
                conversion.getUnit().getId(), conversion.getUnit().getCode(),
                conversion.getUnit().getName(), conversion.getFactorToBase(), conversion.isBaseUnit(),
                conversion.getCreatedAt());
    }

    private LocationView locationView(StorageLocation location) {
        return new LocationView(location.getId(), location.getCode(), location.getName(),
                location.getLocationType(), location.getParent() == null ? null : location.getParent().getId(),
                location.getParent() == null ? null : location.getParent().getCode(),
                location.getDescription(), location.isActive(), location.getCreatedAt(), location.getUpdatedAt());
    }

    private Map<String, Object> unitSnapshot(UnitOfMeasure unit) {
        Map<String, Object> value = new LinkedHashMap<>();
        value.put("code", unit.getCode());
        value.put("name", unit.getName());
        value.put("decimalPlaces", unit.getDecimalPlaces());
        value.put("active", unit.isActive());
        return value;
    }

    private Map<String, Object> itemSnapshot(Item item) {
        Map<String, Object> value = new LinkedHashMap<>();
        value.put("code", item.getCode());
        value.put("name", item.getName());
        value.put("category", item.getCategory());
        value.put("itemType", item.getItemType() == null ? null : item.getItemType().name());
        value.put("baseUnitCode", item.getBaseUnit().getCode());
        value.put("specificationNotes", item.getSpecificationNotes());
        value.put("active", item.isActive());
        return value;
    }

    private Map<String, Object> conversionSnapshot(ItemUnitConversion conversion) {
        Map<String, Object> value = new LinkedHashMap<>();
        value.put("itemId", conversion.getItem().getId().toString());
        value.put("unitCode", conversion.getUnit().getCode());
        value.put("factorToBase", conversion.getFactorToBase().toPlainString());
        value.put("baseUnit", conversion.isBaseUnit());
        return value;
    }

    private Map<String, Object> locationSnapshot(StorageLocation location) {
        Map<String, Object> value = new LinkedHashMap<>();
        value.put("code", location.getCode());
        value.put("name", location.getName());
        value.put("locationType", location.getLocationType());
        value.put("parentCode", location.getParent() == null ? null : location.getParent().getCode());
        value.put("description", location.getDescription());
        value.put("active", location.isActive());
        return value;
    }

    public record UnitRequest(String code, String name, Integer decimalPlaces, Boolean active) {}
    public record ItemRequest(String code, String name, String category, ItemType itemType, UUID baseUnitId,
                              String specificationNotes, Boolean active) {}
    public record ConversionRequest(UUID unitId, BigDecimal factorToBase) {}
    public record LocationRequest(String code, String name, String locationType,
                                  UUID parentId, String description, Boolean active) {}

    public record UnitView(UUID id, String code, String name, int decimalPlaces,
                           boolean active, Instant createdAt, Instant updatedAt) {}
    public record ItemView(UUID id, String code, String name, String category, String itemType,
                           UUID baseUnitId, String baseUnitCode, String baseUnitName,
                           String specificationNotes, boolean active, Instant createdAt, Instant updatedAt) {}
    public record ConversionView(UUID id, UUID itemId, UUID unitId, String unitCode, String unitName,
                                 BigDecimal factorToBase, boolean baseUnit, Instant createdAt) {}
    public record LocationView(UUID id, String code, String name, String locationType,
                               UUID parentId, String parentCode, String description,
                               boolean active, Instant createdAt, Instant updatedAt) {}
}
