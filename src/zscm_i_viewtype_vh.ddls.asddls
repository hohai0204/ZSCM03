@AbapCatalog.viewEnhancementCategory: [#NONE]
@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'View type XNT Value Help'
@Metadata.ignorePropagatedAnnotations: true
@ObjectModel.resultSet.sizeCategory: #XS
@Search.searchable: true
define view entity ZSCM_I_VIEWTYPE_VH as select from DDCDS_CUSTOMER_DOMAIN_VALUE_T( p_domain_name : 'ZDO_VIEW_XNT')
{
  @UI.lineItem: [{ position: 10 }]
  @EndUserText.label: 'Mã'
  key value_low as TypeCode,
  
  @UI.lineItem: [{ position: 20 }]
  @EndUserText.label: 'Mô tả'
  @Semantics.text: true
  text as TypeText
}
  where language   = $session.system_language
