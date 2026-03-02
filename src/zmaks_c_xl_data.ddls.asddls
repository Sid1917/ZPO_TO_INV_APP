@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Projection Entity - Excel Data'
@Metadata.ignorePropagatedAnnotations: true
@Metadata.allowExtensions: true
define view entity ZMAKS_C_XL_DATA
  as projection on ZMAKS_I_XL_DATA
{
  key EndUser,
  key FileId,
  key LineId,
  key LineNumber,
      Bukrs,
      PoType,
      Ekorg,
      Ekgrp,
      Lifnr,
      Postdt,
      invdt,
      Busplace,
      Bussec,
      Pymtmethod,
      Apinvoice,
      Acctassignment,
      PymtTrm,
      Plant,
      Lgort,
      Matnr,
      GrQuantity,
      UnitOfMeasure,
      @Semantics.amount.currencyCode : 'Currency'
      Rate,
      @Semantics.amount.currencyCode : 'Currency'
      InvRate,
      Currency,
      TaxCode,
      @Semantics.amount.currencyCode : 'Currency'
      Zdc1,
      @Semantics.amount.currencyCode : 'Currency'
      Zdr1,
      @Semantics.amount.currencyCode : 'Currency'
      Zfa1,
      @Semantics.amount.currencyCode : 'Currency'
      Zia1,
      @Semantics.amount.currencyCode : 'Currency'
      Zmf1,
      @Semantics.amount.currencyCode : 'Currency'
      Zot1,
      @Semantics.amount.currencyCode : 'Currency'
      Zpf1,
      @Semantics.amount.currencyCode : 'Currency'
      Zbuy,
      Fuel,
      TransTyp,
      EngineNo,
      VinNo,
      Colour,
      PoNumber,
      PoItem,
      SiteId,
      HeaderText,
      grn,
      invoice,

      /* Associations */
      _XLUser : redirected to parent ZMAKS_C_XL_USER
}
