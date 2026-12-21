-- Use an empty, disposable PostgreSQL cluster. Both roles are cluster-wide.
BEGIN;
CREATE ROLE stock_north LOGIN NOSUPERUSER NOBYPASSRLS;
CREATE ROLE stock_south LOGIN NOSUPERUSER NOBYPASSRLS;

CREATE TABLE public.lab_stock (
    tenant text NOT NULL,
    sku text NOT NULL,
    units integer NOT NULL CHECK (units >= 0),
    PRIMARY KEY (tenant, sku)
);
INSERT INTO public.lab_stock (tenant, sku, units) VALUES
    ('north', 'AX-10', 7),
    ('north', 'BX-70', 5),
    ('south', 'AX-10', 91),
    ('south', 'CX-20', 4);

ALTER TABLE public.lab_stock ENABLE ROW LEVEL SECURITY;
CREATE POLICY north_only ON public.lab_stock
    FOR SELECT TO stock_north USING (tenant = 'north');
CREATE POLICY south_only ON public.lab_stock
    FOR SELECT TO stock_south USING (tenant = 'south');

REVOKE ALL ON TABLE public.lab_stock FROM PUBLIC;
GRANT USAGE ON SCHEMA public TO stock_north, stock_south;
GRANT SELECT ON TABLE public.lab_stock TO stock_north, stock_south;
COMMIT;
