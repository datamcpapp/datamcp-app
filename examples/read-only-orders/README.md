# Can a read-only PostgreSQL role see customer emails?

Yes, if the role has `SELECT` on the whole table. Try this test on paper first. Which orders share an email, and how much do they total?

| Order | Email | Total |
| --- | --- | ---: |
| 101 | maya@example.test | $24 |
| 102 | leo@example.test | $58 |
| 103 | maya@example.test | $36 |

Orders 101 and 103 share an address and total **$60**. Now cover the email column. You can still count three orders and add up **$118**, but the remaining fields alone cannot tell you which orders share an address.

## Run the checks locally

Use a fresh, disposable **local PostgreSQL cluster** with an empty database named `orders_lab`. Never run this on a shared or production cluster. Roles are cluster-wide. The test needs a local administrator to create a role inside a transaction and roll it back. All data is fictional. No datamcp account, MCP client or API key is required.

From this directory, replace the socket directory and administrator name with the ones from your disposable cluster. Run [read-only-orders.sql](./read-only-orders.sql) in one session.

```sh
psql -X -v ON_ERROR_STOP=1 -h /path/to/local/socket -U lab_owner \
  -d orders_lab -f read-only-orders.sql
```

The script rejects TCP connections and other database names. Expect three permission denials with SQLSTATE `42501` and a final `PASS` after rollback.

| Reader access | Expected result |
| --- | --- |
| Table `SELECT` | The reader sees both addresses across three orders. An update and a read of the private notes table both fail. |
| Group by email and return only IDs and sum | `{101,103}` and `60`. The query leaves out the address, but this role can still request it directly. |
| View access after revoking table access | Only IDs and amounts appear. A direct read of the email column fails. |

The SQL tests PostgreSQL permissions. To compare a different way of preserving matches, [try the interactive demo](https://datamcp.app/pii-protection?utm_source=github&utm_medium=referral&utm_campaign=readonly_orders_v2&utm_content=fixture#demo). Choose **Tokenize**, then **Omit column**. A repeated token reveals a match within the sample. An omitted email leaves no such signal.
