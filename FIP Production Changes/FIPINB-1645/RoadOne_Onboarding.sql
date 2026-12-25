Insert into T_CARRIER (CARRIER_ID,CARRIER_CODE,CARRIER_NAME,ACTIVE_STATUS,CREATION_DATE,MODIFICATION_DATE,LAST_MODIFIED_BY,SHW_ON_DSHBRD,LOAD_FLAG,LOAD_LOGIC,CALCULATION_LOGIC,CARRIER_TYPE,INB_OUTB_ID,MOT_ID,INVOICE_CARRIER_NAME,IS_INVOICE_CARRIER) values (142,'RDLK','RoadOne','Y',SYSDATE,SYSDATE,'FIA','Y',null,null,null,'Carrier',1,2,null,'N');

Insert into T_CARRIER_MAP (SOURCE_CARRIER_CODE,CARRIER_CODE,CARRIER_NAME,CREATION_DATE,MODIFICATION_DATE,LAST_MODIFIED_BY,MOT_ID) values ('RDLK','RDLK','RoadOne',SYSDATE,SYSDATE,'FIA',2);

Insert into T_CARRIER_COSTTYPE_MAP (MAP_ID,SHIPTYPE_ID,CARRIER_ID,COST_TYPE_ID,ACTIVE_STATUS) values ((select max(MAP_ID)+1 from T_CARRIER_COSTTYPE_MAP),9,142,304,'Y');
Insert into T_CARRIER_COSTTYPE_MAP (MAP_ID,SHIPTYPE_ID,CARRIER_ID,COST_TYPE_ID,ACTIVE_STATUS) values ((select max(MAP_ID)+1 from T_CARRIER_COSTTYPE_MAP),9,142,305,'Y');

Insert into T_COSTTYPE (COST_TYPE_ID,INB_OUTB_ID,COST_TYPE_CODE,COST_TYPE_DESC,TRANSPORT_STAGE_ID,CREATION_DATE,MODIFICATION_DATE,LAST_MODIFIED_BY,CATEGORY_ID,MOT_ID,IS_OVER_CAL_AND_VALIDATION) values (304,1,'T12C001','On carriage FCL Truck',9,SYSDATE,SYSDATE,'FIA',155,2,null);
Insert into T_COSTTYPE (COST_TYPE_ID,INB_OUTB_ID,COST_TYPE_CODE,COST_TYPE_DESC,TRANSPORT_STAGE_ID,CREATION_DATE,MODIFICATION_DATE,LAST_MODIFIED_BY,CATEGORY_ID,MOT_ID,IS_OVER_CAL_AND_VALIDATION) values (305,1,'T12C002','Exceptional charge - Destination unloading waiting time',9,SYSDATE,SYSDATE,'FIA',156,2,null);

Insert into T_COSTCODE_MAPPING (EDI_COST_CODE,FIP_COST_TYPE_CODE,COST_TYPE_DESC) values ('3029','T12C001','On carriage FCL Truck');
Insert into T_COSTCODE_MAPPING (EDI_COST_CODE,FIP_COST_TYPE_CODE,COST_TYPE_DESC) values ('3030','T12C002','Exceptional charge - Destination unloading waiting time');

Insert into T_SHIPTYPE_COSTTYPE_MAPPING (MAP_ID,INB_OUTB_ID,SHIPTYPE_CODE,COST_TYPE_CODE,COST_TYPE_DESC,CALC_UNITS,CONT_BL_LEVEL,RATE_CATEGORY,ACTIVE_STATUS,SHIPMENT_LEG,IS_EXP_OR_NO_CAL_COSTTYPE,SHPT_DATE_VALID_FROM,SHPT_DATE_VALID_TO,APPROVAL) values ((SELECT max(MAP_ID)+1 FROM T_SHIPTYPE_COSTTYPE_MAPPING),1,'FTL','T12C001','On carriage FCL Truck','PerContainer','CTN','On carriage FCL Truck - 3029','Y','D',null,SYSDATE,SYSDATE,'Auto');
Insert into T_SHIPTYPE_COSTTYPE_MAPPING (MAP_ID,INB_OUTB_ID,SHIPTYPE_CODE,COST_TYPE_CODE,COST_TYPE_DESC,CALC_UNITS,CONT_BL_LEVEL,RATE_CATEGORY,ACTIVE_STATUS,SHIPMENT_LEG,IS_EXP_OR_NO_CAL_COSTTYPE,SHPT_DATE_VALID_FROM,SHPT_DATE_VALID_TO,APPROVAL) values ((SELECT max(MAP_ID)+1 FROM T_SHIPTYPE_COSTTYPE_MAPPING),1,'FTL','T12C002','Exceptional charge - Destination unloading waiting time','PerContainerPerHour','CTN','Exceptional charge - Destination unloading waiting time - 3030','Y','D','Y',SYSDATE,SYSDATE,'Manual');

Insert into T_INB_KEELVAR_FIP_MAP_CONFIG (ID,FIELD_LABEL,FIP_COLUMN_NAME,COMMENTS,CREATED_BY,LAST_MODIFIED_BY,CREATION_DATE,MODIFICATION_DATE) values ((SELECT max(ID)+1 FROM T_INB_KEELVAR_FIP_MAP_CONFIG),'EXCEPTIONAL CHARGES - DESTINATION UNLOADING CHARGES AFTER FREE TIME (per container per hour)','tr_exp_chrg_3030','Created as part of RFC-305','jayakmah',null,SYSDATE,SYSDATE);

Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values ((SELECT MAX(te_config_id)+1  FROM t_keelvar_rates_config),'adidas / Destination Transport Management Tender 2025-2027 / US','OF_OC_FTL_2024','FTL','COSTTYPE','(oc_20GP_truck>0 OR oc_40GP_truck>0 OR oc_40HC_truck>0 OR oc_45HC_truck>0 OR oc_40NOR_truck>0 )',304,'COST_TYPE_ID_304',null,null,'dest_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values ((SELECT MAX(te_config_id)+1  FROM t_keelvar_rates_config),'adidas / Destination Transport Management Tender 2025-2027 / US','OF_OC_FTL_2024','FTL','DUPLICATE_CHECK','carrier,dest_port_car, final_dest_port_car,start_date,end_date,ship_type',304,'COST_TYPE_ID_304',null,null,'dest_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values ((SELECT MAX(te_config_id)+1  FROM t_keelvar_rates_config),'adidas / Destination Transport Management Tender 2025-2027 / US','OF_OC_FTL_2024','FTL','MANDATORY','(carrier_id is null or dest_port_id is null or final_dest_port_id is null or dest_currency_id is null or service_level_id is null)',304,'COST_TYPE_ID_304','CASE WHEN carrier_id is null THEN ''Provide Valid Carrier or Carrier should not empty|'' END||
CASE WHEN dest_port_id is null THEN ''Provide Valid Destination Port or Should not empty|'' END||
CASE WHEN final_dest_port_id is null THEN ''Provide Valid Final Destination Port or Should not empty|'' END||
CASE WHEN service_level_id is null THEN ''Provide Valid Service Level or Should not empty|'' END||
CASE WHEN dest_currency_id is null THEN ''Provide Valid Destination Currency or Should not empty|'' END',null,'dest_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values ((SELECT MAX(te_config_id)+1  FROM t_keelvar_rates_config),'adidas / Destination Transport Management Tender 2025-2027 / US','OF_OC_FTL_2024','FTL','0_UNIT_RATE','(oc_20GP_truck=0 AND oc_40GP_truck=0 AND  oc_40HC_truck=0 AND oc_45HC_truck=0 AND oc_40NOR_truck=0)',304,'COST_TYPE_ID_304','Please provide non zero rate for cost type 304 - TRUCK |',null,'currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values ((SELECT MAX(te_config_id)+1  FROM t_keelvar_rates_config),'adidas / Destination Transport Management Tender 2025-2027 / US','OF_OC_FTL_2024','FTL','RATES_CHECK','rates.shiptype_id = stg.shiptype_id  AND rates.final_dest_country_id = stg.final_dest_cntry_id',305,'COST_TYPE_ID_305','oncarriage_trans_mode=null,mcc_hub_id=null,port_loading_id=null,final_dest_id=null,discharge_port_id=null,factory_id=null,discharge_country_id=null,origin_country_id=null,of_lt_fast=null,of_lt_slow=null,of_lt_oc_p2d_truck=null,of_lt_oc_p2d_rail=null,of_lcl_lt_p2p=null,of_lcl_lt_p2d=null,allocation=null,origin_factory_country_id=null,dest_mode_of_transport=null','tr_exp_chrg_3030','dest_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values ((SELECT MAX(te_config_id)+1  FROM t_keelvar_rates_config),'adidas / Destination Transport Management Tender 2025-2027 / US','OF_OC_FTL_2024','FTL','RATES_CHECK','rates.shiptype_id = stg.shiptype_id  AND rates.discharge_port_id = stg.dest_port_id AND rates.final_dest_id = stg.final_dest_port_id',304,'COST_TYPE_ID_304','mcc_hub_id=null,of_lt_slow=null,of_lt_oc_p2d_rail=null,of_lcl_lt_p2p=null,allocation=null',null,'dest_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values ((SELECT MAX(te_config_id)+1  FROM t_keelvar_rates_config),'adidas / Destination Transport Management Tender 2025-2027 / US','OF_OC_FTL_2024','FTL','0_UNIT_RATE','tr_exp_chrg_3030=0',305,'COST_TYPE_ID_305','Please provide non zero rate for cost type 305 | ',null,'dest_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values ((SELECT MAX(te_config_id)+1  FROM t_keelvar_rates_config),'adidas / Destination Transport Management Tender 2025-2027 / US','OF_OC_FTL_2024','FTL','COSTTYPE','tr_exp_chrg_3030>0',305,'COST_TYPE_ID_305',null,null,'dest_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values ((SELECT MAX(te_config_id)+1  FROM t_keelvar_rates_config),'adidas / Destination Transport Management Tender 2025-2027 / US','OF_OC_FTL_2024','FTL','DUPLICATE_CHECK','carrier,final_dest_cntry,start_date,end_date,ship_type',305,'COST_TYPE_ID_305',null,null,'dest_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values ((SELECT MAX(te_config_id)+1  FROM t_keelvar_rates_config),'adidas / Destination Transport Management Tender 2025-2027 / US','OF_OC_FTL_2024','FTL','MANDATORY','(carrier_id is null or final_dest_cntry_id is null or dest_currency_id is null)',305,'COST_TYPE_ID_305','CASE WHEN carrier_id is null THEN ''Provide Valid Carrier or Carrier should not empty|'' END||
CASE WHEN final_dest_cntry_id is null THEN ''Provide Valid Final Dest Country or Should not empty|'' END||
CASE WHEN dest_currency_id is null THEN ''Provide Valid Destination Currency or Should not empty|'' END',null,'dest_currency_id');

Insert into T_KEELVAR_EVENT_MATRIX (EVENT_NAME,MATRIX_TYPE,SHIP_MODE,SHIP_TYPE,LAST_MODIFIED_DATE,CREATION_DATE,CREATED_BY,LAST_MODIFIED_BY) values ('adidas / Destination Transport Management Tender 2025-2027 / US','OF_OC_FTL_2024','TRUCK','FTL',SYSDATE,SYSDATE,'jayakmah','jayakmah');

Insert into T_INB_RATE_CATEGORY (CATEGORY_ID,COST_TYPE_ID,SHIPTYPE_ID,CATEGORY_NAME,CREATION_DATE,MODIFICATION_DATE,LAST_MODIFIED_BY,MOT_ID) values ((select max(CATEGORY_ID)+1 from t_inb_rate_category),304,9,'On carriage FCL Truck',SYSDATE,SYSDATE,'FIA',2);
Insert into T_INB_RATE_CATEGORY (CATEGORY_ID,COST_TYPE_ID,SHIPTYPE_ID,CATEGORY_NAME,CREATION_DATE,MODIFICATION_DATE,LAST_MODIFIED_BY,MOT_ID) values ((select max(CATEGORY_ID)+1 from t_inb_rate_category),305,9,'Exceptional charge - Destination unloading waiting time',SYSDATE,SYSDATE,'FIA',2);

Insert into T_COUNTRY_COSTTYPE_BILLTO_MAP (FINAL_DEST_CTRY_ID,COST_TYPE_ID,BILL_TO,IS_MATERIAL_COUNTRY) values (228,304,'ADIDAS INTERNATIONAL TRADING AG','N');
Insert into T_COUNTRY_COSTTYPE_BILLTO_MAP (FINAL_DEST_CTRY_ID,COST_TYPE_ID,BILL_TO,IS_MATERIAL_COUNTRY) values (228,305,'ADIDAS INTERNATIONAL TRADING AG','N');

Insert into T_INB_COSTTYPE_MANDATORY_FIELDS (KEY_ID,SHIP_MODE_ID,SHIPTYPE_ID,COST_TYPE_ID,FACTORY,ORIGIN_COUNTRY,DISCHARGE_COUNTRY,FINAL_DEST_COUNTRY,PORT_OF_LOADING,PORT_OF_DISCHARGE,FINAL_DESTINATION,ORIGIN_RAIL_RAMP,DEST_RAIL_RAMP,MCC_HUB,ONCARRIAGE_TRANS_MODE,MIN_COST,FREE_DAYS,SERVICE_TYPE,SERVICE_LEVEL,OF_LT_FAST,OF_LT_SLOW,OF_LCL_LT_P2P,OF_LCL_LT_P2D,OF_LT_OC_P2D_RAIL,OF_LT_OC_P2D_TRUCK,ALLOCATION,SHPT_DATE_VALID_FROM,SHPT_DATE_VALID_TO,ACTIVE_STATUS,RATES_QUERY_STMT,RATES_ERROR_STMT) values ((SELECT max(KEY_ID)+1 FROM t_inb_costtype_mandatory_fields),2,9,304,'N','N','Y','Y','N','Y','Y','N','N','N','Y','N','N','Y','Y','N','N','N','N','Y','Y','Y',sysdate,sysdate,'Y','SELECT RATES_ID FROM T_INB_RATES WHERE ACTIVE_STATUS = ''Y'' AND shiptype_id = 9 AND cost_type_id = 304 AND carrier_id = :carrierId AND to_date(:shipmentDate) BETWEEN start_date AND end_date AND discharge_port_id = :portOfDischargeId AND final_dest_id = :finalDestinationId','ShipType <:shipTypeCode>, CostType <:costTypeCode>, Carrier <:carrierCode>, ServiceLevel <:serviceLevelCode>, ShipmentDate <:shipmentDate>, POL <:portOfLoading>, FinalDestCity <:finalDestination> AND OnCarriage MOT <:onCarriageTransMode> ');

Insert into T_INB_RATE_TYPE_UNITS (ID,TYPE,UNIT_DESC,UNIT_VALUE,MOT_ID) values ((select max(id)+1 from T_INB_RATE_TYPE_UNITS),'TRUCK','Per Container','PerContainer',2);
Insert into T_INB_RATE_TYPE_UNITS (ID,TYPE,UNIT_DESC,UNIT_VALUE,MOT_ID) values ((select max(id)+1 from T_INB_RATE_TYPE_UNITS),'TRUCK','Per Container Per Hour','PerContainerPerHour',2);

Insert into T_LOCATION_CODE (LOCATION_ID,LOCATION_CODE,LOCATION_NAME,COUNTRY_ID,ACTIVE_STATUS,IS_INVALID_CODE) values ((SELECT max(LOCATION_ID)+1 FROM t_location_code),'USRDM','Randolph MA',228,'Y','N');  

Insert into T_GROUPS (ROLE_ID,ROLE_CODE,ROLE,ROLE_DESCRIPTION,ACTIVE_STATUS,CREATION_DATE,MODIFICATION_DATE,LAST_MODIFIED_BY,ESCALATION_GROUP_ID,IS_SHOWON_UI,ROLE_TYPE) values ((SELECT max(role_id)+1 FROM t_groups),'RDLK','carrier_RDLK','Carrier Users','Y',SYSDATE,SYSDATE,'FIP',null,'Y','C');

Insert into T_PERMISSION (PERM_ID,ROLE_ID,MENU_ID,PERMISSION_READ,PERMISSION_EDIT,PERMISSION_INVISIBLE,ACTIVE_STATUS,CREATION_DATE,MODIFICATION_DATE,LAST_MODIFIED_BY,CREATED_BY,INB_OUTB_ID) values ((SELECT max(PERM_ID)+1 FROM t_permission),(SELECT role_id FROM t_groups where role = 'carrier_RDLK'),25,'Y','N','N','Y',to_date('14-MAY-25','DD-MON-RR'),to_date('14-MAY-25','DD-MON-RR'),'FIP','FIP',1);
Insert into T_PERMISSION (PERM_ID,ROLE_ID,MENU_ID,PERMISSION_READ,PERMISSION_EDIT,PERMISSION_INVISIBLE,ACTIVE_STATUS,CREATION_DATE,MODIFICATION_DATE,LAST_MODIFIED_BY,CREATED_BY,INB_OUTB_ID) values ((SELECT max(PERM_ID)+1 FROM t_permission),(SELECT role_id FROM t_groups where role = 'carrier_RDLK'),37,'Y','N','N','Y',to_date('14-MAY-25','DD-MON-RR'),to_date('14-MAY-25','DD-MON-RR'),'FIP','FIP',1);
Insert into T_PERMISSION (PERM_ID,ROLE_ID,MENU_ID,PERMISSION_READ,PERMISSION_EDIT,PERMISSION_INVISIBLE,ACTIVE_STATUS,CREATION_DATE,MODIFICATION_DATE,LAST_MODIFIED_BY,CREATED_BY,INB_OUTB_ID) values ((SELECT max(PERM_ID)+1 FROM t_permission),(SELECT role_id FROM t_groups where role = 'carrier_RDLK'),44,'Y','N','N','Y',to_date('14-MAY-25','DD-MON-RR'),to_date('14-MAY-25','DD-MON-RR'),'FIP','FIP',1);
Insert into T_PERMISSION (PERM_ID,ROLE_ID,MENU_ID,PERMISSION_READ,PERMISSION_EDIT,PERMISSION_INVISIBLE,ACTIVE_STATUS,CREATION_DATE,MODIFICATION_DATE,LAST_MODIFIED_BY,CREATED_BY,INB_OUTB_ID) values ((SELECT max(PERM_ID)+1 FROM t_permission),(SELECT role_id FROM t_groups where role = 'carrier_RDLK'),45,'Y','N','N','Y',to_date('14-MAY-25','DD-MON-RR'),to_date('14-MAY-25','DD-MON-RR'),'FIP','FIP',1);
Insert into T_PERMISSION (PERM_ID,ROLE_ID,MENU_ID,PERMISSION_READ,PERMISSION_EDIT,PERMISSION_INVISIBLE,ACTIVE_STATUS,CREATION_DATE,MODIFICATION_DATE,LAST_MODIFIED_BY,CREATED_BY,INB_OUTB_ID) values ((SELECT max(PERM_ID)+1 FROM t_permission),(SELECT role_id FROM t_groups where role = 'carrier_RDLK'),31,'Y','N','N','Y',to_date('14-MAY-25','DD-MON-RR'),to_date('14-MAY-25','DD-MON-RR'),'FIP','FIP',1);
Insert into T_PERMISSION (PERM_ID,ROLE_ID,MENU_ID,PERMISSION_READ,PERMISSION_EDIT,PERMISSION_INVISIBLE,ACTIVE_STATUS,CREATION_DATE,MODIFICATION_DATE,LAST_MODIFIED_BY,CREATED_BY,INB_OUTB_ID) values ((SELECT max(PERM_ID)+1 FROM t_permission),(SELECT role_id FROM t_groups where role = 'carrier_RDLK'),29,'Y','N','N','Y',to_date('14-MAY-25','DD-MON-RR'),to_date('14-MAY-25','DD-MON-RR'),'FIP','FIP',1);
Insert into T_PERMISSION (PERM_ID,ROLE_ID,MENU_ID,PERMISSION_READ,PERMISSION_EDIT,PERMISSION_INVISIBLE,ACTIVE_STATUS,CREATION_DATE,MODIFICATION_DATE,LAST_MODIFIED_BY,CREATED_BY,INB_OUTB_ID) values ((SELECT max(PERM_ID)+1 FROM t_permission),(SELECT role_id FROM t_groups where role = 'carrier_RDLK'),24,'Y','N','N','Y',to_date('14-MAY-25','DD-MON-RR'),to_date('14-MAY-25','DD-MON-RR'),'FIP','FIP',1);
Insert into T_PERMISSION (PERM_ID,ROLE_ID,MENU_ID,PERMISSION_READ,PERMISSION_EDIT,PERMISSION_INVISIBLE,ACTIVE_STATUS,CREATION_DATE,MODIFICATION_DATE,LAST_MODIFIED_BY,CREATED_BY,INB_OUTB_ID) values ((SELECT max(PERM_ID)+1 FROM t_permission),(SELECT role_id FROM t_groups where role = 'carrier_RDLK'),36,'Y','N','N','Y',to_date('14-MAY-25','DD-MON-RR'),to_date('14-MAY-25','DD-MON-RR'),'FIP','FIP',1);
Insert into T_PERMISSION (PERM_ID,ROLE_ID,MENU_ID,PERMISSION_READ,PERMISSION_EDIT,PERMISSION_INVISIBLE,ACTIVE_STATUS,CREATION_DATE,MODIFICATION_DATE,LAST_MODIFIED_BY,CREATED_BY,INB_OUTB_ID) values ((SELECT max(PERM_ID)+1 FROM t_permission),(SELECT role_id FROM t_groups where role = 'carrier_RDLK'),33,'Y','N','N','Y',to_date('14-MAY-25','DD-MON-RR'),to_date('14-MAY-25','DD-MON-RR'),'FIP','FIP',1);
Insert into T_PERMISSION (PERM_ID,ROLE_ID,MENU_ID,PERMISSION_READ,PERMISSION_EDIT,PERMISSION_INVISIBLE,ACTIVE_STATUS,CREATION_DATE,MODIFICATION_DATE,LAST_MODIFIED_BY,CREATED_BY,INB_OUTB_ID) values ((SELECT max(PERM_ID)+1 FROM t_permission),(SELECT role_id FROM t_groups where role = 'carrier_RDLK'),23,'Y','N','N','Y',to_date('14-MAY-25','DD-MON-RR'),to_date('14-MAY-25','DD-MON-RR'),'FIP','FIP',1);

Insert into T_INCOTERM_COSTTYPE_MAP (INCOTERM_ID,COST_TYPE_ID,APPLICABLE) values (2,304,'Yes');
Insert into T_INCOTERM_COSTTYPE_MAP (INCOTERM_ID,COST_TYPE_ID,APPLICABLE) values (4,304,'Yes');

UPDATE T_LEGAL_REQUIREMENTS_MAPPING SET COLUMN_VALUE = 'DE' WHERE KEY_ID = 650;

UPDATE T_COSTTYPE SET CATEGORY_ID = (SELECT CATEGORY_ID FROM T_INB_RATE_CATEGORY WHERE COST_TYPE_ID = 304) WHERE COST_TYPE_ID = 304;
UPDATE T_COSTTYPE SET CATEGORY_ID = (SELECT CATEGORY_ID FROM T_INB_RATE_CATEGORY WHERE COST_TYPE_ID = 305) WHERE COST_TYPE_ID = 305;

UPDATE T_CARRIER SET TRUCK_EDI_210_ENABLE = 'Y' WHERE CARRIER_CODE = 'RDLK';

UPDATE T_INB_RATE_CATEGORY SET CATEGORY_NAME = 'Exceptional charge - Destination unloading waiting time - 3030' WHERE COST_TYPE_ID = 305;
UPDATE T_INB_RATE_CATEGORY SET CATEGORY_NAME = 'On carriage FCL Truck - 3029' WHERE COST_TYPE_ID = 304;

COMMIT;


















