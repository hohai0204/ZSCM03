@AbapCatalog.viewEnhancementCategory: [#NONE]
@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'View Entity BC Xuất nhập tồn'
@Metadata.ignorePropagatedAnnotations: true
define view entity ZSCM_I_XNT 
with parameters
    p_from_date : abap.dats,
    p_to_date   : abap.dats,
    p_view : abap.char(10)
as select from 
ZSCM_I_LIST_PRODUCT  as main
  inner join     ZSCM_I_LIST_GLPRODUCT                   as GLAccount on GLAccount.Product = main.Product 
                                                                    and GLAccount.CompanyCode = main.CompanyCode
and GLAccount.Plant = main.ProductPlant
    
left outer join ZSCM_I_VALUE_DK( p_from_date: $parameters.p_from_date ,
                                 p_to_date: $parameters.p_to_date ,
                                 p_type : 'DK'   ) 
                   as GL_DK  on GL_DK.Material = main.Product 
                            and GL_DK.Plant = main.ProductPlant
                            and GL_DK.CompanyCode = main.CompanyCode
                            and GL_DK.GLAccount = GLAccount.GLAccount
                            
//left outer join ZSCM_I_VALUE_PS( p_from_date: $parameters.p_from_date ,
//                                 p_to_date: $parameters.p_to_date ,
//                                 p_view: $parameters.p_view  ) 
//                   as GL_PS  on GL_PS.Material = main.Product 
//                            and GL_PS.Plant = main.ProductPlant
//                             and GL_PS.CompanyCode = main.CompanyCode
//                            and GL_PS.GLAccount = GLAccount.GLAccount
// 

left outer join ZSCM_I_VALUE_PS_V1( p_from_date: $parameters.p_from_date ,
                                 p_to_date: $parameters.p_to_date ,
                                 p_type : 'NHAP' ,
                                 p_view: $parameters.p_view  ) 
                   as GL_PS_NHAP  on GL_PS_NHAP.Material = main.Product 
                            and GL_PS_NHAP.Plant = main.ProductPlant
                             and GL_PS_NHAP.CompanyCode = main.CompanyCode
                             and GL_PS_NHAP.GLAccount = GLAccount.GLAccount
  left outer join ZSCM_I_VALUE_PS_V1( p_from_date: $parameters.p_from_date ,
                                 p_to_date: $parameters.p_to_date ,
                                 p_type : 'XUAT' ,
                                 p_view: $parameters.p_view  ) 
                   as GL_PS_XUAT  on GL_PS_XUAT.Material = main.Product 
                            and GL_PS_XUAT.Plant = main.ProductPlant
                             and GL_PS_XUAT.CompanyCode = main.CompanyCode
                             and GL_PS_XUAT.GLAccount = GLAccount.GLAccount    

                       
 left outer join ZSCM_I_VALUE_DK( p_from_date: $parameters.p_from_date ,
                                 p_to_date: $parameters.p_to_date ,
                                 p_type : 'CK'   ) 
                   as GL_CK  on GL_CK.Material = main.Product 
                            and GL_CK.Plant = main.ProductPlant
                             and GL_CK.CompanyCode = main.CompanyCode
//                            and GL_CK.Unit = main.BaseUnit   
                             and GL_CK.GLAccount = GLAccount.GLAccount 
                            
 association [0..1] to I_ProductGroupText_2 as _PGroup_Text    on _PGroup_Text.ProductGroup = $projection.ProductGroup and _PGroup_Text.Language = $session.system_language                                                                      
 association [0..1] to I_ProductTypeText_2 as _PType_Text    on _PType_Text.ProductType = $projection.ProductType and _PType_Text.Language = $session.system_language                                                                      
  association [0..1] to I_Plant              as _Plant              on  $projection.Plant = _Plant.Plant
//  association [0..1] to ZSCM_I_GLACCOUNT     as _GLACCOUNT          on  $projection.GLAccount = _GLACCOUNT.GLAccount

{
key main.CompanyCode,
key main.ProductPlant as Plant,
key main.Product as Material,
_Plant.PlantName,
main.BaseUnit as Unit, 
main.SizeOrDimensionText as ProductOldID,
main.ProductName,
main.ProductGroup,
_PGroup_Text.ProductGroupName,
main.ProductType,
_PType_Text.ProductTypeName,
GLAccount.GLAccount,
cast( GLAccount.GLAccountName as abap.char( 100 ) ) as GLAccountName,
case when GL_DK.Currency is not initial then  GL_DK.Currency 
     when GL_PS_NHAP.Currency is not initial then  GL_PS_NHAP.Currency 
     when GL_CK.Currency is not initial then  GL_CK.Currency 
 end as Currency,
@Semantics.quantity.unitOfMeasure: 'Unit'
 GL_DK.Quantity  as Quan_DK,

@Semantics.amount.currencyCode: 'Currency'
GL_DK.amount  as Amount_DK,
@Semantics.quantity.unitOfMeasure: 'Unit'
 GL_PS_NHAP.Quantity_NHAP  as Quan_Nhap_PS,
@Semantics.quantity.unitOfMeasure: 'Unit'
 GL_PS_XUAT.Quantity_XUAT  as Quan_Xuat_PS,
@Semantics.amount.currencyCode: 'Currency'
 GL_PS_NHAP.amount_NHAP  as Amount_Nhap_PS,
@Semantics.amount.currencyCode: 'Currency'
 GL_PS_XUAT.amount_XUAT  as Amount_Xuat_PS,
@Semantics.quantity.unitOfMeasure: 'Unit'
 GL_CK.Quantity  as Quan_CK,
@Semantics.amount.currencyCode: 'Currency'
 GL_CK.amount  as Amount_CK,
@Semantics.amount.currencyCode: 'Currency'
cast( division( cast( GL_CK.amount as abap.dec( 21, 2 ) ), 
case when GL_CK.Quantity is not initial then cast( GL_CK.Quantity as abap.dec(15,3) ) else 1  end , 
2 )  as abap.curr( 17, 2 ) ) as Price_CK
}

