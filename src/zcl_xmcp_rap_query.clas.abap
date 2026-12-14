"! <p class="shorttext synchronized" lang="en">XMCP: Query on the registered servers</p>
"! Query provider of the custom entity ZXMCP_R_Server: reads the registry
"! and applies filter, sorting and paging of the request in memory. The
"! registry is small, so nothing is pushed down to the database.
CLASS zcl_xmcp_rap_query DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES if_rap_query_provider.

  PRIVATE SECTION.
    TYPES ty_servers TYPE STANDARD TABLE OF zxmcp_r_server WITH EMPTY KEY.

    METHODS matching_servers
      IMPORTING ranges        TYPE if_rap_query_filter=>tt_name_range_pairs
      RETURNING VALUE(result) TYPE ty_servers.

    METHODS sorted
      IMPORTING servers       TYPE ty_servers
                elements      TYPE if_rap_query_request=>tt_sort_elements
      RETURNING VALUE(result) TYPE ty_servers.

    METHODS page_of
      IMPORTING servers       TYPE ty_servers
                paging        TYPE REF TO if_rap_query_paging
      RETURNING VALUE(result) TYPE ty_servers.

ENDCLASS.


CLASS zcl_xmcp_rap_query IMPLEMENTATION.

  METHOD if_rap_query_provider~select.
    TRY.
        DATA(ranges) = io_request->get_filter( )->get_as_ranges( ).
      CATCH cx_rap_query_filter_no_range INTO DATA(no_range).
        RAISE EXCEPTION NEW zcx_xmcp_rap_query( previous = no_range ).
    ENDTRY.

    DATA(servers) = sorted( servers  = matching_servers( ranges )
                            elements = io_request->get_sort_elements( ) ).

    IF io_request->is_total_numb_of_rec_requested( ) = abap_true.
      io_response->set_total_number_of_records( lines( servers ) ).
    ENDIF.
    IF io_request->is_data_requested( ) = abap_true.
      io_response->set_data( page_of( servers = servers
                                      paging  = io_request->get_paging( ) ) ).
    ENDIF.
  ENDMETHOD.

  METHOD matching_servers.
    LOOP AT zcl_xmcp_registry=>entries( ) ASSIGNING FIELD-SYMBOL(<entry>).
      DATA(server) = VALUE zxmcp_r_server( area        = <entry>-area
                                           name        = <entry>-name
                                           classname   = <entry>-class_name
                                           isinactive  = <entry>-inactive
                                           description = <entry>-description ).
      DATA(matches) = abap_true.
      LOOP AT ranges ASSIGNING FIELD-SYMBOL(<range>).
        ASSIGN COMPONENT <range>-name OF STRUCTURE server TO FIELD-SYMBOL(<value>).
        IF sy-subrc = 0 AND <value> NOT IN <range>-range.
          matches = abap_false.
          EXIT.
        ENDIF.
      ENDLOOP.
      IF matches = abap_true.
        APPEND server TO result.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.

  METHOD sorted.
    DATA order TYPE abap_sortorder_tab.

    result = servers.
    LOOP AT elements ASSIGNING FIELD-SYMBOL(<element>).
      APPEND VALUE #( name       = <element>-element_name
                      descending = <element>-descending ) TO order.
    ENDLOOP.
    IF order IS INITIAL.
      SORT result BY area name.
    ELSE.
      SORT result BY (order).
    ENDIF.
  ENDMETHOD.

  METHOD page_of.
    DATA(first) = paging->get_offset( ) + 1.
    DATA(size) = paging->get_page_size( ).

    LOOP AT servers FROM first ASSIGNING FIELD-SYMBOL(<server>).
      IF size <> if_rap_query_paging=>page_size_unlimited AND lines( result ) >= size.
        EXIT.
      ENDIF.
      APPEND <server> TO result.
    ENDLOOP.
  ENDMETHOD.

ENDCLASS.

