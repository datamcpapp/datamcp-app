-- Run once per reader. A normal transaction lets us test table grants.
BEGIN;
SELECT current_user AS reader, tenant, sku, units
FROM public.lab_stock
ORDER BY sku;

DO $$
DECLARE
    own_tenant text;
    peer text;
    expected_units integer;
    expected_ax integer;
    denial text;
BEGIN
    CASE current_user
        WHEN 'stock_north' THEN
            own_tenant := 'north'; peer := 'south';
            expected_units := 12; expected_ax := 7;
        WHEN 'stock_south' THEN
            own_tenant := 'south'; peer := 'north';
            expected_units := 95; expected_ax := 91;
        ELSE RAISE EXCEPTION 'Unexpected role %', current_user;
    END CASE;

    IF session_user <> current_user OR NOT row_security_active('public.lab_stock')
        OR NOT has_table_privilege('public.lab_stock', 'SELECT')
        OR has_table_privilege('public.lab_stock', 'INSERT, UPDATE, DELETE, TRUNCATE')
        OR has_any_column_privilege('public.lab_stock', 'INSERT, UPDATE') THEN
        RAISE EXCEPTION 'Expected a logged-in reader with active RLS and SELECT only';
    END IF;
    IF (SELECT count(*) FROM public.lab_stock) <> 2
        OR (SELECT count(*) FROM public.lab_stock WHERE tenant = own_tenant) <> 2
        OR (SELECT sum(units) FROM public.lab_stock) IS DISTINCT FROM expected_units
        OR (SELECT sum(units) FROM public.lab_stock WHERE sku = 'AX-10')
                IS DISTINCT FROM expected_ax THEN
        RAISE EXCEPTION 'Wrong row count, total or AX-10 quantity';
    END IF;
    RAISE NOTICE 'PASS % sees 2 rows, % units, AX-10 = %', current_user, expected_units, expected_ax;

    IF EXISTS (SELECT 1 FROM public.lab_stock WHERE tenant = peer) THEN
        RAISE EXCEPTION 'Other tenant visible';
    END IF;
    RAISE NOTICE 'PASS explicit filter for % returns 0 rows', peer;

    BEGIN
        UPDATE public.lab_stock SET units = units + 1 WHERE sku = 'AX-10';
        RAISE EXCEPTION 'UPDATE did not raise an error';
    EXCEPTION WHEN insufficient_privilege THEN
        GET STACKED DIAGNOSTICS denial = MESSAGE_TEXT;
        RAISE NOTICE 'PASS UPDATE refused, SQLSTATE % (%)', SQLSTATE, denial;
    END;
END $$;
ROLLBACK;
