*"* use this source file for your ABAP unit test classes

"! The registry table is replaced by a double; the self-test server answers
CLASS ltc_tunnel DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL HARMLESS.

  PRIVATE SECTION.
    CLASS-DATA environment TYPE REF TO if_osql_test_environment.

    DATA request TYPE zxmcp_a_request.

    CLASS-METHODS class_setup.
    CLASS-METHODS class_teardown.
    "! A correct call of the tool echo of the self-test server
    METHODS setup.

    METHODS answers_registered_server FOR TESTING RAISING cx_static_check.
    METHODS accepts_upper_case_address FOR TESTING RAISING cx_static_check.
    METHODS answers_unknown_server FOR TESTING RAISING cx_static_check.
    METHODS passes_headers FOR TESTING RAISING cx_static_check.
    METHODS answers_empty_request FOR TESTING RAISING cx_static_check.

ENDCLASS.


CLASS ltc_tunnel IMPLEMENTATION.

  METHOD class_setup.
    environment = cl_osql_test_environment=>create( VALUE #( ( 'ZXMCP_SERVER' ) ) ).
  ENDMETHOD.

  METHOD class_teardown.
    environment->destroy( ).
  ENDMETHOD.

  METHOD setup.
    environment->clear_doubles( ).
    NEW zcl_xmcp_selftest_install( )->run( ).
    request = VALUE #(
        area            = `xmcp`
        server          = `selftest`
        protocolversion = `2026-07-28`
        method          = `tools/call`
        name            = `echo`
        body            = `{"jsonrpc":"2.0","id":1,"method":"tools/call","params":{"name":"echo","arguments":{"text":"hello"},` &&
                          `"_meta":{"io.modelcontextprotocol/protocolVersion":"2026-07-28","io.modelcontextprotocol/clientCapabilities":{}}}}` ).
  ENDMETHOD.

  METHOD answers_registered_server.
    DATA(answer) = zcl_xmcp_rap_tunnel=>call( request ).

    cl_abap_unit_assert=>assert_equals( exp = 200
                                        act = answer-status ).
    cl_abap_unit_assert=>assert_equals( exp = `application/json`
                                        act = answer-contenttype ).
    cl_abap_unit_assert=>assert_equals(
        exp = `{"jsonrpc":"2.0","id":1,"result":{"resultType":"complete","content":[{"type":"text","text":"hello"}],"isError":false}}`
        act = answer-body ).
  ENDMETHOD.

  METHOD accepts_upper_case_address.
    request-area = `XMCP`.
    request-server = `SELFTEST`.

    cl_abap_unit_assert=>assert_equals( exp = 200
                                        act = zcl_xmcp_rap_tunnel=>call( request )-status ).
  ENDMETHOD.

  METHOD answers_unknown_server.
    request-server = `nobody`.

    DATA(answer) = zcl_xmcp_rap_tunnel=>call( request ).

    cl_abap_unit_assert=>assert_equals( exp = 404
                                        act = answer-status ).
    cl_abap_unit_assert=>assert_equals(
        exp = `{"jsonrpc":"2.0","id":null,"error":{"code":-32600,"message":"Unknown server: xmcp/nobody"}}`
        act = answer-body ).
  ENDMETHOD.

  METHOD passes_headers.
    " The header names another method than the message: only an endpoint
    " that received the header can refuse the call
    request-method = `tools/list`.

    cl_abap_unit_assert=>assert_equals( exp = 400
                                        act = zcl_xmcp_rap_tunnel=>call( request )-status ).
  ENDMETHOD.

  METHOD answers_empty_request.
    " An address without area and name finds no server, as with every adapter
    DATA(answer) = zcl_xmcp_rap_tunnel=>call( VALUE #( ) ).

    cl_abap_unit_assert=>assert_equals( exp = 404
                                        act = answer-status ).
    cl_abap_unit_assert=>assert_char_cp( exp = `*The path must end with the area and the name of a server*`
                                         act = answer-body ).
  ENDMETHOD.

ENDCLASS.
