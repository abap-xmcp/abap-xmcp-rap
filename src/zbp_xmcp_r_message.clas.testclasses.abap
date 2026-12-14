*"* use this source file for your ABAP unit test classes

"! The behaviour is called with EML: create, commit, read. The registry
"! table is replaced by a double; the self-test server answers.
CLASS ltc_behavior DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL HARMLESS.

  PRIVATE SECTION.
    TYPES ty_id TYPE zcl_xmcp_rap_messages=>ty_id.

    CLASS-DATA environment TYPE REF TO if_osql_test_environment.

    CLASS-METHODS class_setup.
    CLASS-METHODS class_teardown.
    METHODS setup.
    METHODS teardown.

    "! Creates a message for the tool echo of that server, without commit
    "! @parameter result | Key the create handler assigned
    METHODS create_echo_message
      IMPORTING server        TYPE string DEFAULT `selftest`
      RETURNING VALUE(result) TYPE ty_id.

    "! @parameter result | Initial when the read failed
    METHODS read_message
      IMPORTING id            TYPE ty_id
      RETURNING VALUE(result) TYPE zxmcp_r_message.

    METHODS answers_after_save FOR TESTING RAISING cx_static_check.
    METHODS has_no_answer_before_save FOR TESTING RAISING cx_static_check.
    METHODS forgets_message_after_rollback FOR TESTING RAISING cx_static_check.
    METHODS returns_refusal_as_answer FOR TESTING RAISING cx_static_check.
    METHODS answers_each_message FOR TESTING RAISING cx_static_check.
    METHODS read_fails_for_unknown_message FOR TESTING RAISING cx_static_check.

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

  METHOD create_echo_message.
    MODIFY ENTITIES OF zxmcp_r_message
           ENTITY message
           CREATE FIELDS ( area server protocolversion method name body )
           WITH VALUE #( ( %cid            = `C1`
                           area            = `xmcp`
                           server          = server
                           protocolversion = `2026-07-28`
                           method          = `tools/call`
                           name            = `echo`
                           body            = `{"jsonrpc":"2.0","id":1,"method":"tools/call","params":{"name":"echo","arguments":{"text":"hello"},` &&
                                             `"_meta":{"io.modelcontextprotocol/protocolVersion":"2026-07-28","io.modelcontextprotocol/clientCapabilities":{}}}}` ) )
           MAPPED DATA(mapped)
           FAILED DATA(failed).

    cl_abap_unit_assert=>assert_initial( failed ).
    cl_abap_unit_assert=>assert_equals( exp = 1
                                        act = lines( mapped-message ) ).
    result = mapped-message[ 1 ]-messageid.
    cl_abap_unit_assert=>assert_not_initial( result ).
  ENDMETHOD.

  METHOD read_message.
    READ ENTITIES OF zxmcp_r_message
         ENTITY message
         ALL FIELDS WITH VALUE #( ( messageid = id ) )
         RESULT DATA(messages).

    IF messages IS NOT INITIAL.
      result = CORRESPONDING #( messages[ 1 ] ).
    ENDIF.
  ENDMETHOD.

  METHOD answers_after_save.
    DATA(id) = create_echo_message( ).

    COMMIT ENTITIES.

    cl_abap_unit_assert=>assert_subrc( ).
    DATA(message) = read_message( id ).
    cl_abap_unit_assert=>assert_equals( exp = 200
                                        act = message-status ).
    cl_abap_unit_assert=>assert_equals( exp = `application/json`
                                        act = message-contenttype ).
    cl_abap_unit_assert=>assert_equals(
        exp = `{"jsonrpc":"2.0","id":1,"result":{"resultType":"complete","content":[{"type":"text","text":"hello"}],"isError":false}}`
        act = message-responsebody ).
  ENDMETHOD.

  METHOD has_no_answer_before_save.
    " The server is not called before the save phase
    DATA(message) = read_message( create_echo_message( ) ).

    cl_abap_unit_assert=>assert_equals( exp = `selftest`
                                        act = message-server ).
    cl_abap_unit_assert=>assert_initial( message-status ).
    cl_abap_unit_assert=>assert_initial( message-responsebody ).
  ENDMETHOD.

  METHOD forgets_message_after_rollback.
    DATA(id) = create_echo_message( ).

    ROLLBACK ENTITIES.

    cl_abap_unit_assert=>assert_initial( read_message( id ) ).
  ENDMETHOD.

  METHOD returns_refusal_as_answer.
    " A refusal of the endpoint is the answer, not a failed save
    DATA(id) = create_echo_message( `nobody` ).

    COMMIT ENTITIES.

    cl_abap_unit_assert=>assert_subrc( ).
    cl_abap_unit_assert=>assert_equals( exp = 404
                                        act = read_message( id )-status ).
  ENDMETHOD.

  METHOD answers_each_message.
    DATA(known) = create_echo_message( ).
    DATA(unknown) = create_echo_message( `nobody` ).

    COMMIT ENTITIES.

    cl_abap_unit_assert=>assert_subrc( ).
    cl_abap_unit_assert=>assert_differs( exp = known
                                         act = unknown ).
    cl_abap_unit_assert=>assert_equals( exp = 200
                                        act = read_message( known )-status ).
    cl_abap_unit_assert=>assert_equals( exp = 404
                                        act = read_message( unknown )-status ).
  ENDMETHOD.

  METHOD read_fails_for_unknown_message.
    READ ENTITIES OF zxmcp_r_message
         ENTITY message
         ALL FIELDS WITH VALUE #( ( messageid = `NOBODY` ) )
         RESULT DATA(messages)
         FAILED DATA(failed).

    cl_abap_unit_assert=>assert_initial( messages ).
    cl_abap_unit_assert=>assert_equals( exp = if_abap_behv=>cause-not_found
                                        act = failed-message[ 1 ]-%fail-cause ).
  ENDMETHOD.

ENDCLASS.
