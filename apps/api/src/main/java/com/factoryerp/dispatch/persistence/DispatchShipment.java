package com.factoryerp.dispatch.persistence;

import com.factoryerp.security.UserAccount;
import jakarta.persistence.*;
import org.hibernate.annotations.CreationTimestamp;
import org.hibernate.annotations.UpdateTimestamp;
import org.hibernate.annotations.JdbcTypeCode;
import org.hibernate.type.SqlTypes;
import java.math.BigDecimal;
import java.time.Instant;
import java.util.Map;
import java.util.UUID;

@Entity
@Table(name = "dispatch_shipments")
public class DispatchShipment {
    public enum Status { ASSIGNED, READY_TO_LOAD, LOADING, DISPATCH_COMPLETED, CANCELLED }
    public enum InspectionResult { NOT_RECORDED, PASSED, FAILED }
    public enum InspectionSeverity { NONE, MINOR, CRITICAL }
    public enum TransporterDeliveryStatus { NOT_REPORTED, UPDATE_RECORDED, DELIVERY_REPORTED, DISCREPANCY_REPORTED }

    @Id
    @GeneratedValue(strategy = GenerationType.UUID)
    private UUID id;
    @Column(name="dispatch_reference", nullable=false, unique=true, length=40)
    private String dispatchReference;
    @Column(name="sales_dispatch_request_reference", nullable=false, length=120)
    private String salesDispatchRequestReference;
    @Column(name="sales_order_reference", nullable=false, length=120)
    private String salesOrderReference;
    @Column(name="customer_reference", length=120)
    private String customerReference;
    @Column(name="product_reference", length=120)
    private String productReference;
    @Column(name="order_quantity", nullable=false, precision=14, scale=3)
    private BigDecimal orderQuantity;
    @Column(name="warehouse_allocation_reference", length=120)
    private String warehouseAllocationReference;
    @Column(name="warehouse_allocated_quantity", precision=14, scale=3)
    private BigDecimal warehouseAllocatedQuantity;
    @Column(name="planned_shipment_quantity", nullable=false, precision=14, scale=3)
    private BigDecimal plannedShipmentQuantity;
    @JdbcTypeCode(SqlTypes.JSON) @Column(name="quantity_approval", columnDefinition="jsonb")
    private Map<String,Object> quantityApproval;
    @Enumerated(EnumType.STRING) @Column(nullable=false, length=24)
    private Status status = Status.ASSIGNED;

    @Column(name="transporter_reference", length=120) private String transporterReference;
    @JdbcTypeCode(SqlTypes.JSON) @Column(name="transporter_snapshot", columnDefinition="jsonb") private Map<String,Object> transporterSnapshot;
    @Column(name="vehicle_reference", length=120) private String vehicleReference;
    @JdbcTypeCode(SqlTypes.JSON) @Column(name="vehicle_snapshot", columnDefinition="jsonb") private Map<String,Object> vehicleSnapshot;
    @Column(name="driver_reference", length=120) private String driverReference;
    @JdbcTypeCode(SqlTypes.JSON) @Column(name="driver_snapshot", columnDefinition="jsonb") private Map<String,Object> driverSnapshot;

    @Column(name="final_box_quality_reference", length=120) private String finalBoxQualityReference;
    @Enumerated(EnumType.STRING) @Column(name="final_box_quality_result", nullable=false, length=20) private InspectionResult finalBoxQualityResult = InspectionResult.NOT_RECORDED;
    @Enumerated(EnumType.STRING) @Column(name="final_box_quality_severity", nullable=false, length=20) private InspectionSeverity finalBoxQualitySeverity = InspectionSeverity.NONE;
    @JdbcTypeCode(SqlTypes.JSON) @Column(name="final_box_quality_override", columnDefinition="jsonb") private Map<String,Object> finalBoxQualityOverride;
    @Column(name="vehicle_quality_reference", length=120) private String vehicleQualityReference;
    @Enumerated(EnumType.STRING) @Column(name="vehicle_quality_result", nullable=false, length=20) private InspectionResult vehicleQualityResult = InspectionResult.NOT_RECORDED;
    @Enumerated(EnumType.STRING) @Column(name="vehicle_quality_severity", nullable=false, length=20) private InspectionSeverity vehicleQualitySeverity = InspectionSeverity.NONE;
    @JdbcTypeCode(SqlTypes.JSON) @Column(name="vehicle_quality_override", columnDefinition="jsonb") private Map<String,Object> vehicleQualityOverride;

    @Column(name="delivery_challan_reference", length=120) private String deliveryChallanReference;
    @Column(name="actual_loaded_quantity", precision=14, scale=3) private BigDecimal actualLoadedQuantity;
    @Column(name="loading_started_at") private Instant loadingStartedAt;
    @Column(name="factory_exit_at") private Instant factoryExitAt;
    @Column(name="sales_cancellation_reference", length=120) private String salesCancellationReference;
    @Column(name="cancellation_hold_id") private UUID cancellationHoldId;
    @Column(name="warehouse_reservation_release_reference", length=120) private String warehouseReservationReleaseReference;
    @JdbcTypeCode(SqlTypes.JSON) @Column(name="cancellation_approval", columnDefinition="jsonb") private Map<String,Object> cancellationApproval;
    @Enumerated(EnumType.STRING) @Column(name="transporter_delivery_status", nullable=false, length=32) private TransporterDeliveryStatus transporterDeliveryStatus = TransporterDeliveryStatus.NOT_REPORTED;

    @ManyToOne(fetch=FetchType.LAZY) @JoinColumn(name="created_by", nullable=false) private UserAccount createdBy;
    @ManyToOne(fetch=FetchType.LAZY) @JoinColumn(name="updated_by", nullable=false) private UserAccount updatedBy;
    @CreationTimestamp @Column(name="created_at", nullable=false, updatable=false) private Instant createdAt;
    @UpdateTimestamp @Column(name="updated_at", nullable=false) private Instant updatedAt;
    @Version @Column(nullable=false) private long version;

    protected DispatchShipment() {}

    public DispatchShipment(String dispatchReference, String salesDispatchRequestReference,
            String salesOrderReference, String customerReference, String productReference,
            BigDecimal orderQuantity, BigDecimal plannedShipmentQuantity, UserAccount actor) {
        this.dispatchReference=dispatchReference;
        this.salesDispatchRequestReference=salesDispatchRequestReference;
        this.salesOrderReference=salesOrderReference;
        this.customerReference=customerReference;
        this.productReference=productReference;
        this.orderQuantity=orderQuantity;
        this.plannedShipmentQuantity=plannedShipmentQuantity;
        this.createdBy=actor;
        this.updatedBy=actor;
    }

    public void recordWarehouseAllocation(String allocationReference, BigDecimal allocatedQuantity, UserAccount actor) {
        if (status != Status.ASSIGNED) throw new IllegalStateException("Warehouse allocation can be recorded only while shipment is ASSIGNED");
        if (allocationReference == null || allocationReference.isBlank()) throw new IllegalArgumentException("Warehouse allocation reference is required");
        if (allocatedQuantity == null || allocatedQuantity.signum() <= 0
                || allocatedQuantity.compareTo(plannedShipmentQuantity) != 0) {
            throw new IllegalArgumentException("Warehouse allocated quantity must exactly match the planned shipment quantity");
        }
        if (warehouseAllocationReference != null && !warehouseAllocationReference.equals(allocationReference)) {
            throw new IllegalStateException("A different Warehouse allocation is already recorded for this shipment");
        }
        if (warehouseAllocatedQuantity != null && warehouseAllocatedQuantity.compareTo(allocatedQuantity) != 0) {
            throw new IllegalStateException("Warehouse allocated quantity cannot be changed after allocation");
        }
        this.warehouseAllocationReference = allocationReference;
        this.warehouseAllocatedQuantity = allocatedQuantity;
        this.updatedBy = actor;
    }

    /** Called only by the Warehouse-owned allocation adapter after the prior reservation set is released. */
    public void replaceWarehouseAllocation(String previousReference, String nextReference,
            BigDecimal allocatedQuantity, UserAccount actor) {
        if (status != Status.ASSIGNED) throw new IllegalStateException("Warehouse allocation can be replaced only while shipment is ASSIGNED");
        if (warehouseAllocationReference == null || !warehouseAllocationReference.equals(previousReference)) {
            throw new IllegalStateException("The previous Warehouse allocation reference does not match this shipment");
        }
        if (nextReference == null || nextReference.isBlank() || nextReference.equals(previousReference)) {
            throw new IllegalArgumentException("A new Warehouse allocation reference is required");
        }
        if (allocatedQuantity == null || allocatedQuantity.signum() <= 0
                || allocatedQuantity.compareTo(plannedShipmentQuantity) != 0) {
            throw new IllegalArgumentException("Replacement Warehouse allocation must exactly match the revised planned shipment quantity");
        }
        this.warehouseAllocationReference = nextReference;
        this.warehouseAllocatedQuantity = allocatedQuantity;
        this.updatedBy = actor;
    }

    public void changePlannedShipmentQuantity(BigDecimal quantity, UserAccount actor) {
        if (status != Status.ASSIGNED || loadingStartedAt != null || actualLoadedQuantity != null || factoryExitAt != null) {
            throw new IllegalStateException("Shipment quantity can change only before loading starts");
        }
        if (quantity == null || quantity.signum() <= 0 || quantity.stripTrailingZeros().scale() > 0
                || quantity.compareTo(orderQuantity) > 0) {
            throw new IllegalArgumentException("Planned shipment quantity must be a positive whole-box quantity no greater than the Sales Order");
        }
        this.plannedShipmentQuantity = quantity;
        this.updatedBy = actor;
    }

    public void recordQualityInspections(String boxReference, InspectionResult boxResult, InspectionSeverity boxSeverity,
            String vehicleReference, InspectionResult vehicleResult, InspectionSeverity vehicleSeverity, UserAccount actor) {
        if (status != Status.ASSIGNED) throw new IllegalStateException("Quality PDI can be attached only while shipment is ASSIGNED");
        this.finalBoxQualityReference = boxReference;
        this.finalBoxQualityResult = boxResult;
        this.finalBoxQualitySeverity = boxSeverity;
        this.finalBoxQualityOverride = null;
        this.vehicleQualityReference = vehicleReference;
        this.vehicleQualityResult = vehicleResult;
        this.vehicleQualitySeverity = vehicleSeverity;
        this.vehicleQualityOverride = null;
        this.updatedBy = actor;
    }

    public void recordQualityOverride(boolean boxInspection, Map<String,Object> override, UserAccount actor) {
        if (status != Status.ASSIGNED) throw new IllegalStateException("Quality override can be recorded only while shipment is ASSIGNED");
        if (override == null || override.isEmpty()) throw new IllegalArgumentException("Quality override evidence is required");
        if (boxInspection) this.finalBoxQualityOverride = new java.util.HashMap<>(override);
        else this.vehicleQualityOverride = new java.util.HashMap<>(override);
        this.updatedBy = actor;
    }

    public void markReadyToLoad(UserAccount actor) {
        if (status != Status.ASSIGNED) throw new IllegalStateException("Only an ASSIGNED shipment can become READY_TO_LOAD");
        this.status = Status.READY_TO_LOAD;
        this.updatedBy = actor;
    }

    public void startLoading(Instant startedAt, UserAccount actor) {
        if (status != Status.READY_TO_LOAD) throw new IllegalStateException("Shipment must be READY_TO_LOAD before loading starts");
        this.status = Status.LOADING;
        this.loadingStartedAt = startedAt;
        this.actualLoadedQuantity = BigDecimal.ZERO;
        this.updatedBy = actor;
    }

    public void recordLoadedBox(UserAccount actor) {
        if (status != Status.LOADING) throw new IllegalStateException("Boxes can be scanned only while shipment is LOADING");
        this.actualLoadedQuantity = (this.actualLoadedQuantity == null ? BigDecimal.ZERO : this.actualLoadedQuantity).add(BigDecimal.ONE);
        this.updatedBy = actor;
    }

    public void completeDispatch(Instant factoryExitAt, UserAccount actor) {
        if (status != Status.LOADING) throw new IllegalStateException("Only a LOADING shipment can complete factory exit");
        this.status = Status.DISPATCH_COMPLETED;
        this.factoryExitAt = factoryExitAt;
        this.updatedBy = actor;
    }

    public void markUpdatedBy(UserAccount actor) { this.updatedBy=actor; }
    public void setQuantityApproval(Map<String,Object> approval) { this.quantityApproval=approval; }
    public void assignTransport(String transporterRef, Map<String,String> transporterDetails,
            String vehicleRef, Map<String,String> vehicleDetails,
            String driverRef, Map<String,String> driverDetails, UserAccount actor) {
        if (status != Status.ASSIGNED) {
            throw new IllegalStateException("Transport can be assigned only while the shipment is ASSIGNED");
        }
        this.transporterReference = transporterRef;
        this.transporterSnapshot = new java.util.HashMap<>(transporterDetails);
        this.vehicleReference = vehicleRef;
        this.vehicleSnapshot = new java.util.HashMap<>(vehicleDetails);
        this.driverReference = driverRef;
        this.driverSnapshot = new java.util.HashMap<>(driverDetails);
        this.updatedBy = actor;
    }
    public Map<String,Object> getTransporterSnapshot(){return transporterSnapshot;}
    public Map<String,Object> getVehicleSnapshot(){return vehicleSnapshot;}
    public Map<String,Object> getDriverSnapshot(){return driverSnapshot;}
    public void assignDeliveryChallan(String challanReference, UserAccount actor) {
        if (status != Status.ASSIGNED) {
            throw new IllegalStateException("Delivery Challan can be recorded only while the shipment is ASSIGNED");
        }
        if (deliveryChallanReference != null && !deliveryChallanReference.equals(challanReference)) {
            throw new IllegalStateException("A Delivery Challan is already recorded for this shipment");
        }
        this.deliveryChallanReference = challanReference;
        this.updatedBy = actor;
    }

    public void cancel(String salesCancellationReference, String warehouseReleaseReference, Map<String,Object> approval, UserAccount actor) {
        if (status == Status.CANCELLED || status == Status.DISPATCH_COMPLETED) throw new IllegalStateException("A completed or already-cancelled shipment cannot be cancelled");
        this.salesCancellationReference = salesCancellationReference;
        this.warehouseReservationReleaseReference = warehouseReleaseReference;
        this.cancellationApproval = approval;
        this.status = Status.CANCELLED;
        this.updatedBy = actor;
    }
    public String getSalesCancellationReference(){return salesCancellationReference;}
    public UUID getCancellationHoldId(){return cancellationHoldId;}
    public String getWarehouseReservationReleaseReference(){return warehouseReservationReleaseReference;}
    public Map<String,Object> getCancellationApproval(){return cancellationApproval;}

    public void recordTransporterDeliveryStatus(TransporterDeliveryStatus status, UserAccount actor) {
        if (this.status != Status.DISPATCH_COMPLETED) {
            throw new IllegalStateException("Transporter delivery status can be updated only after factory exit");
        }
        this.transporterDeliveryStatus = status;
        this.updatedBy = actor;
    }
    public UUID getId(){return id;} public String getDispatchReference(){return dispatchReference;}
    public String getSalesDispatchRequestReference(){return salesDispatchRequestReference;}
    public String getSalesOrderReference(){return salesOrderReference;} public String getCustomerReference(){return customerReference;}
    public String getProductReference(){return productReference;} public BigDecimal getOrderQuantity(){return orderQuantity;}
    public String getWarehouseAllocationReference(){return warehouseAllocationReference;}
    public BigDecimal getWarehouseAllocatedQuantity(){return warehouseAllocatedQuantity;}
    public Map<String,Object> getQuantityApproval(){return quantityApproval;}
    public String getFinalBoxQualityReference(){return finalBoxQualityReference;}
    public InspectionResult getFinalBoxQualityResult(){return finalBoxQualityResult;}
    public InspectionSeverity getFinalBoxQualitySeverity(){return finalBoxQualitySeverity;}
    public Map<String,Object> getFinalBoxQualityOverride(){return finalBoxQualityOverride;}
    public String getVehicleQualityReference(){return vehicleQualityReference;}
    public InspectionResult getVehicleQualityResult(){return vehicleQualityResult;}
    public InspectionSeverity getVehicleQualitySeverity(){return vehicleQualitySeverity;}
    public Map<String,Object> getVehicleQualityOverride(){return vehicleQualityOverride;}
    public BigDecimal getPlannedShipmentQuantity(){return plannedShipmentQuantity;} public Status getStatus(){return status;}
    public String getTransporterReference(){return transporterReference;} public String getVehicleReference(){return vehicleReference;}
    public String getDriverReference(){return driverReference;} public String getDeliveryChallanReference(){return deliveryChallanReference;}
    public BigDecimal getActualLoadedQuantity(){return actualLoadedQuantity;} public Instant getLoadingStartedAt(){return loadingStartedAt;}
    public Instant getFactoryExitAt(){return factoryExitAt;} public TransporterDeliveryStatus getTransporterDeliveryStatus(){return transporterDeliveryStatus;}
    public Instant getCreatedAt(){return createdAt;} public Instant getUpdatedAt(){return updatedAt;} public long getVersion(){return version;}
}
