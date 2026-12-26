# datamcp

**Hosted MCP for PostgreSQL, MySQL, OpenAPI and shared Agent Memory.**

Connect a database or API once, then give each AI client a separate HTTPS link with its own permissions. A read-only query can still expose personal data.

[Run the local PostgreSQL test](./examples/read-only-orders/) to see why a role that cannot update an order can still read the customer's email. Then [try the same three fictional orders in the interactive demo](https://datamcp.app/pii-protection?utm_source=github&utm_medium=referral&utm_campaign=readonly_orders_v2&utm_content=fixture#demo) to see how a model can match orders without receiving the address.

[Reproduce ticket #881](./examples/ticket-881/). Two guest orders cost $120 each. Find the matching order with PostgreSQL, then repeat the lookup with a protected email token through MCP.

[Test row-level security with two warehouses](./examples/postgres-rls/). One product, two database logins and two stock levels. Check the rows each login can see and verify that both are denied writes.

This repository contains setup instructions for the hosted service. To connect an AI client, copy the complete link URL from the dashboard. You do not need to clone this repository.

- Website: [datamcp.app](https://datamcp.app)
- Dashboard: [dashboard.datamcp.app](https://dashboard.datamcp.app)
- Documentation: [datamcp.app/docs](https://datamcp.app/docs)
- Pricing: [datamcp.app/pricing](https://datamcp.app/pricing)
- Agent Memory: [datamcp.app/mcp-memory-server](https://datamcp.app/mcp-memory-server)
- Machine-readable product summary: [datamcp.app/llms.txt](https://datamcp.app/llms.txt)
- Security model: [SECURITY.md](./SECURITY.md)
- Cline installation instructions: [llms-install.md](./llms-install.md)

## Make a first request

1. Download the [one-route OpenAPI example](https://datamcp.app/examples/datamcp-health.openapi.json). In the [dashboard](https://dashboard.datamcp.app), add an OpenAPI source, upload the file and select **None** for upstream authentication.
2. Verify that the only operation is `GET /health`. Save the source. Activating the MCP link requires a trial or a paid plan.
3. Choose a private GET-only link. Use its setup guide to authenticate the client. The public health endpoint needs no API credentials, but the MCP client still authenticates to datamcp.
4. Ask the client to run `list_api_endpoints` to discover the route. Then run `call_endpoint` once with method `GET` and path `/health`. A healthy service returns HTTP 200 and a body with `status` set to `ok`. Listing the route alone does not contact the API.

See the [Swagger walkthrough](https://datamcp.app/blog/swagger-to-mcp-server) for the prompts and troubleshooting steps.

## When to use datamcp

Use `datamcp` when Cursor, Claude, ChatGPT, VS Code, or another compatible remote MCP client needs controlled access to:

- a PostgreSQL or MySQL database without storing the database connection string in the AI client's configuration
- a REST API described by OpenAPI 3.x, Swagger UI, or Redoc without generating and deploying a separate MCP server
- shared, project-scoped memory that compatible AI clients can search, append to, compact, and use for handoffs
- separate MCP links for different clients or users, each with its own authentication and source permissions.

`datamcp` hosts the MCP transport and control layer. It is not a marketplace for proxying arbitrary third-party MCP servers.

## Supported sources

| Source | Current support |
| --- | --- |
| PostgreSQL | PostgreSQL 12+ through standard PostgreSQL credentials, including providers such as Supabase, Neon, AWS RDS, and Google Cloud SQL |
| MySQL | MySQL through a `mysql://` URL or structured connection fields, with schema discovery and single-statement SQL execution |
| OpenAPI | OpenAPI 3.x JSON or YAML specifications and supported Swagger UI or Redoc documentation pages |
| Agent Memory | Hosted, project-scoped memory with structured append-only entries, filtered full-text search, canonical Rules and Project Summary, and compact handoffs |

MariaDB and other database engines are not currently supported.

## Private databases and personal data

For direct database connections, datamcp stores the encrypted credentials. For a private PostgreSQL or MySQL database, run [Local Agent Tunnel](https://datamcp.app/local-agent-tunnel) on a machine that can reach it. The agent connects outbound and must stay online. MySQL requires `@datamcp/agent` 0.1.11 or newer. The password stays on the agent host. SQL requests and results still pass through datamcp cloud.

Start with a database role that can read only the necessary tables and columns. Exclude any field that must stay inside the network at the database level.

- On a PostgreSQL test source, preview **Source PII** before saving. Keep, tokenize, redact or omit a column. Protected mode restricts queries to reads and limits filters on protected columns. Saved rules apply to all links on that source.
- For MySQL, restrict columns with grants or a view. Compatible mode provides best-effort scanning. The PostgreSQL Protected mode and dashboard preview steps do not apply to MySQL.
- For OpenAPI, limit response fields at the upstream API. Database column rules do not filter API responses or Agent Memory entries.

See the [PII test with fictional support tickets](https://datamcp.app/blog/postgres-mcp-pii-masking) for expected results and a forbidden filter.

## PostgreSQL MCP

PostgreSQL connections expose schema and query tools through a hosted MCP endpoint.

- Read Only permits `SELECT`.
- Read and write permits `SELECT`, `INSERT`, `UPDATE`, and `DELETE`, but not DDL.
- Full access remains bounded by the database role, link policy and source restrictions.
- Custom permissions can restrict operations by table.
- PostgreSQL query activity and permission denials are available for review.
- Direct connection credentials are encrypted at rest with AES-256-GCM.

Product overview: [PostgreSQL MCP server](https://datamcp.app/postgresql-mcp-server)

## MySQL MCP

MySQL connections expose schema context and single-statement SQL execution through a hosted MCP endpoint.

- Schema discovery covers tables and views, columns, primary keys, foreign keys, and indexes.
- MCP link policy narrows allowed operations and remains bounded by the effective MySQL grants.
- MySQL query execution and denied operations use the database activity path.
- The client uses the MCP URL and its own authentication. Keep the MySQL password out of the client.

Product overview: [MySQL MCP server](https://datamcp.app/mysql-mcp-server)

Practical MySQL resources:

- [MySQL AI access security kit](https://datamcp.app/resources/mysql-ai-access-security-kit) · a downloadable SQL template for a host-scoped account, TLS, explicit table grants, effective-account checks, denial tests, and emergency revocation.
- [Connect MySQL to Cursor with MCP](https://datamcp.app/blog/connect-mysql-to-cursor-mcp) · restricted-user setup, MCP configuration, and allowed/denied verification.
- [MySQL MCP server comparison](https://datamcp.app/blog/best-mysql-mcp-servers-2026) · local, self-hosted, multi-engine, and hosted deployment options with ownership disclosure.

## OpenAPI and Swagger MCP

OpenAPI connections expose four MCP tools.

- `list_api_endpoints`
- `get_endpoint_details`
- `get_api_schema`
- `call_endpoint`

In the first-source wizard, choose None, an API key header or a Bearer token. For authenticated APIs, datamcp stores the upstream credential on the connection and adds it to approved calls.

Read Only links permit `GET` and `HEAD` while blocking `POST`, `PUT`, `PATCH`, and `DELETE`. Individual operations can also be hidden from discovery and execution.

OpenAPI endpoint calls do not currently appear in the `datamcp` activity log. Use upstream API or infrastructure logs for those calls.

Product overview: [OpenAPI to MCP](https://datamcp.app/openapi-to-mcp)

## Agent Memory MCP

Agent Memory provides a hosted shared project record for compatible AI clients such as Cursor, Claude, Codex, ChatGPT, and VS Code.

- One memory source can contain separate projects for repositories, products, clients, or workstreams.
- MCP links can be scoped to one project.
- Read Only supports canonical reads, search, entry retrieval, and handoffs.
- Read & Append adds session registration, structured entries, compaction, and canonical change proposals.
- Full Access can apply canonical Rules or Project Summary changes directly for an owner/admin API key user.
- Work-log entries are append-only. Compaction can archive entries from default results without deleting them.
- Search uses PostgreSQL full-text search and filters, not vector embeddings or semantic recall.
- The AI client must explicitly call memory tools. `datamcp` does not automatically write after every task.

Product overview: [Hosted MCP Memory Server](https://datamcp.app/mcp-memory-server)

## Authentication and permissions

Two separate security boundaries are involved:

1. The MCP client authenticates to `datamcp` with an API key or OAuth 2.0 with PKCE.
2. `datamcp` uses the connection credential to access PostgreSQL, MySQL, or an upstream REST API. Agent Memory uses hosted project storage instead of an external source credential.

A workspace key can authorize multiple links. Keep it in private client settings and out of Git, issue reports and chat. Authentication identifies the MCP client. The MCP link then narrows the operations available to that client. Backend database grants or upstream API authorization remain an independent boundary.

Gateway overview: [MCP gateway](https://datamcp.app/mcp-gateway)

## Compatible clients

Remote MCP endpoints can be configured in clients that support the required remote MCP transport and authentication flow, including:

- Cursor
- Claude
- ChatGPT
- VS Code

Setup guides: [Cursor](https://datamcp.app/integrations/cursor), [Claude](https://datamcp.app/integrations/claude), [ChatGPT](https://datamcp.app/integrations/chatgpt), and [VS Code](https://datamcp.app/integrations/vscode).

## Plans

| Plan | Monthly | Annual, paid upfront | Sources | MCP links | Members including owner | Agent Memory |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Developer | $29 | $228 | 3 | 5 | 3 | 10 MB |
| Team | $79 | $708 | 10 | 25 | 10 | 100 MB |

Both plans include 30 days of activity history and Local Agent access. Team includes one PostgreSQL database monitor. Eligible users can start one 14-day trial across all plans and workspaces, without a card. The plan stops after 14 days unless you add one. If you add a card, check the first charge date and amount in Billing and cancel before that date to avoid a charge.

See [current pricing](https://datamcp.app/pricing) for details. Existing customers should check their workspace billing terms.

## Current limitations

`datamcp` does not currently offer:

- MariaDB and database engines other than PostgreSQL and MySQL
- a self-hosted or on-premise edition
- SSO or SAML
- upstream OAuth authorization flows or automatic upstream token refresh
- activity logging for OpenAPI endpoint calls
- published SOC 2, HIPAA, or ISO 27001 certification claims
- a published uptime SLA.

## Canonical metadata

- Brand spelling: `datamcp`
- Category: hosted Model Context Protocol gateway
- Supported source types: PostgreSQL 12+, MySQL, OpenAPI 3.x and Swagger APIs, and Agent Memory
- Website: `https://datamcp.app`
- Base MCP transport endpoint for registry metadata: `https://api.datamcp.app/api/mcp` (not a client-ready MCP link; configure AI clients with the generated per-link URL from the dashboard)
- Official MCP Registry package: `io.github.mironovisa/datamcp`
- Cline Marketplace icon: [`assets/datamcp-cline.png`](./assets/datamcp-cline.png) (`400×400` PNG)

Public product claims are reviewed against the current application behavior before publication.

## Registry and ecosystem profiles

Use the same package identity, `io.github.mironovisa/datamcp`, when comparing directory entries. A directory may display a base transport URL. Copy the complete URL from your link's setup guide when configuring a client.

- [Official MCP Registry](https://registry.modelcontextprotocol.io/?q=io.github.mironovisa%2Fdatamcp)
- [Glama](https://glama.ai/mcp/connectors/io.github.mironovisa/datamcp)
- [MCPServers.org](https://mcpservers.org/servers/datamcp-app-docs)
- [MCP Central](https://mcpcentral.io/servers/io.github.mironovisa/datamcp)
- [MCP Server Hub for the gateway](https://mcpserver.dev/s/datamcp-hosted-mcp-gateway_xap6f5n)
- [MCP Server Hub for Agent Memory](https://mcpserver.dev/s/datamcp-agent-memory-hosted-mcp-memory-server_hheh4uv)

The [Cline MCP Marketplace submission](https://github.com/cline/mcp-marketplace/issues/2097) is open. Use the [manual Cline setup](./llms-install.md) to connect directly.

## Contact and contributions

- Email: [hello@datamcp.app](mailto:hello@datamcp.app)
- Bug reports and feature requests: [GitHub Issues](https://github.com/datamcpapp/datamcp-app/issues)
- Contribution guide: [CONTRIBUTING.md](./CONTRIBUTING.md)
