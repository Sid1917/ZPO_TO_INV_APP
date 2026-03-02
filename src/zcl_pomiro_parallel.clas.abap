CLASS zcl_pomiro_parallel DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC .

  PUBLIC SECTION.
    TYPES: BEGIN OF ty_result,
             id(1)    TYPE c,
             mess(50) TYPE c,
             po(10)   TYPE c,
             grn(10)  TYPE c,
             inv(10)  TYPE c,
           END OF ty_result.
    TYPES : tt_result TYPE STANDARD TABLE OF ty_result WITH EMPTY KEY,
            tt_pomiro TYPE STANDARD TABLE OF zmm_pogrnmiro WITH EMPTY KEY.

    DATA : it_po     TYPE TABLE OF zmaks_excel_data,
           wa_po     TYPE zmaks_excel_data,
           it_result TYPE TABLE OF ty_RESULT,
           wa_result TYPE ty_RESULT,
           it_pomiro TYPE tt_pomiro,
           wa_pomiro LIKE LINE OF it_pomiro,
           it_miro   TYPE tt_pomiro,
           wa_miro   LIKE LINE OF it_pomiro.

    INTERFACES if_serializable_object .
    INTERFACES if_abap_parallel .

    METHODS constructor
      IMPORTING
        it_potomiro TYPE tt_pomiro OPTIONAL
        gt_miro     TYPE tt_pomiro OPTIONAL.
    METHODS create_supinv.

  PROTECTED SECTION.
  PRIVATE SECTION.
ENDCLASS.



CLASS ZCL_POMIRO_PARALLEL IMPLEMENTATION.


  METHOD constructor.
    it_pomiro = it_potomiro .
    it_miro = gt_miro.
  ENDMETHOD.


  METHOD if_abap_parallel~do.
    IF it_pomiro[] IS NOT INITIAL.
      LOOP AT it_pomiro ASSIGNING FIELD-SYMBOL(<fs_miro>).
        SELECT COUNT( * ) FROM zmm_pogrnmiro WHERE id = @<fs_miro>-id.
        IF sy-subrc IS NOT INITIAL.
          SELECT SINGLE * FROM i_supplier
          WITH PRIVILEGED ACCESS
          WHERE Supplier = @<fs_miro>-lifnr
          INTO @DATA(wa_supplier).
          <fs_miro>-name1 = wa_supplier-SupplierName .
          MODIFY zmm_pogrnmiro FROM @<fs_miro> .
          COMMIT WORK.
        ENDIF.
      ENDLOOP.
    ENDIF.

    IF it_miro[] IS NOT INITIAL.
      CALL METHOD create_supinv.

    ENDIF.

  ENDMETHOD.


  METHOD create_supinv.
    TYPES : BEGIN OF ty_msg,
              docid(10) TYPE c,
              belnr     TYPE belnr_d,
              msgty(1)  TYPE c,
              msg(200)  TYPE c,
            END OF ty_msg.

    DATA : wa_ppomiro       TYPE zmm_pogrnmiro,
           it_pomiro        TYPE TABLE OF zmm_pogrnmiro,
           lv_result        TYPE string,
           it_msg           TYPE STANDARD TABLE OF ty_msg,
           wa_msg           TYPE ty_msg,
           lv_posnr         TYPE posnr,
           lv_gross_amt(13) TYPE p DECIMALS 2,
           lv_tax_amt(13)   TYPE p DECIMALS 2,
           it_log           TYPE TABLE OF zdb_po_log,
           wa_log           TYPE zdb_po_log.

    DATA(lv_today) = cl_abap_context_info=>get_system_date( ).

    SELECT * FROM zmm_pogrnmiro
    FOR ALL ENTRIES IN @it_miro
    WHERE ap_inv = @it_miro-ap_inv
    AND   mirodoc = ''
*    WHERE created_on = @lv_today
*    WHERE   miro_ind = 'X'
*    AND   mirodoc = ''
    INTO TABLE @DATA(it_pogrnmiro).

*    DELETE it_pogrnmiro WHERE mirodoc = ''.

    SELECT * FROM zmaks_excel_data
       FOR ALL ENTRIES IN @it_pogrnmiro
       WHERE ap_invoice = @it_pogrnmiro-ap_inv
       INTO TABLE @DATA(it_maks).

    DATA ls_invoice TYPE STRUCTURE FOR ACTION IMPORT i_supplierinvoicetp~create.
    DATA lt_invoice TYPE TABLE FOR ACTION IMPORT i_supplierinvoicetp~create.

    DATA: lt_items        LIKE  ls_invoice-%param-_itemswithporeference,
          wa_items        LIKE LINE OF lt_items,
          lv_miro_item(6) TYPE c,
          lv_migo_item(4) TYPE c,
          lv_postdt       TYPE sy-datum.

    SORT it_maks BY line_id line_no .

    IF it_pogrnmiro[] IS NOT INITIAL.

      LOOP AT it_pogrnmiro ASSIGNING FIELD-SYMBOL(<fs_miro>).
        TRY.
            DATA(lv_cid) = cl_uuid_factory=>create_system_uuid( )->create_uuid_x16( ).
          CATCH cx_uuid_error.
            "Error handling
        ENDTRY.
        READ TABLE it_maks INTO DATA(wa_maks1) WITH KEY ap_invoice = <fs_miro>-ap_inv.
        IF wa_maks1-post_dt IS INITIAL.
          wa_maks1-post_dt =  cl_abap_context_info=>get_system_date(  ).
        ENDIF.
        IF wa_maks1-inv_dt IS INITIAL.
          wa_maks1-inv_dt =  cl_abap_context_info=>get_system_date(  ).
        ENDIF.
        ls_invoice-%cid = lv_cid.
        ls_invoice-%param-supplierinvoiceiscreditmemo = abap_false.
        ls_invoice-%param-companycode                 = <fs_miro>-bukrs.
        ls_invoice-%param-invoicingparty              = <fs_miro>-Lifnr.
        ls_invoice-%param-postingdate                 = wa_maks1-post_dt .
        ls_invoice-%param-documentdate                = wa_maks1-inv_dt .
*        ls_invoice-%param-          = wa_maks1-inv_dt .
*        ls_invoice-%param-documentcurrency            = <fs_miro>-Currency.
**        ls_invoice-%param-invoicegrossamount          = <fs_miro>-Quantity * <fs_miro>-Rate.
*        ls_invoice-%param-invoicegrossamount = <fs_maks>-inv_rate .
        ls_invoice-%param-taxiscalculatedautomatically    = abap_true.
        ls_invoice-%param-supplierinvoiceidbyinvcgparty   = <fs_miro>-ap_inv.
        ls_invoice-%param-BusinessPlace                   = wa_maks1-bus_place.
        ls_invoice-%param-BusinessSectionCode             = wa_maks1-bus_sec.
        ls_invoice-%param-PaymentMethod                   = 'C'.
        ls_invoice-%param-TaxDeterminationDate            = cl_abap_context_info=>get_system_date(  ).  "wa_maks1-pymt_method.
        LOOP AT it_maks ASSIGNING FIELD-SYMBOL(<fs_maks>) WHERE ap_invoice = <fs_miro>-ap_inv.

          lv_posnr += 10 .
          lv_miro_item += 1.
          lv_migo_item += 1.
          lv_miro_item = |{ lv_miro_item ALPHA = IN }|.
          lv_migo_item = |{ lv_migo_item ALPHA = IN }|.
          lv_posnr = |{ lv_posnr ALPHA = IN }|.
          CASE <fs_maks>-tax_code.

              " -------- 0% GST --------
            WHEN 'X0' OR 'Y0'.
              lv_tax_amt = <fs_maks>-rate * '0.00'.

              " -------- 3% GST --------
            WHEN 'X1' OR 'Y1' OR 'Z0' OR 'Z5'.
              lv_tax_amt = <fs_maks>-rate * '0.03'.

              " -------- 5% GST --------
            WHEN 'X2' OR 'Y2' OR 'Z1' OR 'Z6'.
              lv_tax_amt = <fs_maks>-rate * '0.05'.

              " -------- 12% GST --------
            WHEN 'X3' OR 'Y3' OR 'Z2' OR 'Z7'.
              lv_tax_amt = <fs_maks>-rate * '0.12'.

              " -------- 18% GST --------
            WHEN 'X4' OR 'Y4' OR 'Z3' OR 'Z8'.
              lv_tax_amt = <fs_maks>-rate * '0.18'.

              " -------- 28% GST --------
            WHEN 'X5' OR 'Y5' OR 'Z4' OR 'Z9'.
              lv_tax_amt = <fs_maks>-rate * '0.28'.

              " -------- 40% GST --------
            WHEN 'X6' OR 'Y6'.
              lv_tax_amt = <fs_maks>-rate * '0.40'.

          ENDCASE.


*          IF <fs_maks>-tax_code = 'X4' OR <fs_maks>-tax_code = 'Y4'.
*            lv_tax_amt = <fs_maks>-rate * '0.18' .
*          ENDIF.

          lv_gross_amt += <fs_maks>-rate + lv_tax_amt .
          APPEND VALUE #(
           supplierinvoiceitem         = lv_miro_item
           purchaseorder               = <fs_miro>-ebeln
           purchaseorderitem           = lv_posnr
           ReferenceDocument           = <fs_miro>-mblnr
           ReferenceDocumentFiscalYear = <fs_miro>-mjahr
           ReferenceDocumentItem       = lv_migo_item
           documentcurrency            = <fs_maks>-currency
           supplierinvoiceitemamount   = <fs_maks>-rate
           purchaseorderquantityunit   = <fs_maks>-unit_of_measure
           quantityinpurchaseorderunit = <fs_maks>-gr_quantity
           taxcode                     = <fs_maks>-tax_code
         ) TO lt_items.

          ls_invoice-%param-documentcurrency            = <fs_maks>-currency.

          CLEAR : lv_tax_amt .
        ENDLOOP.
        ls_invoice-%param-invoicegrossamount          = lv_gross_amt.
        ls_invoice-%param-_itemswithporeference = lt_items[].
        INSERT ls_invoice INTO TABLE lt_invoice.
        MODIFY ENTITIES OF I_SupplierInvoiceTP PRIVILEGED
        ENTITY supplierinvoice
        EXECUTE create FROM lt_invoice
        FAILED DATA(ls_failed)
        REPORTED DATA(ls_reported)
        MAPPED DATA(ls_mapped).

        IF ls_failed IS NOT INITIAL.
          CLEAR : lv_posnr.
          LOOP AT ls_reported-supplierinvoice ASSIGNING FIELD-SYMBOL(<ls_reported_deep>).
            TRY.
                DATA(lv_cid2) = cl_uuid_factory=>create_system_uuid( )->create_uuid_x16( ).
              CATCH cx_uuid_error.
                "Error handling
            ENDTRY.
            lv_posnr = lv_posnr + 10 .
            lv_result = <ls_reported_deep>-%msg->if_message~get_text( ).
            wa_log-fileid = <fs_miro>-id.
            wa_log-linenumber = lv_posnr.
            wa_log-id = lv_cid2 .
            wa_log-ap_invoice = <fs_miro>-ap_inv .
            wa_log-po = <fs_miro>-ebeln.
            wa_log-grn_101 = <fs_miro>-mblnr.
            wa_log-matyear = <fs_miro>-mjahr.
*            wa_log-miro = <fs_miro>-mirodoc.
*            wa_log-miro_year = <fs_miro>-miro_year.
            wa_log-mess  =  lv_result .
            APPEND wa_log TO it_log .
            CLEAR : wa_log , lv_cid2 .
          ENDLOOP.


        ELSE.
          COMMIT ENTITIES BEGIN
          RESPONSE OF i_supplierinvoicetp
          FAILED DATA(lt_commit_failed)
          REPORTED DATA(lt_commit_reported).


          IF lt_commit_reported IS NOT INITIAL.
            CLEAR : lv_posnr .
            LOOP AT lt_commit_reported-supplierinvoice ASSIGNING FIELD-SYMBOL(<ls_invoice>).
              IF <ls_invoice>-SupplierInvoice IS NOT INITIAL.
                <fs_miro>-mirodoc = <ls_invoice>-SupplierInvoice .
                lv_posnr = lv_posnr + 10 .
                TRY.
                    lv_cid2 = cl_uuid_factory=>create_system_uuid( )->create_uuid_x16( ).
                  CATCH cx_uuid_error.
                    "Error handling
                ENDTRY.
                wa_log-fileid = <fs_miro>-id.
                wa_log-linenumber = lv_posnr .
                wa_log-id = lv_cid2 .
                wa_log-ap_invoice = <fs_miro>-ap_inv .
                wa_log-po = <fs_miro>-ebeln.
                wa_log-grn_101 = <fs_miro>-mblnr.
                wa_log-matyear = <fs_miro>-mjahr.
                wa_log-miro = <fs_miro>-mirodoc.
                wa_log-miro_year = <ls_invoice>-SupplierInvoiceFiscalYear.
                wa_log-mess  = 'Supplier invoice created successfully'.
                APPEND wa_log TO it_log .
                CLEAR : wa_log , lv_cid2 .

              ELSE.

              ENDIF.

            ENDLOOP.

          ENDIF.
*        ENDIF.
          COMMIT ENTITIES END.
        ENDIF.

        IF it_log[] IS NOT INITIAL.
          MODIFY zdb_po_log FROM TABLE @it_log.
          COMMIT WORK.

        ENDIF.
        CLEAR : lt_invoice[], ls_failed , ls_reported , ls_mapped , lt_commit_failed , lt_commit_reported, it_log,
        lv_gross_amt, lv_tax_amt, lv_posnr, lv_migo_item, lv_miro_item, lt_commit_reported , lt_commit_failed,
        lt_items .
      ENDLOOP.
    ENDIF.


  ENDMETHOD.
ENDCLASS.
