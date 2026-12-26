package com.factoryerp.purchases.service;

import com.factoryerp.audit.AuditService;
import com.factoryerp.common.ConflictException;
import com.factoryerp.common.NotFoundException;
import com.factoryerp.masterdata.domain.Item;
import com.factoryerp.masterdata.domain.UnitOfMeasure;
import com.factoryerp.masterdata.repository.ItemRepository;
import com.factoryerp.masterdata.repository.ItemUnitConversionRepository;
import com.factoryerp.masterdata.repository.UnitOfMeasureRepository;
import com.factoryerp.purchases.domain.*;
import com.factoryerp.purchases.repository.GoodsReceiptLineRepository;
import com.factoryerp.purchases.repository.GoodsReceiptRepository;
import com.factoryerp.purchases.repository.PurchaseOrderRepository;
import com.factoryerp.purchases.repository.SupplierRepository;
import jakarta.persistence.EntityManager;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.math.BigDecimal;
import java.time.Instant;
import java.time.LocalDate;
import java.util.*;

@Service
public class PurchaseService {
    private final SupplierRepository suppliers;
    private final PurchaseOrderRepository orders;
    private final GoodsReceiptRepository receipts;
    private final GoodsReceiptLineRepository receiptLines;
    private final ItemRepository items;
    private final UnitOfMeasureRepository units;
    private final ItemUnitConversionRepository conversions;
    private final AuditService audit;
    private final EntityManager entityManager;

    public PurchaseService(SupplierRepository suppliers, PurchaseOrderRepository orders,
                           GoodsReceiptRepository receipts, GoodsReceiptLineRepository receiptLines,
                           ItemRepository items, UnitOfMeasureRepository units,
                           ItemUnitConversionRepository conversions, AuditService audit,
                           EntityManager entityManager) {
        this.suppliers = suppliers;
        this.orders = orders;
        this.receipts = receipts;
        this.receiptLines = receiptLines;
        this.items = items;
        this.units = units;
        this.conversions = conversions;
        this.audit = audit;
        this.entityManager = entityManager;
    }

    @Transactional(readOnly = true)
    public List<PurchaseOrderView> listOrders() {
        return orders.findAllByOrderByOrderDateDescCreatedAtDesc().stream().map(this::orderView).toList();
    }

    @Transactional(readOnly = true)
    public PurchaseOrderView getOrder(UUID id) {
        return orderView(findOrder(id));
    }

    @Transactional
    public PurchaseOrderView createOrder(PurchaseOrderRequest input, UUID actorId) {
        Supplier supplier = suppliers.findById(input.supplierId())
                .orElseThrow(() -> new NotFoundException("Supplier not found."));
        if (!supplier.isActive()) {
            throw new ConflictException("A new purchase order must use an active supplier.");
        }
        LocalDate orderDate = Objects.requireNonNull(input.orderDate(), "Order date is required.");
        if (input.expectedDeliveryDate() != null && input.expectedDeliveryDate().isBefore(orderDate)) {
            throw new IllegalArgumentException("Expected delivery date cannot be before the order date.");
        }
        if (input.lines() == null || input.lines().isEmpty()) {
            throw new IllegalArgumentException("A purchase order must contain at least one line.");
        }
        if (input.lines().size() > 500) {
            throw new IllegalArgumentException("A purchase order cannot contain more than 500 lines.");
        }

        PurchaseOrder order = new PurchaseOrder(
                nextDocumentNumber("purchase_order_number_seq", "PO", orderDate),
                supplier, orderDate, input.expectedDeliveryDate(), optionalText(input.notes(), 20000));

        int lineNumber = 1;
        for (PurchaseOrderLineRequest line : input.lines()) {
            if (line.category() == null) {
                throw new IllegalArgumentException("Purchase line category is required.");
            }
            UnitOfMeasure unit = requireActiveUnit(line.unitId());
            Item item = line.itemId() == null ? null : requireCompatibleItem(line.itemId(), unit);
            if (line.unitRate() != null && (line.unitRate().signum() < 0 || line.unitRate().scale() > 6))
                throw new IllegalArgumentException("Purchase unit rate must be non-negative and use at most six decimal places.");
            String currency = line.currencyCode() == null || line.currencyCode().isBlank() ? "INR" : line.currencyCode().trim();
            if (!currency.matches("[A-Z]{3}")) throw new IllegalArgumentException("Currency code must be a three-letter uppercase ISO code.");
            order.addLine(lineNumber++, line.category(), item,
                    requiredText(line.description(), 300, "Purchase line description"),
                    unit, positiveQuantity(line.orderedQuantity(), "Ordered quantity"), line.unitRate(), currency);
        }

        order = orders.saveAndFlush(order);
        audit.record(actorId, "PURCHASE_ORDER_CREATED", "PURCHASE_ORDER", order.getId(),
                "Purchase order created", null, orderSnapshot(order));
        return orderView(order);
    }

    @Transactional(readOnly = true)
    public List<GoodsReceiptView> listReceipts(UUID purchaseOrderId) {
        List<GoodsReceipt> found;
        if (purchaseOrderId == null) {
            found = receipts.findAllByOrderByReceiptDateDescCreatedAtDesc();
        } else {
            findOrder(purchaseOrderId);
            found = receipts.findAllByPurchaseOrder_IdOrderByReceiptDateDescCreatedAtDesc(purchaseOrderId);
        }
        return found.stream().map(this::receiptView).toList();
    }

    @Transactional(readOnly = true)
    public GoodsReceiptView getReceipt(UUID id) {
        GoodsReceipt receipt = receipts.findById(id)
                .orElseThrow(() -> new NotFoundException("Goods receipt not found."));
        return receiptView(receipt);
    }

    @Transactional
    public GoodsReceiptView createReceipt(GoodsReceiptRequest input, UUID actorId) {
        PurchaseOrder order = findOrder(input.purchaseOrderId());
        LocalDate receiptDate = Objects.requireNonNull(input.receiptDate(), "Receipt date is required.");
        if (receiptDate.isBefore(order.getOrderDate())) {
            throw new IllegalArgumentException("Receipt date cannot be before the purchase order date.");
        }
        if (input.lines() == null || input.lines().isEmpty()) {
            throw new IllegalArgumentException("A goods receipt must contain at least one line.");
        }
        if (input.lines().size() > 500) {
            throw new IllegalArgumentException("A goods receipt cannot contain more than 500 lines.");
        }

        Map<UUID, PurchaseOrderLine> orderLines = new HashMap<>();
        for (PurchaseOrderLine line : order.getLines()) {
            orderLines.put(line.getId(), line);
        }

        GoodsReceipt receipt = new GoodsReceipt(
                nextDocumentNumber("goods_receipt_number_seq", "GR", receiptDate),
                order, receiptDate, optionalText(input.supplierDocumentNumber(), 80),
                optionalText(input.notes(), 20000));

        Set<UUID> usedLines = new HashSet<>();
        for (GoodsReceiptLineRequest line : input.lines()) {
            UUID lineId = Objects.requireNonNull(line.purchaseOrderLineId(), "Purchase order line is required.");
            PurchaseOrderLine orderLine = orderLines.get(lineId);
            if (orderLine == null) {
                throw new ConflictException("Every goods-receipt line must belong to the selected purchase order.");
            }
            if (!usedLines.add(lineId)) {
                throw new ConflictException("A purchase order line can appear only once in a goods receipt.");
            }
            receipt.addLine(orderLine, positiveQuantity(line.receivedQuantity(), "Received quantity"));
        }

        receipt = receipts.saveAndFlush(receipt);
        audit.record(actorId, "PURCHASE_GOODS_RECEIPT_CREATED", "GOODS_RECEIPT", receipt.getId(),
                "Goods receipt recorded", null, receiptSnapshot(receipt));
        return receiptView(receipt);
    }

    private PurchaseOrder findOrder(UUID id) {
        return orders.findById(id)
                .orElseThrow(() -> new NotFoundException("Purchase order not found."));
    }

    private UnitOfMeasure requireActiveUnit(UUID id) {
        if (id == null) {
            throw new IllegalArgumentException("Unit of measure is required.");
        }
        UnitOfMeasure unit = units.findById(id)
                .orElseThrow(() -> new NotFoundException("Unit of measure not found."));
        if (!unit.isActive()) {
            throw new ConflictException("An active unit of measure is required.");
        }
        return unit;
    }

    private Item requireCompatibleItem(UUID id, UnitOfMeasure unit) {
        Item item = items.findById(id).orElseThrow(() -> new NotFoundException("Item not found."));
        if (!item.isActive()) {
            throw new ConflictException("An active item is required on a new purchase order.");
        }
        if (!conversions.existsByItem_IdAndUnit_Id(id, unit.getId())) {
            throw new ConflictException("The selected unit has no conversion defined for this item.");
        }
        return item;
    }

    private PurchaseOrderView orderView(PurchaseOrder order) {
        Map<UUID, BigDecimal> received = new HashMap<>();
        for (GoodsReceiptLineRepository.ReceivedQuantitySummary summary
                : receiptLines.summarizeByPurchaseOrderId(order.getId())) {
            received.put(summary.getLineId(), summary.getTotalReceived());
        }
        List<PurchaseOrderLineView> lines = order.getLines().stream().map(line -> {
            BigDecimal total = received.getOrDefault(line.getId(), BigDecimal.ZERO);
            BigDecimal outstanding = line.getOrderedQuantity().subtract(total);
            Item item = line.getItem();
            UnitOfMeasure unit = line.getUnit();
            return new PurchaseOrderLineView(line.getId(), line.getLineNumber(), line.getCategory(),
                    item == null ? null : item.getId(), item == null ? null : item.getCode(),
                    item == null ? null : item.getName(), line.getDescription(),
                    unit.getId(), unit.getCode(), unit.getName(), line.getOrderedQuantity(), line.getUnitRate(), line.getCurrencyCode(),
                    total, outstanding, outstanding.signum() < 0);
        }).toList();
        return new PurchaseOrderView(order.getId(), order.getOrderNumber(),
                order.getSupplier().getId(), order.getSupplier().getCode(), order.getSupplier().getName(),
                order.getOrderDate(), order.getExpectedDeliveryDate(), order.getNotes(), lines,
                order.getCreatedAt(), order.getUpdatedAt(), order.getVersion());
    }

    private GoodsReceiptView receiptView(GoodsReceipt receipt) {
        List<GoodsReceiptLineView> lines = receipt.getLines().stream().map(line -> {
            PurchaseOrderLine orderLine = line.getPurchaseOrderLine();
            BigDecimal total = receiptLines.totalReceivedForLine(orderLine.getId());
            BigDecimal outstanding = orderLine.getOrderedQuantity().subtract(total);
            return new GoodsReceiptLineView(line.getId(), orderLine.getId(), orderLine.getLineNumber(),
                    orderLine.getDescription(), orderLine.getUnit().getCode(), line.getReceivedQuantity(),
                    total, outstanding, outstanding.signum() < 0);
        }).toList();
        return new GoodsReceiptView(receipt.getId(), receipt.getReceiptNumber(),
                receipt.getPurchaseOrder().getId(), receipt.getPurchaseOrder().getOrderNumber(),
                receipt.getReceiptDate(), receipt.getSupplierDocumentNumber(), receipt.getStage(),
                receipt.getNotes(), lines, receipt.getCreatedAt());
    }

    private String nextDocumentNumber(String sequence, String prefix, LocalDate date) {
        if (!sequence.matches("[a-z_]+")) {
            throw new IllegalArgumentException("Invalid document sequence.");
        }
        Number next = (Number) entityManager.createNativeQuery("select nextval('" + sequence + "')")
                .getSingleResult();
        return String.format(Locale.ROOT, "%s-%04d-%06d", prefix, date.getYear(), next.longValue());
    }

    private static Map<String, Object> orderSnapshot(PurchaseOrder order) {
        Map<String, Object> snapshot = new LinkedHashMap<>();
        snapshot.put("id", order.getId());
        snapshot.put("orderNumber", order.getOrderNumber());
        snapshot.put("supplierId", order.getSupplier().getId());
        snapshot.put("supplierCode", order.getSupplier().getCode());
        snapshot.put("orderDate", order.getOrderDate());
        snapshot.put("expectedDeliveryDate", order.getExpectedDeliveryDate());
        snapshot.put("lineCount", order.getLines().size());
        snapshot.put("lines", order.getLines().stream().map(line -> Map.of(
                "lineNumber", line.getLineNumber(),
                "category", line.getCategory().name(),
                "description", line.getDescription(),
                "unitId", line.getUnit().getId(),
                "quantity", line.getOrderedQuantity(),
                "unitRate", line.getUnitRate() == null ? "" : line.getUnitRate().toPlainString(),
                "currencyCode", line.getCurrencyCode()
        )).toList());
        return snapshot;
    }

    private static Map<String, Object> receiptSnapshot(GoodsReceipt receipt) {
        Map<String, Object> snapshot = new LinkedHashMap<>();
        snapshot.put("id", receipt.getId());
        snapshot.put("receiptNumber", receipt.getReceiptNumber());
        snapshot.put("purchaseOrderId", receipt.getPurchaseOrder().getId());
        snapshot.put("purchaseOrderNumber", receipt.getPurchaseOrder().getOrderNumber());
        snapshot.put("receiptDate", receipt.getReceiptDate());
        snapshot.put("stage", receipt.getStage());
        snapshot.put("lineCount", receipt.getLines().size());
        snapshot.put("lines", receipt.getLines().stream().map(line -> Map.of(
                "purchaseOrderLineId", line.getPurchaseOrderLine().getId(),
                "receivedQuantity", line.getReceivedQuantity()
        )).toList());
        return snapshot;
    }

    private static BigDecimal positiveQuantity(BigDecimal value, String label) {
        if (value == null || value.signum() <= 0) {
            throw new IllegalArgumentException(label + " must be greater than zero.");
        }
        if (value.scale() > 6) {
            throw new IllegalArgumentException(label + " must not have more than six decimal places.");
        }
        return value;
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

    public record PurchaseOrderRequest(UUID supplierId, LocalDate orderDate, LocalDate expectedDeliveryDate,
                                       String notes, List<PurchaseOrderLineRequest> lines) {}
    public record PurchaseOrderLineRequest(PurchaseLineCategory category, UUID itemId, String description,
                                           UUID unitId, BigDecimal orderedQuantity, BigDecimal unitRate, String currencyCode) {
        public PurchaseOrderLineRequest(PurchaseLineCategory category, UUID itemId, String description, UUID unitId, BigDecimal orderedQuantity) {
            this(category,itemId,description,unitId,orderedQuantity,null,"INR");
        }
    }
    public record PurchaseOrderView(UUID id, String orderNumber, UUID supplierId, String supplierCode,
                                    String supplierName, LocalDate orderDate, LocalDate expectedDeliveryDate,
                                    String notes, List<PurchaseOrderLineView> lines,
                                    Instant createdAt, Instant updatedAt, long version) {}
    public record PurchaseOrderLineView(UUID id, int lineNumber, PurchaseLineCategory category,
                                        UUID itemId, String itemCode, String itemName, String description,
                                        UUID unitId, String unitCode, String unitName, BigDecimal orderedQuantity,
                                        BigDecimal unitRate, String currencyCode, BigDecimal receivedQuantity, BigDecimal outstandingQuantity, boolean overReceived) {
        public PurchaseOrderLineView(UUID id,int lineNumber,PurchaseLineCategory category,UUID itemId,String itemCode,String itemName,String description,UUID unitId,String unitCode,String unitName,BigDecimal orderedQuantity,BigDecimal receivedQuantity,BigDecimal outstandingQuantity,boolean overReceived){this(id,lineNumber,category,itemId,itemCode,itemName,description,unitId,unitCode,unitName,orderedQuantity,null,"INR",receivedQuantity,outstandingQuantity,overReceived);}
    }
    public record GoodsReceiptRequest(UUID purchaseOrderId, LocalDate receiptDate, String supplierDocumentNumber,
                                      String notes, List<GoodsReceiptLineRequest> lines) {}
    public record GoodsReceiptLineRequest(UUID purchaseOrderLineId, BigDecimal receivedQuantity) {}
    public record GoodsReceiptView(UUID id, String receiptNumber, UUID purchaseOrderId, String purchaseOrderNumber,
                                   LocalDate receiptDate, String supplierDocumentNumber, GoodsReceiptStage stage,
                                   String notes, List<GoodsReceiptLineView> lines, Instant createdAt) {}
    public record GoodsReceiptLineView(UUID id, UUID purchaseOrderLineId, int lineNumber, String description,
                                       String unitCode, BigDecimal receivedQuantity, BigDecimal cumulativeReceivedQuantity,
                                       BigDecimal outstandingQuantity, boolean overReceived) {}
}
