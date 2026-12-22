package com.factoryerp.dispatch.domain;

import com.factoryerp.dispatch.domain.DispatchPolicy.ApprovalAuthority;
import com.factoryerp.dispatch.domain.DispatchPolicy.AuthorityApproval;
import com.factoryerp.dispatch.domain.DispatchPolicy.DeliveryStatus;
import com.factoryerp.dispatch.domain.DispatchPolicy.DispatchStatus;
import com.factoryerp.dispatch.domain.DispatchPolicy.InspectionOverride;
import com.factoryerp.dispatch.domain.DispatchPolicy.InspectionResult;
import com.factoryerp.dispatch.domain.DispatchPolicy.InspectionSeverity;
import com.factoryerp.dispatch.domain.DispatchPolicy.LoadingReadiness;
import com.factoryerp.dispatch.domain.DispatchPolicy.QualityGate;
import com.factoryerp.dispatch.domain.DispatchPolicy.QuantityApproval;
import com.factoryerp.dispatch.domain.DispatchPolicy.QuantityPlan;
import com.factoryerp.dispatch.domain.DispatchPolicy.TransportAssignment;
import com.factoryerp.dispatch.domain.DispatchPolicy.TransporterUpdate;
import com.factoryerp.dispatch.domain.DispatchPolicy.TransporterUpdateType;
import org.junit.jupiter.api.Test;

import java.math.BigDecimal;
import java.time.Instant;
import java.util.Map;

import static org.junit.jupiter.api.Assertions.assertDoesNotThrow;
import static org.junit.jupiter.api.Assertions.assertThrows;

class DispatchPolicyTest {
    private static final String DISPATCH = "dispatch-100";
    private static final String ORDER = "sales-order-200";
    private static final String ALLOCATION = "warehouse-allocation-300";

    @Test
    void fullyAllocatedShipmentWithBothQualityApprovalsCanStartLoading() {
        LoadingReadiness readiness = readiness(
                DispatchStatus.READY_TO_LOAD,
                quantityPlan("100", "100", "100", null),
                passed("quality-box-report"),
                passed("quality-vehicle-report"),
                "challan-100");

        assertDoesNotThrow(() -> DispatchPolicy.assertCanStartLoading(readiness));
    }

    @Test
    void partialDispatchRequiresPriorShipmentScopedApproval() {
        QuantityPlan withoutApproval = quantityPlan("100", "40", "40", null);
        assertThrows(IllegalStateException.class, () -> DispatchPolicy.validateQuantityPlan(withoutApproval));

        QuantityPlan approved = quantityPlan("100", "40", "40",
                quantityApproval("40", DISPATCH, ApprovalAuthority.ADMIN));
        assertDoesNotThrow(() -> DispatchPolicy.validateQuantityPlan(approved));
    }

    @Test
    void postAllocationQuantityChangeRequiresMatchingApproval() {
        QuantityPlan withoutApproval = quantityPlan("100", "60", "50", null);
        assertThrows(IllegalStateException.class, () -> DispatchPolicy.validateQuantityPlan(withoutApproval));

        QuantityPlan wrongAmount = quantityPlan("100", "60", "50",
                quantityApproval("55", DISPATCH, ApprovalAuthority.ADMIN));
        assertThrows(IllegalStateException.class, () -> DispatchPolicy.validateQuantityPlan(wrongAmount));

        QuantityPlan wrongShipmentScope = quantityPlan("100", "60", "50",
                quantityApproval("50", "another-dispatch", ApprovalAuthority.ADMIN));
        assertThrows(IllegalStateException.class, () -> DispatchPolicy.validateQuantityPlan(wrongShipmentScope));
    }

    @Test
    void shipmentCannotExceedSalesOrderOrWarehouseAllocation() {
        QuantityPlan overOrder = quantityPlan("100", "120", "110",
                quantityApproval("110", DISPATCH, ApprovalAuthority.ADMIN));
        assertThrows(IllegalStateException.class, () -> DispatchPolicy.validateQuantityPlan(overOrder));

        QuantityPlan overAllocation = quantityPlan("100", "40", "45",
                quantityApproval("45", DISPATCH, ApprovalAuthority.ADMIN));
        assertThrows(IllegalStateException.class, () -> DispatchPolicy.validateQuantityPlan(overAllocation));
    }

    @Test
    void loadingRequiresAllocationTransportSnapshotsChallanAndBothQualityGates() {
        LoadingReadiness noAllocation = new LoadingReadiness(
                DISPATCH, DispatchStatus.READY_TO_LOAD, " ", quantityPlan("100", "100", "100", null),
                transport(), passed("box-report"), passed("vehicle-report"), "challan-1");
        assertThrows(IllegalArgumentException.class, () -> DispatchPolicy.assertCanStartLoading(noAllocation));

        LoadingReadiness missingVehicleInspection = readiness(
                DispatchStatus.READY_TO_LOAD, quantityPlan("100", "100", "100", null),
                passed("box-report"), notRecorded(), "challan-1");
        assertThrows(IllegalStateException.class, () -> DispatchPolicy.assertCanStartLoading(missingVehicleInspection));

        LoadingReadiness missingChallan = readiness(
                DispatchStatus.READY_TO_LOAD, quantityPlan("100", "100", "100", null),
                passed("box-report"), passed("vehicle-report"), " ");
        assertThrows(IllegalArgumentException.class, () -> DispatchPolicy.assertCanStartLoading(missingChallan));
    }

    @Test
    void unresolvedCriticalQualityFailureBlocksLoading() {
        LoadingReadiness readiness = readiness(
                DispatchStatus.READY_TO_LOAD, quantityPlan("100", "100", "100", null),
                failed("box-report", InspectionSeverity.CRITICAL, null),
                passed("vehicle-report"), "challan-1");
        assertThrows(IllegalStateException.class, () -> DispatchPolicy.assertCanStartLoading(readiness));
    }

    @Test
    void authorisedDelegateMayOverrideMinorButNotCriticalInspectionFailure() {
        InspectionOverride minorOverride = new InspectionOverride(
                authority(ApprovalAuthority.AUTHORISED_DELEGATE, "box-report"));
        QualityGate minorFailure = failed("box-report", InspectionSeverity.MINOR, minorOverride);
        assertDoesNotThrow(() -> DispatchPolicy.assertCanStartLoading(readiness(
                DispatchStatus.READY_TO_LOAD, quantityPlan("100", "100", "100", null),
                minorFailure, passed("vehicle-report"), "challan-1")));

        InspectionOverride criticalDelegateOverride = new InspectionOverride(
                authority(ApprovalAuthority.AUTHORISED_DELEGATE, "critical-report"));
        assertThrows(IllegalArgumentException.class,
                () -> failed("critical-report", InspectionSeverity.CRITICAL, criticalDelegateOverride));
    }

    @Test
    void adminMayExplicitlyOverrideCriticalInspectionFailure() {
        InspectionOverride adminOverride = new InspectionOverride(
                authority(ApprovalAuthority.ADMIN, "box-report"));
        QualityGate criticalFailure = failed("box-report", InspectionSeverity.CRITICAL, adminOverride);
        assertDoesNotThrow(() -> DispatchPolicy.assertCanStartLoading(readiness(
                DispatchStatus.READY_TO_LOAD, quantityPlan("100", "100", "100", null),
                criticalFailure, passed("vehicle-report"), "challan-1")));
    }

    @Test
    void invalidTransportSnapshotsAreRejected() {
        assertThrows(IllegalArgumentException.class, () -> new TransportAssignment(
                "transporter-1", Map.of("name", "ABC Logistics"),
                "vehicle-1", Map.of(),
                "driver-1", Map.of("name", "Driver")));
    }

    @Test
    void actualLoadedQuantityMustReconcileExactlyBeforeDispatchCompletion() {
        QuantityPlan plan = quantityPlan("100", "100", "100", null);
        assertDoesNotThrow(() -> DispatchPolicy.assertCanCompleteDispatch(
                DISPATCH, DispatchStatus.LOADING, plan, quantity("100"), Instant.parse("2026-12-21T08:00:00Z")));

        assertThrows(IllegalStateException.class, () -> DispatchPolicy.assertCanCompleteDispatch(
                DISPATCH, DispatchStatus.LOADING, plan, quantity("98"), Instant.parse("2026-12-21T08:00:00Z")));
        assertThrows(IllegalStateException.class, () -> DispatchPolicy.assertCanCompleteDispatch(
                DISPATCH, DispatchStatus.LOADING, plan, quantity("101"), Instant.parse("2026-12-21T08:00:00Z")));
    }

    @Test
    void loadingAndFactoryExitAreDistinctFromDeliveryConfirmation() {
        assertDoesNotThrow(() -> DispatchPolicy.assertCanRecordTransporterUpdate(DispatchStatus.DISPATCH_COMPLETED));
        assertThrows(IllegalStateException.class,
                () -> DispatchPolicy.assertCanRecordTransporterUpdate(DispatchStatus.LOADING));
        assertThrows(IllegalArgumentException.class,
                () -> DispatchPolicy.assertDispatchCanRecordDeliveryStatus(
                        DispatchStatus.DISPATCH_COMPLETED, DeliveryStatus.CUSTOMER_DELIVERY_CONFIRMED));
        assertDoesNotThrow(() -> DispatchPolicy.assertDispatchCanRecordDeliveryStatus(
                DispatchStatus.DISPATCH_COMPLETED, DeliveryStatus.TRANSPORTER_DELIVERY_REPORTED));
    }

    @Test
    void preLoadingCancellationRequiresSalesCancellationAndWarehouseReleaseReferences() {
        assertDoesNotThrow(() -> DispatchPolicy.assertCanCancel(
                DISPATCH, DispatchStatus.READY_TO_LOAD, "sales-cancel-1", "warehouse-release-1", null));
        assertThrows(IllegalArgumentException.class, () -> DispatchPolicy.assertCanCancel(
                DISPATCH, DispatchStatus.READY_TO_LOAD, "sales-cancel-1", " ", null));
    }

    @Test
    void inProgressCancellationRequiresShipmentScopedAdminOrDelegateApproval() {
        assertThrows(IllegalStateException.class, () -> DispatchPolicy.assertCanCancel(
                DISPATCH, DispatchStatus.LOADING, null, null, null));

        assertThrows(IllegalStateException.class, () -> DispatchPolicy.assertCanCancel(
                DISPATCH, DispatchStatus.LOADING, null, null,
                authority(ApprovalAuthority.ADMIN, "another-dispatch")));

        assertDoesNotThrow(() -> DispatchPolicy.assertCanCancel(
                DISPATCH, DispatchStatus.LOADING, null, null,
                authority(ApprovalAuthority.AUTHORISED_DELEGATE, DISPATCH)));
    }

    @Test
    void completedOrCancelledShipmentCannotBeCancelledAgain() {
        assertThrows(IllegalStateException.class, () -> DispatchPolicy.assertCanCancel(
                DISPATCH, DispatchStatus.DISPATCH_COMPLETED, null, null, null));
        assertThrows(IllegalStateException.class, () -> DispatchPolicy.assertCanCancel(
                DISPATCH, DispatchStatus.CANCELLED, null, null, null));
    }

    @Test
    void quantityPlanMustBelongToTheDispatchBeingLoaded() {
        QuantityPlan otherShipmentPlan = new QuantityPlan(
                "dispatch-other", quantity("100"), quantity("100"), quantity("100"), null);
        LoadingReadiness readiness = new LoadingReadiness(
                DISPATCH, DispatchStatus.READY_TO_LOAD, ALLOCATION, otherShipmentPlan,
                transport(), passed("box-report"), passed("vehicle-report"), "challan-1");

        assertThrows(IllegalArgumentException.class,
                () -> DispatchPolicy.assertCanStartLoading(readiness));
    }

    @Test
    void oneVehicleMayBeReusedAcrossSeparateShipmentRecords() {
        TransportAssignment firstShipment = transport();
        TransportAssignment secondShipment = new TransportAssignment(
                "transporter-1", Map.of("name", "ABC Logistics"),
                "vehicle-1", Map.of("registration", "UP 00 AB 1234"),
                "driver-2", Map.of("name", "Driver Two"));

        assertDoesNotThrow(() -> DispatchPolicy.assertCanStartLoading(readiness(
                DispatchStatus.READY_TO_LOAD, quantityPlan("100", "100", "100", null),
                passed("box-report-1"), passed("vehicle-report-1"), "challan-1")));

        LoadingReadiness secondReadiness = new LoadingReadiness(
                "dispatch-101", DispatchStatus.READY_TO_LOAD,
                "warehouse-allocation-301",
                new QuantityPlan("dispatch-101", quantity("80"), quantity("80"), quantity("80"), null),
                secondShipment, passed("box-report-2"), passed("vehicle-report-2"), "challan-2");

        assertDoesNotThrow(() -> DispatchPolicy.assertCanStartLoading(secondReadiness));
        org.junit.jupiter.api.Assertions.assertEquals(firstShipment.vehicleReference(), secondShipment.vehicleReference());
    }

    @Test
    void loadingCannotStartWithoutTransportAssignment() {
        LoadingReadiness readiness = new LoadingReadiness(
                DISPATCH, DispatchStatus.READY_TO_LOAD, ALLOCATION,
                quantityPlan("100", "100", "100", null), null,
                passed("box-report"), passed("vehicle-report"), "challan-1");

        assertThrows(IllegalStateException.class,
                () -> DispatchPolicy.assertCanStartLoading(readiness));
    }

    @Test
    void loadingCannotStartWhenDispatchIsNotInReadyState() {
        LoadingReadiness readiness = readiness(
                DispatchStatus.ASSIGNED, quantityPlan("100", "100", "100", null),
                passed("box-report"), passed("vehicle-report"), "challan-1");

        assertThrows(IllegalStateException.class,
                () -> DispatchPolicy.assertCanStartLoading(readiness));
    }

    @Test
    void transporterStatusUpdateRequiresReportedStatus() {
        assertDoesNotThrow(() -> new TransporterUpdate(
                TransporterUpdateType.STATUS_UPDATE, "IN_TRANSIT", null, null));
        assertThrows(IllegalArgumentException.class, () -> new TransporterUpdate(
                TransporterUpdateType.STATUS_UPDATE, " ", null, null));
    }

    @Test
    void transporterDiscrepancyRequiresNonNegativeQuantityAndReason() {
        assertDoesNotThrow(() -> new TransporterUpdate(
                TransporterUpdateType.DISCREPANCY_REPORTED, null, quantity("2"), "Two cartons damaged"));
        assertThrows(IllegalArgumentException.class, () -> new TransporterUpdate(
                TransporterUpdateType.DISCREPANCY_REPORTED, null, null, "Two cartons damaged"));
        assertThrows(IllegalArgumentException.class, () -> new TransporterUpdate(
                TransporterUpdateType.DISCREPANCY_REPORTED, null, quantity("-1"), "Wrong quantity"));
        assertThrows(IllegalArgumentException.class, () -> new TransporterUpdate(
                TransporterUpdateType.DISCREPANCY_REPORTED, null, quantity("2"), " "));
    }

    @Test
    void negativeOptionalDiscrepancyQuantityIsRejectedForEveryUpdateType() {
        assertThrows(IllegalArgumentException.class, () -> new TransporterUpdate(
                TransporterUpdateType.STATUS_UPDATE, "IN_TRANSIT", quantity("-0.1"), null));
    }

    @Test
    void failedDeliveryAndReturnRequireAnExplanatoryNote() {
        assertThrows(IllegalArgumentException.class, () -> new TransporterUpdate(
                TransporterUpdateType.DELIVERY_FAILED, null, null, " "));
        assertThrows(IllegalArgumentException.class, () -> new TransporterUpdate(
                TransporterUpdateType.RETURN_REPORTED, null, null, null));
        assertDoesNotThrow(() -> new TransporterUpdate(
                TransporterUpdateType.DELIVERY_FAILED, null, null, "Customer unavailable"));
    }

    private static LoadingReadiness readiness(
            DispatchStatus status,
            QuantityPlan plan,
            QualityGate box,
            QualityGate vehicle,
            String challan) {
        return new LoadingReadiness(
                DISPATCH, status, ALLOCATION, plan, transport(), box, vehicle, challan);
    }

    private static QuantityPlan quantityPlan(
            String order,
            String allocated,
            String planned,
            QuantityApproval approval) {
        return new QuantityPlan(DISPATCH, quantity(order), quantity(allocated), quantity(planned), approval);
    }

    private static QuantityApproval quantityApproval(
            String approved,
            String scope,
            ApprovalAuthority authority) {
        return new QuantityApproval(quantity(approved), authority(authority, scope));
    }

    private static AuthorityApproval authority(ApprovalAuthority authority, String scope) {
        return new AuthorityApproval(authority, "approver-1", "Approved for this shipment", scope);
    }

    private static TransportAssignment transport() {
        return new TransportAssignment(
                "transporter-1", Map.of("name", "ABC Logistics"),
                "vehicle-1", Map.of("registration", "UP 00 AB 1234"),
                "driver-1", Map.of("name", "Driver One"));
    }

    private static QualityGate passed(String report) {
        return new QualityGate(report, InspectionResult.PASSED, InspectionSeverity.NONE, null);
    }

    private static QualityGate notRecorded() {
        return new QualityGate(null, InspectionResult.NOT_RECORDED, InspectionSeverity.NONE, null);
    }

    private static QualityGate failed(
            String report,
            InspectionSeverity severity,
            InspectionOverride override) {
        return new QualityGate(report, InspectionResult.FAILED, severity, override);
    }

    private static BigDecimal quantity(String value) {
        return new BigDecimal(value);
    }
}
