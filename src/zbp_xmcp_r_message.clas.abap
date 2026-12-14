"! <p class="shorttext synchronized" lang="en">XMCP: Behaviour of the MCP message</p>
"! Second way through the RAP tunnel, beside the action Call of
"! ZXMCP_R_Server: the endpoint runs in the save phase, so a tool may change
"! database tables. See {@link zcl_xmcp_rap_messages}.
CLASS zbp_xmcp_r_message DEFINITION
  PUBLIC
  ABSTRACT
  FINAL
  FOR BEHAVIOR OF zxmcp_r_message.

ENDCLASS.


CLASS zbp_xmcp_r_message IMPLEMENTATION.
ENDCLASS.

