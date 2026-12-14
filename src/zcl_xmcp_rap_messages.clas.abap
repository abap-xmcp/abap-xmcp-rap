"! <p class="shorttext synchronized" lang="en">XMCP: MCP messages of the current request</p>
"! Buffer behind the entity ZXMCP_R_Message. A message is accepted when the
"! entity is created, answered by the endpoint in the save phase, where a
"! tool may change database tables, and read back afterwards. Nothing is
"! stored: the buffer lives as long as the ABAP session of the request.
"! <br/>The class is also the query provider of the entity, so a read that
"! goes through the query finds the same messages.
CLASS zcl_xmcp_rap_messages DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.
    INTERFACES if_rap_query_provider.

    TYPES ty_id TYPE zxmcp_r_message-messageid.
    TYPES ty_messages TYPE STANDARD TABLE OF zxmcp_r_message WITH EMPTY KEY.

    CLASS-METHODS new_id
      RETURNING VALUE(result) TYPE ty_id
      RAISING   cx_uuid_error.

    "! Keeps a message until the save phase
    CLASS-METHODS accept
      IMPORTING message TYPE zxmcp_r_message.

    "! Passes every message that has no answer yet to the endpoint
    CLASS-METHODS answer_accepted.

    "! Forgets the messages that were never answered, after a rollback
    CLASS-METHODS discard_unanswered.

    "! @parameter result | Initial when there is no such message
    CLASS-METHODS message
      IMPORTING id            TYPE ty_id
      RETURNING VALUE(result) TYPE zxmcp_r_message.

  PRIVATE SECTION.
    TYPES:
      BEGIN OF ty_entry,
        id       TYPE ty_id,
        message  TYPE zxmcp_r_message,
        answered TYPE abap_bool,
      END OF ty_entry.

    "! The few messages of one request: no key is worth its price
    CLASS-DATA entries TYPE STANDARD TABLE OF ty_entry WITH EMPTY KEY.

    METHODS matching_messages
      IMPORTING ranges        TYPE if_rap_query_filter=>tt_name_range_pairs
      RETURNING VALUE(result) TYPE ty_messages.

ENDCLASS.


CLASS zcl_xmcp_rap_messages IMPLEMENTATION.

  METHOD new_id.
    result = cl_system_uuid=>create_uuid_c32_static( ).
  ENDMETHOD.

  METHOD accept.
    APPEND VALUE #( id      = message-messageid
                    message = message ) TO entries.
  ENDMETHOD.

  METHOD answer_accepted.
    LOOP AT entries ASSIGNING FIELD-SYMBOL(<entry>) WHERE answered = abap_false.
      DATA(answer) = zcl_xmcp_rap_tunnel=>call( VALUE #( area            = <entry>-message-area
                                                         server          = <entry>-message-server
                                                         protocolversion = <entry>-message-protocolversion
                                                         method          = <entry>-message-method
                                                         name            = <entry>-message-name
                                                         body            = <entry>-message-body ) ).
      <entry>-message-status = answer-status.
      <entry>-message-contenttype = answer-contenttype.
      <entry>-message-responsebody = answer-body.
      <entry>-answered = abap_true.
    ENDLOOP.
  ENDMETHOD.

  METHOD discard_unanswered.
    DELETE entries WHERE answered = abap_false.
  ENDMETHOD.

  METHOD message.
    ASSIGN entries[ id = id ] TO FIELD-SYMBOL(<entry>).
    IF sy-subrc = 0.
      result = <entry>-message.
    ENDIF.
  ENDMETHOD.

  METHOD if_rap_query_provider~select.
    TRY.
        DATA(ranges) = io_request->get_filter( )->get_as_ranges( ).
      CATCH cx_rap_query_filter_no_range INTO DATA(no_range).
        RAISE EXCEPTION NEW zcx_xmcp_rap_query( previous = no_range ).
    ENDTRY.

    " The few messages of one request need neither sorting nor paging
    DATA(messages) = matching_messages( ranges ).

    IF io_request->is_total_numb_of_rec_requested( ) = abap_true.
      io_response->set_total_number_of_records( lines( messages ) ).
    ENDIF.
    IF io_request->is_data_requested( ) = abap_true.
      io_response->set_data( messages ).
    ENDIF.
  ENDMETHOD.

  METHOD matching_messages.
    LOOP AT entries ASSIGNING FIELD-SYMBOL(<entry>).
      DATA(matches) = abap_true.
      LOOP AT ranges ASSIGNING FIELD-SYMBOL(<range>).
        ASSIGN COMPONENT <range>-name OF STRUCTURE <entry>-message TO FIELD-SYMBOL(<value>).
        IF sy-subrc = 0 AND <value> NOT IN <range>-range.
          matches = abap_false.
          EXIT.
        ENDIF.
      ENDLOOP.
      IF matches = abap_true.
        APPEND <entry>-message TO result.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.

ENDCLASS.

