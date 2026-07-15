CLASS zcl_getdata_scm03a DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC .

  PUBLIC SECTION.
INTERFACES if_rap_query_provider.
    INTERFACES if_rap_query_request.




    TYPES: beGIN OF lty_item,

LVEL type zde_char1,
         material_text type string,
         quan_dk_text     TYPE string, " Số lượng đầu kỳ (Kèm đơn vị)
         amount_dk_text   TYPE string, " Giá trị đầu kỳ (Kèm tiền tệ)
         quan_nhap_ps_text TYPE string, " Số lượng nhập phát sinh
         quan_xuat_ps_text TYPE string, " Số lượng xuất phát sinh
         amount_nhap_ps_text TYPE string, " Giá trị nhập phát sinh
         amount_xuat_ps_text TYPE string, " Giá trị xuất phát sinh
         quan_ck_text     TYPE string, " Số lượng cuối kỳ
         amount_ck_text   TYPE string, " Giá trị cuối kỳ
         price_ck_text    TYPE string. " Giá thành/Đơn giá cuối kỳ
          INCLUDE TYPE zscm_i_xnt.
     TYPES      end of lty_item.
            TYPES: tt_item TYPE STANDARD TABLE OF  lty_item WITH EMPTY KEY.
    TYPES: BEGIN OF lty_export,
             companyname    TYPE string,
             companyaddress TYPE string,
             companytax     TYPE string,
             bieumau        TYPE string,
             ghichu         TYPE string,
             ghichu2 type string,
             datetext       TYPE string,
             currentdate    TYPE string,
             chanky1_tt     TYPE string,
             chanky2_tt     TYPE string,
             chanky3_tt     TYPE string,
             chanky1_value  TYPE string,
             chanky2_value  TYPE string,
             chanky3_value  TYPE string,
             items          TYPE tt_item,
           END OF lty_export.
    DATA: ls_data_export TYPE lty_export,
          lt_data_export TYPE TABLE OF lty_export.
 DATA: lt_data  TYPE TABLE OF lty_item.
  PROTECTED SECTION.
  PRIVATE SECTION.
ENDCLASS.



CLASS zcl_getdata_scm03a IMPLEMENTATION.


  METHOD if_rap_query_provider~select.
    "khai báo ===========================================================
    DATA: lt_results_head TYPE STANDARD TABLE OF  zscm_i_main_xnt,
          lt_results      TYPE STANDARD TABLE OF  zscm_i_main_xnt,
          lt_result_page  TYPE STANDARD TABLE OF zscm_i_main_xnt,
          ls_result       TYPE zscm_i_main_xnt.

    TRY.
        DATA(lo_filter) = io_request->get_filter( )->get_as_ranges( ).
        " Filter
        DATA(ro_filter) = io_request->get_filter( ).
        " Conditions
        DATA(lv_conditions) = io_request->get_filter( )->get_as_sql_string( ).

        TRY.
            DATA(rt_ranges) = ro_filter->get_as_ranges( iv_drop_null_comparisons = abap_true ).
          CATCH cx_rap_query_filter_no_range.
            RETURN.
        ENDTRY.
      CATCH cx_rap_query_filter_no_range INTO DATA(lx_error).
        DATA(lv_err) = lx_error->get_text( ).  " Hoặc ghi log, v.v.
    ENDTRY.

    DATA(top)              = io_request->get_paging( )->get_page_size( ).
    DATA(skip)             = io_request->get_paging( )->get_offset( ).
    DATA(requested_fields) = io_request->get_requested_elements( ).

    " Lấy dữ liệu từ bảng

    DATA:
      lr_companycode TYPE if_rap_query_filter=>tt_range_option,
      lr_plant       TYPE if_rap_query_filter=>tt_range_option,
      lr_material    TYPE if_rap_query_filter=>tt_range_option,
      lr_postingdate TYPE if_rap_query_filter=>tt_range_option,
      lr_fisyear     TYPE if_rap_query_filter=>tt_range_option,
      lr_glaccount   TYPE if_rap_query_filter=>tt_range_option,
      lr_view        TYPE if_rap_query_filter=>tt_range_option.

    IF rt_ranges IS NOT INITIAL.
      LOOP AT rt_ranges INTO DATA(lw_range).
        CASE lw_range-name.
          WHEN 'COMPANYCODE'.
            lr_companycode = lw_range-range.
          WHEN 'PLANT'.
            lr_plant = lw_range-range.
          WHEN 'FISCALYEAR'.
            lr_fisyear = lw_range-range.
          WHEN 'GLACCOUNT'.
            lr_glaccount = lw_range-range.
          WHEN 'MATERIAL'.
            lr_material = lw_range-range.
          WHEN 'POSTINGDATE'.
            lr_postingdate = lw_range-range.
          WHEN 'P_VIEW'.
            lr_view = lw_range-range.
          WHEN 'OBJECT_ID'.
            DATA(lr_object_id) = lw_range-range.
          WHEN OTHERS.
            " Do nothing for other fields
        ENDCASE.
      ENDLOOP.
    ENDIF.
    "================== get data ===========================================

    DATA: lv_datemin     TYPE budat,
          lv_datemax     TYPE budat,
          lv_view         type c LENGTH 10,
          lv_companycode TYPE bukrs.


    "================== get parameters===============================
    SELECT SINGLE  companycode
FROM i_companycode AS comcode
WHERE comcode~companycode IN @lr_companycode
INTO @lv_companycode.

    SELECT SINGLE MIN( calendardate ) AS mindate
FROM i_calendardate
WHERE i_calendardate~calendardate IN @lr_postingdate
 INTO @lv_datemin.

    SELECT SINGLE MAX( calendardate ) AS maxdate
FROM i_calendardate
WHERE i_calendardate~calendardate IN @lr_postingdate
 INTO @lv_datemax.

*    SELECT SINGLE  fiscalyear
*FROM i_fiscalyearforcompanycode AS fiscalyear
*WHERE fiscalyear~companycode IN @lr_companycode
* AND fiscalyear~fiscalyear IN @lr_fisyear
*INTO @DATA(lv_fisyear).
DATA(lv_fisyear) = lv_datemax(4).
lv_view = lr_view[ 1 ]-low.

    "------------------------------------------------------ Check pdf ? --------------------------------------"
    IF lr_object_id IS NOT INITIAL.
      SELECT
        *
        FROM ztb_fifa_excel
        WHERE object_id IN @lr_object_id
        AND report_id = 'ZSCM03A'
        ORDER BY object_id
        INTO TABLE @DATA(lt_excel_file).
    ENDIF.
    DATA lv_uuid_fi          TYPE uuid.
    TRY.
        lv_uuid_fi = cl_system_uuid=>if_system_uuid_rfc4122_static~create_uuid_c36_by_version( version = 4 ).
      CATCH cx_uuid_error INTO DATA(lx_err).
        DATA(lv_error3) = lx_err->get_text( ).  " Hoặc ghi log, v.v.
    ENDTRY.
    IF lt_excel_file IS INITIAL.

     DATA: lo_fotamt TYPE REF TO zcl_format_amount.
      lo_fotamt = NEW #(  ).
   DATA: lo_fotquan TYPE REF TO ZCL_FORMAT_QUAN.
      lo_fotquan = NEW #(  ).

*============================== get data=====================================
if lv_view = 'COMP'.

     SELECT

CompanyCode,
Material,
Unit,
ProductOldID,
ProductName,
ProductGroup,
ProductGroupName,
ProductType,
ProductTypeName,
GLAccount,
GLAccountName,
Currency,
sum( Quan_DK ) as Quan_DK,
sum( Amount_DK ) as Amount_DK,
sum( Quan_Nhap_PS ) as Quan_Nhap_PS,
sum( Quan_Xuat_PS ) as Quan_Xuat_PS,
sum( Amount_Nhap_PS ) as Amount_Nhap_PS,
sum( Amount_Xuat_PS ) as Amount_Xuat_PS,
sum( Quan_CK ) as Quan_CK,
sum( Amount_CK ) as Amount_CK,
division( sum( Amount_CK ) , case when sum( Quan_CK ) is not inITIAL then sum( Quan_CK ) elSE 1 end, 2 ) as Price_CK

 FROM
      zscm_i_xnt( p_from_date = @lv_datemin,
                  p_to_date = @lv_datemax,
                  p_view = @lv_view )
                  where CompanyCode = @lv_companycode
                  and Plant in @lr_plant
                  and Material in @lr_material
                  and GLAccount in @lr_glaccount
                  GROUP BY
                  CompanyCode,
Material,
Unit,
ProductOldID,
ProductName,
ProductGroup,
ProductGroupName,
ProductType,
ProductTypeName,
GLAccount,
GLAccountName,
Currency
                  ORDER BY CompanyCode,  Material
                  INTO CORRESPONDING FIELDS OF TABLE @ls_data_export-items.
                  DELETE ls_data_export-items
                  where Amount_DK is inITIAL
                  and Amount_CK is INITIAL
                  and Amount_Nhap_PS is INITIAL
                   and Amount_Xuat_PS is inITIAL
                   and Quan_DK is inITIAL
                    and Quan_Nhap_PS is inITIAL
                     and Quan_Xuat_PS is inITIAL
                      and Quan_CK is inITIAL.

ELSE.
      SELECT * FROM
      zscm_i_xnt( p_from_date = @lv_datemin,
                  p_to_date = @lv_datemax,
                  p_view = @lv_view )
                  where CompanyCode = @lv_companycode
                  and Plant in @lr_plant
                  and Material in @lr_material
                  and GLAccount in @lr_glaccount
                  ORDER BY CompanyCode, Plant, Material
                  INTO CORRESPONDING FIELDS OF TABLE @ls_data_export-items.
                  DELETE ls_data_export-items
                  where Amount_DK is inITIAL
                  and Amount_CK is INITIAL
                  and Amount_Nhap_PS is INITIAL
                   and Amount_Xuat_PS is inITIAL
                   and Quan_DK is inITIAL
                    and Quan_Nhap_PS is inITIAL
                     and Quan_Xuat_PS is inITIAL
                      and Quan_CK is inITIAL.
ENDIF.

select
CompanyCode,
*Unit,
GLAccount,
GLAccountName,
Currency,
sum( Quan_DK ) as Quan_DK,
sum( Amount_DK ) as Amount_DK,
sum( Quan_Nhap_PS ) as Quan_Nhap_PS,
sum( Quan_Xuat_PS ) as Quan_Xuat_PS,
sum( Amount_Nhap_PS ) as Amount_Nhap_PS,
sum( Amount_Xuat_PS ) as Amount_Xuat_PS,
sum( Quan_CK ) as Quan_CK,
sum( Amount_CK ) as Amount_CK

from @ls_data_export-items as data
GROUP BY CompanyCode,
*Unit,
GLAccount,
GLAccountName,
Currency
into corresponding fields of table @lt_data.

LOOP AT lt_data ASSIGNING FIELD-SYMBOL(<LFS_sub>).
<lfs_sub>-LVEL = 'B'.
<LFS_sub>-GLAccountName = |Cộng nhóm: { <LFS_sub>-GLAccountName }|.
<lfs_sub>-Quan_Xuat_PS = abs( <lfs_sub>-Quan_Xuat_PS ).
<lfs_sub>-Amount_Xuat_PS = abs( <lfs_sub>-Amount_Xuat_PS ).
<lfs_sub>-material_text = |{ <lfs_sub>-Material ALPHA = OUT }|.
<lfs_sub>-amount_dk_text = |{ lo_fotamt->format_amount( i_amount = <lfs_sub>-Amount_DK  i_currency = <lfs_sub>-Currency ) }|.
<lfs_sub>-amount_nhap_ps_text = |{ lo_fotamt->format_amount( i_amount = <lfs_sub>-Amount_Nhap_PS  i_currency = <lfs_sub>-Currency ) }|.
<lfs_sub>-amount_xuat_ps_text = |{ lo_fotamt->format_amount( i_amount = CONV zde_amount23( <lfs_sub>-Amount_Xuat_PS )  i_currency = <lfs_sub>-Currency ) }|.
<lfs_sub>-amount_ck_text = |{ lo_fotamt->format_amount( i_amount = <lfs_sub>-Amount_CK  i_currency = <lfs_sub>-Currency ) }|.
<lfs_sub>-price_ck_text = |{ lo_fotamt->format_amount( i_amount = CONV zde_amount23( <lfs_sub>-Price_CK )  i_currency = <lfs_sub>-Currency ) }|.
<lfs_sub>-quan_dk_text = |{ lo_fotquan->format_quantity( iv_quantity =  CONV menge_d( <lfs_sub>-Quan_DK ) iv_unit = <lfs_sub>-Unit iv_is_negative_bracket = '' ) }|.
<lfs_sub>-quan_nhap_ps_text = |{ lo_fotquan->format_quantity( iv_quantity =  CONV menge_d( <lfs_sub>-Quan_Nhap_PS ) iv_unit = <lfs_sub>-Unit iv_is_negative_bracket = '' ) }|.
<lfs_sub>-quan_xuat_ps_text = |{ lo_fotquan->format_quantity( iv_quantity =  CONV menge_d( <lfs_sub>-Quan_Xuat_PS ) iv_unit = <lfs_sub>-Unit iv_is_negative_bracket = '' ) }|.
<lfs_sub>-quan_ck_text = |{ lo_fotquan->format_quantity( iv_quantity =  CONV menge_d( <lfs_sub>-Quan_CK ) iv_unit = <lfs_sub>-Unit iv_is_negative_bracket = '' ) }|.
ENDLOOP.

*ls_data_export-items = CORRESPONDING #( lt_data ).


      DATA: LS_SUM type lty_item.
LOOP AT ls_data_export-items ASSIGNING FIELD-SYMBOL(<LFS_item>).
<lfs_item>-LVEL = 'A'.
LS_SUM-Quan_DK += <lfs_item>-Quan_DK.
LS_SUM-Quan_Nhap_PS += <lfs_item>-Quan_Nhap_PS.
LS_SUM-Quan_Xuat_PS += <lfs_item>-Quan_Xuat_PS.
LS_SUM-Quan_CK += <lfs_item>-Quan_CK.
LS_SUM-Amount_DK += <lfs_item>-Amount_DK.
LS_SUM-Amount_Nhap_PS += <lfs_item>-Amount_Nhap_PS.
LS_SUM-Amount_Xuat_PS += <lfs_item>-Amount_Xuat_PS.
LS_SUM-Amount_CK += <lfs_item>-Amount_CK.
LS_SUM-Currency = <lfs_item>-Currency.
*LS_SUM-Unit = 'M3'.

<lfs_item>-Price_CK = abs( <lfs_item>-Price_CK ).
<lfs_item>-Quan_Xuat_PS = abs( <lfs_item>-Quan_Xuat_PS ).
<lfs_item>-Amount_Xuat_PS = abs( <lfs_item>-Amount_Xuat_PS ).
<LFS_item>-material_text = |{ <LFS_item>-Material ALPHA = OUT }|.
<LFS_item>-amount_dk_text = |{ lo_fotamt->format_amount( i_amount = <lfs_item>-Amount_DK  i_currency = <lfs_item>-Currency ) }|.
<LFS_item>-amount_nhap_ps_text = |{ lo_fotamt->format_amount( i_amount = <lfs_item>-Amount_Nhap_PS  i_currency = <lfs_item>-Currency ) }|.
<LFS_item>-amount_xuat_ps_text = |{ lo_fotamt->format_amount( i_amount = CONV zde_amount23( <lfs_item>-Amount_Xuat_PS )  i_currency = <lfs_item>-Currency ) }|.
<LFS_item>-amount_ck_text = |{ lo_fotamt->format_amount( i_amount = <lfs_item>-Amount_CK  i_currency = <lfs_item>-Currency ) }|.
<LFS_item>-price_ck_text = |{ lo_fotamt->format_amount( i_amount = CONV zde_amount23( <lfs_item>-Price_CK )  i_currency = <lfs_item>-Currency ) }|.

<LFS_item>-quan_dk_text = |{ lo_fotquan->format_quantity( iv_quantity =  CONV menge_d( <lfs_item>-Quan_DK ) iv_unit = <lfs_item>-Unit iv_is_negative_bracket = '' ) }|.
<LFS_item>-quan_nhap_ps_text = |{ lo_fotquan->format_quantity( iv_quantity =  CONV menge_d( <lfs_item>-Quan_Nhap_PS ) iv_unit = <lfs_item>-Unit iv_is_negative_bracket = '' ) }|.
<LFS_item>-quan_xuat_ps_text = |{ lo_fotquan->format_quantity( iv_quantity =  CONV menge_d( <lfs_item>-Quan_Xuat_PS ) iv_unit = <lfs_item>-Unit iv_is_negative_bracket = '' ) }|.
<LFS_item>-quan_ck_text = |{ lo_fotquan->format_quantity( iv_quantity =  CONV menge_d( <lfs_item>-Quan_CK ) iv_unit = <lfs_item>-Unit iv_is_negative_bracket = '' ) }|.

ENDLOOP.

APPEND LINES OF lt_data TO ls_data_export-items.
SORT ls_data_export-items BY CompanyCode GLAccount lvel Plant Material.

LS_SUM-GLAccountName = 'TỔNG CỘNG'.
LS_SUM-Quan_Xuat_PS = abs( LS_SUM-Quan_Xuat_PS ).
LS_SUM-Amount_Xuat_PS = abs( LS_SUM-Amount_Xuat_PS ).
" --- FORMAT CÁC TRƯỜNG SỐ TIỀN (AMOUNT) CHO LS_SUM ---
ls_sum-amount_dk_text = |{ lo_fotamt->format_amount( i_amount = ls_sum-amount_dk
                                                     i_currency = ls_sum-currency ) }|.

ls_sum-amount_nhap_ps_text = |{ lo_fotamt->format_amount( i_amount = ls_sum-amount_nhap_ps
                                                          i_currency = ls_sum-currency ) }|.

ls_sum-amount_xuat_ps_text = |{ lo_fotamt->format_amount( i_amount = CONV zde_amount23( ls_sum-amount_xuat_ps )
                                                          i_currency = ls_sum-currency ) }|.

ls_sum-amount_ck_text = |{ lo_fotamt->format_amount( i_amount = ls_sum-amount_ck
                                                     i_currency = ls_sum-currency ) }|.


" --- FORMAT CÁC TRƯỜNG SỐ LƯỢNG (QUANTITY) CHO LS_SUM ---
ls_sum-quan_dk_text = |{ lo_fotquan->format_quantity( iv_quantity = CONV menge_d( ls_sum-quan_dk )
                                                      iv_unit     = ls_sum-unit
                                                      iv_is_negative_bracket = '' ) }|.

ls_sum-quan_nhap_ps_text = |{ lo_fotquan->format_quantity( iv_quantity = CONV menge_d( ls_sum-quan_nhap_ps )
                                                           iv_unit     = ls_sum-unit
                                                           iv_is_negative_bracket = '' ) }|.

ls_sum-quan_xuat_ps_text = |{ lo_fotquan->format_quantity( iv_quantity = CONV menge_d( ls_sum-quan_xuat_ps )
                                                           iv_unit     = ls_sum-unit
                                                           iv_is_negative_bracket = '' ) }|.

ls_sum-quan_ck_text = |{ lo_fotquan->format_quantity( iv_quantity = CONV menge_d( ls_sum-quan_ck )
                                                      iv_unit     = ls_sum-unit
                                                      iv_is_negative_bracket = '' ) }|.

  ls_sum-lvel = 'C'.
   APPEND ls_sum to ls_data_export-items.
      SELECT SINGLE
      tencty_vn
      ,diachi_vn
      ,mst
      FROM zcds_company
      WHERE companycode = @lv_companycode
      INTO ( @ls_data_export-companyname, @ls_data_export-companyaddress, @ls_data_export-companytax ).
ls_data_export-companytax = |Mã số thuế: { ls_data_export-companytax }|.
      SELECT SINGLE mauso, note
      FROM zc_tb_iso
      WHERE tcode = 'ZSCM03A'
      INTO ( @ls_data_export-bieumau, @ls_data_export-ghichu ).

data: lv_pos     TYPE i,
      lv_ghichu1  TYPE string.

FIND FIRST OCCURRENCE OF REGEX '[nN][gG][àÀ][yY]'
     IN ls_data_export-ghichu
     MATCH OFFSET lv_pos.
IF sy-subrc = 0.
 lv_ghichu1  = ls_data_export-ghichu(lv_pos).
ls_data_export-ghichu2 = ls_data_export-ghichu+lv_pos.
 ls_data_export-ghichu  = lv_ghichu1.
ENDIF.

  ls_data_export-datetext = |Từ ngày { lv_datemin+6(2) }/{ lv_datemin+4(2) }/{ lv_datemin(4) } đến ngày  { lv_datemax+6(2) }/{ lv_datemax+4(2) }/{ lv_datemax(4) } |.
   ls_data_export-currentdate = |Ngày { SY-Datum+6(2) } tháng {  SY-Datum+4(2) } năm{  SY-Datum(4) } |.


      DATA: lo_chanky       TYPE REF TO zcl_get_zsign_data.

      lo_chanky = NEW #( ).
      DATA: lt_chanky TYPE zcl_get_zsign_data=>tt_sign.

      lo_chanky->get_zsign_data( EXPORTING i_tcode = 'ZSCM03A' i_zform = '01' i_compantcode = lv_companycode
                                      IMPORTING result    = lt_chanky ).
      LOOP AT lt_chanky INTO DATA(ls_chanky).
        IF ls_chanky-zposition = 1.
          ls_data_export-chanky1_tt = ls_chanky-zbophan.
          ls_data_export-chanky1_value = ls_chanky-zname.
        ELSEIF ls_chanky-zposition = 2.
          ls_data_export-chanky2_tt = ls_chanky-zbophan.
          ls_data_export-chanky2_value = ls_chanky-zname.
        ELSEIF ls_chanky-zposition = 3.
          ls_data_export-chanky3_tt = ls_chanky-zbophan.
          ls_data_export-chanky3_value = ls_chanky-zname.
        ENDIF.
      ENDLOOP.
      "export Excel attachment
      APPEND ls_data_export TO lt_data_export.

      DATA: lv_attacment_exc TYPE zde_attachment,
            lv_report        TYPE char72 VALUE 'ZSCM03A',
            lv_template      TYPE char72 VALUE 'ZSCM03A'.

if lv_view = 'COMP'.
lv_template = 'ZSCM03A_COMP'.
ELSE.
lv_template = 'ZSCM03A_PLANT'.
ENDIF.

      DATA: lo_excel       TYPE REF TO zcl_export_excel_xlsx.
      lo_excel = NEW #( ).
      lo_excel->export_excel( EXPORTING
                              iv_template = lv_template
                              iv_report = lv_report
                              it_data = lt_data_export
                              iv_generate = abap_true
                              IMPORTING lv_context = lv_attacment_exc ).

      GET TIME STAMP FIELD DATA(lv_timestamp).
      READ TABLE lt_results ASSIGNING FIELD-SYMBOL(<lfs_data>) INDEX 1.
      IF sy-subrc = 0.
        "excel attachment
        <lfs_data>-object_id = lv_uuid_fi.
        <lfs_data>-attachment = lv_attacment_exc.
        <lfs_data>-mimetype = 'application/vnd.ms-excel'.
        <lfs_data>-filename = |{ lv_timestamp }.xlsx|.

      ENDIF.
      DATA(lo_saveexc) = NEW zcl_update_fifaexcel( ) .
      DATA: lv_date_after TYPE datum.
      lv_date_after = syst-datum - 1.
      lo_saveexc->delete_fifaexcel( EXPORTING lv_date = lv_date_after iv_report_id = 'ZSCM03A' ).
      DATA(ls_data) = VALUE ztb_fifa_excel(
            object_id = lv_uuid_fi
            report_id = 'ZSCM03A'
            filename = |{  cl_abap_context_info=>get_system_date( ) }_{ cl_abap_context_info=>get_system_time( ) }.xlsx|
            mimetype =  'application/vnd.ms-excel'
            attachment = lv_attacment_exc

             " Metadata fields
      create_time            = syst-uzeit
      create_date            = syst-datum

          ).

      IF ls_data IS NOT INITIAL.
        lo_saveexc->update_fifaexcel( EXPORTING ls_update_fifaexcel = ls_data  ).
        ls_result-object_id = lv_uuid_fi.
        ls_result-companycode = lv_companycode.
        ls_result-fiscalyear = lv_fisyear.
        ls_result-attachment = lv_attacment_exc.
        ls_result-filename = ls_data-filename.
        ls_result-mimetype = ls_data-mimetype.
        APPEND ls_result TO lt_results.
      ENDIF.


    ELSE.
      "-- Current date print
      DATA: ls_file TYPE zscm_i_main_xnt.
      READ TABLE lt_excel_file ASSIGNING FIELD-SYMBOL(<lfs_excel>) INDEX 1.
      IF sy-subrc = 0.
        "excel attachment
        ls_file-companycode = lv_companycode.
        ls_file-fiscalyear = lv_fisyear.
        ls_file-object_id = lr_object_id[ 1 ]-low.
        ls_file-attachment = <lfs_excel>-attachment.
        ls_file-mimetype =  <lfs_excel>-mimetype.
        ls_file-filename =  <lfs_excel>-filename.
        APPEND ls_file TO lt_results.
      ENDIF.
    ENDIF.
    "export data entity======================================================

    " Request Sorting
    DATA: lv_sort_string TYPE string.
    DATA(sort_elements) = io_request->get_sort_elements( ).
    IF sort_elements IS NOT INITIAL.
      DATA(lt_sort_criteria) = VALUE string_table( FOR sort_element IN sort_elements
                                                 ( sort_element-element_name && COND #( WHEN sort_element-descending = abap_true
                                                                                        THEN ' descending'
                                                                                        ELSE ' ascending' ) ) ).

      IF lt_sort_criteria IS INITIAL.
        lv_sort_string = 'primary key'.
      ELSE.
        lv_sort_string = concat_lines_of( table = lt_sort_criteria sep = `, ` ).
      ENDIF.

    ENDIF.

    "export data entity======================================================
    IF lt_results IS NOT INITIAL.
      IF top < 0.
        top = 1.
      ENDIF.

      IF lines( lt_results ) > 1.
        LOOP AT lt_results INTO DATA(ls_row) FROM skip + 1 TO skip + top.
          APPEND ls_row TO lt_result_page.
        ENDLOOP.
      ELSE.
        lt_result_page = lt_results.
      ENDIF.

      io_response->set_data( lt_result_page ).
    ENDIF.


    IF io_request->is_total_numb_of_rec_requested( ).
      io_response->set_total_number_of_records( lines( lt_results ) ).
    ENDIF.
  ENDMETHOD.


  METHOD   if_rap_query_request~get_aggregation.
  ENDMETHOD.


  METHOD   if_rap_query_request~get_entity_id.
  ENDMETHOD.


  METHOD   if_rap_query_request~get_filter.
  ENDMETHOD.


  METHOD   if_rap_query_request~get_paging.
  ENDMETHOD.


  METHOD   if_rap_query_request~get_parameters.
  ENDMETHOD.


  METHOD   if_rap_query_request~get_requested_elements.
  ENDMETHOD.


  METHOD   if_rap_query_request~get_search_expression.
  ENDMETHOD.


  METHOD   if_rap_query_request~get_sort_elements.
  ENDMETHOD.


  METHOD   if_rap_query_request~is_data_requested.
  ENDMETHOD.


  METHOD   if_rap_query_request~is_total_numb_of_rec_requested.
  ENDMETHOD.
ENDCLASS.
