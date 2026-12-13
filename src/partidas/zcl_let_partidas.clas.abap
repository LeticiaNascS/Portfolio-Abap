class ZCL_LET_PARTIDAS definition
  public
  create public .

public section.

  types TY_ABERTOS type STANDARD TABLE OF BSIK WITH EMPTY KEY .

  constants C_SEM_DADOS type STRING value 'NENHUMA PARTIDA EM ABERTO' ##NO_TEXT.

  events SEM_PARTIDAS
    exporting
      value(E_BUKRS) type BUKRS .

  methods CONSTRUCTOR
    importing
      !I_BUKRS type BUKRS
    raising
      ZCX_LET_EMPRESA .
  methods GET_ABERTOS
    returning
      value(RT_ABERTOS) type ZCL_LET_PARTIDAS=>TY_ABERTOS .
  methods GET_MOEDA
    returning
      value(R_WAERS) type WAERS .
  class-methods GET_CONTADOR
    returning
      value(R_QTD) type I .
protected section.
private section.

  data MV_BUKRS type BUKRS .
  data MV_MOEDA type WAERS .
  class-data GV_CONTADOR type I .
ENDCLASS.



CLASS ZCL_LET_PARTIDAS IMPLEMENTATION.


 METHOD constructor.

  SELECT SINGLE waers
    FROM t001
    WHERE bukrs = @i_bukrs
    INTO @mv_moeda.

  IF sy-subrc <> 0.
    RAISE EXCEPTION TYPE zcx_let_empresa
      EXPORTING bukrs = i_bukrs.
  ENDIF.

  mv_bukrs    = i_bukrs.
  gv_contador = gv_contador + 1.

ENDMETHOD.


METHOD get_abertos.

  SELECT *
    FROM bsik_view
    WHERE bukrs = @mv_bukrs
    ORDER BY lifnr, belnr
    INTO CORRESPONDING FIELDS OF TABLE @rt_abertos.

  IF rt_abertos IS INITIAL.
    RAISE EVENT sem_partidas EXPORTING e_bukrs = mv_bukrs.
  ENDIF.

ENDMETHOD.


 METHOD get_contador.
  r_qtd = gv_contador.
ENDMETHOD.


 METHOD get_moeda.
  r_waers = mv_moeda.
ENDMETHOD.
ENDCLASS.
