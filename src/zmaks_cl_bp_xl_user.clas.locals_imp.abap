CLASS lhc_XLHead DEFINITION INHERITING FROM cl_abap_behavior_handler.
  PRIVATE SECTION.

    METHODS get_instance_authorizations FOR INSTANCE AUTHORIZATION
      IMPORTING keys REQUEST requested_authorizations FOR XLHead RESULT result.

    METHODS earlynumbering_create FOR NUMBERING
      IMPORTING entities FOR CREATE XLHead.

    METHODS uploadExcelData FOR MODIFY
      IMPORTING keys FOR ACTION XLHead~uploadExcelData RESULT result.

    METHODS FillFileStatus FOR DETERMINE ON MODIFY
      IMPORTING keys FOR XLHead~FillFileStatus.

    METHODS FillSelectedStatus FOR DETERMINE ON MODIFY
      IMPORTING keys FOR XLHead~FillSelectedStatus.

    METHODS create_potomiro FOR DETERMINE ON SAVE
      IMPORTING keys FOR XLHead~create_potomiro.


ENDCLASS.

CLASS lhc_XLHead IMPLEMENTATION.

  METHOD get_instance_authorizations.
  ENDMETHOD.

  METHOD create_potomiro.

********************************************* Parallel class for PO update **********************************
    DATA(lo_proc1) = NEW cl_abap_parallel( p_percentage = 30 )  .
    DATA: lt_poparallel1 TYPE cl_abap_parallel=>t_in_inst_tab .

    DATA: it_pomiro    TYPE TABLE OF zmm_pogrnmiro,
          wa_pomiro    TYPE zmm_pogrnmiro,
          lv_lifnr(10) TYPE c.
********************************************* Parallel class for PO update **********************************

    " 1. Read Header Data
    READ ENTITIES OF zmaks_i_xl_user IN LOCAL MODE
      ENTITY XLHead
      ALL FIELDS
      WITH CORRESPONDING #( keys )
      RESULT DATA(lt_head).

    " 2. Read Line Items (By Association from Header)
    READ ENTITIES OF zmaks_i_xl_user IN LOCAL MODE
      ENTITY XLHead
      BY \_XLData
      ALL FIELDS
      WITH CORRESPONDING #( keys )
      RESULT DATA(lt_item).

    DATA(it_item2) = lt_item[].
    SORT it_item2 BY Apinvoice .
    GET TIME STAMP FIELD DATA(lv_ts).
    DELETE ADJACENT DUPLICATES FROM it_item2 COMPARING Apinvoice .
    wa_pomiro-created_by = cl_abap_context_info=>get_user_technical_name( ).
    wa_pomiro-created_dt = cl_abap_context_info=>get_system_date( ) .
    wa_pomiro-created_on = lv_ts .
    LOOP AT it_item2 ASSIGNING FIELD-SYMBOL(<fs_item2>).
      TRY.
          DATA(lv_line_id2) = cl_system_uuid=>create_uuid_x16_static( ).
        CATCH cx_uuid_error.
      ENDTRY.
*      IF wa_pomiro IS INITIAL.
      lv_lifnr = |{ <fs_item2>-Lifnr ALPHA = IN }|.
      wa_pomiro-bukrs = <fs_item2>-bukrs.
      wa_pomiro-po_type = <fs_item2>-PoType.
      wa_pomiro-ekorg     = <fs_item2>-ekorg.
      wa_pomiro-ekgrp     = <fs_item2>-ekgrp.
      wa_pomiro-pymt_trm  = <fs_item2>-PymtTrm.
      wa_pomiro-plant     = <fs_item2>-plant.
      wa_pomiro-lifnr     = lv_lifnr.
      wa_pomiro-ap_inv    = <fs_item2>-Apinvoice.
      wa_pomiro-lgort     = <fs_item2>-lgort.
      wa_pomiro-currency  = <fs_item2>-currency.
*        SELECT SINGLE suppliername FROM i_supplier
*      WHERE supplier = @lv_lifnr
*       INTO @wa_pomiro-name1 .
*      ENDIF.
      wa_pomiro-id =  lv_line_id2 .
      wa_pomiro-ap_inv = <fs_item2>-Apinvoice.
      APPEND wa_pomiro TO it_pomiro .
      CLEAR :  wa_pomiro-ap_inv , wa_pomiro-id , lv_line_id2, lv_lifnr .
    ENDLOOP.


    INSERT NEW zcl_pomiro_parallel(  it_potomiro = CORRESPONDING #( it_pomiro )  )
       INTO TABLE lt_poparallel1.

    IF lt_poparallel1 IS NOT INITIAL .

      lo_proc1->run_inst(  EXPORTING p_in_tab = lt_poparallel1
                                   p_debug = abap_false
                          IMPORTING p_out_tab = DATA(lt_finished)  ).
    ENDIF.

    CLEAR : it_item2[] .

  ENDMETHOD.


  METHOD earlynumbering_create.

    DATA(lv_user) = cl_abap_context_info=>get_user_technical_name( ).


    LOOP AT entities ASSIGNING FIELD-SYMBOL(<lfs_entities>).

      APPEND CORRESPONDING #( <lfs_entities> ) TO mapped-xlhead
        ASSIGNING FIELD-SYMBOL(<lfs_xlhead>).

      <lfs_xlhead>-EndUser = lv_user.

      IF <lfs_xlhead>-FileId IS INITIAL.
        TRY.
            <lfs_xlhead>-FileId = cl_system_uuid=>create_uuid_x16_static( ).
          CATCH cx_uuid_error.
            " Do nothing – proceed to next entry
        ENDTRY.
      ENDIF.

    ENDLOOP.


  ENDMETHOD.

  METHOD uploadExcelData.

    DATA:
      lt_rows         TYPE STANDARD TABLE OF string,
      lv_content      TYPE string,
      lo_table_descr  TYPE REF TO cl_abap_tabledescr,
      lo_struct_descr TYPE REF TO cl_abap_structdescr,
      lt_excel        TYPE STANDARD TABLE OF zmaks_excel_data, "zmaks_cl_bp_xl_user=>gty_gr_xl,
      wa_excel        TYPE zmaks_excel_data,
      lt_excel1       TYPE STANDARD TABLE OF zmaks_cl_bp_xl_user=>gty_gr_xl1,
      lt_data         TYPE TABLE FOR CREATE zmaks_i_xl_user\_XLData,
      lv_index        TYPE sy-index,
      lv_posnr        TYPE I_BillingDocumentItem-BillingDocumentItem,
      it_pomiro       TYPE TABLE OF zmm_pogrnmiro,
      wa_pomiro       TYPE zmm_pogrnmiro.


*******************************************BOI DD ******************************************************
    DATA:
      lv_matnr(18) TYPE c,
      lv_lifnr(10) TYPE c,
      pymt_trm     TYPE i_purchaseordertp_2-PaymentTerms.

*******************************************BOI DD END******************************************************

********************************************* Parallel class for PO update **********************************
    DATA(lo_proc1) = NEW cl_abap_parallel( p_percentage = 30 )  .
    DATA: lt_poparallel1 TYPE cl_abap_parallel=>t_in_inst_tab .

********************************************* Parallel class for PO update **********************************

    DATA(n2) = 0.

    FIELD-SYMBOLS:
      <lfs_col_header> TYPE string.

    DATA(lv_user) = cl_abap_context_info=>get_user_technical_name( ).

    READ ENTITIES OF zmaks_i_xl_user IN LOCAL MODE
      ENTITY XLHead
      ALL FIELDS WITH CORRESPONDING #( keys )
      RESULT DATA(lt_file_entity).

    DATA(lv_attachment) = lt_file_entity[ 1 ]-attachment.
    CHECK lv_attachment IS NOT INITIAL.

    " Move Excel Data to Internal Table
    DATA(lo_xlsx) = xco_cp_xlsx=>document->for_file_content(
                      iv_file_content = lv_attachment
                    )->read_access( ).

    DATA(lo_worksheet) = lo_xlsx->get_workbook( )->worksheet->at_position( 1 ).

    DATA(lo_selection_pattern) =
      xco_cp_xlsx_selection=>pattern_builder->simple_from_to( )->get_pattern( ).

    DATA(lo_execute) = lo_worksheet->select(
                         lo_selection_pattern
                       )->row_stream( )->operation->write_to(
*                         REF #( lt_excel )
                          REF #( lt_excel1 )
                       ).

    lo_execute->set_value_transformation(
      xco_cp_xlsx_read_access=>value_transformation->string_value
    )->if_xco_xlsx_ra_operation~execute( ).

    " Get number of columns in upload file for validation
    TRY.
        lo_table_descr ?= cl_abap_tabledescr=>describe_by_data(
*                            p_data = lt_excel
                             p_data = lt_excel1
                          ).

        lo_struct_descr ?= lo_table_descr->get_table_line_type( ).

        DATA(lv_no_of_cols) = lines( lo_struct_descr->components ).

      CATCH cx_sy_move_cast_error.
        " Implement error handling
    ENDTRY.

    DELETE lt_excel1 INDEX 1 .

    CLEAR : wa_pomiro .

    DATA(lt_excel2) = lt_excel1[].

    SORT lt_excel2 BY ap_invoice .
    DELETE ADJACENT DUPLICATES FROM lt_excel2 COMPARING ap_invoice .

    LOOP AT lt_excel2 ASSIGNING FIELD-SYMBOL(<fs_excel2>).
      SELECT COUNT( * ) FROM I_PurchaseOrderAPI01
      WITH PRIVILEGED ACCESS
      WHERE yy1_ap_invoice_pdh = @<fs_excel2>-ap_invoice.
      IF sy-subrc IS INITIAL.
        APPEND VALUE #(
         %tky = lt_file_entity[ 1 ]-%tky
       ) TO failed-xlhead.

        APPEND VALUE #(
          %tky = lt_file_entity[ 1 ]-%tky
          %msg = new_message_with_text(
                   severity = if_abap_behv_message=>severity-error
                   text     = 'Purchase order against the given AP invoice is already created'
                 )
        ) TO reported-xlhead.

        EXIT.
      ENDIF.

    ENDLOOP.

    IF failed-xlhead IS INITIAL .
      LOOP AT lt_excel1 ASSIGNING FIELD-SYMBOL(<fs_excel_n1>).

        n2 += 1.
*      wa_excel-po_item
        lv_lifnr = <fs_excel_n1>-lifnr .
        lv_lifnr = |{ lv_lifnr ALPHA = IN }|.
        pymt_trm = <fs_excel_n1>-pymt_trm .
        pymt_trm = |{ pymt_trm ALPHA = IN }|.
        lv_matnr = <fs_excel_n1>-matnr .
        lv_matnr = |{ lv_matnr ALPHA = IN }|.
        wa_excel-bukrs     = <fs_excel_n1>-bukrs.
        wa_excel-po_type   = <fs_excel_n1>-po_type.
        wa_excel-ekorg     = <fs_excel_n1>-ekorg.
        wa_excel-ekgrp     = <fs_excel_n1>-ekgrp.
        wa_excel-pymt_trm  = <fs_excel_n1>-pymt_trm.
        wa_excel-plant     = <fs_excel_n1>-plant.
        wa_excel-lifnr     = lv_lifnr.
        IF <fs_excel_n1>-postdt IS NOT INITIAL.
          wa_excel-post_dt   = |{ <fs_excel_n1>-postdt+6(4) }{ <fs_excel_n1>-postdt+3(2) }{ <fs_excel_n1>-postdt+0(2) }|.
        ENDIF.
        IF <fs_excel_n1>-invdt IS NOT INITIAL.
          wa_excel-inv_dt   = |{ <fs_excel_n1>-invdt+6(4) }{ <fs_excel_n1>-invdt+3(2) }{ <fs_excel_n1>-invdt+0(2) }|.
        ENDIF.
        wa_excel-bus_place = <fs_excel_n1>-busplace.
        wa_excel-bus_sec = <fs_excel_n1>-bussec.
        wa_excel-pymt_method     = <fs_excel_n1>-pymtmethod .
        wa_excel-ap_invoice = <fs_excel_n1>-ap_invoice.
        wa_excel-acct_assignment = <fs_excel_n1>-acct_assignment.
        wa_excel-matnr     = lv_matnr .
        wa_excel-gr_quantity     = <fs_excel_n1>-gr_quantity.
        wa_excel-rate     = <fs_excel_n1>-rate.
        wa_excel-inv_rate     = <fs_excel_n1>-inv_rate.
        wa_excel-unit_of_measure     = <fs_excel_n1>-unit_of_measure.
        wa_excel-lgort     = <fs_excel_n1>-lgort.
        wa_excel-currency  = <fs_excel_n1>-currency.
        wa_excel-tax_code  = <fs_excel_n1>-tax_code.
        wa_excel-fuel      = <fs_excel_n1>-fuel.
        wa_excel-trans_typ = <fs_excel_n1>-trans_typ.
        wa_excel-engine_no = <fs_excel_n1>-engine_no.
        wa_excel-vin_no    = <fs_excel_n1>-vin_no.
        wa_excel-colour    = <fs_excel_n1>-colour.
        wa_excel-Zdc1           = <fs_excel_n1>-zdc1.
        wa_excel-Zdr1           = <fs_excel_n1>-zdr1.
        wa_excel-Zfa1           = <fs_excel_n1>-zfa1.
        wa_excel-Zia1           = <fs_excel_n1>-zia1.
        wa_excel-Zmf1           = <fs_excel_n1>-zmf1.
        wa_excel-Zot1           = <fs_excel_n1>-zot1.
        wa_excel-Zpf1           = <fs_excel_n1>-zpf1.
        wa_excel-zbuy           = <fs_excel_n1>-zbuy.
        IF wa_pomiro IS INITIAL.
          wa_pomiro-bukrs = <fs_excel_n1>-bukrs.
          wa_pomiro-po_type = <fs_excel_n1>-po_type.
          wa_pomiro-ekorg     = <fs_excel_n1>-ekorg.
          wa_pomiro-ekgrp     = <fs_excel_n1>-ekgrp.
          wa_pomiro-pymt_trm  = <fs_excel_n1>-pymt_trm.
          wa_pomiro-plant     = <fs_excel_n1>-plant.
          wa_pomiro-lifnr     = lv_lifnr.
          wa_pomiro-ap_inv    = <fs_excel_n1>-ap_invoice.
          wa_pomiro-lgort     = <fs_excel_n1>-lgort.
          wa_pomiro-currency  = <fs_excel_n1>-currency.
          SELECT SINGLE suppliername FROM i_supplier
        WHERE supplier = @lv_lifnr
         INTO @wa_pomiro-name1 .
        ENDIF.
        APPEND wa_excel TO lt_excel.
        CLEAR : wa_excel, lv_lifnr, pymt_trm, lv_matnr.

      ENDLOOP.


      " Fill Line ID / Line Number
      TRY.
          DATA(lv_line_id) = cl_system_uuid=>create_uuid_x16_static( ).
        CATCH cx_uuid_error.
      ENDTRY.

      LOOP AT lt_excel ASSIGNING FIELD-SYMBOL(<lfs_excel>).
*      wa_pomiro-id = lv_line_id .
        <lfs_excel>-line_id     = lv_line_id.
        <lfs_excel>-line_no     = sy-tabix.

      ENDLOOP.

      " Prepare Data for Child Entity (XLData)
      lt_data = VALUE #(
        (
          %cid_ref  = keys[ 1 ]-%cid_ref
          %is_draft = keys[ 1 ]-%is_draft
          EndUser   = keys[ 1 ]-EndUser
          FileId    = keys[ 1 ]-FileId
          %target   = VALUE #(
            FOR lwa_excel IN lt_excel
            (
                  "      %cid      = |{ lwa_excel-po_number }_{ lwa_excel-po_item }_{ lwa_excel-site_id }|
              %cid      = keys[ 1 ]-%cid_ref
              %is_draft = keys[ 1 ]-%is_draft
              %data     = VALUE #(
                EndUser        = keys[ 1 ]-EndUser
                FileId         = keys[ 1 ]-FileId
                LineId         = lwa_excel-line_id
                LineNumber     = lwa_excel-line_no
                 Bukrs          = lwa_excel-bukrs
                  PoType         = lwa_excel-po_type
                  Ekorg          = lwa_excel-ekorg
                  Ekgrp          = lwa_excel-ekgrp
                  Lifnr          = lwa_excel-lifnr
                  Postdt         = lwa_excel-post_dt
                  Invdt          = lwa_excel-inv_dt
                  Busplace       = lwa_excel-bus_place
                  Bussec         = lwa_excel-bus_sec
                  Pymtmethod     = lwa_excel-pymt_method
                  Apinvoice      = lwa_excel-ap_invoice
                  Acctassignment = lwa_excel-acct_assignment
                  PymtTrm        = lwa_excel-pymt_trm

                  Plant          = lwa_excel-plant
                  Lgort          = lwa_excel-lgort
                  Matnr          = lwa_excel-matnr

                  GrQuantity     = lwa_excel-gr_quantity
                  UnitOfMeasure  = lwa_excel-unit_of_measure

                  Rate           = lwa_excel-rate
                  InvRate        = lwa_excel-inv_rate
                  Currency       = lwa_excel-currency

                  TaxCode        = lwa_excel-tax_code

                  Zdc1           = lwa_excel-zdc1
                  Zdr1           = lwa_excel-zdr1
                  Zfa1           = lwa_excel-zfa1
                  Zia1           = lwa_excel-zia1
                  Zmf1           = lwa_excel-zmf1
                  Zot1           = lwa_excel-zot1
                  Zpf1           = lwa_excel-zpf1
                  Zbuy           = lwa_excel-zbuy
                  Fuel           = lwa_excel-fuel
                  TransTyp       = lwa_excel-trans_typ
                  EngineNo       = lwa_excel-engine_no
                  VinNo          = lwa_excel-vin_no
                  Colour         = lwa_excel-colour
                  PoNumber       = lwa_excel-po_number
                  PoItem         = lwa_excel-po_item
                  SiteId         = lwa_excel-site_id
                  HeaderText     = lwa_excel-header_text
              )
                       %control = VALUE #(
              EndUser        = if_abap_behv=>mk-on
              FileId         = if_abap_behv=>mk-on
              LineId         = if_abap_behv=>mk-on
              LineNumber     = if_abap_behv=>mk-on
              Bukrs          = if_abap_behv=>mk-on
              PoType         = if_abap_behv=>mk-on
              Ekorg          = if_abap_behv=>mk-on
              Ekgrp          = if_abap_behv=>mk-on
              Lifnr          = if_abap_behv=>mk-on
              Postdt         = if_abap_behv=>mk-on
              Invdt          = if_abap_behv=>mk-on
              busplace       = if_abap_behv=>mk-on
              Bussec         = if_abap_behv=>mk-on
              Pymtmethod     = if_abap_behv=>mk-on
              Apinvoice     = if_abap_behv=>mk-on
              Acctassignment = if_abap_behv=>mk-on
              PymtTrm        = if_abap_behv=>mk-on

              Plant          = if_abap_behv=>mk-on
              Lgort          = if_abap_behv=>mk-on
              Matnr          = if_abap_behv=>mk-on

              GrQuantity     = if_abap_behv=>mk-on
              UnitOfMeasure  = if_abap_behv=>mk-on

              Rate           = if_abap_behv=>mk-on
              InvRate        = if_abap_behv=>mk-on
              Currency       = if_abap_behv=>mk-on

              TaxCode        = if_abap_behv=>mk-on

              Zdc1           = if_abap_behv=>mk-on
              Zdr1           = if_abap_behv=>mk-on
              Zfa1           = if_abap_behv=>mk-on
              Zia1           = if_abap_behv=>mk-on
              Zmf1           = if_abap_behv=>mk-on
              Zot1           = if_abap_behv=>mk-on
              Zpf1           = if_abap_behv=>mk-on
              Zbuy           = if_abap_behv=>mk-on
              Fuel           = if_abap_behv=>mk-on
              TransTyp       = if_abap_behv=>mk-on
              EngineNo       = if_abap_behv=>mk-on
              VinNo          = if_abap_behv=>mk-on
              Colour         = if_abap_behv=>mk-on
              PoNumber       = if_abap_behv=>mk-on
              PoItem         = if_abap_behv=>mk-on
              SiteId         = if_abap_behv=>mk-on
              HeaderText     = if_abap_behv=>mk-on
            )
          )
        )
      )
    ).

      " Delete Existing entry for user if any
      READ ENTITIES OF zmaks_i_xl_user IN LOCAL MODE
        ENTITY XLHead BY \_XLData
        ALL FIELDS WITH CORRESPONDING #( keys )
        RESULT DATA(lt_existing_XLData).

      IF lt_existing_XLData IS NOT INITIAL.

        MODIFY ENTITIES OF zmaks_i_xl_user IN LOCAL MODE
          ENTITY XLData
          DELETE FROM VALUE #(
            FOR lwa_data IN lt_existing_XLData
            (
              %key      = lwa_data-%key
              %is_draft = lwa_data-%is_draft
            )
          )
          MAPPED   DATA(lt_del_mapped)
          REPORTED DATA(lt_del_reported)
          FAILED   DATA(lt_del_failed).

      ENDIF.

      "Add New Entry for XLData (association)
      MODIFY ENTITIES OF zmaks_i_xl_user IN LOCAL MODE
        ENTITY XLHead CREATE BY \_XLData
        AUTO FILL CID WITH lt_data.


      MODIFY ENTITIES OF zmaks_i_xl_user IN LOCAL MODE
        ENTITY XLHead
        UPDATE FROM VALUE #(
          (
            %tky                 = lt_file_entity[ 1 ]-%tky  "keys[ 1 ]-%tky
            FileStatus           = 'File Uploaded'
            %control-FileStatus  = if_abap_behv=>mk-on
          )
        )
        MAPPED DATA(lt_upd_mapped)
        FAILED DATA(lt_upd_failed)
        REPORTED DATA(lt_upd_reported).

      "Read Updated Entry
      READ ENTITIES OF zmaks_i_xl_user IN LOCAL MODE
        ENTITY XLHead
        ALL FIELDS WITH CORRESPONDING #( keys )
        RESULT DATA(lt_updated_XLHead).

      "Send Status back to front end
      result = VALUE #(
        FOR lwa_upd_head IN lt_updated_XLHead
        (
          %tky      = lwa_upd_head-%tky
          %is_draft = lwa_upd_head-%is_draft
          %param    = lwa_upd_head
        )
      ).
    ENDIF.
*    DATA(it_excel2) = lt_excel[].
*    SORT it_excel2 BY ap_invoice .
*    DELETE ADJACENT DUPLICATES FROM it_excel2 COMPARING ap_invoice .

*    wa_pomiro-created_by = cl_abap_context_info=>get_user_technical_name( ).
*    wa_pomiro-created_on = cl_abap_context_info=>get_system_time( ) .
*    LOOP AT it_excel2 ASSIGNING FIELD-SYMBOL(<fs_excel2>).
*      TRY.
*          DATA(lv_line_id2) = cl_system_uuid=>create_uuid_x16_static( ).
*        CATCH cx_uuid_error.
*      ENDTRY.
*      wa_pomiro-id =  lv_line_id2 .
*      wa_pomiro-ap_inv = <fs_excel2>-ap_invoice.
*      APPEND wa_pomiro TO it_pomiro .
*      CLEAR :  wa_pomiro-ap_inv , wa_pomiro-id , lv_line_id2 .
*    ENDLOOP.
*
*
*    INSERT NEW zcl_pomiro_parallel(  it_potomiro = CORRESPONDING #( it_pomiro )  )
*       INTO TABLE lt_poparallel1.
*
*    IF lt_poparallel1 IS NOT INITIAL .
*
*      lo_proc1->run_inst(  EXPORTING p_in_tab = lt_poparallel1
*                                   p_debug = abap_false
*                          IMPORTING p_out_tab = DATA(lt_finished)  ).
*    ENDIF.




  ENDMETHOD.

  METHOD FillFileStatus.

    " Read the data to be modified
    READ ENTITIES OF zmaks_i_xl_user IN LOCAL MODE
      ENTITY XLHead
      FIELDS ( EndUser FileStatus )
      WITH CORRESPONDING #( keys )
      RESULT DATA(lt_user).

    " Update File Status
    LOOP AT lt_user INTO DATA(ls_user).

      MODIFY ENTITIES OF zmaks_i_xl_user IN LOCAL MODE
        ENTITY XLHead
        UPDATE FIELDS ( FileStatus )
        WITH VALUE #(
          (
            %tky                   = ls_user-%tky
            %data-FileStatus       = 'File Not Selected'
            %control-FileStatus    = if_abap_behv=>mk-on
          )
        ).

    ENDLOOP.

  ENDMETHOD.

  METHOD FillSelectedStatus.
    " Delete existing XLData (if any)
    READ ENTITIES OF zmaks_i_xl_user IN LOCAL MODE
      ENTITY XLHead BY \_XLData
      ALL FIELDS WITH CORRESPONDING #( keys )
      RESULT DATA(lt_existing_xldata).

    IF lt_existing_xldata IS NOT INITIAL.

      MODIFY ENTITIES OF zmaks_i_xl_user IN LOCAL MODE
        ENTITY XLData
        DELETE FROM VALUE #(
          FOR lwa_data IN lt_existing_xldata
          (
            %key        = lwa_data-%key
            %is_draft   = lwa_data-%is_draft
          )
        ).

    ENDIF.

    " Read XLHead entities and change file status
    READ ENTITIES OF zmaks_i_xl_user IN LOCAL MODE
      ENTITY XLHead
      ALL FIELDS WITH CORRESPONDING #( keys )
      RESULT DATA(lt_xlhead).

    " Update File Status
    LOOP AT lt_xlhead INTO DATA(ls_xlhead).

      MODIFY ENTITIES OF zmaks_i_xl_user IN LOCAL MODE
        ENTITY XLHead
        UPDATE FIELDS ( FileStatus )
        WITH VALUE #(
          (
            %tky = ls_xlhead-%tky
            %data-FileStatus = COND #(
              WHEN ls_xlhead-Attachment IS INITIAL
                THEN 'File Not Selected'
              ELSE
                'File Selected'
            )
            %control-FileStatus = if_abap_behv=>mk-on
          )
        ).

    ENDLOOP.

  ENDMETHOD.

ENDCLASS.
