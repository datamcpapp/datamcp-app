# Ticket #881 · Which $120 order belongs to the sender?

> I checked out as a guest. It was $120. Can you find my order number?

Two guest orders cost $120. Only **#5012** has the same email address as the sender of ticket **#881**. The other order, **#5013**, is a deliberate false lead. All records are fictional.

## 1. Check the answer with PostgreSQL

With Docker installed, open this directory in a terminal and run the following command.

```sh
sh run.sh
```

[run.sh](./run.sh) uses the official PostgreSQL 17 Alpine image in a disposable container with networking disabled. It loads [setup.sql](./setup.sql), runs [check.sql](./check.sql) and exits. Docker removes the container. No account or credentials are needed.

Expect three `PASS` notices. The reader finds account 17 (Pro) and order 5012, loses access to `users`, and still finds just order 5012. You can inspect the SQL to see why.

```sql
SELECT g.order_id, g.total
FROM support_tickets AS t
JOIN guest_orders AS g ON g.email = t.from_email
WHERE t.ticket_id = 881;
```

PostgreSQL can execute this join. The reader can also request the raw email. The Docker test checks the data and permissions only. The next steps exercise DataMCP's protected query path.

## 2. Prepare a separate protected source

Use a disposable PostgreSQL cluster with an empty database that your DataMCP instance can reach. Never use a shared or production cluster. The setup creates a cluster-wide role and three tables in `public`.

1. Run [setup.sql](./setup.sql) once as the lab administrator. The script creates a read-only group role named `ticket881_reader` with `NOLOGIN`.
2. Use a dedicated, non-owner database login with no other table access. Give it membership in the role with inherited privileges. For a lab login named `lab_reader`, run `GRANT ticket881_reader TO lab_reader;`. Connect DataMCP with that login. Keep administrator credentials out of the client.
3. Sync the schema. As a workspace owner or admin, open **Sources → your PostgreSQL source → Privacy → PII filtering**. Enable filtering and choose **Protected fields and aggregates**.
4. Add the field rules below. Save the policy and connect an authenticated MCP client with a read-only link to this source. You need access to PII filtering and an active trial or plan for the link.

| Table | Tokenize · Email · token group `mail` | Keep |
| --- | --- | --- |
| `support_tickets` | `from_email` | `ticket_id` |
| `users` | `email` | `id`, `plan` |
| `guest_orders` | `email` | `order_id`, `total` |

The group name is shared so identical addresses get the same output token within one context. Use synthetic data only. DataMCP processes the raw values before returning protected results to the client.

## 3. Run the MCP lookups

Send each JSON object as the arguments to the `query` tool. Stay on the same authenticated client, source and link. Start with the ticket.

```json
{
  "sql": "SELECT from_email FROM support_tickets WHERE ticket_id = 881"
}
```

Copy the entire token from the returned row, including the brackets. Check that it appears in `protection.reusableTokens`. Copy `protection.tokenContextId` separately. The dashboard preview uses sample tokens.

Replace `TOKEN` and `CONTEXT` below with those two values. Keep the SQL single quotes. The account check is optional.

```json
{
  "sql": "SELECT id, plan FROM users WHERE email = 'TOKEN'",
  "tokenContextId": "CONTEXT"
}
```

Expect one row with `17` and `Pro`. Now look up the order.

```json
{
  "sql": "SELECT order_id, total FROM guest_orders WHERE email = 'TOKEN'",
  "tokenContextId": "CONTEXT"
}
```

Expect exactly one row with `5012` and `120`. Neither response needs a raw address. If the context expires, start again at the ticket. A new context issues a fresh token.

### Check the boundaries

- Repeat the order lookup with the same token and omit the `tokenContextId` argument. Expect `TOKEN_UNAVAILABLE`.
- Send the direct SQL join from step 1 through the protected `query` tool. Expect `PII_FILTER_DENIED`.
- As the lab administrator, run `REVOKE SELECT ON public.users FROM ticket881_reader;`. Refresh the source permissions and schema, remove the rules for `users`, and save a policy covering just the five fields on the remaining two tables. A stale policy can block the lookup. Start a fresh context and repeat only the ticket and order calls. Expect order 5012 again. Verify the reader cannot select from `users`.

A shared address links the records. Two people may use the same inbox. Follow your support team's identity checks before disclosing order details. When finished, disconnect the test source and retire the disposable lab.
