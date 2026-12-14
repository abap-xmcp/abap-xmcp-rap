"! Handler of the entity Server: nothing is changed, so there is nothing to
"! lock and nothing to save
CLASS lhc_server DEFINITION INHERITING FROM cl_abap_behavior_handler.

  PRIVATE SECTION.
    METHODS get_global_authorizations FOR GLOBAL AUTHORIZATION
      IMPORTING REQUEST requested_authorizations FOR server RESULT result.

    METHODS lock FOR LOCK
      IMPORTING keys FOR LOCK server.

    METHODS read FOR READ
      IMPORTING keys FOR READ server RESULT result.

    METHODS call FOR MODIFY
      IMPORTING keys FOR ACTION server~call RESULT result.

ENDCLASS.


CLASS lhc_server IMPLEMENTATION.

  METHOD get_global_authorizations.
    " Every user who may call the service may call the action; what a
    " server allows is decided by the server itself
    IF requested_authorizations-%action-call = if_abap_behv=>mk-on.
      result-%action-call = if_abap_behv=>auth-allowed.
    ENDIF.
  ENDMETHOD.

  METHOD lock.
    " The action changes no server entry
    RETURN.
  ENDMETHOD.

  METHOD read.
    DATA(entries) = zcl_xmcp_registry=>entries( ).

    LOOP AT keys ASSIGNING FIELD-SYMBOL(<key>).
      ASSIGN entries[ area = <key>-area
                      name = <key>-name ] TO FIELD-SYMBOL(<entry>).
      IF sy-subrc = 0.
        APPEND VALUE #( area        = <key>-area
                        name        = <key>-name
                        classname   = <entry>-class_name
                        isinactive  = <entry>-inactive
                        description = <entry>-description ) TO result.
      ELSE.
        APPEND VALUE #( area        = <key>-area
                        name        = <key>-name
                        %fail-cause = if_abap_behv=>cause-not_found ) TO failed-server.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.

  METHOD call.
    LOOP AT keys ASSIGNING FIELD-SYMBOL(<key>).
      APPEND VALUE #( %cid   = <key>-%cid
                      %param = zcl_xmcp_rap_tunnel=>call( <key>-%param ) ) TO result.
    ENDLOOP.
  ENDMETHOD.

ENDCLASS.


"! Saver of the behaviour: no entity is changed, so nothing is written
CLASS lsc_server DEFINITION INHERITING FROM cl_abap_behavior_saver.

  PROTECTED SECTION.
    METHODS save REDEFINITION.

ENDCLASS.


CLASS lsc_server IMPLEMENTATION.

  METHOD save.
    RETURN.
  ENDMETHOD.

ENDCLASS.
