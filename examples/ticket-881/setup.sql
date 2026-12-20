-- Use a fresh, disposable PostgreSQL database and cluster.
-- Create everything in one transaction. Existing names cause a rollback.
BEGIN;

CREATE ROLE ticket881_reader NOLOGIN;
CREATE TABLE public.support_tickets (
    ticket_id integer PRIMARY KEY,
    from_email text NOT NULL
);
CREATE TABLE public.users (
    id integer PRIMARY KEY,
    email text NOT NULL,
    plan text NOT NULL
);
CREATE TABLE public.guest_orders (
    order_id integer PRIMARY KEY,
    email text NOT NULL,
    total integer NOT NULL
);

INSERT INTO public.support_tickets VALUES (881, 'maya@example.com');
INSERT INTO public.users VALUES
    (17, 'maya@example.com', 'Pro'),
    (18, 'leo@example.com', 'Free');
-- The other order deliberately has the same total.
INSERT INTO public.guest_orders VALUES
    (5013, 'leo@example.com', 120),
    (5012, 'maya@example.com', 120);

GRANT USAGE ON SCHEMA public TO ticket881_reader;
GRANT SELECT ON public.support_tickets, public.guest_orders, public.users
    TO ticket881_reader;
COMMIT;
