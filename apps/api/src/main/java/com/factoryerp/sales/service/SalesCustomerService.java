package com.factoryerp.sales.service;

import com.factoryerp.audit.AuditService;
import com.factoryerp.common.ConflictException;
import com.factoryerp.common.NotFoundException;
import com.factoryerp.sales.domain.CustomerCategory;
import com.factoryerp.sales.domain.SalesCustomer;
import com.factoryerp.sales.repository.SalesCustomerRepository;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.UUID;

@Service
public class SalesCustomerService {

    private final SalesCustomerRepository customers;
    private final AuditService audit;

    public SalesCustomerService(SalesCustomerRepository customers, AuditService audit) {
        this.customers = customers;
        this.audit = audit;
    }

    @Transactional(readOnly = true)
    public List<CustomerView> list(CustomerCategory category, Boolean active, String query) {
        String search = query == null || query.isBlank() ? null : query.trim();
        return customers.search(category, active, search).stream().map(this::view).toList();
    }

    @Transactional(readOnly = true)
    public CustomerView get(UUID id) {
        return view(find(id));
    }

    @Transactional
    public CustomerView create(String name, CustomerCategory category, UUID actorId) {
        if (category == null) {
            throw new IllegalArgumentException("Customer category is required.");
        }
        SalesCustomer customer = customers.saveAndFlush(new SalesCustomer(name, category));
        audit.record(actorId, "SALES_CUSTOMER_CREATED", "SALES_CUSTOMER", customer.getId(),
                "Customer created", null, snapshot(customer));
        return view(customer);
    }

    @Transactional
    public CustomerView update(UUID id, String name, CustomerCategory category, long expectedVersion, UUID actorId) {
        SalesCustomer customer = find(id);
        requireVersion(customer, expectedVersion);
        if (category == null) {
            throw new IllegalArgumentException("Customer category is required.");
        }
        Map<String, Object> before = snapshot(customer);
        customer.update(name, category);
        customers.saveAndFlush(customer);
        audit.record(actorId, "SALES_CUSTOMER_UPDATED", "SALES_CUSTOMER", customer.getId(),
                "Customer details updated", before, snapshot(customer));
        return view(customer);
    }

    @Transactional
    public CustomerView setActive(UUID id, boolean active, long expectedVersion, String reason, UUID actorId) {
        SalesCustomer customer = find(id);
        requireVersion(customer, expectedVersion);
        if (customer.isActive() == active) {
            return view(customer);
        }
        Map<String, Object> before = snapshot(customer);
        customer.setActive(active);
        customers.saveAndFlush(customer);
        String action = active ? "SALES_CUSTOMER_ACTIVATED" : "SALES_CUSTOMER_DEACTIVATED";
        audit.record(actorId, action, "SALES_CUSTOMER", customer.getId(), cleanReason(reason),
                before, snapshot(customer));
        return view(customer);
    }

    private void requireVersion(SalesCustomer customer, long expectedVersion) {
        if (customer.getVersion() != expectedVersion) {
            throw new ConflictException("This customer was changed by another session. Refresh and retry.");
        }
    }

    private SalesCustomer find(UUID id) {
        return customers.findById(id)
                .orElseThrow(() -> new NotFoundException("Sales customer not found."));
    }

    private String cleanReason(String reason) {
        if (reason == null || reason.isBlank()) return null;
        return reason.trim();
    }

    private CustomerView view(SalesCustomer customer) {
        return new CustomerView(customer.getId(), customer.getName(), customer.getCategory(),
                customer.isActive(), customer.getCreatedAt(), customer.getUpdatedAt(), customer.getVersion());
    }

    private Map<String, Object> snapshot(SalesCustomer customer) {
        Map<String, Object> state = new LinkedHashMap<>();
        state.put("id", customer.getId().toString());
        state.put("name", customer.getName());
        state.put("category", customer.getCategory().name());
        state.put("active", customer.isActive());
        state.put("version", customer.getVersion());
        return state;
    }

    public record CustomerView(
            UUID id,
            String name,
            CustomerCategory category,
            boolean active,
            java.time.Instant createdAt,
            java.time.Instant updatedAt,
            long version) {}
}
