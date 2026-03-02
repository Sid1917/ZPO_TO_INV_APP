CLASS zmaks_cl_bp_xl_user DEFINITION PUBLIC ABSTRACT FINAL FOR BEHAVIOR OF zmaks_i_xl_user.
  PUBLIC SECTION.
    TYPES: BEGIN OF gty_gr_xl1,
             bukrs           TYPE string,
             po_type         TYPE string,
             ekorg           TYPE string,
             ekgrp           TYPE string,
             lifnr           TYPE string,
             Postdt          TYPE string,
             Invdt           TYPE string,
             Busplace        TYPE string,
             Bussec          TYPE string,
             Pymtmethod      TYPE string,
             ap_invoice      TYPE string,
             acct_assignment TYPE string,
             pymt_trm        TYPE string,

             plant           TYPE string,
             lgort           TYPE string,   " Internal Use during Upload
             matnr           TYPE string,   " Internal Use during Upload

             gr_quantity     TYPE string,
             unit_of_measure TYPE string,

             rate            TYPE string,
             inv_rate        TYPE string,
             currency        TYPE string,

             tax_code        TYPE string,

             zdc1            TYPE string,
             zdr1            TYPE string,
             zfa1            TYPE string,
             zia1            TYPE string,
             zmf1            TYPE string,
             zot1            TYPE string,
             zpf1            TYPE string,
             zbuy            TYPE string,
             fuel            TYPE string,
             trans_typ       TYPE string,
             engine_no       TYPE string,
             vin_no          TYPE string,
             colour          TYPE string,
           END OF gty_gr_xl1.

    TYPES: BEGIN OF gty_gr_xl,
             po_number       TYPE string,
             po_item         TYPE string,
             gr_quantity     TYPE string,
             unit_of_measure TYPE string,
             site_id         TYPE string,
             header_text     TYPE string,
             line_number     TYPE string,   " Internal Use during Upload
             line_id         TYPE string,   " Internal Use during Upload
             grn             TYPE string,
             invoice         TYPE string,
           END OF gty_gr_xl.

    TYPES: BEGIN OF ty_po_item,
             purchaseorderitem          TYPE string,      " '10'
             plant                      TYPE string,      " MB02
             storagelocation            TYPE string,      " MB02
             materialgroup              TYPE string,      " LM011
             orderquantity              TYPE string,      " 1
             purchaseorderquantityunit  TYPE string,      " EA
             orderpriceunit             TYPE string,      " EA
             netpriceamount             TYPE string,        " 100000
             taxcode                    TYPE string,      " X4
             goodsreceiptisexpected     TYPE abap_bool,   " true / false
             goodsreceiptisnonvaluated  TYPE abap_bool,
             invoiceisexpected          TYPE abap_bool,
             invoiceisgoodsreceiptbased TYPE abap_bool,
             material                   TYPE string,      " 7100000013
           END OF ty_po_item.

    TYPES ty_t_po_item TYPE STANDARD TABLE OF ty_po_item WITH EMPTY KEY.

    TYPES: BEGIN OF ty_po_header,
             companycode                   TYPE string,
             purchaseordertype             TYPE string,
             supplier                      TYPE string,
             language                      TYPE string,
             paymentterms                  TYPE string,
             purchasingorganization        TYPE string,
             purchasinggroup               TYPE string,
             purchaseorderdate             TYPE string,
             documentcurrency              TYPE string,
             exchangerateisfixed           TYPE abap_bool,
             validitystartdate             TYPE string,
             validityenddate               TYPE string,
             addresscorrespondencelanguage TYPE string,
             purchasingcompletenessstatus  TYPE abap_bool,

             " 🔗 OData association
             to_purchaseorderitem          TYPE ty_t_po_item,
           END OF ty_po_header.

    CLASS-DATA mapped_purchase_order1 TYPE RESPONSE FOR MAPPED i_purchaseordertp_2.
    CLASS-DATA mapped_material_document1 TYPE RESPONSE FOR MAPPED i_materialdocumenttp.
    CLASS-DATA mapped_invoice1   TYPE RESPONSE FOR MAPPED           i_billingdocumenttp.



ENDCLASS.



CLASS ZMAKS_CL_BP_XL_USER IMPLEMENTATION.
ENDCLASS.
