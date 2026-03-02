@AbapCatalog.viewEnhancementCategory: [#NONE]
@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Interface View - Excel Data'
@Metadata.ignorePropagatedAnnotations: true
@ObjectModel.usageType: {
  serviceQuality: #X,
  sizeCategory: #S,
  dataClass: #MIXED
}
define view entity ZMAKS_I_XL_DATA
  as select from zmaks_excel_data
  association to parent ZMAKS_I_XL_USER as _XLUser on  $projection.EndUser = _XLUser.EndUser
                                                   and $projection.FileId  = _XLUser.FileId
{
  key end_user        as EndUser,
  key file_id         as FileId,
  key line_id         as LineId,
  key line_no         as LineNumber,
      bukrs           as Bukrs,
      po_type         as PoType,
      ekorg           as Ekorg,
      ekgrp           as Ekgrp,
      lifnr           as Lifnr,
      post_dt         as Postdt,
      inv_dt          as Invdt,
      bus_place       as Busplace,
      bus_sec         as Bussec,
      pymt_method     as Pymtmethod,
      ap_invoice      as Apinvoice,
      acct_assignment as Acctassignment,
      pymt_trm        as PymtTrm,

      plant           as Plant,
      lgort           as Lgort,
      matnr           as Matnr,

      gr_quantity     as GrQuantity,
      unit_of_measure as UnitOfMeasure,

      @Semantics.amount.currencyCode : 'Currency'
      rate            as Rate,

      @Semantics.amount.currencyCode : 'Currency'
      inv_rate        as InvRate,

      currency        as Currency,

      tax_code        as TaxCode,

      @Semantics.amount.currencyCode : 'Currency'
      zdc1            as Zdc1,

      @Semantics.amount.currencyCode : 'Currency'
      zdr1            as Zdr1,

      @Semantics.amount.currencyCode : 'Currency'
      zfa1            as Zfa1,

      @Semantics.amount.currencyCode : 'Currency'
      zia1            as Zia1,

      @Semantics.amount.currencyCode : 'Currency'
      zmf1            as Zmf1,

      @Semantics.amount.currencyCode : 'Currency'
      zot1            as Zot1,

      @Semantics.amount.currencyCode : 'Currency'
      zpf1            as Zpf1,
      @Semantics.amount.currencyCode : 'Currency'
      zbuy            as Zbuy,

      fuel            as Fuel,
      trans_typ       as TransTyp,
      engine_no       as EngineNo,
      vin_no          as VinNo,
      colour          as Colour,
      po_number       as PoNumber,
      po_item         as PoItem,
      //      gr_quantity     as GrQuantity,
      //      unit_of_measure as UnitOfMeasure,
      site_id         as SiteId,
      header_text     as HeaderText,
      grn_no          as grn,
      inv_no          as invoice,

      _XLUser
}
