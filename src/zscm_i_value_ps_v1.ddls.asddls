@AbapCatalog.viewEnhancementCategory: [#NONE]
@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'Receipt and Issue Value Material'
@Metadata.ignorePropagatedAnnotations: true
define view entity ZSCM_I_VALUE_PS_V1
  with parameters
    p_from_date : abap.dats,
    p_to_date   : abap.dats,
    p_type      : abap.char(10),
    p_view      : abap.char(10)
  as select from    I_GLAccountLineItem      as data
    left outer join I_MaterialDocumentItem_2 as mdi on  data.ReferenceDocument   = mdi.MaterialDocument
                                                    and mdi.MaterialDocumentItem = substring(
      data.ReferenceDocumentItem, 3, 4
    )
{
  data.CompanyCode,
  data.Plant,
  data.GLAccount,
  data.Product                                                   as Material,
  cast( sum( data.ValuationQuantity )  as abap.dec(17,3) )       as Quantity_NHAP,
  cast( sum(   data.ValuationQuantity    )   as abap.dec(17,3) ) as Quantity_XUAT,
  @Semantics.amount.currencyCode: 'Currency'
  sum(  data.AmountInCompanyCodeCurrency  )                      as amount_NHAP,
  @Semantics.amount.currencyCode: 'Currency'
  sum(   data.AmountInCompanyCodeCurrency   )                    as amount_XUAT,
  data.CompanyCodeCurrency                                       as Currency
}
where
                  data.PostingDate            >= $parameters.p_from_date
  and             data.PostingDate            <= $parameters.p_to_date
  and             data.GLAccount              like '15%'
  and             data.SourceLedger           =    '0L'
  and             data.Ledger                 =    '0L'
  and(
    (
      (
        (
          (
                  data.AccountingDocumentType =    'RE'
            or    data.AccountingDocumentType =    'WE'
            or    data.AccountingDocumentType =    'ML'
            or(
                  data.AccountingDocumentType =    'WA'
              and data.DebitCreditCode        =    'S'
            )
          )

        )
      )
      and         $parameters.p_type          =    'NHAP'
    )
    or(
                  $parameters.p_type          =    'XUAT'
      and         data.DebitCreditCode        =    'H'
      and(
                  data.AccountingDocumentType =    'WA'
        or        data.AccountingDocumentType =    'WL'
      )

    )
  )
  and(
    (
                  $parameters.p_view          =    'COMP'
      and(
                  data.OffsettingAccount      not like '152%'
        or(
                  data.OffsettingAccount      like '152%'
          and(
                  mdi.GoodsMovementType       =    '309'
            or    mdi.GoodsMovementType       =    '310'
          )
        )
      )
    )
    or(
                  $parameters.p_view          =    'PLANT'
    )
  )
  and             data.Product                is not initial
group by
  data.CompanyCode,
  data.Plant,
  data.GLAccount,
  data.Product,
  //  BaseUnit,
  data.CompanyCodeCurrency
