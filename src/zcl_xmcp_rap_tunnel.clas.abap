"! <p class="shorttext synchronized" lang="en">XMCP: Tunnel for an MCP message in a RAP action</p>
"! Adapter for a RAP action: copies the parameter of the action into the
"! plain structure of the core and the answer back. The call is always a
"! POST; a refusal of the endpoint is returned as status and body like
"! every other answer, never as an error of the action.
CLASS zcl_xmcp_rap_tunnel DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    "! Passes the message to the registered server and returns its answer
    "! @parameter request | Server address, the MCP headers and the message
    "! @parameter result | Status, content type and body of the answer
    CLASS-METHODS call
      IMPORTING request       TYPE zxmcp_a_request
      RETURNING VALUE(result) TYPE zxmcp_a_response.

  PRIVATE SECTION.
    CLASS-METHODS headers_of
      IMPORTING request       TYPE zxmcp_a_request
      RETURNING VALUE(result) TYPE zif_xmcp_protocol=>ty_headers.

ENDCLASS.


CLASS zcl_xmcp_rap_tunnel IMPLEMENTATION.

  METHOD call.
    CONSTANTS c_content_type TYPE string VALUE `CONTENT-TYPE` ##NO_TEXT.

    DATA(answer) = zcl_xmcp_endpoint=>handle_registered(
                       VALUE #( method  = `POST`
                                path    = |/{ request-area }/{ request-server }|
                                body    = request-body
                                headers = headers_of( request ) ) ).

    result-status = answer-status.
    result-body = answer-body.
    LOOP AT answer-headers ASSIGNING FIELD-SYMBOL(<header>).
      IF to_upper( <header>-name ) = c_content_type.
        result-contenttype = <header>-value.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.

  METHOD headers_of.
    CONSTANTS c_revision TYPE string VALUE `MCP-Protocol-Version` ##NO_TEXT.
    CONSTANTS c_method TYPE string VALUE `Mcp-Method` ##NO_TEXT.
    CONSTANTS c_name TYPE string VALUE `Mcp-Name` ##NO_TEXT.

    IF request-protocolversion IS NOT INITIAL.
      APPEND VALUE #( name  = c_revision
                      value = request-protocolversion ) TO result.
    ENDIF.
    IF request-method IS NOT INITIAL.
      APPEND VALUE #( name  = c_method
                      value = request-method ) TO result.
    ENDIF.
    IF request-name IS NOT INITIAL.
      APPEND VALUE #( name  = c_name
                      value = request-name ) TO result.
    ENDIF.
  ENDMETHOD.

ENDCLASS.

