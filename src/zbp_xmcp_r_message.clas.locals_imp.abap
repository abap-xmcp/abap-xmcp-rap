"! Handler of the entity Message: create only accepts the message, the
"! saver lets the endpoint answer it
CLASS lhc_message DEFINITION INHERITING FROM cl_abap_behavior_handler.

  PRIVATE SECTION.
    METHODS get_global_authorizations FOR GLOBAL AUTHORIZATION
      IMPORTING REQUEST requested_authorizations FOR message RESULT result.

    METHODS lock FOR LOCK
      IMPORTING keys FOR LOCK message.

    METHODS create FOR MODIFY
      IMPORTING entities FOR CREATE message.

    METHODS read FOR READ
      IMPORTING keys FOR READ message RESULT result.

ENDCLASS.


CLASS lhc_message IMPLEMENTATION.

  METHOD get_global_authorizations.
    " Every user who may call the service may send a message; what a
    " server allows is decided by the server itself
    IF requested_authorizations-%create = if_abap_behv=>mk-on.
      result-%create = if_abap_behv=>auth-allowed.
    ENDIF.
  ENDMETHOD.

  METHOD lock.
    " A message is new and belongs to one request
    RETURN.
  ENDMETHOD.

  METHOD create.
    LOOP AT entities ASSIGNING FIELD-SYMBOL(<entity>).
      TRY.
          DATA(id) = zcl_xmcp_rap_messages=>new_id( ).
        CATCH cx_uuid_error.
          APPEND VALUE #( %cid        = <entity>-%cid
                          %fail-cause = if_abap_behv=>cause-unspecific ) TO failed-message.
          CONTINUE.
      ENDTRY.
      zcl_xmcp_rap_messages=>accept( VALUE #( messageid       = id
                                              area            = <entity>-area
                                              server          = <entity>-server
                                              protocolversion = <entity>-protocolversion
                                              method          = <entity>-method
                                              name            = <entity>-name
                                              body            = <entity>-body ) ).
      APPEND VALUE #( %cid      = <entity>-%cid
                      messageid = id ) TO mapped-message.
    ENDLOOP.
  ENDMETHOD.

  METHOD read.
    LOOP AT keys ASSIGNING FIELD-SYMBOL(<key>).
      DATA(message) = zcl_xmcp_rap_messages=>message( <key>-messageid ).
      IF message IS INITIAL.
        APPEND VALUE #( messageid   = <key>-messageid
                        %fail-cause = if_abap_behv=>cause-not_found ) TO failed-message.
      ELSE.
        APPEND CORRESPONDING #( message ) TO result.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.

ENDCLASS.


"! Saver of the behaviour: the save phase is where the RAP framework allows
"! database changes, so the servers are called here
CLASS lsc_message DEFINITION INHERITING FROM cl_abap_behavior_saver.

  PROTECTED SECTION.
    METHODS save REDEFINITION.
    METHODS cleanup REDEFINITION.

ENDCLASS.


CLASS lsc_message IMPLEMENTATION.

  METHOD save.
    zcl_xmcp_rap_messages=>answer_accepted( ).
  ENDMETHOD.

  METHOD cleanup.
    " The answers stay: they are read after the save. What was never
    " answered belongs to a transaction that was rolled back.
    zcl_xmcp_rap_messages=>discard_unanswered( ).
  ENDMETHOD.

ENDCLASS.
