CREATE SEQUENCE sales_order_number_seq START WITH 1 INCREMENT BY 1;

SELECT setval(
    'sales_order_number_seq',
    COALESCE(MAX((regexp_match(sales_order_number, '^SO-[0-9]{4}-([0-9]+)$'))[1]::BIGINT), 0) + 1,
    FALSE
)
FROM sales_orders
WHERE sales_order_number ~ '^SO-[0-9]{4}-[0-9]+$';
