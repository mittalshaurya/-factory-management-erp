-- Near-real-time, one-way factory-to-Gurgaon replication foundation.
-- Install the same migration on both nodes before enabling inbound/outbound sync.
-- All application table mutations are captured in the same transaction as the source write.

CREATE TABLE erp_sync_outbox (
    sequence_id BIGSERIAL PRIMARY KEY,
    event_id UUID NOT NULL DEFAULT gen_random_uuid() UNIQUE,
    schema_name VARCHAR(63) NOT NULL,
    table_name VARCHAR(63) NOT NULL,
    operation CHAR(1) NOT NULL CHECK (operation IN ('I', 'U', 'D')),
    primary_key JSONB NOT NULL,
    row_data JSONB,
    created_at TIMESTAMPTZ NOT NULL DEFAULT clock_timestamp(),
    attempt_count INTEGER NOT NULL DEFAULT 0 CHECK (attempt_count >= 0),
    next_attempt_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    locked_until TIMESTAMPTZ,
    delivered_at TIMESTAMPTZ,
    last_error VARCHAR(1000),
    CONSTRAINT ck_erp_sync_outbox_payload
        CHECK ((operation = 'D' AND row_data IS NULL)
            OR (operation IN ('I', 'U') AND jsonb_typeof(row_data) = 'object'))
);

CREATE INDEX ix_erp_sync_outbox_pending
    ON erp_sync_outbox (sequence_id)
    WHERE delivered_at IS NULL;

CREATE INDEX ix_erp_sync_outbox_retry
    ON erp_sync_outbox (next_attempt_at, locked_until)
    WHERE delivered_at IS NULL;

CREATE TABLE erp_sync_inbox (
    event_id UUID PRIMARY KEY,
    source_node_id UUID NOT NULL,
    received_at TIMESTAMPTZ NOT NULL DEFAULT clock_timestamp(),
    applied_at TIMESTAMPTZ
);

CREATE INDEX ix_erp_sync_inbox_received
    ON erp_sync_inbox (received_at DESC);

-- A lease serialises outbound batches if the API is accidentally started more than once.
CREATE TABLE erp_sync_sender_lease (
    lease_name VARCHAR(80) PRIMARY KEY,
    lease_token UUID,
    locked_until TIMESTAMPTZ,
    CONSTRAINT ck_erp_sync_sender_lease_pair
        CHECK ((lease_token IS NULL AND locked_until IS NULL)
            OR (lease_token IS NOT NULL AND locked_until IS NOT NULL))
);
INSERT INTO erp_sync_sender_lease (lease_name) VALUES ('factory-outbound');

CREATE TABLE erp_sync_node_mode (
    singleton BOOLEAN PRIMARY KEY DEFAULT TRUE CHECK (singleton),
    read_only BOOLEAN NOT NULL DEFAULT FALSE,
    updated_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP
);
INSERT INTO erp_sync_node_mode (singleton, read_only) VALUES (TRUE, FALSE);

CREATE TABLE erp_sync_table_registry (
    schema_name VARCHAR(63) NOT NULL,
    table_name VARCHAR(63) NOT NULL,
    primary_key_columns TEXT[] NOT NULL,
    registered_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (schema_name, table_name),
    CONSTRAINT ck_erp_sync_table_registry_schema CHECK (schema_name = 'public'),
    CONSTRAINT ck_erp_sync_table_registry_pk CHECK (cardinality(primary_key_columns) > 0)
);

CREATE OR REPLACE FUNCTION erp_sync_sanitize_json(p_value JSONB)
RETURNS JSONB
LANGUAGE plpgsql
IMMUTABLE
AS $$
DECLARE
    v_result JSONB;
BEGIN
    IF p_value IS NULL THEN
        RETURN NULL;
    END IF;

    CASE jsonb_typeof(p_value)
        WHEN 'object' THEN
            SELECT COALESCE(jsonb_object_agg(entry.key, erp_sync_sanitize_json(entry.value)), '{}'::jsonb)
              INTO v_result
              FROM jsonb_each(p_value) AS entry
             WHERE entry.key !~* '(^|_)(access|refresh|session)_token$'
               AND entry.key !~* '(^|_)(api|private|encryption)_key$'
               AND entry.key !~* '(^|_)(secret|credential)$'
               AND entry.key !~* '(^|_)password(_hash|_plaintext)?$';
            RETURN v_result;
        WHEN 'array' THEN
            SELECT COALESCE(jsonb_agg(erp_sync_sanitize_json(element.value)), '[]'::jsonb)
              INTO v_result
              FROM jsonb_array_elements(p_value) AS element(value);
            RETURN v_result;
        ELSE
            RETURN p_value;
    END CASE;
END;
$$;

CREATE OR REPLACE FUNCTION erp_sync_sanitize_row(p_row JSONB)
RETURNS JSONB
LANGUAGE sql
IMMUTABLE
AS $$
    SELECT COALESCE(jsonb_object_agg(
        entry.key,
        CASE WHEN jsonb_typeof(entry.value) IN ('object', 'array')
             THEN erp_sync_sanitize_json(entry.value)
             ELSE entry.value END
    ), '{}'::jsonb)
      FROM jsonb_each(p_row) AS entry
     WHERE entry.key !~* '(^|_)(access|refresh|session)_token$'
       AND entry.key !~* '(^|_)(api|private|encryption)_key$'
       AND entry.key !~* '(^|_)(secret|credential)$'
       AND entry.key !~* '^(password|password_plaintext)$';
$$;

CREATE OR REPLACE FUNCTION erp_sync_capture_row_change()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
    v_row JSONB;
    v_primary_key JSONB := '{}'::jsonb;
    v_column TEXT;
    v_operation CHAR(1);
BEGIN
    -- Incoming replicated writes must never generate a second outbound event.
    IF current_setting('erp.sync.apply', true) = 'true' THEN
        RETURN NULL;
    END IF;

    IF TG_OP = 'DELETE' THEN
        v_row := to_jsonb(OLD);
        v_operation := 'D';
    ELSIF TG_OP = 'INSERT' THEN
        v_row := to_jsonb(NEW);
        v_operation := 'I';
    ELSE
        v_row := to_jsonb(NEW);
        v_operation := 'U';
    END IF;

    FOREACH v_column IN ARRAY TG_ARGV LOOP
        v_primary_key := v_primary_key || jsonb_build_object(v_column, v_row -> v_column);
    END LOOP;

    IF v_operation <> 'D' THEN
        v_row := erp_sync_sanitize_row(v_row);
    ELSE
        v_row := NULL;
    END IF;

    INSERT INTO erp_sync_outbox (
        schema_name, table_name, operation, primary_key, row_data
    ) VALUES (
        TG_TABLE_SCHEMA, TG_TABLE_NAME, v_operation, v_primary_key, v_row
    );

    RETURN NULL;
END;
$$;

CREATE OR REPLACE FUNCTION erp_sync_guard_replica_write()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
    v_read_only BOOLEAN;
BEGIN
    SELECT read_only INTO v_read_only
      FROM erp_sync_node_mode
     WHERE singleton = TRUE;

    IF COALESCE(v_read_only, FALSE)
       AND current_setting('erp.sync.apply', true) IS DISTINCT FROM 'true' THEN
        RAISE EXCEPTION 'This ERP node is a read-only synchronised replica'
            USING ERRCODE = '25006';
    END IF;

    IF TG_OP = 'DELETE' THEN
        RETURN OLD;
    END IF;
    RETURN NEW;
END;
$$;

CREATE OR REPLACE FUNCTION erp_sync_guard_truncate()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    IF current_setting('erp.sync.allow_truncate', true) IS DISTINCT FROM 'true' THEN
        RAISE EXCEPTION 'TRUNCATE is disabled for replicated ERP tables; use row-level changes'
            USING ERRCODE = '0A000';
    END IF;
    RETURN NULL;
END;
$$;

CREATE OR REPLACE FUNCTION erp_sync_register_table(p_table REGCLASS)
RETURNS VOID
LANGUAGE plpgsql
AS $$
DECLARE
    v_schema TEXT;
    v_table TEXT;
    v_pk_columns TEXT[];
    v_trigger_args TEXT;
BEGIN
    SELECT namespace.nspname, relation.relname
      INTO v_schema, v_table
      FROM pg_class relation
      JOIN pg_namespace namespace ON namespace.oid = relation.relnamespace
     WHERE relation.oid = p_table
       AND relation.relkind IN ('r', 'p');

    IF v_schema IS NULL OR v_schema <> 'public' THEN
        RAISE EXCEPTION 'ERP sync only supports public base tables';
    END IF;

    IF v_table IN ('erp_sync_outbox', 'erp_sync_inbox', 'erp_sync_sender_lease', 'erp_sync_node_mode', 'erp_sync_table_registry', 'flyway_schema_history') THEN
        RETURN;
    END IF;

    SELECT array_agg(attribute.attname ORDER BY key_column.ordinality)
      INTO v_pk_columns
      FROM pg_index index_definition
      CROSS JOIN LATERAL unnest(index_definition.indkey) WITH ORDINALITY
           AS key_column(attnum, ordinality)
      JOIN pg_attribute attribute
        ON attribute.attrelid = index_definition.indrelid
       AND attribute.attnum = key_column.attnum
     WHERE index_definition.indrelid = p_table
       AND index_definition.indisprimary
       AND key_column.ordinality <= index_definition.indnkeyatts;

    IF v_pk_columns IS NULL OR cardinality(v_pk_columns) = 0 THEN
        RAISE EXCEPTION 'ERP sync requires a primary key on %.%', v_schema, v_table;
    END IF;

    INSERT INTO erp_sync_table_registry(schema_name, table_name, primary_key_columns)
    VALUES (v_schema, v_table, v_pk_columns)
    ON CONFLICT (schema_name, table_name)
    DO UPDATE SET primary_key_columns = EXCLUDED.primary_key_columns;

    SELECT string_agg(quote_literal(column_name), ', ' ORDER BY ordinal)
      INTO v_trigger_args
      FROM unnest(v_pk_columns) WITH ORDINALITY AS pk(column_name, ordinal);

    IF NOT EXISTS (
        SELECT 1
          FROM pg_trigger
         WHERE tgrelid = p_table
           AND tgname = 'erp_sync_guard_read_only'
           AND NOT tgisinternal
    ) THEN
        EXECUTE format(
            'CREATE TRIGGER erp_sync_guard_read_only BEFORE INSERT OR UPDATE OR DELETE ON %I.%I '
            'FOR EACH ROW EXECUTE FUNCTION erp_sync_guard_replica_write()',
            v_schema, v_table
        );
    END IF;

    IF NOT EXISTS (
        SELECT 1
          FROM pg_trigger
         WHERE tgrelid = p_table
           AND tgname = 'erp_sync_guard_truncate'
           AND NOT tgisinternal
    ) THEN
        EXECUTE format(
            'CREATE TRIGGER erp_sync_guard_truncate BEFORE TRUNCATE ON %I.%I '
            'FOR EACH STATEMENT EXECUTE FUNCTION erp_sync_guard_truncate()',
            v_schema, v_table
        );
    END IF;

    IF NOT EXISTS (
        SELECT 1
          FROM pg_trigger
         WHERE tgrelid = p_table
           AND tgname = 'erp_sync_capture_changes'
           AND NOT tgisinternal
    ) THEN
        EXECUTE format(
            'CREATE TRIGGER erp_sync_capture_changes AFTER INSERT OR UPDATE OR DELETE ON %I.%I '
            'FOR EACH ROW EXECUTE FUNCTION erp_sync_capture_row_change(%s)',
            v_schema, v_table, v_trigger_args
        );
    END IF;
END;
$$;

-- Register every existing application table with a primary key. This fails closed
-- if a public application table has no primary key instead of silently omitting it.
DO $$
DECLARE
    v_table REGCLASS;
BEGIN
    FOR v_table IN
        SELECT relation.oid::regclass
          FROM pg_class relation
          JOIN pg_namespace namespace ON namespace.oid = relation.relnamespace
         WHERE namespace.nspname = 'public'
           AND relation.relkind IN ('r', 'p')
           AND relation.relname NOT IN (
               'erp_sync_outbox', 'erp_sync_inbox', 'erp_sync_sender_lease',
               'erp_sync_node_mode', 'erp_sync_table_registry', 'flyway_schema_history'
           )
         ORDER BY relation.relname
    LOOP
        PERFORM erp_sync_register_table(v_table);
    END LOOP;
END;
$$;

CREATE OR REPLACE FUNCTION erp_sync_apply_event(
    p_event_id UUID,
    p_source_node_id UUID,
    p_schema_name TEXT,
    p_table_name TEXT,
    p_operation CHAR(1),
    p_primary_key JSONB,
    p_row_data JSONB
)
RETURNS BOOLEAN
LANGUAGE plpgsql
AS $$
DECLARE
    v_pk_columns TEXT[];
    v_columns TEXT;
    v_select_columns TEXT;
    v_pk_sql TEXT;
    v_update_sql TEXT;
    v_where_sql TEXT;
    v_sql TEXT;
    v_inserted_event UUID;
BEGIN
    IF p_event_id IS NULL OR p_source_node_id IS NULL
       OR p_schema_name IS DISTINCT FROM 'public'
       OR p_operation IS NULL OR p_operation NOT IN ('I', 'U', 'D')
       OR jsonb_typeof(p_primary_key) IS DISTINCT FROM 'object'
       OR p_primary_key = '{}'::jsonb
       OR (p_operation IN ('I', 'U') AND jsonb_typeof(p_row_data) IS DISTINCT FROM 'object')
       OR (p_operation = 'D' AND p_row_data IS NOT NULL) THEN
        RAISE EXCEPTION 'Invalid ERP replication event envelope';
    END IF;

    SELECT primary_key_columns
      INTO v_pk_columns
      FROM erp_sync_table_registry
     WHERE schema_name = p_schema_name
       AND table_name = p_table_name;

    IF v_pk_columns IS NULL THEN
        RAISE EXCEPTION 'ERP replication table %.% is not registered', p_schema_name, p_table_name;
    END IF;

    IF EXISTS (
        SELECT 1
          FROM unnest(v_pk_columns) AS pk(column_name)
         WHERE NOT (p_primary_key ? pk.column_name)
    ) THEN
        RAISE EXCEPTION 'ERP replication event is missing a primary-key value';
    END IF;

    IF p_operation IN ('I', 'U') AND EXISTS (
        SELECT 1
          FROM unnest(v_pk_columns) AS pk(column_name)
         WHERE NOT (p_row_data ? pk.column_name)
            OR (p_row_data -> pk.column_name) IS DISTINCT FROM (p_primary_key -> pk.column_name)
    ) THEN
        RAISE EXCEPTION 'ERP replication row payload and primary key do not match';
    END IF;

    IF p_operation IN ('I', 'U') AND EXISTS (
        SELECT 1
          FROM jsonb_object_keys(p_row_data) AS payload(column_name)
         WHERE NOT EXISTS (
             SELECT 1
               FROM information_schema.columns destination_column
              WHERE destination_column.table_schema = p_schema_name
                AND destination_column.table_name = p_table_name
                AND destination_column.column_name = payload.column_name
         )
    ) THEN
        RAISE EXCEPTION 'ERP replication payload contains columns absent from the destination schema';
    END IF;

    INSERT INTO erp_sync_inbox(event_id, source_node_id)
    VALUES (p_event_id, p_source_node_id)
    ON CONFLICT (event_id) DO NOTHING
    RETURNING event_id INTO v_inserted_event;

    IF v_inserted_event IS NULL THEN
        RETURN FALSE;
    END IF;

    PERFORM set_config('erp.sync.apply', 'true', true);

    SELECT string_agg(format('%I', column_info.column_name), ', ' ORDER BY column_info.ordinal_position),
           string_agg(format('incoming.%I', column_info.column_name), ', ' ORDER BY column_info.ordinal_position)
      INTO v_columns, v_select_columns
      FROM information_schema.columns column_info
     WHERE column_info.table_schema = p_schema_name
       AND column_info.table_name = p_table_name
       AND p_operation IN ('I', 'U')
       AND p_row_data ? column_info.column_name;

    SELECT string_agg(format('%I', pk.column_name), ', ' ORDER BY pk.ordinality)
      INTO v_pk_sql
      FROM unnest(v_pk_columns) WITH ORDINALITY AS pk(column_name, ordinality);

    -- Build the update and delete predicates only from registered PK metadata
    -- and actual destination columns; event payload identifiers are never SQL identifiers.
    SELECT string_agg(format('%I = EXCLUDED.%I', column_info.column_name, column_info.column_name), ', '
                      ORDER BY column_info.ordinal_position)
      INTO v_update_sql
      FROM information_schema.columns column_info
     WHERE column_info.table_schema = p_schema_name
       AND column_info.table_name = p_table_name
       AND p_row_data ? column_info.column_name
       AND NOT (column_info.column_name = ANY(v_pk_columns));

    SELECT string_agg(format('target.%I IS NOT DISTINCT FROM incoming.%I', pk.column_name, pk.column_name), ' AND '
                      ORDER BY pk.ordinality)
      INTO v_where_sql
      FROM unnest(v_pk_columns) WITH ORDINALITY AS pk(column_name, ordinality);

    IF p_operation IN ('I', 'U') THEN
        IF jsonb_typeof(p_row_data) <> 'object' OR v_columns IS NULL OR v_select_columns IS NULL THEN
            RAISE EXCEPTION 'ERP replication row payload is invalid or empty';
        END IF;

        IF v_update_sql IS NULL THEN
            v_sql := format(
                'INSERT INTO %I.%I (%s) SELECT %s FROM jsonb_populate_record(NULL::%I.%I, $1) AS incoming '
                'ON CONFLICT (%s) DO NOTHING',
                p_schema_name, p_table_name, v_columns, v_select_columns,
                p_schema_name, p_table_name, v_pk_sql
            );
        ELSE
            v_sql := format(
                'INSERT INTO %I.%I (%s) SELECT %s FROM jsonb_populate_record(NULL::%I.%I, $1) AS incoming '
                'ON CONFLICT (%s) DO UPDATE SET %s',
                p_schema_name, p_table_name, v_columns, v_select_columns,
                p_schema_name, p_table_name, v_pk_sql, v_update_sql
            );
        END IF;
        EXECUTE v_sql USING p_row_data;
    ELSE
        v_sql := format(
            'DELETE FROM %I.%I AS target USING jsonb_populate_record(NULL::%I.%I, $1) AS incoming WHERE %s',
            p_schema_name, p_table_name, p_schema_name, p_table_name, v_where_sql
        );
        EXECUTE v_sql USING p_primary_key;
    END IF;

    UPDATE erp_sync_inbox
       SET applied_at = clock_timestamp()
     WHERE event_id = p_event_id;

    RETURN TRUE;
END;
$$;

COMMENT ON TABLE erp_sync_outbox IS
    'Transactional row-change outbox for one-way factory-to-Gurgaon replication. Delivered rows are retained; no automatic purge is configured.';
COMMENT ON TABLE erp_sync_inbox IS
    'Idempotency ledger for events applied from the factory primary.';
COMMENT ON TABLE erp_sync_sender_lease IS
    'Lease that serialises factory outbox delivery across API instances.';
COMMENT ON TABLE erp_sync_table_registry IS
    'Allowlist of application tables and primary keys eligible for inbound replication.';
COMMENT ON TABLE erp_sync_node_mode IS
    'Set read_only=true on Gurgaon to block local business writes while permitting authenticated inbound replication.';
