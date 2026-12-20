*&---------------------------------------------------------------------*
*& Report Z_LETICIA_CARGA_PO
*&---------------------------------------------------------------------*
*&
*&---------------------------------------------------------------------*
REPORT Z_LETICIA_CARGA_PO.

PARAMETERS p_file  TYPE rlgrap-filename OBLIGATORY.
PARAMETERS p_teste AS CHECKBOX DEFAULT 'X'.

DATA gt_log TYPE zcl_let_carga_po=>tt_log.
DATA go_alv TYPE REF TO cl_salv_table.



AT SELECTION-SCREEN ON VALUE-REQUEST FOR p_file.

  DATA lt_file TYPE filetable.
  DATA lv_rc   TYPE i.
  DATA lv_acao TYPE i.

  cl_gui_frontend_services=>file_open_dialog(
    EXPORTING
      window_title = 'Selecione o arquivo de carga'
    CHANGING
      file_table   = lt_file
      rc           = lv_rc
      user_action  = lv_acao ).

  IF lv_acao = cl_gui_frontend_services=>action_ok.
    READ TABLE lt_file INTO DATA(ls_file) INDEX 1.
    IF sy-subrc = 0.
      p_file = ls_file-filename.
    ENDIF.
  ENDIF.


START-OF-SELECTION.

  DATA(lo_carga) = NEW zcl_let_carga_po(
                     i_arquivo = CONV string( p_file )
                     i_teste   = p_teste ).

  TRY.
      gt_log = lo_carga->executar( ).

    CATCH zcx_let_carga INTO DATA(lx_erro).
      DATA(lv_msg) = |Linha { lx_erro->linha }: { lx_erro->motivo }|.
      MESSAGE lv_msg TYPE 'E'.
      RETURN.
  ENDTRY.

  IF gt_log IS INITIAL.
    MESSAGE 'Nada foi processado' TYPE 'S'.
    RETURN.
  ENDIF.

  TRY.
      cl_salv_table=>factory(
        IMPORTING r_salv_table = go_alv
        CHANGING  t_table      = gt_log ).

      go_alv->get_functions( )->set_all( ).
      go_alv->get_columns( )->set_optimize( ).

      DATA(lo_cols) = go_alv->get_columns( ).
      lo_cols->get_column( 'MANDT' )->set_technical( abap_true ).

      DATA(lo_titulo) = go_alv->get_display_settings( ).
      IF p_teste = abap_true.
        lo_titulo->set_list_header( 'Resultado da carga - SIMULACAO' ).
      ELSE.
        lo_titulo->set_list_header( 'Resultado da carga' ).
      ENDIF.

      go_alv->display( ).

    CATCH cx_salv_msg cx_salv_not_found.
  ENDTRY.
