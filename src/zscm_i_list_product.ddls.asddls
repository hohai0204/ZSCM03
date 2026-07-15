@AbapCatalog.viewEnhancementCategory: [#NONE]
@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'View Entity List Product'
@Metadata.ignorePropagatedAnnotations: true
define view entity ZSCM_I_LIST_PRODUCT 
as select distinct from I_ProductValuationBasic as material
inner join I_Product on I_Product.Product =  material.Product
inner join I_ProductText as Text on Text.Product =  material.Product and Text.Language =  $session.system_language

    left outer join I_ProductUnitsOfMeasure as AUn_M2       on  AUn_M2.Product         =  I_Product.Product
                                                            and AUn_M2.IsActiveEntity  is not initial
                                                            and AUn_M2.AlternativeUnit <> I_Product.BaseUnit
                                                            and AUn_M2.AlternativeUnit =  'M2'
    left outer join I_ProductUnitsOfMeasure as AUn_M3       on  AUn_M3.Product         =  I_Product.Product
                                                            and AUn_M3.IsActiveEntity  is not initial
                                                            and AUn_M3.AlternativeUnit <> I_Product.BaseUnit
                                                            and AUn_M3.AlternativeUnit =  'M3'
                                                                    left outer join I_ProductPlantBasic
    on I_ProductPlantBasic.Product = material.Product    and     I_ProductPlantBasic.Plant =  material.ValuationArea
    left outer join I_MRPController as _MRPController
    on I_ProductPlantBasic.Plant          = _MRPController.Plant
   and I_ProductPlantBasic.MRPResponsible = _MRPController.MRPController
association [0..*] to I_ExtProdGrpText               as _ExtProdGrpText                on  $projection.ExternalProductGroup = _ExtProdGrpText.ExternalProductGroup and _ExtProdGrpText.Language = $session.system_language
 association [0..*] to I_DocumentInfoRecordLbtryOffcT as Laboratory on Laboratory.LaboratoryOrDesignOffice =  $projection.LaboratoryOrDesignOffice and Laboratory.Language = $session.system_language 
   association [0..*] to I_UnitOfMeasureText            as _ContentUnitText               on  $projection.BaseUnit = _ContentUnitText.UnitOfMeasure and _ContentUnitText.Language = $session.system_language
    association [0..*] to I_UnitOfMeasureText            as _ContentUnitTextM2               on  $projection.BaseUnit = _ContentUnitTextM2.UnitOfMeasure and _ContentUnitTextM2.Language = $session.system_language
     association [0..*] to I_UnitOfMeasureText            as _ContentUnitTextM3               on  $projection.BaseUnit = _ContentUnitTextM3.UnitOfMeasure and _ContentUnitTextM3.Language = $session.system_language
 
{
    material.Product,
    Text.ProductName,
    I_Product.ProductGroup,
    I_Product.ProductType,
    material.ValuationArea as ProductPlant,
    material.CompanyCode,
    I_Product.BaseUnit,
    _ContentUnitText.UnitOfMeasureLongName as BaseUnitText,
    AUn_M2.AlternativeUnit as UnitM2,
    AUn_M2.QuantityDenominator as DenominatorM2,
     AUn_M2.QuantityNumerator as NumeratorM2,  
    _ContentUnitTextM2.UnitOfMeasureLongName as UnitM2Text,
    AUn_M3.AlternativeUnit as UnitM3,
    AUn_M3.QuantityDenominator as DenominatorM3,
    AUn_M3.QuantityNumerator as NumeratorM3,
    _ContentUnitTextM3.UnitOfMeasureLongName as UnitM3Text,
    I_Product.ExternalProductGroup,
    _ExtProdGrpText.ExternalProductGroupName,
    I_Product.LaboratoryOrDesignOffice,
    Laboratory.LaboratoryOrDesignOfficeName,
    _MRPController.MRPController,
    _MRPController.MRPControllerName,
    I_Product.SizeOrDimensionText,
    substring( I_Product.ProductGroup,1,1 ) as Open_Char,
    I_Product.ProductOldID
}
//where material.PriceDeterminationControl = '2'
where I_Product.IsMarkedForDeletion is initial
