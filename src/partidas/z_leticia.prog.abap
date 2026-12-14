*&---------------------------------------------------------------------*
*& Report Z_LETICIA
*&---------------------------------------------------------------------*
*&
*&---------------------------------------------------------------------*
REPORT Z_LETICIA.


PARAMETERS p_bukrs TYPE bukrs OBLIGATORY DEFAULT '1710'.
PARAMETERS p_pend  AS CHECKBOX.

DATA gt_abertos  TYPE zlet_tt_abertos.
DATA go_partidas TYPE REF TO zcl_let_partidas.
DATA go_alv      TYPE REF TO cl_salv_table.

*--------------------------------------------------------------*
CLASS lcl_app DEFINITION.
  PUBLIC SECTION.

    METHODS on_sem_partidas
      FOR EVENT sem_partidas OF zcl_let_partidas
      IMPORTING e_bukrs.

    METHODS on_link_click
      FOR EVENT link_click OF cl_salv_events_table
      IMPORTING row column.

  PRIVATE SECTION.

    METHODS confirmar_e_gravar
      IMPORTING is_linha TYPE zlet_s_abertos.

    METHODS gravar
      IMPORTING is_linha TYPE zlet_s_abertos.

ENDCLASS.

CLASS lcl_app IMPLEMENTATION.

  METHOD on_sem_partidas.
    MESSAGE |{ zcl_let_partidas=>c_sem_dados } - empresa { e_bukrs }|
            TYPE 'S' DISPLAY LIKE 'W'.
  ENDMETHOD.

  METHOD on_link_click.

    READ TABLE gt_abertos INTO DATA(ls_linha) INDEX row.
    IF sy-subrc <> 0.
      RETURN.
    ENDIF.

    CASE column.

      WHEN 'BELNR'.
        SET PARAMETER ID 'BUK' FIELD ls_linha-bukrs.
        SET PARAMETER ID 'BLN' FIELD ls_linha-belnr.
        SET PARAMETER ID 'GJR' FIELD ls_linha-gjahr.
        CALL TRANSACTION 'FB03' AND SKIP FIRST SCREEN.

        confirmar_e_gravar( ls_linha ).

      WHEN 'STATUS'.
        gravar( ls_linha ).

    ENDCASE.

  ENDMETHOD.

  METHOD confirmar_e_gravar.

    DATA lv_resposta TYPE c LENGTH 1.

    CALL FUNCTION 'POPUP_TO_CONFIRM'
      EXPORTING
        titlebar       = 'Conferencia'
        text_question  = |Marcar o documento { is_linha-belnr } como conferido?|
        text_button_1  = 'Sim'
        text_button_2  = 'Nao'
        default_button = '2'
      IMPORTING
        answer         = lv_resposta
      EXCEPTIONS
        text_not_found = 1
        OTHERS         = 2.

    IF lv_resposta <> '1'.
      RETURN.
    ENDIF.

    gravar( is_linha ).

  ENDMETHOD.

  METHOD gravar.

    go_partidas->marcar_conferido(
      i_belnr = is_linha-belnr
      i_gjahr = is_linha-gjahr ).

    gt_abertos = go_partidas->get_abertos( i_so_pendentes = p_pend ).
    go_alv->refresh( ).

    MESSAGE |Documento { is_linha-belnr } conferido| TYPE 'S'.

  ENDMETHOD.

ENDCLASS.

*--------------------------------------------------------------*
AT SELECTION-SCREEN ON p_bukrs.

  SELECT SINGLE bukrs FROM t001
    WHERE bukrs = @p_bukrs
    INTO @DATA(lv_bukrs).

  IF sy-subrc <> 0.
    MESSAGE |Empresa { p_bukrs } nao existe na T001| TYPE 'E'.
  ENDIF.

*--------------------------------------------------------------*
START-OF-SELECTION.

  TRY.
      go_partidas = NEW zcl_let_partidas( p_bukrs ).
    CATCH zcx_let_empresa.
      MESSAGE |Empresa { p_bukrs } nao existe na T001|
              TYPE 'S' DISPLAY LIKE 'E'.
      RETURN.
  ENDTRY.

  DATA(go_app) = NEW lcl_app( ).
  SET HANDLER go_app->on_sem_partidas FOR go_partidas.

  gt_abertos = go_partidas->get_abertos( i_so_pendentes = p_pend ).

  IF gt_abertos IS INITIAL.
    RETURN.
  ENDIF.

  TRY.
      cl_salv_table=>factory(
        IMPORTING r_salv_table = go_alv
        CHANGING  t_table      = gt_abertos ).

      go_alv->get_functions( )->set_all( ).
      go_alv->get_columns( )->set_optimize( ).

      DATA(lo_cols) = go_alv->get_columns( ).

      DATA(lo_col) = CAST cl_salv_column_table(
                       lo_cols->get_column( 'BELNR' ) ).
      lo_col->set_cell_type( if_salv_c_cell_type=>hotspot ).

      lo_col = CAST cl_salv_column_table(
                 lo_cols->get_column( 'STATUS' ) ).
      lo_col->set_cell_type( if_salv_c_cell_type=>hotspot ).

      lo_cols->get_column( 'STATUS' )->set_short_text( 'Status' ).
      lo_cols->get_column( 'STATUS' )->set_medium_text( 'Status conf.' ).
      lo_cols->get_column( 'STATUS' )->set_long_text( 'Status da conferencia' ).

      lo_cols->get_column( 'RESPONSAVEL' )->set_short_text( 'Conferido' ).
      lo_cols->get_column( 'RESPONSAVEL' )->set_medium_text( 'Conferido por' ).
      lo_cols->get_column( 'RESPONSAVEL' )->set_long_text( 'Conferido por' ).

      lo_cols->get_column( 'DATA_CONF' )->set_short_text( 'Dt.conf.' ).
      lo_cols->get_column( 'DATA_CONF' )->set_medium_text( 'Data conferencia' ).
      lo_cols->get_column( 'DATA_CONF' )->set_long_text( 'Data da conferencia' ).

      SET HANDLER go_app->on_link_click FOR go_alv->get_event( ).

      go_alv->get_display_settings( )->set_list_header(
        |Empresa { p_bukrs } - moeda { go_partidas->get_moeda( ) }| ).

      go_alv->display( ).

    CATCH cx_salv_msg INTO DATA(lx_alv).
      MESSAGE lx_alv->get_text( ) TYPE 'E'.

    CATCH cx_salv_not_found INTO DATA(lx_nf).
      MESSAGE lx_nf->get_text( ) TYPE 'E'.

  ENDTRY.
