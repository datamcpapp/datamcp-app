-- PostgreSQL baseline only. Run after setup.sql in the same disposable lab.
-- Roll back the permission change so readers can test either access pattern.
BEGIN;
SET LOCAL search_path = pg_catalog, public;
SET LOCAL ROLE ticket881_reader;

DO $$
DECLARE
    match record;
BEGIN
    IF (SELECT count(*) FROM public.guest_orders WHERE total = 120) <> 2 THEN
        RAISE EXCEPTION 'The price must leave two candidates';
    END IF;
    IF NOT has_column_privilege(current_user, 'public.guest_orders', 'email', 'SELECT')
        OR has_table_privilege(current_user, 'public.guest_orders', 'UPDATE') THEN
        RAISE EXCEPTION 'Expected read-only table access including email';
    END IF;

    SELECT u.id, u.plan, g.order_id, g.total INTO STRICT match
    FROM public.support_tickets AS t
    JOIN public.users AS u ON u.email = t.from_email
    JOIN public.guest_orders AS g ON g.email = t.from_email
    WHERE t.ticket_id = 881;

    IF (match.id, match.plan, match.order_id, match.total)
        IS DISTINCT FROM (17, 'Pro'::text, 5012, 120) THEN
        RAISE EXCEPTION 'Unexpected account or order';
    END IF;
    RAISE NOTICE 'PASS two $120 orders, ticket 881 matches account 17 (Pro) and order 5012';
END $$;

RESET ROLE;
REVOKE SELECT ON public.users FROM ticket881_reader;
SET LOCAL ROLE ticket881_reader;

DO $$
DECLARE
    match record;
BEGIN
    BEGIN
        PERFORM id FROM public.users;
        RAISE EXCEPTION 'Reader still has access to users';
    EXCEPTION WHEN insufficient_privilege THEN
        RAISE NOTICE 'PASS access to users denied';
    END;

    SELECT g.order_id, g.total INTO STRICT match
    FROM public.support_tickets AS t
    JOIN public.guest_orders AS g ON g.email = t.from_email
    WHERE t.ticket_id = 881;

    IF (match.order_id, match.total) IS DISTINCT FROM (5012, 120) THEN
        RAISE EXCEPTION 'Unexpected order without users';
    END IF;
    RAISE NOTICE 'PASS ticket 881 still matches only order 5012 ($120)';
END $$;
ROLLBACK;
