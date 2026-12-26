-- Preserve existing live Sales/Production/Dispatch work while requiring confirmation for new work.
WITH promoted AS (
    UPDATE sales_orders so
       SET status = 'CONFIRMED',
           revision_number = so.revision_number + 1,
           version = so.version + 1,
           updated_at = CURRENT_TIMESTAMP
     WHERE so.status = 'DRAFT'
       AND (
           EXISTS (SELECT 1 FROM production_job_cards jc WHERE jc.sales_order_id = so.id OR lower(jc.sales_order_reference) = lower(so.sales_order_number))
           OR EXISTS (SELECT 1 FROM sales_dispatch_requests dr WHERE dr.sales_order_id = so.id AND dr.status <> 'CANCELLED')
       )
    RETURNING so.id, so.sales_order_number, so.customer_id, so.sales_group,
              so.box_specification_version_id, so.order_quantity, so.quantity_unit_id,
              so.due_date, so.status, so.notes, so.revision_number, so.updated_by
)
INSERT INTO sales_order_versions
    (id, sales_order_id, version_number, box_specification_version_id, snapshot, change_reason, changed_by)
SELECT gen_random_uuid(), id, revision_number, box_specification_version_id,
       jsonb_build_object(
           'salesOrderNumber', sales_order_number,
           'customerId', customer_id,
           'salesGroup', sales_group,
           'boxSpecificationVersionId', box_specification_version_id,
           'quantity', order_quantity,
           'quantityUnitId', quantity_unit_id,
           'dueDate', due_date,
           'status', status,
           'notes', notes,
           'revisionNumber', revision_number
       ),
       'Migration: existing Sales Order with linked Production/Dispatch work promoted to CONFIRMED',
       updated_by
FROM promoted;
