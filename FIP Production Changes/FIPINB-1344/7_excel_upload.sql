update T_INB_LOADER_HEADER_CONFIG set validateisempty='N' where sheetname='Type1' and header_name='UNLOCOD Place of Delivery' and rate_ctgy='Ocean Freight all-in - 1013';
 
update T_INB_LOADER_HEADER_CONFIG  set validateisempty='N' where sheetname='Type1' and header_name='UNLOCOD Place of Delivery'  and rate_ctgy='Oncarriage FCL - 1016, 1017, 1018, 1019';

update T_INB_LOADER_HEADER_CONFIG set validateNewconfig='N' where sheetname='Type1' and header_name='UNLOCOD Place of Delivery' and rate_ctgy='Ocean Freight - 1013';
 
update T_INB_LOADER_HEADER_CONFIG  set validateNewconfig='N' where sheetname='Type1' and header_name='UNLOCOD Place of Delivery'  and rate_ctgy='Oncarriage LCL Truck - 1025';
 
update T_INB_LOADER_HEADER_CONFIG  set validateNewconfig='N' where sheetname='Type1' and header_name='UNLOCOD Place of Delivery'  and rate_ctgy='Oncarriage FCL - 1016, 1017, 1018, 1019';