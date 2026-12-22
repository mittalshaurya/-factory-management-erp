package com.factoryerp.warehouse.service;

import com.factoryerp.audit.AuditService;
import com.factoryerp.common.NotFoundException;
import com.factoryerp.masterdata.domain.Item;
import com.factoryerp.masterdata.domain.StorageLocation;
import com.factoryerp.masterdata.domain.UnitOfMeasure;
import com.factoryerp.masterdata.repository.ItemRepository;
import com.factoryerp.masterdata.repository.StorageLocationRepository;
import com.factoryerp.masterdata.repository.UnitOfMeasureRepository;
import com.factoryerp.security.UserAccount;
import com.factoryerp.security.UserAccountRepository;
import com.factoryerp.warehouse.domain.WarehouseInward;
import com.factoryerp.warehouse.repository.WarehouseInwardRepository;
import com.factoryerp.warehouse.repository.WarehouseStockMovementRepository;
import com.factoryerp.warehouse.repository.WarehouseStockReservationRepository;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import java.math.BigDecimal;
import java.util.List;
import java.util.Map;
import java.util.UUID;

@Service
public class WarehouseService {
    private final WarehouseInwardRepository inwards;
    private final ItemRepository items;
    private final UnitOfMeasureRepository units;
    private final StorageLocationRepository locations;
    private final UserAccountRepository accounts;
    private final AuditService audit;
    private final WarehouseStockMovementRepository movements;
    private final WarehouseStockReservationRepository reservations;

    public WarehouseService(WarehouseInwardRepository inwards, ItemRepository items,
                            UnitOfMeasureRepository units, StorageLocationRepository locations,
                            UserAccountRepository accounts, AuditService audit,
                            WarehouseStockMovementRepository movements,
                            WarehouseStockReservationRepository reservations) {
        this.inwards = inwards;
        this.items = items;
        this.units = units;
        this.locations = locations;
        this.accounts = accounts;
        this.audit = audit;
        this.movements = movements;
        this.reservations = reservations;
    }

    @Transactional(readOnly = true)
    public List<InwardView> listInwards() {
        return inwards.findAllByOrderByRecordedAtDesc().stream().map(InwardView::from).toList();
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

    @Transactional(readOnly = true)
    public StockBalanceView getBalance(UUID itemId, UUID locationId) {
        Item item = items.findById(itemId).filter(Item::isActive)
                .orElseThrow(() -> new NotFoundException("Active item was not found."));
        StorageLocation location = locations.findById(locationId).filter(StorageLocation::isActive)
                .orElseThrow(() -> new NotFoundException("Active storage location was not found."));
        BigDecimal onHand = movements.calculateLocationOnHand(item.getId(), location.getId());
        if (onHand == null) onHand = BigDecimal.ZERO;
        BigDecimal reserved = reservations.calculateReserved(item.getId(), location.getId());
        if (reserved == null) reserved = BigDecimal.ZERO;
        return new StockBalanceView(item.getId(), item.getCode(), item.getName(),
                location.getId(), location.getCode(), onHand, reserved, onHand.subtract(reserved));
    }

    private static String clean(String value) {
        if (value == null || value.isBlank()) return null;
        return value.trim();
    }

    public record StockBalanceView(UUID itemId, String itemCode, String itemName,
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
                             String status, InstantView recordedAt) {
        static InwardView from(WarehouseInward inward) {
            return new InwardView(inward.getId(), inward.getGoodsReceiptId(), inward.getGoodsReceiptLineId(),
                    inward.getItem().getId(), inward.getItem().getCode(), inward.getItem().getName(),
                    inward.getSourceQuantity(), inward.getSourceUnit().getId(), inward.getSourceUnit().getCode(),
                    inward.getCheckedQuantity(), inward.getCheckedUnit().getId(), inward.getCheckedUnit().getCode(),
                    inward.getLocation().getId(), inward.getLocation().getCode(), inward.getDiscrepancyNote(),
                    inward.getStatus(), new InstantView(inward.getRecordedAt()));
        }
    }

    public record InstantView(java.time.Instant value) {}
}
