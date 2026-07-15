@AbapCatalog.viewEnhancementCategory: [#NONE]
@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'View Entity Open Value SCM'
@Metadata.ignorePropagatedAnnotations: true
define view entity ZSCM_I_VALUE_DK
with parameters
    p_from_date : abap.dats,
    p_to_date   : abap.dats,
    p_type : abap.char(10)
//    p_view : abap.char(10)
as select from I_GLAccountLineItem as data
{
    CompanyCode,
    Plant,
    GLAccount,
    Product as Material,
//    @Semantics.quantity.unitOfMeasure: 'Unit'
   cast( sum(  ValuationQuantity  ) as abap.dec(17,3) ) as Quantity,
//   BaseUnit as Unit,
   @Semantics.amount.currencyCode: 'Currency'
   sum( AmountInCompanyCodeCurrency ) as amount,
   CompanyCodeCurrency as Currency
}
where ( ( $parameters.p_type = 'DK' and data.PostingDate < $parameters.p_from_date )
   or ( $parameters.p_type = 'CK' and data.PostingDate <= $parameters.p_to_date )
   )
and GLAccount like '15%' 
and SourceLedger = '0L'
and Ledger = '0L'
and Product is not initial
and AccountingDocumentType <>   'PR'
group by CompanyCode,
    Plant,
    Product,
    GLAccount,
//    BaseUnit,
    CompanyCodeCurrency
