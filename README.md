# abap-xmcp-rap

Package `ZXMCP_RAP` of **XMCP**, a framework for writing
[Model Context Protocol](https://modelcontextprotocol.io) servers in ABAP
(MCP revision `2026-07-28`).

The RAP tunnel: the OData V4 Web API `ZXMCP_TUNNEL_O4`, through which a UI5 application
calls the registered servers. It is meant for UI5 callers and the admin application, not
for MCP clients; those use `abap-xmcp-http` or `abap-xmcp-icf`.

ABAP for Cloud Development. Needs `abap-xmcp-core`.

## Main repository

Overview of all packages and the order of installation:
[abap-xmcp-core](https://github.com/abap-xmcp/abap-xmcp-core).

## Status

Early development; names and interfaces can still change.
No licence has been chosen yet.
