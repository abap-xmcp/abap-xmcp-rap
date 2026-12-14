*"* use this source file for your ABAP unit test classes

"! The buffer is static, so every test uses message keys of its own. How
"! messages are answered is tested with the behaviour, in ZBP_XMCP_R_MESSAGE.
"! A filter without ranges is not tested: its exception can only be created
"! by the framework.
CLASS ltc_messages DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL HARMLESS.

  PRIVATE SECTION.
    DATA request TYPE REF TO if_rap_query_request.
    DATA filter TYPE REF TO if_rap_query_filter.
    DATA response TYPE REF TO if_rap_query_response.

    METHODS setup.

    METHODS given_request
      IMPORTING ranges     TYPE if_rap_query_filter=>tt_name_range_pairs
                with_data  TYPE abap_bool DEFAULT abap_true
                with_count TYPE abap_bool DEFAULT abap_false
      RAISING   cx_static_check.

    METHODS run_and_verify
      RAISING cx_static_check.

    METHODS creates_different_ids FOR TESTING RAISING cx_static_check.
    METHODS returns_accepted_message FOR TESTING RAISING cx_static_check.
    METHODS discards_unanswered_messages FOR TESTING RAISING cx_static_check.
    METHODS query_finds_message_by_id FOR TESTING RAISING cx_static_check.
    METHODS query_counts_without_data FOR TESTING RAISING cx_static_check.

ENDCLASS.


CLASS ltc_messages IMPLEMENTATION.

  METHOD setup.
    request ?= cl_abap_testdouble=>create( 'IF_RAP_QUERY_REQUEST' ).
    filter ?= cl_abap_testdouble=>create( 'IF_RAP_QUERY_FILTER' ).
    response ?= cl_abap_testdouble=>create( 'IF_RAP_QUERY_RESPONSE' ).
  ENDMETHOD.

  METHOD given_request.
    cl_abap_testdouble=>configure_call( filter )->returning( ranges ).
    filter->get_as_ranges( ).
    cl_abap_testdouble=>configure_call( request )->returning( filter ).
    request->get_filter( ).
    cl_abap_testdouble=>configure_call( request )->returning( with_data ).
    request->is_data_requested( ).
    cl_abap_testdouble=>configure_call( request )->returning( with_count ).
    request->is_total_numb_of_rec_requested( ).
  ENDMETHOD.

  METHOD run_and_verify.
    NEW zcl_xmcp_rap_messages( )->if_rap_query_provider~select( io_request  = request
                                                                io_response = response ).
    cl_abap_testdouble=>verify_expectations( response ).
  ENDMETHOD.

  METHOD creates_different_ids.
    DATA(first) = zcl_xmcp_rap_messages=>new_id( ).

    cl_abap_unit_assert=>assert_not_initial( first ).
    cl_abap_unit_assert=>assert_differs( exp = first
                                         act = zcl_xmcp_rap_messages=>new_id( ) ).
  ENDMETHOD.

  METHOD returns_accepted_message.
    DATA(message) = VALUE zxmcp_r_message( messageid = `TEST-ACCEPTED`
                                           area      = `xmcp`
                                           server    = `selftest` ).

    zcl_xmcp_rap_messages=>accept( message ).

    cl_abap_unit_assert=>assert_equals( exp = message
                                        act = zcl_xmcp_rap_messages=>message( `TEST-ACCEPTED` ) ).
    cl_abap_unit_assert=>assert_initial( zcl_xmcp_rap_messages=>message( `TEST-NOBODY` ) ).
  ENDMETHOD.

  METHOD discards_unanswered_messages.
    zcl_xmcp_rap_messages=>accept( VALUE #( messageid = `TEST-DISCARDED` ) ).

    zcl_xmcp_rap_messages=>discard_unanswered( ).

    cl_abap_unit_assert=>assert_initial( zcl_xmcp_rap_messages=>message( `TEST-DISCARDED` ) ).
  ENDMETHOD.

  METHOD query_finds_message_by_id.
    DATA(message) = VALUE zxmcp_r_message( messageid = `TEST-QUERY`
                                           area      = `xmcp` ).
    zcl_xmcp_rap_messages=>accept( message ).
    zcl_xmcp_rap_messages=>accept( VALUE #( messageid = `TEST-OTHER` ) ).
    given_request( VALUE #( ( name  = `MESSAGEID`
                              range = VALUE #( ( sign = `I` option = `EQ` low = `TEST-QUERY` ) ) ) ) ).
    cl_abap_testdouble=>configure_call( response )->and_expect( )->is_called_once( ).
    response->set_data( VALUE zcl_xmcp_rap_messages=>ty_messages( ( message ) ) ).
    cl_abap_testdouble=>configure_call( response )->ignore_all_parameters( )->and_expect( )->is_never_called( ).
    response->set_total_number_of_records( 0 ).

    run_and_verify( ).

    zcl_xmcp_rap_messages=>discard_unanswered( ).
  ENDMETHOD.

  METHOD query_counts_without_data.
    zcl_xmcp_rap_messages=>accept( VALUE #( messageid = `TEST-COUNT` ) ).
    given_request( ranges     = VALUE #( ( name  = `MESSAGEID`
                                           range = VALUE #( ( sign = `I` option = `EQ` low = `TEST-COUNT` ) ) ) )
                   with_data  = abap_false
                   with_count = abap_true ).
    cl_abap_testdouble=>configure_call( response )->and_expect( )->is_called_once( ).
    response->set_total_number_of_records( 1 ).
    cl_abap_testdouble=>configure_call( response )->ignore_all_parameters( )->and_expect( )->is_never_called( ).
    response->set_data( VALUE zcl_xmcp_rap_messages=>ty_messages( ) ).

    run_and_verify( ).

    zcl_xmcp_rap_messages=>discard_unanswered( ).
  ENDMETHOD.

ENDCLASS.
