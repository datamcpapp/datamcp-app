-- Disposable local cluster only. Run with psql -X -v ON_ERROR_STOP=1.
BEGIN;
SET LOCAL search_path = pg_catalog;
DO $$
BEGIN
  IF inet_client_addr() IS NOT NULL OR current_database() <> 'orders_lab' THEN
    RAISE EXCEPTION 'Use the local Unix socket of a disposable orders_lab database';
  END IF;
END $$;

CREATE ROLE demo_reader NOLOGIN;
CREATE SCHEMA demo;
CREATE TABLE demo.orders (id int PRIMARY KEY, email text, total_usd int);
INSERT INTO demo.orders VALUES
  (101, 'maya@example.test', 24),
  (102, 'leo@example.test', 58),
  (103, 'maya@example.test', 36);
CREATE TABLE demo.private_notes (note text);
GRANT USAGE ON SCHEMA demo TO demo_reader;
GRANT SELECT ON demo.orders TO demo_reader;

SET LOCAL ROLE demo_reader;
SELECT current_user, id, email, total_usd FROM demo.orders ORDER BY id;

DO $$
DECLARE
  ids int[];
  usd bigint;
BEGIN
  IF current_user <> 'demo_reader' OR
     (SELECT array_agg(email ORDER BY id) FROM demo.orders)
       IS DISTINCT FROM ARRAY['maya@example.test', 'leo@example.test', 'maya@example.test'] THEN
    RAISE EXCEPTION 'Expected three visible email values as demo_reader';
  END IF;
  BEGIN
    UPDATE demo.orders SET total_usd = 0 WHERE id = 101;
    RAISE EXCEPTION 'Unexpected UPDATE access';
  EXCEPTION WHEN SQLSTATE '42501' THEN
    RAISE NOTICE 'UPDATE denied (%)', SQLSTATE;
  END;
  BEGIN
    PERFORM note FROM demo.private_notes;
    RAISE EXCEPTION 'Unexpected access to private_notes';
  EXCEPTION WHEN SQLSTATE '42501' THEN
    RAISE NOTICE 'Reading private_notes denied (%)', SQLSTATE;
  END;

  -- The result omits email, but the reader still has permission to read it.
  SELECT array_agg(id ORDER BY id), sum(total_usd) INTO STRICT ids, usd
  FROM demo.orders GROUP BY email HAVING count(*) > 1;
  IF ids IS DISTINCT FROM ARRAY[101,103] OR usd IS DISTINCT FROM 60 THEN
    RAISE EXCEPTION 'Expected orders 101 and 103 totaling USD 60';
  END IF;
  RAISE NOTICE 'Matching orders % total USD %', ids, usd;
END $$;

-- Replace direct access with an owner-created view that excludes email.
RESET ROLE;
CREATE VIEW demo.order_totals AS SELECT id, total_usd FROM demo.orders;
REVOKE SELECT ON demo.orders FROM demo_reader;
GRANT SELECT ON demo.order_totals TO demo_reader;

SET LOCAL ROLE demo_reader;
SELECT * FROM demo.order_totals ORDER BY id;
DO $$
BEGIN
  IF (SELECT jsonb_agg(v ORDER BY id) FROM demo.order_totals v)
     IS DISTINCT FROM '[{"id":101,"total_usd":24},
                        {"id":102,"total_usd":58},
                        {"id":103,"total_usd":36}]'::jsonb THEN
    RAISE EXCEPTION 'Expected exactly three orders with only IDs and amounts';
  END IF;
  BEGIN
    PERFORM email FROM demo.orders;
    RAISE EXCEPTION 'Unexpected email access after revoking table access';
  EXCEPTION WHEN SQLSTATE '42501' THEN
    RAISE NOTICE 'Reading email denied (%)', SQLSTATE;
  END;
END $$;
ROLLBACK;

DO $$
BEGIN
  IF to_regrole('demo_reader') IS NOT NULL OR to_regnamespace('demo') IS NOT NULL THEN
    RAISE EXCEPTION 'Rollback did not remove the test role and schema';
  END IF;
  RAISE NOTICE 'PASS. All permission checks passed and the test objects are gone.';
END $$;
