CREATE SEQUENCE purchase_order_number_seq START WITH 1 INCREMENT BY 1;
CREATE SEQUENCE goods_receipt_number_seq START WITH 1 INCREMENT BY 1;

CREATE TABLE purchase_orders (
    id UUID PRIMARY KEY,
    order_number VARCHAR(32) NOT NULL UNIQUE,
    supplier_id UUID NOT NULL REFERENCES suppliers(id) ON DELETE RESTRICT,
    order_date DATE NOT NULL,
    expected_delivery_date DATE,
    notes TEXT,
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    version BIGINT NOT NULL DEFAULT 0,
    CONSTRAINT ck_purchase_order_expected_date
        CHECK (expected_delivery_date IS NULL OR expected_delivery_date >= order_date)
);
CREATE INDEX ix_purchase_orders_supplier_date ON purchase_orders (supplier_id, order_date DESC);
CREATE INDEX ix_purchase_orders_date ON purchase_orders (order_date DESC);

CREATE TABLE purchase_order_lines (
    id UUID PRIMARY KEY,
    purchase_order_id UUID NOT NULL REFERENCES purchase_orders(id) ON DELETE RESTRICT,
    line_number INTEGER NOT NULL CHECK (line_number > 0),
    line_category VARCHAR(40) NOT NULL
        CHECK (line_category IN ('STANDARD_GOODS', 'PAPER_OR_OTHER_DIRECT_COST')),
    item_id UUID REFERENCES items(id) ON DELETE RESTRICT,
    description VARCHAR(300) NOT NULL,
    unit_id UUID NOT NULL REFERENCES units_of_measure(id) ON DELETE RESTRICT,
    ordered_quantity NUMERIC(20,6) NOT NULL CHECK (ordered_quantity > 0),
    CONSTRAINT uq_purchase_order_line_number UNIQUE (purchase_order_id, line_number)
);
CREATE INDEX ix_purchase_order_lines_item ON purchase_order_lines (item_id);

CREATE TABLE goods_receipts (
    id UUID PRIMARY KEY,
    receipt_number VARCHAR(32) NOT NULL UNIQUE,
    purchase_order_id UUID NOT NULL REFERENCES purchase_orders(id) ON DELETE RESTRICT,
    receipt_date DATE NOT NULL,
    supplier_document_number VARCHAR(80),
    stage VARCHAR(20) NOT NULL DEFAULT 'RECEIVED' CHECK (stage = 'RECEIVED'),
    notes TEXT,
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP
);
CREATE INDEX ix_goods_receipts_order_date ON goods_receipts (purchase_order_id, receipt_date DESC);

CREATE TABLE goods_receipt_lines (
    id UUID PRIMARY KEY,
    goods_receipt_id UUID NOT NULL REFERENCES goods_receipts(id) ON DELETE RESTRICT,
    purchase_order_line_id UUID NOT NULL REFERENCES purchase_order_lines(id) ON DELETE RESTRICT,
    received_quantity NUMERIC(20,6) NOT NULL CHECK (received_quantity > 0),
    CONSTRAINT uq_goods_receipt_order_line UNIQUE (goods_receipt_id, purchase_order_line_id)
);
CREATE INDEX ix_goods_receipt_lines_order_line ON goods_receipt_lines (purchase_order_line_id);
