class ZCL_LET_PARTIDAS definition
  public
  create public .

public section.

  constants C_SEM_DADOS type STRING value 'NENHUMA PARTIDA EM ABERTO' ##NO_TEXT.

  events SEM_PARTIDAS
    exporting
      value(E_BUKRS) type BUKRS .

  methods MARCAR_CONFERIDO
    importing
      !I_BELNR type BELNR_D
      !I_GJAHR type GJAHR .
  methods CONSTRUCTOR
    importing
      !I_BUKRS type BUKRS
    raising
      ZCX_LET_EMPRESA .
  methods GET_ABERTOS
    importing
      !I_SO_PENDENTES type ABAP_BOOL default ABAP_FALSE
    returning
      value(RT_ABERTOS) type ZLET_TT_ABERTOS .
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

  SELECT b~bukrs,
         b~lifnr,
         b~belnr,
         b~gjahr,
         b~buzei,
         b~blart,
         b~budat,
         b~bldat,
         b~wrbtr,
         b~waers,
         b~zfbdt,
         b~sgtxt,
         c~status,
         c~responsavel,
         c~data_conf
    FROM bsik_view AS b
    LEFT OUTER JOIN zlet_controle AS c
      ON  c~bukrs = b~bukrs
      AND c~belnr = b~belnr
      AND c~gjahr = b~gjahr
    WHERE b~bukrs = @mv_bukrs
    ORDER BY b~lifnr, b~belnr
    INTO CORRESPONDING FIELDS OF TABLE @rt_abertos.


  IF i_so_pendentes = abap_true.
    DELETE rt_abertos WHERE status = 'C'.
  ENDIF.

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


METHOD marcar_conferido.

  DATA ls_controle TYPE zlet_controle.

  ls_controle-bukrs       = mv_bukrs.
  ls_controle-belnr       = i_belnr.
  ls_controle-gjahr       = i_gjahr.
  ls_controle-status      = 'C'.
  ls_controle-responsavel = sy-uname.
  ls_controle-data_conf   = sy-datum.
  ls_controle-hora_conf   = sy-uzeit.

  MODIFY zlet_controle FROM @ls_controle.
  COMMIT WORK.

ENDMETHOD.
ENDCLASS.
