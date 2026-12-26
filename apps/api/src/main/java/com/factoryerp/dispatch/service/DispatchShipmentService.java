package com.factoryerp.dispatch.service;

import com.factoryerp.audit.AuditService;
import com.factoryerp.dispatch.domain.DispatchPolicy;
import com.factoryerp.dispatch.persistence.DispatchShipment;
import com.factoryerp.dispatch.persistence.DispatchShipmentRepository;
import com.factoryerp.integration.quality.QualityPdiDispatchLookup;
import com.factoryerp.integration.sales.SalesDispatchRequestPort;
import com.factoryerp.common.ConflictException;
import com.factoryerp.common.NotFoundException;
import com.factoryerp.integration.warehouse.WarehouseDispatchAllocationPort;
import com.factoryerp.security.UserAccount;
import com.factoryerp.security.UserAccountRepository;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.math.BigDecimal;
import java.time.Instant;
import java.util.List;
import java.util.Map;
import java.util.UUID;
import java.util.stream.Collectors;

@Service
public class DispatchShipmentService {
    private final DispatchShipmentRepository shipments;
    private final UserAccountRepository accounts;
    private final AuditService audit;
    private final WarehouseDispatchAllocationPort warehouse;
    private final QualityPdiDispatchLookup qualityPdi;
    private final JdbcTemplate jdbc;
    private final SalesDispatchRequestPort salesRequests;

    public DispatchShipmentService(DispatchShipmentRepository shipments, UserAccountRepository accounts,
            AuditService audit, WarehouseDispatchAllocationPort warehouse,
            QualityPdiDispatchLookup qualityPdi, JdbcTemplate jdbc, SalesDispatchRequestPort salesRequests) {
        this.shipments = shipments;
        this.accounts = accounts;
        this.audit = audit;
        this.warehouse = warehouse;
        this.qualityPdi = qualityPdi;
        this.jdbc = jdbc;
        this.salesRequests = salesRequests;
    }

    @Transactional(readOnly = true)
    public List<SalesDispatchRequestPort.DispatchRequestSnapshot> listSalesDispatchRequests() {
        return salesRequests.listAssignedRequests();
    }

    @Transactional
    public ShipmentView createFromSalesRequest(UUID requestId, String approvalReason, UUID actorId, String actorRole) {
        var request = salesRequests.findRequest(requestId)
                .orElseThrow(() -> new NotFoundException("Sales Dispatch Request not found"));
        if (!"ASSIGNED".equals(request.status())) {
            throw new ConflictException("This Sales Dispatch Request has already been handed to Dispatch or is no longer active.");
        }
        CreateShipment command = new CreateShipment(request.requestReference(), request.salesOrderNumber(),
                request.customerReference(), request.productReference(), request.orderQuantity(),
                request.plannedShipmentQuantity(), approvalReason);
        ShipmentView shipment = createShipment(command, actorId, actorRole);
        salesRequests.recordDispatchCreated(request.id(), shipment.id(), shipment.dispatchReference(), actorId);
        return shipment;
    }

    private ShipmentView createShipment(CreateShipment command, UUID actorId, String actorRole) {
        requireText(command.salesDispatchRequestReference(), "Sales dispatch request reference");
        requireText(command.salesOrderReference(), "Sales order reference");
        requirePositive(command.orderQuantity(), "Order quantity");
        requirePositive(command.plannedShipmentQuantity(), "Planned shipment quantity");
        if (command.plannedShipmentQuantity().compareTo(command.orderQuantity()) > 0) {
            throw new IllegalArgumentException("Planned shipment quantity cannot exceed Sales order quantity");
        }
        UserAccount actor = accounts.getReferenceById(actorId);
        boolean partial = command.plannedShipmentQuantity().compareTo(command.orderQuantity()) < 0;
        if (partial && (!canApproveDispatch(actorRole) || command.approvalReason() == null || command.approvalReason().isBlank())) {
            throw new org.springframework.security.access.AccessDeniedException("Partial dispatch requires an authenticated Admin approval and reason");
        }
        String reference = "DSP-" + UUID.randomUUID().toString().substring(0, 8).toUpperCase();
        DispatchShipment shipment = new DispatchShipment(reference,
                command.salesDispatchRequestReference(), command.salesOrderReference(),
                command.customerReference(), command.productReference(), command.orderQuantity(),
                command.plannedShipmentQuantity(), actor);
        if (partial) shipment.setQuantityApproval(Map.of("authority", approvalAuthority(actorRole), "approverAccountId", actorId.toString(),
                "reason", command.approvalReason(), "approvedQuantity", command.plannedShipmentQuantity().toPlainString(),
                "scopeReference", reference));
        DispatchShipment saved = shipments.save(shipment);
        audit.record(actorId, "DISPATCH_CREATED", "DISPATCH_SHIPMENT", saved.getId(), null, null,
                Map.of("dispatchReference", reference, "salesOrderReference", command.salesOrderReference(), "status", "ASSIGNED"));
        return view(saved);
    }

    @Transactional
    public ShipmentView approveAllocatedQuantityChange(UUID shipmentId, BigDecimal revisedQuantity,
            String reason, UUID actorId, String actorRole) {
        if (!canApproveDispatch(actorRole)) {
            throw new org.springframework.security.access.AccessDeniedException(
                    "Post-allocation shipment quantity changes require an authorised Dispatch approver.");
        }
        requireText(reason, "Quantity-change approval reason");
        if (reason.trim().length() > 500) throw new IllegalArgumentException("Approval reason cannot exceed 500 characters.");
        DispatchShipment initial = shipments.findById(shipmentId)
                .orElseThrow(() -> new NotFoundException("Dispatch shipment not found."));
        var salesRequest = salesRequests.lockRequestByReferenceForDispatchMutation(
                initial.getSalesDispatchRequestReference())
                .orElseThrow(() -> new ConflictException("Post-allocation quantity changes require a linked Sales Dispatch Request."));
        if (!"DISPATCH_CREATED".equals(salesRequest.status())
                || !shipmentId.equals(salesRequest.dispatchShipmentId())) {
            throw new ConflictException("Sales Dispatch Request is not linked to this active Dispatch shipment.");
        }
        DispatchShipment shipment = lockShipment(shipmentId);
        if (!salesRequest.requestReference().equals(shipment.getSalesDispatchRequestReference())
                || salesRequest.plannedShipmentQuantity().compareTo(shipment.getPlannedShipmentQuantity()) != 0) {
            throw new ConflictException("Sales Dispatch Request and Dispatch shipment quantity snapshots do not match. Refresh and retry.");
        }
        if (shipment.getStatus() != DispatchShipment.Status.ASSIGNED
                || shipment.getLoadingStartedAt() != null || shipment.getActualLoadedQuantity() != null
                || shipment.getFactoryExitAt() != null) {
            throw new ConflictException("Allocated shipment quantity can change only before the shipment becomes READY_TO_LOAD or loading starts.");
        }
        if (shipment.getFinalBoxQualityReference() != null || shipment.getDeliveryChallanReference() != null) {
            throw new ConflictException("Allocated quantity must be changed before final box PDI and Delivery Challan are recorded.");
        }
        if (shipment.getWarehouseAllocationReference() == null) {
            throw new ConflictException("A Warehouse allocation is required before requesting a post-allocation quantity change.");
        }
        if (revisedQuantity == null || revisedQuantity.signum() <= 0
                || revisedQuantity.stripTrailingZeros().scale() > 0
                || revisedQuantity.compareTo(shipment.getOrderQuantity()) > 0) {
            throw new IllegalArgumentException("Revised shipment quantity must be a positive whole-box quantity no greater than the Sales Order.");
        }
        if (revisedQuantity.compareTo(shipment.getPlannedShipmentQuantity()) == 0) {
            throw new ConflictException("The revised shipment quantity must differ from the current approved quantity.");
        }

        String previousAllocationReference = shipment.getWarehouseAllocationReference();
        var previousAllocation = warehouse.getAllocation(shipmentId, previousAllocationReference);
        if (!"ACTIVE".equals(previousAllocation.status())
                || shipment.getWarehouseAllocatedQuantity() == null
                || previousAllocation.allocatedQuantity().compareTo(shipment.getWarehouseAllocatedQuantity()) != 0) {
            throw new ConflictException("The current Warehouse allocation is not active or does not match the Dispatch snapshot.");
        }

        UserAccount actor = accounts.getReferenceById(actorId);
        BigDecimal previousPlannedQuantity = shipment.getPlannedShipmentQuantity();
        BigDecimal previousAllocatedQuantity = shipment.getWarehouseAllocatedQuantity();
        var released = warehouse.releaseAllocation(shipmentId, previousAllocationReference, actorId);
        int expectedReleased = previousAllocation.allocatedQuantity().intValueExact();
        if (released.releasedBoxCount() != expectedReleased) {
            throw new ConflictException("Warehouse did not release the complete previous box allocation; no quantity change was committed.");
        }
        shipment.changePlannedShipmentQuantity(revisedQuantity, actor);
        shipment.setQuantityApproval(Map.of(
                "authority", actorRole,
                "approverAccountId", actorId.toString(),
                "reason", reason.trim(),
                "approvedQuantity", revisedQuantity.toPlainString(),
                "scopeReference", shipment.getDispatchReference()));
        shipments.save(shipment);

        var replacement = warehouse.allocate(shipmentId, previousAllocation.batchId(),
                previousAllocation.itemId(), previousAllocation.locationId(), actorId);
        if (!"ACTIVE".equals(replacement.status())
                || replacement.allocatedQuantity().compareTo(revisedQuantity) != 0) {
            throw new ConflictException("Warehouse did not confirm an allocation matching the revised approved shipment quantity.");
        }
        salesRequests.recordDispatchQuantityAmended(salesRequest.id(), shipmentId,
                previousPlannedQuantity, revisedQuantity, reason.trim(), actorId);

        audit.record(actorId, "DISPATCH_POST_ALLOCATION_QUANTITY_APPROVED", "DISPATCH_SHIPMENT",
                shipmentId, reason.trim(),
                Map.of("plannedShipmentQuantity", previousPlannedQuantity.toPlainString(),
                        "warehouseAllocationReference", previousAllocationReference,
                        "warehouseAllocatedQuantity", previousAllocatedQuantity.toPlainString()),
                Map.of("plannedShipmentQuantity", revisedQuantity.toPlainString(),
                        "warehouseAllocationReference", replacement.allocationReference(),
                        "warehouseAllocatedQuantity", replacement.allocatedQuantity().toPlainString(),
                        "approvalAuthority", "ADMIN"));
        return view(shipments.save(shipment));
    }

    @Transactional
    public ShipmentView assignTransport(UUID shipmentId, AssignTransport command, UUID actorId) {
        DispatchShipment shipment = lockShipment(shipmentId);
        new DispatchPolicy.TransportAssignment(command.transporterReference(), command.transporterSnapshot(),
                command.vehicleReference(), command.vehicleSnapshot(), command.driverReference(), command.driverSnapshot());
        if (shipment.getFinalBoxQualityReference() != null) {
            var pdi = qualityPdi.getDispatchPdi(UUID.fromString(shipment.getFinalBoxQualityReference()));
            String assignedRegistration = command.vehicleSnapshot().get("registrationNumber");
            if (assignedRegistration != null && !assignedRegistration.isBlank()
                    && !assignedRegistration.trim().equalsIgnoreCase(pdi.truckNumber().trim())) {
                throw new IllegalStateException("Assigned vehicle registration does not match the attached Quality PDI truck number.");
            }
        }
        UserAccount actor = accounts.getReferenceById(actorId);
        String previousTransporter = shipment.getTransporterReference();
        String previousVehicle = shipment.getVehicleReference();
        shipment.assignTransport(command.transporterReference(), command.transporterSnapshot(),
                command.vehicleReference(), command.vehicleSnapshot(), command.driverReference(), command.driverSnapshot(), actor);
        DispatchShipment saved = shipments.save(shipment);
        audit.record(actorId, "DISPATCH_TRANSPORT_ASSIGNED", "DISPATCH_SHIPMENT", saved.getId(),
                null, Map.of("transporterReference", previousTransporter == null ? "" : previousTransporter,
                        "vehicleReference", previousVehicle == null ? "" : previousVehicle),
                Map.of("transporterReference", command.transporterReference(),
                        "vehicleReference", command.vehicleReference(), "driverReference", command.driverReference()));
        return view(saved);
    }

    @Transactional
    public ShipmentView recordDeliveryChallan(UUID shipmentId, String challanReference, UUID actorId) {
        requireText(challanReference, "Delivery Challan reference");
        if (challanReference.length() > 120) throw new IllegalArgumentException("Delivery Challan reference cannot exceed 120 characters");
        DispatchShipment shipment = lockShipment(shipmentId);
        String previous = shipment.getDeliveryChallanReference();
        UserAccount actor = accounts.getReferenceById(actorId);
        shipment.assignDeliveryChallan(challanReference, actor);
        DispatchShipment saved = shipments.save(shipment);
        audit.record(actorId, "DISPATCH_CHALLAN_RECORDED", "DISPATCH_SHIPMENT", saved.getId(),
                null, Map.of("deliveryChallanReference", previous == null ? "" : previous),
                Map.of("deliveryChallanReference", challanReference));
        return view(saved);
    }

    @Transactional
    public ShipmentView recordQualityPdi(UUID shipmentId, UUID reportId, UUID actorId) {
        DispatchShipment shipment = lockShipment(shipmentId);
        if (shipment.getStatus() != DispatchShipment.Status.ASSIGNED) {
            throw new IllegalStateException("Quality PDI can be attached only while shipment is ASSIGNED");
        }
        if (reportId.toString().equals(shipment.getFinalBoxQualityReference())) return view(shipment);
        String previousPdiReference = shipment.getFinalBoxQualityReference();
        var pdi = qualityPdi.getDispatchPdi(reportId);
        Object assignedRegistration = shipment.getVehicleSnapshot() == null
                ? null : shipment.getVehicleSnapshot().get("registrationNumber");
        if (assignedRegistration != null && !String.valueOf(assignedRegistration).isBlank()
                && !String.valueOf(assignedRegistration).trim().equalsIgnoreCase(pdi.truckNumber().trim())) {
            throw new IllegalStateException("Selected Quality PDI truck number does not match the assigned Dispatch vehicle registration.");
        }
        UserAccount actor = accounts.getReferenceById(actorId);
        shipment.recordQualityInspections(reportId.toString(),
                DispatchShipment.InspectionResult.valueOf(pdi.boxResult()),
                DispatchShipment.InspectionSeverity.valueOf(pdi.boxSeverity()),
                reportId.toString(),
                DispatchShipment.InspectionResult.valueOf(pdi.vehicleResult()),
                DispatchShipment.InspectionSeverity.valueOf(pdi.vehicleSeverity()), actor);
        DispatchShipment saved = shipments.save(shipment);
        audit.record(actorId, "DISPATCH_QUALITY_PDI_ATTACHED", "DISPATCH_SHIPMENT", saved.getId(),
                null, Map.of("previousQualityPdiReference", previousPdiReference == null ? "" : previousPdiReference),
                Map.of("qualityPdiReference", reportId.toString(),
                        "boxResult", pdi.boxResult(), "boxSeverity", pdi.boxSeverity(),
                        "vehicleResult", pdi.vehicleResult(), "vehicleSeverity", pdi.vehicleSeverity(),
                        "pdiTruckNumber", pdi.truckNumber(), "pdiDispatchDate", pdi.dispatchDate().toString()));
        return view(saved);
    }

    @Transactional
    public ShipmentView overrideQuality(UUID shipmentId, QualityOverride command, UUID actorId, String actorRole) {
        if (!"ADMIN".equals(actorRole)) {
            throw new org.springframework.security.access.AccessDeniedException("Quality inspection override currently requires an authenticated Admin");
        }
        requireText(command.reason(), "Quality override reason");
        if (command.reason().length() > 500) throw new IllegalArgumentException("Quality override reason cannot exceed 500 characters");
        DispatchShipment shipment = lockShipment(shipmentId);
        if (shipment.getStatus() != DispatchShipment.Status.ASSIGNED) throw new IllegalStateException("Quality override can be recorded only while shipment is ASSIGNED");
        boolean box = "BOX".equalsIgnoreCase(command.inspectionType());
        if (!box && !"VEHICLE".equalsIgnoreCase(command.inspectionType())) throw new IllegalArgumentException("Inspection type must be BOX or VEHICLE");
        DispatchShipment.InspectionResult result = box ? shipment.getFinalBoxQualityResult() : shipment.getVehicleQualityResult();
        DispatchShipment.InspectionSeverity severity = box ? shipment.getFinalBoxQualitySeverity() : shipment.getVehicleQualitySeverity();
        String reportReference = box ? shipment.getFinalBoxQualityReference() : shipment.getVehicleQualityReference();
        Map<String,Object> previous = box ? shipment.getFinalBoxQualityOverride() : shipment.getVehicleQualityOverride();
        if (result != DispatchShipment.InspectionResult.FAILED || severity != DispatchShipment.InspectionSeverity.MINOR
                || reportReference == null) {
            throw new IllegalStateException("Only a recorded Minor inspection failure can be overridden; Critical failures remain blocked");
        }
        if (previous != null) throw new IllegalStateException("An inspection override is already recorded for this Quality report");
        UserAccount actor = accounts.getReferenceById(actorId);
        Map<String,Object> evidence = Map.of("authority", "ADMIN", "approverReference", actorId.toString(),
                "reason", command.reason(), "scopeReference", reportReference);
        shipment.recordQualityOverride(box, evidence, actor);
        DispatchShipment saved = shipments.save(shipment);
        audit.record(actorId, "DISPATCH_MINOR_QUALITY_FAILURE_OVERRIDDEN", "DISPATCH_SHIPMENT", saved.getId(),
                command.reason(), null, Map.of("inspectionType", box ? "BOX" : "VEHICLE",
                        "qualityReportReference", reportReference, "authority", "ADMIN"));
        return view(saved);
    }

    @Transactional
    public ShipmentView markReadyToLoad(UUID shipmentId, UUID actorId) {
        DispatchShipment shipment = lockShipment(shipmentId);
        assertLoadingReadiness(shipment, DispatchShipment.Status.ASSIGNED);
        UserAccount actor = accounts.getReferenceById(actorId);
        shipment.markReadyToLoad(actor);
        DispatchShipment saved = shipments.save(shipment);
        audit.record(actorId, "DISPATCH_READY_TO_LOAD", "DISPATCH_SHIPMENT", saved.getId(),
                null, Map.of("status", "ASSIGNED"), Map.of("status", "READY_TO_LOAD"));
        return view(saved);
    }

    @Transactional
    public ShipmentView startLoading(UUID shipmentId, UUID actorId) {
        DispatchShipment shipment = lockShipment(shipmentId);
        assertLoadingReadiness(shipment, DispatchShipment.Status.READY_TO_LOAD);
        UserAccount actor = accounts.getReferenceById(actorId);
        Instant now = Instant.now();
        shipment.startLoading(now, actor);
        DispatchShipment saved = shipments.save(shipment);
        jdbc.update("""
                INSERT INTO dispatch_loading_events (id, dispatch_id, event_type, quantity, event_at, note, recorded_by)
                VALUES (?, ?, 'LOADING_STARTED', NULL, ?, NULL, ?)
                """, UUID.randomUUID(), shipmentId, now, actorId);
        audit.record(actorId, "DISPATCH_LOADING_STARTED", "DISPATCH_SHIPMENT", saved.getId(),
                null, Map.of("status", "READY_TO_LOAD"), Map.of("status", "LOADING", "loadingStartedAt", now.toString()));
        return view(saved);
    }

    @Transactional
    public ShipmentView scanBox(UUID shipmentId, String boxCode, UUID actorId) {
        DispatchShipment shipment = lockShipment(shipmentId);
        if (shipment.getStatus() != DispatchShipment.Status.LOADING) throw new IllegalStateException("QR boxes can be scanned only while shipment is LOADING");
        requireText(shipment.getWarehouseAllocationReference(), "Warehouse allocation reference");
        var allocatedBox = warehouse.validateAllocatedBox(shipmentId, shipment.getWarehouseAllocationReference(), boxCode);
        String note = "BOX:" + allocatedBox.boxCode();
        Boolean alreadyScanned = jdbc.queryForObject("""
                SELECT EXISTS (
                    SELECT 1 FROM dispatch_loading_events
                    WHERE dispatch_id = ? AND event_type = 'QUANTITY_RECORDED' AND note = ?
                )
                """, Boolean.class, shipmentId, note);
        if (Boolean.TRUE.equals(alreadyScanned)) return view(shipment);
        BigDecimal nextQuantity = (shipment.getActualLoadedQuantity() == null ? BigDecimal.ZERO : shipment.getActualLoadedQuantity())
                .add(BigDecimal.ONE);
        if (nextQuantity.compareTo(shipment.getPlannedShipmentQuantity()) > 0
                || nextQuantity.compareTo(shipment.getWarehouseAllocatedQuantity()) > 0) {
            throw new IllegalStateException("Scanned boxes cannot exceed the approved shipment or Warehouse allocation quantity");
        }
        UserAccount actor = accounts.getReferenceById(actorId);
        shipment.recordLoadedBox(actor);
        DispatchShipment saved = shipments.save(shipment);
        Instant now = Instant.now();
        jdbc.update("""
                INSERT INTO dispatch_loading_events (id, dispatch_id, event_type, quantity, event_at, note, recorded_by)
                VALUES (?, ?, 'QUANTITY_RECORDED', 1, ?, ?, ?)
                """, UUID.randomUUID(), shipmentId, now, note, actorId);
        audit.record(actorId, "DISPATCH_FINISHED_BOX_SCANNED", "DISPATCH_SHIPMENT", saved.getId(),
                null, null, Map.of("boxCode", allocatedBox.boxCode(),
                        "actualLoadedQuantity", saved.getActualLoadedQuantity().toPlainString()));
        return view(saved);
    }

    @Transactional
    public ShipmentView completeDispatch(UUID shipmentId, UUID actorId) {
        DispatchShipment shipment = lockShipment(shipmentId);
        Instant exitAt = Instant.now();
        DispatchPolicy.assertCanCompleteDispatch(shipment.getDispatchReference(),
                DispatchPolicy.DispatchStatus.valueOf(shipment.getStatus().name()),
                quantityPlan(shipment), shipment.getActualLoadedQuantity(), exitAt);
        List<String> boxCodes = jdbc.queryForList("""
                SELECT note FROM dispatch_loading_events
                WHERE dispatch_id = ? AND event_type = 'QUANTITY_RECORDED' AND note LIKE 'BOX:%'
                ORDER BY event_at ASC, id ASC
                """, String.class, shipmentId).stream().map(note -> note.substring(4)).toList();
        if (shipment.getActualLoadedQuantity() == null
                || shipment.getActualLoadedQuantity().compareTo(BigDecimal.valueOf(boxCodes.size())) != 0) {
            throw new IllegalStateException("Every loaded finished box must have a unique QR scan before factory exit");
        }
        var consumption = warehouse.consumeAllocation(shipmentId, shipment.getWarehouseAllocationReference(), boxCodes, actorId);
        UserAccount actor = accounts.getReferenceById(actorId);
        shipment.completeDispatch(exitAt, actor);
        DispatchShipment saved = shipments.save(shipment);
        jdbc.update("""
                INSERT INTO dispatch_loading_events (id, dispatch_id, event_type, quantity, event_at, note, recorded_by)
                VALUES (?, ?, 'FACTORY_EXIT', NULL, ?, ?, ?)
                """, UUID.randomUUID(), shipmentId, exitAt, consumption.issueReference(), actorId);
        audit.record(actorId, "DISPATCH_FACTORY_EXIT_COMPLETED", "DISPATCH_SHIPMENT", saved.getId(),
                null, Map.of("actualLoadedQuantity", shipment.getActualLoadedQuantity().toPlainString()),
                Map.of("status", "DISPATCH_COMPLETED", "warehouseIssueReference", consumption.issueReference(),
                        "issuedBoxCount", consumption.issuedBoxCount()));
        return view(saved);
    }

    @Transactional
    public ShipmentView cancel(UUID shipmentId, CancelShipment command, UUID actorId, String actorRole) {
        DispatchShipment initial = shipments.findById(shipmentId)
                .orElseThrow(() -> new NotFoundException("Dispatch shipment not found."));
        var salesRequest = salesRequests.lockRequestByReferenceForDispatchMutation(
                initial.getSalesDispatchRequestReference()).orElse(null);
        DispatchShipment shipment = lockShipment(shipmentId);
        if (salesRequest != null && (!"DISPATCH_CREATED".equals(salesRequest.status())
                || !shipmentId.equals(salesRequest.dispatchShipmentId()))) {
            throw new ConflictException("Sales Dispatch Request is not linked to this active Dispatch shipment.");
        }
        DispatchShipment.Status current = shipment.getStatus();
        Map<String,Object> approval = null;
        if (current == DispatchShipment.Status.ASSIGNED || current == DispatchShipment.Status.READY_TO_LOAD) {
            requireText(command.salesCancellationReference(), "Sales cancellation reference");
            if (command.salesCancellationReference().length() > 120) throw new IllegalArgumentException("Sales cancellation reference cannot exceed 120 characters");
        } else if (current == DispatchShipment.Status.LOADING) {
            if (!"ADMIN".equals(actorRole)) throw new org.springframework.security.access.AccessDeniedException("In-progress cancellation currently requires an authenticated Admin approval");
            requireText(command.approvalReason(), "Admin cancellation approval reason");
            if (command.approvalReason().length() > 500) throw new IllegalArgumentException("Approval reason cannot exceed 500 characters");
            List<String> scannedBoxCodes = jdbc.queryForList("""
                    SELECT note FROM dispatch_loading_events
                    WHERE dispatch_id = ? AND event_type = 'QUANTITY_RECORDED' AND note LIKE 'BOX:%'
                    ORDER BY event_at ASC, id ASC
                    """, String.class, shipmentId).stream().map(note -> note.substring(4)).toList();
            List<String> returnedBoxCodes = command.returnedScannedBoxCodes() == null ? List.of()
                    : command.returnedScannedBoxCodes().stream().map(String::trim).toList();
            if (returnedBoxCodes.size() != new java.util.HashSet<>(returnedBoxCodes).size()
                    || !new java.util.HashSet<>(returnedBoxCodes).equals(new java.util.HashSet<>(scannedBoxCodes))
                    || returnedBoxCodes.size() != scannedBoxCodes.size()) {
                throw new ConflictException("Before cancelling a shipment in LOADING, physically returned QR box codes must exactly match every scanned box. Scanned boxes: " + scannedBoxCodes.size() + ".");
            }
            if (shipment.getWarehouseAllocationReference() == null) {
                throw new ConflictException("A Warehouse allocation is required to return scanned boxes.");
            }
            var allocated = warehouse.listAllocatedBoxes(shipmentId, shipment.getWarehouseAllocationReference());
            java.util.Set<String> allocatedCodes = allocated.stream().map(WarehouseDispatchAllocationPort.AllocatedBox::boxCode)
                    .collect(java.util.stream.Collectors.toSet());
            if (!allocatedCodes.containsAll(returnedBoxCodes)) {
                throw new ConflictException("A returned QR box is not part of this shipment's active Warehouse allocation.");
            }
            approval = Map.of("authority", "ADMIN", "approverAccountId", actorId.toString(),
                    "reason", command.approvalReason(), "scopeReference", shipment.getDispatchReference(),
                    "returnedScannedBoxCodes", returnedBoxCodes);
        } else {
            throw new IllegalStateException("A completed or already-cancelled shipment cannot be cancelled");
        }

        var release = warehouse.releaseAllocation(shipmentId, shipment.getWarehouseAllocationReference(), actorId);
        if (command.warehouseReservationReleaseReference() != null
                && !command.warehouseReservationReleaseReference().isBlank()
                && !command.warehouseReservationReleaseReference().equals(release.releaseReference())) {
            throw new IllegalArgumentException("Supplied Warehouse release reference does not match the completed Warehouse release transaction");
        }
        DispatchPolicy.assertCanCancel(shipment.getDispatchReference(),
                DispatchPolicy.DispatchStatus.valueOf(current.name()), command.salesCancellationReference(),
                release.releaseReference(), approval == null ? null : new DispatchPolicy.AuthorityApproval(
                        DispatchPolicy.ApprovalAuthority.ADMIN, actorId.toString(), command.approvalReason(),
                        shipment.getDispatchReference()));
        UserAccount actor = accounts.getReferenceById(actorId);
        String previousStatus = current.name();
        shipment.cancel(command.salesCancellationReference(), release.releaseReference(), approval, actor);
        DispatchShipment saved = shipments.save(shipment);
        audit.record(actorId, "DISPATCH_CANCELLED", "DISPATCH_SHIPMENT", saved.getId(), command.approvalReason(),
                Map.of("status", previousStatus),
                Map.of("status", "CANCELLED",
                        "salesCancellationReference", command.salesCancellationReference() == null ? "" : command.salesCancellationReference(),
                        "warehouseReservationReleaseReference", release.releaseReference(),
                        "releasedBoxCount", release.releasedBoxCount(),
                        "approvalAuthority", approval == null ? "NONE" : "ADMIN",
                        "returnedScannedBoxCodes", approval == null ? List.of() : approval.getOrDefault("returnedScannedBoxCodes", List.of())));
        if (salesRequest != null && "DISPATCH_CREATED".equals(salesRequest.status())) {
            requireText(command.salesCancellationReference(), "Sales cancellation reference");
            salesRequests.recordDispatchCancelled(salesRequest.id(), command.salesCancellationReference(),
                    command.approvalReason() == null ? "Cancellation recorded by Dispatch" : command.approvalReason(),
                    actorId);
        }
        return view(saved);
    }


    @Transactional
    public ShipmentView recordTransporterDeliveryStatus(UUID shipmentId, TransporterDeliveryUpdate command, UUID actorId) {
        DispatchShipment shipment = lockShipment(shipmentId);
        DispatchShipment.TransporterDeliveryStatus status = DispatchShipment.TransporterDeliveryStatus.valueOf(command.status().trim().toUpperCase(java.util.Locale.ROOT));
        if (status == DispatchShipment.TransporterDeliveryStatus.NOT_REPORTED) {
            throw new IllegalArgumentException("Transporter delivery status must record an update, delivery or discrepancy");
        }
        if ((status == DispatchShipment.TransporterDeliveryStatus.DELIVERY_REPORTED
                || status == DispatchShipment.TransporterDeliveryStatus.DISCREPANCY_REPORTED)
                && (command.evidenceReference() == null || command.evidenceReference().isBlank())) {
            throw new IllegalArgumentException("Delivery or discrepancy reports require an evidence reference");
        }
        if (command.evidenceReference() != null && command.evidenceReference().length() > 120) {
            throw new IllegalArgumentException("Transporter evidence reference cannot exceed 120 characters");
        }
        if (command.notes() != null && command.notes().length() > 500) {
            throw new IllegalArgumentException("Transporter delivery notes cannot exceed 500 characters");
        }
        String previous = shipment.getTransporterDeliveryStatus().name();
        UserAccount actor = accounts.getReferenceById(actorId);
        shipment.recordTransporterDeliveryStatus(status, actor);
        DispatchShipment saved = shipments.save(shipment);
        audit.record(actorId, "DISPATCH_TRANSPORTER_DELIVERY_STATUS_UPDATED", "DISPATCH_SHIPMENT",
                saved.getId(), command.notes(), Map.of("status", previous),
                Map.of("status", status.name(), "evidenceReference",
                        command.evidenceReference() == null ? "" : command.evidenceReference(),
                        "notes", command.notes() == null ? "" : command.notes()));
        return view(saved);
    }

    @Transactional(readOnly = true)
    public List<WarehouseDispatchAllocationPort.AllocatedBox> listAllocatedBoxes(UUID shipmentId) {
        DispatchShipment shipment = shipments.findById(shipmentId)
                .orElseThrow(() -> new IllegalArgumentException("Dispatch shipment not found"));
        if (shipment.getWarehouseAllocationReference() == null) return List.of();
        return warehouse.listAllocatedBoxes(shipmentId, shipment.getWarehouseAllocationReference());
    }

    @Transactional(readOnly = true)
    public List<ShipmentView> list() {
        return shipments.findAllByOrderByCreatedAtDesc().stream().map(this::view).toList();
    }

    @Transactional(readOnly = true)
    public ShipmentView get(UUID id) {
        return view(shipments.findById(id).orElseThrow(() -> new IllegalArgumentException("Dispatch shipment not found")));
    }

    private void assertLoadingReadiness(DispatchShipment shipment, DispatchShipment.Status expectedCurrentStatus) {
        if (shipment.getStatus() != expectedCurrentStatus) {
            throw new IllegalStateException("Shipment is not at the correct stage for loading readiness");
        }
        requireText(shipment.getWarehouseAllocationReference(), "Warehouse allocation reference");
        var allocation = warehouse.getAllocation(shipment.getId(), shipment.getWarehouseAllocationReference());
        if (!"ACTIVE".equals(allocation.status())
                || shipment.getWarehouseAllocatedQuantity() == null
                || allocation.allocatedQuantity().compareTo(shipment.getWarehouseAllocatedQuantity()) != 0) {
            throw new IllegalStateException("Warehouse allocation is not active or does not match the Dispatch allocation snapshot");
        }
        DispatchPolicy.LoadingReadiness readiness = new DispatchPolicy.LoadingReadiness(
                shipment.getDispatchReference(), DispatchPolicy.DispatchStatus.READY_TO_LOAD,
                shipment.getWarehouseAllocationReference(), quantityPlan(shipment),
                transportAssignment(shipment), qualityGate(shipment.getFinalBoxQualityReference(),
                        shipment.getFinalBoxQualityResult(), shipment.getFinalBoxQualitySeverity(),
                        shipment.getFinalBoxQualityOverride()),
                qualityGate(shipment.getVehicleQualityReference(), shipment.getVehicleQualityResult(),
                        shipment.getVehicleQualitySeverity(), shipment.getVehicleQualityOverride()),
                shipment.getDeliveryChallanReference());
        DispatchPolicy.assertCanStartLoading(readiness);
    }

    private DispatchPolicy.QuantityPlan quantityPlan(DispatchShipment shipment) {
        DispatchPolicy.QuantityApproval approval = null;
        Map<String,Object> value = shipment.getQuantityApproval();
        if (value != null) {
            DispatchPolicy.AuthorityApproval evidence = new DispatchPolicy.AuthorityApproval(
                    DispatchPolicy.ApprovalAuthority.valueOf(String.valueOf(value.get("authority"))),
                    String.valueOf(value.get("approverAccountId")), String.valueOf(value.get("reason")),
                    String.valueOf(value.get("scopeReference")));
            approval = new DispatchPolicy.QuantityApproval(
                    new BigDecimal(String.valueOf(value.get("approvedQuantity"))), evidence);
        }
        return new DispatchPolicy.QuantityPlan(shipment.getDispatchReference(), shipment.getOrderQuantity(),
                shipment.getWarehouseAllocatedQuantity(), shipment.getPlannedShipmentQuantity(), approval);
    }

    private DispatchPolicy.TransportAssignment transportAssignment(DispatchShipment shipment) {
        if (shipment.getTransporterReference() == null || shipment.getVehicleReference() == null
                || shipment.getDriverReference() == null) return null;
        return new DispatchPolicy.TransportAssignment(shipment.getTransporterReference(),
                stringMap(shipment.getTransporterSnapshot()), shipment.getVehicleReference(),
                stringMap(shipment.getVehicleSnapshot()), shipment.getDriverReference(),
                stringMap(shipment.getDriverSnapshot()));
    }

    private DispatchPolicy.QualityGate qualityGate(String reference, DispatchShipment.InspectionResult result,
            DispatchShipment.InspectionSeverity severity, Map<String,Object> overrideMap) {
        DispatchPolicy.InspectionResult policyResult = DispatchPolicy.InspectionResult.valueOf(result.name());
        DispatchPolicy.InspectionSeverity policySeverity = DispatchPolicy.InspectionSeverity.valueOf(severity.name());
        DispatchPolicy.InspectionOverride override = null;
        if (overrideMap != null) {
            DispatchPolicy.AuthorityApproval evidence = new DispatchPolicy.AuthorityApproval(
                    DispatchPolicy.ApprovalAuthority.valueOf(String.valueOf(overrideMap.get("authority"))),
                    String.valueOf(overrideMap.get("approverReference")), String.valueOf(overrideMap.get("reason")),
                    String.valueOf(overrideMap.get("scopeReference")));
            override = new DispatchPolicy.InspectionOverride(evidence);
        }
        return new DispatchPolicy.QualityGate(reference, policyResult, policySeverity, override);
    }

    private Map<String,String> stringMap(Map<String,Object> source) {
        if (source == null) return Map.of();
        return source.entrySet().stream().collect(Collectors.toMap(Map.Entry::getKey,
                entry -> entry.getValue() == null ? "" : String.valueOf(entry.getValue())));
    }

    private DispatchShipment lockShipment(UUID shipmentId) {
        DispatchShipment shipment = shipments.findByIdForUpdate(shipmentId)
                .orElseThrow(() -> new IllegalArgumentException("Dispatch shipment not found"));
        if (shipment.getCancellationHoldId() != null) {
            throw new ConflictException("Dispatch execution is blocked by Sales Order cancellation hold " + shipment.getCancellationHoldId());
        }
        return shipment;
    }

    private ShipmentView view(DispatchShipment s) {
        return new ShipmentView(s.getId(), s.getDispatchReference(), s.getSalesDispatchRequestReference(),
                s.getSalesOrderReference(), s.getCustomerReference(), s.getProductReference(), s.getOrderQuantity(),
                s.getWarehouseAllocationReference(), s.getWarehouseAllocatedQuantity(), s.getPlannedShipmentQuantity(),
                s.getStatus().name(), s.getTransporterReference(), s.getVehicleReference(), s.getDriverReference(),
                s.getTransporterSnapshot(), s.getVehicleSnapshot(), s.getDriverSnapshot(), s.getDeliveryChallanReference(),
                s.getActualLoadedQuantity(), s.getLoadingStartedAt(), s.getFactoryExitAt(),
                s.getFinalBoxQualityReference(), s.getFinalBoxQualityResult().name(), s.getFinalBoxQualitySeverity().name(),
                s.getFinalBoxQualityOverride(), s.getVehicleQualityReference(), s.getVehicleQualityResult().name(),
                s.getVehicleQualitySeverity().name(), s.getVehicleQualityOverride(),
                s.getWarehouseReservationReleaseReference(), s.getQuantityApproval(),
                s.getTransporterDeliveryStatus().name(), s.getCancellationHoldId(), s.getCreatedAt(), s.getUpdatedAt(), s.getVersion());
    }

    private static boolean canApproveDispatch(String roleCode) { return "ADMIN".equals(roleCode) || "DISPATCH_APPROVER".equals(roleCode); }
    private static String approvalAuthority(String roleCode) {
        return "DISPATCH_APPROVER".equals(roleCode) ? "AUTHORISED_DELEGATE" : "ADMIN";
    }

    private static void requireText(String value, String label) {
        if (value == null || value.isBlank()) throw new IllegalArgumentException(label + " is required");
    }

    private static void requirePositive(BigDecimal value, String label) {
        if (value == null || value.signum() <= 0) throw new IllegalArgumentException(label + " must be greater than zero");
    }

    public record CancelShipment(String salesCancellationReference, String warehouseReservationReleaseReference, String approvalReason, List<String> returnedScannedBoxCodes) { public CancelShipment(String salesCancellationReference,String warehouseReservationReleaseReference,String approvalReason){this(salesCancellationReference,warehouseReservationReleaseReference,approvalReason,List.of());} }
    public record QualityOverride(String inspectionType, String reason) {}
    public record TransporterDeliveryUpdate(String status, String evidenceReference, String notes) {}
    public record AssignTransport(String transporterReference, Map<String,String> transporterSnapshot,
        String vehicleReference, Map<String,String> vehicleSnapshot, String driverReference, Map<String,String> driverSnapshot) {}
    public record CreateShipment(String salesDispatchRequestReference, String salesOrderReference,
        String customerReference, String productReference, BigDecimal orderQuantity, BigDecimal plannedShipmentQuantity,
        String approvalReason) {}
    public record ShipmentView(UUID id, String dispatchReference, String salesDispatchRequestReference,
        String salesOrderReference, String customerReference, String productReference, BigDecimal orderQuantity,
        String warehouseAllocationReference, BigDecimal warehouseAllocatedQuantity, BigDecimal plannedShipmentQuantity,
        String status, String transporterReference, String vehicleReference, String driverReference,
        Map<String,Object> transporterSnapshot, Map<String,Object> vehicleSnapshot, Map<String,Object> driverSnapshot,
        String deliveryChallanReference, BigDecimal actualLoadedQuantity, Instant loadingStartedAt,
        Instant factoryExitAt, String finalBoxQualityReference, String finalBoxQualityResult,
        String finalBoxQualitySeverity, Map<String,Object> finalBoxQualityOverride,
        String vehicleQualityReference, String vehicleQualityResult, String vehicleQualitySeverity,
        Map<String,Object> vehicleQualityOverride, String warehouseReservationReleaseReference,
        Map<String,Object> quantityApproval, String transporterDeliveryStatus, UUID cancellationHoldId, Instant createdAt,
        Instant updatedAt, long version) {}
}
