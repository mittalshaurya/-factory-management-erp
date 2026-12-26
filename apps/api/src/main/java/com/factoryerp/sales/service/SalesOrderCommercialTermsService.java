package com.factoryerp.sales.service;

import com.factoryerp.audit.AuditService;
import com.factoryerp.common.ConflictException;
import com.factoryerp.common.NotFoundException;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import java.math.BigDecimal;
import java.time.Instant;
import java.util.List;
import java.util.Map;
import java.util.UUID;

@Service
public class SalesOrderCommercialTermsService {
    private final JdbcTemplate jdbc;
    private final AuditService audit;
    public SalesOrderCommercialTermsService(JdbcTemplate jdbc,AuditService audit){this.jdbc=jdbc;this.audit=audit;}

    @Transactional
    public CommercialTermsView record(UUID orderId,BigDecimal unitRate,String currencyCode,String reason,UUID actorId){
        if(unitRate==null||unitRate.signum()<0||unitRate.scale()>6)throw new IllegalArgumentException("Sales unit rate must be non-negative and use at most six decimal places.");
        String currency=currencyCode==null||currencyCode.isBlank()?"INR":currencyCode.trim();
        if(!currency.matches("[A-Z]{3}"))throw new IllegalArgumentException("Currency code must be a three-letter uppercase ISO code.");
        String note=reason==null?"":reason.trim();if(note.isEmpty()||note.length()>500)throw new IllegalArgumentException("A commercial-terms reason of 1 to 500 characters is required.");
        OrderSnapshot order=jdbc.query("SELECT so.revision_number,so.order_quantity,u.code AS unit_code,so.status FROM sales_orders so JOIN units_of_measure u ON u.id=so.quantity_unit_id WHERE so.id=? FOR UPDATE OF so",
                (rs,row)->new OrderSnapshot(rs.getInt("revision_number"),rs.getBigDecimal("order_quantity"),rs.getString("unit_code"),rs.getString("status")),orderId)
                .stream().findFirst().orElseThrow(()->new NotFoundException("Sales Order was not found."));
        if("CANCELLED".equalsIgnoreCase(order.status())||"CLOSED".equalsIgnoreCase(order.status()))throw new ConflictException("Commercial terms cannot be changed on a cancelled or closed Sales Order.");
        Integer next=jdbc.queryForObject("SELECT COALESCE(MAX(terms_revision),0)+1 FROM sales_order_commercial_terms WHERE sales_order_id=?",Integer.class,orderId);
        BigDecimal value=unitRate.multiply(order.quantity()).setScale(6,java.math.RoundingMode.HALF_UP);
        UUID id=UUID.randomUUID();
        jdbc.update("INSERT INTO sales_order_commercial_terms(id,sales_order_id,terms_revision,sales_order_revision,quantity_snapshot,quantity_unit_code,unit_rate,currency_code,order_value,change_reason,recorded_by) VALUES (?,?,?,?,?,?,?,?,?,?,?)",
                id,orderId,next,order.revision(),order.quantity(),order.unitCode(),unitRate,currency,value,note,actorId);
        audit.record(actorId,"SALES_ORDER_COMMERCIAL_TERMS_RECORDED","SALES_ORDER",orderId,note,null,
                Map.of("termsRevision",next,"salesOrderRevision",order.revision(),"unitRate",unitRate.toPlainString(),
                        "currencyCode",currency,"orderValue",value.toPlainString(),"quantity",order.quantity().toPlainString(),
                        "quantityUnit",order.unitCode()));
        return new CommercialTermsView(id,orderId,next,order.revision(),order.quantity(),order.unitCode(),unitRate,currency,value,note,actorId,Instant.now());
    }

    @Transactional(readOnly=true)
    public List<CommercialTermsView> history(UUID orderId){
        if(jdbc.queryForObject("SELECT COUNT(*) FROM sales_orders WHERE id=?",Long.class,orderId)==0L)throw new NotFoundException("Sales Order was not found.");
        return jdbc.query("SELECT id,sales_order_id,terms_revision,sales_order_revision,quantity_snapshot,quantity_unit_code,unit_rate,currency_code,order_value,change_reason,recorded_by,recorded_at FROM sales_order_commercial_terms WHERE sales_order_id=? ORDER BY terms_revision DESC",
                (rs,row)->new CommercialTermsView(rs.getObject("id",UUID.class),rs.getObject("sales_order_id",UUID.class),
                        rs.getInt("terms_revision"),rs.getInt("sales_order_revision"),rs.getBigDecimal("quantity_snapshot"),
                        rs.getString("quantity_unit_code"),rs.getBigDecimal("unit_rate"),rs.getString("currency_code"),
                        rs.getBigDecimal("order_value"),rs.getString("change_reason"),rs.getObject("recorded_by",UUID.class),
                        rs.getTimestamp("recorded_at").toInstant()),orderId);
    }
    private record OrderSnapshot(int revision,BigDecimal quantity,String unitCode,String status){}
    public record CommercialTermsView(UUID id,UUID salesOrderId,int termsRevision,int salesOrderRevision,
            BigDecimal quantitySnapshot,String quantityUnitCode,BigDecimal unitRate,String currencyCode,
            BigDecimal orderValue,String changeReason,UUID recordedBy,Instant recordedAt){}
}
