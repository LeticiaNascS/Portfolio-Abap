class ZCX_LET_EMPRESA definition
  public
  inheriting from CX_STATIC_CHECK
  create public .

public section.

  data BUKRS type BUKRS .

  methods CONSTRUCTOR
    importing
      !TEXTID like TEXTID optional
      !PREVIOUS like PREVIOUS optional
      !BUKRS type BUKRS optional .
protected section.
private section.
ENDCLASS.



CLASS ZCX_LET_EMPRESA IMPLEMENTATION.


  method CONSTRUCTOR.
CALL METHOD SUPER->CONSTRUCTOR
EXPORTING
TEXTID = TEXTID
PREVIOUS = PREVIOUS
.
me->BUKRS = BUKRS .
  endmethod.
ENDCLASS.
