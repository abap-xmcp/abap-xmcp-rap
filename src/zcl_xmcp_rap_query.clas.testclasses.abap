*"* use this source file for your ABAP unit test classes

"! Request, filter, paging and response are test doubles; the registry
"! table is replaced by a double. A filter without ranges is not tested:
"! its exception can only be created by the framework.
CLASS ltc_query DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL HARMLESS.

  PRIVATE SECTION.
    TYPES ty_servers TYPE STANDARD TABLE OF zxmcp_r_server WITH EMPTY KEY.

    CLASS-DATA environment TYPE REF TO if_osql_test_environment.

    DATA request TYPE REF TO if_rap_query_request.
    DATA filter TYPE REF TO if_rap_query_filter.
    DATA paging TYPE REF TO if_rap_query_paging.
    DATA response TYPE REF TO if_rap_query_response.

    CLASS-METHODS class_setup.
    CLASS-METHODS class_teardown.
    "! Three servers: demo/tasks, xmcp/selftest and xmcp/old (switched off)
    METHODS setup RAISING cx_static_check.

    METHODS given_request
      IMPORTING ranges        TYPE if_rap_query_filter=>tt_name_range_pairs OPTIONAL
                sort_elements TYPE if_rap_query_request=>tt_sort_elements OPTIONAL
                offset        TYPE int8 DEFAULT 0
                page_size     TYPE int8 DEFAULT if_rap_query_paging=>page_size_unlimited
                with_data     TYPE abap_bool DEFAULT abap_true
                with_count    TYPE abap_bool DEFAULT abap_false
      RAISING   cx_static_check.

    METHODS expect_servers
      IMPORTING servers TYPE ty_servers
      RAISING   cx_static_check.

    METHODS run_and_verify
      RAISING cx_static_check.

    METHODS server
      IMPORTING area          TYPE string
                name          TYPE string
      RETURNING VALUE(result) TYPE zxmcp_r_server.

    METHODS lists_all_servers FOR TESTING RAISING cx_static_check.
    METHODS filters_by_area FOR TESTING RAISING cx_static_check.
    METHODS sorts_as_requested FOR TESTING RAISING cx_static_check.
    METHODS returns_requested_page FOR TESTING RAISING cx_static_check.
    METHODS counts_without_data FOR TESTING RAISING cx_static_check.

ENDCLASS.


CLASS ltc_query IMPLEMENTATION.

  METHOD class_setup.
    environment = cl_osql_test_environment=>create( VALUE #( ( 'ZXMCP_SERVER' ) ) ).
  ENDMETHOD.

  METHOD class_teardown.
    environment->destroy( ).
  ENDMETHOD.

  METHOD setup.
    environment->clear_doubles( ).
    zcl_xmcp_registry=>register( area        = `xmcp`
                                 name        = `selftest`
                                 class_name  = `ZCL_XMCP_SELFTEST_SERVER`
                                 description = `Self-test` ).
    zcl_xmcp_registry=>register( area        = `demo`
                                 name        = `tasks`
                                 class_name  = `ZCL_XMCP_SELFTEST_SERVER`
                                 description = `Tasks` ).
    zcl_xmcp_registry=>register( area        = `xmcp`
                                 name        = `old`
                                 class_name  = `ZCL_XMCP_SELFTEST_SERVER`
                                 description = `Old` ).
    zcl_xmcp_registry=>set_active( area   = `xmcp`
                                   name   = `old`
                                   active = abap_false ).
    request ?= cl_abap_testdouble=>create( 'IF_RAP_QUERY_REQUEST' ).
    filter ?= cl_abap_testdouble=>create( 'IF_RAP_QUERY_FILTER' ).
    paging ?= cl_abap_testdouble=>create( 'IF_RAP_QUERY_PAGING' ).
    response ?= cl_abap_testdouble=>create( 'IF_RAP_QUERY_RESPONSE' ).
  ENDMETHOD.

  METHOD given_request.
    cl_abap_testdouble=>configure_call( filter )->returning( ranges ).
    filter->get_as_ranges( ).
    cl_abap_testdouble=>configure_call( paging )->returning( offset ).
    paging->get_offset( ).
    cl_abap_testdouble=>configure_call( paging )->returning( page_size ).
    paging->get_page_size( ).
    cl_abap_testdouble=>configure_call( request )->returning( filter ).
    request->get_filter( ).
    cl_abap_testdouble=>configure_call( request )->returning( paging ).
    request->get_paging( ).
    cl_abap_testdouble=>configure_call( request )->returning( sort_elements ).
    request->get_sort_elements( ).
    cl_abap_testdouble=>configure_call( request )->returning( with_data ).
    request->is_data_requested( ).
    cl_abap_testdouble=>configure_call( request )->returning( with_count ).
    request->is_total_numb_of_rec_requested( ).
  ENDMETHOD.

  METHOD expect_servers.
    cl_abap_testdouble=>configure_call( response )->and_expect( )->is_called_once( ).
    response->set_data( servers ).
  ENDMETHOD.

  METHOD run_and_verify.
    NEW zcl_xmcp_rap_query( )->if_rap_query_provider~select( io_request  = request
                                                             io_response = response ).
    cl_abap_testdouble=>verify_expectations( response ).
  ENDMETHOD.

  METHOD server.
    result = SWITCH #( |{ area }/{ name }|
                       WHEN `demo/tasks`
                       THEN VALUE #( area        = `demo`
                                     name        = `tasks`
                                     classname   = `ZCL_XMCP_SELFTEST_SERVER`
                                     description = `Tasks` )
                       WHEN `xmcp/old`
                       THEN VALUE #( area        = `xmcp`
                                     name        = `old`
                                     classname   = `ZCL_XMCP_SELFTEST_SERVER`
                                     isinactive  = abap_true
                                     description = `Old` )
                       WHEN `xmcp/selftest`
                       THEN VALUE #( area        = `xmcp`
                                     name        = `selftest`
                                     classname   = `ZCL_XMCP_SELFTEST_SERVER`
                                     description = `Self-test` ) ).
  ENDMETHOD.

  METHOD lists_all_servers.
    given_request( ).
    expect_servers( VALUE #( ( server( area = `demo` name = `tasks` ) )
                             ( server( area = `xmcp` name = `old` ) )
                             ( server( area = `xmcp` name = `selftest` ) ) ) ).
    cl_abap_testdouble=>configure_call( response )->ignore_all_parameters( )->and_expect( )->is_never_called( ).
    response->set_total_number_of_records( 0 ).
    run_and_verify( ).
  ENDMETHOD.

  METHOD filters_by_area.
    given_request( ranges = VALUE #( ( name  = `AREA`
                                       range = VALUE #( ( sign = `I` option = `EQ` low = `xmcp` ) ) )
                                     ( name  = `ISINACTIVE`
                                       range = VALUE #( ( sign = `I` option = `EQ` low = `` ) ) ) ) ).
    expect_servers( VALUE #( ( server( area = `xmcp` name = `selftest` ) ) ) ).
    run_and_verify( ).
  ENDMETHOD.

  METHOD sorts_as_requested.
    given_request( sort_elements = VALUE #( ( element_name = `NAME` descending = abap_true ) ) ).
    expect_servers( VALUE #( ( server( area = `demo` name = `tasks` ) )
                             ( server( area = `xmcp` name = `selftest` ) )
                             ( server( area = `xmcp` name = `old` ) ) ) ).
    run_and_verify( ).
  ENDMETHOD.

  METHOD returns_requested_page.
    given_request( offset     = 1
                   page_size  = 1
                   with_count = abap_true ).
    expect_servers( VALUE #( ( server( area = `xmcp` name = `old` ) ) ) ).
    cl_abap_testdouble=>configure_call( response )->and_expect( )->is_called_once( ).
    response->set_total_number_of_records( 3 ).
    run_and_verify( ).
  ENDMETHOD.

  METHOD counts_without_data.
    given_request( with_data  = abap_false
                   with_count = abap_true ).
    cl_abap_testdouble=>configure_call( response )->and_expect( )->is_called_once( ).
    response->set_total_number_of_records( 3 ).
    cl_abap_testdouble=>configure_call( response )->ignore_all_parameters( )->and_expect( )->is_never_called( ).
    response->set_data( VALUE ty_servers( ) ).
    run_and_verify( ).
  ENDMETHOD.

ENDCLASS.
