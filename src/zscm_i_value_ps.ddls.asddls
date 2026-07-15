@AbapCatalog.viewEnhancementCategory: [#NONE]
@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'View Entity Reciept and Issue Value'
@Metadata.ignorePropagatedAnnotations: true
define view entity ZSCM_I_VALUE_PS
  with parameters
    p_from_date : abap.dats,
    p_to_date   : abap.dats,
    p_view      : abap.char(10)
  as select from I_GLAccountLineItem as data
{
  CompanyCode,
  Plant,
  GLAccount,
  Product as Material,
//  @Semantics.quantity.unitOfMeasure: 'Unit'
   cast( sum( case when DebitCreditCode = 'S' then ValuationQuantity  end )  as abap.dec(17,3) )         as Quantity_NHAP,
//  @Semantics.quantity.unitOfMeasure: 'Unit'
  cast( sum( case when DebitCreditCode = 'H' then   ValuationQuantity * -1  end  )   as abap.dec(17,3) )        as Quantity_XUAT,
//  BaseUnit                                                                     as Unit,
  @Semantics.amount.currencyCode: 'Currency'
   sum( case when DebitCreditCode = 'S' then AmountInCompanyCodeCurrency  end ) as amount_NHAP,
  @Semantics.amount.currencyCode: 'Currency'
  sum( case when DebitCreditCode = 'H' then   AmountInCompanyCodeCurrency * -1  end ) as amount_XUAT,
  CompanyCodeCurrency                                                          as Currency
}
where
          data.PostingDate   >= $parameters.p_from_date
  and     data.PostingDate   <= $parameters.p_to_date
  and     GLAccount          like '15%'
 
and SourceLedger = '0L'
and Ledger = '0L'
and 
 ( ( ( AccountingDocumentType <> 'WA' and AccountingDocumentType <> 'CO' and AccountingDocumentType <> 'PB' ) and DebitCreditCode = 'S' )
   or(  DebitCreditCode = 'H' and 
                (
                      $parameters.p_view =    'COMP'
                  and OffsettingAccount          not like '152%'
                )
                or
                (
                      $parameters.p_view =    'PLANT'
                )) )

and Product is not initial
group by
  CompanyCode,
  Plant,
  GLAccount,
  Product,
//  BaseUnit,
  CompanyCodeCurrency
