package com.factoryerp.dispatch.service;

import com.factoryerp.audit.AuditService;
import com.factoryerp.dispatch.domain.DispatchPolicy;
import com.factoryerp.dispatch.persistence.DispatchShipment;
import com.factoryerp.dispatch.persistence.DispatchShipmentRepository;
import com.factoryerp.dispatch.persistence.DispatchTransporterUpdate;
import com.factoryerp.dispatch.persistence.DispatchTransporterUpdateRepository;
import com.factoryerp.security.UserAccount;
import com.factoryerp.security.UserAccountRepository;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.math.BigDecimal;
import java.time.Instant;
import java.util.List;
import java.util.Map;
import java.util.UUID;

@Service
public class DispatchTransporterUpdateService {
    private final DispatchShipmentRepository shipments;
    private final DispatchTransporterUpdateRepository updates;
    private final UserAccountRepository accounts;
    private final AuditService audit;

    public DispatchTransporterUpdateService(
            DispatchShipmentRepository shipments,
            DispatchTransporterUpdateRepository updates,
            UserAccountRepository accounts,
            AuditService audit) {
        this.shipments = shipments;
        this.updates = updates;
        this.accounts = accounts;
        this.audit = audit;
    }

    @Transactional
    public TransporterUpdateView record(UUID shipmentId, RecordTransporterUpdate command, UUID actorId) {
        DispatchShipment shipment = findShipment(shipmentId);
        DispatchPolicy.assertCanRecordTransporterUpdate(
                DispatchPolicy.DispatchStatus.valueOf(shipment.getStatus().name()));

        if (shipment.getTransporterReference() == null || shipment.getTransporterReference().isBlank()) {
            throw new IllegalStateException("A transporter must be assigned before recording transporter updates");
        }

        DispatchPolicy.TransporterUpdate policyInput = new DispatchPolicy.TransporterUpdate(
                DispatchPolicy.TransporterUpdateType.valueOf(command.updateType().name()),
                command.reportedStatus(),
                command.discrepancyQuantity(),
                command.discrepancyNote());

        UserAccount actor = accounts.getReferenceById(actorId);
        DispatchTransporterUpdate update = updates.save(new DispatchTransporterUpdate(
                shipment,
                DispatchTransporterUpdate.UpdateType.valueOf(policyInput.type().name()),
                command.reportedStatus(),
                command.reportedLocation(),
                command.reportedAt(),
                shipment.getTransporterReference(),
                command.discrepancyQuantity(),
                command.discrepancyNote(),
                command.evidenceReference(),
                actor));

        DispatchShipment.TransporterDeliveryStatus nextStatus = switch (policyInput.type()) {
            case DELIVERY_REPORTED -> DispatchShipment.TransporterDeliveryStatus.DELIVERY_REPORTED;
            case DISCREPANCY_REPORTED -> DispatchShipment.TransporterDeliveryStatus.DISCREPANCY_REPORTED;
            case STATUS_UPDATE, DELIVERY_FAILED, RETURN_REPORTED ->
                    DispatchShipment.TransporterDeliveryStatus.UPDATE_RECORDED;
        };
        String previousStatus = shipment.getTransporterDeliveryStatus().name();
        shipment.recordTransporterDeliveryStatus(nextStatus, actor);
        shipments.save(shipment);

        audit.record(actorId, "DISPATCH_TRANSPORTER_UPDATE_RECORDED", "DISPATCH_SHIPMENT",
                shipment.getId(), command.discrepancyNote(),
                Map.of("transporterDeliveryStatus", previousStatus),
                Map.of("transporterDeliveryStatus", nextStatus.name(),
                        "updateType", policyInput.type().name(),
                        "transporterUpdateId", update.getId().toString()));

        return view(update);
    }

    @Transactional(readOnly = true)
    public List<TransporterUpdateView> list(UUID shipmentId) {
        findShipment(shipmentId);
        return updates.findAllByShipment_IdOrderByRecordedAtDesc(shipmentId)
                .stream().map(this::view).toList();
    }

    private DispatchShipment findShipment(UUID shipmentId) {
        return shipments.findById(shipmentId)
                .orElseThrow(() -> new IllegalArgumentException("Dispatch shipment not found"));
    }

    private TransporterUpdateView view(DispatchTransporterUpdate update) {
        return new TransporterUpdateView(
                update.getId(),
                update.getUpdateType().name(),
                update.getReportedStatus(),
                update.getReportedLocation(),
                update.getReportedAt(),
                update.getTransporterReference(),
                update.getDiscrepancyQuantity(),
                update.getDiscrepancyNote(),
                update.getEvidenceReference(),
                update.getRecordedAt());
    }

    public record RecordTransporterUpdate(
            DispatchTransporterUpdate.UpdateType updateType,
            String reportedStatus,
            String reportedLocation,
            Instant reportedAt,
            BigDecimal discrepancyQuantity,
            String discrepancyNote,
            String evidenceReference) {}

    public record TransporterUpdateView(
            UUID id,
            String updateType,
            String reportedStatus,
            String reportedLocation,
            Instant reportedAt,
            String transporterReference,
            BigDecimal discrepancyQuantity,
            String discrepancyNote,
            String evidenceReference,
            Instant recordedAt) {}
}
