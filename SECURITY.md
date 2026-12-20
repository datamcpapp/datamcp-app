# datamcp security model

`datamcp` provides hosted Model Context Protocol endpoints for PostgreSQL 12+, MySQL, OpenAPI and Swagger APIs, and Agent Memory. This document describes the product's current security boundaries and the controls users should combine with them.

## Separate authentication boundaries

There are two independent credential boundaries:

1. An MCP client authenticates to `datamcp` with an API key or OAuth 2.0 with PKCE.
2. For direct connections, `datamcp` uses the database or API credential stored on the connection. For a private database, Local Agent uses the password on the agent machine. Agent Memory uses hosted project storage.

Keep database passwords and upstream API credentials out of AI clients. Database grants and upstream API authorization still apply.

## Scoped MCP links

Each generated MCP link has its own client authentication and source-specific permission policy.

For PostgreSQL and MySQL connections:

- Read Only permits `SELECT`.
- Read and write permits `SELECT`, `INSERT`, `UPDATE`, and `DELETE`.
- Full access remains bounded by the database account and source restrictions.
- Custom permissions can narrow operations by table.

For OpenAPI connections:

- Read Only permits `GET` and `HEAD` while blocking `POST`, `PUT`, `PATCH`, and `DELETE`.
- Individual operations can be hidden from discovery and execution.
- An allowed `GET` is not guaranteed to be side-effect-free or non-sensitive. API semantics and API-side authorization remain the API owner's responsibility.

For Agent Memory sources:

- Read Only permits project listing, canonical Rules and Project Summary reads, search, entry retrieval, and handoff context.
- Read & Append adds sessions, structured append-only entries, compaction, and canonical change proposals.
- Full Access may expose direct canonical changes to an owner/admin API key user.
- An MCP link can be scoped to one memory project and revoked independently.
- Memory entries and summaries are untrusted project content until reviewed. Canonical Rules and Project Summary use a separate review boundary.

## Database results and personal data

A read-only query can still return customer email addresses. Restrict access in the database first. [Source PII](https://datamcp.app/pii-protection) lets you keep, tokenize, redact or omit columns. On a PostgreSQL test source, preview the result before saving. Saved rules apply to every MCP link on that source.

- **PostgreSQL Protected mode** runs read-only queries and restricts filters on protected values. Every column is protected unless you explicitly mark it Keep.
- **Compatible mode** on PostgreSQL and MySQL applies column rules and scans for common patterns. The scanner can miss sensitive text.

The datamcp cloud processes the original results before returning filtered data to the client, including when you use Local Agent. OpenAPI and Agent Memory do not use these column rules.

## Credential storage

For direct connections, `datamcp` encrypts PostgreSQL and MySQL credentials at rest with AES-256-GCM. Use dedicated least-privilege database accounts, require provider-appropriate TLS, and avoid owner, administrator, or `root` accounts.

For private PostgreSQL or MySQL, [Local Agent Tunnel](https://datamcp.app/local-agent-tunnel) connects outbound over HTTPS. The password stays on the agent machine. SQL requests and results pass through the datamcp cloud. MySQL requires `@datamcp/agent` 0.1.11 or newer.

For OpenAPI connections, `datamcp` can store an API key, a pre-issued Bearer token, HTTP Basic credentials, or custom headers and inject them into approved upstream calls. It does not currently perform upstream OAuth authorization flows or automatic upstream token refresh.

## Revocation

Revoke an MCP link to stop access through that URL. Check other links separately. A workspace key may authorize more than one link. Inactive links are excluded from authenticated lookup.

Rotate the source credential separately when the database or upstream API credential itself may be compromised.

## Activity review

In [Activity Logs](https://datamcp.app/docs#activity-logs), review PostgreSQL and MySQL queries and denied database operations made through MCP. You can download the visible page as CSV or JSON.

OpenAPI endpoint calls do not currently appear in the `datamcp` activity log. Use upstream API gateway, application, or infrastructure logs for those calls.

## Deployment boundaries

`datamcp` is a hosted service. It does not currently offer a self-hosted or on-premise edition, SSO or SAML, a published uptime SLA, or published SOC 2, HIPAA, or ISO 27001 certification claims.

## Recommended rollout

1. Create a dedicated least-privilege source credential.
2. Start with a Read Only MCP link.
3. Test both an allowed action and a denied action.
4. Grant writes or additional tables only when the workflow requires them.
5. Review database activity and rotate or revoke credentials when access changes.

## Reporting a security issue

Report security issues privately to [hello@datamcp.app](mailto:hello@datamcp.app). Do not include production credentials, API keys, database passwords, or sensitive customer data in the initial report.
