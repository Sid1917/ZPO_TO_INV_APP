CLASS zcl_bg_podb DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC .

  PUBLIC SECTION.
    INTERFACES : if_oo_adt_classrun ,
      if_apj_dt_exec_object,
      if_apj_rt_exec_object.
  PROTECTED SECTION.
  PRIVATE SECTION.
    METHODS: update_PODB.
ENDCLASS.



CLASS ZCL_BG_PODB IMPLEMENTATION.


  METHOD if_apj_dt_exec_object~get_parameters.


  ENDMETHOD.


  METHOD if_apj_rt_exec_object~execute.
    DATA: application_log           TYPE REF TO if_bali_log,
          application_log_free_text TYPE REF TO if_bali_free_text_setter.
    TRY.
*        update_PODB( ).
        application_log = cl_bali_log=>create_with_header(
                                       header = cl_bali_header_setter=>create( object = 'XYZ' " Use your custom log object/subobject
                                                                               subobject = 'INSERT' ) ).
        application_log_free_text = cl_bali_free_text_setter=>create(
                                        severity = if_bali_constants=>c_severity_information " Or c_severity_success
                                        text     = 'Sample data inserted successfully.' ).

        application_log->add_item( item = application_log_free_text ).
        cl_bali_log_db=>get_instance( )->save_log(
            log                        = application_log
            assign_to_current_appl_job = abap_true  ).

      CATCH cx_root INTO DATA(lx_error).

    ENDTRY.
  ENDMETHOD.


  METHOD update_PODB.
*    DATA : it_po     TYPE TABLE OF zmm_pogrnmiro,
*           wa_po     TYPE zmm_pogrnmiro,
*           it_xldata TYPE TABLE OF  zmaks_excel_data,
*           wa_xldata TYPE zmaks_excel_data.
*
*    SELECT * FROM zmaks_excel_data
*    INTO TABLE @it_xldata .
*
*    SORT it_xldata  BY line_id .
*    DELETE ADJACENT DUPLICATES FROM it_xldata COMPARING line_id .
*
*    LOOP AT it_xldata ASSIGNING FIELD-SYMBOL(<fs_xldata>).
*      SELECT COUNT(*) FROM zmm_pogrnmiro WHERE id = @<fs_xldata>-line_id.
*      IF sy-subrc IS NOT INITIAL.
**        READ TABLE lt_excel INTO DATA(wa_excel2) INDEX 1.
*        wa_po-id = <fs_xldata>-line_id.
*        wa_po-bukrs = <fs_xldata>-bukrs.
*        wa_po-ekgrp = <fs_xldata>-ekgrp.
*        wa_po-ekorg = <fs_xldata>-ekorg.
*        wa_po-Po_Type = <fs_xldata>-po_type.
*        wa_po-pymt_trm = <fs_xldata>-pymt_trm.
*        wa_po-lifnr = <fs_xldata>-lifnr.
*        wa_po-ap_inv = <fs_xldata>-ap_invoice.
*        SELECT SINGLE suppliername FROM i_supplier
*        WHERE supplier = @wa_po-lifnr
*         INTO @wa_po-name1 .
*
*        MODIFY zmm_pogrnmiro FROM @wa_po .
*        COMMIT WORK.
*      ENDIF.
*
*    ENDLOOP.
  ENDMETHOD.


  METHOD if_oo_adt_classrun~main.
*    DATA : it_po     TYPE TABLE OF zmm_pogrnmiro,
*           wa_po     TYPE zmm_pogrnmiro,
*           it_xldata TYPE TABLE OF  zmaks_excel_data,
*           wa_xldata TYPE zmaks_excel_data.
*
*    SELECT * FROM zmaks_excel_data
*    INTO TABLE @it_xldata .
*
*    SORT it_xldata  BY line_id .
*    DELETE ADJACENT DUPLICATES FROM it_xldata COMPARING line_id .
*
*    LOOP AT it_xldata ASSIGNING FIELD-SYMBOL(<fs_xldata>).
*      SELECT COUNT(*) FROM zmm_pogrnmiro WHERE id = @<fs_xldata>-line_id.
*      IF sy-subrc IS NOT INITIAL.
**        READ TABLE lt_excel INTO DATA(wa_excel2) INDEX 1.
*        wa_po-id = <fs_xldata>-line_id.
*        wa_po-bukrs = <fs_xldata>-bukrs.
*        wa_po-ekgrp = <fs_xldata>-ekgrp.
*        wa_po-ekorg = <fs_xldata>-ekorg.
*        wa_po-Po_Type = <fs_xldata>-po_type.
*        wa_po-pymt_trm = <fs_xldata>-pymt_trm.
*        wa_po-lifnr = <fs_xldata>-lifnr.
*        wa_po-ap_inv = <fs_xldata>-ap_invoice.
*        SELECT SINGLE suppliername FROM i_supplier
*        WHERE supplier = @wa_po-lifnr
*         INTO @wa_po-name1 .
*
*        MODIFY zmm_pogrnmiro FROM @wa_po .
*        COMMIT WORK.
*      ENDIF.
*
*    ENDLOOP.
  ENDMETHOD.
ENDCLASS.
