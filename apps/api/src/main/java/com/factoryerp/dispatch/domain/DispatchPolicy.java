package com.factoryerp.dispatch.domain;

import java.math.BigDecimal;
import java.time.Instant;
import java.util.Map;
import java.util.Objects;

/**
 * Database-independent rules for one physical Dispatch shipment.
 *
 * <p>Sales owns the dispatch request and customer delivery confirmation;
 * Warehouse owns allocations and stock movements; Quality owns inspection
 * decisions. This policy validates the evidence supplied by those modules
 * but does not create or mutate their records.</p>
 */
public final class DispatchPolicy {
    private DispatchPolicy() {
    }

    public enum DispatchStatus {
        ASSIGNED,
        READY_TO_LOAD,
        LOADING,
        DISPATCH_COMPLETED,
        CANCELLED
    }

    public enum DeliveryStatus {
        NOT_REPORTED,
        TRANSPORTER_UPDATE_RECORDED,
        TRANSPORTER_DELIVERY_REPORTED,
        TRANSPORTER_DISCREPANCY_REPORTED,
        CUSTOMER_DELIVERY_CONFIRMED
    }

    public enum InspectionResult {
        NOT_RECORDED,
        PASSED,
        FAILED
    }

    public enum InspectionSeverity {
        NONE,
        MINOR,
        CRITICAL
    }

    public enum TransporterUpdateType {
        STATUS_UPDATE,
        DELIVERY_REPORTED,
        DISCREPANCY_REPORTED,
        DELIVERY_FAILED,
        RETURN_REPORTED
    }

    /** A transporter-reported event; it never represents Sales customer confirmation. */
    public record TransporterUpdate(
            TransporterUpdateType type,
            String reportedStatus,
            BigDecimal discrepancyQuantity,
            String discrepancyNote) {
        public TransporterUpdate {
            Objects.requireNonNull(type, "transporter update type is required");
            if (discrepancyQuantity != null) {
                requireNonNegative(discrepancyQuantity, "discrepancy quantity");
            }
            if (type == TransporterUpdateType.STATUS_UPDATE) {
                requireText(reportedStatus, "reported status");
            }
            if (type == TransporterUpdateType.DISCREPANCY_REPORTED) {
                requireNonNegative(discrepancyQuantity, "discrepancy quantity");
                requireText(discrepancyNote, "discrepancy note");
            }
            if (type == TransporterUpdateType.DELIVERY_FAILED || type == TransporterUpdateType.RETURN_REPORTED) {
                requireText(discrepancyNote, "reason or return note");
            }
        }
    }

    public enum ApprovalAuthority {
        ADMIN,
        AUTHORISED_DELEGATE
    }

    /**
     * Evidence for an approval already authorised by the shared security layer.
     * The scope reference binds the approval to one shipment or one inspection.
     * This value object is not itself an authentication/authorisation check.
     */
    public record AuthorityApproval(
            ApprovalAuthority authority,
            String approverReference,
            String reason,
            String scopeReference) {
        public AuthorityApproval {
            Objects.requireNonNull(authority, "authority is required");
            requireText(approverReference, "approver reference");
            requireText(reason, "approval reason");
            requireText(scopeReference, "approval scope reference");
        }
    }

    /** Prior approval for the exact quantity to be dispatched on one shipment. */
    public record QuantityApproval(
            BigDecimal approvedQuantity,
            AuthorityApproval evidence) {
        public QuantityApproval {
            requirePositive(approvedQuantity, "approved quantity");
            Objects.requireNonNull(evidence, "approval evidence is required");
        }
    }

    /**
     * Quantities snapshotted for a single shipment. The order quantity is from
     * Sales and allocated quantity is from Warehouse; Dispatch owns neither.
     */
    public record QuantityPlan(
            String dispatchReference,
            BigDecimal orderQuantity,
            BigDecimal warehouseAllocatedQuantity,
            BigDecimal plannedShipmentQuantity,
            QuantityApproval approval) {
        public QuantityPlan {
            requireText(dispatchReference, "dispatch reference");
            requirePositive(orderQuantity, "order quantity");
            requirePositive(warehouseAllocatedQuantity, "Warehouse allocated quantity");
            requirePositive(plannedShipmentQuantity, "planned shipment quantity");
        }
    }

    /** Explicit Quality override evidence tied to the source Quality report. */
    public record InspectionOverride(AuthorityApproval evidence) {
        public InspectionOverride {
            Objects.requireNonNull(evidence, "inspection override evidence is required");
        }
    }

    /**
     * Read-only Quality decision snapshot. Dispatch must not create or edit the
     * underlying Quality report.
     */
    public record QualityGate(
            String qualityReportReference,
            InspectionResult result,
            InspectionSeverity severity,
            InspectionOverride override) {
        public QualityGate {
            Objects.requireNonNull(result, "inspection result is required");
            Objects.requireNonNull(severity, "inspection severity is required");

            if (result == InspectionResult.NOT_RECORDED) {
                if (qualityReportReference != null || severity != InspectionSeverity.NONE || override != null) {
                    throw new IllegalArgumentException("An unrecorded inspection cannot carry a report, severity or override");
                }
            } else {
                requireText(qualityReportReference, "Quality report reference");
                if (result == InspectionResult.PASSED && (severity != InspectionSeverity.NONE || override != null)) {
                    throw new IllegalArgumentException("A passed inspection cannot carry a failure severity or override");
                }
                if (result == InspectionResult.FAILED && severity == InspectionSeverity.NONE) {
                    throw new IllegalArgumentException("A failed inspection must have a recorded severity");
                }
                if (override != null) {
                    AuthorityApproval evidence = override.evidence();
                    if (!qualityReportReference.equals(evidence.scopeReference())) {
                        throw new IllegalArgumentException("Inspection override must be scoped to its Quality report");
                    }
                    if (severity == InspectionSeverity.CRITICAL && evidence.authority() != ApprovalAuthority.ADMIN) {
                        throw new IllegalArgumentException("Only Admin may override a critical inspection failure");
                    }
                }
            }
        }

        public boolean isClearedForLoading() {
            if (result == InspectionResult.PASSED) {
                return true;
            }
            if (result != InspectionResult.FAILED || override == null) {
                return false;
            }
            return severity == InspectionSeverity.MINOR
                    || (severity == InspectionSeverity.CRITICAL
                    && override.evidence().authority() == ApprovalAuthority.ADMIN);
        }
    }

    /**
     * A snapshot of the transporter, vehicle and driver master records used by
     * this shipment. The same vehicle reference may be reused on other shipment
     * records when one truck carries several separately traceable orders.
     */
    public record TransportAssignment(
            String transporterReference,
            Map<String, String> transporterSnapshot,
            String vehicleReference,
            Map<String, String> vehicleSnapshot,
            String driverReference,
            Map<String, String> driverSnapshot) {
        public TransportAssignment {
            requireText(transporterReference, "transporter reference");
            requireSnapshot(transporterSnapshot, "transporter");
            transporterSnapshot = Map.copyOf(transporterSnapshot);

            requireText(vehicleReference, "vehicle reference");
            requireSnapshot(vehicleSnapshot, "vehicle");
            vehicleSnapshot = Map.copyOf(vehicleSnapshot);

            requireText(driverReference, "driver reference");
            requireSnapshot(driverSnapshot, "driver");
            driverSnapshot = Map.copyOf(driverSnapshot);
        }
    }

    /** Evidence required before loading may begin. */
    public record LoadingReadiness(
            String dispatchReference,
            DispatchStatus status,
            String warehouseAllocationReference,
            QuantityPlan quantityPlan,
            TransportAssignment transportAssignment,
            QualityGate finalBoxInspection,
            QualityGate vehicleInspection,
            String deliveryChallanReference) {
        public LoadingReadiness {
            requireText(dispatchReference, "dispatch reference");
            Objects.requireNonNull(status, "dispatch status is required");
            Objects.requireNonNull(quantityPlan, "quantity plan is required");
            Objects.requireNonNull(finalBoxInspection, "final box inspection is required");
            Objects.requireNonNull(vehicleInspection, "vehicle inspection is required");
        }
    }

    /**
     * Validates the allocation, scoped quantity approval, transport snapshots,
     * shipment challan and both Quality-owned inspection decisions.
     */
    public static void assertCanStartLoading(LoadingReadiness readiness) {
        Objects.requireNonNull(readiness, "loading readiness is required");
        if (readiness.status() != DispatchStatus.READY_TO_LOAD) {
            throw new IllegalStateException("Shipment must be ready to load");
        }
        if (!readiness.dispatchReference().equals(readiness.quantityPlan().dispatchReference())) {
            throw new IllegalArgumentException("Quantity plan belongs to a different Dispatch record");
        }
        requireText(readiness.warehouseAllocationReference(), "Warehouse allocation reference");
        validateQuantityPlan(readiness.quantityPlan());

        if (readiness.transportAssignment() == null) {
            throw new IllegalStateException("Transporter, vehicle and driver assignment is required");
        }
        if (!readiness.finalBoxInspection().isClearedForLoading()) {
            throw new IllegalStateException("Final box Quality inspection is not cleared for loading");
        }
        if (!readiness.vehicleInspection().isClearedForLoading()) {
            throw new IllegalStateException("Vehicle Quality inspection is not cleared for loading");
        }
        requireText(readiness.deliveryChallanReference(), "Delivery Challan reference");
    }

    /**
     * Checks prior approvals for partial dispatches and post-allocation
     * quantity changes. The approval must cover this shipment and exact quantity.
     */
    public static void validateQuantityPlan(QuantityPlan plan) {
        Objects.requireNonNull(plan, "quantity plan is required");

        if (plan.plannedShipmentQuantity().compareTo(plan.orderQuantity()) > 0) {
            throw new IllegalStateException("Shipment quantity cannot exceed the Sales order quantity");
        }
        if (plan.plannedShipmentQuantity().compareTo(plan.warehouseAllocatedQuantity()) > 0) {
            throw new IllegalStateException("Shipment quantity cannot exceed Warehouse allocation");
        }

        boolean approvalRequired =
                plan.plannedShipmentQuantity().compareTo(plan.orderQuantity()) < 0
                || plan.plannedShipmentQuantity().compareTo(plan.warehouseAllocatedQuantity()) != 0;

        if (approvalRequired && plan.approval() == null) {
            throw new IllegalStateException("Partial dispatch or post-allocation quantity change requires prior approval");
        }
        if (plan.approval() != null) {
            if (plan.approval().approvedQuantity().compareTo(plan.plannedShipmentQuantity()) != 0) {
                throw new IllegalStateException("Approval does not match the planned shipment quantity");
            }
            if (!plan.dispatchReference().equals(plan.approval().evidence().scopeReference())) {
                throw new IllegalStateException("Quantity approval must be scoped to this Dispatch record");
            }
        }
    }

    /** Actual loaded quantity must reconcile exactly before factory-exit completion. */
    public static void assertCanCompleteDispatch(
            String dispatchReference,
            DispatchStatus status,
            QuantityPlan plan,
            BigDecimal actualLoadedQuantity,
            Instant factoryExitAt) {
        requireText(dispatchReference, "dispatch reference");
        if (status != DispatchStatus.LOADING) {
            throw new IllegalStateException("Only a shipment currently loading can be completed");
        }
        if (!dispatchReference.equals(plan.dispatchReference())) {
            throw new IllegalArgumentException("Quantity plan belongs to a different Dispatch record");
        }
        validateQuantityPlan(plan);
        requirePositive(actualLoadedQuantity, "actual loaded quantity");
        if (actualLoadedQuantity.compareTo(plan.warehouseAllocatedQuantity()) > 0) {
            throw new IllegalStateException("Actual loaded quantity cannot exceed Warehouse allocation");
        }
        if (actualLoadedQuantity.compareTo(plan.plannedShipmentQuantity()) != 0) {
            throw new IllegalStateException("Actual loaded quantity must reconcile to the approved shipment quantity");
        }
        Objects.requireNonNull(factoryExitAt, "factory-exit timestamp is required");
    }

    /**
     * Before loading, Sales cancellation and Warehouse reservation release are
     * required. Once loading has started, an in-progress cancellation requires
     * shipment-scoped Admin/delegate approval.
     */
    public static void assertCanCancel(
            String dispatchReference,
            DispatchStatus status,
            String salesCancellationReference,
            String warehouseReleaseTransactionReference,
            AuthorityApproval inProgressApproval) {
        requireText(dispatchReference, "dispatch reference");
        Objects.requireNonNull(status, "dispatch status is required");

        if (status == DispatchStatus.ASSIGNED || status == DispatchStatus.READY_TO_LOAD) {
            requireText(salesCancellationReference, "Sales cancellation reference");
            requireText(warehouseReleaseTransactionReference, "Warehouse reservation-release transaction reference");
            return;
        }
        if (status == DispatchStatus.LOADING) {
            if (inProgressApproval == null) {
                throw new IllegalStateException("In-progress cancellation requires Admin/delegate approval");
            }
            if (!dispatchReference.equals(inProgressApproval.scopeReference())) {
                throw new IllegalStateException("Cancellation approval must be scoped to this Dispatch record");
            }
            return;
        }
        throw new IllegalStateException("A completed or already-cancelled shipment cannot be cancelled");
    }

    /** Transporter updates are Dispatch-owned and only begin after factory exit. */
    public static void assertCanRecordTransporterUpdate(DispatchStatus status) {
        if (status != DispatchStatus.DISPATCH_COMPLETED) {
            throw new IllegalStateException("Transporter updates can be recorded only after Dispatch completion");
        }
    }

    /**
     * Dispatch can record transporter updates/discrepancies, but customer delivery
     * confirmation is Sales-owned and must arrive through a separate integration.
     */
    public static void assertDispatchCanRecordDeliveryStatus(
            DispatchStatus status,
            DeliveryStatus nextStatus) {
        Objects.requireNonNull(nextStatus, "delivery status is required");
        assertCanRecordTransporterUpdate(status);
        if (nextStatus == DeliveryStatus.CUSTOMER_DELIVERY_CONFIRMED
                || nextStatus == DeliveryStatus.NOT_REPORTED) {
            throw new IllegalArgumentException("Dispatch cannot write Sales-owned customer delivery confirmation or reset delivery status");
        }
    }

    private static void requireNonNegative(BigDecimal value, String label) {
        if (value == null) {
            throw new IllegalArgumentException(label + " is required");
        }
        if (value.compareTo(BigDecimal.ZERO) < 0) {
            throw new IllegalArgumentException(label + " cannot be negative");
        }
    }

    private static void requirePositive(BigDecimal value, String label) {
        Objects.requireNonNull(value, label + " is required");
        if (value.compareTo(BigDecimal.ZERO) <= 0) {
            throw new IllegalArgumentException(label + " must be greater than zero");
        }
    }

    private static void requireText(String value, String label) {
        if (value == null || value.isBlank()) {
            throw new IllegalArgumentException(label + " is required");
        }
    }

    private static void requireSnapshot(Map<String, String> snapshot, String label) {
        Objects.requireNonNull(snapshot, label + " snapshot is required");
        if (snapshot.isEmpty() || snapshot.entrySet().stream().noneMatch(entry ->
                entry.getKey() != null && !entry.getKey().isBlank()
                        && entry.getValue() != null && !entry.getValue().isBlank())) {
            throw new IllegalArgumentException(label + " snapshot must retain at least one actual detail");
        }
        if (snapshot.entrySet().stream().anyMatch(entry -> entry.getKey() == null || entry.getKey().isBlank() || entry.getValue() == null)) {
            throw new IllegalArgumentException(label + " snapshot cannot contain blank keys or null values");
        }
    }
}
