@EndUserText.label: 'Sổ tổng hợp nhập xuất tồn kho - ZSCM03A'
@ObjectModel.query.implementedBy: 'ABAP:ZCL_GETDATA_SCM03A'
@Metadata.allowExtensions: true
define custom entity ZSCM_I_MAIN_XNT
{

  key CompanyCode : bukrs;
  key FiscalYear  : fis_ryear_no_conv;
  key object_id   : uuid;
      @Consumption.valueHelpDefinition: [ { entity: { name: 'ZSCM_I_VIEWTYPE_VH', element: 'TypeCode' },
                                          distinctValues: true,

                                           label  : 'View', useForValidation: true
                                          } ]
      @Consumption.filter.selectionType: #SINGLE
      @Consumption.filter.mandatory: true
  key p_view      : zde_viewtype_xnt;
      GLAccount  : saknr;
      PostingDate : abap.dats;
      Plant       : werks_d;
      material    : matnr;
      @Semantics.largeObject     : { mimeType: 'mimetype',   //case-sensitive
                                    fileName: 'filename',         //case-sensitive
                                    acceptableMimeTypes: ['image/png', 'image/jpeg', 'application/pdf' ],
                                    contentDispositionPreference: #INLINE } //#ATTACHMENT
      attachment  : zattachment;
      mimetype    : abap.char(128);
      filename    : abap.char(128);
}
