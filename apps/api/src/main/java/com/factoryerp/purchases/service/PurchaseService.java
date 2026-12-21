package com.factoryerp.purchases.service;

import com.factoryerp.audit.AuditService;
import com.factoryerp.common.ConflictException;
import com.factoryerp.common.NotFoundException;
import com.factoryerp.purchases.domain.Supplier;
import com.factoryerp.purchases.repository.SupplierRepository;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.Instant;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Locale;
import java.util.Map;
import java.util.UUID;

@Service
public class PurchaseService {
    private final SupplierRepository suppliers;
    private final AuditService audit;

    public PurchaseService(SupplierRepository suppliers, AuditService audit) {
        this.suppliers = suppliers;
        this.audit = audit;
    }

    @Transactional(readOnly = true)
    public List<SupplierView> listSuppliers() {
        return suppliers.findAllByOrderByCodeAsc().stream().map(this::supplierView).toList();
    }

    @Transactional(readOnly = true)
    public SupplierView getSupplier(UUID id) {
        return supplierView(findSupplier(id));
    }

    @Transactional
    public SupplierView createSupplier(SupplierRequest input, UUID actorId) {
        String code = normalizeCode(input.code());
        if (suppliers.findByCodeIgnoreCase(code).isPresent()) {
            throw new ConflictException("A supplier with this code already exists.");
        }
        Supplier supplier = suppliers.saveAndFlush(new Supplier(
                code,
                requiredText(input.name(), 180, "Supplier name"),
                optionalText(input.contactPerson(), 150),
                optionalText(input.phone(), 30),
                optionalText(input.email(), 254),
                optionalText(input.address(), 4000),
                optionalText(input.notes(), 20000),
                input.active() == null || input.active()
        ));
        audit.record(actorId, "PURCHASE_SUPPLIER_CREATED", "SUPPLIER", supplier.getId(),
                "Supplier master created", null, supplierSnapshot(supplier));
        return supplierView(supplier);
    }

    @Transactional
    public SupplierView updateSupplier(UUID id, SupplierRequest input, UUID actorId) {
        Supplier supplier = findSupplier(id);
        String code = normalizeCode(input.code());
        suppliers.findByCodeIgnoreCase(code)
                .filter(existing -> !existing.getId().equals(id))
                .ifPresent(existing -> { throw new ConflictException("A supplier with this code already exists."); });

        Map<String, Object> before = supplierSnapshot(supplier);
        boolean active = input.active() == null || input.active();
        supplier.update(
                code,
                requiredText(input.name(), 180, "Supplier name"),
                optionalText(input.contactPerson(), 150),
                optionalText(input.phone(), 30),
                optionalText(input.email(), 254),
                optionalText(input.address(), 4000),
                optionalText(input.notes(), 20000),
                active
        );
        audit.record(actorId, "PURCHASE_SUPPLIER_UPDATED", "SUPPLIER", id,
                active ? "Supplier master updated" : "Supplier deactivated",
                before, supplierSnapshot(supplier));
        return supplierView(supplier);
    }

    private Supplier findSupplier(UUID id) {
        return suppliers.findById(id)
                .orElseThrow(() -> new NotFoundException("Supplier not found."));
    }

    private SupplierView supplierView(Supplier supplier) {
        return new SupplierView(supplier.getId(), supplier.getCode(), supplier.getName(),
                supplier.getContactPerson(), supplier.getPhone(), supplier.getEmail(),
                supplier.getAddress(), supplier.getNotes(), supplier.isActive(),
                supplier.getCreatedAt(), supplier.getUpdatedAt(), supplier.getVersion());
    }

    private static Map<String, Object> supplierSnapshot(Supplier supplier) {
        Map<String, Object> snapshot = new LinkedHashMap<>();
        snapshot.put("id", supplier.getId());
        snapshot.put("code", supplier.getCode());
        snapshot.put("name", supplier.getName());
        snapshot.put("contactPerson", supplier.getContactPerson());
        snapshot.put("phone", supplier.getPhone());
        snapshot.put("email", supplier.getEmail());
        snapshot.put("address", supplier.getAddress());
        snapshot.put("notes", supplier.getNotes());
        snapshot.put("active", supplier.isActive());
        snapshot.put("updatedAt", supplier.getUpdatedAt() == null ? Instant.now() : supplier.getUpdatedAt());
        return snapshot;
    }

    private static String normalizeCode(String value) {
        String code = requiredText(value, 40, "Supplier code").toUpperCase(Locale.ROOT);
        if (!code.matches("[A-Z0-9][A-Z0-9._/-]*")) {
            throw new IllegalArgumentException("Supplier codes may contain letters, numbers, dot, underscore, slash and hyphen only.");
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

    public record SupplierRequest(String code, String name, String contactPerson, String phone,
                                  String email, String address, String notes, Boolean active) {}

    public record SupplierView(UUID id, String code, String name, String contactPerson,
                               String phone, String email, String address, String notes,
                               boolean active, Instant createdAt, Instant updatedAt, long version) {}
}
