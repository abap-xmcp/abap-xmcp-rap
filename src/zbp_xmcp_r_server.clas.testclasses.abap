*"* use this source file for your ABAP unit test classes

"! The behaviour is called with EML, so the handlers run inside the RAP
"! framework. The registry table is replaced by a double.
CLASS ltc_behavior DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL HARMLESS.

  PRIVATE SECTION.
    CLASS-DATA environment TYPE REF TO if_osql_test_environment.

    CLASS-METHODS class_setup.
    CLASS-METHODS class_teardown.
    METHODS setup.
    METHODS teardown.

    "! A correct call of the tool echo of the self-test server
    METHODS echo_request
      RETURNING VALUE(result) TYPE zxmcp_a_request.

    METHODS action_returns_answer FOR TESTING RAISING cx_static_check.
    METHODS action_returns_refusal FOR TESTING RAISING cx_static_check.
    METHODS action_answers_each_call FOR TESTING RAISING cx_static_check.
    METHODS reads_registered_server FOR TESTING RAISING cx_static_check.
    METHODS read_fails_for_unknown_server FOR TESTING RAISING cx_static_check.

ENDCLASS.


CLASS ltc_behavior IMPLEMENTATION.

  METHOD class_setup.
    environment = cl_osql_test_environment=>create( VALUE #( ( 'ZXMCP_SERVER' ) ) ).
  ENDMETHOD.

  METHOD class_teardown.
    environment->destroy( ).
  ENDMETHOD.

  METHOD setup.
    environment->clear_doubles( ).
    NEW zcl_xmcp_selftest_install( )->run( ).
  ENDMETHOD.

  METHOD teardown.
    ROLLBACK ENTITIES.
  ENDMETHOD.

  METHOD echo_request.
    result = VALUE #(
        area            = `xmcp`
        server          = `selftest`
        protocolversion = `2026-07-28`
        method          = `tools/call`
        name            = `echo`
        body            = `{"jsonrpc":"2.0","id":1,"method":"tools/call","params":{"name":"echo","arguments":{"text":"hello"},` &&
                          `"_meta":{"io.modelcontextprotocol/protocolVersion":"2026-07-28","io.modelcontextprotocol/clientCapabilities":{}}}}` ).
  ENDMETHOD.

  METHOD action_returns_answer.
    MODIFY ENTITIES OF zxmcp_r_server
           ENTITY server
           EXECUTE call FROM VALUE #( ( %cid   = `C1`
                                        %param = echo_request( ) ) )
           RESULT DATA(answers)
           FAILED DATA(failed)
           REPORTED DATA(reported).

    cl_abap_unit_assert=>assert_initial( failed ).
    cl_abap_unit_assert=>assert_initial( reported ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = lines( answers ) ).
    cl_abap_unit_assert=>assert_equals( exp = `C1`
                                        act = answers[ 1 ]-%cid ).
    cl_abap_unit_assert=>assert_equals( exp = 200
                                        act = answers[ 1 ]-%param-status ).
    cl_abap_unit_assert=>assert_equals(
        exp = `{"jsonrpc":"2.0","id":1,"result":{"resultType":"complete","content":[{"type":"text","text":"hello"}],"isError":false}}`
        act = answers[ 1 ]-%param-body ).
  ENDMETHOD.

  METHOD action_returns_refusal.
    " A refusal of the endpoint is an answer of the action, not a failure
    DATA(request) = echo_request( ).
    request-server = `nobody`.

    MODIFY ENTITIES OF zxmcp_r_server
           ENTITY server
           EXECUTE call FROM VALUE #( ( %cid   = `C1`
                                        %param = request ) )
           RESULT DATA(answers)
           FAILED DATA(failed).

    cl_abap_unit_assert=>assert_initial( failed ).
    cl_abap_unit_assert=>assert_equals( exp = 404
                                        act = answers[ 1 ]-%param-status ).
  ENDMETHOD.

  METHOD action_answers_each_call.
    DATA(unknown) = echo_request( ).
    unknown-server = `nobody`.

    MODIFY ENTITIES OF zxmcp_r_server
           ENTITY server
           EXECUTE call FROM VALUE #( ( %cid   = `KNOWN`
                                        %param = echo_request( ) )
                                      ( %cid   = `UNKNOWN`
                                        %param = unknown ) )
           RESULT DATA(answers).

    cl_abap_unit_assert=>assert_equals( exp = 2
                                        act = lines( answers ) ).
    cl_abap_unit_assert=>assert_equals( exp = 200
                                        act = answers[ KEY cid COMPONENTS %cid = `KNOWN` ]-%param-status ).
    cl_abap_unit_assert=>assert_equals( exp = 404
                                        act = answers[ KEY cid COMPONENTS %cid = `UNKNOWN` ]-%param-status ).
  ENDMETHOD.

  METHOD reads_registered_server.
    DATA(entries) = zcl_xmcp_registry=>entries( ).
    cl_abap_unit_assert=>assert_not_initial( entries ).
    ASSIGN entries[ 1 ] TO FIELD-SYMBOL(<entry>).

    READ ENTITIES OF zxmcp_r_server
         ENTITY server
         ALL FIELDS WITH VALUE #( ( area = <entry>-area
                                    name = <entry>-name ) )
         RESULT DATA(servers)
         FAILED DATA(failed).

    cl_abap_unit_assert=>assert_initial( failed ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = lines( servers ) ).
    cl_abap_unit_assert=>assert_equals( exp = <entry>-class_name
                                        act = servers[ 1 ]-classname ).
    cl_abap_unit_assert=>assert_equals( exp = <entry>-description
                                        act = servers[ 1 ]-description ).
  ENDMETHOD.

  METHOD read_fails_for_unknown_server.
    READ ENTITIES OF zxmcp_r_server
         ENTITY server
         ALL FIELDS WITH VALUE #( ( area = 'NOBODY'
                                    name = 'NOBODY' ) )
         RESULT DATA(servers)
         FAILED DATA(failed).

    cl_abap_unit_assert=>assert_initial( servers ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = lines( failed-server ) ).
    cl_abap_unit_assert=>assert_equals( exp = if_abap_behv=>cause-not_found
                                        act = failed-server[ 1 ]-%fail-cause ).
  ENDMETHOD.

ENDCLASS.
