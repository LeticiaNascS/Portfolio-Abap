*&---------------------------------------------------------------------*
*& Report Z_LETICIA
*&---------------------------------------------------------------------*
*&
*&---------------------------------------------------------------------*
REPORT Z_LETICIA.

PARAMETERS p_bukrs TYPE bukrs OBLIGATORY DEFAULT '1710'.


CLASS lcl_ouvinte DEFINITION.
  PUBLIC SECTION.
    METHODS on_sem_partidas
      FOR EVENT sem_partidas OF zcl_let_partidas
      IMPORTING e_bukrs.
ENDCLASS.

CLASS lcl_ouvinte IMPLEMENTATION.
  METHOD on_sem_partidas.
    MESSAGE |{ zcl_let_partidas=>c_sem_dados } - empresa { e_bukrs }|
            TYPE 'S' DISPLAY LIKE 'W'.
  ENDMETHOD.
ENDCLASS.


AT SELECTION-SCREEN ON p_bukrs.

  SELECT SINGLE bukrs FROM t001
    WHERE bukrs = @p_bukrs
    INTO @DATA(lv_bukrs).

  IF sy-subrc <> 0.
    MESSAGE |Empresa { p_bukrs } nao existe na T001| TYPE 'E'.
  ENDIF.


START-OF-SELECTION.

  DATA lo_partidas TYPE REF TO zcl_let_partidas.

  TRY.
      lo_partidas = NEW zcl_let_partidas( p_bukrs ).
    CATCH zcx_let_empresa.
      MESSAGE |Empresa { p_bukrs } nao existe na T001|
              TYPE 'S' DISPLAY LIKE 'E'.
      RETURN.
  ENDTRY.

  DATA(lo_ouvinte) = NEW lcl_ouvinte( ).
  SET HANDLER lo_ouvinte->on_sem_partidas FOR lo_partidas.

  DATA(lt_abertos) = lo_partidas->get_abertos( ).

  IF lt_abertos IS INITIAL.
    RETURN.
  ENDIF.

  TRY.
      cl_salv_table=>factory(
        IMPORTING r_salv_table = DATA(lo_alv)
        CHANGING  t_table      = lt_abertos ).

      lo_alv->get_functions( )->set_all( ).
      lo_alv->get_columns( )->set_optimize( ).
      lo_alv->get_display_settings( )->set_list_header(
        |Empresa { p_bukrs } - moeda { lo_partidas->get_moeda( ) }| ).

      lo_alv->display( ).

    CATCH cx_salv_msg INTO DATA(lx_alv).
      MESSAGE lx_alv->get_text( ) TYPE 'E'.
  ENDTRY.
