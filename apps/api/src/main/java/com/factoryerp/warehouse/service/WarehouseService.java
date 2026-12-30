package com.factoryerp.warehouse.service;

import com.factoryerp.audit.AuditService;
import com.factoryerp.common.NotFoundException;
import com.factoryerp.common.ConflictException;
import com.factoryerp.masterdata.domain.Item;
import com.factoryerp.masterdata.domain.ItemType;
import com.factoryerp.masterdata.domain.StorageLocation;
import com.factoryerp.masterdata.domain.UnitOfMeasure;
import com.factoryerp.masterdata.repository.ItemRepository;
import com.factoryerp.masterdata.repository.StorageLocationRepository;
import com.factoryerp.masterdata.repository.UnitOfMeasureRepository;
import com.factoryerp.integration.purchase.PurchaseGoodsReceiptLineLookup;
import com.factoryerp.integration.production.ProductionJobCardLookup;
import com.factoryerp.integration.warehouse.WarehouseDispatchAllocationPort;
import com.factoryerp.masterdata.domain.ItemUnitConversion;
import com.factoryerp.masterdata.repository.ItemUnitConversionRepository;
import com.factoryerp.security.UserAccount;
import com.factoryerp.security.UserAccountRepository;
import com.factoryerp.warehouse.domain.WarehouseInward;
import com.factoryerp.warehouse.domain.WarehouseStockMovement;
import com.factoryerp.warehouse.domain.WarehouseStockReel;
import com.factoryerp.warehouse.domain.WarehouseStocktake;
import com.factoryerp.warehouse.domain.WarehouseStocktakeLine;
import com.factoryerp.warehouse.repository.WarehouseInwardRepository;
import com.factoryerp.warehouse.repository.WarehouseStockMovementRepository;
import com.factoryerp.warehouse.repository.WarehouseStockReservationRepository;
import com.factoryerp.warehouse.repository.WarehouseStockReelRepository;
import com.factoryerp.warehouse.repository.WarehouseStocktakeRepository;
import com.factoryerp.warehouse.repository.WarehouseStocktakeLineRepository;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import java.math.BigDecimal;
import java.util.Comparator;
import java.util.List;
import java.util.Set;
import java.util.Map;
import java.util.UUID;

@Service
public class WarehouseService {
    private final WarehouseInwardRepository inwards;
    private final ItemRepository items;
    private final UnitOfMeasureRepository units;
    private final ItemUnitConversionRepository itemConversions;
    private final PurchaseGoodsReceiptLineLookup purchaseReceiptLines;
    private final ProductionJobCardLookup productionJobs;
    private final StorageLocationRepository locations;
    private final UserAccountRepository accounts;
    private final AuditService audit;
    private final WarehouseStockMovementRepository movements;
    private final WarehouseStockReservationRepository reservations;
    private final WarehouseDispatchAllocationPort dispatchAllocations;
    private final WarehouseStockReelRepository reels;
    private final WarehouseStocktakeRepository stocktakes;
    private final WarehouseStocktakeLineRepository stocktakeLines;

    public WarehouseService(WarehouseInwardRepository inwards, ItemRepository items,
                            UnitOfMeasureRepository units, ItemUnitConversionRepository itemConversions,
                            StorageLocationRepository locations,
                            PurchaseGoodsReceiptLineLookup purchaseReceiptLines,
                            ProductionJobCardLookup productionJobs,
                            UserAccountRepository accounts, AuditService audit,
                            WarehouseStockMovementRepository movements,
                            WarehouseStockReservationRepository reservations,
                            WarehouseDispatchAllocationPort dispatchAllocations,
                            WarehouseStockReelRepository reels,
                            WarehouseStocktakeRepository stocktakes,
                            WarehouseStocktakeLineRepository stocktakeLines) {
        this.inwards = inwards;
        this.items = items;
        this.units = units;
        this.itemConversions = itemConversions;
        this.locations = locations;
        this.purchaseReceiptLines = purchaseReceiptLines;
        this.productionJobs = productionJobs;
        this.accounts = accounts;
        this.audit = audit;
        this.movements = movements;
        this.reservations = reservations;
        this.dispatchAllocations = dispatchAllocations;
        this.reels = reels;
        this.stocktakes = stocktakes;
        this.stocktakeLines = stocktakeLines;
    }

    @Transactional(readOnly = true)
    public List<InwardView> listInwards() {
        return inwards.findAllByOrderByRecordedAtDesc().stream().map(InwardView::from).toList();
    }

    /**
     * Read-only cross-department queue for Quality inspectors. Warehouse remains
     * the owner of the inward record and its stock status.
     */
    @Transactional(readOnly = true)
    public List<InwardView> listPendingQualityInwards() {
        return inwards.findAllByStatusOrderByRecordedAtDesc("AWAITING_QUALITY")
                .stream().map(InwardView::from).toList();
    }

    @Transactional
    public InwardView recordInward(InwardRequest request, UUID actorId) {
        Item item = items.findById(request.itemId())
                .filter(Item::isActive).orElseThrow(() -> new NotFoundException("Active item was not found."));
        UnitOfMeasure sourceUnit = units.findById(request.sourceUnitId())
                .filter(UnitOfMeasure::isActive).orElseThrow(() -> new NotFoundException("Active source unit was not found."));
        UnitOfMeasure checkedUnit = units.findById(request.checkedUnitId())
                .filter(UnitOfMeasure::isActive).orElseThrow(() -> new NotFoundException("Active checked unit was not found."));
        StorageLocation location = locations.findById(request.locationId())
                .filter(StorageLocation::isActive).orElseThrow(() -> new NotFoundException("Active storage location was not found."));
        PurchaseGoodsReceiptLineLookup.GoodsReceiptLineReference receiptLine =
                purchaseReceiptLines.findLine(request.goodsReceiptLineId())
                        .orElseThrow(() -> new NotFoundException("Purchase goods-receipt line was not found."));
        if (!receiptLine.goodsReceiptId().equals(request.goodsReceiptId())) {
            throw new ConflictException("The goods-receipt line does not belong to the supplied goods receipt.");
        }
        if (receiptLine.itemId() == null || !receiptLine.itemId().equals(item.getId())) {
            throw new ConflictException("The Warehouse item must match the item on the Purchase goods-receipt line.");
        }
        if (!receiptLine.unitId().equals(sourceUnit.getId())) {
            throw new ConflictException("The source unit must match the unit on the Purchase goods-receipt line.");
        }
        if (receiptLine.receivedQuantity().compareTo(request.sourceQuantity()) != 0) {
            throw new ConflictException("The source quantity must match the received quantity recorded by Purchase.");
        }
        if (inwards.existsByGoodsReceiptLineId(request.goodsReceiptLineId())) {
            throw new ConflictException("This Purchase goods-receipt line already has a Warehouse inward record.");
        }

        UserAccount actor = accounts.findById(actorId)
                .orElseThrow(() -> new NotFoundException("Acting account was not found."));

        WarehouseInward inward = inwards.save(new WarehouseInward(
                request.goodsReceiptId(), request.goodsReceiptLineId(), item,
                request.sourceQuantity(), sourceUnit, request.checkedQuantity(), checkedUnit,
                location, clean(request.discrepancyNote()), actor));

        audit.record(actorId, "WAREHOUSE_INWARD_RECORDED", "WAREHOUSE_INWARD", inward.getId(),
                inward.getDiscrepancyNote(), null,
                Map.of("goodsReceiptId", request.goodsReceiptId().toString(),
                        "goodsReceiptLineId", request.goodsReceiptLineId().toString(),
                        "itemId", item.getId().toString(),
                        "sourceQuantity", request.sourceQuantity().toPlainString(),
                        "checkedQuantity", request.checkedQuantity().toPlainString(),
                        "locationId", location.getId().toString(),
                        "status", inward.getStatus()));

        return InwardView.from(inward);
    }


    @Transactional
    public List<ReelView> registerInwardReels(UUID inwardId, List<ReelInput> inputs, UUID actorId) {
        WarehouseInward inward = inwards.findByIdForUpdate(inwardId)
                .orElseThrow(() -> new NotFoundException("Warehouse inward was not found."));
        if (!"AWAITING_QUALITY".equals(inward.getStatus())) throw new ConflictException("Reels can only be registered before Quality disposition.");
        if (inputs == null || inputs.isEmpty() || inputs.size() > 200) throw new IllegalArgumentException("Register between one and 200 reels.");
        if (!reels.findAllByInward_IdOrderByCreatedAtAsc(inwardId).isEmpty()) throw new ConflictException("Reels have already been registered for this inward.");
        Item item = inward.getItem();
        ItemUnitConversion conversion = itemConversions.findAllByItem_IdOrderByUnit_CodeAsc(item.getId()).stream()
                .filter(c -> c.getUnit().getId().equals(inward.getCheckedUnit().getId())).findFirst()
                .orElseThrow(() -> new ConflictException("No approved item conversion exists for the inward checked unit."));
        BigDecimal enteredTotal = BigDecimal.ZERO;
        BigDecimal baseTotal = BigDecimal.ZERO;
        java.util.Set<String> labels = new java.util.HashSet<>();
        List<WarehouseStockReel> saved = new java.util.ArrayList<>();
        for (ReelInput input : inputs) {
            String label = clean(input.reelLabel());
            if (label == null || label.length() > 120) throw new IllegalArgumentException("Every reel requires a label of at most 120 characters.");
            if (input.quantity() == null || input.quantity().signum() <= 0) throw new IllegalArgumentException("Every reel quantity must be positive.");
            if (!labels.add(label.toLowerCase(java.util.Locale.ROOT))) throw new ConflictException("Reel labels must be unique within an inward.");
            enteredTotal = enteredTotal.add(input.quantity());
            BigDecimal baseQuantity = input.quantity().multiply(conversion.getFactorToBase()).setScale(6, java.math.RoundingMode.HALF_UP);
            if (baseQuantity.signum() <= 0) throw new IllegalArgumentException("A reel quantity rounds to zero in the item's base unit.");
            baseTotal = baseTotal.add(baseQuantity);
            saved.add(reels.save(new WarehouseStockReel(inward, item, label, baseQuantity)));
        }
        if (enteredTotal.compareTo(inward.getCheckedQuantity()) != 0) throw new ConflictException("The sum of reel quantities must exactly match the checked inward quantity.");
        BigDecimal expectedBaseTotal = inward.getCheckedQuantity().multiply(conversion.getFactorToBase())
                .setScale(6, java.math.RoundingMode.HALF_UP);
        if (baseTotal.compareTo(expectedBaseTotal) != 0) throw new ConflictException("The registered reel weights do not reconcile to the checked quantity in the item's base unit.");
        audit.record(actorId, "WAREHOUSE_INWARD_REELS_REGISTERED", "WAREHOUSE_INWARD", inwardId, null, null,
                Map.of("reelCount", saved.size(), "checkedQuantity", inward.getCheckedQuantity().toPlainString(),
                        "checkedUnit", inward.getCheckedUnit().getCode()));
        return saved.stream().map(this::reelView).toList();
    }

    @Transactional(readOnly = true)
    public List<ReelView> listInwardReels(UUID inwardId) {
        inwards.findById(inwardId).orElseThrow(() -> new NotFoundException("Warehouse inward was not found."));
        return reels.findAllByInward_IdOrderByCreatedAtAsc(inwardId).stream().map(this::reelView).toList();
    }

    @Transactional(readOnly = true)
    public ReelBalanceView getReelBalance(UUID reelId, UUID locationId) {
        WarehouseStockReel reel = reels.findById(reelId).orElseThrow(() -> new NotFoundException("Warehouse reel was not found."));
        StorageLocation location = locations.findById(locationId).filter(StorageLocation::isActive)
                .orElseThrow(() -> new NotFoundException("Active storage location was not found."));
        BigDecimal onHand = movements.calculateReelOnHand(reel.getItem().getId(), location.getId(), reel.getId());
        if (onHand == null) onHand = BigDecimal.ZERO;
        BigDecimal reserved = reservations.calculateReserved(reel.getItem().getId(), location.getId(), reel.getId());
        if (reserved == null) reserved = BigDecimal.ZERO;
        return new ReelBalanceView(reel.getId(), reel.getReelLabel(), reel.getItem().getId(), reel.getItem().getCode(),
                reel.getItem().getBaseUnit().getCode(), location.getId(), location.getCode(), onHand, reserved, onHand.subtract(reserved));
    }

    @Transactional
    public MovementView issueMaterialToJobCard(MaterialIssueRequest request, UUID actorId) {
        var job = productionJobs.findJobCardForUpdate(request.jobCardId()).orElseThrow(() -> new NotFoundException("Production Job Card was not found."));
        if ("COMPLETED".equals(job.status()) || "CANCELLED".equals(job.status()) || job.cancellationHoldId() != null) throw new ConflictException("Materials cannot be issued to a completed, cancelled or cancellation-held Job Card.");
        if (job.salesOrderReviewRequired()) throw new ConflictException("Warehouse material issue is blocked until Production reviews the latest Sales Order amendment.");
        if (request.quantity() == null || request.quantity().signum() <= 0) throw new IllegalArgumentException("Issue quantity must be positive.");
        String key = clean(request.idempotencyKey());
        if (key == null || key.length() > 160) throw new IllegalArgumentException("An idempotency key of at most 160 characters is required.");
        String reason = clean(request.reason());
        if (reason == null) throw new IllegalArgumentException("An issue reason is required.");
        WarehouseStockReel reelSnapshot = reels.findById(request.reelId()).orElseThrow(() -> new NotFoundException("Warehouse reel was not found."));
        Item item = items.findByIdForUpdate(reelSnapshot.getItem().getId()).filter(Item::isActive)
                .orElseThrow(() -> new NotFoundException("Active item for the reel was not found."));
        if (item.getItemType() != ItemType.RAW_MATERIAL) {
            throw new ConflictException("Only items classified as Raw Material can be issued to Production.");
        }
        var requirement = productionJobs.findMaterialRequirement(job.id(), item.getId())
                .orElseThrow(() -> new ConflictException("This Raw Material is not part of the Job Card's approved Box Specification BOM."));
        if (!item.getBaseUnit().getCode().equalsIgnoreCase(requirement.unitCode())) {
            throw new ConflictException("The BOM unit no longer matches the Raw Material Master Data base unit.");
        }
        BigDecimal netAlreadyIssued = movements.findAllBySourceSystemAndSourceRecordIdOrderByOccurredAtDesc(
                        "PRODUCTION_JOB_CARD", job.id()).stream()
                .filter(movement -> movement.getItem().getId().equals(item.getId()))
                .map(movement -> "ISSUE".equals(movement.getMovementType()) ? movement.getQuantity()
                        : "REVERSAL".equals(movement.getMovementType()) ? movement.getQuantity().negate() : BigDecimal.ZERO)
                .reduce(BigDecimal.ZERO, BigDecimal::add);
        BigDecimal remainingRequirement = requirement.plannedQuantity().subtract(netAlreadyIssued);
        if (request.quantity().compareTo(remainingRequirement) > 0) {
            throw new ConflictException("Material issue exceeds the remaining BOM requirement of "
                    + remainingRequirement.max(BigDecimal.ZERO).toPlainString() + " " + requirement.unitCode() + ".");
        }
        WarehouseStockReel reel = reels.findByIdForUpdate(request.reelId())
                .filter(value -> value.getItem().getId().equals(item.getId()))
                .orElseThrow(() -> new NotFoundException("Warehouse reel was not found."));
        if (!"ACCEPTED".equals(reel.getInward().getStatus())) throw new ConflictException("Only Quality-accepted reels can be issued to Production.");
        StorageLocation location = locations.findById(request.locationId()).filter(StorageLocation::isActive)
                .orElseThrow(() -> new NotFoundException("Active storage location was not found."));
        var existing = movements.findByIdempotencyKey(key);
        if (existing.isPresent()) {
            WarehouseStockMovement previous = existing.get();
            boolean same = "ISSUE".equals(previous.getMovementType()) && "PRODUCTION_JOB_CARD".equals(previous.getSourceSystem())
                    && job.id().equals(previous.getSourceRecordId())
                    && reel.getId().equals(previous.getReel() == null ? null : previous.getReel().getId())
                    && item.getId().equals(previous.getItem().getId())
                    && location.getId().equals(previous.getSourceLocation() == null ? null : previous.getSourceLocation().getId())
                    && request.quantity().compareTo(previous.getQuantity()) == 0
                    && reason.equals(previous.getReason());
            if (!same) throw new ConflictException("The idempotency key was already used for a different stock movement.");
            return movementView(previous);
        }
        BigDecimal onHand = movements.calculateReelOnHand(item.getId(), location.getId(), reel.getId());
        if (onHand == null) onHand = BigDecimal.ZERO;
        BigDecimal reserved = reservations.calculateReserved(item.getId(), location.getId(), reel.getId());
        if (reserved == null) reserved = BigDecimal.ZERO;
        BigDecimal available = onHand.subtract(reserved);
        if (request.quantity().compareTo(available) > 0) throw new ConflictException("Issue quantity exceeds the available balance of this reel.");

        WarehouseStockReel firstFifoReel = reels.findAllByItem_IdAndInward_StatusOrderByCreatedAtAsc(item.getId(), "ACCEPTED")
                .stream().filter(candidate -> {
                    BigDecimal candidateOnHand = movements.calculateReelOnHand(item.getId(), location.getId(), candidate.getId());
                    BigDecimal candidateReserved = reservations.calculateReserved(item.getId(), location.getId(), candidate.getId());
                    BigDecimal candidateAvailable = (candidateOnHand == null ? BigDecimal.ZERO : candidateOnHand)
                            .subtract(candidateReserved == null ? BigDecimal.ZERO : candidateReserved);
                    return candidateAvailable.signum() > 0;
                }).findFirst().orElse(null);
        String fifoOverrideReason = clean(request.fifoOverrideReason());
        if (firstFifoReel != null && !firstFifoReel.getId().equals(reel.getId()) && fifoOverrideReason == null) {
            throw new ConflictException("FIFO requires issuing the oldest available reel. Provide a recorded override reason to issue a different reel.");
        }
        UserAccount actor = accounts.findById(actorId).orElseThrow(() -> new NotFoundException("Acting account was not found."));
        WarehouseStockMovement movement = movements.save(new WarehouseStockMovement(item, reel, "ISSUE", request.quantity(),
                location, null, "PRODUCTION_JOB_CARD", job.id(), key, null, null, reason, actor));
        audit.record(actorId, "WAREHOUSE_MATERIAL_ISSUED_TO_PRODUCTION", "PRODUCTION_JOB_CARD", job.id(), reason, null,
                Map.of("jobCardNumber", job.jobCardNumber(), "itemId", item.getId().toString(), "reelId", reel.getId().toString(),
                        "reelLabel", reel.getReelLabel() == null ? "" : reel.getReelLabel(), "quantity", request.quantity().toPlainString(),
                        "unit", item.getBaseUnit().getCode(), "locationId", location.getId().toString(), "movementId", movement.getId().toString(),
                        "fifoMode", firstFifoReel == null || firstFifoReel.getId().equals(reel.getId()) ? "FIFO" : "OVERRIDE",
                        "fifoOverrideReason", fifoOverrideReason == null ? "" : fifoOverrideReason));
        return movementView(movement);
    }




    @Transactional(readOnly = true)
    public List<ReelBalanceView> listAvailableMaintenanceSparePartReels() {
        Set<UUID> sparePartItemIds = items.findAllByItemTypeAndActiveTrue(ItemType.SPARE_PART).stream()
                .map(Item::getId).collect(java.util.stream.Collectors.toSet());
        return locations.findAllByOrderByCodeAsc().stream()
                .filter(StorageLocation::isActive)
                .flatMap(location -> listAvailableReels(location.getId()).stream())
                .filter(reel -> sparePartItemIds.contains(reel.itemId()))
                .toList();
    }

    @Transactional(readOnly = true)
    public List<MovementView> listMaintenanceSparePartMovements(UUID breakdownId) {
        if (breakdownId == null) throw new IllegalArgumentException("Maintenance breakdown is required.");
        return movements.findAllBySourceSystemAndSourceRecordIdOrderByOccurredAtDesc(
                        "MAINTENANCE_BREAKDOWN", breakdownId)
                .stream().map(this::movementView).toList();
    }

    @Transactional
    public MovementView issueSparePartToMaintenance(MaintenanceSparePartIssueRequest request, UUID actorId) {
        if (request == null || request.breakdownId() == null)
            throw new IllegalArgumentException("Maintenance breakdown is required.");
        if (request.quantity() == null || request.quantity().signum() <= 0)
            throw new IllegalArgumentException("Spare-part issue quantity must be positive.");
        String key = clean(request.idempotencyKey());
        if (key == null || key.length() > 160)
            throw new IllegalArgumentException("An idempotency key of at most 160 characters is required.");
        String reason = clean(request.reason());
        if (reason == null) throw new IllegalArgumentException("A spare-part issue reason is required.");

        WarehouseStockReel reelSnapshot = reels.findById(request.reelId())
                .orElseThrow(() -> new NotFoundException("Warehouse reel was not found."));
        Item item = items.findByIdForUpdate(reelSnapshot.getItem().getId()).filter(Item::isActive)
                .orElseThrow(() -> new NotFoundException("Active item for the reel was not found."));
        if (item.getItemType() != ItemType.SPARE_PART) {
            throw new ConflictException("Only items classified as Spare Part can be issued to Maintenance.");
        }
        WarehouseStockReel reel = reels.findByIdForUpdate(request.reelId())
                .filter(value -> value.getItem().getId().equals(item.getId()))
                .orElseThrow(() -> new NotFoundException("Warehouse reel was not found."));
        if (!"ACCEPTED".equals(reel.getInward().getStatus()))
            throw new ConflictException("Only Quality-accepted reels can be issued as Maintenance spare parts.");
        StorageLocation location = locations.findById(request.locationId()).filter(StorageLocation::isActive)
                .orElseThrow(() -> new NotFoundException("Active storage location was not found."));

        var existing = movements.findByIdempotencyKey(key);
        if (existing.isPresent()) {
            WarehouseStockMovement previous = existing.get();
            boolean same = "ISSUE".equals(previous.getMovementType())
                    && "MAINTENANCE_BREAKDOWN".equals(previous.getSourceSystem())
                    && request.breakdownId().equals(previous.getSourceRecordId())
                    && reel.getId().equals(previous.getReel() == null ? null : previous.getReel().getId())
                    && item.getId().equals(previous.getItem().getId())
                    && location.getId().equals(previous.getSourceLocation() == null ? null : previous.getSourceLocation().getId())
                    && request.quantity().compareTo(previous.getQuantity()) == 0
                    && reason.equals(previous.getReason());
            if (!same) throw new ConflictException("The idempotency key was already used for a different stock movement.");
            return movementView(previous);
        }

        BigDecimal onHand = movements.calculateReelOnHand(item.getId(), location.getId(), reel.getId());
        if (onHand == null) onHand = BigDecimal.ZERO;
        BigDecimal reserved = reservations.calculateReserved(item.getId(), location.getId(), reel.getId());
        if (reserved == null) reserved = BigDecimal.ZERO;
        BigDecimal available = onHand.subtract(reserved);
        if (request.quantity().compareTo(available) > 0)
            throw new ConflictException("Spare-part issue quantity exceeds the available reel balance.");

        WarehouseStockReel firstFifoReel = reels.findAllByItem_IdAndInward_StatusOrderByCreatedAtAsc(item.getId(), "ACCEPTED")
                .stream().filter(candidate -> {
                    BigDecimal candidateOnHand = movements.calculateReelOnHand(item.getId(), location.getId(), candidate.getId());
                    BigDecimal candidateReserved = reservations.calculateReserved(item.getId(), location.getId(), candidate.getId());
                    BigDecimal candidateAvailable = (candidateOnHand == null ? BigDecimal.ZERO : candidateOnHand)
                            .subtract(candidateReserved == null ? BigDecimal.ZERO : candidateReserved);
                    return candidateAvailable.signum() > 0;
                }).findFirst().orElse(null);
        String fifoOverrideReason = clean(request.fifoOverrideReason());
        if (firstFifoReel != null && !firstFifoReel.getId().equals(reel.getId()) && fifoOverrideReason == null)
            throw new ConflictException("FIFO requires issuing the oldest available reel. Provide a recorded override reason to issue a different reel.");

        UserAccount actor = accounts.findById(actorId)
                .orElseThrow(() -> new NotFoundException("Acting account was not found."));
        WarehouseStockMovement movement = movements.save(new WarehouseStockMovement(item, reel, "ISSUE",
                request.quantity(), location, null, "MAINTENANCE_BREAKDOWN", request.breakdownId(),
                key, null, null, reason, actor));
        audit.record(actorId, "WAREHOUSE_SPARE_PART_ISSUED_TO_MAINTENANCE", "MAINTENANCE_BREAKDOWN",
                request.breakdownId(), reason, null,
                Map.of("itemId", item.getId().toString(), "itemCode", item.getCode(),
                        "reelId", reel.getId().toString(), "reelLabel", reel.getReelLabel() == null ? "" : reel.getReelLabel(),
                        "quantity", request.quantity().toPlainString(), "unit", item.getBaseUnit().getCode(),
                        "locationId", location.getId().toString(), "movementId", movement.getId().toString(),
                        "fifoMode", firstFifoReel == null || firstFifoReel.getId().equals(reel.getId()) ? "FIFO" : "OVERRIDE",
                        "fifoOverrideReason", fifoOverrideReason == null ? "" : fifoOverrideReason));
        return movementView(movement);
    }

    @Transactional
    public MovementView reverseMaintenanceSparePartIssue(UUID breakdownId, UUID movementId, String reason, UUID actorId) {
        WarehouseStockMovement original = movements.findById(movementId)
                .orElseThrow(() -> new NotFoundException("Maintenance spare-part movement was not found."));
        if (!"ISSUE".equals(original.getMovementType())
                || !"MAINTENANCE_BREAKDOWN".equals(original.getSourceSystem())
                || !breakdownId.equals(original.getSourceRecordId())
                || original.getReel() == null || original.getSourceLocation() == null) {
            throw new ConflictException("Only an original spare-part issue for this Maintenance breakdown can be reversed.");
        }
        String note = clean(reason);
        if (note == null) throw new IllegalArgumentException("A reversal reason is required.");
        var existing = movements.findByReversalOf_Id(original.getId());
        if (existing.isPresent()) return movementView(existing.get());
        items.findByIdForUpdate(original.getItem().getId())
                .orElseThrow(() -> new NotFoundException("Warehouse item was not found."));
        WarehouseStockReel reel = reels.findByIdForUpdate(original.getReel().getId())
                .orElseThrow(() -> new NotFoundException("Warehouse reel was not found."));
        UserAccount actor = accounts.findById(actorId)
                .orElseThrow(() -> new NotFoundException("Acting account was not found."));
        String key = "warehouse-maintenance-spare-part-reversal:" + original.getId();
        var byKey = movements.findByIdempotencyKey(key);
        if (byKey.isPresent()) return movementView(byKey.get());
        WarehouseStockMovement reversal = movements.save(new WarehouseStockMovement(original.getItem(), reel,
                "REVERSAL", original.getQuantity(), null, original.getSourceLocation(),
                "MAINTENANCE_BREAKDOWN", breakdownId, key, null, original, note, actor));
        audit.record(actorId, "WAREHOUSE_MAINTENANCE_SPARE_PART_ISSUE_REVERSED",
                "MAINTENANCE_BREAKDOWN", breakdownId, note,
                Map.of("originalMovementId", original.getId().toString()),
                Map.of("reversalMovementId", reversal.getId().toString(),
                        "quantity", original.getQuantity().toPlainString()));
        return movementView(reversal);
    }

    @Transactional(readOnly = true)
    public List<WarehouseDispatchAllocationPort.EligibleDispatchShipment> listEligibleDispatchShipments() {
        return dispatchAllocations.listEligibleDispatchShipments();
    }

    @Transactional(readOnly = true)
    public WarehouseDispatchAllocationPort.AllocationSnapshot getDispatchAllocation(UUID dispatchId) {
        return dispatchAllocations.getCurrentAllocation(dispatchId);
    }

    @Transactional(readOnly = true)
    public List<WarehouseDispatchAllocationPort.AllocatedBox> listDispatchAllocationBoxes(UUID dispatchId) {
        return dispatchAllocations.listCurrentAllocatedBoxes(dispatchId);
    }

    @Transactional
    public WarehouseDispatchAllocationPort.AllocationSnapshot allocateFinishedBoxesForDispatch(
            UUID dispatchId, UUID batchId, UUID itemId, UUID locationId, UUID actorId) {
        return dispatchAllocations.allocate(dispatchId, batchId, itemId, locationId, actorId);
    }

    @Transactional(readOnly = true)
    public List<IssueableJobCardView> listIssueableJobCards() {
        return productionJobs.findIssueableJobCards().stream()
                .map(job -> new IssueableJobCardView(job.id(), job.jobCardNumber(), job.status()))
                .toList();
    }

    @Transactional(readOnly = true)
    public List<ReelBalanceView> listAvailableReels(UUID locationId) {
        StorageLocation location = locations.findById(locationId).filter(StorageLocation::isActive)
                .orElseThrow(() -> new NotFoundException("Active storage location was not found."));
        return reels.findAllByInward_StatusOrderByCreatedAtAsc("ACCEPTED").stream()
                .filter(reel -> reel.getItem().isActive())
                .map(reel -> {
                    BigDecimal onHand = movements.calculateReelOnHand(reel.getItem().getId(), location.getId(), reel.getId());
                    BigDecimal reserved = reservations.calculateReserved(reel.getItem().getId(), location.getId(), reel.getId());
                    BigDecimal actual = onHand == null ? BigDecimal.ZERO : onHand;
                    BigDecimal held = reserved == null ? BigDecimal.ZERO : reserved;
                    return new ReelBalanceView(reel.getId(), reel.getReelLabel(), reel.getItem().getId(),
                            reel.getItem().getCode(), reel.getItem().getBaseUnit().getCode(),
                            location.getId(), location.getCode(), actual, held, actual.subtract(held));
                })
                .filter(reel -> reel.available().signum() > 0)
                .toList();
    }

    @Transactional
    public MovementView returnUnusedMaterialFromProduction(UUID issueMovementId, UUID consumptionId,
            BigDecimal quantity, String reason, UUID actorId) {
        if (quantity == null || quantity.signum() <= 0) throw new IllegalArgumentException("Unused material return quantity must be positive.");
        String note = clean(reason);
        if (note == null) throw new IllegalArgumentException("A return reason is required.");
        String key = "production-material-return:" + consumptionId;
        var existing = movements.findByIdempotencyKey(key);
        if (existing.isPresent()) {
            WarehouseStockMovement prior = existing.get();
            if (!"INWARD".equals(prior.getMovementType()) || !"PRODUCTION_MATERIAL_CONSUMPTION".equals(prior.getSourceSystem())
                    || !consumptionId.equals(prior.getSourceRecordId()) || prior.getQuantity().compareTo(quantity) != 0
                    || !note.equals(prior.getReason()))
                throw new ConflictException("The material-consumption return idempotency key was used for different details.");
            return movementView(prior);
        }
        WarehouseStockMovement issue = movements.findById(issueMovementId)
                .orElseThrow(() -> new NotFoundException("Original Warehouse material issue was not found."));
        if (!"ISSUE".equals(issue.getMovementType()) || !"PRODUCTION_JOB_CARD".equals(issue.getSourceSystem())
                || issue.getReel() == null || issue.getSourceLocation() == null
                || movements.findByReversalOf_Id(issueMovementId).isPresent())
            throw new ConflictException("Unused material can only be returned against an active original Production reel issue.");
        if (quantity.compareTo(issue.getQuantity()) > 0) throw new ConflictException("Return quantity exceeds the original issued quantity.");
        Item item = items.findByIdForUpdate(issue.getItem().getId()).orElseThrow(() -> new NotFoundException("Warehouse item was not found."));
        WarehouseStockReel reel = reels.findByIdForUpdate(issue.getReel().getId()).orElseThrow(() -> new NotFoundException("Warehouse reel was not found."));
        UserAccount actor = accounts.findById(actorId).orElseThrow(() -> new NotFoundException("Acting account was not found."));
        WarehouseStockMovement returned = movements.save(new WarehouseStockMovement(item, reel, "INWARD", quantity,
                null, issue.getSourceLocation(), "PRODUCTION_MATERIAL_CONSUMPTION", consumptionId,
                key, null, null, note, actor));
        audit.record(actorId, "WAREHOUSE_UNUSED_PRODUCTION_MATERIAL_RETURNED", "PRODUCTION_JOB_CARD",
                issue.getSourceRecordId(), note, Map.of("issuedMovementId", issueMovementId.toString()),
                Map.of("consumptionId", consumptionId.toString(), "returnMovementId", returned.getId().toString(),
                        "itemId", item.getId().toString(), "reelId", reel.getId().toString(),
                        "quantity", quantity.toPlainString(), "unit", item.getBaseUnit().getCode(),
                        "locationId", issue.getSourceLocation().getId().toString()));
        return movementView(returned);
    }

    @Transactional(readOnly = true)
    public List<MovementView> listMaterialIssues(UUID jobCardId) {
        productionJobs.findJobCard(jobCardId).orElseThrow(() -> new NotFoundException("Production Job Card was not found."));
        return movements.findAllBySourceSystemAndSourceRecordIdOrderByOccurredAtDesc("PRODUCTION_JOB_CARD", jobCardId)
                .stream().map(this::movementView).toList();
    }

    @Transactional
    public MovementView reverseMaterialIssue(UUID movementId, String reason, UUID actorId) {
        WarehouseStockMovement original = movements.findById(movementId).orElseThrow(() -> new NotFoundException("Warehouse material issue was not found."));
        if (!"ISSUE".equals(original.getMovementType()) || !"PRODUCTION_JOB_CARD".equals(original.getSourceSystem())
                || original.getReel() == null || original.getSourceLocation() == null) {
            throw new ConflictException("Only an original reel issue to a Production Job Card can be reversed.");
        }
        var job = productionJobs.findJobCardForUpdate(original.getSourceRecordId())
                .orElseThrow(() -> new NotFoundException("Production Job Card was not found."));
        if (job.cancellationHoldId() != null || "CANCELLED".equals(job.status()) || "COMPLETED".equals(job.status())) {
            throw new ConflictException("Material issues cannot be reversed while the Job Card is cancellation-held, cancelled or completed.");
        }
        if (job.materialReady()) {
            throw new ConflictException("Material issue reversal is blocked after Production has confirmed material readiness. Use the controlled correction workflow.");
        }
        if (job.salesOrderReviewRequired()) {
            throw new ConflictException("Material issue reversal is blocked while Production reviews a Sales Order amendment.");
        }
        String note = clean(reason);
        if (note == null) throw new IllegalArgumentException("A reversal reason is required.");
        var existing = movements.findByReversalOf_Id(original.getId());
        if (existing.isPresent()) return movementView(existing.get());
        items.findByIdForUpdate(original.getItem().getId()).orElseThrow(() -> new NotFoundException("Warehouse item was not found."));
        WarehouseStockReel reel = reels.findByIdForUpdate(original.getReel().getId()).orElseThrow(() -> new NotFoundException("Warehouse reel was not found."));
        UserAccount actor = accounts.findById(actorId).orElseThrow(() -> new NotFoundException("Acting account was not found."));
        String key = "warehouse-material-issue-reversal:" + original.getId();
        var byKey = movements.findByIdempotencyKey(key);
        if (byKey.isPresent()) return movementView(byKey.get());
        WarehouseStockMovement reversal = movements.save(new WarehouseStockMovement(original.getItem(), reel, "REVERSAL",
                original.getQuantity(), null, original.getSourceLocation(), "PRODUCTION_JOB_CARD", original.getSourceRecordId(),
                key, null, original, note, actor));
        audit.record(actorId, "WAREHOUSE_MATERIAL_ISSUE_REVERSED", "WAREHOUSE_STOCK_MOVEMENT", original.getId(), note,
                Map.of("quantityIssued", original.getQuantity().toPlainString()),
                Map.of("reversalMovementId", reversal.getId().toString(), "jobCardId", original.getSourceRecordId().toString()));
        return movementView(reversal);
    }

    private ReelView reelView(WarehouseStockReel reel) {
        return new ReelView(reel.getId(), reel.getInward().getId(), reel.getItem().getId(), reel.getItem().getCode(),
                reel.getReelLabel(), reel.getInitialQuantity(), reel.getItem().getBaseUnit().getCode());
    }

    private MovementView movementView(WarehouseStockMovement movement) {
        return new MovementView(movement.getId(), movement.getItem().getId(), movement.getItem().getCode(), movement.getMovementType(),
                movement.getQuantity(), movement.getReel() == null ? null : movement.getReel().getId(),
                movement.getSourceLocation() == null ? null : movement.getSourceLocation().getId(),
                movement.getDestinationLocation() == null ? null : movement.getDestinationLocation().getId(),
                movement.getSourceSystem(), movement.getSourceRecordId(), movement.getReversalOf() == null ? null : movement.getReversalOf().getId(), movement.getReason(), movement.getOccurredAt());
    }

    @Transactional(readOnly = true)
    public StockBalanceView getBalance(UUID itemId, UUID locationId) {
        Item item = items.findById(itemId).filter(Item::isActive)
                .orElseThrow(() -> new NotFoundException("Active item was not found."));
        StorageLocation location = locations.findById(locationId).filter(StorageLocation::isActive)
                .orElseThrow(() -> new NotFoundException("Active storage location was not found."));
        BigDecimal onHand = movements.calculateLocationOnHand(item.getId(), location.getId());
        if (onHand == null) onHand = BigDecimal.ZERO;
        BigDecimal reserved = reservations.calculateReserved(item.getId(), location.getId(), null);
        if (reserved == null) reserved = BigDecimal.ZERO;
        return new StockBalanceView(item.getId(), item.getCode(), item.getName(),
                item.getBaseUnit().getCode(), location.getId(), location.getCode(),
                onHand, reserved, onHand.subtract(reserved));
    }

    @Transactional
    public TransferView transferStock(TransferRequest request, UUID actorId) {
        Item item = items.findByIdForUpdate(request.itemId()).filter(Item::isActive)
                .orElseThrow(() -> new NotFoundException("Active item was not found."));
        StorageLocation source = locations.findById(request.sourceLocationId()).filter(StorageLocation::isActive)
                .orElseThrow(() -> new NotFoundException("Active source location was not found."));
        StorageLocation destination = locations.findById(request.destinationLocationId()).filter(StorageLocation::isActive)
                .orElseThrow(() -> new NotFoundException("Active destination location was not found."));
        if (source.getId().equals(destination.getId()))
            throw new IllegalArgumentException("Source and destination locations must be different.");
        UserAccount actor = accounts.findById(actorId)
                .orElseThrow(() -> new NotFoundException("Acting account was not found."));
        WarehouseStockReel reel = null;
        BigDecimal onHand;
        if (request.reelId() != null) {
            reel = reels.findByIdForUpdate(request.reelId())
                    .filter(value -> value.getItem().getId().equals(item.getId()))
                    .orElseThrow(() -> new NotFoundException("Reel for this item was not found."));
            onHand = movements.calculateReelOnHand(item.getId(), source.getId(), reel.getId());
        } else {
            onHand = movements.calculateLocationOnHand(item.getId(), source.getId());
        }
        if (onHand == null) onHand = BigDecimal.ZERO;
        BigDecimal reserved = reservations.calculateReserved(item.getId(), source.getId(), reel == null ? null : reel.getId());
        if (reserved == null) reserved = BigDecimal.ZERO;
        BigDecimal available = onHand.subtract(reserved);
        if (request.quantity().compareTo(available) > 0)
            throw new ConflictException("Transfer quantity exceeds available stock at the source location.");

        UUID transferGroup = UUID.randomUUID();
        String baseKey = request.idempotencyKey().trim();
        WarehouseStockMovement outgoing = movements.save(new WarehouseStockMovement(item, reel,
                "TRANSFER_OUT", request.quantity(), source, null, "WAREHOUSE_TRANSFER",
                transferGroup, baseKey + ":OUT", transferGroup, null, clean(request.reason()), actor));
        WarehouseStockMovement incoming = movements.save(new WarehouseStockMovement(item, reel,
                "TRANSFER_IN", request.quantity(), null, destination, "WAREHOUSE_TRANSFER",
                transferGroup, baseKey + ":IN", transferGroup, null, clean(request.reason()), actor));
        audit.record(actorId, "WAREHOUSE_STOCK_TRANSFERRED", "WAREHOUSE_TRANSFER", transferGroup,
                clean(request.reason()), null,
                Map.of("itemId", item.getId().toString(), "quantity", request.quantity().toPlainString(),
                        "sourceLocationId", source.getId().toString(),
                        "destinationLocationId", destination.getId().toString(),
                        "outMovementId", outgoing.getId().toString(),
                        "inMovementId", incoming.getId().toString()));
        return new TransferView(transferGroup, outgoing.getId(), incoming.getId(), item.getId(),
                item.getBaseUnit().getCode(), request.quantity(), source.getId(), destination.getId());
    }

    @Transactional(readOnly = true)
    public List<MovementView> listMovements(UUID itemId) {
        items.findById(itemId).orElseThrow(() -> new NotFoundException("Item was not found."));
        return movements.findAllByItem_IdOrderByOccurredAtDesc(itemId).stream()
                .map(movement -> new MovementView(movement.getId(), movement.getItem().getId(),
                        movement.getItem().getCode(), movement.getMovementType(), movement.getQuantity(),
                        movement.getReel() == null ? null : movement.getReel().getId(),
                        movement.getSourceLocation() == null ? null : movement.getSourceLocation().getId(),
                        movement.getDestinationLocation() == null ? null : movement.getDestinationLocation().getId(),
                        movement.getSourceSystem(), movement.getSourceRecordId(),
                        movement.getReason(), movement.getOccurredAt())).toList();
    }

    @Transactional
    public StocktakeView createStocktake(UUID actorId) {
        UserAccount actor = accounts.findById(actorId)
                .orElseThrow(() -> new NotFoundException("Acting account was not found."));
        String reference = "ST-" + UUID.randomUUID().toString().substring(0, 8).toUpperCase();
        WarehouseStocktake stocktake = stocktakes.save(new WarehouseStocktake(reference, actor));
        audit.record(actorId, "WAREHOUSE_STOCKTAKE_CREATED", "WAREHOUSE_STOCKTAKE",
                stocktake.getId(), null, null, Map.of("reference", reference, "status", "DRAFT"));
        return stocktakeView(stocktake);
    }

    @Transactional(readOnly = true)
    public List<StocktakeView> listStocktakes() {
        return stocktakes.findAllByOrderByCountedAtDesc().stream().map(this::stocktakeView).toList();
    }

    @Transactional(readOnly = true)
    public StocktakeView getStocktake(UUID stocktakeId) {
        WarehouseStocktake stocktake = stocktakes.findById(stocktakeId)
                .orElseThrow(() -> new NotFoundException("Stocktake was not found."));
        return stocktakeView(stocktake);
    }

    @Transactional
    public StocktakeView addStocktakeLine(UUID stocktakeId, StocktakeLineRequest request, UUID actorId) {
        WarehouseStocktake stocktake = stocktakes.findByIdForUpdate(stocktakeId)
                .orElseThrow(() -> new NotFoundException("Stocktake was not found."));
        if (!"DRAFT".equals(stocktake.getStatus())) throw new ConflictException("Only draft stocktakes can be counted.");

        Item item = items.findByIdForUpdate(request.itemId()).filter(Item::isActive)
                .orElseThrow(() -> new NotFoundException("Active item was not found."));
        StorageLocation location = locations.findById(request.locationId()).filter(StorageLocation::isActive)
                .orElseThrow(() -> new NotFoundException("Active storage location was not found."));
        WarehouseStockReel reel = null;
        BigDecimal bookQuantity;
        if (request.reelId() != null) {
            reel = reels.findByIdForUpdate(request.reelId())
                    .filter(value -> value.getItem().getId().equals(item.getId()))
                    .orElseThrow(() -> new NotFoundException("Reel for this item was not found."));
            bookQuantity = movements.calculateReelOnHand(item.getId(), location.getId(), reel.getId());
        } else {
            bookQuantity = movements.calculateLocationOnHand(item.getId(), location.getId());
        }
        if (bookQuantity == null) bookQuantity = BigDecimal.ZERO;
        UUID requestedReelId = reel == null ? null : reel.getId();
        boolean overlappingCount = stocktakeLines.findAllByStocktake_IdOrderByIdAsc(stocktakeId).stream()
                .filter(line -> line.getItem().getId().equals(item.getId())
                        && line.getLocation().getId().equals(location.getId()))
                .anyMatch(line -> requestedReelId == null || line.getReel() == null
                        || line.getReel().getId().equals(requestedReelId));
        if (overlappingCount)
            throw new ConflictException("This item/location is already counted at the same or overlapping reel scope.");
        stocktakeLines.save(new WarehouseStocktakeLine(stocktake, item, location, reel,
                bookQuantity, request.physicalQuantity()));
        audit.record(actorId, "WAREHOUSE_STOCKTAKE_LINE_RECORDED", "WAREHOUSE_STOCKTAKE",
                stocktake.getId(), null, null,
                Map.of("itemId", item.getId().toString(), "locationId", location.getId().toString(),
                        "bookQuantity", bookQuantity.toPlainString(),
                        "physicalQuantity", request.physicalQuantity().toPlainString()));
        return stocktakeView(stocktake);
    }

    @Transactional
    public StocktakeView submitStocktake(UUID stocktakeId, UUID actorId) {
        WarehouseStocktake stocktake = stocktakes.findByIdForUpdate(stocktakeId)
                .orElseThrow(() -> new NotFoundException("Stocktake was not found."));
        if (!stocktakeLines.existsByStocktake_Id(stocktakeId))
            throw new ConflictException("A stocktake must contain at least one count line.");
        stocktake.submit();
        audit.record(actorId, "WAREHOUSE_STOCKTAKE_SUBMITTED", "WAREHOUSE_STOCKTAKE",
                stocktake.getId(), null, Map.of("status", "DRAFT"), Map.of("status", "SUBMITTED"));
        return stocktakeView(stocktake);
    }

    @Transactional
    public StocktakeView approveStocktake(UUID stocktakeId, String reviewNote, UUID actorId) {
        WarehouseStocktake stocktake = stocktakes.findByIdForUpdate(stocktakeId)
                .orElseThrow(() -> new NotFoundException("Stocktake was not found."));
        if (!"SUBMITTED".equals(stocktake.getStatus()))
            throw new ConflictException("Only submitted stocktakes can be approved.");
        String note = clean(reviewNote);
        if (note == null) throw new IllegalArgumentException("An approval reason is required.");
        UserAccount actor = accounts.findById(actorId)
                .orElseThrow(() -> new NotFoundException("Acting account was not found."));

        List<WarehouseStocktakeLine> lines = stocktakeLines.findAllByStocktake_IdOrderByIdAsc(stocktakeId);
        lines.sort(Comparator.comparing((WarehouseStocktakeLine line) -> line.getItem().getId())
                .thenComparing(line -> line.getLocation().getId())
                .thenComparing(line -> line.getReel() == null ? new UUID(0L, 0L) : line.getReel().getId()));
        for (WarehouseStocktakeLine line : lines) {
            Item item = items.findByIdForUpdate(line.getItem().getId())
                    .orElseThrow(() -> new NotFoundException("Stocktake item was not found."));
            BigDecimal current = line.getReel() == null
                    ? movements.calculateLocationOnHand(item.getId(), line.getLocation().getId())
                    : movements.calculateReelOnHand(item.getId(), line.getLocation().getId(), line.getReel().getId());
            if (current == null) current = BigDecimal.ZERO;
            if (current.compareTo(line.getBookQuantity()) != 0)
                throw new ConflictException("Stock changed after the count snapshot; recount this line before approval.");

            BigDecimal variance = line.getPhysicalQuantity().subtract(line.getBookQuantity());
            if (variance.signum() != 0) {
                movements.save(new WarehouseStockMovement(item, line.getReel(), "ADJUSTMENT",
                        variance.abs(), variance.signum() < 0 ? line.getLocation() : null,
                        variance.signum() > 0 ? line.getLocation() : null,
                        "WAREHOUSE_STOCKTAKE", line.getId(),
                        "stocktake:" + stocktakeId + ":" + line.getId(), null, null, note, actor));
            }
        }
        stocktake.approve(actor, note);
        audit.record(actorId, "WAREHOUSE_STOCKTAKE_APPROVED", "WAREHOUSE_STOCKTAKE",
                stocktake.getId(), note, Map.of("status", "SUBMITTED"), Map.of("status", "APPROVED"));
        return stocktakeView(stocktake);
    }

    @Transactional
    public StocktakeView rejectStocktake(UUID stocktakeId, String reviewNote, UUID actorId) {
        WarehouseStocktake stocktake = stocktakes.findByIdForUpdate(stocktakeId)
                .orElseThrow(() -> new NotFoundException("Stocktake was not found."));
        if (!"SUBMITTED".equals(stocktake.getStatus()))
            throw new ConflictException("Only submitted stocktakes can be rejected.");
        String note = clean(reviewNote);
        if (note == null) throw new IllegalArgumentException("A rejection reason is required.");
        UserAccount actor = accounts.findById(actorId)
                .orElseThrow(() -> new NotFoundException("Acting account was not found."));
        stocktake.reject(actor, note);
        audit.record(actorId, "WAREHOUSE_STOCKTAKE_REJECTED", "WAREHOUSE_STOCKTAKE",
                stocktake.getId(), note, Map.of("status", "SUBMITTED"), Map.of("status", "REJECTED"));
        return stocktakeView(stocktake);
    }

    private StocktakeView stocktakeView(WarehouseStocktake stocktake) {
        List<StocktakeLineView> lines = stocktakeLines.findAllByStocktake_IdOrderByIdAsc(stocktake.getId())
                .stream().map(line -> new StocktakeLineView(line.getId(), line.getItem().getId(),
                        line.getItem().getCode(), line.getItem().getBaseUnit().getCode(),
                        line.getLocation().getId(), line.getLocation().getCode(),
                        line.getReel() == null ? null : line.getReel().getId(),
                        line.getBookQuantity(), line.getPhysicalQuantity(),
                        line.getPhysicalQuantity().subtract(line.getBookQuantity()))).toList();
        return new StocktakeView(stocktake.getId(), stocktake.getReference(), stocktake.getStatus(),
                stocktake.getCountedAt(), stocktake.getSubmittedAt(), stocktake.getReviewedAt(),
                stocktake.getReviewNote(), lines);
    }

    private static String clean(String value) {
        if (value == null || value.isBlank()) return null;
        return value.trim();
    }

    public record ReelInput(String reelLabel, BigDecimal quantity) {}
    public record ReelView(UUID id, UUID inwardId, UUID itemId, String itemCode, String reelLabel, BigDecimal initialQuantity, String baseUnitCode) {}
    public record ReelBalanceView(UUID reelId, String reelLabel, UUID itemId, String itemCode, String baseUnitCode, UUID locationId, String locationCode, BigDecimal onHand, BigDecimal reserved, BigDecimal available) {}
    public record MaterialIssueRequest(UUID jobCardId, UUID reelId, UUID locationId, BigDecimal quantity, String idempotencyKey, String reason, String fifoOverrideReason) {}
    public record MaintenanceSparePartIssueRequest(UUID breakdownId, UUID reelId, UUID locationId, BigDecimal quantity, String idempotencyKey, String reason, String fifoOverrideReason) {}
    public record IssueableJobCardView(UUID id, String jobCardNumber, String status) {}

    public record TransferRequest(UUID itemId, UUID sourceLocationId, UUID destinationLocationId,
                                  UUID reelId, BigDecimal quantity, String idempotencyKey, String reason) {}
    public record TransferView(UUID transferGroupId, UUID outgoingMovementId, UUID incomingMovementId,
                               UUID itemId, String baseUnitCode, BigDecimal quantity, UUID sourceLocationId,
                               UUID destinationLocationId) {}

    public record MovementView(UUID id, UUID itemId, String itemCode, String movementType,
                               BigDecimal quantity, UUID reelId, UUID sourceLocationId,
                               UUID destinationLocationId, String sourceSystem,
                               UUID sourceRecordId, UUID reversalOfMovementId, String reason, java.time.Instant occurredAt) {
        public MovementView(UUID id,UUID itemId,String itemCode,String movementType,BigDecimal quantity,UUID reelId,UUID sourceLocationId,UUID destinationLocationId,String sourceSystem,UUID sourceRecordId,String reason,java.time.Instant occurredAt){this(id,itemId,itemCode,movementType,quantity,reelId,sourceLocationId,destinationLocationId,sourceSystem,sourceRecordId,null,reason,occurredAt);}
    }

    public record StocktakeLineRequest(UUID itemId, UUID locationId, UUID reelId, BigDecimal physicalQuantity) {}
    public record StocktakeLineView(UUID id, UUID itemId, String itemCode, String baseUnitCode,
                                    UUID locationId, String locationCode, UUID reelId, BigDecimal bookQuantity,
                                    BigDecimal physicalQuantity, BigDecimal variance) {}
    public record StocktakeView(UUID id, String reference, String status,
                                java.time.Instant countedAt, java.time.Instant submittedAt,
                                java.time.Instant reviewedAt, String reviewNote,
                                List<StocktakeLineView> lines) {}

    public record StockBalanceView(UUID itemId, String itemCode, String itemName, String baseUnitCode,
                                   UUID locationId, String locationCode, BigDecimal onHand,
                                   BigDecimal reserved, BigDecimal available) {}

    public record InwardRequest(UUID goodsReceiptId, UUID goodsReceiptLineId, UUID itemId,
                                BigDecimal sourceQuantity, UUID sourceUnitId,
                                BigDecimal checkedQuantity, UUID checkedUnitId,
                                UUID locationId, String discrepancyNote) {}

    public record InwardView(UUID id, UUID goodsReceiptId, UUID goodsReceiptLineId,
                             UUID itemId, String itemCode, String itemName,
                             BigDecimal sourceQuantity, UUID sourceUnitId, String sourceUnitCode,
                             BigDecimal checkedQuantity, UUID checkedUnitId, String checkedUnitCode,
                             UUID locationId, String locationCode, String discrepancyNote,
                             String status, java.time.Instant recordedAt) {
        static InwardView from(WarehouseInward inward) {
            return new InwardView(inward.getId(), inward.getGoodsReceiptId(), inward.getGoodsReceiptLineId(),
                    inward.getItem().getId(), inward.getItem().getCode(), inward.getItem().getName(),
                    inward.getSourceQuantity(), inward.getSourceUnit().getId(), inward.getSourceUnit().getCode(),
                    inward.getCheckedQuantity(), inward.getCheckedUnit().getId(), inward.getCheckedUnit().getCode(),
                    inward.getLocation().getId(), inward.getLocation().getCode(), inward.getDiscrepancyNote(),
                    inward.getStatus(), inward.getRecordedAt());
        }
    }

}
