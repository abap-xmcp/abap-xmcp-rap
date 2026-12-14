@EndUserText.label: 'XMCP: Registered server'
@ObjectModel.query.implementedBy: 'ABAP:ZCL_XMCP_RAP_QUERY'
define root custom entity ZXMCP_R_Server
{
      @EndUserText.label: 'Area'
  key Area        : abap.char(30);
      @EndUserText.label: 'Name'
  key Name        : abap.char(30);
      @EndUserText.label: 'Class'
      ClassName   : abap.char(30);
      @EndUserText.label: 'Switched off'
      IsInactive  : abap_boolean;
      @EndUserText.label: 'Description'
      Description : abap.char(60);
}
