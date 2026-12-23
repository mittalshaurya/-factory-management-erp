package com.factoryerp.dispatch.service;

import com.factoryerp.audit.AuditService;
import com.factoryerp.dispatch.persistence.DispatchShipment;
import com.factoryerp.dispatch.persistence.DispatchShipmentRepository;
import com.factoryerp.security.UserAccount;
import com.factoryerp.security.UserAccountRepository;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import java.math.BigDecimal;
import java.util.List;
import java.util.Map;
import java.util.UUID;

@Service
public class DispatchShipmentService {
    private final DispatchShipmentRepository shipments;
    private final UserAccountRepository accounts;
    private final AuditService audit;

    public DispatchShipmentService(DispatchShipmentRepository shipments, UserAccountRepository accounts, AuditService audit) {
        this.shipments=shipments; this.accounts=accounts; this.audit=audit;
    }

    @Transactional
    public ShipmentView create(CreateShipment command, UUID actorId, String actorRole) {
        requireText(command.salesDispatchRequestReference(), "Sales dispatch request reference");
        requireText(command.salesOrderReference(), "Sales order reference");
        requirePositive(command.orderQuantity(), "Order quantity");
        requirePositive(command.plannedShipmentQuantity(), "Planned shipment quantity");
        if (command.plannedShipmentQuantity().compareTo(command.orderQuantity()) > 0) {
            throw new IllegalArgumentException("Planned shipment quantity cannot exceed Sales order quantity");
        }
        UserAccount actor=accounts.getReferenceById(actorId);
        boolean partial=command.plannedShipmentQuantity().compareTo(command.orderQuantity()) < 0;
        if (partial && (!"ADMIN".equals(actorRole) || command.approvalReason()==null || command.approvalReason().isBlank())) {
            throw new org.springframework.security.access.AccessDeniedException("Partial dispatch requires an authenticated Admin approval and reason");
        }
        String reference="DSP-"+UUID.randomUUID().toString().substring(0,8).toUpperCase();
        DispatchShipment shipment=new DispatchShipment(reference,
            command.salesDispatchRequestReference(), command.salesOrderReference(),
            command.customerReference(), command.productReference(), command.orderQuantity(),
            command.plannedShipmentQuantity(), actor);
        if(partial) shipment.setQuantityApproval(Map.of("authority","ADMIN","approverAccountId",actorId.toString(),
            "reason",command.approvalReason(),"approvedQuantity",command.plannedShipmentQuantity().toPlainString(),
            "scopeReference",reference));
        DispatchShipment saved=shipments.save(shipment);
        audit.record(actorId,"DISPATCH_CREATED","DISPATCH_SHIPMENT",saved.getId(),null,null,
            Map.of("dispatchReference",reference,"salesOrderReference",command.salesOrderReference(),"status","ASSIGNED"));
        return view(saved);
    }

    @Transactional
    public ShipmentView assignTransport(UUID shipmentId, AssignTransport command, UUID actorId) {
        DispatchShipment shipment = shipments.findById(shipmentId)
                .orElseThrow(() -> new IllegalArgumentException("Dispatch shipment not found"));
        new com.factoryerp.dispatch.domain.DispatchPolicy.TransportAssignment(
                command.transporterReference(), command.transporterSnapshot(),
                command.vehicleReference(), command.vehicleSnapshot(),
                command.driverReference(), command.driverSnapshot());
        UserAccount actor = accounts.getReferenceById(actorId);
        String previousTransporter = shipment.getTransporterReference();
        String previousVehicle = shipment.getVehicleReference();
        shipment.assignTransport(command.transporterReference(), command.transporterSnapshot(),
                command.vehicleReference(), command.vehicleSnapshot(),
                command.driverReference(), command.driverSnapshot(), actor);
        DispatchShipment saved = shipments.save(shipment);
        audit.record(actorId, "DISPATCH_TRANSPORT_ASSIGNED", "DISPATCH_SHIPMENT", saved.getId(),
                null, Map.of("transporterReference", previousTransporter == null ? "" : previousTransporter,
                        "vehicleReference", previousVehicle == null ? "" : previousVehicle),
                Map.of("transporterReference", command.transporterReference(),
                        "vehicleReference", command.vehicleReference(),
                        "driverReference", command.driverReference()));
        return view(saved);
    }

    @Transactional
    public ShipmentView recordDeliveryChallan(UUID shipmentId, String challanReference, UUID actorId) {
        requireText(challanReference, "Delivery Challan reference");
        if (challanReference.length() > 120) {
            throw new IllegalArgumentException("Delivery Challan reference cannot exceed 120 characters");
        }
        DispatchShipment shipment = shipments.findById(shipmentId)
                .orElseThrow(() -> new IllegalArgumentException("Dispatch shipment not found"));
        String previous = shipment.getDeliveryChallanReference();
        UserAccount actor = accounts.getReferenceById(actorId);
        shipment.assignDeliveryChallan(challanReference, actor);
        DispatchShipment saved = shipments.save(shipment);
        audit.record(actorId, "DISPATCH_CHALLAN_RECORDED", "DISPATCH_SHIPMENT", saved.getId(),
                null, Map.of("deliveryChallanReference", previous == null ? "" : previous),
                Map.of("deliveryChallanReference", challanReference));
        return view(saved);
    }

    @Transactional(readOnly=true)
    public List<ShipmentView> list() { return shipments.findAllByOrderByCreatedAtDesc().stream().map(this::view).toList(); }

    @Transactional(readOnly=true)
    public ShipmentView get(UUID id) { return view(shipments.findById(id).orElseThrow(() -> new IllegalArgumentException("Dispatch shipment not found"))); }

    private ShipmentView view(DispatchShipment s) {
        return new ShipmentView(s.getId(),s.getDispatchReference(),s.getSalesDispatchRequestReference(),
            s.getSalesOrderReference(),s.getCustomerReference(),s.getProductReference(),s.getOrderQuantity(),
            s.getWarehouseAllocationReference(),s.getWarehouseAllocatedQuantity(),s.getPlannedShipmentQuantity(),
            s.getStatus().name(),s.getTransporterReference(),s.getVehicleReference(),s.getDriverReference(),
            s.getTransporterSnapshot(),s.getVehicleSnapshot(),s.getDriverSnapshot(),s.getDeliveryChallanReference(),s.getActualLoadedQuantity(),s.getLoadingStartedAt(),s.getFactoryExitAt(),
            s.getTransporterDeliveryStatus().name(),s.getCreatedAt(),s.getUpdatedAt(),s.getVersion());
    }
    private static void requireText(String value,String label) {
        if(value==null || value.isBlank()) throw new IllegalArgumentException(label+" is required");
    }
    private static void requirePositive(BigDecimal value,String label) {
        if(value==null || value.signum()<=0) throw new IllegalArgumentException(label+" must be greater than zero");
    }
    public record AssignTransport(String transporterReference, Map<String,String> transporterSnapshot,
        String vehicleReference, Map<String,String> vehicleSnapshot,
        String driverReference, Map<String,String> driverSnapshot) {}
    public record CreateShipment(String salesDispatchRequestReference,String salesOrderReference,
        String customerReference,String productReference,BigDecimal orderQuantity,BigDecimal plannedShipmentQuantity,
        String approvalReason) {}
    public record ShipmentView(UUID id,String dispatchReference,String salesDispatchRequestReference,
        String salesOrderReference,String customerReference,String productReference,BigDecimal orderQuantity,
        String warehouseAllocationReference,BigDecimal warehouseAllocatedQuantity,BigDecimal plannedShipmentQuantity,
        String status,String transporterReference,String vehicleReference,String driverReference,
        Map<String,Object> transporterSnapshot,Map<String,Object> vehicleSnapshot,Map<String,Object> driverSnapshot,
        String deliveryChallanReference,BigDecimal actualLoadedQuantity,java.time.Instant loadingStartedAt,
        java.time.Instant factoryExitAt,String transporterDeliveryStatus,java.time.Instant createdAt,
        java.time.Instant updatedAt,long version) {}
}
