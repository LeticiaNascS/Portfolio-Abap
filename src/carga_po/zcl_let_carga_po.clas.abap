CLASS zcl_let_carga_po DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    TYPES tt_log TYPE STANDARD TABLE OF zlet_log_po WITH EMPTY KEY.

    METHODS constructor
      IMPORTING
        i_arquivo TYPE string
        i_teste   TYPE abap_bool DEFAULT abap_false.

    METHODS executar
      RETURNING VALUE(rt_log) TYPE tt_log
      RAISING   zcx_let_carga.

  PROTECTED SECTION.

  PRIVATE SECTION.

    DATA mv_arquivo TYPE string.
    DATA mv_teste   TYPE abap_bool.
    DATA mt_log     TYPE tt_log.

    METHODS ler_arquivo
      RETURNING VALUE(rt_dados) TYPE zlet_tt_carga_po
      RAISING   zcx_let_carga.

    METHODS criar_pedido
      IMPORTING
        it_itens      TYPE zlet_tt_carga_po
      RETURNING VALUE(rs_log) TYPE zlet_log_po.

    METHODS gravar_log.

ENDCLASS.



CLASS ZCL_LET_CARGA_PO IMPLEMENTATION.


  METHOD constructor.
    mv_arquivo = i_arquivo.
    mv_teste   = i_teste.
  ENDMETHOD.


  METHOD criar_pedido.

    DATA ls_header  TYPE bapimepoheader.
    DATA ls_headerx TYPE bapimepoheaderx.
    DATA lt_item    TYPE TABLE OF bapimepoitem.
    DATA lt_itemx   TYPE TABLE OF bapimepoitemx.
    DATA lt_sched   TYPE TABLE OF bapimeposchedule.
    DATA lt_schedx  TYPE TABLE OF bapimeposchedulx.
    DATA lt_return  TYPE TABLE OF bapiret2.
    DATA ls_ret     TYPE bapiret2.
    DATA lv_ebeln   TYPE ebeln.
    DATA lv_erro    TYPE abap_bool.

    READ TABLE it_itens INTO DATA(ls_cab) INDEX 1.

    ls_header-comp_code = ls_cab-bukrs.
    ls_header-doc_type  = ls_cab-bsart.
    ls_header-vendor    = ls_cab-lifnr.
    ls_header-purch_org = ls_cab-ekorg.
    ls_header-pur_group = ls_cab-ekgrp.
    ls_header-doc_date  = sy-datum.

    ls_headerx-comp_code = abap_true.
    ls_headerx-doc_type  = abap_true.
    ls_headerx-vendor    = abap_true.
    ls_headerx-purch_org = abap_true.
    ls_headerx-pur_group = abap_true.
    ls_headerx-doc_date  = abap_true.

    LOOP AT it_itens INTO DATA(ls_item).

      DATA(lv_pos) = CONV ebelp( sy-tabix * 10 ).

      APPEND VALUE #( po_item  = lv_pos
                      material = ls_item-matnr
                      plant    = ls_item-werks
                      quantity = ls_item-menge
                      po_unit  = ls_item-meins ) TO lt_item.

      APPEND VALUE #( po_item  = lv_pos
                      po_itemx = abap_true
                      material = abap_true
                      plant    = abap_true
                      quantity = abap_true
                      po_unit  = abap_true ) TO lt_itemx.

      APPEND VALUE #( po_item       = lv_pos
                      sched_line    = '0001'
                      delivery_date = sy-datum + 10
                      quantity      = ls_item-menge ) TO lt_sched.

      APPEND VALUE #( po_item       = lv_pos
                      sched_line    = '0001'
                      po_itemx      = abap_true
                      sched_linex   = abap_true
                      delivery_date = abap_true
                      quantity      = abap_true ) TO lt_schedx.

    ENDLOOP.

    CALL FUNCTION 'BAPI_PO_CREATE1'
      EXPORTING
        poheader         = ls_header
        poheaderx        = ls_headerx
        testrun          = mv_teste
      IMPORTING
        exppurchaseorder = lv_ebeln
      TABLES
        return           = lt_return
        poitem           = lt_item
        poitemx          = lt_itemx
        poschedule       = lt_sched
        poschedulex      = lt_schedx.

    rs_log-mandt      = sy-mandt.
    rs_log-data_carga = sy-datum.
    rs_log-hora_carga = sy-uzeit.
    rs_log-ref        = ls_cab-ref.
    rs_log-arquivo    = mv_arquivo.
    rs_log-usuario    = sy-uname.

    LOOP AT lt_return INTO ls_ret WHERE type = 'E' OR type = 'A'.

      lv_erro = abap_true.

      IF rs_log-mensagem IS INITIAL.
        rs_log-mensagem = ls_ret-message.
      ELSE.
        rs_log-mensagem = |{ rs_log-mensagem } / { ls_ret-message }|.
      ENDIF.

    ENDLOOP.

    IF lv_erro = abap_true.
      CALL FUNCTION 'BAPI_TRANSACTION_ROLLBACK'.
      rs_log-status = 'E'.
      RETURN.
    ENDIF.

    IF mv_teste = abap_true.
      rs_log-status   = 'S'.
      rs_log-mensagem = 'Simulacao sem erros'.
      RETURN.
    ENDIF.

    CALL FUNCTION 'BAPI_TRANSACTION_COMMIT'
      EXPORTING wait = abap_true.

    rs_log-ebeln    = lv_ebeln.
    rs_log-status   = 'S'.
    rs_log-mensagem = |Pedido { lv_ebeln } criado|.

  ENDMETHOD.


  METHOD executar.

    DATA(lt_dados) = ler_arquivo( ).

    LOOP AT lt_dados INTO DATA(ls_linha)
         GROUP BY ( ref = ls_linha-ref )
         INTO DATA(ls_grupo).

      DATA(lt_itens) = VALUE zlet_tt_carga_po(
                         FOR ls IN GROUP ls_grupo ( ls ) ).

      APPEND criar_pedido( lt_itens ) TO mt_log.

    ENDLOOP.

    gravar_log( ).

    rt_log = mt_log.

  ENDMETHOD.


  METHOD gravar_log.

    IF mv_teste = abap_true.
      RETURN.
    ENDIF.

    IF mt_log IS INITIAL.
      RETURN.
    ENDIF.

    MODIFY zlet_log_po FROM TABLE mt_log.
    COMMIT WORK.

  ENDMETHOD.


  METHOD ler_arquivo.

    DATA lt_linhas TYPE TABLE OF string.
    DATA ls_dados  TYPE zlet_s_carga_po.
    DATA lv_unid   TYPE meins.

    cl_gui_frontend_services=>gui_upload(
      EXPORTING
        filename = mv_arquivo
        filetype = 'ASC'
      CHANGING
        data_tab = lt_linhas
      EXCEPTIONS
        OTHERS   = 1 ).

    IF sy-subrc <> 0.
      RAISE EXCEPTION TYPE zcx_let_carga
        EXPORTING linha  = 0
                  motivo = 'Nao foi possivel ler o arquivo'.
    ENDIF.

    LOOP AT lt_linhas INTO DATA(lv_linha).

      DATA(lv_idx) = sy-tabix.

      IF lv_linha IS INITIAL.
        CONTINUE.
      ENDIF.

      SPLIT lv_linha AT ';' INTO TABLE DATA(lt_campos).

      IF lines( lt_campos ) <> 10.
        RAISE EXCEPTION TYPE zcx_let_carga
          EXPORTING linha  = lv_idx
                    motivo = |Esperadas 10 colunas, achei { lines( lt_campos ) }|.
      ENDIF.

      CLEAR ls_dados.

      ls_dados-ref   = lt_campos[ 1 ].
      ls_dados-bsart = lt_campos[ 2 ].
      ls_dados-lifnr = lt_campos[ 3 ].
      ls_dados-ekorg = lt_campos[ 4 ].
      ls_dados-ekgrp = lt_campos[ 5 ].
      ls_dados-bukrs = lt_campos[ 6 ].
      ls_dados-matnr = lt_campos[ 7 ].
      ls_dados-meins = lt_campos[ 9 ].
      ls_dados-werks = lt_campos[ 10 ].

      TRY.
          ls_dados-menge = lt_campos[ 8 ].
        CATCH cx_sy_conversion_no_number.
          RAISE EXCEPTION TYPE zcx_let_carga
            EXPORTING linha  = lv_idx
                      motivo = 'Quantidade invalida'.
      ENDTRY.

      ls_dados-lifnr = |{ ls_dados-lifnr ALPHA = IN }|.

      CALL FUNCTION 'CONVERSION_EXIT_CUNIT_INPUT'
        EXPORTING
          input          = ls_dados-meins
          language       = sy-langu
        IMPORTING
          output         = lv_unid
        EXCEPTIONS
          unit_not_found = 1
          OTHERS         = 2.

      IF sy-subrc <> 0.
        RAISE EXCEPTION TYPE zcx_let_carga
          EXPORTING linha  = lv_idx
                    motivo = |Unidade { ls_dados-meins } nao existe|.
      ENDIF.

      ls_dados-meins = lv_unid.

      APPEND ls_dados TO rt_dados.

    ENDLOOP.

    IF rt_dados IS INITIAL.
      RAISE EXCEPTION TYPE zcx_let_carga
        EXPORTING linha  = 0
                  motivo = 'Arquivo vazio'.
    ENDIF.

  ENDMETHOD.
ENDCLASS.
