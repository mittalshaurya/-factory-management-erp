-- Preserve existing live Sales/Production/Dispatch work while requiring confirmation for new work.
UPDATE sales_orders so
SET status = 'CONFIRMED', updated_at = CURRENT_TIMESTAMP
WHERE so.status = 'DRAFT'
  AND (
      EXISTS (SELECT 1 FROM production_job_cards jc WHERE jc.sales_order_id = so.id)
      OR EXISTS (SELECT 1 FROM sales_dispatch_requests dr WHERE dr.sales_order_id = so.id AND dr.status <> 'CANCELLED')
  );
