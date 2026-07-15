@AbapCatalog.viewEnhancementCategory: [#NONE]
@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'View Entity List GL Product'
@Metadata.ignorePropagatedAnnotations: true
define view entity ZSCM_I_LIST_GLPRODUCT 
as select distinct from I_GLAccountLineItem as data
    inner join ZSCM_I_GLACCOUNT as text on text.GLAccount = data.GLAccount and text.Language = $session.system_language

{ 
data.CompanyCode,
data.Plant,
data.Product,
    data.GLAccount,
     text.GLAccountName
}
where data.Product is not initial and data.GLAccount like '15%'
