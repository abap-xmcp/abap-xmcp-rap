@EndUserText.label: 'XMCP: Request of the tunnel'
define abstract entity ZXMCP_A_Request
{
  @EndUserText.label: 'Area of the server'
  Area            : abap.char(30);
  @EndUserText.label: 'Name of the server'
  Server          : abap.char(30);
  @EndUserText.label: 'Header MCP-Protocol-Version'
  ProtocolVersion : abap.char(20);
  @EndUserText.label: 'Header Mcp-Method'
  Method          : abap.char(60);
  @EndUserText.label: 'Header Mcp-Name'
  Name            : abap.string(0);
  @EndUserText.label: 'MCP message (JSON)'
  Body            : abap.string(0);
}
