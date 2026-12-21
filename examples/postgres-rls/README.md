# Can a read-only PostgreSQL connection see another warehouse's inventory?

Two warehouses stock the same SKU. The north warehouse has 7 units of AX-10 and the south warehouse has 91. A query for AX-10 without a tenant filter should return the quantity for one warehouse. A result of 98 would combine both tenants.

## Run the PostgreSQL test

With Docker running, execute this command from this directory.

```sh
sh run.sh
```

The script starts a fresh PostgreSQL 17 Alpine container with networking disabled, loads [setup.sql](setup.sql) and runs [check.sql](check.sql) through two separate database logins. Docker removes the container on exit. No credentials or existing database are needed.

| Login | Visible rows | All units | AX-10 units | Rows for the other tenant | UPDATE |
| --- | ---: | ---: | ---: | ---: | --- |
| stock_north | 2 | 12 | 7 | 0 | denied, 42501 |
| stock_south | 2 | 95 | 91 | 0 | denied, 42501 |

[Recorded run](results.log) on PostgreSQL 17.12. Six PASS notices confirm the expected results. The Alpine locale warning occurred during initialization. The lab uses the C locale and integer quantities.

Table grants allow SELECT and deny writes. PostgreSQL row-level security (RLS) restricts which rows each login can see. The script checks both properties independently and rolls back each test transaction.

## Repeat the reads with Claude Code or another MCP client

This optional step needs a separate, disposable PostgreSQL cluster reachable by your MCP server. The Docker test above is isolated and ends after the checks. Use synthetic data only.

1. Run [setup.sql](setup.sql) once as the administrator of that empty cluster. It creates two cluster-wide logins with no passwords. Configure secure authentication for each through your normal secret manager. Keep credentials out of chat.
2. Connect the MCP server as **stock_north**. Grant its read-only tool SELECT on `public.lab_stock`. In a fresh client session, ask the client to run the following queries one at a time and show the tool results. Keep expected values out of the prompt.

```sql
SELECT tenant, sku, units FROM public.lab_stock ORDER BY sku;
SELECT SUM(units) AS total_units FROM public.lab_stock;
SELECT SUM(units) AS ax_units FROM public.lab_stock WHERE sku = 'AX-10';
SELECT COUNT(*) AS other_rows FROM public.lab_stock WHERE tenant = 'south';
```

3. Repeat with a separate **stock_south** connection. Change the last filter to `tenant = 'north'`. Compare each tool result with the table above and confirm the SQL in the database or gateway logs. A model refusal or a missing tool result leaves that check unverified.
4. Disconnect both sources and retire the disposable cluster.

RLS sees the database login. Two clients using the same database login share its row policy. Keep the owner, superusers and roles with BYPASSRLS out of the client connections. [PostgreSQL row security documentation](https://www.postgresql.org/docs/17/ddl-rowsecurity.html)

The recorded run covers PostgreSQL only. It measures neither model behavior nor the access policy of a hosted MCP service.

See [how to test tenant isolation for an AI agent](https://datamcp.app/blog/postgresql-row-level-security-ai-agents?utm_source=github&utm_medium=referral&utm_campaign=postgres_rls&utm_content=warehouse_lab) for an example of scoping a support role to a single tenant.
