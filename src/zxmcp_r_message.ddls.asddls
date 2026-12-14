@EndUserText.label: 'XMCP: MCP message and its answer'
@ObjectModel.query.implementedBy: 'ABAP:ZCL_XMCP_RAP_MESSAGES'
define root custom entity ZXMCP_R_Message
{
      @EndUserText.label: 'Message ID'
  key MessageId       : abap.char(32);
      @EndUserText.label: 'Area'
      Area            : abap.char(30);
      @EndUserText.label: 'Server'
      Server          : abap.char(30);
      @EndUserText.label: 'Header MCP-Protocol-Version'
      ProtocolVersion : abap.char(20);
      @EndUserText.label: 'Header Mcp-Method'
      Method          : abap.char(60);
      @EndUserText.label: 'Header Mcp-Name'
      Name            : abap.string(0);
      @EndUserText.label: 'Body of the request'
      Body            : abap.string(0);
      @EndUserText.label: 'HTTP status of the answer'
      Status          : abap.int4;
      @EndUserText.label: 'Content type of the answer'
      ContentType     : abap.char(100);
      @EndUserText.label: 'Body of the answer'
      ResponseBody    : abap.string(0);
}
