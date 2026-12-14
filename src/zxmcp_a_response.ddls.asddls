@EndUserText.label: 'XMCP: Response of the tunnel'
define abstract entity ZXMCP_A_Response
{
  @EndUserText.label: 'HTTP status of the endpoint'
  Status      : abap.int4;
  @EndUserText.label: 'Content type of the body'
  ContentType : abap.char(100);
  @EndUserText.label: 'MCP message (JSON)'
  Body        : abap.string(0);
}
