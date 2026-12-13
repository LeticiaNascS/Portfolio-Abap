*&---------------------------------------------------------------------*
*& Report Z_LETICIA
*&---------------------------------------------------------------------*
*&
*&---------------------------------------------------------------------*
REPORT Z_LETICIA.

PARAMETERS p_bukrs TYPE bukrs OBLIGATORY DEFAULT '1710'.

START-OF-SELECTION.


  SELECT SINGLE waers
    FROM t001
    WHERE bukrs = @p_bukrs
    INTO @DATA(lv_moeda).

  IF sy-subrc <> 0.
    WRITE: / 'Empresa', p_bukrs, 'nao encontrada na T001.'.
    RETURN.
  ENDIF.

  SELECT lifnr, belnr, gjahr, budat, shkzg, dmbtr, wrbtr, waers
    FROM bsik_view
    WHERE bukrs = @p_bukrs
    ORDER BY lifnr, belnr
    INTO TABLE @DATA(lt_abertos).

  IF lt_abertos IS INITIAL.
    WRITE: / 'Nenhuma partida em aberto para a empresa', p_bukrs.
    RETURN.
  ENDIF.

  WRITE: /  'Partidas em aberto de fornecedores'.
  WRITE: /  'Empresa:', p_bukrs, '    Moeda interna:', lv_moeda,
         /  'Itens encontrados:', lines( lt_abertos ).
  ULINE.

  WRITE: /1(10)  'Fornecedor',
         13(10)  'Documento',
         25(4)   'Ano',
         31(10)  'Lancamento',
         43(3)   'D/C',
         50(13)  'Montante MI',
         70(13)  'Montante doc'.
  ULINE.

  LOOP AT lt_abertos INTO DATA(ls_item).
    WRITE: /1(10)  ls_item-lifnr,
           13(10)  ls_item-belnr,
           25(4)   ls_item-gjahr,
           31(10)  ls_item-budat,
           43(3)   ls_item-shkzg,
           50      ls_item-dmbtr CURRENCY lv_moeda,
           70      ls_item-wrbtr CURRENCY ls_item-waers.
  ENDLOOP.

  ULINE.
  WRITE: / 'S = debito   H = credito'.
