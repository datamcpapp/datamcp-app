# Install datamcp in Cline

Cline connects to a hosted HTTPS endpoint. You do not need to clone this repository or run an MCP server locally.

## Prerequisites

1. Sign in to the [dashboard](https://dashboard.datamcp.app) and choose a workspace with active data access. See [plans and trial eligibility](https://datamcp.app/pricing).
2. Add PostgreSQL 12+, MySQL or OpenAPI, or create an Agent Memory source. For a private database, keep [Local Agent Tunnel](https://datamcp.app/local-agent-tunnel) online on a host that can reach the database. MySQL requires `@datamcp/agent` 0.1.11 or newer for the tunnel.
3. Create a dedicated MCP link for Cline. Start with Read Only on a test source. For PostgreSQL, preview [Source PII rules](https://datamcp.app/pii-protection) on sample rows before saving. Saved rules affect all links on the source.
4. Copy the complete URL from the link setup guide. For the static header setup, use an authorized API key. A workspace key may authorize other links, so keep it private.

The generated URL identifies the MCP link. The API key authenticates the MCP client. Do not use the generic product endpoint in place of the generated link URL.

## Cline CLI

Run Cline's interactive MCP manager:

```bash
cline mcp
```

Then select:

1. **Add server**
2. Server name: `datamcp`
3. Server type: **Remote (HTTP)**
4. Server URL: your generated MCP link URL
5. Authentication: **Static headers**
6. Headers: `Authorization: Bearer YOUR_CLIENT_API_KEY`

Enter the complete generated URL and replace `YOUR_CLIENT_API_KEY` in Cline’s settings. Leave the next header prompt blank to finish. Keep the key out of chat and shell history.

## Manual Cline configuration

For Streamable HTTP, merge the `datamcp` entry into the existing `mcpServers` object. Replace the example URL and key in your private settings file.

```json
{
  "mcpServers": {
    "datamcp": {
      "type": "streamableHttp",
      "url": "PASTE_THE_COMPLETE_GENERATED_MCP_URL",
      "headers": {
        "Authorization": "Bearer YOUR_CLIENT_API_KEY"
      },
      "disabled": false,
      "autoApprove": []
    }
  }
}
```

For Cline CLI, the default global MCP settings file is `~/.cline/data/settings/cline_mcp_settings.json`. In the Cline editor extension, open **MCP Servers → Configure MCP Servers** instead of guessing the settings path.

## Verify the connection

After Cline reports the server as connected:

1. Ask it to list the available database schema, API endpoints, or memory projects.
2. Run one operation allowed by the MCP link.
3. Check a denial using disposable test data. For a read-only database link, ask Cline to read a test table deliberately excluded from the database role and check the denial in [Activity Logs](https://datamcp.app/docs#activity-logs). If Cline skips the tool call, the link policy remains untested.

For setup details and troubleshooting, use https://datamcp.app/docs. Never commit a real API key, MCP link secret, database connection string, or upstream API credential to a repository.

## Cline Marketplace installation test

To test the setup, give Cline this guide and the following request.

> Guide me through adding datamcp as a remote HTTP server in Cline. I’ll enter the generated link URL and client API key directly in the settings. After I confirm the connection, list the tools and run one allowed read on my test source.

The test passes when Cline configures the generated Streamable HTTP link, sends the Bearer header, reports the server as connected, lists its tools, and completes an allowed operation. Revoke the restricted test link after review.
