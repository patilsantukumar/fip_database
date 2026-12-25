
ALTER SESSION SET CURRENT_SCHEMA=FIA;

--INSERT INTO T_KEELVAR_EVENT_MATRIX

UPDATE t_keelvar_event_matrix SET event_name='Ocean Freight_Ad hoc_FCL_Ad-hoc--old',last_modified_date=sysdate
WHERE event_name='Ocean Freight_Ad hoc_FCL_Ad-hoc' AND matrix_type='OF_FCL_2020_ADHOC';

UPDATE t_keelvar_event_matrix SET event_name='adidas Global LCL MCC RFQ 2022-2023--old',last_modified_date=sysdate
WHERE event_name='adidas Global LCL MCC RFQ 2022-2023' AND matrix_type='OF_LCL_MCC_2020';

UPDATE t_keelvar_event_matrix SET event_name='Ocean Freight_Ad hoc_LCL & MCC_Ad-hoc--old',last_modified_date=sysdate
WHERE event_name='Ocean Freight_Ad hoc_LCL & MCC_Ad-hoc' AND matrix_type='OF_LCL_MCC_2020_ADHOC';
COMMIT;
/

INSERT INTO T_KEELVAR_EVENT_MATRIX (EVENT_NAME,MATRIX_TYPE,SHIP_MODE,SHIP_TYPE,LAST_MODIFIED_DATE,CREATION_DATE,CREATED_BY,LAST_MODIFIED_BY) 
VALUES ('adidas Global Ocean Freight Tender 2022-2023 - RR - 22 - MSC','OF_FCL_EXP_2022','Ocean','FCL',null,sysdate,'FIA',null);
INSERT INTO T_KEELVAR_EVENT_MATRIX (EVENT_NAME,MATRIX_TYPE,SHIP_MODE,SHIP_TYPE,LAST_MODIFIED_DATE,CREATION_DATE,CREATED_BY,LAST_MODIFIED_BY) 
VALUES ('adidas Global Ocean Freight Tender 2022-2023 - RR - 22 - DSV','OF_FCL_EXP_2022','Ocean','FCL',null,sysdate,'FIA',null);
INSERT INTO T_KEELVAR_EVENT_MATRIX (EVENT_NAME,MATRIX_TYPE,SHIP_MODE,SHIP_TYPE,LAST_MODIFIED_DATE,CREATION_DATE,CREATED_BY,LAST_MODIFIED_BY) 
VALUES ('adidas Global Ocean Freight Tender 2022-2023 - LTA Q1 2023 - Maersk','OF_FCL_EXP_2022','Ocean','FCL',null,sysdate,'FIA',null);

INSERT INTO T_KEELVAR_EVENT_MATRIX (EVENT_NAME,MATRIX_TYPE,SHIP_MODE,SHIP_TYPE,LAST_MODIFIED_DATE,CREATION_DATE,CREATED_BY,LAST_MODIFIED_BY) 
VALUES ('Ocean Freight_Ad hoc_FCL_Ad-hoc','OF_FCL_EXP_2022_ADHOC','Ocean','FCL',null,sysdate,'FIA',null);
INSERT INTO T_KEELVAR_EVENT_MATRIX (EVENT_NAME,MATRIX_TYPE,SHIP_MODE,SHIP_TYPE,LAST_MODIFIED_DATE,CREATION_DATE,CREATED_BY,LAST_MODIFIED_BY) 
VALUES ('adidas Global LCL MCC RFQ 2022-2023','OF_LCL_MCC_EXP_2022','Ocean','LCL/MCC',null,sysdate,'FIA',null);
INSERT INTO T_KEELVAR_EVENT_MATRIX (EVENT_NAME,MATRIX_TYPE,SHIP_MODE,SHIP_TYPE,LAST_MODIFIED_DATE,CREATION_DATE,CREATED_BY,LAST_MODIFIED_BY) 
VALUES ('Ocean Freight_Ad hoc_LCL & MCC_Ad-hoc','OF_LCL_MCC_EXP_2022_ADHOC','Ocean','LCL/MCC',null,sysdate,'FIA',null);

--Insert into T_KEELVAR_RATES_CONFIG

Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (1886,'Ocean Freight_Ad hoc_FCL_Ad-hoc','OF_FCL_EXP_2022_ADHOC','FCL','DUPLICATE_CHECK','carrier,origin_port_car,dest_port_car, final_dest_port_car,start_date,end_date,ship_type',13,'COST_TYPE_ID_13',null,null,'currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (1887,'Ocean Freight_Ad hoc_FCL_Ad-hoc','OF_FCL_EXP_2022_ADHOC','FCL','DUPLICATE_CHECK','carrier,origin_port_car,dest_port_car, final_dest_port_car,start_date,end_date,ship_type,on_carr_mot',20,'COST_TYPE_ID_TRUCK_20',null,null,'dest_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (1888,'Ocean Freight_Ad hoc_FCL_Ad-hoc','OF_FCL_EXP_2022_ADHOC','FCL','0_UNIT_RATE','(of_20GP=0 AND of_40GP=0 AND of_40HC=0 AND of_45HC=0 AND of_40NOR=0)',13,'COST_TYPE_ID_13','Please provide non zero rate for cost type 13 |',null,'currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (1889,'Ocean Freight_Ad hoc_FCL_Ad-hoc','OF_FCL_EXP_2022_ADHOC','FCL','RATES_CHECK','rates.shiptype_id = stg.shiptype_id AND  rates.port_loading_id = stg.origin_port_id AND rates.discharge_port_id = stg.dest_port_id AND rates.final_dest_id = stg.final_dest_port_id',13,'COST_TYPE_ID_13','oncarriage_trans_mode=null,mcc_hub_id=null,factory_id=null,of_lt_slow=null,of_lt_oc_p2d_truck=null,of_lt_oc_p2d_rail=null,of_lcl_lt_p2p=null,allocation=null,origin_factory_country_id=null,dest_mode_of_transport=null',null,'currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (1890,'Ocean Freight_Ad hoc_FCL_Ad-hoc','OF_FCL_EXP_2022_ADHOC','FCL','MANDATORY','(carrier_id is null or origin_port_id is null or dest_port_id is null or final_dest_port_id is null or currency_id is null)',53,'COST_TYPE_ID_53','CASE WHEN carrier_id is null THEN ''Provide Valid Carrier or Carrier should not empty|'' END||
CASE WHEN origin_port_id is null THEN ''Provide Valid Origin Port or Should not empty|'' END||
CASE WHEN dest_port_id is null THEN ''Provide Valid Destination Port or Should not empty|'' END||
CASE WHEN final_dest_port_id is null THEN ''Provide Valid Final Destination Port or Should not empty|'' END||
CASE WHEN currency_id is null THEN ''Provide Valid Currency or Should not empty|'' END',null,'currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (1891,'Ocean Freight_Ad hoc_FCL_Ad-hoc','OF_FCL_EXP_2022_ADHOC','FCL','DUPLICATE_CHECK','carrier,origin_port_car,dest_port_car, final_dest_port_car,start_date,end_date,ship_type',53,'COST_TYPE_ID_53',null,null,'currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (1892,'Ocean Freight_Ad hoc_FCL_Ad-hoc','OF_FCL_EXP_2022_ADHOC','FCL','COSTTYPE','of_cost_1052>0',53,'COST_TYPE_ID_53',null,null,'currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (1893,'Ocean Freight_Ad hoc_FCL_Ad-hoc','OF_FCL_EXP_2022_ADHOC','FCL','0_UNIT_RATE','of_cost_1052=0',53,'COST_TYPE_ID_53','Please provide non zero rate for cost type 53 |',null,'dest_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (1894,'Ocean Freight_Ad hoc_FCL_Ad-hoc','OF_FCL_EXP_2022_ADHOC','FCL','RATES_CHECK','rates.shiptype_id = stg.shiptype_id AND  rates.port_loading_id = stg.origin_port_id AND rates.discharge_port_id = stg.dest_port_id AND rates.final_dest_id = stg.final_dest_port_id',53,'COST_TYPE_ID_53','oncarriage_trans_mode=null,mcc_hub_id=null,factory_id=null,of_lt_slow=null,of_lt_oc_p2d_truck=null,of_lt_oc_p2d_rail=null,of_lcl_lt_p2p=null,allocation=null,origin_factory_country_id=null,dest_mode_of_transport=null','of_cost_1052','currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (1895,'Ocean Freight_Ad hoc_FCL_Ad-hoc','OF_FCL_EXP_2022_ADHOC','FCL','MANDATORY','(carrier_id is null or origin_port_id is null or dest_port_id is null or final_dest_port_id is null or dest_currency_id is null)',15,'COST_TYPE_ID_15','CASE WHEN carrier_id is null THEN ''Provide Valid Carrier or Carrier should not empty|'' END||
CASE WHEN origin_port_id is null THEN ''Provide Valid Origin Port or Should not empty|'' END||
CASE WHEN dest_port_id is null THEN ''Provide Valid Destination Port or Should not empty|'' END||
CASE WHEN final_dest_port_id is null THEN ''Provide Valid Final Destination Port or Should not empty|'' END||
CASE WHEN dest_currency_id is null THEN ''Provide Valid Destination Currency or Should not empty|'' END',null,'dest_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (1896,'Ocean Freight_Ad hoc_FCL_Ad-hoc','OF_FCL_EXP_2022_ADHOC','FCL','DUPLICATE_CHECK','carrier,origin_port_car,dest_port_car, final_dest_port_car,start_date,end_date,ship_type',15,'COST_TYPE_ID_15',null,null,'dest_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (1897,'Ocean Freight_Ad hoc_FCL_Ad-hoc','OF_FCL_EXP_2022_ADHOC','FCL','COSTTYPE','( dthc_20GP >0 OR dthc_40GP >0 OR dthc_40HC >0 OR dthc_45HC >0 OR dthc_40NOR >0)',15,'COST_TYPE_ID_15',null,null,'dest_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (1898,'Ocean Freight_Ad hoc_FCL_Ad-hoc','OF_FCL_EXP_2022_ADHOC','FCL','COSTTYPE','(oc_20GP_truck>0 OR oc_40GP_truck>0 OR oc_40HC_truck>0 OR oc_45HC_truck>0 OR oc_40NOR_truck>0 )',20,'COST_TYPE_ID_TRUCK_20',null,null,'dest_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (1899,'Ocean Freight_Ad hoc_FCL_Ad-hoc','OF_FCL_EXP_2022_ADHOC','FCL','0_UNIT_RATE','(oc_20GP_truck=0 AND oc_40GP_truck=0 AND  oc_40HC_truck=0 AND oc_45HC_truck=0 AND oc_40NOR_truck=0)',20,'COST_TYPE_ID_TRUCK_20','Please provide non zero rate for cost type 20 - TRUCK |',null,'currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (1900,'Ocean Freight_Ad hoc_FCL_Ad-hoc','OF_FCL_EXP_2022_ADHOC','FCL','RATES_CHECK','  rates.shiptype_id = stg.shiptype_id  AND  rates.port_loading_id = stg.origin_port_id AND rates.discharge_port_id = stg.dest_port_id AND rates.final_dest_id = stg.final_dest_port_id and  upper(rates.oncarriage_trans_mode) IN (''TRUCK'',''TRAIN'')  ',20,'COST_TYPE_ID_TRUCK_20','mcc_hub_id=null,of_lt_slow=null,of_lt_oc_p2d_rail=null,of_lcl_lt_p2p=null,allocation=null',null,'dest_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (1901,'Ocean Freight_Ad hoc_FCL_Ad-hoc','OF_FCL_EXP_2022_ADHOC','FCL','MANDATORY','(carrier_id is null or origin_port_id is null or dest_port_id is null or final_dest_port_id is null or
(UPPER(on_carr_mot) in (''RAIL'',''RAIL-TRUCK'') AND dest_railramp_port_id is null) or dest_currency_id is null)',22,'COST_TYPE_ID_22','CASE WHEN carrier_id is null THEN ''Provide Valid Carrier or Carrier should not empty|'' END||
CASE WHEN origin_port_id is null THEN ''Provide Valid Origin Port or Should not empty|'' END||
CASE WHEN dest_port_id is null THEN ''Provide Valid Destination Port or Should not empty|'' END||
CASE WHEN final_dest_port_id is null THEN ''Provide Valid Final Destination Port or Should not empty|'' END||
CASE WHEN (upper(on_carr_mot) in (''RAIL'',''RAIL-TRUCK'') AND dest_railramp_port_id is null) THEN ''Provide Valid Destination Rail Ramp Port or Should not empty|'' END||
CASE WHEN dest_currency_id is null THEN ''Provide Valid Destination Currency or Should not empty|'' END',null,'dest_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (1902,'Ocean Freight_Ad hoc_FCL_Ad-hoc','OF_FCL_EXP_2022_ADHOC','FCL','DUPLICATE_CHECK','carrier,origin_port_car,dest_port_car, final_dest_port_car,dest_railramp_port_car,start_date,end_date,ship_type',22,'COST_TYPE_ID_22',null,null,'dest_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (1903,'Ocean Freight_Ad hoc_FCL_Ad-hoc','OF_FCL_EXP_2022_ADHOC','FCL','COSTTYPE','( dnd_dem_20gp_1020> 0 OR dnd_dem_40gp_1020>0 OR dnd_dem_40hc_1020>0 OR dnd_dem_45hc_1020>0 OR dnd_dem_40nor_1020>0)',22,'COST_TYPE_ID_22',null,null,'dest_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (1904,'Ocean Freight_Ad hoc_FCL_Ad-hoc','OF_FCL_EXP_2022_ADHOC','FCL','0_UNIT_RATE','(dnd_dem_20gp_1020=0 AND dnd_dem_40gp_1020=0 AND dnd_dem_40hc_1020=0 AND dnd_dem_45hc_1020=0 AND dnd_dem_40nor_1020>0)',22,'COST_TYPE_ID_22','Please provide non zero rate for cost type 22 |',null,'dest_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (1905,'Ocean Freight_Ad hoc_FCL_Ad-hoc','OF_FCL_EXP_2022_ADHOC','FCL','RATES_CHECK','rates.shiptype_id = stg.shiptype_id AND  rates.port_loading_id = stg.origin_port_id AND rates.discharge_port_id = stg.dest_port_id AND rates.final_dest_id = stg.final_dest_port_id  AND (( rates.oncarriage_trans_mode IS NOT NULL AND upper(rates.oncarriage_trans_mode)  = (select UPPER(mode_desc) from t_inb_oncarriage_trans_mode where INSTR('',''||UPPER(te_mapping)||'','','',''||UPPER(stg.on_carr_mot)||'','') >0)) OR (rates.oncarriage_trans_mode IS NULL))  AND CASE WHEN upper(rates.oncarriage_trans_mode) in (''RAIL'',''RAIL-TRUCK'',''RAIL/TRUCK'') THEN rates.dest_railramp_port_id ELSE 1 END = CASE WHEN upper(rates.oncarriage_trans_mode) in (''RAIL'',''RAIL-TRUCK'',''RAIL/TRUCK'') THEN stg.dest_railramp_port_id ELSE 1 END',22,'COST_TYPE_ID_22','mcc_hub_id=null,factory_id=null,of_lt_slow=null,of_lt_oc_p2d_truck=null,of_lt_oc_p2d_rail=null,of_lcl_lt_p2p=null,allocation=null,origin_factory_country_id=null,dest_mode_of_transport=null',null,'dest_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (1906,'Ocean Freight_Ad hoc_FCL_Ad-hoc','OF_FCL_EXP_2022_ADHOC','FCL','MANDATORY','(carrier_id is null or origin_port_id is null or dest_port_id is null or final_dest_port_id is null or
(UPPER(on_carr_mot) in (''RAIL'',''RAIL-TRUCK'') AND dest_railramp_port_id is null) or dest_currency_id is null )',18,'COST_TYPE_ID_18','CASE WHEN carrier_id is null THEN ''Provide Valid Carrier or Carrier should not empty|'' END||
CASE WHEN origin_port_id is null THEN ''Provide Valid Origin Port or Should not empty|'' END||
CASE WHEN dest_port_id is null THEN ''Provide Valid Destination Port or Should not empty|'' END||
CASE WHEN final_dest_port_id is null THEN ''Provide Valid Final Destination Port or Should not empty|'' END||
CASE WHEN (upper(on_carr_mot) in (''RAIL'',''RAIL-TRUCK'') AND dest_railramp_port_id is null) THEN ''Provide Valid Destination Rail Ramp Port or Should not empty|'' END||
CASE WHEN dest_currency_id is null THEN ''Provide Valid Destination Currency or Should not empty|'' END',null,'dest_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (1907,'Ocean Freight_Ad hoc_FCL_Ad-hoc','OF_FCL_EXP_2022_ADHOC','FCL','DUPLICATE_CHECK','carrier,origin_port_car,dest_port_car, final_dest_port_car,dest_railramp_port_car,start_date,end_date,ship_type',18,'COST_TYPE_ID_18',null,null,'dest_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (1908,'Ocean Freight_Ad hoc_FCL_Ad-hoc','OF_FCL_EXP_2022_ADHOC','FCL','COSTTYPE','( dnd_prtstrg_20gp_1023> 0 OR dnd_prtstrg_40gp_1023>0 OR dnd_prtstrg_40hc_1023>0 OR dnd_prtstrg_45hc_1023>0 OR dnd_prtstrg_40nor_1023>0)',18,'COST_TYPE_ID_18',null,null,'dest_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (1909,'Ocean Freight_Ad hoc_FCL_Ad-hoc','OF_FCL_EXP_2022_ADHOC','FCL','RATES_CHECK','rates.shiptype_id = stg.shiptype_id AND  rates.port_loading_id = stg.origin_port_id AND rates.discharge_port_id = stg.dest_port_id AND rates.final_dest_id = stg.final_dest_port_id  AND (( rates.oncarriage_trans_mode IS NOT NULL AND upper(rates.oncarriage_trans_mode)  = (select UPPER(mode_desc) from t_inb_oncarriage_trans_mode where INSTR('',''||UPPER(te_mapping)||'','','',''||UPPER(stg.on_carr_mot)||'','') >0)) OR (rates.oncarriage_trans_mode IS NULL))  AND CASE WHEN upper(rates.oncarriage_trans_mode) in (''RAIL'',''RAIL-TRUCK'',''RAIL/TRUCK'') THEN rates.dest_railramp_port_id ELSE 1 END = CASE WHEN upper(rates.oncarriage_trans_mode) in (''RAIL'',''RAIL-TRUCK'',''RAIL/TRUCK'') THEN stg.dest_railramp_port_id ELSE 1 END',18,'COST_TYPE_ID_18','mcc_hub_id=null,factory_id=null,of_lt_slow=null,of_lt_oc_p2d_truck=null,of_lt_oc_p2d_rail=null,of_lcl_lt_p2p=null,allocation=null,origin_factory_country_id=null,dest_mode_of_transport=null',null,'dest_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (1910,'Ocean Freight_Ad hoc_FCL_Ad-hoc','OF_FCL_EXP_2022_ADHOC',null,'NON_EXISTS','COST_TYPE_ID_31 IS NULL AND COST_TYPE_ID_2 IS NULL AND COST_TYPE_ID_13 IS NULL AND COST_TYPE_ID_15 IS NULL AND COST_TYPE_ID_TRUCK_20 IS NULL AND COST_TYPE_ID_53 IS NULL AND COST_TYPE_ID_22 IS NULL AND COST_TYPE_ID_18 IS NULL AND COST_TYPE_ID_249 IS NULL  AND COST_TYPE_ID_6 IS NULL AND COST_TYPE_ID_49 IS NULL AND COST_TYPE_ID_156 IS NULL AND COST_TYPE_ID_40 IS NULL AND COST_TYPE_ID_122 IS NULL AND COST_TYPE_ID_16 IS NULL AND COST_TYPE_ID_41 IS NULL AND COST_TYPE_ID_254 IS NULL AND COST_TYPE_ID_282 IS NULL AND COST_TYPE_ID_276 IS NULL',null,null,null,null,null);
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (1911,'Ocean Freight_Ad hoc_FCL_Ad-hoc','OF_FCL_EXP_2022_ADHOC','FCL','0_UNIT_RATE','(dnd_prtstrg_20gp_1023=0 AND dnd_prtstrg_40gp_1023=0 AND dnd_prtstrg_40hc_1023=0 AND dnd_prtstrg_45hc_1023=0 AND dnd_prtstrg_40nor_1023>0)',18,'COST_TYPE_ID_18','Please provide non zero rate for cost type 18 |',null,'dest_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (1912,'Ocean Freight_Ad hoc_FCL_Ad-hoc','OF_FCL_EXP_2022_ADHOC','FCL','MANDATORY','(carrier_id is null or origin_port_id is null or dest_port_id is null or final_dest_port_id is null or origin_currency_id is null)',31,'COST_TYPE_ID_31','CASE WHEN carrier_id is null THEN ''Provide Valid Carrier or Carrier should not empty|'' END||
CASE WHEN origin_port_id is null THEN ''Provide Valid Origin Port or Should not empty|'' END||
CASE WHEN dest_port_id is null THEN ''Provide Valid Destination Port or Should not empty|'' END||
CASE WHEN final_dest_port_id is null THEN ''Provide Valid Final Destination Port or Should not empty|'' END||
CASE WHEN origin_currency_id is null THEN ''Provide Valid Origin Currency or Should not empty|'' END',null,'origin_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (1913,'Ocean Freight_Ad hoc_FCL_Ad-hoc','OF_FCL_EXP_2022_ADHOC','FCL','DUPLICATE_CHECK','carrier,origin_port_car,dest_port_car, final_dest_port_car,start_date,end_date,ship_type',31,'COST_TYPE_ID_31',null,null,'origin_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (1914,'Ocean Freight_Ad hoc_FCL_Ad-hoc','OF_FCL_EXP_2022_ADHOC','FCL','COSTTYPE','of_orig_cost_1031>0',31,'COST_TYPE_ID_31',null,null,'origin_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (1915,'Ocean Freight_Ad hoc_FCL_Ad-hoc','OF_FCL_EXP_2022_ADHOC','FCL','0_UNIT_RATE','of_orig_cost_1031=0',31,'COST_TYPE_ID_31','Please provide non zero rate for cost type 31 |',null,null);
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (1916,'Ocean Freight_Ad hoc_FCL_Ad-hoc','OF_FCL_EXP_2022_ADHOC','FCL','RATES_CHECK','rates.shiptype_id = stg.shiptype_id AND  rates.port_loading_id = stg.origin_port_id AND rates.discharge_port_id = stg.dest_port_id AND rates.final_dest_id = stg.final_dest_port_id',31,'COST_TYPE_ID_31','oncarriage_trans_mode=null,mcc_hub_id=null,factory_id=null,of_lt_slow=null,of_lt_oc_p2d_truck=null,of_lt_oc_p2d_rail=null,of_lcl_lt_p2p=null,allocation=null,origin_factory_country_id=null,dest_mode_of_transport=null','of_orig_cost_1031','origin_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (1917,'Ocean Freight_Ad hoc_FCL_Ad-hoc','OF_FCL_EXP_2022_ADHOC','FCL','DUPLICATE_CHECK','carrier,origin_port_car,dest_port_car, final_dest_port_car,start_date,end_date,ship_type',2,'COST_TYPE_ID_2',null,null,'origin_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (1918,'Ocean Freight_Ad hoc_FCL_Ad-hoc','OF_FCL_EXP_2022_ADHOC','FCL','COSTTYPE','( of_orig_20GP_1009> 0 OR of_orig_40GP_1009>0 OR of_orig_40HC_1009>0 OR of_orig_45HC_1009>0 OR of_orig_40NOR_1009>0)',2,'COST_TYPE_ID_2',null,null,'origin_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (1919,'Ocean Freight_Ad hoc_FCL_Ad-hoc','OF_FCL_EXP_2022_ADHOC','FCL','0_UNIT_RATE','(of_orig_20GP_1009=0 AND of_orig_40GP_1009=0 AND of_orig_40HC_1009=0 AND of_orig_45HC_1009=0 AND of_orig_40NOR_1009>0)',2,'COST_TYPE_ID_2','Please provide non zero rate for cost type 2 |',null,'origin_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (1920,'Ocean Freight_Ad hoc_FCL_Ad-hoc','OF_FCL_EXP_2022_ADHOC','FCL','RATES_CHECK','rates.shiptype_id = stg.shiptype_id AND  rates.port_loading_id = stg.origin_port_id AND rates.discharge_port_id = stg.dest_port_id AND rates.final_dest_id = stg.final_dest_port_id ',2,'COST_TYPE_ID_2','oncarriage_trans_mode=null,mcc_hub_id=null,factory_id=null,of_lt_slow=null,of_lt_oc_p2d_truck=null,of_lt_oc_p2d_rail=null,of_lcl_lt_p2p=null,allocation=null,origin_factory_country_id=null,dest_mode_of_transport=null',null,'origin_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (1921,'Ocean Freight_Ad hoc_FCL_Ad-hoc','OF_FCL_EXP_2022_ADHOC','FCL','MANDATORY','(carrier_id is null or origin_port_id is null or dest_port_id is null or final_dest_port_id is null or origin_currency_id is null)',2,'COST_TYPE_ID_2','CASE WHEN carrier_id is null THEN ''Provide Valid Carrier or Carrier should not empty|'' END||
CASE WHEN origin_port_id is null THEN ''Provide Valid Origin Port or Should not empty|'' END||
CASE WHEN dest_port_id is null THEN ''Provide Valid Destination Port or Should not empty|'' END||
CASE WHEN final_dest_port_id is null THEN ''Provide Valid Final Destination Port or Should not empty|'' END||
CASE WHEN origin_currency_id is null THEN ''Provide Valid Origin Currency or Should not empty|'' END',null,'origin_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (1922,'Ocean Freight_Ad hoc_FCL_Ad-hoc','OF_FCL_EXP_2022_ADHOC','FCL','MANDATORY','(carrier_id is null or origin_port_id is null or dest_port_id is null or final_dest_port_id is null or currency_id is null)',13,'COST_TYPE_ID_13','CASE WHEN carrier_id is null THEN ''Provide Valid Carrier or Carrier should not empty|'' END||
CASE WHEN origin_port_id is null THEN ''Provide Valid Origin Port or Should not empty|'' END||
CASE WHEN dest_port_id is null THEN ''Provide Valid Destination Port or Should not empty|'' END||
CASE WHEN final_dest_port_id is null THEN ''Provide Valid Final Destination Port or Should not empty|'' END||
CASE WHEN currency_id is null THEN ''Provide Valid Currency or Should not empty|'' END',null,'currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (1923,'Ocean Freight_Ad hoc_FCL_Ad-hoc','OF_FCL_EXP_2022_ADHOC','FCL','0_UNIT_RATE','( dthc_20GP =0 AND dthc_40GP =0 AND dthc_40HC=0 AND dthc_45HC=0 AND dthc_40NOR=0)',15,'COST_TYPE_ID_15','Please provide non zero rate for cost type 15 |',null,'currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (1924,'Ocean Freight_Ad hoc_FCL_Ad-hoc','OF_FCL_EXP_2022_ADHOC','FCL','RATES_CHECK','rates.shiptype_id = stg.shiptype_id AND  rates.port_loading_id = stg.origin_port_id AND rates.discharge_port_id = stg.dest_port_id AND rates.final_dest_id = stg.final_dest_port_id',15,'COST_TYPE_ID_15','oncarriage_trans_mode=null,mcc_hub_id=null,factory_id=null,of_lt_slow=null,of_lt_oc_p2d_truck=null,of_lt_oc_p2d_rail=null,of_lcl_lt_p2p=null,allocation=null,origin_factory_country_id=null,dest_mode_of_transport=null',null,'dest_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (1925,'Ocean Freight_Ad hoc_FCL_Ad-hoc','OF_FCL_EXP_2022_ADHOC','FCL','MANDATORY','(carrier_id is null or origin_port_id is null or dest_port_id is null or final_dest_port_id is null or dest_currency_id is null)',20,'COST_TYPE_ID_TRUCK_20','CASE WHEN carrier_id is null THEN ''Provide Valid Carrier or Carrier should not empty|'' END||
CASE WHEN origin_port_id is null THEN ''Provide Valid Origin Port or Should not empty|'' END||
CASE WHEN dest_port_id is null THEN ''Provide Valid Destination Port or Should not empty|'' END||
CASE WHEN final_dest_port_id is null THEN ''Provide Valid Final Destination Port or Should not empty|'' END||
CASE WHEN dest_currency_id is null THEN ''Provide Valid Destination Currency or Should not empty|'' END',null,'dest_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (1926,'Ocean Freight_Ad hoc_FCL_Ad-hoc','OF_FCL_EXP_2022_ADHOC','FCL','COSTTYPE','(of_20GP>0 OR of_40GP>0 OR of_40HC>0 OR of_45HC>0 OR of_40NOR>0)',13,'COST_TYPE_ID_13',null,null,'currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (1927,'Ocean Freight_Ad hoc_FCL_Ad-hoc','OF_FCL_EXP_2022_ADHOC','FCL','MANDATORY','(carrier_id is null or origin_cntry_id is null or origin_currency_id is null)',6,'COST_TYPE_ID_6','CASE WHEN carrier_id is null THEN ''Provide Valid Carrier or Carrier should not empty|'' END||
CASE WHEN origin_cntry_id is null THEN ''Provide Valid Origin Country or Should not empty|'' END||
CASE WHEN origin_currency_id is null THEN ''Provide Valid Origin Currency or Should not empty|'' END',null,'origin_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (1928,'Ocean Freight_Ad hoc_FCL_Ad-hoc','OF_FCL_EXP_2022_ADHOC','FCL','DUPLICATE_CHECK','carrier,origin_cntry,start_date,end_date,ship_type',6,'COST_TYPE_ID_6',null,null,'origin_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (1929,'Ocean Freight_Ad hoc_FCL_Ad-hoc','OF_FCL_EXP_2022_ADHOC','FCL','COSTTYPE','of_cost_1005>0',6,'COST_TYPE_ID_6',null,null,'origin_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (1930,'Ocean Freight_Ad hoc_FCL_Ad-hoc','OF_FCL_EXP_2022_ADHOC','FCL','0_UNIT_RATE','of_cost_1005=0',6,'COST_TYPE_ID_6','Please provide non zero rate for cost type 6 |',null,'origin_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (1931,'Ocean Freight_Ad hoc_FCL_Ad-hoc','OF_FCL_EXP_2022_ADHOC','FCL','RATES_CHECK','rates.shiptype_id = stg.shiptype_id  AND rates.origin_country_id = stg.origin_cntry_id ',6,'COST_TYPE_ID_6','oncarriage_trans_mode=null,mcc_hub_id=null,port_loading_id=null,final_dest_id=null,discharge_port_id=null,factory_id=null,discharge_country_id=null,FINAL_DEST_COUNTRY_ID =NULL,of_lt_fast=null,of_lt_slow=null,of_lt_oc_p2d_truck=null,of_lt_oc_p2d_rail=null,of_lcl_lt_p2p=null,of_lcl_lt_p2d=null,allocation=null,origin_factory_country_id=null,dest_mode_of_transport=null','of_cost_1005','origin_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (1932,'Ocean Freight_Ad hoc_FCL_Ad-hoc','OF_FCL_EXP_2022_ADHOC','FCL','MANDATORY','(carrier_id is null or origin_cntry_id is null or origin_currency_id is null)',282,'COST_TYPE_ID_282','CASE WHEN carrier_id is null THEN ''Provide Valid Carrier or Carrier should not empty|'' END||
CASE WHEN origin_cntry_id is null THEN ''Provide Valid Origin Country or Should not empty|'' END||
CASE WHEN origin_currency_id is null THEN ''Provide Valid Origin Currency or Should not empty|'' END',null,'origin_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (1933,'Ocean Freight_Ad hoc_FCL_Ad-hoc','OF_FCL_EXP_2022_ADHOC','FCL','DUPLICATE_CHECK','carrier,origin_cntry,start_date,end_date,ship_type',282,'COST_TYPE_ID_282',null,null,'origin_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (1934,'Ocean Freight_Ad hoc_FCL_Ad-hoc','OF_FCL_EXP_2022_ADHOC','FCL','COSTTYPE','of_cost_1120>0',282,'COST_TYPE_ID_282',null,null,'origin_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (1935,'Ocean Freight_Ad hoc_FCL_Ad-hoc','OF_FCL_EXP_2022_ADHOC','FCL','0_UNIT_RATE','of_cost_1120=0',282,'COST_TYPE_ID_282','Please provide non zero rate for cost type 282 |',null,'origin_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (1936,'Ocean Freight_Ad hoc_FCL_Ad-hoc','OF_FCL_EXP_2022_ADHOC','FCL','RATES_CHECK','rates.shiptype_id = stg.shiptype_id  AND rates.origin_country_id = stg.origin_cntry_id ',282,'COST_TYPE_ID_282','oncarriage_trans_mode=null,mcc_hub_id=null,port_loading_id=null,final_dest_id=null,discharge_port_id=null,factory_id=null,discharge_country_id=null,FINAL_DEST_COUNTRY_ID =NULL,of_lt_fast=null,of_lt_slow=null,of_lt_oc_p2d_truck=null,of_lt_oc_p2d_rail=null,of_lcl_lt_p2p=null,of_lcl_lt_p2d=null,allocation=null,origin_factory_country_id=null,dest_mode_of_transport=null','of_cost_1120','origin_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (1937,'Ocean Freight_Ad hoc_FCL_Ad-hoc','OF_FCL_EXP_2022_ADHOC','FCL','MANDATORY','(carrier_id is null or origin_cntry_id is null or currency_id is null)',49,'COST_TYPE_ID_49','CASE WHEN carrier_id is null THEN ''Provide Valid Carrier or Carrier should not empty|'' END||
CASE WHEN origin_cntry_id is null THEN ''Provide Valid Origin Country or Should not empty|'' END||
CASE WHEN currency_id is null THEN ''Provide Valid Currency or Should not empty|'' END',null,'currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (1938,'Ocean Freight_Ad hoc_FCL_Ad-hoc','OF_FCL_EXP_2022_ADHOC','FCL','DUPLICATE_CHECK','carrier,origin_cntry,start_date,end_date,ship_type',49,'COST_TYPE_ID_49',null,null,'currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (1939,'Ocean Freight_Ad hoc_FCL_Ad-hoc','OF_FCL_EXP_2022_ADHOC','FCL','COSTTYPE','of_cost_1049>0',49,'COST_TYPE_ID_49',null,null,'currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (1940,'Ocean Freight_Ad hoc_FCL_Ad-hoc','OF_FCL_EXP_2022_ADHOC','FCL','0_UNIT_RATE','of_cost_1049=0',49,'COST_TYPE_ID_49','Please provide non zero rate for cost type 49 |',null,'currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (1941,'Ocean Freight_Ad hoc_FCL_Ad-hoc','OF_FCL_EXP_2022_ADHOC','FCL','RATES_CHECK','rates.shiptype_id = stg.shiptype_id  AND rates.origin_country_id = stg.origin_cntry_id ',49,'COST_TYPE_ID_49','oncarriage_trans_mode=null,mcc_hub_id=null,port_loading_id=null,final_dest_id=null,discharge_port_id=null,factory_id=null,discharge_country_id=null,FINAL_DEST_COUNTRY_ID =NULL,of_lt_fast=null,of_lt_slow=null,of_lt_oc_p2d_truck=null,of_lt_oc_p2d_rail=null,of_lcl_lt_p2p=null,of_lcl_lt_p2d=null,allocation=null,origin_factory_country_id=null,dest_mode_of_transport=null','of_cost_1049','currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (1942,'Ocean Freight_Ad hoc_FCL_Ad-hoc','OF_FCL_EXP_2022_ADHOC','FCL','MANDATORY','(carrier_id is null or origin_cntry_id is null or currency_id is null)',156,'COST_TYPE_ID_156','CASE WHEN carrier_id is null THEN ''Provide Valid Carrier or Carrier should not empty|'' END||
CASE WHEN origin_cntry_id is null THEN ''Provide Valid Origin Country or Should not empty|'' END||
CASE WHEN currency_id is null THEN ''Provide Valid Currency or Should not empty|'' END',null,'currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (1943,'Ocean Freight_Ad hoc_FCL_Ad-hoc','OF_FCL_EXP_2022_ADHOC','FCL','DUPLICATE_CHECK','carrier,origin_cntry,start_date,end_date,ship_type',156,'COST_TYPE_ID_156',null,null,'currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (1944,'Ocean Freight_Ad hoc_FCL_Ad-hoc','OF_FCL_EXP_2022_ADHOC','FCL','COSTTYPE','of_cost_1079>0',156,'COST_TYPE_ID_156',null,null,'currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (1945,'Ocean Freight_Ad hoc_FCL_Ad-hoc','OF_FCL_EXP_2022_ADHOC','FCL','0_UNIT_RATE','of_cost_1079=0',156,'COST_TYPE_ID_156','Please provide non zero rate for cost type 156 |',null,'currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (1946,'Ocean Freight_Ad hoc_FCL_Ad-hoc','OF_FCL_EXP_2022_ADHOC','FCL','RATES_CHECK','rates.shiptype_id = stg.shiptype_id  AND rates.origin_country_id = stg.origin_cntry_id ',156,'COST_TYPE_ID_156','oncarriage_trans_mode=null,mcc_hub_id=null,port_loading_id=null,final_dest_id=null,discharge_port_id=null,factory_id=null,discharge_country_id=null,FINAL_DEST_COUNTRY_ID =NULL,of_lt_fast=null,of_lt_slow=null,of_lt_oc_p2d_truck=null,of_lt_oc_p2d_rail=null,of_lcl_lt_p2p=null,of_lcl_lt_p2d=null,allocation=null,origin_factory_country_id=null,dest_mode_of_transport=null','of_cost_1079','currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (1947,'Ocean Freight_Ad hoc_FCL_Ad-hoc','OF_FCL_EXP_2022_ADHOC','FCL','MANDATORY','(carrier_id is null or final_dest_cntry_id is null or dest_currency_id is null)',254,'COST_TYPE_ID_254','CASE WHEN carrier_id is null THEN ''Provide Valid Carrier or Carrier should not empty|'' END||
CASE WHEN final_dest_cntry_id is null THEN ''Provide Valid Final Dest Country or Should not empty|'' END||
CASE WHEN dest_currency_id is null THEN ''Provide Valid Destination Currency or Should not empty|'' END',null,'dest_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (1948,'Ocean Freight_Ad hoc_FCL_Ad-hoc','OF_FCL_EXP_2022_ADHOC','FCL','DUPLICATE_CHECK','carrier,origin_cntry,start_date,end_date,ship_type',254,'COST_TYPE_ID_254',null,null,'dest_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (1949,'Ocean Freight_Ad hoc_FCL_Ad-hoc','OF_FCL_EXP_2022_ADHOC','FCL','COSTTYPE','of_cost_1119>0',254,'COST_TYPE_ID_254',null,null,'dest_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (1950,'Ocean Freight_Ad hoc_FCL_Ad-hoc','OF_FCL_EXP_2022_ADHOC','FCL','0_UNIT_RATE','of_cost_1119=0',254,'COST_TYPE_ID_254','Please provide non zero rate for cost type 254 |',null,'dest_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (1951,'Ocean Freight_Ad hoc_FCL_Ad-hoc','OF_FCL_EXP_2022_ADHOC','FCL','RATES_CHECK','rates.shiptype_id = stg.shiptype_id  AND rates.final_dest_country_id = stg.final_dest_cntry_id',254,'COST_TYPE_ID_254','oncarriage_trans_mode=null,mcc_hub_id=null,port_loading_id=null,final_dest_id=null,discharge_port_id=null,factory_id=null,discharge_country_id=null,origin_country_id=null,of_lt_fast=null,of_lt_slow=null,of_lt_oc_p2d_truck=null,of_lt_oc_p2d_rail=null,of_lcl_lt_p2p=null,of_lcl_lt_p2d=null,allocation=null,origin_factory_country_id=null,dest_mode_of_transport=null','of_cost_1119','dest_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (1952,'Ocean Freight_Ad hoc_FCL_Ad-hoc','OF_FCL_EXP_2022_ADHOC','FCL','MANDATORY','(carrier_id is null or final_dest_cntry_id is null or dest_currency_id is null)',40,'COST_TYPE_ID_40','CASE WHEN carrier_id is null THEN ''Provide Valid Carrier or Carrier should not empty|'' END||
CASE WHEN final_dest_cntry_id is null THEN ''Provide Valid Final Dest Country or Should not empty|'' END||
CASE WHEN dest_currency_id is null THEN ''Provide Valid Destination Currency or Should not empty|'' END',null,'dest_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (1953,'Ocean Freight_Ad hoc_FCL_Ad-hoc','OF_FCL_EXP_2022_ADHOC','FCL','DUPLICATE_CHECK','carrier,origin_cntry,start_date,end_date,ship_type',40,'COST_TYPE_ID_40',null,null,'dest_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (1954,'Ocean Freight_Ad hoc_FCL_Ad-hoc','OF_FCL_EXP_2022_ADHOC','FCL','COSTTYPE','of_cost_1040>0',40,'COST_TYPE_ID_40',null,null,'dest_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (1955,'Ocean Freight_Ad hoc_FCL_Ad-hoc','OF_FCL_EXP_2022_ADHOC','FCL','0_UNIT_RATE','of_cost_1040=0',40,'COST_TYPE_ID_40','Please provide non zero rate for cost type 40 |',null,'dest_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (1956,'Ocean Freight_Ad hoc_FCL_Ad-hoc','OF_FCL_EXP_2022_ADHOC','FCL','RATES_CHECK','rates.shiptype_id = stg.shiptype_id  AND rates.final_dest_country_id = stg.final_dest_cntry_id',40,'COST_TYPE_ID_40','oncarriage_trans_mode=null,mcc_hub_id=null,port_loading_id=null,final_dest_id=null,discharge_port_id=null,factory_id=null,discharge_country_id=null,origin_country_id=null,of_lt_fast=null,of_lt_slow=null,of_lt_oc_p2d_truck=null,of_lt_oc_p2d_rail=null,of_lcl_lt_p2p=null,of_lcl_lt_p2d=null,allocation=null,origin_factory_country_id=null,dest_mode_of_transport=null','of_cost_1040','dest_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (1957,'Ocean Freight_Ad hoc_FCL_Ad-hoc','OF_FCL_EXP_2022_ADHOC','FCL','MANDATORY','(carrier_id is null or final_dest_cntry_id is null or dest_currency_id is null)',122,'COST_TYPE_ID_122','CASE WHEN carrier_id is null THEN ''Provide Valid Carrier or Carrier should not empty|'' END||
CASE WHEN final_dest_cntry_id is null THEN ''Provide Valid Final Dest Country or Should not empty|'' END||
CASE WHEN dest_currency_id is null THEN ''Provide Valid Destination Currency or Should not empty|'' END',null,'dest_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (1958,'Ocean Freight_Ad hoc_FCL_Ad-hoc','OF_FCL_EXP_2022_ADHOC','FCL','DUPLICATE_CHECK','carrier,origin_cntry,start_date,end_date,ship_type',122,'COST_TYPE_ID_122',null,null,'dest_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (1959,'Ocean Freight_Ad hoc_FCL_Ad-hoc','OF_FCL_EXP_2022_ADHOC','FCL','COSTTYPE','of_cost_1057>0',122,'COST_TYPE_ID_122',null,null,'dest_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (1960,'Ocean Freight_Ad hoc_FCL_Ad-hoc','OF_FCL_EXP_2022_ADHOC','FCL','0_UNIT_RATE','of_cost_1057=0',122,'COST_TYPE_ID_122','Please provide non zero rate for cost type 122 |',null,'dest_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (1961,'Ocean Freight_Ad hoc_FCL_Ad-hoc','OF_FCL_EXP_2022_ADHOC','FCL','RATES_CHECK','rates.shiptype_id = stg.shiptype_id  AND rates.final_dest_country_id = stg.final_dest_cntry_id',122,'COST_TYPE_ID_122','oncarriage_trans_mode=null,mcc_hub_id=null,port_loading_id=null,final_dest_id=null,discharge_port_id=null,factory_id=null,discharge_country_id=null,origin_country_id=null,of_lt_fast=null,of_lt_slow=null,of_lt_oc_p2d_truck=null,of_lt_oc_p2d_rail=null,of_lcl_lt_p2p=null,of_lcl_lt_p2d=null,allocation=null,origin_factory_country_id=null,dest_mode_of_transport=null','of_cost_1057','dest_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (1962,'Ocean Freight_Ad hoc_FCL_Ad-hoc','OF_FCL_EXP_2022_ADHOC','FCL','MANDATORY','(carrier_id is null or final_dest_cntry_id is null or dest_currency_id is null)',16,'COST_TYPE_ID_16','CASE WHEN carrier_id is null THEN ''Provide Valid Carrier or Carrier should not empty|'' END||
CASE WHEN final_dest_cntry_id is null THEN ''Provide Valid Final Dest Country or Should not empty|'' END||
CASE WHEN dest_currency_id is null THEN ''Provide Valid Destination Currency or Should not empty|'' END',null,'dest_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (1963,'Ocean Freight_Ad hoc_FCL_Ad-hoc','OF_FCL_EXP_2022_ADHOC','FCL','DUPLICATE_CHECK','carrier,origin_cntry,start_date,end_date,ship_type',16,'COST_TYPE_ID_16',null,null,'dest_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (1964,'Ocean Freight_Ad hoc_FCL_Ad-hoc','OF_FCL_EXP_2022_ADHOC','FCL','COSTTYPE','of_cost_1014>0',16,'COST_TYPE_ID_16',null,null,'dest_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (1965,'Ocean Freight_Ad hoc_FCL_Ad-hoc','OF_FCL_EXP_2022_ADHOC','FCL','0_UNIT_RATE','of_cost_1014=0',16,'COST_TYPE_ID_16','Please provide non zero rate for cost type 16 |',null,'dest_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (1966,'Ocean Freight_Ad hoc_FCL_Ad-hoc','OF_FCL_EXP_2022_ADHOC','FCL','RATES_CHECK','rates.shiptype_id = stg.shiptype_id  AND rates.final_dest_country_id = stg.final_dest_cntry_id',16,'COST_TYPE_ID_16','oncarriage_trans_mode=null,mcc_hub_id=null,port_loading_id=null,final_dest_id=null,discharge_port_id=null,factory_id=null,discharge_country_id=null,origin_country_id=null,of_lt_fast=null,of_lt_slow=null,of_lt_oc_p2d_truck=null,of_lt_oc_p2d_rail=null,of_lcl_lt_p2p=null,of_lcl_lt_p2d=null,allocation=null,origin_factory_country_id=null,dest_mode_of_transport=null','of_cost_1014','dest_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (1967,'Ocean Freight_Ad hoc_FCL_Ad-hoc','OF_FCL_EXP_2022_ADHOC','FCL','MANDATORY','(carrier_id is null or final_dest_cntry_id is null or dest_currency_id is null)',276,'COST_TYPE_ID_276','CASE WHEN carrier_id is null THEN ''Provide Valid Carrier or Carrier should not empty|'' END||
CASE WHEN final_dest_cntry_id is null THEN ''Provide Valid Final Dest Country or Should not empty|'' END||
CASE WHEN dest_currency_id is null THEN ''Provide Valid Destination Currency or Should not empty|'' END',null,'dest_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (1968,'Ocean Freight_Ad hoc_FCL_Ad-hoc','OF_FCL_EXP_2022_ADHOC','FCL','DUPLICATE_CHECK','carrier,origin_cntry,start_date,end_date,ship_type',276,'COST_TYPE_ID_276',null,null,'dest_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (1969,'Ocean Freight_Ad hoc_FCL_Ad-hoc','OF_FCL_EXP_2022_ADHOC','FCL','COSTTYPE','of_cost_1133>0',276,'COST_TYPE_ID_276',null,null,'dest_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (1970,'Ocean Freight_Ad hoc_FCL_Ad-hoc','OF_FCL_EXP_2022_ADHOC','FCL','0_UNIT_RATE','of_cost_1133=0',276,'COST_TYPE_ID_276','Please provide non zero rate for cost type 276 | ',null,'dest_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (1971,'Ocean Freight_Ad hoc_FCL_Ad-hoc','OF_FCL_EXP_2022_ADHOC','FCL','RATES_CHECK','rates.shiptype_id = stg.shiptype_id  AND rates.final_dest_country_id = stg.final_dest_cntry_id',276,'COST_TYPE_ID_276','oncarriage_trans_mode=null,mcc_hub_id=null,port_loading_id=null,final_dest_id=null,discharge_port_id=null,factory_id=null,discharge_country_id=null,origin_country_id=null,of_lt_fast=null,of_lt_slow=null,of_lt_oc_p2d_truck=null,of_lt_oc_p2d_rail=null,of_lcl_lt_p2p=null,of_lcl_lt_p2d=null,allocation=null,origin_factory_country_id=null,dest_mode_of_transport=null','of_cost_1133','dest_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (1972,'Ocean Freight_Ad hoc_FCL_Ad-hoc','OF_FCL_EXP_2022_ADHOC','FCL','MANDATORY','(carrier_id is null or final_dest_cntry_id is null or dest_currency_id is null)',41,'COST_TYPE_ID_41','CASE WHEN carrier_id is null THEN ''Provide Valid Carrier or Carrier should not empty|'' END||
CASE WHEN final_dest_cntry_id is null THEN ''Provide Valid Final Dest Country or Should not empty|'' END||
CASE WHEN dest_currency_id is null THEN ''Provide Valid Destination Currency or Should not empty|'' END',null,'dest_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (1973,'Ocean Freight_Ad hoc_FCL_Ad-hoc','OF_FCL_EXP_2022_ADHOC','FCL','DUPLICATE_CHECK','carrier,origin_cntry,start_date,end_date,ship_type',41,'COST_TYPE_ID_41',null,null,'dest_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (1974,'Ocean Freight_Ad hoc_FCL_Ad-hoc','OF_FCL_EXP_2022_ADHOC','FCL','COSTTYPE','of_cost_1041>0',41,'COST_TYPE_ID_41',null,null,'dest_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (1975,'Ocean Freight_Ad hoc_FCL_Ad-hoc','OF_FCL_EXP_2022_ADHOC','FCL','0_UNIT_RATE','of_cost_1041=0',41,'COST_TYPE_ID_41','Please provide non zero rate for cost type 41 | ',null,'dest_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (1976,'Ocean Freight_Ad hoc_FCL_Ad-hoc','OF_FCL_EXP_2022_ADHOC','FCL','RATES_CHECK','rates.shiptype_id = stg.shiptype_id  AND rates.final_dest_country_id = stg.final_dest_cntry_id',41,'COST_TYPE_ID_41','oncarriage_trans_mode=null,mcc_hub_id=null,port_loading_id=null,final_dest_id=null,discharge_port_id=null,factory_id=null,discharge_country_id=null,origin_country_id=null,of_lt_fast=null,of_lt_slow=null,of_lt_oc_p2d_truck=null,of_lt_oc_p2d_rail=null,of_lcl_lt_p2p=null,of_lcl_lt_p2d=null,allocation=null,origin_factory_country_id=null,dest_mode_of_transport=null','of_cost_1041','dest_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (1978,'Ocean Freight_Ad hoc_FCL_Ad-hoc','OF_FCL_EXP_2022_ADHOC','FCL','MANDATORY','(carrier_id is null or origin_cntry_id is null or origin_currency_id is null)',249,'COST_TYPE_ID_249','CASE WHEN carrier_id is null THEN ''Provide Valid Carrier or Carrier should not empty|'' END||
CASE WHEN origin_cntry_id is null THEN ''Provide Valid Origin Country or Should not empty|'' END||
CASE WHEN origin_currency_id is null THEN ''Provide Valid Origin Currency or Should not empty|'' END',null,'origin_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (1979,'Ocean Freight_Ad hoc_FCL_Ad-hoc','OF_FCL_EXP_2022_ADHOC','FCL','DUPLICATE_CHECK','carrier,origin_cntry,start_date,end_date,ship_type',249,'COST_TYPE_ID_249',null,null,'origin_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (1980,'Ocean Freight_Ad hoc_FCL_Ad-hoc','OF_FCL_EXP_2022_ADHOC','FCL','COSTTYPE','of_orig_cost_1118>0',249,'COST_TYPE_ID_249',null,null,'origin_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (1981,'Ocean Freight_Ad hoc_FCL_Ad-hoc','OF_FCL_EXP_2022_ADHOC','FCL','0_UNIT_RATE','of_orig_cost_1118=0',249,'COST_TYPE_ID_249','Please provide non zero rate for cost type 249 |',null,'origin_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (1982,'Ocean Freight_Ad hoc_FCL_Ad-hoc','OF_FCL_EXP_2022_ADHOC','FCL','RATES_CHECK','rates.shiptype_id = stg.shiptype_id  AND rates.origin_country_id = stg.origin_cntry_id ',249,'COST_TYPE_ID_249','oncarriage_trans_mode=null,mcc_hub_id=null,port_loading_id=null,final_dest_id=null,discharge_port_id=null,factory_id=null,discharge_country_id=null,FINAL_DEST_COUNTRY_ID =NULL,of_lt_fast=null,of_lt_slow=null,of_lt_oc_p2d_truck=null,of_lt_oc_p2d_rail=null,of_lcl_lt_p2p=null,of_lcl_lt_p2d=null,allocation=null,origin_factory_country_id=null,dest_mode_of_transport=null','of_orig_cost_1118','origin_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (1983,'adidas Global LCL MCC RFQ 2022-2023','OF_LCL_MCC_EXP_2022','LCL','COSTTYPE','of_costmin_1025 IS NOT NULL AND of_cost_1025>0',20,'COST_TYPE_ID_20',null,null,'dest_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (1984,'adidas Global LCL MCC RFQ 2022-2023','OF_LCL_MCC_EXP_2022','MCC','RATES_CHECK','rates.shiptype_id IN (SELECT shiptype_id FROM t_shiptype WHERE shiptype_code IN (''MCC'')) and  rates.port_loading_id = stg.origin_port_id and rates.discharge_port_id = stg.dest_port_id',13,'COST_TYPE_ID_13','oncarriage_trans_mode=null,mcc_hub_id=null,factory_id=null,of_lt_fast=null,of_lt_slow=null,of_lt_oc_p2d_truck=null,of_lt_oc_p2d_rail=null,dest_mode_of_transport=NULL','of_cost_1013','currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (1985,'adidas Global LCL MCC RFQ 2022-2023','OF_LCL_MCC_EXP_2022','LCL','RATES_CHECK','rates.shiptype_id = 7 and  rates.port_loading_id = stg.origin_port_id and rates.discharge_port_id = stg.dest_port_id and  rates.final_dest_id = stg.final_dest_port_id',20,'COST_TYPE_ID_20','oncarriage_trans_mode=null,mcc_hub_id=null,factory_id=null,of_lt_fast=null,of_lt_slow=null,of_lt_oc_p2d_truck=null,of_lt_oc_p2d_rail=null,dest_mode_of_transport=NULL','of_cost_1025','dest_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (1986,'adidas Global LCL MCC RFQ 2022-2023','OF_LCL_MCC_EXP_2022','LCL','MANDATORY','(carrier_id is null or origin_port_id is null or dest_port_id is null or final_dest_port_id is null or dest_currency_id is null or service_level_id is null)',18,'COST_TYPE_ID_18','CASE WHEN carrier_id is null THEN ''Provide Valid Carrier or Carrier should not empty|'' END||
CASE WHEN origin_port_id is null THEN ''Provide Valid Origin Port or Should not empty|'' END||
CASE WHEN dest_port_id is null THEN ''Provide Valid Destination Port or Should not empty|'' END||
CASE WHEN final_dest_port_id is null THEN ''Provide Valid Final Destination Port or Should not empty|'' END||
CASE WHEN dest_currency_id is null THEN ''Provide Valid Destination Currency or Should not empty|'' END||
CASE WHEN service_level_id is null THEN ''Provide Valid Service Level or Should not empty|'' END',null,'dest_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (1987,'adidas Global LCL MCC RFQ 2022-2023','OF_LCL_MCC_EXP_2022',null,'NON_EXISTS','COST_TYPE_ID_31 IS NULL AND COST_TYPE_ID_103 IS NULL AND COST_TYPE_ID_53 IS NULL AND COST_TYPE_ID_13 IS NULL AND COST_TYPE_ID_15 IS NULL AND COST_TYPE_ID_20 IS NULL AND COST_TYPE_ID_18 IS NULL AND COST_TYPE_ID_249 IS NULL AND COST_TYPE_ID_16 IS NULL AND COST_TYPE_ID_243 IS NULL AND COST_TYPE_ID_254 IS NULL AND COST_TYPE_ID_40 IS NULL AND COST_TYPE_ID_282 IS NULL AND COST_TYPE_ID_6 IS NULL ',null,null,null,null,null);
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (1988,'adidas Global LCL MCC RFQ 2022-2023','OF_LCL_MCC_EXP_2022','LCL','DUPLICATE_CHECK','carrier,origin_port_adi,dest_port_adi,final_dest_port_adi,start_date,end_date,ship_type',18,'COST_TYPE_ID_18',null,null,'dest_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (1989,'adidas Global LCL MCC RFQ 2022-2023','OF_LCL_MCC_EXP_2022','LCL','COSTTYPE','( OF_COST_1023>0 OR OF_FREEDAYS_1023>0)',18,'COST_TYPE_ID_18',null,null,'dest_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (1990,'adidas Global LCL MCC RFQ 2022-2023','OF_LCL_MCC_EXP_2022','LCL','0_UNIT_RATE','( OF_COST_1023=0 AND OF_FREEDAYS_1023 =0 )',18,'COST_TYPE_ID_18','Please provide non zero rate for cost type 18 | ',null,'dest_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (1991,'adidas Global LCL MCC RFQ 2022-2023','OF_LCL_MCC_EXP_2022','LCL','MANDATORY','(carrier_id is null or origin_port_id is null or dest_port_id is null or final_dest_port_id is null or currency_id is null or service_level_id is null)',13,'COST_TYPE_ID_13','CASE WHEN carrier_id is null THEN ''Provide Valid Carrier or Carrier should not empty|'' END||
CASE WHEN origin_port_id is null THEN ''Provide Valid Origin Port or Should not empty|'' END||
CASE WHEN dest_port_id is null THEN ''Provide Valid Destination Port or Should not empty|'' END||
CASE WHEN final_dest_port_id is null THEN ''Provide Valid Final Destination Port or Should not empty|'' END||
CASE WHEN currency_id is null THEN ''Provide Valid Currency or Should not empty|'' END||
CASE WHEN service_level_id is null THEN ''Provide Valid Service Level or Should not empty|'' END',null,'currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (1992,'adidas Global LCL MCC RFQ 2022-2023','OF_LCL_MCC_EXP_2022','LCL','DUPLICATE_CHECK','carrier,origin_port_adi,dest_port_adi,final_dest_port_adi,start_date,end_date,ship_type',13,'COST_TYPE_ID_13',null,null,'currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (1993,'adidas Global LCL MCC RFQ 2022-2023','OF_LCL_MCC_EXP_2022','LCL','COSTTYPE','of_cost_1013>0 AND of_costmin_1013>0',13,'COST_TYPE_ID_13',null,null,'currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (1994,'adidas Global LCL MCC RFQ 2022-2023','OF_LCL_MCC_EXP_2022','LCL','0_UNIT_RATE','of_cost_1013=0 AND of_costmin_1013=0',13,'COST_TYPE_ID_13','Please provide non zero rate for cost type 13 |',null,'currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (1995,'adidas Global LCL MCC RFQ 2022-2023','OF_LCL_MCC_EXP_2022','LCL','RATES_CHECK','rates.shiptype_id = 7 and  rates.port_loading_id = stg.origin_port_id and rates.discharge_port_id = stg.dest_port_id and  rates.final_dest_id = stg.final_dest_port_id',13,'COST_TYPE_ID_13','oncarriage_trans_mode=null,mcc_hub_id=null,factory_id=null,of_lt_fast=null,of_lt_slow=null,of_lt_oc_p2d_truck=null,of_lt_oc_p2d_rail=null,dest_mode_of_transport=NULL','of_cost_1013','currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (1996,'adidas Global LCL MCC RFQ 2022-2023','OF_LCL_MCC_EXP_2022','LCL','MANDATORY','(carrier_id is null or origin_port_id is null or dest_port_id is null or final_dest_port_id is null or dest_currency_id is null or service_level_id is null)',15,'COST_TYPE_ID_15','CASE WHEN carrier_id is null THEN ''Provide Valid Carrier or Carrier should not empty|'' END||
CASE WHEN origin_port_id is null THEN ''Provide Valid Origin Port or Should not empty|'' END||
CASE WHEN dest_port_id is null THEN ''Provide Valid Destination Port or Should not empty|'' END||
CASE WHEN final_dest_port_id is null THEN ''Provide Valid Final Destination Port or Should not empty|'' END||
CASE WHEN dest_currency_id is null THEN ''Provide Valid Destination Currency or Should not empty|'' END||
CASE WHEN service_level_id is null THEN ''Provide Valid Service Level or Should not empty|'' END',null,'dest_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (1997,'adidas Global LCL MCC RFQ 2022-2023','OF_LCL_MCC_EXP_2022','LCL','DUPLICATE_CHECK','carrier,origin_port_adi,dest_port_adi,final_dest_port_adi,start_date,end_date,ship_type',15,'COST_TYPE_ID_15',null,null,'dest_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (1998,'adidas Global LCL MCC RFQ 2022-2023','OF_LCL_MCC_EXP_2022','LCL','COSTTYPE','of_cost_1001>0',15,'COST_TYPE_ID_15',null,null,'dest_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (1999,'adidas Global LCL MCC RFQ 2022-2023','OF_LCL_MCC_EXP_2022','LCL','0_UNIT_RATE','of_cost_1001=0',15,'COST_TYPE_ID_15','Please provide non zero rate for cost type 15 |',null,'dest_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2000,'adidas Global LCL MCC RFQ 2022-2023','OF_LCL_MCC_EXP_2022','LCL','RATES_CHECK','rates.shiptype_id = 7 and  rates.port_loading_id = stg.origin_port_id and rates.discharge_port_id = stg.dest_port_id and  rates.final_dest_id = stg.final_dest_port_id',15,'COST_TYPE_ID_15','oncarriage_trans_mode=null,mcc_hub_id=null,factory_id=null,of_lt_fast=null,of_lt_slow=null,of_lt_oc_p2d_truck=null,of_lt_oc_p2d_rail=null,dest_mode_of_transport=NULL','of_cost_1001','dest_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2001,'adidas Global LCL MCC RFQ 2022-2023','OF_LCL_MCC_EXP_2022','LCL','MANDATORY','(carrier_id is null or origin_port_id is null or dest_port_id is null or final_dest_port_id is null or dest_currency_id is null or service_level_id is null)',20,'COST_TYPE_ID_20','CASE WHEN carrier_id is null THEN ''Provide Valid Carrier or Carrier should not empty|'' END||
CASE WHEN origin_port_id is null THEN ''Provide Valid Origin Port or Should not empty|'' END||
CASE WHEN dest_port_id is null THEN ''Provide Valid Destination Port or Should not empty|'' END||
CASE WHEN final_dest_port_id is null THEN ''Provide Valid Final Destination Port or Should not empty|'' END||
CASE WHEN dest_currency_id is null THEN ''Provide Valid Destination Currency or Should not empty|'' END||
CASE WHEN service_level_id is null THEN ''Provide Valid Service Level or Should not empty|'' END',null,'dest_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2002,'adidas Global LCL MCC RFQ 2022-2023','OF_LCL_MCC_EXP_2022','LCL','DUPLICATE_CHECK','carrier,origin_port_adi,dest_port_adi,final_dest_port_adi,start_date,end_date,ship_type',20,'COST_TYPE_ID_20',null,null,'dest_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2003,'adidas Global LCL MCC RFQ 2022-2023','OF_LCL_MCC_EXP_2022','LCL','MANDATORY','(carrier_id is null or origin_port_id is null or dest_port_id is null or final_dest_port_id is null or origin_currency_id is null or service_level_id is null)',31,'COST_TYPE_ID_31','CASE WHEN carrier_id is null THEN ''Provide Valid Carrier or Carrier should not empty|'' END||
CASE WHEN origin_port_id is null THEN ''Provide Valid Origin Port or Should not empty|'' END||
CASE WHEN dest_port_id is null THEN ''Provide Valid Destination Port or Should not empty|'' END||
CASE WHEN final_dest_port_id is null THEN ''Provide Valid Final Destination Port or Should not empty|'' END||
CASE WHEN origin_currency_id is null THEN ''Provide Valid Origin Currency or Should not empty|'' END||
CASE WHEN service_level_id is null THEN ''Provide Valid Service Level or Should not empty|'' END',null,'origin_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2004,'adidas Global LCL MCC RFQ 2022-2023','OF_LCL_MCC_EXP_2022','LCL','DUPLICATE_CHECK','carrier,origin_port_adi,dest_port_adi,final_dest_port_adi,start_date,end_date,ship_type',31,'COST_TYPE_ID_31',null,null,'origin_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2005,'adidas Global LCL MCC RFQ 2022-2023','OF_LCL_MCC_EXP_2022','LCL','COSTTYPE','of_orig_cost_1031>0',31,'COST_TYPE_ID_31',null,null,'origin_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2006,'adidas Global LCL MCC RFQ 2022-2023','OF_LCL_MCC_EXP_2022','LCL','0_UNIT_RATE','of_orig_cost_1031=0',31,'COST_TYPE_ID_31','Please provide non zero rate for cost type 31 |',null,'origin_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2007,'adidas Global LCL MCC RFQ 2022-2023','OF_LCL_MCC_EXP_2022','LCL','RATES_CHECK','rates.shiptype_id = 7 and  rates.port_loading_id = stg.origin_port_id and rates.discharge_port_id = stg.dest_port_id and  rates.final_dest_id = stg.final_dest_port_id',31,'COST_TYPE_ID_31','oncarriage_trans_mode=null,mcc_hub_id=null,factory_id=null,of_lt_fast=null,of_lt_slow=null,of_lt_oc_p2d_truck=null,of_lt_oc_p2d_rail=null,dest_mode_of_transport=NULL','of_orig_cost_1031','origin_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2008,'adidas Global LCL MCC RFQ 2022-2023','OF_LCL_MCC_EXP_2022','LCL','MANDATORY','(carrier_id is null or origin_port_id is null or dest_port_id is null or final_dest_port_id is null or origin_currency_id is null or service_level_id is null)',2,'COST_TYPE_ID_2','CASE WHEN carrier_id is null THEN ''Provide Valid Carrier or Carrier should not empty|'' END||
CASE WHEN origin_port_id is null THEN ''Provide Valid Origin Port or Should not empty|'' END||
CASE WHEN dest_port_id is null THEN ''Provide Valid Destination Port or Should not empty|'' END||
CASE WHEN final_dest_port_id is null THEN ''Provide Valid Final Destination Port or Should not empty|'' END||
CASE WHEN origin_currency_id is null THEN ''Provide Valid Origin Currency or Should not empty|'' END||
CASE WHEN service_level_id is null THEN ''Provide Valid Service Level or Should not empty|'' END',null,'origin_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2009,'adidas Global LCL MCC RFQ 2022-2023','OF_LCL_MCC_EXP_2022','LCL','DUPLICATE_CHECK','carrier,origin_port_adi,dest_port_adi,final_dest_port_adi,start_date,end_date,ship_type',2,'COST_TYPE_ID_2',null,null,'origin_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2010,'adidas Global LCL MCC RFQ 2022-2023','OF_LCL_MCC_EXP_2022','LCL','COSTTYPE','of_orig_cost_1009>0',2,'COST_TYPE_ID_2',null,null,'origin_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2011,'adidas Global LCL MCC RFQ 2022-2023','OF_LCL_MCC_EXP_2022','LCL','0_UNIT_RATE','of_orig_cost_1009=0',2,'COST_TYPE_ID_2','Please provide non zero rate for cost type 2 |',null,'origin_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2012,'adidas Global LCL MCC RFQ 2022-2023','OF_LCL_MCC_EXP_2022','LCL','RATES_CHECK','rates.shiptype_id = 7 and  rates.port_loading_id = stg.origin_port_id and rates.discharge_port_id = stg.dest_port_id and  rates.final_dest_id = stg.final_dest_port_id',18,'COST_TYPE_ID_18','oncarriage_trans_mode=null,mcc_hub_id=null,factory_id=null,of_lt_fast=null,of_lt_slow=null,of_lt_oc_p2d_truck=null,of_lt_oc_p2d_rail=null,dest_mode_of_transport=NULL','of_cost_1023','dest_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2013,'adidas Global LCL MCC RFQ 2022-2023','OF_LCL_MCC_EXP_2022','LCL','RATES_CHECK','rates.shiptype_id = 7 and  rates.port_loading_id = stg.origin_port_id and rates.discharge_port_id = stg.dest_port_id and  rates.final_dest_id = stg.final_dest_port_id',2,'COST_TYPE_ID_2','oncarriage_trans_mode=null,mcc_hub_id=null,factory_id=null,of_lt_fast=null,of_lt_slow=null,of_lt_oc_p2d_truck=null,of_lt_oc_p2d_rail=null,dest_mode_of_transport=NULL','of_orig_cost_1009','origin_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2014,'adidas Global LCL MCC RFQ 2022-2023','OF_LCL_MCC_EXP_2022','LCL','MANDATORY','(carrier_id is null or origin_port_id is null or dest_port_id is null or final_dest_port_id is null or currency_id is null or service_level_id is null)',53,'COST_TYPE_ID_53','CASE WHEN carrier_id is null THEN ''Provide Valid Carrier or Carrier should not empty|'' END||
CASE WHEN origin_port_id is null THEN ''Provide Valid Origin Port or Should not empty|'' END||
CASE WHEN dest_port_id is null THEN ''Provide Valid Destination Port or Should not empty|'' END||
CASE WHEN final_dest_port_id is null THEN ''Provide Valid Final Destination Port or Should not empty|'' END||
CASE WHEN currency_id is null THEN ''Provide Valid Currency or Should not empty|'' END||
CASE WHEN service_level_id is null THEN ''Provide Valid Service Level or Should not empty|'' END',null,'currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2015,'adidas Global LCL MCC RFQ 2022-2023','OF_LCL_MCC_EXP_2022','LCL','DUPLICATE_CHECK','carrier,origin_port_adi,dest_port_adi,final_dest_port_adi,start_date,end_date,ship_type',53,'COST_TYPE_ID_53',null,null,'currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2016,'adidas Global LCL MCC RFQ 2022-2023','OF_LCL_MCC_EXP_2022','LCL','COSTTYPE','of_cost_1052>0',53,'COST_TYPE_ID_53',null,null,'currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2017,'adidas Global LCL MCC RFQ 2022-2023','OF_LCL_MCC_EXP_2022','LCL','0_UNIT_RATE','of_cost_1052=0',53,'COST_TYPE_ID_53','Please provide non zero rate for cost type 53 |',null,'currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2018,'adidas Global LCL MCC RFQ 2022-2023','OF_LCL_MCC_EXP_2022','LCL','RATES_CHECK','rates.shiptype_id = 7 and  rates.port_loading_id = stg.origin_port_id and rates.discharge_port_id = stg.dest_port_id and  rates.final_dest_id = stg.final_dest_port_id',53,'COST_TYPE_ID_53','oncarriage_trans_mode=null,mcc_hub_id=null,factory_id=null,of_lt_fast=null,of_lt_slow=null,of_lt_oc_p2d_truck=null,of_lt_oc_p2d_rail=null,dest_mode_of_transport=NULL','of_cost_1052','currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2019,'adidas Global LCL MCC RFQ 2022-2023','OF_LCL_MCC_EXP_2022','MCC','MANDATORY','(carrier_id is null or origin_port_id is null or dest_port_id is null or final_dest_port_id is null or origin_currency_id is null or service_level_id is null)',31,'COST_TYPE_ID_31','CASE WHEN carrier_id is null THEN ''Provide Valid Carrier or Carrier should not empty|'' END||
CASE WHEN origin_port_id is null THEN ''Provide Valid Origin Port or Should not empty|'' END||
CASE WHEN dest_port_id is null THEN ''Provide Valid Destination Port or Should not empty|'' END||
CASE WHEN final_dest_port_id is null THEN ''Provide Valid Final Destination Port or Should not empty|'' END||
CASE WHEN origin_currency_id is null THEN ''Provide Valid Origin Currency or Should not empty|'' END||
CASE WHEN service_level_id is null THEN ''Provide Valid Service Level or Should not empty|'' END',null,'origin_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2020,'adidas Global LCL MCC RFQ 2022-2023','OF_LCL_MCC_EXP_2022','MCC','DUPLICATE_CHECK','carrier,origin_port_adi,dest_port_adi,final_dest_port_adi,start_date,end_date,ship_type',31,'COST_TYPE_ID_31',null,null,'origin_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2021,'adidas Global LCL MCC RFQ 2022-2023','OF_LCL_MCC_EXP_2022','MCC','COSTTYPE','of_orig_cost_1031>0',31,'COST_TYPE_ID_31',null,null,'origin_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2022,'adidas Global LCL MCC RFQ 2022-2023','OF_LCL_MCC_EXP_2022','MCC','0_UNIT_RATE','of_orig_cost_1031=0',31,'COST_TYPE_ID_31','Please provide non zero rate for cost type 31 |',null,'origin_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2023,'adidas Global LCL MCC RFQ 2022-2023','OF_LCL_MCC_EXP_2022','MCC','RATES_CHECK',' rates.shiptype_id IN (SELECT shiptype_id FROM t_shiptype WHERE shiptype_code IN (''MCC'')) and  rates.port_loading_id = stg.origin_port_id and rates.discharge_port_id = stg.dest_port_id and  rates.final_dest_id = stg.final_dest_port_id',31,'COST_TYPE_ID_31','oncarriage_trans_mode=null,mcc_hub_id=null,factory_id=null,of_lt_fast=null,of_lt_slow=null,of_lt_oc_p2d_truck=null,of_lt_oc_p2d_rail=null,dest_mode_of_transport=NULL','of_orig_cost_1031','origin_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2024,'adidas Global LCL MCC RFQ 2022-2023','OF_LCL_MCC_EXP_2022','MCC','MANDATORY','(carrier_id is null or origin_port_id is null or dest_port_id is null or currency_id is null or service_level_id is null)',13,'COST_TYPE_ID_13','CASE WHEN carrier_id is null THEN ''Provide Valid Carrier or Carrier should not empty|'' END||
CASE WHEN origin_port_id is null THEN ''Provide Valid Origin Port or Should not empty|'' END||
CASE WHEN dest_port_id is null THEN ''Provide Valid Destination Port or Should not empty|'' END||
CASE WHEN currency_id is null THEN ''Provide Valid Currency or Should not empty|'' END||
CASE WHEN service_level_id is null THEN ''Provide Valid Service Level or Should not empty|'' END',null,'currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2025,'adidas Global LCL MCC RFQ 2022-2023','OF_LCL_MCC_EXP_2022','MCC','DUPLICATE_CHECK','carrier,origin_port_adi,dest_port_adi,start_date,end_date,ship_type',13,'COST_TYPE_ID_13',null,null,'currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2026,'adidas Global LCL MCC RFQ 2022-2023','OF_LCL_MCC_EXP_2022','MCC','COSTTYPE','of_cost_1013>0 AND of_costmin_1013>0',13,'COST_TYPE_ID_13',null,null,'currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2027,'adidas Global LCL MCC RFQ 2022-2023','OF_LCL_MCC_EXP_2022','MCC','0_UNIT_RATE','of_cost_1013=0 AND of_costmin_1013=0',13,'COST_TYPE_ID_13','Please provide non zero rate for cost type 13 |',null,'currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2028,'adidas Global LCL MCC RFQ 2022-2023','OF_LCL_MCC_EXP_2022','LCL','0_UNIT_RATE','of_costmin_1025 IS NOT NULL AND of_cost_1025=0',20,'COST_TYPE_ID_20','Please provide non zero rate for cost type 20 | ',null,'dest_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2029,'adidas Global LCL MCC RFQ 2022-2023','OF_LCL_MCC_EXP_2022','LCL','DUPLICATE_CHECK','carrier,origin_cntry,start_date,end_date,ship_type',243,'COST_TYPE_ID_243',null,null,'dest_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2030,'adidas Global LCL MCC RFQ 2022-2023','OF_LCL_MCC_EXP_2022','LCL','0_UNIT_RATE','of_cost_1005=0',6,'COST_TYPE_ID_6','Please provide non zero rate for cost type 6 |',null,'origin_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2031,'adidas Global LCL MCC RFQ 2022-2023','OF_LCL_MCC_EXP_2022','LCL','RATES_CHECK','rates.shiptype_id = stg.shiptype_id  AND rates.origin_country_id = stg.origin_cntry_id ',6,'COST_TYPE_ID_6','oncarriage_trans_mode=null,mcc_hub_id=null,port_loading_id=null,final_dest_id=null,factory_id=null,of_lt_fast=null,of_lt_slow=null,of_lt_oc_p2d_truck=null,of_lt_oc_p2d_rail=null,of_lcl_lt_p2p=null,of_lcl_lt_p2d=null,dest_mode_of_transport=NULL','of_cost_1005','origin_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2032,'adidas Global LCL MCC RFQ 2022-2023','OF_LCL_MCC_EXP_2022','LCL','MANDATORY','(carrier_id is null or origin_cntry_id is null or origin_currency_id is null)',282,'COST_TYPE_ID_282','CASE WHEN carrier_id is null THEN ''Provide Valid Carrier or Carrier should not empty|'' END||
CASE WHEN origin_cntry_id is null THEN ''Provide Valid Origin Country or Should not empty|'' END||
CASE WHEN origin_currency_id is null THEN ''Provide Valid Origin Currency or Should not empty|'' END',null,'origin_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2033,'adidas Global LCL MCC RFQ 2022-2023','OF_LCL_MCC_EXP_2022','LCL','DUPLICATE_CHECK','carrier,origin_cntry,start_date,end_date,ship_type',282,'COST_TYPE_ID_282',null,null,'origin_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2034,'adidas Global LCL MCC RFQ 2022-2023','OF_LCL_MCC_EXP_2022','LCL','COSTTYPE','of_cost_1120>0',282,'COST_TYPE_ID_282',null,null,'origin_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2035,'adidas Global LCL MCC RFQ 2022-2023','OF_LCL_MCC_EXP_2022','LCL','0_UNIT_RATE','of_cost_1120=0',282,'COST_TYPE_ID_282','Please provide non zero rate for cost type 282 |',null,'origin_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2036,'adidas Global LCL MCC RFQ 2022-2023','OF_LCL_MCC_EXP_2022','LCL','RATES_CHECK','rates.shiptype_id = stg.shiptype_id  AND rates.origin_country_id = stg.origin_cntry_id ',282,'COST_TYPE_ID_282','oncarriage_trans_mode=null,mcc_hub_id=null,port_loading_id=null,final_dest_id=null,factory_id=null,of_lt_fast=null,of_lt_slow=null,of_lt_oc_p2d_truck=null,of_lt_oc_p2d_rail=null,of_lcl_lt_p2p=null,of_lcl_lt_p2d=null,dest_mode_of_transport=NULL','of_cost_1120','origin_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2037,'adidas Global LCL MCC RFQ 2022-2023','OF_LCL_MCC_EXP_2022','LCL','MANDATORY','(carrier_id is null or origin_cntry_id is null or dest_currency_id is null)',254,'COST_TYPE_ID_254','CASE WHEN carrier_id is null THEN ''Provide Valid Carrier or Carrier should not empty|'' END||
CASE WHEN origin_cntry_id is null THEN ''Provide Valid Origin Country or Should not empty|'' END||
CASE WHEN dest_currency_id is null THEN ''Provide Valid Destination Currency or Should not empty|'' END',null,'dest_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2039,'adidas Global LCL MCC RFQ 2022-2023','OF_LCL_MCC_EXP_2022','LCL','MANDATORY','(carrier_id is null or origin_cntry_id is null or dest_currency_id is null)',40,'COST_TYPE_ID_40','CASE WHEN carrier_id is null THEN ''Provide Valid Carrier or Carrier should not empty|'' END||
CASE WHEN origin_cntry_id is null THEN ''Provide Valid Origin Country or Should not empty|'' END||
CASE WHEN dest_currency_id is null THEN ''Provide Valid Destination Currency or Should not empty|'' END',null,'dest_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2040,'adidas Global LCL MCC RFQ 2022-2023','OF_LCL_MCC_EXP_2022','LCL','DUPLICATE_CHECK','carrier,origin_cntry,start_date,end_date,ship_type',40,'COST_TYPE_ID_40',null,null,'dest_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2041,'adidas Global LCL MCC RFQ 2022-2023','OF_LCL_MCC_EXP_2022','LCL','COSTTYPE','of_cost_1040>0',40,'COST_TYPE_ID_40',null,null,'dest_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2042,'adidas Global LCL MCC RFQ 2022-2023','OF_LCL_MCC_EXP_2022','LCL','0_UNIT_RATE','of_cost_1040=0',40,'COST_TYPE_ID_40','Please provide non zero rate for cost type 40 |',null,'dest_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2043,'adidas Global LCL MCC RFQ 2022-2023','OF_LCL_MCC_EXP_2022','LCL','RATES_CHECK','rates.shiptype_id = stg.shiptype_id  AND rates.origin_country_id = stg.origin_cntry_id',40,'COST_TYPE_ID_40','oncarriage_trans_mode=null,mcc_hub_id=null,port_loading_id=null,final_dest_id=null,factory_id=null,of_lt_fast=null,of_lt_slow=null,of_lt_oc_p2d_truck=null,of_lt_oc_p2d_rail=null,of_lcl_lt_p2p=null,of_lcl_lt_p2d=null,dest_mode_of_transport=NULL','of_cost_1040','dest_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2044,'adidas Global LCL MCC RFQ 2022-2023','OF_LCL_MCC_EXP_2022','LCL','MANDATORY','(carrier_id is null or origin_cntry_id is null or dest_currency_id is null)',16,'COST_TYPE_ID_16','CASE WHEN carrier_id is null THEN ''Provide Valid Carrier or Carrier should not empty|'' END||
CASE WHEN origin_cntry_id is null THEN ''Provide Valid Origin Country or Should not empty|'' END||
CASE WHEN dest_currency_id is null THEN ''Provide Valid Destination Currency or Should not empty|'' END',null,'dest_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2045,'adidas Global LCL MCC RFQ 2022-2023','OF_LCL_MCC_EXP_2022','LCL','DUPLICATE_CHECK','carrier,origin_cntry,start_date,end_date,ship_type',16,'COST_TYPE_ID_16',null,null,'dest_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2046,'adidas Global LCL MCC RFQ 2022-2023','OF_LCL_MCC_EXP_2022','LCL','COSTTYPE','of_cost_1014>0',16,'COST_TYPE_ID_16',null,null,'dest_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2047,'adidas Global LCL MCC RFQ 2022-2023','OF_LCL_MCC_EXP_2022','LCL','0_UNIT_RATE','of_cost_1014=0',16,'COST_TYPE_ID_16','Please provide non zero rate for cost type 16 |',null,'dest_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2048,'adidas Global LCL MCC RFQ 2022-2023','OF_LCL_MCC_EXP_2022','LCL','RATES_CHECK','rates.shiptype_id = stg.shiptype_id  AND rates.origin_country_id = stg.origin_cntry_id',16,'COST_TYPE_ID_16','oncarriage_trans_mode=null,mcc_hub_id=null,port_loading_id=null,final_dest_id=null,factory_id=null,of_lt_fast=null,of_lt_slow=null,of_lt_oc_p2d_truck=null,of_lt_oc_p2d_rail=null,of_lcl_lt_p2p=null,of_lcl_lt_p2d=null,dest_mode_of_transport=NULL','of_cost_1014','dest_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2049,'adidas Global LCL MCC RFQ 2022-2023','OF_LCL_MCC_EXP_2022','LCL','MANDATORY','(carrier_id is null or origin_cntry_id is null or dest_currency_id is null)',243,'COST_TYPE_ID_243','CASE WHEN carrier_id is null THEN ''Provide Valid Carrier or Carrier should not empty|'' END||
CASE WHEN origin_cntry_id is null THEN ''Provide Valid Origin Country or Should not empty|'' END||
CASE WHEN dest_currency_id is null THEN ''Provide Valid Destination Currency or Should not empty|'' END',null,'dest_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2050,'adidas Global LCL MCC RFQ 2022-2023','OF_LCL_MCC_EXP_2022','LCL','COSTTYPE','of_cost_1112>0',243,'COST_TYPE_ID_243',null,null,'dest_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2051,'adidas Global LCL MCC RFQ 2022-2023','OF_LCL_MCC_EXP_2022','LCL','0_UNIT_RATE','of_cost_1112=0',243,'COST_TYPE_ID_243','Please provide non zero rate for cost type 243 |',null,'dest_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2052,'adidas Global LCL MCC RFQ 2022-2023','OF_LCL_MCC_EXP_2022','LCL','MANDATORY','(carrier_id is null or origin_cntry_id is null or origin_currency_id is null)',249,'COST_TYPE_ID_249','CASE WHEN carrier_id is null THEN ''Provide Valid Carrier or Carrier should not empty|'' END||
CASE WHEN origin_cntry_id is null THEN ''Provide Valid Origin Country or Should not empty|'' END||
CASE WHEN origin_currency_id is null THEN ''Provide Valid Origin Currency or Should not empty|'' END',null,'origin_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2053,'adidas Global LCL MCC RFQ 2022-2023','OF_LCL_MCC_EXP_2022','LCL','DUPLICATE_CHECK','carrier,origin_cntry,start_date,end_date,ship_type',249,'COST_TYPE_ID_249',null,null,'origin_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2054,'adidas Global LCL MCC RFQ 2022-2023','OF_LCL_MCC_EXP_2022','LCL','RATES_CHECK','rates.shiptype_id = stg.shiptype_id  AND rates.origin_country_id = stg.origin_cntry_id',249,'COST_TYPE_ID_249','oncarriage_trans_mode=null,mcc_hub_id=null,port_loading_id=null,final_dest_id=null,factory_id=null,of_lt_fast=null,of_lt_slow=null,of_lt_oc_p2d_truck=null,of_lt_oc_p2d_rail=null,of_lcl_lt_p2p=null,of_lcl_lt_p2d=null,dest_mode_of_transport=NULL','of_orig_cost_1118','origin_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2055,'adidas Global LCL MCC RFQ 2022-2023','OF_LCL_MCC_EXP_2022','LCL','DUPLICATE_CHECK','carrier,origin_cntry,start_date,end_date,ship_type',254,'COST_TYPE_ID_254',null,null,'dest_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2056,'adidas Global LCL MCC RFQ 2022-2023','OF_LCL_MCC_EXP_2022','LCL','COSTTYPE','of_cost_1119>0',254,'COST_TYPE_ID_254',null,null,'dest_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2057,'adidas Global LCL MCC RFQ 2022-2023','OF_LCL_MCC_EXP_2022','LCL','0_UNIT_RATE','of_cost_1119=0',254,'COST_TYPE_ID_254','Please provide non zero rate for cost type 254 |',null,'dest_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2058,'adidas Global LCL MCC RFQ 2022-2023','OF_LCL_MCC_EXP_2022','LCL','RATES_CHECK','rates.shiptype_id = stg.shiptype_id  AND rates.origin_country_id = stg.origin_cntry_id ',254,'COST_TYPE_ID_254','oncarriage_trans_mode=null,mcc_hub_id=null,port_loading_id=null,final_dest_id=null,factory_id=null,of_lt_fast=null,of_lt_slow=null,of_lt_oc_p2d_truck=null,of_lt_oc_p2d_rail=null,of_lcl_lt_p2p=null,of_lcl_lt_p2d=null,dest_mode_of_transport=NULL','of_cost_1119','dest_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2059,'adidas Global LCL MCC RFQ 2022-2023','OF_LCL_MCC_EXP_2022','LCL','COSTTYPE','of_orig_cost_1118>0',249,'COST_TYPE_ID_249',null,null,'origin_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2060,'adidas Global LCL MCC RFQ 2022-2023','OF_LCL_MCC_EXP_2022','LCL','0_UNIT_RATE','of_orig_cost_1118=0',249,'COST_TYPE_ID_249','Please provide non zero rate for cost type 249 |',null,'origin_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2061,'adidas Global LCL MCC RFQ 2022-2023','OF_LCL_MCC_EXP_2022','LCL','MANDATORY','(carrier_id is null or origin_cntry_id is null or origin_currency_id is null)',6,'COST_TYPE_ID_6','CASE WHEN carrier_id is null THEN ''Provide Valid Carrier or Carrier should not empty|'' END||
CASE WHEN origin_cntry_id is null THEN ''Provide Valid Origin Country or Should not empty|'' END||
CASE WHEN origin_currency_id is null THEN ''Provide Valid Origin Currency or Should not empty|'' END',null,'origin_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2062,'adidas Global LCL MCC RFQ 2022-2023','OF_LCL_MCC_EXP_2022','LCL','DUPLICATE_CHECK','carrier,origin_cntry,start_date,end_date,ship_type',6,'COST_TYPE_ID_6',null,null,'origin_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2063,'adidas Global LCL MCC RFQ 2022-2023','OF_LCL_MCC_EXP_2022','LCL','COSTTYPE','of_cost_1005>0',6,'COST_TYPE_ID_6',null,null,'origin_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2064,'adidas Global LCL MCC RFQ 2022-2023','OF_LCL_MCC_EXP_2022','LCL','RATES_CHECK','rates.shiptype_id = stg.shiptype_id  AND rates.origin_country_id = stg.origin_cntry_id',243,'COST_TYPE_ID_243','oncarriage_trans_mode=null,mcc_hub_id=null,port_loading_id=null,final_dest_id=null,factory_id=null,of_lt_fast=null,of_lt_slow=null,of_lt_oc_p2d_truck=null,of_lt_oc_p2d_rail=null,of_lcl_lt_p2p=null,of_lcl_lt_p2d=null,dest_mode_of_transport=NULL','of_cost_1112','dest_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2065,'adidas Global LCL MCC RFQ 2022-2023','OF_LCL_MCC_EXP_2022','MCC','DUPLICATE_CHECK','carrier,origin_cntry,start_date,end_date,ship_type',243,'COST_TYPE_ID_243',null,null,'dest_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2066,'adidas Global LCL MCC RFQ 2022-2023','OF_LCL_MCC_EXP_2022','MCC','0_UNIT_RATE','of_cost_1005=0',6,'COST_TYPE_ID_6','Please provide non zero rate for cost type 6 |',null,'origin_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2067,'adidas Global LCL MCC RFQ 2022-2023','OF_LCL_MCC_EXP_2022','MCC','RATES_CHECK',' rates.shiptype_id IN (SELECT shiptype_id FROM t_shiptype WHERE shiptype_code IN (''MCC''))  AND rates.origin_country_id = stg.origin_cntry_id',6,'COST_TYPE_ID_6','oncarriage_trans_mode=null,mcc_hub_id=null,port_loading_id=null,final_dest_id=null,factory_id=null,of_lt_fast=null,of_lt_slow=null,of_lt_oc_p2d_truck=null,of_lt_oc_p2d_rail=null,of_lcl_lt_p2p=null,of_lcl_lt_p2d=null,dest_mode_of_transport=NULL','of_cost_1005','origin_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2068,'adidas Global LCL MCC RFQ 2022-2023','OF_LCL_MCC_EXP_2022','MCC','MANDATORY','(carrier_id is null or origin_cntry_id is null or origin_currency_id is null)',282,'COST_TYPE_ID_282','CASE WHEN carrier_id is null THEN ''Provide Valid Carrier or Carrier should not empty|'' END||
CASE WHEN origin_cntry_id is null THEN ''Provide Valid Origin Country or Should not empty|'' END||
CASE WHEN origin_currency_id is null THEN ''Provide Valid Origin Currency or Should not empty|'' END',null,'origin_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2069,'adidas Global LCL MCC RFQ 2022-2023','OF_LCL_MCC_EXP_2022','MCC','DUPLICATE_CHECK','carrier,origin_cntry,start_date,end_date,ship_type',282,'COST_TYPE_ID_282',null,null,'origin_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2070,'adidas Global LCL MCC RFQ 2022-2023','OF_LCL_MCC_EXP_2022','MCC','COSTTYPE','of_cost_1120>0',282,'COST_TYPE_ID_282',null,null,'origin_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2071,'adidas Global LCL MCC RFQ 2022-2023','OF_LCL_MCC_EXP_2022','MCC','0_UNIT_RATE','of_cost_1120=0',282,'COST_TYPE_ID_282','Please provide non zero rate for cost type 282 |',null,'origin_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2072,'adidas Global LCL MCC RFQ 2022-2023','OF_LCL_MCC_EXP_2022','MCC','RATES_CHECK',' rates.shiptype_id IN (SELECT shiptype_id FROM t_shiptype WHERE shiptype_code IN (''MCC''))  AND rates.origin_country_id = stg.origin_cntry_id',282,'COST_TYPE_ID_282','oncarriage_trans_mode=null,mcc_hub_id=null,port_loading_id=null,final_dest_id=null,factory_id=null,of_lt_fast=null,of_lt_slow=null,of_lt_oc_p2d_truck=null,of_lt_oc_p2d_rail=null,of_lcl_lt_p2p=null,of_lcl_lt_p2d=null,dest_mode_of_transport=NULL','of_cost_1120','origin_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2073,'adidas Global LCL MCC RFQ 2022-2023','OF_LCL_MCC_EXP_2022','MCC','MANDATORY','(carrier_id is null or origin_cntry_id is null or dest_currency_id is null)',254,'COST_TYPE_ID_254','CASE WHEN carrier_id is null THEN ''Provide Valid Carrier or Carrier should not empty|'' END||
CASE WHEN origin_cntry_id is null THEN ''Provide Valid Origin Country or Should not empty|'' END||
CASE WHEN dest_currency_id is null THEN ''Provide Valid Destination Currency or Should not empty|'' END',null,'dest_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2075,'adidas Global LCL MCC RFQ 2022-2023','OF_LCL_MCC_EXP_2022','MCC','MANDATORY','(carrier_id is null or origin_cntry_id is null or dest_currency_id is null)',40,'COST_TYPE_ID_40','CASE WHEN carrier_id is null THEN ''Provide Valid Carrier or Carrier should not empty|'' END||
CASE WHEN origin_cntry_id is null THEN ''Provide Valid Origin Country or Should not empty|'' END||
CASE WHEN dest_currency_id is null THEN ''Provide Valid Destination Currency or Should not empty|'' END',null,'dest_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2076,'adidas Global LCL MCC RFQ 2022-2023','OF_LCL_MCC_EXP_2022','MCC','DUPLICATE_CHECK','carrier,origin_cntry,start_date,end_date,ship_type',40,'COST_TYPE_ID_40',null,null,'dest_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2077,'adidas Global LCL MCC RFQ 2022-2023','OF_LCL_MCC_EXP_2022','MCC','COSTTYPE','of_cost_1040>0',40,'COST_TYPE_ID_40',null,null,'dest_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2078,'adidas Global LCL MCC RFQ 2022-2023','OF_LCL_MCC_EXP_2022','MCC','0_UNIT_RATE','of_cost_1040=0',40,'COST_TYPE_ID_40','Please provide non zero rate for cost type 40 |',null,'dest_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2079,'adidas Global LCL MCC RFQ 2022-2023','OF_LCL_MCC_EXP_2022','MCC','RATES_CHECK',' rates.shiptype_id IN (SELECT shiptype_id FROM t_shiptype WHERE shiptype_code IN (''MCC''))  AND rates.origin_country_id = stg.origin_cntry_id',40,'COST_TYPE_ID_40','oncarriage_trans_mode=null,mcc_hub_id=null,port_loading_id=null,final_dest_id=null,factory_id=null,of_lt_fast=null,of_lt_slow=null,of_lt_oc_p2d_truck=null,of_lt_oc_p2d_rail=null,of_lcl_lt_p2p=null,of_lcl_lt_p2d=null,dest_mode_of_transport=NULL','of_cost_1040','dest_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2080,'adidas Global LCL MCC RFQ 2022-2023','OF_LCL_MCC_EXP_2022','MCC','MANDATORY','(carrier_id is null or origin_cntry_id is null or dest_currency_id is null)',16,'COST_TYPE_ID_16','CASE WHEN carrier_id is null THEN ''Provide Valid Carrier or Carrier should not empty|'' END||
CASE WHEN origin_cntry_id is null THEN ''Provide Valid Origin Country or Should not empty|'' END||
CASE WHEN dest_currency_id is null THEN ''Provide Valid Destination Currency or Should not empty|'' END',null,'dest_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2081,'adidas Global LCL MCC RFQ 2022-2023','OF_LCL_MCC_EXP_2022','MCC','DUPLICATE_CHECK','carrier,origin_cntry,start_date,end_date,ship_type',16,'COST_TYPE_ID_16',null,null,'dest_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2082,'adidas Global LCL MCC RFQ 2022-2023','OF_LCL_MCC_EXP_2022','MCC','COSTTYPE','of_cost_1014>0',16,'COST_TYPE_ID_16',null,null,'dest_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2083,'adidas Global LCL MCC RFQ 2022-2023','OF_LCL_MCC_EXP_2022','MCC','0_UNIT_RATE','of_cost_1014=0',16,'COST_TYPE_ID_16','Please provide non zero rate for cost type 16 |',null,'dest_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2084,'adidas Global LCL MCC RFQ 2022-2023','OF_LCL_MCC_EXP_2022','MCC','RATES_CHECK',' rates.shiptype_id IN (SELECT shiptype_id FROM t_shiptype WHERE shiptype_code IN (''MCC''))  AND rates.origin_country_id = stg.origin_cntry_id',16,'COST_TYPE_ID_16','oncarriage_trans_mode=null,mcc_hub_id=null,port_loading_id=null,final_dest_id=null,factory_id=null,of_lt_fast=null,of_lt_slow=null,of_lt_oc_p2d_truck=null,of_lt_oc_p2d_rail=null,of_lcl_lt_p2p=null,of_lcl_lt_p2d=null,dest_mode_of_transport=NULL','of_cost_1014','dest_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2085,'adidas Global LCL MCC RFQ 2022-2023','OF_LCL_MCC_EXP_2022','MCC','MANDATORY','(carrier_id is null or origin_cntry_id is null or dest_currency_id is null)',243,'COST_TYPE_ID_243','CASE WHEN carrier_id is null THEN ''Provide Valid Carrier or Carrier should not empty|'' END||
CASE WHEN origin_cntry_id is null THEN ''Provide Valid Origin Country or Should not empty|'' END||
CASE WHEN dest_currency_id is null THEN ''Provide Valid Destination Currency or Should not empty|'' END',null,'dest_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2086,'adidas Global LCL MCC RFQ 2022-2023','OF_LCL_MCC_EXP_2022','MCC','COSTTYPE','of_cost_1112>0',243,'COST_TYPE_ID_243',null,null,'dest_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2087,'adidas Global LCL MCC RFQ 2022-2023','OF_LCL_MCC_EXP_2022','MCC','0_UNIT_RATE','of_cost_1112=0',243,'COST_TYPE_ID_243','Please provide non zero rate for cost type 243 |',null,'dest_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2088,'adidas Global LCL MCC RFQ 2022-2023','OF_LCL_MCC_EXP_2022','MCC','MANDATORY','(carrier_id is null or origin_cntry_id is null or origin_currency_id is null)',249,'COST_TYPE_ID_249','CASE WHEN carrier_id is null THEN ''Provide Valid Carrier or Carrier should not empty|'' END||
CASE WHEN origin_cntry_id is null THEN ''Provide Valid Origin Country or Should not empty|'' END||
CASE WHEN origin_currency_id is null THEN ''Provide Valid Origin Currency or Should not empty|'' END',null,'origin_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2089,'adidas Global LCL MCC RFQ 2022-2023','OF_LCL_MCC_EXP_2022','MCC','DUPLICATE_CHECK','carrier,origin_cntry,start_date,end_date,ship_type',249,'COST_TYPE_ID_249',null,null,'origin_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2090,'adidas Global LCL MCC RFQ 2022-2023','OF_LCL_MCC_EXP_2022','MCC','RATES_CHECK',' rates.shiptype_id IN (SELECT shiptype_id FROM t_shiptype WHERE shiptype_code IN (''MCC''))  AND rates.origin_country_id = stg.origin_cntry_id',249,'COST_TYPE_ID_249','oncarriage_trans_mode=null,mcc_hub_id=null,port_loading_id=null,final_dest_id=null,factory_id=null,of_lt_fast=null,of_lt_slow=null,of_lt_oc_p2d_truck=null,of_lt_oc_p2d_rail=null,of_lcl_lt_p2p=null,of_lcl_lt_p2d=null,dest_mode_of_transport=NULL','of_orig_cost_1118','origin_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2091,'adidas Global LCL MCC RFQ 2022-2023','OF_LCL_MCC_EXP_2022','MCC','DUPLICATE_CHECK','carrier,origin_cntry,start_date,end_date,ship_type',254,'COST_TYPE_ID_254',null,null,'dest_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2092,'adidas Global LCL MCC RFQ 2022-2023','OF_LCL_MCC_EXP_2022','MCC','COSTTYPE','of_cost_1119>0',254,'COST_TYPE_ID_254',null,null,'dest_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2093,'adidas Global LCL MCC RFQ 2022-2023','OF_LCL_MCC_EXP_2022','MCC','0_UNIT_RATE','of_cost_1119=0',254,'COST_TYPE_ID_254','Please provide non zero rate for cost type 254 |',null,'dest_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2094,'adidas Global LCL MCC RFQ 2022-2023','OF_LCL_MCC_EXP_2022','MCC','RATES_CHECK',' rates.shiptype_id IN (SELECT shiptype_id FROM t_shiptype WHERE shiptype_code IN (''MCC''))  AND rates.origin_country_id = stg.origin_cntry_id',254,'COST_TYPE_ID_254','oncarriage_trans_mode=null,mcc_hub_id=null,port_loading_id=null,final_dest_id=null,factory_id=null,of_lt_fast=null,of_lt_slow=null,of_lt_oc_p2d_truck=null,of_lt_oc_p2d_rail=null,of_lcl_lt_p2p=null,of_lcl_lt_p2d=null,dest_mode_of_transport=NULL','of_cost_1119','dest_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2095,'adidas Global LCL MCC RFQ 2022-2023','OF_LCL_MCC_EXP_2022','MCC','COSTTYPE','of_orig_cost_1118>0',249,'COST_TYPE_ID_249',null,null,'origin_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2096,'adidas Global LCL MCC RFQ 2022-2023','OF_LCL_MCC_EXP_2022','MCC','0_UNIT_RATE','of_orig_cost_1118=0',249,'COST_TYPE_ID_249','Please provide non zero rate for cost type 249 |',null,'origin_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2097,'adidas Global LCL MCC RFQ 2022-2023','OF_LCL_MCC_EXP_2022','MCC','MANDATORY','(carrier_id is null or origin_cntry_id is null or origin_currency_id is null)',6,'COST_TYPE_ID_6','CASE WHEN carrier_id is null THEN ''Provide Valid Carrier or Carrier should not empty|'' END||
CASE WHEN origin_cntry_id is null THEN ''Provide Valid Origin Country or Should not empty|'' END||
CASE WHEN origin_currency_id is null THEN ''Provide Valid Origin Currency or Should not empty|'' END',null,'origin_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2098,'adidas Global LCL MCC RFQ 2022-2023','OF_LCL_MCC_EXP_2022','MCC','DUPLICATE_CHECK','carrier,origin_cntry,start_date,end_date,ship_type',6,'COST_TYPE_ID_6',null,null,'origin_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2099,'adidas Global LCL MCC RFQ 2022-2023','OF_LCL_MCC_EXP_2022','MCC','COSTTYPE','of_cost_1005>0',6,'COST_TYPE_ID_6',null,null,'origin_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2100,'adidas Global LCL MCC RFQ 2022-2023','OF_LCL_MCC_EXP_2022','MCC','RATES_CHECK',' rates.shiptype_id IN (SELECT shiptype_id FROM t_shiptype WHERE shiptype_code IN (''MCC''))  AND rates.origin_country_id = stg.origin_cntry_id',243,'COST_TYPE_ID_243','oncarriage_trans_mode=null,mcc_hub_id=null,port_loading_id=null,final_dest_id=null,factory_id=null,of_lt_fast=null,of_lt_slow=null,of_lt_oc_p2d_truck=null,of_lt_oc_p2d_rail=null,of_lcl_lt_p2p=null,of_lcl_lt_p2d=null,dest_mode_of_transport=NULL','of_cost_1112','dest_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2101,null,'OF_LCL_MCC_EXP_2022_ADHOC','LCL','0_UNIT_RATE','( OF_COST_1023=0 AND OF_FREEDAYS_1023 =0 )',18,'COST_TYPE_ID_18','Please provide non zero rate for cost type 18 | ',null,'dest_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2102,null,'OF_LCL_MCC_EXP_2022_ADHOC','LCL','RATES_CHECK','rates.shiptype_id = stg.shiptype_id  and  rates.port_loading_id = stg.origin_port_id and rates.discharge_port_id = stg.dest_port_id and  rates.final_dest_id = stg.final_dest_port_id',18,'COST_TYPE_ID_18','oncarriage_trans_mode=null,mcc_hub_id=null,factory_id=null,of_lt_fast=null,of_lt_slow=null,of_lt_oc_p2d_truck=null,of_lt_oc_p2d_rail=null,dest_mode_of_transport=NULL','of_cost_1023','dest_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2103,null,'OF_LCL_MCC_EXP_2022_ADHOC','LCL','RATES_CHECK','rates.shiptype_id = stg.shiptype_id  and  rates.port_loading_id = stg.origin_port_id and rates.discharge_port_id = stg.dest_port_id and  rates.final_dest_id = stg.final_dest_port_id',2,'COST_TYPE_ID_2','oncarriage_trans_mode=null,mcc_hub_id=null,factory_id=null,of_lt_fast=null,of_lt_slow=null,of_lt_oc_p2d_truck=null,of_lt_oc_p2d_rail=null,dest_mode_of_transport=NULL','of_orig_cost_1009','origin_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2104,null,'OF_LCL_MCC_EXP_2022_ADHOC','LCL','MANDATORY','(carrier_id is null or origin_port_id is null or dest_port_id is null or final_dest_port_id is null or currency_id is null or service_level_id is null)',53,'COST_TYPE_ID_53','CASE WHEN carrier_id is null THEN ''Provide Valid Carrier or Carrier should not empty|'' END||
CASE WHEN origin_port_id is null THEN ''Provide Valid Origin Port or Should not empty|'' END||
CASE WHEN dest_port_id is null THEN ''Provide Valid Destination Port or Should not empty|'' END||
CASE WHEN final_dest_port_id is null THEN ''Provide Valid Final Destination Port or Should not empty|'' END||
CASE WHEN currency_id is null THEN ''Provide Valid Currency or Should not empty|'' END||
CASE WHEN service_level_id is null THEN ''Provide Valid Service Level or Should not empty|'' END',null,'currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2105,null,'OF_LCL_MCC_EXP_2022_ADHOC','LCL','DUPLICATE_CHECK','carrier,origin_port_car,dest_port_car,final_dest_port_car,start_date,end_date,ship_type',53,'COST_TYPE_ID_53',null,null,'currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2106,null,'OF_LCL_MCC_EXP_2022_ADHOC','LCL','COSTTYPE','of_cost_1052>0',53,'COST_TYPE_ID_53',null,null,'currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2107,null,'OF_LCL_MCC_EXP_2022_ADHOC','LCL','0_UNIT_RATE','of_cost_1052=0',53,'COST_TYPE_ID_53','Please provide non zero rate for cost type 53 |',null,'currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2108,null,'OF_LCL_MCC_EXP_2022_ADHOC','LCL','RATES_CHECK','rates.shiptype_id = stg.shiptype_id  and  rates.port_loading_id = stg.origin_port_id and rates.discharge_port_id = stg.dest_port_id and  rates.final_dest_id = stg.final_dest_port_id',53,'COST_TYPE_ID_53','oncarriage_trans_mode=null,mcc_hub_id=null,factory_id=null,of_lt_fast=null,of_lt_slow=null,of_lt_oc_p2d_truck=null,of_lt_oc_p2d_rail=null,dest_mode_of_transport=NULL','of_cost_1052','currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2109,null,'OF_LCL_MCC_EXP_2022_ADHOC','LCL','MANDATORY','(carrier_id is null or origin_port_id is null or dest_port_id is null or final_dest_port_id is null or currency_id is null or service_level_id is null)',13,'COST_TYPE_ID_13','CASE WHEN carrier_id is null THEN ''Provide Valid Carrier or Carrier should not empty|'' END||
CASE WHEN origin_port_id is null THEN ''Provide Valid Origin Port or Should not empty|'' END||
CASE WHEN dest_port_id is null THEN ''Provide Valid Destination Port or Should not empty|'' END||
CASE WHEN final_dest_port_id is null THEN ''Provide Valid Final Destination Port or Should not empty|'' END||
CASE WHEN currency_id is null THEN ''Provide Valid Currency or Should not empty|'' END||
CASE WHEN service_level_id is null THEN ''Provide Valid Service Level or Should not empty|'' END',null,'currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2110,null,'OF_LCL_MCC_EXP_2022_ADHOC','LCL','DUPLICATE_CHECK','carrier,origin_port_car,dest_port_car,final_dest_port_car,start_date,end_date,ship_type',13,'COST_TYPE_ID_13',null,null,'currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2111,null,'OF_LCL_MCC_EXP_2022_ADHOC','LCL','COSTTYPE','of_cost_1013>0',13,'COST_TYPE_ID_13',null,null,'currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2112,null,'OF_LCL_MCC_EXP_2022_ADHOC','LCL','0_UNIT_RATE','of_cost_1013=0',13,'COST_TYPE_ID_13','Please provide non zero rate for cost type 13 |',null,'currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2113,null,'OF_LCL_MCC_EXP_2022_ADHOC','LCL','COSTTYPE','of_costmin_1025 IS NOT NULL AND of_cost_1025>0',20,'COST_TYPE_ID_20',null,null,'dest_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2114,null,'OF_LCL_MCC_EXP_2022_ADHOC','LCL','0_UNIT_RATE','of_costmin_1025 IS NOT NULL AND of_cost_1025=0',20,'COST_TYPE_ID_20','Please provide non zero rate for cost type 20 | ',null,'dest_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2115,null,'OF_LCL_MCC_EXP_2022_ADHOC','LCL','RATES_CHECK','rates.shiptype_id = stg.shiptype_id  and  rates.port_loading_id = stg.origin_port_id and rates.discharge_port_id = stg.dest_port_id and  rates.final_dest_id = stg.final_dest_port_id',20,'COST_TYPE_ID_20','oncarriage_trans_mode=null,mcc_hub_id=null,factory_id=null,of_lt_fast=null,of_lt_slow=null,of_lt_oc_p2d_truck=null,of_lt_oc_p2d_rail=null,dest_mode_of_transport=NULL','of_cost_1025','dest_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2116,null,'OF_LCL_MCC_EXP_2022_ADHOC','LCL','MANDATORY','(carrier_id is null or origin_port_id is null or dest_port_id is null or final_dest_port_id is null or dest_currency_id is null or service_level_id is null)',18,'COST_TYPE_ID_18','CASE WHEN carrier_id is null THEN ''Provide Valid Carrier or Carrier should not empty|'' END||
CASE WHEN origin_port_id is null THEN ''Provide Valid Origin Port or Should not empty|'' END||
CASE WHEN dest_port_id is null THEN ''Provide Valid Destination Port or Should not empty|'' END||
CASE WHEN final_dest_port_id is null THEN ''Provide Valid Final Destination Port or Should not empty|'' END||
CASE WHEN dest_currency_id is null THEN ''Provide Valid Destination Currency or Should not empty|'' END||
CASE WHEN service_level_id is null THEN ''Provide Valid Service Level or Should not empty|'' END',null,'dest_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2117,null,'OF_LCL_MCC_EXP_2022_ADHOC',null,'NON_EXISTS','COST_TYPE_ID_31 IS NULL AND COST_TYPE_ID_103 IS NULL AND COST_TYPE_ID_53 IS NULL AND COST_TYPE_ID_13 IS NULL AND COST_TYPE_ID_15 IS NULL AND COST_TYPE_ID_20 IS NULL AND COST_TYPE_ID_18 IS NULL AND COST_TYPE_ID_249 IS NULL AND COST_TYPE_ID_16 IS NULL AND COST_TYPE_ID_243 IS NULL AND COST_TYPE_ID_254 IS NULL AND COST_TYPE_ID_40 IS NULL AND COST_TYPE_ID_282 IS NULL AND COST_TYPE_ID_6 IS NULL ',null,null,null,null,null);
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2118,null,'OF_LCL_MCC_EXP_2022_ADHOC','LCL','DUPLICATE_CHECK','carrier,origin_port_car,dest_port_car,final_dest_port_car,start_date,end_date,ship_type',18,'COST_TYPE_ID_18',null,null,'dest_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2119,null,'OF_LCL_MCC_EXP_2022_ADHOC','LCL','COSTTYPE','( OF_COST_1023>0 OR OF_FREEDAYS_1023>0)',18,'COST_TYPE_ID_18',null,null,'dest_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2120,null,'OF_LCL_MCC_EXP_2022_ADHOC','LCL','RATES_CHECK','rates.shiptype_id = stg.shiptype_id  and  rates.port_loading_id = stg.origin_port_id and rates.discharge_port_id = stg.dest_port_id and  rates.final_dest_id = stg.final_dest_port_id',13,'COST_TYPE_ID_13','oncarriage_trans_mode=null,mcc_hub_id=null,factory_id=null,of_lt_fast=null,of_lt_slow=null,of_lt_oc_p2d_truck=null,of_lt_oc_p2d_rail=null,dest_mode_of_transport=NULL','of_cost_1013','currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2121,null,'OF_LCL_MCC_EXP_2022_ADHOC','LCL','MANDATORY','(carrier_id is null or origin_port_id is null or dest_port_id is null or final_dest_port_id is null or dest_currency_id is null or service_level_id is null)',15,'COST_TYPE_ID_15','CASE WHEN carrier_id is null THEN ''Provide Valid Carrier or Carrier should not empty|'' END||
CASE WHEN origin_port_id is null THEN ''Provide Valid Origin Port or Should not empty|'' END||
CASE WHEN dest_port_id is null THEN ''Provide Valid Destination Port or Should not empty|'' END||
CASE WHEN final_dest_port_id is null THEN ''Provide Valid Final Destination Port or Should not empty|'' END||
CASE WHEN dest_currency_id is null THEN ''Provide Valid Destination Currency or Should not empty|'' END||
CASE WHEN service_level_id is null THEN ''Provide Valid Service Level or Should not empty|'' END',null,'dest_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2122,null,'OF_LCL_MCC_EXP_2022_ADHOC','LCL','DUPLICATE_CHECK','carrier,origin_port_car,dest_port_car,final_dest_port_car,start_date,end_date,ship_type',15,'COST_TYPE_ID_15',null,null,'dest_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2123,null,'OF_LCL_MCC_EXP_2022_ADHOC','LCL','COSTTYPE','of_cost_1001>0',15,'COST_TYPE_ID_15',null,null,'dest_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2124,null,'OF_LCL_MCC_EXP_2022_ADHOC','LCL','0_UNIT_RATE','of_cost_1001=0',15,'COST_TYPE_ID_15','Please provide non zero rate for cost type 15 |',null,'dest_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2125,null,'OF_LCL_MCC_EXP_2022_ADHOC','LCL','RATES_CHECK','rates.shiptype_id = stg.shiptype_id  and  rates.port_loading_id = stg.origin_port_id and rates.discharge_port_id = stg.dest_port_id and  rates.final_dest_id = stg.final_dest_port_id',15,'COST_TYPE_ID_15','oncarriage_trans_mode=null,mcc_hub_id=null,factory_id=null,of_lt_fast=null,of_lt_slow=null,of_lt_oc_p2d_truck=null,of_lt_oc_p2d_rail=null,dest_mode_of_transport=NULL','of_cost_1001','dest_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2126,null,'OF_LCL_MCC_EXP_2022_ADHOC','LCL','MANDATORY','(carrier_id is null or origin_port_id is null or dest_port_id is null or final_dest_port_id is null or dest_currency_id is null or service_level_id is null)',20,'COST_TYPE_ID_20','CASE WHEN carrier_id is null THEN ''Provide Valid Carrier or Carrier should not empty|'' END||
CASE WHEN origin_port_id is null THEN ''Provide Valid Origin Port or Should not empty|'' END||
CASE WHEN dest_port_id is null THEN ''Provide Valid Destination Port or Should not empty|'' END||
CASE WHEN final_dest_port_id is null THEN ''Provide Valid Final Destination Port or Should not empty|'' END||
CASE WHEN dest_currency_id is null THEN ''Provide Valid Destination Currency or Should not empty|'' END||
CASE WHEN service_level_id is null THEN ''Provide Valid Service Level or Should not empty|'' END',null,'dest_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2127,null,'OF_LCL_MCC_EXP_2022_ADHOC','LCL','DUPLICATE_CHECK','carrier,origin_port_car,dest_port_car,final_dest_port_car,start_date,end_date,ship_type',20,'COST_TYPE_ID_20',null,null,'dest_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2128,null,'OF_LCL_MCC_EXP_2022_ADHOC','LCL','MANDATORY','(carrier_id is null or origin_port_id is null or dest_port_id is null or final_dest_port_id is null or origin_currency_id is null or service_level_id is null)',31,'COST_TYPE_ID_31','CASE WHEN carrier_id is null THEN ''Provide Valid Carrier or Carrier should not empty|'' END||
CASE WHEN origin_port_id is null THEN ''Provide Valid Origin Port or Should not empty|'' END||
CASE WHEN dest_port_id is null THEN ''Provide Valid Destination Port or Should not empty|'' END||
CASE WHEN final_dest_port_id is null THEN ''Provide Valid Final Destination Port or Should not empty|'' END||
CASE WHEN origin_currency_id is null THEN ''Provide Valid Origin Currency or Should not empty|'' END||
CASE WHEN service_level_id is null THEN ''Provide Valid Service Level or Should not empty|'' END',null,'origin_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2129,null,'OF_LCL_MCC_EXP_2022_ADHOC','LCL','DUPLICATE_CHECK','carrier,origin_port_car,dest_port_car,final_dest_port_car,start_date,end_date,ship_type',31,'COST_TYPE_ID_31',null,null,'origin_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2130,null,'OF_LCL_MCC_EXP_2022_ADHOC','LCL','COSTTYPE','of_orig_cost_1031>0',31,'COST_TYPE_ID_31',null,null,'origin_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2131,null,'OF_LCL_MCC_EXP_2022_ADHOC','LCL','0_UNIT_RATE','of_orig_cost_1031=0',31,'COST_TYPE_ID_31','Please provide non zero rate for cost type 31 |',null,'origin_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2132,null,'OF_LCL_MCC_EXP_2022_ADHOC','LCL','RATES_CHECK','rates.shiptype_id = stg.shiptype_id  and  rates.port_loading_id = stg.origin_port_id and rates.discharge_port_id = stg.dest_port_id and  rates.final_dest_id = stg.final_dest_port_id',31,'COST_TYPE_ID_31','oncarriage_trans_mode=null,mcc_hub_id=null,factory_id=null,of_lt_fast=null,of_lt_slow=null,of_lt_oc_p2d_truck=null,of_lt_oc_p2d_rail=null,dest_mode_of_transport=NULL','of_orig_cost_1031','origin_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2133,null,'OF_LCL_MCC_EXP_2022_ADHOC','LCL','MANDATORY','(carrier_id is null or origin_port_id is null or dest_port_id is null or final_dest_port_id is null or origin_currency_id is null or service_level_id is null)',2,'COST_TYPE_ID_2','CASE WHEN carrier_id is null THEN ''Provide Valid Carrier or Carrier should not empty|'' END||
CASE WHEN origin_port_id is null THEN ''Provide Valid Origin Port or Should not empty|'' END||
CASE WHEN dest_port_id is null THEN ''Provide Valid Destination Port or Should not empty|'' END||
CASE WHEN final_dest_port_id is null THEN ''Provide Valid Final Destination Port or Should not empty|'' END||
CASE WHEN origin_currency_id is null THEN ''Provide Valid Origin Currency or Should not empty|'' END||
CASE WHEN service_level_id is null THEN ''Provide Valid Service Level or Should not empty|'' END',null,'origin_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2134,null,'OF_LCL_MCC_EXP_2022_ADHOC','LCL','DUPLICATE_CHECK','carrier,origin_port_car,dest_port_car,final_dest_port_car,start_date,end_date,ship_type',2,'COST_TYPE_ID_2',null,null,'origin_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2135,null,'OF_LCL_MCC_EXP_2022_ADHOC','LCL','COSTTYPE','of_orig_cost_1009>0',2,'COST_TYPE_ID_2',null,null,'origin_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2136,null,'OF_LCL_MCC_EXP_2022_ADHOC','LCL','0_UNIT_RATE','of_orig_cost_1009=0',2,'COST_TYPE_ID_2','Please provide non zero rate for cost type 2 |',null,'origin_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2137,null,'OF_LCL_MCC_EXP_2022_ADHOC','MCC','RATES_CHECK','rates.shiptype_id IN (SELECT shiptype_id FROM t_shiptype WHERE shiptype_code IN (''LCL'',''MCC'')) and  rates.port_loading_id = stg.origin_port_id and rates.discharge_port_id = stg.dest_port_id',13,'COST_TYPE_ID_13','oncarriage_trans_mode=null,mcc_hub_id=null,factory_id=null,of_lt_fast=null,of_lt_slow=null,of_lt_oc_p2d_truck=null,of_lt_oc_p2d_rail=null,dest_mode_of_transport=NULL','of_cost_1013','currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2138,null,'OF_LCL_MCC_EXP_2022_ADHOC','MCC','MANDATORY','(carrier_id is null or origin_port_id is null or dest_port_id is null or final_dest_port_id is null or origin_currency_id is null or service_level_id is null)',31,'COST_TYPE_ID_31','CASE WHEN carrier_id is null THEN ''Provide Valid Carrier or Carrier should not empty|'' END||
CASE WHEN origin_port_id is null THEN ''Provide Valid Origin Port or Should not empty|'' END||
CASE WHEN dest_port_id is null THEN ''Provide Valid Destination Port or Should not empty|'' END||
CASE WHEN final_dest_port_id is null THEN ''Provide Valid Final Destination Port or Should not empty|'' END||
CASE WHEN origin_currency_id is null THEN ''Provide Valid Origin Currency or Should not empty|'' END||
CASE WHEN service_level_id is null THEN ''Provide Valid Service Level or Should not empty|'' END',null,'origin_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2139,null,'OF_LCL_MCC_EXP_2022_ADHOC','MCC','DUPLICATE_CHECK','carrier,origin_port_car,dest_port_car,final_dest_port_car,start_date,end_date,ship_type',31,'COST_TYPE_ID_31',null,null,'origin_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2140,null,'OF_LCL_MCC_EXP_2022_ADHOC','MCC','COSTTYPE','of_orig_cost_1031>0',31,'COST_TYPE_ID_31',null,null,'origin_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2141,null,'OF_LCL_MCC_EXP_2022_ADHOC','MCC','0_UNIT_RATE','of_orig_cost_1031=0',31,'COST_TYPE_ID_31','Please provide non zero rate for cost type 31 |',null,'origin_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2142,null,'OF_LCL_MCC_EXP_2022_ADHOC','MCC','RATES_CHECK',' rates.shiptype_id IN (SELECT shiptype_id FROM t_shiptype WHERE shiptype_code IN (''LCL'',''MCC''))  and  rates.port_loading_id = stg.origin_port_id and rates.discharge_port_id = stg.dest_port_id and  rates.final_dest_id = stg.final_dest_port_id ',31,'COST_TYPE_ID_31','oncarriage_trans_mode=null,mcc_hub_id=null,factory_id=null,of_lt_fast=null,of_lt_slow=null,of_lt_oc_p2d_truck=null,of_lt_oc_p2d_rail=null,dest_mode_of_transport=NULL','of_orig_cost_1031','origin_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2143,null,'OF_LCL_MCC_EXP_2022_ADHOC','MCC','MANDATORY','(carrier_id is null or origin_port_id is null or dest_port_id is null or currency_id is null or service_level_id is null)',13,'COST_TYPE_ID_13','CASE WHEN carrier_id is null THEN ''Provide Valid Carrier or Carrier should not empty|'' END||
CASE WHEN origin_port_id is null THEN ''Provide Valid Origin Port or Should not empty|'' END||
CASE WHEN dest_port_id is null THEN ''Provide Valid Destination Port or Should not empty|'' END||
CASE WHEN currency_id is null THEN ''Provide Valid Currency or Should not empty|'' END||
CASE WHEN service_level_id is null THEN ''Provide Valid Service Level or Should not empty|'' END',null,'currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2144,null,'OF_LCL_MCC_EXP_2022_ADHOC','MCC','DUPLICATE_CHECK','carrier,origin_port_car,dest_port_car,start_date,end_date,ship_type',13,'COST_TYPE_ID_13',null,null,'currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2145,null,'OF_LCL_MCC_EXP_2022_ADHOC','MCC','COSTTYPE','of_cost_1013>0',13,'COST_TYPE_ID_13',null,null,'currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2146,null,'OF_LCL_MCC_EXP_2022_ADHOC','MCC','0_UNIT_RATE','of_cost_1013=0',13,'COST_TYPE_ID_13','Please provide non zero rate for cost type 13 |',null,'currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2148,null,'OF_LCL_MCC_EXP_2022_ADHOC','LCL','RATES_CHECK','rates.shiptype_id = stg.shiptype_id  AND rates.origin_country_id = stg.origin_cntry_id ',282,'COST_TYPE_ID_282','oncarriage_trans_mode=null,mcc_hub_id=null,port_loading_id=null,final_dest_id=null,factory_id=null,of_lt_fast=null,of_lt_slow=null,of_lt_oc_p2d_truck=null,of_lt_oc_p2d_rail=null,of_lcl_lt_p2p=null,of_lcl_lt_p2d=null,dest_mode_of_transport=NULL','of_cost_1120','origin_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2149,null,'OF_LCL_MCC_EXP_2022_ADHOC','LCL','DUPLICATE_CHECK','carrier,origin_cntry,start_date,end_date,ship_type',40,'COST_TYPE_ID_40',null,null,'dest_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2150,null,'OF_LCL_MCC_EXP_2022_ADHOC','LCL','COSTTYPE','of_cost_1040>0',40,'COST_TYPE_ID_40',null,null,'dest_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2151,null,'OF_LCL_MCC_EXP_2022_ADHOC','LCL','0_UNIT_RATE','of_cost_1040=0',40,'COST_TYPE_ID_40','Please provide non zero rate for cost type 40 |',null,'dest_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2152,null,'OF_LCL_MCC_EXP_2022_ADHOC','LCL','RATES_CHECK','rates.shiptype_id = stg.shiptype_id  AND rates.origin_country_id = stg.origin_cntry_id',40,'COST_TYPE_ID_40','oncarriage_trans_mode=null,mcc_hub_id=null,port_loading_id=null,final_dest_id=null,factory_id=null,of_lt_fast=null,of_lt_slow=null,of_lt_oc_p2d_truck=null,of_lt_oc_p2d_rail=null,of_lcl_lt_p2p=null,of_lcl_lt_p2d=null,dest_mode_of_transport=NULL','of_cost_1040','dest_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2153,null,'OF_LCL_MCC_EXP_2022_ADHOC','LCL','MANDATORY','(carrier_id is null or origin_cntry_id is null or dest_currency_id is null)',16,'COST_TYPE_ID_16','CASE WHEN carrier_id is null THEN ''Provide Valid Carrier or Carrier should not empty|'' END||
CASE WHEN origin_cntry_id is null THEN ''Provide Valid Origin Country or Should not empty|'' END||
CASE WHEN dest_currency_id is null THEN ''Provide Valid Destination Currency or Should not empty|'' END',null,'dest_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2154,null,'OF_LCL_MCC_EXP_2022_ADHOC','LCL','DUPLICATE_CHECK','carrier,origin_cntry,start_date,end_date,ship_type',16,'COST_TYPE_ID_16',null,null,'dest_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2155,null,'OF_LCL_MCC_EXP_2022_ADHOC','LCL','COSTTYPE','of_cost_1014>0',16,'COST_TYPE_ID_16',null,null,'dest_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2156,null,'OF_LCL_MCC_EXP_2022_ADHOC','LCL','0_UNIT_RATE','of_cost_1014=0',16,'COST_TYPE_ID_16','Please provide non zero rate for cost type 16 |',null,'dest_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2157,null,'OF_LCL_MCC_EXP_2022_ADHOC','LCL','RATES_CHECK','rates.shiptype_id = stg.shiptype_id  AND rates.origin_country_id = stg.origin_cntry_id',16,'COST_TYPE_ID_16','oncarriage_trans_mode=null,mcc_hub_id=null,port_loading_id=null,final_dest_id=null,factory_id=null,of_lt_fast=null,of_lt_slow=null,of_lt_oc_p2d_truck=null,of_lt_oc_p2d_rail=null,of_lcl_lt_p2p=null,of_lcl_lt_p2d=null,dest_mode_of_transport=NULL','of_cost_1014','dest_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2158,null,'OF_LCL_MCC_EXP_2022_ADHOC','LCL','MANDATORY','(carrier_id is null or origin_cntry_id is null or dest_currency_id is null)',243,'COST_TYPE_ID_243','CASE WHEN carrier_id is null THEN ''Provide Valid Carrier or Carrier should not empty|'' END||
CASE WHEN origin_cntry_id is null THEN ''Provide Valid Origin Country or Should not empty|'' END||
CASE WHEN dest_currency_id is null THEN ''Provide Valid Destination Currency or Should not empty|'' END',null,'dest_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2159,null,'OF_LCL_MCC_EXP_2022_ADHOC','LCL','DUPLICATE_CHECK','carrier,origin_cntry,start_date,end_date,ship_type',243,'COST_TYPE_ID_243',null,null,'dest_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2160,null,'OF_LCL_MCC_EXP_2022_ADHOC','LCL','COSTTYPE','of_cost_1112>0',243,'COST_TYPE_ID_243',null,null,'dest_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2161,null,'OF_LCL_MCC_EXP_2022_ADHOC','LCL','0_UNIT_RATE','of_cost_1112=0',243,'COST_TYPE_ID_243','Please provide non zero rate for cost type 243 |',null,'dest_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2162,null,'OF_LCL_MCC_EXP_2022_ADHOC','LCL','RATES_CHECK','rates.shiptype_id = stg.shiptype_id  AND rates.origin_country_id = stg.origin_cntry_id',243,'COST_TYPE_ID_243','oncarriage_trans_mode=null,mcc_hub_id=null,port_loading_id=null,final_dest_id=null,factory_id=null,of_lt_fast=null,of_lt_slow=null,of_lt_oc_p2d_truck=null,of_lt_oc_p2d_rail=null,of_lcl_lt_p2p=null,of_lcl_lt_p2d=null,dest_mode_of_transport=NULL','of_cost_1112','dest_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2163,null,'OF_LCL_MCC_EXP_2022_ADHOC','LCL','MANDATORY','(carrier_id is null or origin_cntry_id is null or origin_currency_id is null)',249,'COST_TYPE_ID_249','CASE WHEN carrier_id is null THEN ''Provide Valid Carrier or Carrier should not empty|'' END||
CASE WHEN origin_cntry_id is null THEN ''Provide Valid Origin Country or Should not empty|'' END||
CASE WHEN origin_currency_id is null THEN ''Provide Valid Origin Currency or Should not empty|'' END',null,'origin_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2164,null,'OF_LCL_MCC_EXP_2022_ADHOC','LCL','DUPLICATE_CHECK','carrier,origin_cntry,start_date,end_date,ship_type',249,'COST_TYPE_ID_249',null,null,'origin_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2165,null,'OF_LCL_MCC_EXP_2022_ADHOC','LCL','RATES_CHECK','rates.shiptype_id = stg.shiptype_id  AND rates.origin_country_id = stg.origin_cntry_id',249,'COST_TYPE_ID_249','oncarriage_trans_mode=null,mcc_hub_id=null,port_loading_id=null,final_dest_id=null,factory_id=null,of_lt_fast=null,of_lt_slow=null,of_lt_oc_p2d_truck=null,of_lt_oc_p2d_rail=null,of_lcl_lt_p2p=null,of_lcl_lt_p2d=null,dest_mode_of_transport=NULL','of_orig_cost_1118','origin_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2166,null,'OF_LCL_MCC_EXP_2022_ADHOC','LCL','DUPLICATE_CHECK','carrier,origin_cntry,start_date,end_date,ship_type',254,'COST_TYPE_ID_254',null,null,'dest_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2167,null,'OF_LCL_MCC_EXP_2022_ADHOC','LCL','COSTTYPE','of_cost_1119>0',254,'COST_TYPE_ID_254',null,null,'dest_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2168,null,'OF_LCL_MCC_EXP_2022_ADHOC','LCL','0_UNIT_RATE','of_cost_1119=0',254,'COST_TYPE_ID_254','Please provide non zero rate for cost type 254 |',null,'dest_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2169,null,'OF_LCL_MCC_EXP_2022_ADHOC','LCL','RATES_CHECK','rates.shiptype_id = stg.shiptype_id  AND rates.origin_country_id = stg.origin_cntry_id ',254,'COST_TYPE_ID_254','oncarriage_trans_mode=null,mcc_hub_id=null,port_loading_id=null,final_dest_id=null,factory_id=null,of_lt_fast=null,of_lt_slow=null,of_lt_oc_p2d_truck=null,of_lt_oc_p2d_rail=null,of_lcl_lt_p2p=null,of_lcl_lt_p2d=null,dest_mode_of_transport=NULL','of_cost_1119','dest_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2170,null,'OF_LCL_MCC_EXP_2022_ADHOC','LCL','COSTTYPE','of_orig_cost_1118>0',249,'COST_TYPE_ID_249',null,null,'origin_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2171,null,'OF_LCL_MCC_EXP_2022_ADHOC','LCL','0_UNIT_RATE','of_orig_cost_1118=0',249,'COST_TYPE_ID_249','Please provide non zero rate for cost type 249 |',null,'origin_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2172,null,'OF_LCL_MCC_EXP_2022_ADHOC','LCL','MANDATORY','(carrier_id is null or origin_cntry_id is null or origin_currency_id is null)',6,'COST_TYPE_ID_6','CASE WHEN carrier_id is null THEN ''Provide Valid Carrier or Carrier should not empty|'' END||
CASE WHEN origin_cntry_id is null THEN ''Provide Valid Origin Country or Should not empty|'' END||
CASE WHEN origin_currency_id is null THEN ''Provide Valid Origin Currency or Should not empty|'' END',null,'origin_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2173,null,'OF_LCL_MCC_EXP_2022_ADHOC','LCL','DUPLICATE_CHECK','carrier,origin_cntry,start_date,end_date,ship_type',6,'COST_TYPE_ID_6',null,null,'origin_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2174,null,'OF_LCL_MCC_EXP_2022_ADHOC','LCL','COSTTYPE','of_cost_1005>0',6,'COST_TYPE_ID_6',null,null,'origin_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2175,null,'OF_LCL_MCC_EXP_2022_ADHOC','LCL','0_UNIT_RATE','of_cost_1005=0',6,'COST_TYPE_ID_6','Please provide non zero rate for cost type 6 |',null,'origin_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2176,null,'OF_LCL_MCC_EXP_2022_ADHOC','LCL','RATES_CHECK','rates.shiptype_id = stg.shiptype_id  AND rates.origin_country_id = stg.origin_cntry_id ',6,'COST_TYPE_ID_6','oncarriage_trans_mode=null,mcc_hub_id=null,port_loading_id=null,final_dest_id=null,factory_id=null,of_lt_fast=null,of_lt_slow=null,of_lt_oc_p2d_truck=null,of_lt_oc_p2d_rail=null,of_lcl_lt_p2p=null,of_lcl_lt_p2d=null,dest_mode_of_transport=NULL','of_cost_1005','origin_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2177,null,'OF_LCL_MCC_EXP_2022_ADHOC','LCL','MANDATORY','(carrier_id is null or origin_cntry_id is null or origin_currency_id is null)',282,'COST_TYPE_ID_282','CASE WHEN carrier_id is null THEN ''Provide Valid Carrier or Carrier should not empty|'' END||
CASE WHEN origin_cntry_id is null THEN ''Provide Valid Origin Country or Should not empty|'' END||
CASE WHEN origin_currency_id is null THEN ''Provide Valid Origin Currency or Should not empty|'' END',null,'origin_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2178,null,'OF_LCL_MCC_EXP_2022_ADHOC','LCL','DUPLICATE_CHECK','carrier,origin_cntry,start_date,end_date,ship_type',282,'COST_TYPE_ID_282',null,null,'origin_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2179,null,'OF_LCL_MCC_EXP_2022_ADHOC','LCL','COSTTYPE','of_cost_1120>0',282,'COST_TYPE_ID_282',null,null,'origin_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2180,null,'OF_LCL_MCC_EXP_2022_ADHOC','LCL','0_UNIT_RATE','of_cost_1120=0',282,'COST_TYPE_ID_282','Please provide non zero rate for cost type 282 |',null,'origin_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2181,null,'OF_LCL_MCC_EXP_2022_ADHOC','LCL','MANDATORY','(carrier_id is null or origin_cntry_id is null or dest_currency_id is null)',40,'COST_TYPE_ID_40','CASE WHEN carrier_id is null THEN ''Provide Valid Carrier or Carrier should not empty|'' END||
CASE WHEN origin_cntry_id is null THEN ''Provide Valid Origin Country or Should not empty|'' END||
CASE WHEN dest_currency_id is null THEN ''Provide Valid Destination Currency or Should not empty|'' END',null,'dest_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2183,null,'OF_LCL_MCC_EXP_2022_ADHOC','MCC','MANDATORY','(carrier_id is null or origin_cntry_id is null or dest_currency_id is null)',40,'COST_TYPE_ID_40','CASE WHEN carrier_id is null THEN ''Provide Valid Carrier or Carrier should not empty|'' END||
CASE WHEN origin_cntry_id is null THEN ''Provide Valid Origin Country or Should not empty|'' END||
CASE WHEN dest_currency_id is null THEN ''Provide Valid Destination Currency or Should not empty|'' END',null,'dest_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2184,null,'OF_LCL_MCC_EXP_2022_ADHOC','MCC','DUPLICATE_CHECK','carrier,origin_cntry,start_date,end_date,ship_type',40,'COST_TYPE_ID_40',null,null,'dest_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2185,null,'OF_LCL_MCC_EXP_2022_ADHOC','MCC','COSTTYPE','of_cost_1040>0',40,'COST_TYPE_ID_40',null,null,'dest_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2186,null,'OF_LCL_MCC_EXP_2022_ADHOC','MCC','0_UNIT_RATE','of_cost_1040=0',40,'COST_TYPE_ID_40','Please provide non zero rate for cost type 40 |',null,'dest_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2187,null,'OF_LCL_MCC_EXP_2022_ADHOC','MCC','RATES_CHECK','rates.shiptype_id IN (SELECT shiptype_id FROM t_shiptype WHERE shiptype_code IN (''LCL'',''MCC''))  AND rates.origin_country_id = stg.origin_cntry_id ',40,'COST_TYPE_ID_40','oncarriage_trans_mode=null,mcc_hub_id=null,port_loading_id=null,final_dest_id=null,factory_id=null,of_lt_fast=null,of_lt_slow=null,of_lt_oc_p2d_truck=null,of_lt_oc_p2d_rail=null,of_lcl_lt_p2p=null,of_lcl_lt_p2d=null,dest_mode_of_transport=NULL','of_cost_1040','dest_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2188,null,'OF_LCL_MCC_EXP_2022_ADHOC','MCC','MANDATORY','(carrier_id is null or origin_cntry_id is null or dest_currency_id is null)',16,'COST_TYPE_ID_16','CASE WHEN carrier_id is null THEN ''Provide Valid Carrier or Carrier should not empty|'' END||
CASE WHEN origin_cntry_id is null THEN ''Provide Valid Origin Country or Should not empty|'' END||
CASE WHEN dest_currency_id is null THEN ''Provide Valid Destination Currency or Should not empty|'' END',null,'dest_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2189,null,'OF_LCL_MCC_EXP_2022_ADHOC','MCC','DUPLICATE_CHECK','carrier,origin_cntry,start_date,end_date,ship_type',16,'COST_TYPE_ID_16',null,null,'dest_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2190,null,'OF_LCL_MCC_EXP_2022_ADHOC','MCC','COSTTYPE','of_cost_1014>0',16,'COST_TYPE_ID_16',null,null,'dest_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2191,null,'OF_LCL_MCC_EXP_2022_ADHOC','MCC','0_UNIT_RATE','of_cost_1014=0',16,'COST_TYPE_ID_16','Please provide non zero rate for cost type 16 |',null,'dest_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2192,null,'OF_LCL_MCC_EXP_2022_ADHOC','MCC','RATES_CHECK','rates.shiptype_id IN (SELECT shiptype_id FROM t_shiptype WHERE shiptype_code IN (''LCL'',''MCC''))  AND rates.origin_country_id = stg.origin_cntry_id ',16,'COST_TYPE_ID_16','oncarriage_trans_mode=null,mcc_hub_id=null,port_loading_id=null,final_dest_id=null,factory_id=null,of_lt_fast=null,of_lt_slow=null,of_lt_oc_p2d_truck=null,of_lt_oc_p2d_rail=null,of_lcl_lt_p2p=null,of_lcl_lt_p2d=null,dest_mode_of_transport=NULL','of_cost_1014','dest_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2193,null,'OF_LCL_MCC_EXP_2022_ADHOC','MCC','MANDATORY','(carrier_id is null or origin_cntry_id is null or dest_currency_id is null)',243,'COST_TYPE_ID_243','CASE WHEN carrier_id is null THEN ''Provide Valid Carrier or Carrier should not empty|'' END||
CASE WHEN origin_cntry_id is null THEN ''Provide Valid Origin Country or Should not empty|'' END||
CASE WHEN dest_currency_id is null THEN ''Provide Valid Destination Currency or Should not empty|'' END',null,'dest_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2194,null,'OF_LCL_MCC_EXP_2022_ADHOC','MCC','DUPLICATE_CHECK','carrier,origin_cntry,start_date,end_date,ship_type',243,'COST_TYPE_ID_243',null,null,'dest_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2195,null,'OF_LCL_MCC_EXP_2022_ADHOC','MCC','COSTTYPE','of_cost_1112>0',243,'COST_TYPE_ID_243',null,null,'dest_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2196,null,'OF_LCL_MCC_EXP_2022_ADHOC','MCC','0_UNIT_RATE','of_cost_1112=0',243,'COST_TYPE_ID_243','Please provide non zero rate for cost type 243 |',null,'dest_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2197,null,'OF_LCL_MCC_EXP_2022_ADHOC','MCC','RATES_CHECK','rates.shiptype_id IN (SELECT shiptype_id FROM t_shiptype WHERE shiptype_code IN (''LCL'',''MCC''))  AND rates.origin_country_id = stg.origin_cntry_id ',243,'COST_TYPE_ID_243','oncarriage_trans_mode=null,mcc_hub_id=null,port_loading_id=null,final_dest_id=null,factory_id=null,of_lt_fast=null,of_lt_slow=null,of_lt_oc_p2d_truck=null,of_lt_oc_p2d_rail=null,of_lcl_lt_p2p=null,of_lcl_lt_p2d=null,dest_mode_of_transport=NULL','of_cost_1112','dest_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2198,null,'OF_LCL_MCC_EXP_2022_ADHOC','MCC','MANDATORY','(carrier_id is null or origin_cntry_id is null or origin_currency_id is null)',249,'COST_TYPE_ID_249','CASE WHEN carrier_id is null THEN ''Provide Valid Carrier or Carrier should not empty|'' END||
CASE WHEN origin_cntry_id is null THEN ''Provide Valid Origin Country or Should not empty|'' END||
CASE WHEN origin_currency_id is null THEN ''Provide Valid Origin Currency or Should not empty|'' END',null,'origin_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2199,null,'OF_LCL_MCC_EXP_2022_ADHOC','MCC','DUPLICATE_CHECK','carrier,origin_cntry,start_date,end_date,ship_type',249,'COST_TYPE_ID_249',null,null,'origin_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2200,null,'OF_LCL_MCC_EXP_2022_ADHOC','MCC','RATES_CHECK','rates.shiptype_id IN (SELECT shiptype_id FROM t_shiptype WHERE shiptype_code IN (''LCL'',''MCC''))  AND rates.origin_country_id = stg.origin_cntry_id ',249,'COST_TYPE_ID_249','oncarriage_trans_mode=null,mcc_hub_id=null,port_loading_id=null,final_dest_id=null,factory_id=null,of_lt_fast=null,of_lt_slow=null,of_lt_oc_p2d_truck=null,of_lt_oc_p2d_rail=null,of_lcl_lt_p2p=null,of_lcl_lt_p2d=null,dest_mode_of_transport=NULL','of_orig_cost_1118','origin_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2201,null,'OF_LCL_MCC_EXP_2022_ADHOC','MCC','DUPLICATE_CHECK','carrier,origin_cntry,start_date,end_date,ship_type',254,'COST_TYPE_ID_254',null,null,'dest_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2202,null,'OF_LCL_MCC_EXP_2022_ADHOC','MCC','COSTTYPE','of_cost_1119>0',254,'COST_TYPE_ID_254',null,null,'dest_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2203,null,'OF_LCL_MCC_EXP_2022_ADHOC','MCC','0_UNIT_RATE','of_cost_1119=0',254,'COST_TYPE_ID_254','Please provide non zero rate for cost type 254 |',null,'dest_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2204,null,'OF_LCL_MCC_EXP_2022_ADHOC','MCC','RATES_CHECK','rates.shiptype_id IN (SELECT shiptype_id FROM t_shiptype WHERE shiptype_code IN (''LCL'',''MCC''))  AND rates.origin_country_id = stg.origin_cntry_id ',254,'COST_TYPE_ID_254','oncarriage_trans_mode=null,mcc_hub_id=null,port_loading_id=null,final_dest_id=null,factory_id=null,of_lt_fast=null,of_lt_slow=null,of_lt_oc_p2d_truck=null,of_lt_oc_p2d_rail=null,of_lcl_lt_p2p=null,of_lcl_lt_p2d=null,dest_mode_of_transport=NULL','of_cost_1119','dest_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2205,null,'OF_LCL_MCC_EXP_2022_ADHOC','MCC','COSTTYPE','of_orig_cost_1118>0',249,'COST_TYPE_ID_249',null,null,'origin_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2206,null,'OF_LCL_MCC_EXP_2022_ADHOC','MCC','0_UNIT_RATE','of_orig_cost_1118=0',249,'COST_TYPE_ID_249','Please provide non zero rate for cost type 249 |',null,'origin_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2207,null,'OF_LCL_MCC_EXP_2022_ADHOC','MCC','MANDATORY','(carrier_id is null or origin_cntry_id is null or origin_currency_id is null)',6,'COST_TYPE_ID_6','CASE WHEN carrier_id is null THEN ''Provide Valid Carrier or Carrier should not empty|'' END||
CASE WHEN origin_cntry_id is null THEN ''Provide Valid Origin Country or Should not empty|'' END||
CASE WHEN origin_currency_id is null THEN ''Provide Valid Origin Currency or Should not empty|'' END',null,'origin_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2208,null,'OF_LCL_MCC_EXP_2022_ADHOC','MCC','DUPLICATE_CHECK','carrier,origin_cntry,start_date,end_date,ship_type',6,'COST_TYPE_ID_6',null,null,'origin_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2209,null,'OF_LCL_MCC_EXP_2022_ADHOC','MCC','COSTTYPE','of_cost_1005>0',6,'COST_TYPE_ID_6',null,null,'origin_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2210,null,'OF_LCL_MCC_EXP_2022_ADHOC','MCC','0_UNIT_RATE','of_cost_1005=0',6,'COST_TYPE_ID_6','Please provide non zero rate for cost type 6 |',null,'origin_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2211,null,'OF_LCL_MCC_EXP_2022_ADHOC','MCC','RATES_CHECK','rates.shiptype_id IN (SELECT shiptype_id FROM t_shiptype WHERE shiptype_code IN (''LCL'',''MCC''))  AND rates.origin_country_id = stg.origin_cntry_id ',6,'COST_TYPE_ID_6','oncarriage_trans_mode=null,mcc_hub_id=null,port_loading_id=null,final_dest_id=null,factory_id=null,of_lt_fast=null,of_lt_slow=null,of_lt_oc_p2d_truck=null,of_lt_oc_p2d_rail=null,of_lcl_lt_p2p=null,of_lcl_lt_p2d=null,dest_mode_of_transport=NULL','of_cost_1005','origin_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2212,null,'OF_LCL_MCC_EXP_2022_ADHOC','MCC','MANDATORY','(carrier_id is null or origin_cntry_id is null or origin_currency_id is null)',282,'COST_TYPE_ID_282','CASE WHEN carrier_id is null THEN ''Provide Valid Carrier or Carrier should not empty|'' END||
CASE WHEN origin_cntry_id is null THEN ''Provide Valid Origin Country or Should not empty|'' END||
CASE WHEN origin_currency_id is null THEN ''Provide Valid Origin Currency or Should not empty|'' END',null,'origin_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2213,null,'OF_LCL_MCC_EXP_2022_ADHOC','MCC','DUPLICATE_CHECK','carrier,origin_cntry,start_date,end_date,ship_type',282,'COST_TYPE_ID_282',null,null,'origin_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2214,null,'OF_LCL_MCC_EXP_2022_ADHOC','MCC','COSTTYPE','of_cost_1120>0',282,'COST_TYPE_ID_282',null,null,'origin_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2215,null,'OF_LCL_MCC_EXP_2022_ADHOC','MCC','0_UNIT_RATE','of_cost_1120=0',282,'COST_TYPE_ID_282','Please provide non zero rate for cost type 282 |',null,'origin_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2216,null,'OF_LCL_MCC_EXP_2022_ADHOC','MCC','RATES_CHECK','rates.shiptype_id IN (SELECT shiptype_id FROM t_shiptype WHERE shiptype_code IN (''LCL'',''MCC''))  AND rates.origin_country_id = stg.origin_cntry_id ',282,'COST_TYPE_ID_282','oncarriage_trans_mode=null,mcc_hub_id=null,port_loading_id=null,final_dest_id=null,factory_id=null,of_lt_fast=null,of_lt_slow=null,of_lt_oc_p2d_truck=null,of_lt_oc_p2d_rail=null,of_lcl_lt_p2p=null,of_lcl_lt_p2d=null,dest_mode_of_transport=NULL','of_cost_1120','origin_currency_id');

COMMIT;
/

create or replace PACKAGE pkg_keelvar_rates_upload
IS
	TYPE nt_master_data IS TABLE OF NUMBER INDEX BY VARCHAR2(100);
	gv_location_codes			nt_master_data;
	gv_country_codes			nt_master_data;
	gv_costtype_codes			nt_master_data;
	gv_costtype_id				nt_master_data;
	gv_region_codes				nt_master_data;
	gv_shiptype_codes			nt_master_data;
	gv_shipmode					nt_master_data;
	gv_currency					nt_master_data;
	gv_category					nt_master_data;
	gv_carrier					nt_master_data;
	gv_factory					nt_master_data;
    gv_srvclvl		    		nt_master_data;
    gv_location_cntry    		nt_master_data;
    gv_srvctype                 nt_master_data;
	gv_error_status				VARCHAR2(2):='N';
	gv_duplicate_cost_type_check nt_master_data;
	gv_count					NUMBER;

	gv_loading_status				NUMBER:=10000;
	gv_inprocess_status				NUMBER:=110;
	gv_rates_miss_matrix			NUMBER:=115;
	gv_mandatory_fields_failed		NUMBER:=120;
	gv_duplicate_records			NUMBER:=130;
	gv_same_combination_exists		NUMBER:=140;
	gv_rates_insert_problem			NUMBER:=145;
	gv_rates_cost_logic_miss		NUMBER:=145;
	gv_error_status					NUMBER:=150;
	gv_success						NUMBER:=200;

	gv_job_id				NUMBER:=40;--This value should populate from common utility
	gv_process_id			NUMBER;
	gv_interface_name		VARCHAR2(30):='PKG_KEELVAR_RATES_UPLOAD';

	gv_dd_countries			VARCHAR2(200);
    gv_shiptype_LCL         NUMBER:=7;

	PROCEDURE sp_rates_master_data_setup;

	PROCEDURE sp_keelvar_rates_cost_types_update
	(
		pi_json_message_id 			IN		VARCHAR2,
		pi_batch_id					IN		VARCHAR2
	);

	PROCEDURE sp_keelvar_rates_duplicate_check
	(
		pi_json_message_id 			IN		VARCHAR2,
		pi_batch_id					IN		VARCHAR2
	);

	PROCEDURE sp_keelvar_matrix_costtype_miss
	(
		pi_json_message_id 			IN		VARCHAR2,
		pi_batch_id					IN		VARCHAR2
	);

	PROCEDURE sp_keelvar_rates_mandatory_check
	(
		pi_json_message_id 			IN		VARCHAR2,
		pi_batch_id					IN		VARCHAR2
	);

	FUNCTION fn_rates_exists_or_not
	(
		pi_json_message_id				IN VARCHAR2,
		pi_message_id					IN VARCHAR2,
        pi_matrix_type					IN VARCHAR2,
		pi_batch_id						IN VARCHAR2,
		pi_ship_mode_id					IN NUMBER,
		po_error_message				OUT VARCHAR2,
		pi_publish_flag					IN 	VARCHAR2,
		pi_dd_grouping_id				IN  NUMBER,
        pi_start_date                   IN DATE,
        pi_end_date                     IN DATE
	) RETURN NUMBER;

	PROCEDURE sp_keelvar_rates_upload_controller	;

	PROCEDURE sp_keelvar_rates_upload_main;

	PROCEDURE sp_mail_sending
	(
		pi_batch_id					IN 			VARCHAR2
	);

	--RFC 133
    PROCEDURE pr_revalidate_invoice_batch
    (
        no_of_days                  IN          NUMBER  DEFAULT NULL
    );

	PROCEDURE sp_dd_rates_checking
	(
		pi_json_message_id 			IN		VARCHAR2,
		pi_batch_id					IN		VARCHAR2
	);

END pkg_keelvar_rates_upload;


create or replace PACKAGE BODY     pkg_keelvar_rates_upload
IS

--Master data
PROCEDURE sp_rates_master_data_setup
IS
BEGIN

dbms_output.put_line('IN call sp_rates_master_data_setup');
	--Location codes

	FOR loc IN (SELECT location_code,location_id FROM t_location_code)
	LOOP
		BEGIN
			gv_location_codes(loc.location_code):=loc.location_id;
		EXCEPTION
			WHEN OTHERS THEN
				NULL;
		END;
	END LOOP;

	--Country
	FOR country IN (SELECT country_code,country_id,country_name FROM t_country)
	LOOP
		BEGIN
			gv_country_codes(country.country_code):=country.country_id;
		EXCEPTION
			WHEN OTHERS THEN
				NULL;
		END;
	END LOOP;

	--Cost type description
	FOR cost IN (SELECT cost_type_id,cost_type_desc FROM t_costtype)
	LOOP
		BEGIN
			gv_costtype_codes(cost.cost_type_desc):=cost.cost_type_id;
		EXCEPTION
			WHEN OTHERS THEN
				NULL;
		END;
	END LOOP;

	--Region
	FOR region IN (SELECT region_code,region_id FROM t_region)
	LOOP
		BEGIN
			gv_region_codes(region.region_code):=region.region_id;
		EXCEPTION
			WHEN OTHERS THEN
				NULL;
		END;
	END LOOP;

	--Shiptype code
	FOR shiptype IN (SELECT shiptype_id,shiptype_code FROM t_shiptype WHERE inb_outb_id=1 AND active_status='Y')
	LOOP
		BEGIN
			gv_shiptype_codes(shiptype.shiptype_code):=shiptype.shiptype_id;
		EXCEPTION
			WHEN OTHERS THEN
				NULL;
		END;
	END LOOP;
	--shipmodes
	FOR ship_modes IN (SELECT ship_mode_id,UPPER(TRIM(ship_mode)) ship_mode FROM t_shipmode WHERE active_status='Y')
	LOOP
		BEGIN
			gv_shipmode(ship_modes.ship_mode):=ship_modes.ship_mode_id;
		EXCEPTION
			WHEN OTHERS THEN
				NULL;
		END;
	END LOOP;


	--Currency
	FOR currency IN (SELECT currency,currency_id FROM t_currency)
	LOOP
		BEGIN
			gv_currency(currency.currency):=currency.currency_id;
		EXCEPTION
			WHEN OTHERS THEN
				NULL;
		END;
	END LOOP;

	--Category
	FOR category IN (SELECT category_name,category_id FROM t_inb_rate_category s)
	LOOP
		BEGIN
			gv_category(category.category_name):=category.category_id;
		EXCEPTION
			WHEN OTHERS THEN
				NULL;
		END;
	END LOOP;

	FOR carrier IN (SELECT carrier_code,carrier_id,mot_id,UPPER(carrier_name) carrier_name FROM t_carrier s WHERE s.inb_outb_id=1 AND active_status='Y')
	LOOP
		BEGIN
			gv_carrier(carrier.mot_id||'#'||carrier.carrier_name):=carrier.carrier_id;
		EXCEPTION
			WHEN OTHERS THEN
				NULL;
		END;
	END LOOP;

    --Service_level
    FOR srvc_lvl IN (SELECT service_level_id, description FROM T_INB_SERVICE_LEVEL WHERE active_status='Y')
	LOOP
		BEGIN
			gv_srvclvl(UPPER(srvc_lvl.description)):=srvc_lvl.service_level_id;
		EXCEPTION
			WHEN OTHERS THEN
				NULL;
		END;
	END LOOP;

    --Service_type
    /*FOR srvc_type IN (SELECT service_type_id, service_type FROM t_inb_service_type WHERE active_status='Y')
	LOOP
		BEGIN
			gv_srvctype(UPPER(srvc_type.service_type)):=srvc_type.service_type_id;
		EXCEPTION
			WHEN OTHERS THEN
				NULL;
		END;
	END LOOP;*/

    --Country from location
    FOR loc IN (SELECT location_code,country_id FROM t_location_code)
	LOOP
		BEGIN
			gv_location_cntry(loc.location_code):=loc.country_id;
		EXCEPTION
			WHEN OTHERS THEN
				NULL;
		END;
	END LOOP;

	--Cost type ids
	FOR cost_type_ids IN (SELECT DISTINCT cost.cost_type_id,map.edi_cost_code
						  FROM   t_costtype cost,t_costcode_mapping map
						  WHERE  cost.cost_type_code = map.fip_cost_type_code)
	LOOP
		BEGIN
			gv_costtype_id(cost_type_ids.edi_cost_code):=cost_type_ids.cost_type_id;
		EXCEPTION
			WHEN OTHERS THEN
				NULL;
		END;
	END LOOP;

	FOR factory IN (SELECT factory_code,factory_id FROM t_factory WHERE status='Y')
	LOOP
		BEGIN
			gv_factory(factory.factory_code):=factory.factory_id;
		EXCEPTION
			WHEN OTHERS THEN
				NULL;
		END;

	END LOOP;

EXCEPTION
	WHEN OTHERS THEN
		NULL;
END sp_rates_master_data_setup;

PROCEDURE sp_keelvar_rates_cost_types_update
(
	pi_json_message_id 			IN		VARCHAR2,
	pi_batch_id					IN		VARCHAR2
)
IS
	lv_query					VARCHAR2(2000);
BEGIN
	FOR matrix_types IN (SELECT DISTINCT matrix_type,ship_type FROM t_inb_keelvar_rate_stg WHERE  json_message_id = pi_json_message_id AND batch_id=pi_batch_id AND status = gv_inprocess_status)
	LOOP
		BEGIN
			FOR cost_type_matrix_types IN (SELECT  column_name,cost_type_id,conditions,matrix_type
			                               FROM t_keelvar_rates_config WHERE matrix_type=matrix_types.matrix_type
										   AND  config_type='COSTTYPE' AND conditions IS NOT NULL )
			LOOP
				BEGIN
                lv_query:='UPDATE t_inb_keelvar_rate_stg SET '||cost_type_matrix_types.column_name||'='||cost_type_matrix_types.cost_type_id||' WHERE json_message_id = :1 AND batch_id=:2 AND status =:3  AND  '||cost_type_matrix_types.conditions||' AND matrix_type=:4';
                EXECUTE IMMEDIATE 	lv_query USING pi_json_message_id,pi_batch_id,gv_inprocess_status,cost_type_matrix_types.matrix_type;
					COMMIT;
				EXCEPTION
					WHEN OTHERS THEN
							-- log record into t_fia_error_log table for the failure records
						pkg_common_util.pr_error_log
						(
							p_event_id        => NULL,
							p_error_type      => pkg_common_util.v_technical_error,
							p_error_process   => pkg_common_util.v_inb_err_process_inld,
							p_log_level       => pkg_common_util.v_error_5,
							p_log_message     => 'Json Message id:'||pi_json_message_id||' - Matrix Type:'||matrix_types.matrix_type||' Error:'||DBMS_UTILITY.FORMAT_ERROR_BACKTRACE||'-'||SUBSTR(SQLERRM,1,200),--v_err_msg,
							p_created_by      => gv_interface_name
						);
				END;
				COMMIT;
			END LOOP;
		EXCEPTION
			WHEN OTHERS THEN
				NULL;
		END;
		COMMIT;
	END LOOP;

EXCEPTION
	WHEN OTHERS THEN
		pkg_common_util.pr_error_log
		(
			p_event_id        => NULL,
			p_error_type      => pkg_common_util.v_technical_error,
			p_error_process   => pkg_common_util.v_inb_err_process_inld,
			p_log_level       => pkg_common_util.v_error_5,
			p_log_message     => 'Json Message id:'||pi_json_message_id||' Cost type update Error:'||DBMS_UTILITY.FORMAT_ERROR_BACKTRACE||'-'||SUBSTR(SQLERRM,1,200),--v_err_msg,
			p_created_by      => gv_interface_name
		);
END sp_keelvar_rates_cost_types_update;

--This Procedure is used to check, No cost types are find for given Matrix type
PROCEDURE sp_keelvar_matrix_costtype_miss
(
	pi_json_message_id 			IN		VARCHAR2,
	pi_batch_id					IN		VARCHAR2
)
IS
	lv_query					VARCHAR2(2000);
BEGIN
	FOR matrix_types IN (SELECT DISTINCT matrix_type FROM t_inb_keelvar_rate_stg WHERE  json_message_id = pi_json_message_id AND batch_id=pi_batch_id AND status = gv_inprocess_status)
	LOOP
		BEGIN
			FOR cost_type_matrix_types IN (SELECT  conditions,message,matrix_type
			                               FROM t_keelvar_rates_config WHERE matrix_type=matrix_types.matrix_type
										   AND  config_type='NON_EXISTS')
			LOOP
				BEGIN
					lv_query:='UPDATE t_inb_keelvar_rate_stg SET status=CASE WHEN is_all_cost_types_dup=''Y'' THEN '||gv_duplicate_records||' ELSE :1 END,error_message=CASE WHEN is_all_cost_types_dup=''Y'' THEN ''All cost types having duplicate combinations'' ELSE error_message||:2 END WHERE json_message_id = :3 AND batch_id=:4 AND status =:5  AND  '||cost_type_matrix_types.conditions||' AND matrix_type=:6';
					EXECUTE IMMEDIATE 	lv_query USING gv_rates_miss_matrix,'Matrix should have atleast one cost type combination',pi_json_message_id,pi_batch_id,gv_inprocess_status,cost_type_matrix_types.matrix_type;
					COMMIT;

				EXCEPTION
					WHEN OTHERS THEN
						pkg_common_util.pr_error_log
						(
							p_event_id        => NULL,
							p_error_type      => pkg_common_util.v_technical_error,
							p_error_process   => pkg_common_util.v_inb_err_process_inld,
							p_log_level       => pkg_common_util.v_error_5,
							p_log_message     => 'Json Message id:'||pi_json_message_id||' - Matrix Type:'||matrix_types.matrix_type||' Cost type Missing Error:'||DBMS_UTILITY.FORMAT_ERROR_BACKTRACE||'-'||SUBSTR(SQLERRM,1,200),--v_err_msg,
							p_created_by      => gv_interface_name
						);
				END;
				COMMIT;
			END LOOP;
		EXCEPTION
			WHEN OTHERS THEN
				NULL;
		END;
		COMMIT;
	END LOOP;

EXCEPTION
	WHEN OTHERS THEN
		pkg_common_util.pr_error_log
		(
			p_event_id        => NULL,
			p_error_type      => pkg_common_util.v_technical_error,
			p_error_process   => pkg_common_util.v_inb_err_process_inld,
			p_log_level       => pkg_common_util.v_error_5,
			p_log_message     => 'Json Message id:'||pi_json_message_id||' Cost type Missing Error:'||DBMS_UTILITY.FORMAT_ERROR_BACKTRACE||'-'||SUBSTR(SQLERRM,1,200),--v_err_msg,
			p_created_by      => gv_interface_name
		);
END sp_keelvar_matrix_costtype_miss;

PROCEDURE sp_keelvar_rates_duplicate_check
(
	pi_json_message_id 			IN		VARCHAR2,
	pi_batch_id					IN		VARCHAR2
)
IS
	lv_query					VARCHAR2(2000);
    lv_ship_type_id             NUMBER;

	CURSOR cur_dup_rec IS
	SELECT rowid rowids,message_id,error_message FROM t_inb_keelvar_rate_stg WHERE 1=2;

	TYPE nt_dup_rec IS TABLE OF cur_dup_rec%ROWTYPE;
	nt_dup_rec_val				nt_dup_rec;

BEGIN

	FOR matrix_types IN (SELECT DISTINCT matrix_type FROM t_inb_keelvar_rate_stg WHERE  json_message_id = pi_json_message_id AND batch_id=pi_batch_id AND status = gv_inprocess_status)
	LOOP
		BEGIN
			FOR cost_type_matrix_types IN (SELECT  SHIPTYPE_CODE,conditions,message,cost_type_id,column_name,matrix_type
			                               FROM t_keelvar_rates_config WHERE matrix_type=matrix_types.matrix_type
										   AND  config_type='DUPLICATE_CHECK' AND conditions IS NOT NULL)
			LOOP
				BEGIN
					-- lv_query:='UPDATE t_inb_keelvar_rate_stg SET status=:1,error_message=:2
					           -- WHERE json_message_id = :3 AND batch_id=:4 AND status =:5  AND  '||cost_type_matrix_types.column_name||'=:6 AND
							   -- ROWID NOT IN ( SELECT MAX(ROWID) FROM t_inb_keelvar_rate_stg WHERE json_message_id = :7 AND batch_id=:8 AND status =:9
							                  -- AND '||cost_type_matrix_types.column_name||'=:10
							   -- GROUP BY '||cost_type_matrix_types.conditions||' )';
					-- EXECUTE IMMEDIATE 	lv_query USING gv_duplicate_records,'Duplicate Combination exists for cost type('||cost_type_matrix_types.cost_type_id||')',pi_json_message_id,pi_batch_id,gv_inprocess_status,
					                                   -- cost_type_matrix_types.cost_type_id,pi_json_message_id,pi_batch_id,gv_inprocess_status,cost_type_matrix_types.cost_type_id  ;

					-- lv_query:='UPDATE t_inb_keelvar_rate_stg SET '||cost_type_matrix_types.column_name||'=NULL,error_message_dup=error_message_dup||''|''||:2,is_all_cost_types_dup=''Y''
					           -- WHERE json_message_id = :3 AND batch_id=:4 AND status =:5  AND  '||cost_type_matrix_types.column_name||'=:6 AND
							   -- ROWID IN ( SELECT ROWIDS FROM
									     -- ( SELECT stg.rowid rowids,message_id, ROW_NUMBER() OVER (PARTITION BY '||cost_type_matrix_types.conditions||' ORDER BY message_id) rr
										   -- FROM t_inb_keelvar_rate_stg stg WHERE json_message_id = :7 AND batch_id=:8 AND status =:9
							                  -- AND '||cost_type_matrix_types.column_name||'=:10)
										 -- WHERE rr<>1 )';
					-- EXECUTE IMMEDIATE 	lv_query USING 'Duplicate Combination exists for cost type('||cost_type_matrix_types.cost_type_id||')',pi_json_message_id,pi_batch_id,gv_inprocess_status,
					                                   -- cost_type_matrix_types.cost_type_id,pi_json_message_id,pi_batch_id,gv_inprocess_status,cost_type_matrix_types.cost_type_id  ;
					-- COMMIT;


					-- lv_query:='UPDATE t_inb_keelvar_rate_stg stg SET
					-- '||cost_type_matrix_types.column_name||'=NULL,
					-- is_all_cost_types_dup=''Y'' ,
					-- error_message_dup=
					-- (
				  -- SELECT error_message_dup||''|''||max_message_id||''-''||:2
				  -- FROM
				  -- (
					-- SELECT rowids,message_id,max_message_id
					-- FROM
					-- (
					  -- SELECT stg.rowid rowids,message_id,
					  -- ROW_NUMBER() OVER (PARTITION BY '||cost_type_matrix_types.conditions||'
					  -- ORDER BY message_id) rr,
					  -- MIN(message_id) KEEP (DENSE_RANK FIRST ORDER BY message_id) OVER (PARTITION BY '||cost_type_matrix_types.conditions||') AS max_message_id
					  -- FROM t_inb_keelvar_rate_stg stg WHERE json_message_id = :3 AND batch_id=:4
					  -- AND status =:4
					  -- AND '||cost_type_matrix_types.column_name||'=:5
					  -- AND matrix_type=:14
					-- ) WHERE rr<>1
				  -- ) rr
				  -- WHERE rr.rowids=stg.rowid
				-- )
				-- WHERE EXISTS
				-- (
				  -- SELECT max_message_id
				  -- FROM
				  -- (
					-- SELECT rowids,message_id,max_message_id
					-- FROM
					-- (
					  -- SELECT stg.rowid rowids,message_id,
					  -- ROW_NUMBER() OVER (PARTITION BY '||cost_type_matrix_types.conditions||'
					  -- ORDER BY message_id) rr,
					  -- MIN(message_id) KEEP (DENSE_RANK FIRST ORDER BY message_id) OVER (PARTITION BY '||cost_type_matrix_types.conditions||') AS max_message_id
					  -- FROM t_inb_keelvar_rate_stg stg WHERE json_message_id = :6 AND batch_id=:7
					  -- AND status =:8
					  -- AND '||cost_type_matrix_types.column_name||'=:9
					  -- AND matrix_type=:15
					-- ) WHERE rr<>1
				  -- ) rr
				  -- WHERE rr.rowids=stg.rowid
				-- )  AND json_message_id = :10 AND batch_id=:11
					  -- AND status =:12
					  -- AND '||cost_type_matrix_types.column_name||'=:13
					  -- AND matrix_type=:16';

				-- EXECUTE IMMEDIATE 	lv_query USING 'Duplicate Combination exists for cost type('||cost_type_matrix_types.cost_type_id||')',pi_json_message_id,pi_batch_id,gv_inprocess_status,
							   -- cost_type_matrix_types.cost_type_id,cost_type_matrix_types.matrix_type,pi_json_message_id,pi_batch_id,gv_inprocess_status,cost_type_matrix_types.cost_type_id,cost_type_matrix_types.matrix_type,
						       -- pi_json_message_id,pi_batch_id,gv_inprocess_status,cost_type_matrix_types.cost_type_id,cost_type_matrix_types.matrix_type;


				-- COMMIT;

                lv_ship_type_id:=gv_shiptype_codes(UPPER(TRIM(cost_type_matrix_types.SHIPTYPE_CODE)));
                --Publish_flag check added as part of PRB0054761
                EXECUTE IMMEDIATE 'SELECT rowids,max_message_id,''|''||max_message_id||''-Duplicate Combination exists for cost type('||cost_type_matrix_types.cost_type_id||')''
				  FROM
				  (
					SELECT rowids,message_id,max_message_id
					FROM
					(
					  SELECT stg.rowid rowids,message_id,
					  ROW_NUMBER() OVER (PARTITION BY '||cost_type_matrix_types.conditions||'
					  ORDER BY message_id) rr,
					  MIN(message_id) KEEP (DENSE_RANK FIRST ORDER BY message_id) OVER (PARTITION BY '||cost_type_matrix_types.conditions||') AS max_message_id
					  FROM t_inb_keelvar_rate_stg stg WHERE json_message_id = :3 AND batch_id=:4
					  AND status =:4
					  AND '||cost_type_matrix_types.column_name||'=:5
					  AND matrix_type=:14 AND stg.shiptype_id = :15
                      AND (publish_flag is NULL OR publish_flag=''Y'')
					) WHERE rr<>1 ) ' BULK COLLECT INTO nt_dup_rec_val USING  pi_json_message_id,pi_batch_id,gv_inprocess_status,cost_type_matrix_types.cost_type_id,cost_type_matrix_types.matrix_type,lv_ship_type_id;

					IF nt_dup_rec_val IS NOT NULL THEN
						FORALL i IN nt_dup_rec_val.FIRST..nt_dup_rec_val.COUNT SAVE EXCEPTIONS
						EXECUTE IMMEDIATE 'UPDATE t_inb_keelvar_rate_stg SET is_all_cost_types_dup=''Y'','||cost_type_matrix_types.column_name||'=NULL,
						error_message_dup=error_message_dup||:1 WHERE rowid=:2'
						USING nt_dup_rec_val(i).error_message,nt_dup_rec_val(i).rowids;
						--'|'||nt_dup_rec_val(i).message_id||'-Duplicate Combination exists for cost type('||cost_type_matrix_types.cost_type_id||')',nt_dup_rec_val(i).rowids;
						COMMIT;

					END IF;

				EXCEPTION
					WHEN OTHERS THEN
						pkg_common_util.pr_error_log
						(
							p_event_id        => NULL,
							p_error_type      => pkg_common_util.v_technical_error,
							p_error_process   => pkg_common_util.v_inb_err_process_inld,
							p_log_level       => pkg_common_util.v_error_5,
							p_log_message     => 'Json Message id:'||pi_json_message_id||'- Matrix type:'||matrix_types.matrix_type||' Cost type Duplicate Error:'||DBMS_UTILITY.FORMAT_ERROR_BACKTRACE||'-'||SUBSTR(SQLERRM,1,200),--v_err_msg,
							p_created_by      => gv_interface_name
						);
				END;
				COMMIT;
			END LOOP;
		EXCEPTION
			WHEN OTHERS THEN
				NULL;
		END;
		COMMIT;
	END LOOP;

EXCEPTION
	WHEN OTHERS THEN
		pkg_common_util.pr_error_log
		(
			p_event_id        => NULL,
			p_error_type      => pkg_common_util.v_technical_error,
			p_error_process   => pkg_common_util.v_inb_err_process_inld,
			p_log_level       => pkg_common_util.v_error_5,
			p_log_message     => 'Json Message id:'||pi_json_message_id||' Cost type Duplicate Error:'||DBMS_UTILITY.FORMAT_ERROR_BACKTRACE||'-'||SUBSTR(SQLERRM,1,200),--v_err_msg,
			p_created_by      => gv_interface_name
		);
END	sp_keelvar_rates_duplicate_check;


PROCEDURE sp_keelvar_rates_mandatory_check
(
	pi_json_message_id 			IN		VARCHAR2,
	pi_batch_id					IN		VARCHAR2
)
IS
	lv_query					VARCHAR2(2000);

BEGIN

	FOR matrix_types IN (SELECT DISTINCT matrix_type FROM t_inb_keelvar_rate_stg WHERE  json_message_id = pi_json_message_id AND batch_id=pi_batch_id AND status = gv_inprocess_status)
	LOOP
		BEGIN
			FOR cost_type_matrix_types IN (SELECT  conditions,message,cost_type_id,column_name,matrix_type
			                               FROM t_keelvar_rates_config WHERE matrix_type=matrix_types.matrix_type
										   AND  config_type='MANDATORY' AND conditions IS NOT NULL )
			LOOP
				BEGIN

                  lv_query:='UPDATE t_inb_keelvar_rate_stg SET status=:1,error_message='||cost_type_matrix_types.message ||'
					           WHERE json_message_id = :3 AND batch_id=:4 AND status =:5  AND  '||cost_type_matrix_types.column_name||'=:6
                               AND '||cost_type_matrix_types.conditions||' AND matrix_type=:7';

                    EXECUTE IMMEDIATE 	lv_query  USING gv_mandatory_fields_failed,pi_json_message_id,pi_batch_id,gv_inprocess_status,
					                                   cost_type_matrix_types.cost_type_id,cost_type_matrix_types.matrix_type;

					COMMIT;
				EXCEPTION
					WHEN OTHERS THEN
						pkg_common_util.pr_error_log
						(
							p_event_id        => NULL,
							p_error_type      => pkg_common_util.v_technical_error,
							p_error_process   => pkg_common_util.v_inb_err_process_inld,
							p_log_level       => pkg_common_util.v_error_5,
							p_log_message     => 'Json Message id:'||pi_json_message_id||'- Matrix type:'||matrix_types.matrix_type||' Cost type'||cost_type_matrix_types.cost_type_id||' Mandatory Error:'||DBMS_UTILITY.FORMAT_ERROR_BACKTRACE||'-'||SUBSTR(SQLERRM,1,200),--v_err_msg,
							p_created_by      => gv_interface_name
						);
				END;
				COMMIT;
			END LOOP;
		EXCEPTION
			WHEN OTHERS THEN
				NULL;
		END;
		COMMIT;
	END LOOP;

EXCEPTION
	WHEN OTHERS THEN
		pkg_common_util.pr_error_log
		(
			p_event_id        => NULL,
			p_error_type      => pkg_common_util.v_technical_error,
			p_error_process   => pkg_common_util.v_inb_err_process_inld,
			p_log_level       => pkg_common_util.v_error_5,
			p_log_message     => 'Json Message id:'||pi_json_message_id||' Cost type Mandatory Error:'||DBMS_UTILITY.FORMAT_ERROR_BACKTRACE||'-'||SUBSTR(SQLERRM,1,200),--v_err_msg,
			p_created_by      => gv_interface_name
		);
END	sp_keelvar_rates_mandatory_check;


PROCEDURE sp_te_rates_nonzero_check
(
	pi_json_message_id 			IN		VARCHAR2,
	pi_batch_id					IN		VARCHAR2
)
IS
 CURSOR cur_0_unitrate_rec IS
	SELECT rowid rowids,message_id,lot_uuid,error_message  FROM t_inb_keelvar_rate_stg WHERE 1=2;

	TYPE nt_0_unitrate_rec IS TABLE OF cur_0_unitrate_rec%ROWTYPE;
	nt_0_unitrate_rec_val				nt_0_unitrate_rec;

	lv_query					VARCHAR2(2000);

BEGIN
	FOR matrix_types IN (SELECT DISTINCT matrix_type FROM t_inb_keelvar_rate_stg WHERE  json_message_id = pi_json_message_id AND batch_id=pi_batch_id AND status = gv_inprocess_status)
	LOOP
		BEGIN
			FOR cost_type_matrix_types IN (SELECT  conditions,message,cost_type_id,column_name,matrix_type
			                               FROM t_keelvar_rates_config WHERE matrix_type=matrix_types.matrix_type
										   AND  config_type='0_UNIT_RATE' AND conditions IS NOT NULL )
			LOOP
				BEGIN

                  ----AND  '||cost_type_matrix_types.column_name||'=:6

                 /* lv_query:='UPDATE t_inb_keelvar_rate_stg SET error_message= error_message|| '''||cost_type_matrix_types.message ||' for cost type' ||cost_type_matrix_types.cost_type_id||'''
					           WHERE json_message_id = :3 AND batch_id=:4 AND status =:5
                               AND '||cost_type_matrix_types.conditions||'
                               AND matrix_type=:7';

                               dbms_output.put_line('Checking for cost type :'||cost_type_matrix_types.cost_type_id);
                               dbms_output.put_line('Query :'||lv_query);
					EXECUTE IMMEDIATE 	lv_query  USING pi_json_message_id,pi_batch_id,gv_inprocess_status,
					                                  -- cost_type_matrix_types.cost_type_id,
                                                      cost_type_matrix_types.matrix_type;

					COMMIT;*/

        EXECUTE IMMEDIATE  'SELECT stg.rowid rowids,message_id,lot_uuid,'''||cost_type_matrix_types.message||'''
					  FROM t_inb_keelvar_rate_stg stg WHERE json_message_id = :1 AND batch_id=:2
					  AND status =:3
					  AND '||cost_type_matrix_types.conditions||'
					  AND matrix_type=:4 '
					 BULK COLLECT INTO nt_0_unitrate_rec_val USING  pi_json_message_id,pi_batch_id,gv_inprocess_status,cost_type_matrix_types.matrix_type;

					IF nt_0_unitrate_rec_val IS NOT NULL THEN
						FORALL i IN nt_0_unitrate_rec_val.FIRST..nt_0_unitrate_rec_val.COUNT SAVE EXCEPTIONS
						EXECUTE IMMEDIATE 'UPDATE t_inb_keelvar_rate_stg SET error_message=error_message||:1
                        WHERE rowid=:2'
						USING nt_0_unitrate_rec_val(i).error_message
                        ,nt_0_unitrate_rec_val(i).rowids;
                        --nt_0_unitrate_rec_val(i).error_message,--||' for cost type ' ||cost_type_matrix_types.cost_type_id,
                        --nt_0_unitrate_rec_val(i).rowids;
						--'|'||nt_o_unitrate_rec_val(i).message_id||'-Duplicate Combination exists for cost type('||cost_type_matrix_types.cost_type_id||')',nt_o_unitrate_rec_val(i).rowids;
						COMMIT;

					END IF;

				EXCEPTION
					WHEN OTHERS THEN
						pkg_common_util.pr_error_log
						(
							p_event_id        => NULL,
							p_error_type      => pkg_common_util.v_technical_error,
							p_error_process   => pkg_common_util.v_inb_err_process_inld,
							p_log_level       => pkg_common_util.v_error_5,
							p_log_message     => 'Json Message id:'||pi_json_message_id||'- Matrix type:'||matrix_types.matrix_type||' Cost type'||cost_type_matrix_types.cost_type_id||' 0 unit rate Error:'||DBMS_UTILITY.FORMAT_ERROR_BACKTRACE||'-'||SUBSTR(SQLERRM,1,200),--v_err_msg,
							p_created_by      => gv_interface_name
						);
				END;
				COMMIT;
			END LOOP;
		EXCEPTION
			WHEN OTHERS THEN
				NULL;
		END;
		COMMIT;
	END LOOP;

EXCEPTION
	WHEN OTHERS THEN
		pkg_common_util.pr_error_log
		(
			p_event_id        => NULL,
			p_error_type      => pkg_common_util.v_technical_error,
			p_error_process   => pkg_common_util.v_inb_err_process_inld,
			p_log_level       => pkg_common_util.v_error_5,
			p_log_message     => 'Json Message id:'||pi_json_message_id||' Cost type 0 unit rate Error:'||DBMS_UTILITY.FORMAT_ERROR_BACKTRACE||'-'||SUBSTR(SQLERRM,1,200),--v_err_msg,
			p_created_by      => gv_interface_name
		);
END	sp_te_rates_nonzero_check;


PROCEDURE sp_keelvar_rates_upload_main
IS
	lv_batch_id				VARCHAR2(30);
	lv_ship_mode_id			NUMBER;
	lv_shiptype_id			NUMBER;
	lv_carrier_id			NUMBER;
	lv_origin_cntry_id		NUMBER;
	lv_dest_cntry_id		NUMBER;
	lv_final_dest_cntry_id	NUMBER;
	lv_origin_port_id		NUMBER;
	lv_dest_port_id			NUMBER;
	lv_final_dest_port_id	NUMBER;
	lv_currency_id			NUMBER;
	lv_dest_currency_id		NUMBER;
	lv_origin_currency_id	NUMBER;
	lv_error_message		VARCHAR2(2000);
	lv_matrix_types			VARCHAR2(200);
	lv_status				NUMBER;
	lv_factory_id			NUMBER;
	lv_mcc_hub_id			NUMBER;
	lv_air_matrix			VARCHAR2(500):='|AF_Origin|AF_Origin_ADHOC|AF_OC|AF_OC_ADHOC|AF_P2P|AF_P2P_ADHOC|AF_COMBINED_V2|AF_COMBINED_V2_ADHOC|';
	lv_batch_event_id  		NUMBER:= sq_event_id.NEXTVAL;
	lv_batch_proc_name		VARCHAR2(30):='sp_keelvar_rates_upload_main';
	lv_looping_cnt			NUMBER:=0;
	lv_procesing_message	VARCHAR2(200);
	TYPE nt_assoc_seq_steps	IS TABLE OF NUMBER INDEX BY VARCHAR2(30);
	nt_assoc_seq_steps_val				nt_assoc_seq_steps;
	lv_count				NUMBER;
	lv_carrier_name			VARCHAR2(100);
	lv_cost_logic_miss		NUMBER;
	lv_factory_location_id	NUMBER;
    lv_hub_1_city_id        NUMBER;
    lv_service_level_id     NUMBER; --GLC250
    lv_dest_railramp_cntry_id NUMBER; --GLC250
    lv_dest_railramp_port_id NUMBER; --GLC250
    lv_service_type_id      NUMBER; --GLC250
    lv_2020_matrices         VARCHAR2(400) := 'OF_FCL_2020,OF_FCL_ORIGIN_2020,RAIL_2020,OF_LCL_MCC_2020,OF_LCL_EXP_2020,OF_FCL_EXP_2020,OF_FCL_2020_ADHOC,OF_FCL_EXP_2020_ADHOC,OF_FCL_ORIGIN_2020_ADHOC,OF_LCL_EXP_2020_ADHOC,OF_LCL_MCC_2020_ADHOC,RAIL_2020_ADHOC,OF_FCL_EXP_2022,OF_FCL_EXP_2022_ADHOC,OF_LCL_MCC_EXP_2022,OF_LCL_MCC_EXP_2022_ADHOC'; --GLC250 /* Added new matrix for FIPINB 972 changes*/
BEGIN

	nt_assoc_seq_steps_val('IDS_POPULATION')	:=sq_event_id.NEXTVAL;
	nt_assoc_seq_steps_val('VALIDATION_STEPS')	:=sq_event_id.NEXTVAL;
	nt_assoc_seq_steps_val('RATES')				:=sq_event_id.NEXTVAL;

	pkg_common_util.pr_event_log
	(
		p_event_id          => lv_batch_event_id,
		p_process_id        => gv_process_id,
		p_proc_name         => lv_batch_proc_name,
		p_no_of_rec_proce   => gv_count,
		p_status            => pkg_common_util.v_status_start,
		p_process_name      => 'sp_keelvar_rates_upload_main'
	);
	dbms_output.put_line('sp_keelvar_rates_upload_main');

	BEGIN
		SELECT key_value INTO gv_dd_countries
		FROM t_fia_config s
		WHERE  s.key_id=112;
	EXCEPTION
		WHEN OTHERS THEN
			NULL;
	END;

	pkg_common_util.pr_event_log
	(
		p_event_id          => nt_assoc_seq_steps_val('IDS_POPULATION'),
		p_process_id        => gv_process_id,
		p_proc_name         => lv_batch_proc_name,
		p_no_of_rec_proce   => gv_count,
		p_status            => pkg_common_util.v_status_start,
		p_error_message		=> 'IDS Population:',
		p_process_name      => 'IDS_POPULATION'
	);

for rec in (select event_name,bidder_name,status,message_id from t_inb_keelvar_rate_stg WHERE  status = gv_loading_status)
LOOP
		BEGIN
        update t_inb_keelvar_rate_stg set carrier=rec.bidder_name where message_id=rec.message_id and carrier is null;
        commit;
        update t_inb_keelvar_rate_stg st set (matrix_type,SHIP_MODE,SHIP_TYPE,last_modified_by)=
                 (select distinct matrix_type,SHIP_MODE,SHIP_TYPE,'Keelvar' from t_keelvar_event_matrix t where st.event_name =t.event_name )
        where message_id=rec.message_id and status=gv_loading_status;
        commit;
        update t_inb_keelvar_rate_stg set status=gv_mandatory_fields_failed ,last_modified_by='Keelvar',error_message='Provide event name in Config table'
        where matrix_type is null and  message_id=rec.message_id and status=gv_loading_status;
        commit;
        END;
END LOOP;

	lv_batch_id:=TO_CHAR(SYSTIMESTAMP,'YYYYMMDDHH24MISSFF6');
	--UPDATE THEN
	UPDATE t_inb_keelvar_rate_stg
	SET 	status = gv_inprocess_status ,
			batch_id = lv_batch_id,
			error_message =null,
			ship_mode_id= NULL,
			shiptype_id= NULL,
			origin_port_id= NULL,
			origin_cntry_id= NULL,
			hub_id= NULL,
			final_dest_port_id= NULL,
			final_dest_cntry_id= NULL,
			factory_id= NULL,
			dest_port_id= NULL,
			dest_currency_id= NULL,
			dest_cntry_id= NULL,
			currency_id= NULL,
			cost_type_id_truck_20= NULL,
			cost_type_id_rail_20= NULL,
			cost_type_id_9= NULL,
			--cost_type_id_6= NULL,
			cost_type_id_54= NULL,
			cost_type_id_53= NULL,
			cost_type_id_5= NULL,
			cost_type_id_49= NULL,
			cost_type_id_48= NULL,
			cost_type_id_41= NULL,
			cost_type_id_40= NULL,
			cost_type_id_4= NULL,
			cost_type_id_37= NULL,
			cost_type_id_31= NULL,
			cost_type_id_30= NULL,
			cost_type_id_3= NULL,
			cost_type_id_29= NULL,
			cost_type_id_28= NULL,
			cost_type_id_27= NULL,
			cost_type_id_250= NULL,
			cost_type_id_253= NULL,
			cost_type_id_252= NULL,
			cost_type_id_251= NULL,
			cost_type_id_249= NULL,
			cost_type_id_245= NULL,
			cost_type_id_243= NULL,
			cost_type_id_242= NULL,
			cost_type_id_20= NULL,
			cost_type_id_2= NULL,
			cost_type_id_182= NULL,
			cost_type_id_181= NULL,
			cost_type_id_180= NULL,
			cost_type_id_18= NULL,
			cost_type_id_179= NULL,
			cost_type_id_178= NULL,
			cost_type_id_177= NULL,
			cost_type_id_176= NULL,
			cost_type_id_175= NULL,
			cost_type_id_174= NULL,
			cost_type_id_173= NULL,
			cost_type_id_172= NULL,
			cost_type_id_171= NULL,
			cost_type_id_170= NULL,
			cost_type_id_168= NULL,
			cost_type_id_166= NULL,
			cost_type_id_16= NULL,
			cost_type_id_156= NULL,
			cost_type_id_15= NULL,
			cost_type_id_145= NULL,
			cost_type_id_144= NULL,
			cost_type_id_143= NULL,
			cost_type_id_142= NULL,
			cost_type_id_141= NULL,
			cost_type_id_140= NULL,
			cost_type_id_14= NULL,
			cost_type_id_139= NULL,
			cost_type_id_134= NULL,
			cost_type_id_13= NULL,
			cost_type_id_122= NULL,
			cost_type_id_12= NULL,
			cost_type_id_11= NULL,
			cost_type_id_103= NULL,
			cost_type_id_1= NULL,
			carrier_id= NULL,
			currency = CASE WHEN matrix_type IN ('AF_Origin','AF_Origin_ADHOC','OF_FCL_Origin','OF_FCL_Origin_ADHOC','OF_LCL_Origin2','OF_LCL_Origin2_ADHOC','OF_FCL_LCL_Origin3','OF_FCL_LCL_Origin3_AHDOC') THEN origin_currency ELSE currency END,
			error_message_dup= NULL,
			cost_type_id_264=NULL,
			cost_type_id_265=NULL,
			cost_type_id_266=NULL,
			--Sea air data will populate under air columns only due this we are manually moving the data
			--PRB0053404
			saf_mincost_6015	= CASE WHEN SHIP_MODE ='SEAAIR' THEN af_mincost_4015 ELSE NULL END,
			saf_cost_6015       = CASE WHEN SHIP_MODE ='SEAAIR' THEN af_cost_4015 ELSE NULL END ,
			saf_cost_6016		= CASE WHEN SHIP_MODE ='SEAAIR' THEN af_cost_4016 ELSE NULL END ,
			saf_cost_6017		= CASE WHEN SHIP_MODE ='SEAAIR' THEN af_cost_4017 ELSE NULL END ,
			saf_all_in			= CASE WHEN SHIP_MODE ='SEAAIR' THEN af_all_in ELSE NULL END ,
			origin_currency_id	=NULL,
			factory_location_id =NULL,
			cost_type_id_258	=NULL,
			cost_type_id_260	=NULL,
			cost_type_id_23		=CASE WHEN matrix_type in ('OF_FCL_DnD','OF_FCL_DnD_ADHOC') THEN 23 END,
            COST_TYPE_ID_209    =NULL,
            COST_TYPE_ID_210    =NULL,
            COST_TYPE_ID_211    =NULL,
            COST_TYPE_ID_212    =NULL,
            COST_TYPE_ID_213    =NULL,
            COST_TYPE_ID_214    =NULL,
            COST_TYPE_ID_215    =NULL,
            COST_TYPE_ID_217    =NULL,
            COST_TYPE_ID_218    =NULL,
            COST_TYPE_ID_219    =NULL,
            COST_TYPE_ID_220    =NULL,
            COST_TYPE_ID_221    =NULL,
            COST_TYPE_ID_222    =NULL,
            COST_TYPE_ID_254    = NULL,
            final_dest_cntry    = final_dest_cntry
           -- OF_COST_1119        = NULL --Temporarily added as part of RFC 173. Should be removed once configuration is done in TIBCO
           -- As the issue #INC6456744 commenting below and added final_dest_cntry as final_dest_cntry only
           -- final_dest_cntry = CASE WHEN matrix_type in ('OF_LCL_EXP_2020','OF_LCL_EXP_2020_ADHOC','OF_FCL_EXP_2020','OF_FCL_EXP_2020_ADHOC')
                      --       THEN origin_cntry ELSE final_dest_cntry END

	WHERE  status = gv_loading_status;
	COMMIT;

	--master data setup
	sp_rates_master_data_setup;

dbms_output.put_line('After call sp_rates_master_data_setup');
	--List of All Matrix types
	BEGIN
		SELECT ','||UPPER(conditions)||',' INTO lv_matrix_types
		FROM t_keelvar_rates_config WHERE config_type='MATRIX_TYPES';
	EXCEPTION
		WHEN OTHERS THEN
			NULL;
	END;

	--Mandatory Fields Checking
	FOR mandatory_fields IN (SELECT te.rowid rowids,matrix_type,ship_mode,ship_type,carrier,origin_cntry,
    origin_port_adi,dest_cntry,dest_port_adi,final_dest_cntry,final_dest_port_adi,currency,dest_currency,start_date,end_date,message_id,json_message_id,factory_code
									,mcc_hub,lot_uuid,NVL(publish_flag,'Y') publish_flag,
									origin_currency,factory_location_code,hub_1_city_code,service_level,dest_railramp_cntry,dest_railramp_port_adi,dest_railramp_port_car, service_type, shipping_mode,
                                    origin_port_car,final_dest_port_car,dest_port_car
							 FROM t_inb_keelvar_rate_stg te WHERE  status = gv_inprocess_status AND batch_id = lv_batch_id)
	LOOP
		BEGIN
			lv_ship_mode_id			:=NULL;
			lv_shiptype_id			:=NULL;
			lv_carrier_id			:=NULL;
			lv_origin_cntry_id		:=NULL;
			lv_dest_cntry_id		:=NULL;
			lv_final_dest_cntry_id	:=NULL;
			lv_origin_port_id		:=NULL;
			lv_dest_port_id			:=NULL;
			lv_final_dest_port_id	:=NULL;
			lv_currency_id			:=NULL;
			lv_dest_currency_id		:=NULL;
			lv_error_message		:=NULL;
			lv_factory_id			:=NULL;
			lv_looping_cnt:=lv_looping_cnt+1;
			lv_carrier_name			:=NULL;
			lv_mcc_hub_id			:=NULL;
			lv_origin_currency_id	:=NULL;
			lv_factory_location_id	:=NULL;
            lv_hub_1_city_id        :=NULL;
            lv_service_level_id     :=NULL;
            lv_dest_railramp_cntry_id :=NULL;
            lv_dest_railramp_port_id :=NULL;
            lv_service_type_id      :=NULL;

			IF MOD(lv_looping_cnt,100)=0 THEN
				lv_procesing_message:='IDS Population-->Processed Records:'||lv_looping_cnt||' Out of '||gv_count;
				pkg_common_util.pr_event_log
				(
					p_event_id          => nt_assoc_seq_steps_val('IDS_POPULATION'),
					p_process_id        => gv_process_id,
					p_proc_name         => lv_batch_proc_name,
					p_no_of_rec_proce   => gv_count,
					p_status            => 'Inprocess',
					p_error_message		=> lv_procesing_message,
					p_process_name      => 'IDS_POPULATION'
				);
			END IF;

			IF mandatory_fields.lot_uuid IS NULL THEN
				lv_error_message:='Bid Id should not empty|';
			END IF;

			IF NVL(mandatory_fields.publish_flag,'-') NOT IN ('Y','N') THEN
				lv_error_message:=lv_error_message||'| Provide Valid Publish Flag (Y/N)';
			END IF;

			IF INSTR(lv_matrix_types,UPPER(TRIM(','||mandatory_fields.matrix_type||',')))=0 THEN
				lv_error_message:=lv_error_message||'|Provide Valid Matrix types';
			END IF;

            --GLC250
            IF (INSTR(lv_2020_matrices,mandatory_fields.matrix_type)= 0 AND INSTR(UPPER(mandatory_fields.matrix_type),'ORIGIN')=0)
            AND mandatory_fields.ship_mode='Ocean' and mandatory_fields.ship_type in ('FCL','LCL','MCC') AND mandatory_fields.end_date>=pkg_common_util.v_start_date_new_ocean_tender THEN
                 lv_error_message:=lv_error_message||'| End date for matrix '||mandatory_fields.matrix_type||' should not be greater than 30-JUN-2020';
			END IF;

             IF INSTR(lv_2020_matrices,mandatory_fields.matrix_type)> 0 AND mandatory_fields.ship_mode='Ocean' and mandatory_fields.ship_type in ('FCL','LCL','MCC') AND mandatory_fields.start_date<pkg_common_util.v_start_date_new_ocean_tender THEN
                 lv_error_message:=lv_error_message||'| Start date for matrix '||mandatory_fields.matrix_type||' should not be less than 01-JUL-2020';
			END IF;

			--Shipmode
			--change here
			BEGIN
				/*
				IF INSTR(lv_air_matrix,'|'||mandatory_fields.matrix_type||'|')>0 THEN
					lv_ship_mode_id:=3;--Air
				ELSE
					lv_ship_mode_id:=gv_shipmode(UPPER(mandatory_fields.ship_mode));
				END IF;
				*/
				lv_ship_mode_id:=gv_shipmode(UPPER(mandatory_fields.ship_mode));
			EXCEPTION
				WHEN OTHERS THEN
					lv_error_message:=lv_error_message||'|Provide Valid Ship mode';
			END;

			--Ship type
			--If ship mode is SeaAir then also marked shiptype as NAN
			BEGIN
				IF INSTR(lv_air_matrix,'|'||mandatory_fields.matrix_type||'|')>0 OR lv_ship_mode_id=6 THEN
					lv_shiptype_id:=11;
				ELSIF mandatory_fields.matrix_type in ('OF_FCL_LCL_Origin3','OF_FCL_LCL_Origin3_ADHOC') AND lv_ship_mode_id=2 THEN
					lv_shiptype_id:=NULL;
                ELSIF mandatory_fields.matrix_type in ('OF_LCL_MCC_EXP_2022','OF_LCL_MCC_EXP_2022_ADHOC') AND mandatory_fields.shipping_mode ='LCL' THEN
                    lv_shiptype_id:=7;
                ELSIF mandatory_fields.matrix_type in ('OF_LCL_MCC_EXP_2022','OF_LCL_MCC_EXP_2022_ADHOC') AND mandatory_fields.shipping_mode ='LCL MCC' THEN
                    lv_shiptype_id:=8;
				ELSE
					lv_shiptype_id:=gv_shiptype_codes(UPPER(TRIM(mandatory_fields.ship_type)));
				END IF;
			EXCEPTION
				WHEN OTHERS THEN
					lv_error_message:=lv_error_message||'|Provide Valid Shiptype';
			END;

			--Carrier Mapping
			BEGIN
				EXECUTE IMMEDIATE 'SELECT UPPER(fip_carrier_name) FROM t_te_rates_carrier_mapping WHERE TRIM(UPPER(te_carrier_name))=:1' INTO lv_carrier_name USING TRIM(UPPER(mandatory_fields.carrier));
			EXCEPTION
				WHEN OTHERS THEN
					lv_carrier_name:=TRIM(UPPER(mandatory_fields.carrier));
			END;

			--Carrier check
			BEGIN
				lv_carrier_id:=gv_carrier(lv_ship_mode_id||'#'||lv_carrier_name);
			EXCEPTION
				WHEN OTHERS THEN
                    IF lv_ship_mode_id IS NOT NULL THEN
                        lv_error_message:=lv_error_message||'|Provide Valid Carrier';
                    END IF;
			END;

			IF mandatory_fields.start_date IS NULL OR mandatory_fields.end_date IS NULL THEN
				lv_error_message:=lv_error_message||'|Start date or End date should not empty';
			END IF;

			IF mandatory_fields.start_date > mandatory_fields.end_date THEN
				lv_error_message:=lv_error_message||'|Start date should not greater than End date';
			END IF;

			--Currency check
			BEGIN
				lv_currency_id:=gv_currency(UPPER(TRIM(mandatory_fields.currency)));
			EXCEPTION
				WHEN OTHERS THEN
					NULL;
			END;

			--Dest currency check
			BEGIN
				lv_dest_currency_id:=gv_currency(UPPER(TRIM(mandatory_fields.dest_currency)));
			EXCEPTION
				WHEN OTHERS THEN
					NULL;
			END;

			--Origin currency check
			BEGIN
				lv_origin_currency_id:=gv_currency(UPPER(TRIM(mandatory_fields.origin_currency)));
			EXCEPTION
				WHEN OTHERS THEN
					NULL;
			END;

			--Origin Country
			BEGIN
				lv_origin_cntry_id:=gv_country_codes(UPPER(TRIM(mandatory_fields.origin_cntry)));
			EXCEPTION
				WHEN OTHERS THEN
					NULL;
			END;

			--Destination country
			BEGIN
				lv_dest_cntry_id:=gv_country_codes(UPPER(TRIM(mandatory_fields.dest_cntry)));
			EXCEPTION
				WHEN OTHERS THEN
					NULL;
			END;

			--Final dest cntry
			BEGIN
				lv_final_dest_cntry_id:=gv_country_codes(UPPER(TRIM(mandatory_fields.final_dest_cntry)));
			EXCEPTION
				WHEN OTHERS THEN
					NULL;
			END;

	/*		--Origin Port Adi
			BEGIN
				lv_origin_port_id:=gv_location_codes(UPPER(TRIM(mandatory_fields.origin_port_adi)));
			EXCEPTION
				WHEN OTHERS THEN
					NULL;
			END;

			--Dest Port Adi
			BEGIN
				lv_dest_port_id:=gv_location_codes(UPPER(TRIM(mandatory_fields.dest_port_adi)));
			EXCEPTION
				WHEN OTHERS THEN
					NULL;
			END;

			--Final Dest Port Adi
			BEGIN
				lv_final_dest_port_id:=gv_location_codes(UPPER(TRIM(mandatory_fields.final_dest_port_adi)));
			EXCEPTION
				WHEN OTHERS THEN
					NULL;
			END;*/
            --Origin Port Car
			BEGIN
				lv_origin_port_id:=gv_location_codes(UPPER(TRIM(mandatory_fields.origin_port_car)));
			EXCEPTION
				WHEN OTHERS THEN
					NULL;
			END;

			--Dest Port Car
			BEGIN
				lv_dest_port_id:=gv_location_codes(UPPER(TRIM(mandatory_fields.dest_port_car)));
			EXCEPTION
				WHEN OTHERS THEN
					NULL;
			END;

			--Final Dest Port Car
			BEGIN
				lv_final_dest_port_id:=gv_location_codes(UPPER(TRIM(mandatory_fields.final_dest_port_car)));
			EXCEPTION
				WHEN OTHERS THEN
					NULL;
			END;

			--Factory location id
			BEGIN
				lv_factory_location_id:=gv_location_codes(UPPER(TRIM(mandatory_fields.factory_location_code)));
			EXCEPTION
				WHEN OTHERS THEN
					NULL;
			END;

			BEGIN
				lv_factory_id:=gv_factory(UPPER(TRIM(mandatory_fields.factory_code)));
			EXCEPTION
				WHEN OTHERS THEN
					NULL;
			END;

			--Hub id
			BEGIN
				lv_mcc_hub_id:=gv_location_codes(UPPER(TRIM(mandatory_fields.mcc_hub)));
			EXCEPTION
				WHEN OTHERS THEN
					NULL;
			END;

            --hub_1_city_id
            BEGIN
				lv_hub_1_city_id:=gv_location_codes(UPPER(TRIM(mandatory_fields.hub_1_city_code)));
			EXCEPTION
				WHEN OTHERS THEN
					NULL;
			END;

            --Service_level_id
            BEGIN
				lv_service_level_id:=gv_srvclvl(UPPER(mandatory_fields.service_level));
			EXCEPTION
				WHEN OTHERS THEN
					NULL;
			END;

            --Service_type_id
            BEGIN
				--lv_service_type_id:=gv_srvctype(UPPER(mandatory_fields.service_type));
                SELECT service_type_id INTO lv_service_type_id FROM t_inb_service_type
                WHERE INSTR(','||UPPER(te_mapping)||',',','||UPPER(mandatory_fields.service_type)||',')>0;
			EXCEPTION
				WHEN OTHERS THEN
					NULL;
			END;

          /*  --Dest_Railramp_cntry_id
            BEGIN
				lv_dest_railramp_cntry_id:=gv_location_cntry(UPPER(TRIM(mandatory_fields.dest_railramp_port_adi)));
			EXCEPTION
				WHEN OTHERS THEN
					NULL;
			END;

            --Dest_Railramp_port_id
            BEGIN
				lv_dest_railramp_port_id:=gv_location_codes(UPPER(TRIM(mandatory_fields.dest_railramp_port_adi)));
			EXCEPTION
				WHEN OTHERS THEN
					NULL;
			END;*/
               --Dest_Railramp_cntry_id
            BEGIN
				lv_dest_railramp_cntry_id:=gv_location_cntry(UPPER(TRIM(mandatory_fields.dest_railramp_port_car)));
			EXCEPTION
				WHEN OTHERS THEN
					NULL;
			END;

            --Dest_Railramp_port_id
            BEGIN
				lv_dest_railramp_port_id:=gv_location_codes(UPPER(TRIM(mandatory_fields.dest_railramp_port_car)));
			EXCEPTION
				WHEN OTHERS THEN
					NULL;
			END;
--dbms_output.put_line('gv_inprocess_status'||gv_inprocess_status);
			EXECUTE IMMEDIATE 'UPDATE t_inb_keelvar_rate_stg SET carrier_id=:1,shiptype_id=:2,ship_mode_id=:3,origin_cntry_id=:4,dest_cntry_id=:5,final_dest_cntry_id=:6,origin_port_id=:7,dest_port_id=:8,
                                      final_dest_port_id=:9,currency_id=:10,dest_currency_id=:11,
									  error_message=:12,status=:13,factory_id=:15,hub_id=:16,factory_location_id=:17,origin_currency_id=:18, hub_1_city_id=:19, service_level_id=:20, dest_railramp_cntry_id=:21, dest_railramp_port_id=:22, SERVICE_TYPE_ID=:23
							   WHERE rowid=:14' USING lv_carrier_id,lv_shiptype_id,lv_ship_mode_id,lv_origin_cntry_id,lv_dest_cntry_id,lv_final_dest_cntry_id,
							                     lv_origin_port_id, lv_dest_port_id ,lv_final_dest_port_id  ,lv_currency_id,lv_dest_currency_id,
												 LTRIM(lv_error_message,'|'),CASE WHEN lv_error_message IS NOT NULL THEN gv_mandatory_fields_failed ELSE gv_inprocess_status END,
												 lv_factory_id,lv_mcc_hub_id,lv_factory_location_id,lv_origin_currency_id,lv_hub_1_city_id,
                                                 lv_service_level_id,
                                                 lv_dest_railramp_cntry_id,lv_dest_railramp_port_id,lv_service_type_id,
												 mandatory_fields.rowids;

			COMMIT;

		EXCEPTION
			WHEN OTHERS THEN
				pkg_common_util.pr_error_log
				(
					p_event_id        => nt_assoc_seq_steps_val('IDS_POPULATION'),
					p_error_type      => pkg_common_util.v_technical_error,
					p_error_process   => pkg_common_util.v_inb_err_process_inld,
					p_log_level       => pkg_common_util.v_error_5,
					p_log_message     => 'Json Message id:'||mandatory_fields.json_message_id||' -- Message id:'||mandatory_fields.message_id||' Cost type Mandatory Check Error:'||DBMS_UTILITY.FORMAT_ERROR_BACKTRACE||'-'||SUBSTR(SQLERRM,1,200),--v_err_msg,
					p_created_by      => gv_interface_name
				);
				UPDATE t_inb_keelvar_rate_stg SET status=gv_mandatory_fields_failed,last_modified_by='Keelvar',error_message='Problem During Mandatory Fields Checking' WHERE rowid=mandatory_fields.rowids;
				COMMIT;
		END;
	END LOOP;

	pkg_common_util.pr_event_log
	(
		p_event_id          => nt_assoc_seq_steps_val('IDS_POPULATION'),
		p_process_id        => gv_process_id,
		p_proc_name         => lv_batch_proc_name,
		p_no_of_rec_proce   => gv_count,
		p_status            => pkg_common_util.v_status_end,
		p_error_message		=> NULL,
		p_process_name      => 'IDS_POPULATION'
	);

	pkg_common_util.pr_event_log
	(
		p_event_id          => nt_assoc_seq_steps_val('VALIDATION_STEPS'),
		p_process_id        => gv_process_id,
		p_proc_name         => lv_batch_proc_name,
		p_no_of_rec_proce   => NULL,
		p_status            => 'Started',
		p_error_message		=> 'Validation Steps--> 1 out of 4 Steps completed and '||lv_looping_cnt||' Out of '||lv_count||' JSON Message ids completed',
		p_process_name      => 'VALIDATION_STEPS'
	);

	lv_looping_cnt:=0;
	lv_procesing_message:=NULL;

	SELECT COUNT(DISTINCT json_message_id) INTO lv_count
	FROM t_inb_keelvar_rate_stg WHERE status = gv_inprocess_status;

    --dbms_output.put_line('1. DnD Grouping ');
	--DND Rates grouping ....
	UPDATE t_inb_keelvar_rate_stg stg
	SET stg.dd_group_id=
	(
		SELECT g_id
		FROM
		(
			SELECT rowid rowids,CARRIER, DEST_CNTRY, DEST_PORT_CAR,START_DATE,END_DATE,
			DENSE_RANK() OVER (ORDER BY json_message_id,  CARRIER, DEST_CNTRY, DEST_PORT_CAR,START_DATE,END_DATE) g_id
			FROM   t_inb_keelvar_rate_stg
			WHERE matrix_type in ('OF_FCL_DnD','OF_FCL_DnD_ADHOC') AND status=gv_inprocess_status
			AND batch_id = lv_batch_id
		) g WHERE g.rowids=stg.rowid
	)
	WHERE EXISTS
	(
		SELECT g_id
		FROM
		(
			SELECT rowid rowids,CARRIER, DEST_CNTRY, DEST_PORT_CAR,START_DATE,END_DATE,
			DENSE_RANK() OVER (ORDER BY json_message_id,  CARRIER, DEST_CNTRY, DEST_PORT_CAR,START_DATE,END_DATE) g_id
			FROM   t_inb_keelvar_rate_stg
			WHERE matrix_type in ('OF_FCL_DnD','OF_FCL_DnD_ADHOC') AND status=gv_inprocess_status
			AND batch_id = lv_batch_id
		) g WHERE g.rowids=stg.rowid
	);
	COMMIT;

	FOR batch_process IN (SELECT DISTINCT json_message_id,batch_id FROM t_inb_keelvar_rate_stg WHERE status = gv_inprocess_status)
	LOOP
		BEGIN
        --dbms_output.put_line('2. Validation ');
			lv_looping_cnt:=lv_looping_cnt+1;
			--updating cost types based on keys
			sp_keelvar_rates_cost_types_update(batch_process.json_message_id,batch_process.batch_id);
			pkg_common_util.pr_event_log
			(
				p_event_id          => nt_assoc_seq_steps_val('VALIDATION_STEPS'),
				p_process_id        => gv_process_id,
				p_proc_name         => lv_batch_proc_name,
				p_no_of_rec_proce   => NULL,
				p_status            => 'Inprocess',
				p_error_message		=> 'Validation Steps--> 1 out of 4 Steps completed and '||lv_looping_cnt||' Out of '||lv_count||' JSON Message ids completed',
				p_process_name      => 'VALIDATION_STEPS'
			);

			--Update Non US related data of Matrix FCL BID SHEET 2018	OF_FCL
			UPDATE t_inb_keelvar_rate_stg SET cost_type_id_14=NULL
			WHERE json_message_id=batch_process.json_message_id AND batch_id=batch_process.batch_id
				  AND NVL(dest_cntry,'-')<>'US' AND matrix_type IN ('OF_FCL','OF_FCL_ADHOC','OF_FCLv2','OF_FCLv2_ADHOC');
			COMMIT;

			--For US Destination country exists then no need to load rest of cost types of particular line
			UPDATE t_inb_keelvar_rate_stg SET cost_type_id_13=NULL,cost_type_id_15=NULL,cost_type_id_truck_20=NULL,cost_type_id_rail_20=NULL
			WHERE json_message_id=batch_process.json_message_id AND batch_id=batch_process.batch_id
				  AND dest_cntry='US' AND matrix_type IN ('OF_FCL','OF_FCL_ADHOC','OF_FCLv2','OF_FCLv2_ADHOC');
			COMMIT;

			--If matrix type is 'OF_FCLv2' and ship mode is RAIL then dont consider all values....
			UPDATE t_inb_keelvar_rate_stg SET cost_type_id_13=NULL,cost_type_id_15=NULL,cost_type_id_truck_20=NULL,cost_type_id_rail_20=NULL,
			cost_type_id_14=NULL,cost_type_id_2=NULL,cost_type_id_31=NULL,cost_type_id_249=NULL
			WHERE json_message_id=batch_process.json_message_id AND batch_id=batch_process.batch_id
				  AND matrix_type IN ('OF_FCLv2','OF_FCLv2_ADHOC')
				  AND ship_mode_id=5;

			UPDATE t_inb_keelvar_rate_stg SET cost_type_id_258=NULL,cost_type_id_260=NULL
			WHERE json_message_id=batch_process.json_message_id AND batch_id=batch_process.batch_id
				  AND matrix_type IN ('OF_FCLv2','OF_FCLv2_ADHOC')
				  AND ship_mode_id=1;

			--If matrix type AF_P2P and ship mode 3 then no need to load SeaAir rates if exists and vice versa
			UPDATE t_inb_keelvar_rate_stg SET  COST_TYPE_ID_264 =NULL, COST_TYPE_ID_265 =NULL, COST_TYPE_ID_266=NULL
			WHERE matrix_type in ('AF_P2P','AF_P2P_ADHOC') AND ship_mode_id=3
				  AND json_message_id=batch_process.json_message_id AND batch_id=batch_process.batch_id;

			UPDATE t_inb_keelvar_rate_stg SET COST_TYPE_ID_180=NULL, COST_TYPE_ID_181=NULL, COST_TYPE_ID_182=NULL
			WHERE matrix_type in ('AF_P2P','AF_P2P_ADHOC') AND ship_mode_id=6
				  AND json_message_id=batch_process.json_message_id AND batch_id=batch_process.batch_id;
			/*
			--For US LCL OF charges are converted to All charges
			UPDATE t_inb_keelvar_rate_stg SET cost_type_id_13=NULL
			WHERE json_message_id=batch_process.json_message_id AND batch_id=batch_process.batch_id
				  AND NVL(dest_cntry,'-')='US' AND matrix_type='OF_LCL';
			COMMIT;

			--For Non US LCL OF charges are no need to convert to All charges
			UPDATE t_inb_keelvar_rate_stg SET cost_type_id_14=NULL
			WHERE json_message_id=batch_process.json_message_id AND batch_id=batch_process.batch_id
				  AND NVL(dest_cntry,'-')<>'US' AND matrix_type='OF_LCL';
			COMMIT;
			*/

			--change here
			--nullify if there is anyother costtypes related to seafright.....


			--mandatory fields checking

			sp_keelvar_rates_mandatory_check(batch_process.json_message_id,batch_process.batch_id);
			pkg_common_util.pr_event_log
			(
				p_event_id          => nt_assoc_seq_steps_val('VALIDATION_STEPS'),
				p_process_id        => gv_process_id,
				p_proc_name         => lv_batch_proc_name,
				p_no_of_rec_proce   => NULL,
				p_status            => 'Inprocess',
				p_error_message		=> 'Validation Steps--> 2 out of 4 Steps completed and '||lv_looping_cnt||' Out of '||lv_count||' JSON Message ids completed',
				p_process_name      => 'VALIDATION_STEPS'
			);

            sp_te_rates_nonzero_check(batch_process.json_message_id,batch_process.batch_id);
			pkg_common_util.pr_event_log
			(
				p_event_id          => nt_assoc_seq_steps_val('VALIDATION_STEPS'),
				p_process_id        => gv_process_id,
				p_proc_name         => lv_batch_proc_name,
				p_no_of_rec_proce   => NULL,
				p_status            => 'Inprocess',
				p_error_message		=> 'Validation Steps--> 2 out of 4 Steps completed and '||lv_looping_cnt||' Out of '||lv_count||' JSON Message ids completed',
				p_process_name      => 'VALIDATION_STEPS'
			);

			--Duplicate combination existing for cost type
			sp_keelvar_rates_duplicate_check(batch_process.json_message_id,batch_process.batch_id);
			pkg_common_util.pr_event_log
			(
				p_event_id          => nt_assoc_seq_steps_val('VALIDATION_STEPS'),
				p_process_id        => gv_process_id,
				p_proc_name         => lv_batch_proc_name,
				p_no_of_rec_proce   => NULL,
				p_status            => 'Inprocess',
				p_error_message		=> 'Validation Steps--> 3 out of 4 Steps completed and '||lv_looping_cnt||' Out of '||lv_count||' JSON Message ids completed',
				p_process_name      => 'VALIDATION_STEPS'
			);

			--update the cost types missed for matrix
			sp_keelvar_matrix_costtype_miss(batch_process.json_message_id,batch_process.batch_id);
			pkg_common_util.pr_event_log
			(
				p_event_id          => nt_assoc_seq_steps_val('VALIDATION_STEPS'),
				p_process_id        => gv_process_id,
				p_proc_name         => lv_batch_proc_name,
				p_no_of_rec_proce   => NULL,
				p_status            => 'Inprocess',
				p_error_message		=> 'Validation Steps--> 4 out of 4 Steps completed and '||lv_looping_cnt||' Out of '||lv_count||' Json Message ids completed',
				p_process_name      => 'VALIDATION_STEPS'
			);
			--DD Checking...
			--dbms_output.put_line('Processing...'||batch_process.json_message_id);
			sp_dd_rates_checking(batch_process.json_message_id,batch_process.batch_id);

		EXCEPTION
			WHEN OTHERS THEN
				pkg_common_util.pr_error_log
				(
					p_event_id        => NULL,
					p_error_type      => pkg_common_util.v_technical_error,
					p_error_process   => pkg_common_util.v_inb_err_process_inld,
					p_log_level       => pkg_common_util.v_error_5,
					p_log_message     => 'Json Message id:'||batch_process.json_message_id||' -- Batch id:'||batch_process.batch_id||' Cost type initital steps Check Error:'||DBMS_UTILITY.FORMAT_ERROR_BACKTRACE||'-'||SUBSTR(SQLERRM,1,200),--v_err_msg,
					p_created_by      => gv_interface_name
				);
		END;
	END LOOP;

	pkg_common_util.pr_event_log
	(
		p_event_id          => nt_assoc_seq_steps_val('VALIDATION_STEPS'),
		p_process_id        => gv_process_id,
		p_proc_name         => lv_batch_proc_name,
		p_no_of_rec_proce   => NULL,
		p_status            => pkg_common_util.v_status_end,
		p_error_message		=> NULL,
		p_process_name      => 'VALIDATION_STEPS'
	);

	lv_looping_cnt:=0;

	pkg_common_util.pr_event_log
	(
		p_event_id          => nt_assoc_seq_steps_val('RATES'),
		p_process_id        => gv_process_id,
		p_proc_name         => lv_batch_proc_name,
		p_no_of_rec_proce   => gv_count,
		p_status            => 'Inprocess',
		p_error_message		=> 'Rates Processing:',
		p_process_name      => 'RATES'
	);

	SELECT COUNT(1) INTO lv_count FROM t_inb_keelvar_rate_stg s WHERE status = gv_inprocess_status AND batch_id = lv_batch_id;
	--dbms_output.put_line('total processing:'||lv_count);
	--Rates checking
	FOR rates IN (SELECT s.*,s.rowid rowids FROM t_inb_keelvar_rate_stg s WHERE status = gv_inprocess_status AND batch_id = lv_batch_id)
	LOOP
		BEGIN
				lv_error_message:=NULL;
				lv_looping_cnt:=lv_looping_cnt+1;
			IF MOD(lv_looping_cnt,100)=0 THEN
				lv_procesing_message:='Rates Processing:-->Processed Records:'||lv_looping_cnt||' Out of '||lv_count;
				pkg_common_util.pr_event_log
				(
					p_event_id          => nt_assoc_seq_steps_val('RATES'),
					p_process_id        => gv_process_id,
					p_proc_name         => lv_batch_proc_name,
					p_no_of_rec_proce   => lv_count,
					p_status            => 'Inprocess',
					p_error_message		=> lv_procesing_message,
					p_process_name      => 'RATES'
				);
			END IF;

			--D and D rates having multiple rows and we will insert only one rate
			IF ((rates.matrix_type in ('OF_FCL_DnD','OF_FCL_DnD_ADHOC') AND rates.dnd_sequence=1) OR rates.matrix_type not in ('OF_FCL_DnD','OF_FCL_DnD_ADHOC')) THEN
				--dbms_output.put_line(' ok :'||rates.message_id);
                --dbms_output.put_line('1341 - Rates exists or not check');
				lv_status:=fn_rates_exists_or_not
				(
					pi_json_message_id	=> rates.json_message_id,
					pi_message_id		=> rates.message_id,
					pi_matrix_type		=> rates.matrix_type,
					pi_batch_id			=> rates.batch_id,
					pi_ship_mode_id		=> rates.ship_mode_id,
					po_error_message	=> lv_error_message,
					pi_publish_flag		=> rates.publish_flag,
					pi_dd_grouping_id	=> rates.dd_group_id,
                    pi_start_date       => rates.start_date,
                    pi_end_date         => rates.end_date
				);
				dbms_output.put_line(' ok1 :'||lv_status);
				IF lv_status<>0 THEN
					IF rates.matrix_type in ('OF_FCL_DnD','OF_FCL_DnD_ADHOC') THEN
						UPDATE t_inb_keelvar_rate_stg SET status = gv_rates_insert_problem,error_message=lv_error_message
						WHERE  status = gv_inprocess_status AND batch_id = lv_batch_id AND json_message_id=rates.json_message_id
								AND dd_group_id=rates.dd_group_id;
					ELSE
						UPDATE t_inb_keelvar_rate_stg SET status = gv_rates_insert_problem,error_message=lv_error_message
						WHERE  status = gv_inprocess_status AND batch_id = lv_batch_id AND json_message_id=rates.json_message_id
								AND message_id=rates.message_id;
					END IF;
					COMMIT;
				END IF;
			END IF;

		EXCEPTION
			WHEN OTHERS THEN
				pkg_common_util.pr_error_log
				(
					p_event_id        => nt_assoc_seq_steps_val('RATES'),
					p_error_type      => pkg_common_util.v_technical_error,
					p_error_process   => pkg_common_util.v_inb_err_process_inld,
					p_log_level       => pkg_common_util.v_error_5,
					p_log_message     => 'Json Message id:'||rates.json_message_id||' -- Message id:'||rates.message_id||' Cost type rates insertion steps Check Error:'||DBMS_UTILITY.FORMAT_ERROR_BACKTRACE||'-'||SUBSTR(SQLERRM,1,200),--v_err_msg,
					p_created_by      => gv_interface_name
				);
				UPDATE t_inb_keelvar_rate_stg SET status=gv_rates_insert_problem,error_message='Problem During Rates Process' WHERE
				rowid=rates.rowids;
				COMMIT;

		END;

		--EXECUTE IMMEDIATE 'SELECT COUNT(1) FROM t_inb_rates s where s.message_id=:1' INTO lv_cost_logic_miss USING rates.message_id;

		UPDATE t_inb_keelvar_rate_stg SET status = gv_success,last_modified_by='Keelvar'--CASE WHEN lv_cost_logic_miss=0 THEN gv_rates_cost_logic_miss ELSE gv_success END--,
								     --error_message=CASE WHEN lv_cost_logic_miss=0 THEN 'One of the cost type insertion logic is not defined' END
		WHERE  rowid=rates.rowids AND status = gv_inprocess_status AND batch_id = lv_batch_id ;
		COMMIT;
	END LOOP;

	UPDATE t_inb_rates s SET s.origin_country_id = (SELECT country_id FROM t_location_code WHERE location_id=port_loading_id) WHERE port_loading_id IS NOT NULL AND origin_country_id IS NULL;
	UPDATE t_inb_rates s SET s.discharge_country_id = (SELECT country_id FROM t_location_code WHERE location_id=discharge_port_id) WHERE discharge_port_id IS NOT NULL AND discharge_country_id IS NULL;
	UPDATE t_inb_rates s SET s.final_dest_country_id = (SELECT country_id FROM t_location_code WHERE location_id=final_dest_id) WHERE final_dest_id IS NOT NULL AND final_dest_country_id IS NULL;
	UPDATE t_inb_rates s SET s.origin_factory_country_id = (SELECT country_id FROM t_location_code WHERE location_id=origin_factory_port_id) WHERE origin_factory_port_id IS NOT NULL AND  origin_factory_country_id IS NULL;
	COMMIT;


	--Mail Sending
	sp_mail_sending(pi_batch_id		=>lv_batch_id);

	pkg_common_util.pr_event_log
	(
		p_event_id          => nt_assoc_seq_steps_val('RATES'),
		p_process_id        => gv_process_id,
		p_proc_name         => lv_batch_proc_name,
		p_no_of_rec_proce   => lv_count,
		p_status            => pkg_common_util.v_status_end,
		p_error_message		=> NULL,
		p_process_name      => 'RATES'
	);

	pkg_common_util.pr_event_log
	(
		p_event_id          => lv_batch_event_id,
		p_process_id        => gv_process_id,
		p_proc_name         => lv_batch_proc_name,
		p_no_of_rec_proce   => gv_count,
		p_status            => pkg_common_util.v_status_end,
		p_error_message		=> NULL,
		p_process_name      => 'sp_keelvar_rates_upload_main'
	);

EXCEPTION
	WHEN OTHERS THEN
		pkg_common_util.pr_event_log
		(
			p_event_id          => lv_batch_event_id,
			p_process_id        => gv_process_id,
			p_proc_name         => lv_batch_proc_name,
			p_no_of_rec_proce   => gv_count,
			p_status            => 'Error',
			p_error_message		=> DBMS_UTILITY.FORMAT_ERROR_BACKTRACE||'-'||SUBSTR(SQLERRM,1,200),
			p_process_name      => 'sp_keelvar_rates_upload_main'
		);
END sp_keelvar_rates_upload_main;


PROCEDURE sp_keelvar_rates_upload_controller
IS
	lv_batch_proc_name			VARCHAR2(50);
	lv_batch_event_id			NUMBER;
	lv_status_flag				VARCHAR2(2);
	lv_enable_flag				VARCHAR2(2);
	lv_count					NUMBER;
BEGIN
    lv_batch_proc_name :='sp_keelvar_rates_upload_controller';
    lv_batch_event_id  := sq_event_id.NEXTVAL;
    gv_process_id      := sq_job_id.NEXTVAL;
    gv_count:=NULL;
	-- Get the status
    lv_status_flag := pkg_common_util.fn_check_job (gv_job_id);

	-- Get the enable flag
	lv_enable_flag := pkg_common_util.fn_enable_flag (gv_job_id);
   -- dbms_output.put_line('sp_keelvar_rates_upload_controller gv_job_id 1'||gv_job_id);
    -- update t_inb_keelvar_rate_stg with mtrix type from config table
  /*  dbms_output.put_line('sp_keelvar_rates_upload_controller 2');
    update t_inb_keelvar_rate_stg a set a.matrix_type= (select distinct b.matrix_type from t_keelvar_rates_config b where a.event_name=b.event_name and b.matrix_type is not null);
	commit;

    dbms_output.put_line('sp_keelvar_rates_upload_controller');
    update t_inb_keelvar_rate_stg a set ship_mode=substr(shipping_mode,1,instr(shipping_mode,' ',1,1)-1),
    ship_type=substr(shipping_mode,instr(shipping_mode,' ',1,1)+1,length(shipping_mode)-length(substr(shipping_mode,1,instr(shipping_mode,' ',1,1))));
    commit;*/
  /*  update t_inb_keelvar_rate_stg set carrier=bidder_name where carrier is null;
    commit;
    update t_inb_keelvar_rate_stg st set (matrix_type,SHIP_MODE,SHIP_TYPE)=
(select matrix_type,SHIP_MODE,SHIP_TYPE from t_keelvar_event_matrix t where st.event_name =t.event_name)
where status=gv_loading_status;
commit;*/
    IF lv_enable_flag = pkg_common_util.v_y_status THEN
		IF lv_status_flag = pkg_common_util.v_n_status THEN
			--This will mark the job status to Y before start
			pkg_common_util.pr_update_start_t_job(gv_job_id,pkg_common_util.v_y_status);

			SELECT COUNT(1) INTO lv_count
			FROM  t_inb_keelvar_rate_stg
			WHERE status = gv_loading_status;
			--dbms_output.put_line('lv_count:'||lv_count);

			IF lv_count = 0 THEN
				-- if no invoice available to process, log the event in t_fia_event_log table
				pkg_common_util.pr_event_log
				(
					p_event_id          => lv_batch_event_id,
					p_process_id        => gv_process_id,
					p_proc_name         => lv_batch_proc_name,
					p_no_of_rec_proce   => 0,
					p_status            => pkg_common_util.v_no_records_to_process,
					p_process_name      => gv_interface_name
				);
			ELSE
				-- log event into t_fia_event_log table with Started status
				gv_count:=	lv_count;
				pkg_common_util.pr_event_log
				(
					p_event_id          => lv_batch_event_id,
					p_process_id        => gv_process_id,
					p_proc_name         => lv_batch_proc_name,
					p_no_of_rec_proce   => lv_count,
					p_status            => pkg_common_util.v_status_start,
					p_error_message		=> NULL,
					p_process_name      => gv_interface_name
				);

			-- calling to micro strategy procedure
			sp_keelvar_rates_upload_main;
			END IF;

			--This will mark the job status to N, once the loading is completed
			pkg_common_util.pr_update_t_job(gv_job_id,pkg_common_util.v_n_status);
		ELSE
		--This will log in the event log that the job is already running
			pkg_common_util.pr_event_log
			(
				p_event_id          => lv_batch_event_id,
				p_process_id        => gv_process_id,
				p_proc_name         => lv_batch_proc_name,
				p_no_of_rec_proce   => 0,
				p_status            => pkg_common_util.v_status_running,
				p_process_name      => gv_interface_name
			);
		END IF;
	ELSE
		-- if job enable flag is N this will log in the t_fia_event_log table that the job is disabled
		pkg_common_util.pr_event_log
		(
			p_event_id          => lv_batch_event_id,
			p_process_id        => gv_process_id,
			p_proc_name         => lv_batch_proc_name,
			p_no_of_rec_proce   => 0,
			p_status            => pkg_common_util.v_status_job_disabled,
			p_process_name      => gv_interface_name
		);
	END IF;

	--Mail notification is required or not

    --Revalidating invoices based on the rates
    pr_revalidate_invoice_batch;

	-- log event into t_fia_event_log table with Completed status
	pkg_common_util.pr_event_log
	(
		p_event_id          => lv_batch_event_id,
		p_process_id        => gv_process_id,
		p_proc_name         => lv_batch_proc_name,
		p_no_of_rec_proce   => lv_count,
		p_status            => pkg_common_util.v_status_end,
		p_error_message		=> NULL,
		p_process_name      => gv_interface_name
	);



EXCEPTION
	WHEN OTHERS THEN
	-- log record into t_fia_error_log table for the failure records
	pkg_common_util.pr_error_log
	(
		p_event_id        => lv_batch_event_id,
		p_error_type      => pkg_common_util.v_technical_error,
		p_error_process   => pkg_common_util.v_inb_err_process_inld,
		p_log_level       => pkg_common_util.v_error_5,
		p_log_message     => DBMS_UTILITY.FORMAT_ERROR_BACKTRACE||'-'||SUBSTR(SQLERRM,1,200),--v_err_msg,
		p_created_by      => gv_interface_name
	);
	-- update current status back to N, when there is an exception during the loading
	pkg_common_util.pr_update_t_job(gv_job_id,pkg_common_util.v_n_status);
END sp_keelvar_rates_upload_controller;


FUNCTION fn_rates_exists_or_not
(
	pi_json_message_id				IN VARCHAR2,
	pi_message_id					IN VARCHAR2,
	pi_matrix_type					IN VARCHAR2,
	pi_batch_id						IN VARCHAR2,
	pi_ship_mode_id					IN NUMBER,
	po_error_message				OUT VARCHAR2,
	pi_publish_flag					IN 	VARCHAR2,
	pi_dd_grouping_id				IN  NUMBER,
    pi_start_date                   IN DATE,
    pi_end_date                     IN DATE
) RETURN NUMBER
IS
	lv_count						NUMBER;
	lv_rates_seq						NUMBER;
	lv_last_modified_by					VARCHAR2(200):='Keelvar';
	lv_unit_type						VARCHAR2(30);
    lv_unit_type_flag					NUMBER := 0;
	lv_sql_query					VARCHAR2(6000);
	lv_air_matrix					VARCHAR2(500):='|AF_Origin|AF_Origin_ADHOC|AF_OC|AF_OC_ADHOC|AF_P2P|AF_P2P_ADHOC|AF_COMBINED_V2|AF_COMBINED_V2_ADHOC|';
	TYPE nt_assoc_rates IS TABLE OF VARCHAR2(100) INDEX BY VARCHAR2(100);
	nt_assoc_rates_air						nt_assoc_rates;

	TYPE nt_existing_rates IS TABLE OF NUMBER;
	nt_existing_rates_val					nt_existing_rates;
	lv_error_message					VARCHAR2(200);
	lv_air_check						NUMBER;
	lv_rate_caregory					NUMBER;
	lv_ship_type_id						NUMBER;
    lv_hub_city_id  NUMBER; --RFC 167
	main_prst_for_adhoc_mtrx    EXCEPTION; --RFC 168
    lv_exiting_adhoc_rate_msg          VARCHAR2(200) :=NULL; --RFC 168
    lv_ext_adhoc_new_adhoc           VARCHAR2(200); --RFC 168
    nt_existing_rates_val_adhoc   nt_existing_rates; --RFC 168
    lv_2020_matrices                 VARCHAR2(400) := 'OF_FCL_2020,OF_FCL_ORIGIN_2020,RAIL_2020,OF_LCL_MCC_2020,OF_LCL_EXP_2020,OF_FCL_EXP_2020,OF_FCL_2020_ADHOC,OF_FCL_EXP_2020_ADHOC,OF_FCL_ORIGIN_2020_ADHOC,OF_LCL_EXP_2020_ADHOC,OF_LCL_MCC_2020_ADHOC,RAIL_2020_ADHOC,OF_FCL_EXP_2022,OF_FCL_EXP_2022_ADHOC,OF_LCL_MCC_EXP_2022'; --GLC250 /* Added new matrix for FIPINB 972 changes*/
    v_status_stg    NUMBER;
BEGIN
	FOR rates_check IN (SELECT * FROM t_keelvar_rates_config WHERE matrix_type=pi_matrix_type AND config_type='RATES_CHECK' AND conditions IS NOT NULL)
	LOOP
		--dbms_output.put_line('message id:'||pi_message_id);
		lv_rates_seq:=NULL;
		BEGIN
			lv_unit_type:=NULL;

			EXECUTE IMMEDIATE 'SELECT COUNT(1) FROM t_inb_keelvar_rate_stg WHERE message_id=:1 AND status=:2 AND '||rates_check.column_name||'=:3'
			INTO lv_count USING pi_message_id,gv_inprocess_status,rates_check.cost_type_id;

            dbms_output.put_line('Log Count: '||lv_count||'MSG ID: '||pi_message_id||'-status-'||gv_inprocess_status||'-Matrix type-'||pi_matrix_type||'-CosttypeID-'||rates_check.cost_type_id);

			IF lv_count <> 0 THEN
			lv_count:=NULL;
			lv_rates_seq:=NULL;
			nt_existing_rates_val:=NULL;
            nt_existing_rates_val_adhoc :=NULL;
			lv_rate_caregory:=NULL;

			--Finding Rate category of cost type
			BEGIN
				EXECUTE IMMEDIATE 'SELECT category_id FROM t_costtype WHERE cost_type_id=:1' INTO lv_rate_caregory USING rates_check.cost_type_id;

			EXCEPTION
				WHEN OTHERS THEN
					NULL;
			END;


			--N Means in-activate the records
			--Consider SeaAir records as well
			--Consider Rail records as well
           IF pi_publish_flag ='N' THEN
           -- dbms_output.put_line('1668'||rates_check.conditions||'ship:'||pi_ship_mode_id);
				IF rates_check.conditions IS NOT NULL THEN
            --    dbms_output.put_line('1670');
					IF INSTR(lv_air_matrix,'|'||rates_check.matrix_type||'|')>0 OR pi_ship_mode_id = 6  OR pi_ship_mode_id = 2 THEN

                        IF
                            pi_ship_mode_id = 2
                            THEN lv_ship_type_id:= CASE WHEN rates_check.shiptype_code='LTL' THEN 10 ELSE 9 END; --RFC 167
						ELSE
							lv_ship_type_id:=11;
						END IF;
						BEGIN
							--PRB0047987
							lv_air_check:=nt_assoc_rates_air(pi_json_message_id||'#'||lv_rate_caregory);
						EXCEPTION
							WHEN OTHERS THEN
							--For Air
							-- lv_rate_caregory:=CASE WHEN rates_check.cost_type_id IN (176,174,179,175,178,177) THEN 54
												   -- WHEN rates_check.cost_type_id IN (166,168,172,170,173,171,254,251,252,253) THEN 55
												   -- WHEN rates_check.cost_type_id IN (180,181,182) THEN 53 END;

							EXECUTE IMMEDIATE 'SELECT DISTINCT rates.rates_id
											   FROM   t_inb_rates rates,
													  t_inb_keelvar_rate_stg stg
											   WHERE  stg.json_message_id=:1
													  AND stg.message_id=:2
													  AND stg.carrier_id=rates.carrier_id
													  AND rates.shiptype_id=CASE WHEN rates.ship_mode_id =2 THEN rates.shiptype_id ELSE :3 END
													  AND rates.active_status=''Y''
													  AND status =:5 AND batch_id=:6
													  AND '||rates_check.conditions||'
													  AND rate_category_id ='||lv_rate_caregory||'
													   AND
													  (
															(rates.start_date  BETWEEN stg.START_DATE and stg.END_DATE)
															OR
															( rates.end_date  BETWEEN stg.START_DATE and stg.END_DATE)
															OR
															( stg.start_date  BETWEEN rates.START_DATE and rates.END_DATE)
															OR
															( stg.end_date  BETWEEN rates.START_DATE and rates.END_DATE)
														) AND rates.te_bid_id=stg.event_uuid||stg.bidder_uuid||stg.lot_uuid ' BULK COLLECT INTO nt_existing_rates_val USING pi_json_message_id,pi_message_id,lv_ship_type_id,gv_inprocess_status, pi_batch_id;
						--dbms_output.put_line('1726 2nt_existing_rates_val');
                        END;

                    ELSE
                   -- dbms_output.put_line('Ocean stmt');
                   -- dbms_output.put_line(pi_json_message_id||','||pi_message_id||','||rates_check.cost_type_id||','||rates_check.cost_type_id||','||gv_inprocess_status||','||pi_batch_id);
					--dbms_output.put_line('rates_check.column_name:'||rates_check.column_name||','||rates_check.conditions);
                    --For Ocean
						EXECUTE IMMEDIATE 'SELECT DISTINCT rates_id
										   FROM   t_inb_rates rates,
												  t_inb_keelvar_rate_stg stg
										   WHERE  stg.json_message_id=:1
												  AND stg.message_id=:2
												  AND stg.carrier_id=rates.carrier_id
												  AND '||rates_check.column_name||'=:3
												  AND rates.cost_type_id=:4
												  AND rates.active_status=''Y''
												  AND status =:5 AND batch_id=:6
												  AND rates.shiptype_id=CASE WHEN '''||rates_check.matrix_type||'''=''OF_FCL_LCL_Origin3'' AND '''||rates_check.shiptype_code||'''=''FCL'' THEN 6
													  WHEN '''||rates_check.matrix_type||'''=''OF_FCL_LCL_Origin3'' AND '''||rates_check.shiptype_code||'''=''LCL''	THEN 7 ELSE stg.shiptype_id END
												  AND '||rates_check.conditions||'
												   AND
												  (
														(rates.start_date  BETWEEN stg.START_DATE and stg.END_DATE)
														OR
														( rates.end_date  BETWEEN stg.START_DATE and stg.END_DATE)
														OR
														( stg.start_date  BETWEEN rates.START_DATE and rates.END_DATE)
														OR
														( stg.end_date  BETWEEN rates.START_DATE and rates.END_DATE)

													) AND rates.te_bid_id=stg.event_uuid||stg.bidder_uuid||stg.lot_uuid ' BULK COLLECT INTO nt_existing_rates_val USING pi_json_message_id,pi_message_id,rates_check.cost_type_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id;
					END IF;
				END IF;
				--If record already exists
               -- dbms_output.put_line('update aleady oaded data as N:');
               IF nt_existing_rates_val IS NOT NULL THEN
					IF nt_existing_rates_val.COUNT<>0 THEN
                        FORALL i IN nt_existing_rates_val.FIRST..nt_existing_rates_val.COUNT
                        execute immediate 'dbms_output.put_line(''1703 ::: rates_id = ''||:1)' using nt_existing_rates_val(i);
						--Inactivate rates
						FORALL i IN nt_existing_rates_val.FIRST..nt_existing_rates_val.COUNT
                        UPDATE t_inb_rates SET active_status='N',notes=notes||' Inactive as part of Keelvar Upload-'||pi_message_id,last_modified_by='Keelvar',modification_date=SYSDATE where rates_id=nt_existing_rates_val(i);


						--Inactive rates details
						FORALL i IN nt_existing_rates_val.FIRST..nt_existing_rates_val.COUNT
						UPDATE t_inb_rates_details SET active_status='N',last_modified_by='Keelvar',modification_date=SYSDATE where rates_id=nt_existing_rates_val(i);

					END IF;
				END IF;

			ELSE
				IF rates_check.conditions IS NOT NULL THEN
                    IF INSTR(lv_air_matrix,'|'||rates_check.matrix_type||'|')>0
                    OR pi_ship_mode_id = 6  OR  pi_ship_mode_id = 2  THEN
						IF pi_ship_mode_id = 5 THEN
							lv_ship_type_id:=6;
                         ELSIF
                            pi_ship_mode_id = 2
                            THEN lv_ship_type_id:= CASE WHEN rates_check.shiptype_code='LTL' THEN 10 ELSE 9 END; --RFC 167
						ELSE
							lv_ship_type_id:=11;
						END IF;
						BEGIN
							--PRB0047987
							lv_air_check:=nt_assoc_rates_air(pi_json_message_id||'#'||lv_rate_caregory);
						EXCEPTION
							WHEN OTHERS THEN
                          --  dbms_output.put_line('Error '||dbms_utility.format_error_backtrace||sqlerrm);
								-- lv_rate_caregory:=CASE WHEN rates_check.cost_type_id IN (176,174,179,175,178,177) THEN 54
													   -- WHEN rates_check.cost_type_id IN (166,168,172,170,173,171,254,251,252,253) THEN 55
													   -- WHEN rates_check.cost_type_id IN (180,181,182) THEN 53 END;
							--For Air
                            IF INSTR(rates_check.matrix_type,'ADHOC') = 0 --RFC 168
                            THEN
							EXECUTE IMMEDIATE 'SELECT DISTINCT rates.rates_id
											   FROM   t_inb_rates rates,
													  t_inb_keelvar_rate_stg stg
											   WHERE  stg.json_message_id=:1
													  AND stg.message_id=:2
													  AND stg.carrier_id=rates.carrier_id
													  AND rates.shiptype_id=CASE WHEN rates.ship_mode_id =:7 THEN rates.shiptype_id ELSE :3 END
													  AND rates.active_status=''Y''
													  AND status =:5 AND batch_id=:6
													  AND '||rates_check.conditions||'
													  AND rate_category_id = '||lv_rate_caregory||'
													   AND
													  (
															(rates.start_date  BETWEEN stg.START_DATE and stg.END_DATE)
															OR
															( rates.end_date  BETWEEN stg.START_DATE and stg.END_DATE)
															OR
															( stg.start_date  BETWEEN rates.START_DATE and rates.END_DATE)
															OR
															( stg.end_date  BETWEEN rates.START_DATE and rates.END_DATE)
														) ' BULK COLLECT INTO nt_existing_rates_val USING pi_json_message_id,pi_message_id,pi_ship_mode_id,lv_ship_type_id,gv_inprocess_status, pi_batch_id;

                           --RFC 168 starts
                           ELSE
                            EXECUTE IMMEDIATE 'SELECT DISTINCT rates.rates_id
											   FROM   t_inb_rates rates,
													  t_inb_keelvar_rate_stg stg
											   WHERE  stg.json_message_id=:1
													  AND stg.message_id=:2
													  AND stg.carrier_id=rates.carrier_id
													  AND rates.shiptype_id=CASE WHEN rates.ship_mode_id =:7 THEN rates.shiptype_id ELSE :3 END
													  AND rates.active_status=''Y''
													  AND status =:5 AND batch_id=:6
													  AND '||rates_check.conditions||'
													  AND rate_category_id = '||lv_rate_caregory||'
													   AND
													  (
															(rates.start_date  BETWEEN stg.START_DATE and stg.END_DATE)
															OR
															( rates.end_date  BETWEEN stg.START_DATE and stg.END_DATE)
															OR
															( stg.start_date  BETWEEN rates.START_DATE and rates.END_DATE)
															OR
															( stg.end_date  BETWEEN rates.START_DATE and rates.END_DATE)
														) --AND NVL(rates.matrix_type,''MAIN'') = ''MAIN''
                                                        '
                                                        BULK COLLECT INTO nt_existing_rates_val
                                                        USING pi_json_message_id,pi_message_id,pi_ship_mode_id,lv_ship_type_id,gv_inprocess_status, pi_batch_id;

                                                IF nt_existing_rates_val IS NOT NULL
											    THEN
                                                      IF nt_existing_rates_val.COUNT<>0 THEN
                                                        FOR i IN nt_existing_rates_val.FIRST..nt_existing_rates_val.COUNT
                                                        LOOP
                                                        EXECUTE IMMEDIATE 'SELECT NVL(matrix_type,''MAIN'') FROM t_inb_rates WHERE RATES_ID = :1'
                                                        INTO lv_ext_adhoc_new_adhoc USING nt_existing_rates_val(i);
                                                        END LOOP;
                                                          IF lv_ext_adhoc_new_adhoc = 'MAIN' THEN
                                                          RAISE main_prst_for_adhoc_mtrx;
                                                          END IF;

                                                ELSE
                                                      EXECUTE IMMEDIATE 'SELECT DISTINCT rates.rates_id
											             FROM   t_inb_rates rates,
													     t_inb_keelvar_rate_stg stg
											          WHERE  stg.json_message_id=:1
													     AND stg.message_id=:2
													     AND stg.carrier_id=rates.carrier_id
													     AND rates.shiptype_id=CASE WHEN rates.ship_mode_id =:7 THEN rates.shiptype_id ELSE :3 END
													     AND rates.active_status=''Y''
													     AND status =:5 AND batch_id=:6
													     AND '||rates_check.conditions||'
													     AND rate_category_id = '||lv_rate_caregory||'
													     AND
													     (
															(rates.start_date  BETWEEN stg.START_DATE and stg.END_DATE)
															OR
															( rates.end_date  BETWEEN stg.START_DATE and stg.END_DATE)
															OR
															( stg.start_date  BETWEEN rates.START_DATE and rates.END_DATE)
															OR
															( stg.end_date  BETWEEN rates.START_DATE and rates.END_DATE)
														 ) --AND NVL(rates.matrix_type,''MAIN'') = ''ADHOC''
                                                         '
                                                        BULK COLLECT INTO nt_existing_rates_val_adhoc
                                                        USING pi_json_message_id,pi_message_id,pi_ship_mode_id,lv_ship_type_id,gv_inprocess_status, pi_batch_id;

                                                IF nt_existing_rates_val_adhoc IS NOT NULL
											    THEN
                                                   IF nt_existing_rates_val_adhoc.COUNT<>0 THEN
                                                   FOR i IN nt_existing_rates_val_adhoc.FIRST..nt_existing_rates_val_adhoc.COUNT
                                                     LOOP
                                                    --  dbms_output.put_line('1830 ::: rates_id = '||nt_existing_rates_val_adhoc(i));

					                        	      UPDATE t_inb_rates SET active_status='N',notes=notes||' Inactive as part of Keelvar Upload-'||pi_message_id,last_modified_by='Keelvar',modification_date=SYSDATE where rates_id=nt_existing_rates_val_adhoc(i);

						                              --Inactive rates details
						                              UPDATE t_inb_rates_details SET active_status='N',last_modified_by='Keelvar',modification_date=SYSDATE where rates_id=nt_existing_rates_val_adhoc(i);
                                                      end loop;
                                                    END IF ;
                                                   END IF;
                                            END IF;
                                          END IF; --RFC 168 Ends

                                   END IF;
                         END;
                   	ELSE
					--For Ocean
                    IF pi_ship_mode_id = 5 THEN
							lv_ship_type_id:=6;
                    END IF;
                    dbms_output.put_line( pi_json_message_id||','||pi_message_id||','||rates_check.cost_type_id||','||rates_check.cost_type_id||','||gv_inprocess_status||','||pi_batch_id||','||rates_check.conditions);
                    DBMS_OUTPUT.PUT_LINE('Line - 1844 ::: rates_check.matrix_type ::: '||rates_check.matrix_type||'-'||rates_check.shiptype_code||'-'||rates_check.cost_type_id);
					IF INSTR(rates_check.matrix_type,'ADHOC') = 0 --RFC 168
					 THEN
						EXECUTE IMMEDIATE 'SELECT DISTINCT rates_id
										   FROM   t_inb_rates rates,
												  t_inb_keelvar_rate_stg stg
										   WHERE  stg.json_message_id=:1
												  AND stg.message_id=:2
												  AND stg.carrier_id=rates.carrier_id
												  AND '||rates_check.column_name||'=:3
												  AND rates.cost_type_id=:4
												  AND rates.active_status=''Y''
												  AND status =:5 AND batch_id=:6
												  AND rates.shiptype_id=CASE WHEN '''||rates_check.matrix_type||''' in (''OF_FCL_LCL_Origin3'',''OF_FCL_LCL_Origin3_ADHOC'') AND '''||rates_check.shiptype_code||'''=''FCL'' THEN 6
													  WHEN '''||rates_check.matrix_type||''' in (''OF_FCL_LCL_Origin3'',''OF_FCL_LCL_Origin3_ADHOC'') AND '''||rates_check.shiptype_code||'''=''LCL''	THEN 7
													  WHEN '''||rates_check.matrix_type||''' in (''OF_LCL_MCC_EXP_2022'',''OF_LCL_MCC_EXP_2022_ADHOC'') AND '''||rates_check.shiptype_code||'''=''LCL''	THEN 7
													  WHEN '''||rates_check.matrix_type||''' in (''OF_LCL_MCC_EXP_2022'',''OF_LCL_MCC_EXP_2022_ADHOC'') AND  '''||rates_check.shiptype_code||''' =''MCC'' THEN 8
													  ELSE stg.shiptype_id END
												  AND '||rates_check.conditions||'
												   AND
												  (
														(rates.start_date  BETWEEN stg.START_DATE and stg.END_DATE)
														OR
														( rates.end_date  BETWEEN stg.START_DATE and stg.END_DATE)
														OR
														( stg.start_date  BETWEEN rates.START_DATE and rates.END_DATE)
														OR
														( stg.end_date  BETWEEN rates.START_DATE and rates.END_DATE)
													)  '
													BULK COLLECT INTO nt_existing_rates_val
													USING pi_json_message_id,pi_message_id,rates_check.cost_type_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id;


							ELSE --RFC 168 starts
                            dbms_output.put_line('1924 in else');
							EXECUTE IMMEDIATE 'SELECT DISTINCT rates_id
										   FROM   t_inb_rates rates,
												  t_inb_keelvar_rate_stg stg
										   WHERE  stg.json_message_id=:1
												  AND stg.message_id=:2
												  AND stg.carrier_id=rates.carrier_id
												  AND '||rates_check.column_name||'=:3
												  AND rates.cost_type_id=:4
												  AND rates.active_status=''Y''
												  AND status =:5 AND batch_id=:6
                                                  AND rates.shiptype_id=CASE WHEN '''||rates_check.matrix_type||''' in (''OF_FCL_LCL_Origin3'',''OF_FCL_LCL_Origin3_ADHOC'') AND '''||rates_check.shiptype_code||'''=''FCL'' THEN 6
                                                      WHEN '''||rates_check.matrix_type||''' in (''OF_FCL_LCL_Origin3'',''OF_FCL_LCL_Origin3_ADHOC'') AND '''||rates_check.shiptype_code||'''=''LCL''	THEN 7
                                                      WHEN '''||rates_check.matrix_type||''' in (''OF_LCL_MCC_EXP_2022'',''OF_LCL_MCC_EXP_2022_ADHOC'') AND '''||rates_check.shiptype_code||'''=''LCL''	THEN 7
                                                      WHEN '''||rates_check.matrix_type||''' in (''OF_LCL_MCC_EXP_2022'',''OF_LCL_MCC_EXP_2022_ADHOC'') AND  '''||rates_check.shiptype_code||''' =''LCL MCC'' THEN 8
                                                      ELSE stg.shiptype_id END
												  AND '||rates_check.conditions||'
												   AND
												  (
														(rates.start_date  BETWEEN stg.START_DATE and stg.END_DATE)
														OR
														( rates.end_date  BETWEEN stg.START_DATE and stg.END_DATE)
														OR
														( stg.start_date  BETWEEN rates.START_DATE and rates.END_DATE)
														OR
														( stg.end_date  BETWEEN rates.START_DATE and rates.END_DATE)
													)
												  AND NVL(rates.matrix_type,''MAIN'') = ''MAIN''  '
													BULK COLLECT INTO nt_existing_rates_val
													USING pi_json_message_id,pi_message_id,rates_check.cost_type_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id;

							                 IF nt_existing_rates_val IS NOT NULL
											    THEN

                                                      IF nt_existing_rates_val.COUNT<>0 THEN
                                                        FOR i IN nt_existing_rates_val.FIRST..nt_existing_rates_val.COUNT
                                                        LOOP
                                                        EXECUTE IMMEDIATE 'SELECT NVL(matrix_type,''MAIN'') FROM t_inb_rates WHERE RATES_ID = :1'
                                                        INTO lv_ext_adhoc_new_adhoc USING nt_existing_rates_val(i);
                                                        END LOOP;
                                                          IF lv_ext_adhoc_new_adhoc = 'MAIN' THEN
                                                          RAISE main_prst_for_adhoc_mtrx;
                                                          END IF;

                                                ELSE
                                               EXECUTE IMMEDIATE  'SELECT DISTINCT rates_id
										   FROM   t_inb_rates rates,
												  t_inb_keelvar_rate_stg stg
										   WHERE  stg.json_message_id=:1
												  AND stg.message_id=:2
												  AND stg.carrier_id=rates.carrier_id
												  AND '||rates_check.column_name||'=:3
												  AND rates.cost_type_id=:4
												  AND rates.active_status=''Y''
												  AND status =:5 AND batch_id=:6
												  AND rates.shiptype_id=CASE WHEN '''||rates_check.matrix_type||''' in (''OF_FCL_LCL_Origin3'',''OF_FCL_LCL_Origin3_ADHOC'') AND '''||rates_check.shiptype_code||'''=''FCL'' THEN 6
													  WHEN '''||rates_check.matrix_type||''' in (''OF_FCL_LCL_Origin3'',''OF_FCL_LCL_Origin3_ADHOC'') AND '''||rates_check.shiptype_code||'''=''LCL''	THEN 7
                                                      WHEN '''||rates_check.matrix_type||''' in (''OF_LCL_MCC_EXP_2022'',''OF_LCL_MCC_EXP_2022_ADHOC'') AND '''||rates_check.shiptype_code||'''=''LCL'' THEN 7
													  WHEN '''||rates_check.matrix_type||''' in (''OF_LCL_MCC_EXP_2022'',''OF_LCL_MCC_EXP_2022_ADHOC'') AND '''||rates_check.shiptype_code||'''=''MCC'' THEN 8
                                                      ELSE stg.shiptype_id END
												  AND '||rates_check.conditions||'
												   AND
												  (
														(rates.start_date  BETWEEN stg.START_DATE and stg.END_DATE)
														OR
														( rates.end_date  BETWEEN stg.START_DATE and stg.END_DATE)
														OR
														( stg.start_date  BETWEEN rates.START_DATE and rates.END_DATE)
														OR
														( stg.end_date  BETWEEN rates.START_DATE and rates.END_DATE)
													)
												  --AND NVL(rates.matrix_type,''MAIN'') = ''ADHOC''
                                                  '
                                                  BULK COLLECT INTO nt_existing_rates_val_adhoc
                                                        USING pi_json_message_id,pi_message_id,rates_check.cost_type_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id;

                                                IF nt_existing_rates_val_adhoc IS NOT NULL
											    THEN
                                                   IF nt_existing_rates_val_adhoc.COUNT<>0 THEN
                                                   FOR i IN nt_existing_rates_val_adhoc.FIRST..nt_existing_rates_val_adhoc.COUNT
                                                     LOOP
                                                   --   dbms_output.put_line('1954 ::: rates_id = '||nt_existing_rates_val_adhoc(i));

                                                      --inactivate rate
					                        	      UPDATE t_inb_rates SET active_status='N',notes=notes||' Inactive as part of Keelvar Upload-'||pi_message_id,last_modified_by='Keelvar',modification_date=SYSDATE where rates_id=nt_existing_rates_val_adhoc(i);

						                              --Inactive rates details
						                              UPDATE t_inb_rates_details SET active_status='N',last_modified_by='Keelvar',modification_date=SYSDATE where rates_id=nt_existing_rates_val_adhoc(i);
                                                      end loop;
                                                    END IF ;
                                                   END IF;
                                       END IF;
						   END IF;	    --RFC 168 Ends
                         END IF;
				 END IF;
				END IF;
               -- dbms_output.put_line(' 2049');
               -- dbms_output.put_line('2019:'||nt_existing_rates_val.COUNT);
				--If record already exists
				IF nt_existing_rates_val IS NOT NULL THEN
					IF nt_existing_rates_val.COUNT<>0 THEN
 --dbms_output.put_line('2019 inside');
						--Inactivate rates
						FORALL i IN nt_existing_rates_val.FIRST..nt_existing_rates_val.COUNT
						UPDATE t_inb_rates SET active_status='N',notes=notes||' Inactive as part of Keelvar Upload-'||pi_message_id,last_modified_by='Keelvar',modification_date=SYSDATE where rates_id=nt_existing_rates_val(i);

						--Inactive rates details
						FORALL i IN nt_existing_rates_val.FIRST..nt_existing_rates_val.COUNT
						UPDATE t_inb_rates_details SET active_status='N',last_modified_by='Keelvar',modification_date=SYSDATE where rates_id=nt_existing_rates_val(i);

					END IF;
				END IF;
              --  dbms_output.put_line('Check 1: '||rates_check.cost_type_id||','||rates_check.shiptype_code||','||pi_start_date||','||pi_end_date);
				BEGIN

                    BEGIN
                    dbms_output.put_line('2045'||rates_check.cost_type_id||','||rates_check.cost_type_id||','||rates_check.shiptype_code||','||pi_start_date||','||pi_end_date);
                        EXECUTE IMMEDIATE 'SELECT distinct calc_units FROM t_shiptype_costtype_mapping shi,t_costtype cs
                                            WHERE cs.cost_type_id=CASE WHEN :1 =103 THEN 2 ELSE :2 END
                                            AND cs.cost_type_code=shi.cost_type_code
                                                  AND shi.shiptype_code=CASE WHEN cs.mot_id IN (3,6) THEN ''NAS'' ELSE :3 END
                                                  AND SHPT_DATE_VALID_FROM <= :4
                                                  AND SHPT_DATE_VALID_TO >= :5
                                                  AND ROWNUM=1'
                                                  INTO lv_unit_type
                                                  USING rates_check.cost_type_id,rates_check.cost_type_id,rates_check.shiptype_code, pi_start_date, pi_end_date;

                        lv_unit_type_flag := 0;

                    EXCEPTION WHEN OTHERS THEN
                    dbms_output.put_line(dbms_utility.format_error_backtrace);

                    lv_unit_type_flag := 1;

                     pkg_common_util.pr_error_log
                    (
                        p_event_id        => NULL,
                        p_error_type      => pkg_common_util.v_technical_error,
                        p_error_process   => pkg_common_util.v_inb_err_process_inld,
                        p_log_level       => pkg_common_util.v_error_5,
                        p_log_message     => 'Json Message id:'||pi_json_message_id||' -- Message id:'||pi_message_id||'Unit Type Not Found:'||DBMS_UTILITY.FORMAT_ERROR_BACKTRACE||'-'||SUBSTR(SQLERRM,1,200),--v_err_msg,
                        p_created_by      => gv_interface_name
                    );

                    END;

				  EXCEPTION
					WHEN OTHERS THEN
                  --  dbms_output.put_line('Error:'||dbms_utility.format_error_backtrace||sqlerrm);
                 --   dbms_output.put_line(rates_check.cost_type_id||','||rates_check.shiptype_code||','||pi_start_date||','||pi_end_date);
                    pkg_common_util.pr_error_log
                    (
                        p_event_id        => NULL,
                        p_error_type      => pkg_common_util.v_technical_error,
                        p_error_process   => pkg_common_util.v_inb_err_process_inld,
                        p_log_level       => pkg_common_util.v_error_5,
                        p_log_message     => 'Json Message id:'||pi_json_message_id||' -- Message id:'||pi_message_id||' Problem while calculating Unit Type:'||DBMS_UTILITY.FORMAT_ERROR_BACKTRACE||'-'||SUBSTR(SQLERRM,1,200),--v_err_msg,
                        p_created_by      => gv_interface_name
                    );
                    UPDATE t_inb_keelvar_rate_stg SET status=gv_rates_insert_problem,error_message='Problem During Rates Process' WHERE
                    json_message_id = pi_json_message_id and
                    message_id = pi_message_id;
                    COMMIT;

				END;

                IF lv_unit_type_flag = 1 THEN

                    lv_count := 0;
                ELSE

                    EXECUTE IMMEDIATE 'SELECT  COUNT(1) FROM t_inb_keelvar_rate_stg
                                       WHERE  json_message_id=:1
                                              AND message_id=:2  AND '||rates_check.column_name||'=:3 AND status =:4 AND batch_id=:5'
                                              INTO lv_count USING pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id;
                END IF;

             --   dbms_output.put_line('LOG : ' ||rates_check.column_name||'--'||pi_json_message_id||'--'||pi_message_id||'--'||rates_check.cost_type_id||'--'||gv_inprocess_status||'--'||pi_batch_id);
             --   dbms_output.put_line('LOG 1 : ' ||lv_count);
             --   dbms_output.put_line('LOG Unit Type : ' ||lv_unit_type);



				IF lv_count>0 THEN
					--Air
					IF INSTR(lv_air_matrix,'|'||rates_check.matrix_type||'|')>0  OR pi_ship_mode_id = 6  OR pi_ship_mode_id = 2 THEN
						IF pi_ship_mode_id = 5 THEN
							lv_ship_type_id:=6;
                            ELSIF
                            pi_ship_mode_id = 2
                            THEN lv_ship_type_id:= CASE WHEN rates_check.shiptype_code='LTL' THEN 10 ELSE 9 END; --RFC 167
						ELSE
							lv_ship_type_id:=11;
						END IF;
                        dbms_output.put_line('LOG 2 : ');
						BEGIN
							--PRB0047987
                        --    dbms_output.put_line('LOG 4 : ');
							lv_rates_seq:=nt_assoc_rates_air(pi_json_message_id||'#'||lv_rate_caregory);
						EXCEPTION
							WHEN OTHERS THEN
								--nt_assoc_rates_air.DELETE;
                                dbms_output.put_line('LOG 3 : ');
								lv_rates_seq:=inb_rates_seq.NEXTVAL;
								nt_assoc_rates_air(pi_json_message_id||'#'||lv_rate_caregory):=lv_rates_seq;
								-- lv_rate_caregory:=CASE WHEN rates_check.cost_type_id IN (176,174,179,175,178,177) THEN 54
													   -- WHEN rates_check.cost_type_id IN (166,168,172,170,173,171,254,251,252,253) THEN 55
													   -- WHEN rates_check.cost_type_id IN (180,181,182) THEN 53 END;
								--Adding Lead time related fields for SSPT
                                --Matirx type AF_COMBINED_V2 and AF_COMBINED_V2_ADHOC are added as part of PRB0054830 for ATA_FLAG
                                --tender_label, matrix_label, te_matrix_type in main table are added as part of RFC 177
								dbms_output.put_line('load rates');
                                lv_sql_query:='INSERT INTO t_inb_rates(rates_id,shiptype_id,cost_type_id,carrier_id,factory_id,rate_type,origin_country_id,discharge_country_id,final_dest_country_id,port_loading_id,
												discharge_port_id,final_dest_id,mcc_hub_id,yard_door,oncarriage_trans_mode,demurrage_detention,demurrage_detention_storage,
												start_date,end_date,notes,creation_date,modification_date,created_by,last_modified_by,active_status,ship_mode_id,rate_category_id,te_bid_id,ata_flag,ata_type,cost_unit,message_id,
												origin_factory_port_id, matrix_type,tender_label--, matrix_label, te_matrix_type
												)
											   SELECT  :7 seq_no,:11 shiptype_id,NULL,carrier_id,factory_id,rate_type,origin_cntry_id,dest_cntry_id,final_dest_cntry_id,
                                                   origin_port_id,dest_port_id,
                                                    final_dest_port_id,NULL mcc_hub_id,NULL yard_door,NULL oncarriage_trans_mode,NULL dem,NULL det,
													start_date,end_date,NULL notes,SYSDATE,SYSDATE,NVL(created_by,''Keelvar'') created_by,NVL(updated_by,''Keelvar'') last_modified_by,''Y'',ship_mode_id,'||lv_rate_caregory||' rate_category_id,event_uuid||bidder_uuid||lot_uuid,
													CASE WHEN ( matrix_type in (''AF_P2P'',''AF_P2P_ADHOC'') OR (matrix_type in (''AF_COMBINED_V2'',''AF_COMBINED_V2_ADHOC'') AND '||lv_rate_caregory||'=53))  AND ship_mode_id=3 AND af_all_in=''Yes'' THEN 1
														 WHEN ( matrix_type in (''AF_P2P'',''AF_P2P_ADHOC'') OR (matrix_type in (''AF_COMBINED_V2'',''AF_COMBINED_V2_ADHOC'') AND '||lv_rate_caregory||'=53)) AND ship_mode_id=6 AND saf_all_in=''Yes'' THEN 1
														 WHEN ( matrix_type in (''AF_P2P'',''AF_P2P_ADHOC'') OR (matrix_type in (''AF_COMBINED_V2'',''AF_COMBINED_V2_ADHOC'') AND '||lv_rate_caregory||'=53)) THEN 0 END ata_flag,
													CASE WHEN ( matrix_type in (''AF_P2P'',''AF_P2P_ADHOC'') OR (matrix_type in (''AF_COMBINED_V2'',''AF_COMBINED_V2_ADHOC'') AND '||lv_rate_caregory||'=53)) THEN 1 END ata_type,
                                                    '''||lv_unit_type||''' cost_unit ,:10,
													factory_location_id,
													CASE WHEN INSTR(:12,''ADHOC'')>0 THEN ''ADHOC'' ELSE ''MAIN'' END,
                                                    event_name--, matrix_label, matrix_type
											   FROM t_inb_keelvar_rate_stg
											   WHERE  json_message_id=:1
													  AND message_id=:2  AND status =:4 AND batch_id=:5';
								EXECUTE IMMEDIATE lv_sql_query  USING lv_rates_seq,lv_ship_type_id,pi_message_id,rates_check.matrix_type,pi_json_message_id,pi_message_id,gv_inprocess_status, pi_batch_id ;

                      --RFC 167 ( For Truck pickup costs destination will be hub_1_city_id and for Truck main leg origin will be hub_1_city_id
                      EXECUTE IMMEDIATE  'update t_inb_rates t_rate
                      set t_rate.port_loading_id = ( SELECT CASE WHEN rate_category_id = 57 THEN t_stg.hub_1_city_id ELSE t_rate.port_loading_id END from t_inb_keelvar_rate_stg t_stg where json_message_id=:1 AND message_id=:2),
                          t_rate.discharge_port_id = ( SELECT CASE WHEN rate_category_id = 56 THEN t_stg.hub_1_city_id ELSE t_rate.discharge_port_id END from t_inb_keelvar_rate_stg t_stg where json_message_id=:3 AND message_id=:4)
                      where t_rate.te_bid_id = ( SELECT t_stg.event_uuid||t_stg.bidder_uuid||t_stg.lot_uuid from t_inb_keelvar_rate_stg t_stg where json_message_id=:5 AND message_id=:6)'
                      USING
                      pi_json_message_id,
                      pi_message_id,
                      pi_json_message_id,
                      pi_message_id,
                      pi_json_message_id,
                      pi_message_id;

						END;

					ELSE
						lv_rates_seq:=inb_rates_seq.NEXTVAL;
                        lv_ship_type_id:=gv_shiptype_codes(UPPER(TRIM(rates_check.shiptype_code)));
                      dbms_output.put_line('Line - 2091 ::: Inserting data in t_inb_rates');
                      --  dbms_output.put_line('Line - 2091 ::: Unit Type - '||lv_unit_type);
						--Adding Lead time related fields for SSPT
                        --tender_label, matrix_label, te_matrix_type in main table are added as part of RFC 177
						lv_sql_query:='INSERT INTO t_inb_rates(rates_id,shiptype_id,cost_type_id,carrier_id,factory_id,rate_type,origin_country_id,discharge_country_id,final_dest_country_id,port_loading_id,
							 			discharge_port_id,final_dest_id,mcc_hub_id,yard_door,oncarriage_trans_mode,
										start_date,end_date,notes,creation_date,modification_date,created_by,last_modified_by,active_status,ship_mode_id,rate_category_id,te_bid_id,cost_unit,message_id,
										of_lt_fast, of_lt_slow, of_lt_oc_p2d_truck, of_lt_oc_p2d_rail,of_lcl_lt_p2p,of_lcl_lt_p2d,allocation,dest_mode_of_transport,
										demurrage_detention_storage,demurrage_detention,matrix_type,  tender_label, --matrix_label, te_matrix_type ,
                                        service_level_id,dest_railramp_cntry_id, dest_railramp_port_id, service_type_id)
									   SELECT  :7 seq_no,CASE WHEN '''||rates_check.matrix_type||'''=''OF_FCL_LCL_Origin3'' AND '''||rates_check.shiptype_code||'''=''FCL'' THEN 6
															  WHEN '''||rates_check.matrix_type||'''=''OF_FCL_LCL_Origin3'' AND '''||rates_check.shiptype_code||'''=''LCL''	THEN 7
															  WHEN '''||rates_check.matrix_type||''' IN (''OF_LCL_MCC_EXP_2022'',''OF_LCL_MCC_EXP_2022_ADHOC'') AND '''||rates_check.shiptype_code||'''=''LCL'' THEN 7
															  WHEN '''||rates_check.matrix_type||''' IN (''OF_LCL_MCC_EXP_2022'',''OF_LCL_MCC_EXP_2022_ADHOC'') AND '''||rates_check.shiptype_code||'''=''MCC''	THEN 8
															  ELSE shiptype_id END shiptype_id,
                                                              '|| rates_check.cost_type_id||',carrier_id,factory_id,rate_type,origin_cntry_id,dest_cntry_id,final_dest_cntry_id,origin_port_id,
											dest_port_id,final_dest_port_id,hub_id mcc_hub_id,NULL yard_door,
                                            CASE WHEN (INSTR(:10,''2020'')>0 OR INSTR(:10,''2022'')>0)
                                            THEN (SELECT mode_desc FROM t_inb_oncarriage_trans_mode WHERE INSTR('',''||UPPER(te_mapping)||'','','',''||UPPER(on_carr_mot)||'','')>0)
                                            ELSE
                                            CASE WHEN '''||rates_check.column_name||''' IN (''COST_TYPE_ID_TRUCK_20'') THEN ''Truck'' WHEN '''||rates_check.column_name||''' IN (''COST_TYPE_ID_RAIL_20'') THEN ''Rail'' END END oncarriage_trans_mode,
											start_date,end_date,NULL notes,SYSDATE,SYSDATE,NVL(created_by,''Keelvar'') created_by,NVL(updated_by,''Keelvar'') last_modified_by,''Y'',ship_mode_id,NULL rate_category_id,event_uuid||bidder_uuid||lot_uuid,
                                            CASE WHEN '''||rates_check.matrix_type||''' in (''OF_FCL_EXP_2022'',''OF_FCL_EXP_2022_ADHOC'',''RAIL_2020'',''RAIL_2020_ADHOC'') AND '''||rates_check.column_name||'''=''COST_TYPE_ID_22'' THEN ''Demurrage''
                                                 WHEN '''||rates_check.matrix_type||'''=''OF_FCL_DnD'' THEN ''PerContainerPerDay''
                                            ELSE '''||lv_unit_type||''' END cost_unit,
                                            :8,
											of_lt_fast, of_lt_slow, of_lt_oc_p2d_truck, of_lt_oc_p2d_rail,of_lcl_lt_p2p,of_lcl_lt_p2d,allocation,null,
											CASE WHEN dnd_all_combined=''Demurrage + Detention + Port Storage'' THEN ''Yes''
											WHEN dnd_all_combined=''Demurrage + Detention Only'' THEN ''No''
											WHEN dnd_all_combined=''Not Combined'' THEN ''No'' END,
											CASE WHEN dnd_all_combined=''Demurrage + Detention + Port Storage'' THEN ''No''
											WHEN dnd_all_combined=''Demurrage + Detention Only'' THEN ''Yes''
											WHEN dnd_all_combined=''Not Combined'' THEN ''No'' END,
                                            CASE WHEN INSTR(:9,''ADHOC'')>0 THEN ''ADHOC'' ELSE ''MAIN'' END matrix_type,
                                            event_name,-- matrix_label, matrix_type,
                                            CASE WHEN (INSTR(:10,''2020'')>0 OR INSTR(:10,''2022'')>0) THEN nvl(service_level_id,1) ELSE NULL END,
                                            dest_railramp_cntry_id, dest_railramp_port_id,
                                            service_type_id
									   FROM t_inb_keelvar_rate_stg
									   WHERE  json_message_id=:1
											  AND message_id=:2  AND '||rates_check.column_name||'=:3 AND status =:4 AND batch_id=:5
                                              AND shiptype_id = CASE WHEN '''||rates_check.matrix_type||''' in (''OF_LCL_MCC_EXP_2022'',''OF_LCL_MCC_EXP_2022_ADHOC'') AND '''||rates_check.shiptype_code||'''=''MCC'' THEN '||gv_shiptype_LCL||' ELSE :6 END';
                        dbms_output.put_line('Line - 2132 ::: '||rates_check.matrix_type||'-'||rates_check.shiptype_code||':'||lv_ship_type_id||'-'||rates_check.cost_type_id);
--dbms_output.put_line('lv_sql_query: '||lv_sql_query);
						EXECUTE IMMEDIATE lv_sql_query
                                USING lv_rates_seq,rates_check.matrix_type,rates_check.matrix_type,pi_message_id,rates_check.matrix_type,rates_check.matrix_type,rates_check.matrix_type,
                                   pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,lv_ship_type_id;
--dbms_output.put_line('after lv_sql_query: '||lv_sql_query);
					END IF;
               --   dbms_output.put_line('LOG 5 : ');
			--	dbms_output.put_line(' rates seq:'||sql%ROWCOUNT||'-'||pi_message_id);
				--Rates Insertion
					IF sql%ROWCOUNT=0 THEN
						lv_rates_seq:=NULL;
					END IF;

                    IF INSTR(rates_check.matrix_type, 'RAIL_2020')>0
                    THEN
                    dbms_output.put_line('update factory_id'||pi_json_message_id||','||pi_message_id);
                     EXECUTE IMMEDIATE  'update t_inb_rates t_rate
                      set t_rate.origin_factory_port_id = ( SELECT t_stg.origin_port_id from t_inb_keelvar_rate_stg t_stg where json_message_id=:1 AND message_id=:2 ),
                          t_rate.port_loading_id = ( SELECT t_stg.origin_railramp_port_id from t_inb_keelvar_rate_stg t_stg where json_message_id=:3 AND message_id=:4),
                          t_rate.discharge_port_id = ( SELECT t_stg.dest_railramp_port_id from t_inb_keelvar_rate_stg t_stg where json_message_id=:5 AND message_id=:6)
                      where t_rate.te_bid_id = ( SELECT t_stg.event_uuid||t_stg.bidder_uuid||t_stg.lot_uuid from t_inb_keelvar_rate_stg t_stg where json_message_id=:7 AND message_id=:8)'
                      USING
                      pi_json_message_id,pi_message_id,
                      pi_json_message_id,pi_message_id,
                      pi_json_message_id,pi_message_id,
                      pi_json_message_id,pi_message_id;


                    EXECUTE IMMEDIATE ' update t_inb_rates t_rate
                    set t_rate.origin_factory_country_id = (SELECT loc.country_id FROM t_location_code loc WHERE location_id = t_rate.origin_factory_port_id),
                        t_rate.origin_country_id = (SELECT loc.country_id FROM t_location_code loc WHERE location_id = t_rate.port_loading_id),
                        t_rate.discharge_country_id = (SELECT loc.country_id FROM t_location_code loc WHERE location_id = t_rate.discharge_port_id)
                    where t_rate.te_bid_id = ( SELECT t_stg.event_uuid||t_stg.bidder_uuid||t_stg.lot_uuid from t_inb_keelvar_rate_stg t_stg where json_message_id=:1 AND message_id=:2)'
                      USING
                      pi_json_message_id,pi_message_id ;
                    END IF;
                  --  dbms_output.put_line('LOG 6 : ');
				END IF;

--dbms_output.put_line('before individual check:'||lv_rates_seq);

				IF lv_rates_seq IS NOT NULL THEN

                       dbms_output.put_line('LOG 7 : ');

					IF rates_check.matrix_type IN ('OF_FCL','OF_FCL_ADHOC','OF_FCLv2','OF_FCLv2_ADHOC') AND rates_check.cost_type_id=13 THEN

                       dbms_output.put_line('LOG 8 : ');
                        --RFC 184 - rate with 0 unit rate not to be uploaded
						EXECUTE IMMEDIATE 'INSERT INTO t_inb_rates_details(rates_det_id,rates_id,unit_type,range_from,range_to,currency_id,container_type,unit_rate,
						creation_date,modification_date,last_modified_by,active_status,flat_rate,free_days,cost_type_id,weightranges)
						SELECT INB_RATES_DET_SEQ.NEXTVAL,rates_id,unit_type,range_from,range_to,currency_id,container_type,unit_rate,
						creation_date,modification_date,last_modified_by,active_status,flat_rate,free_days,cost_type_id,weightranges
						FROM
						(
						SELECT '||lv_rates_seq||' rates_id,'''||lv_unit_type||''' unit_type,NULL range_from,NULL range_to,'||rates_check.stg_currency_column||' currency_id,''20GP'' container_type,of_20GP unit_rate,SYSDATE creation_date,
						SYSDATE modification_date,'''||lv_last_modified_by||''' last_modified_by,''Y'' active_status,NULL flat_rate,NULL free_days,NULL cost_type_id,NULL weightranges
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:1 AND message_id=:2 AND '||rates_check.column_name||'=:3 AND of_20GP>0 AND status=:4 AND batch_id=:5
						UNION ALL
						SELECT '||lv_rates_seq||','''||lv_unit_type||''',NULL,NULL,'||rates_check.stg_currency_column||' currency_id,''40GP'',of_40GP,SYSDATE,SYSDATE,'''||lv_last_modified_by||''',''Y'',NULL,NULL,NULL,NULL
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:6 AND message_id=:7 AND '||rates_check.column_name||'=:8 AND of_40GP>0 AND status=:9 AND batch_id=:10
						UNION ALL
						SELECT '||lv_rates_seq||','''||lv_unit_type||''',NULL,NULL,'||rates_check.stg_currency_column||' currency_id,''40HC'',of_40HC,SYSDATE,SYSDATE,'''||lv_last_modified_by||''',''Y'',NULL,NULL,NULL,NULL
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:11 AND message_id=:12 AND '||rates_check.column_name||'=:13 AND of_40HC>0 AND status=:14 AND batch_id=:15
						UNION ALL
						SELECT '||lv_rates_seq||','''||lv_unit_type||''',NULL,NULL,'||rates_check.stg_currency_column||'  currency_id,''45HC'',of_45HC,SYSDATE,SYSDATE,'''||lv_last_modified_by||''',''Y'',NULL,NULL,NULL,NULL
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:16 AND message_id=:17 AND '||rates_check.column_name||'=:18 AND of_45HC>0 AND status=:19 AND batch_id=:20
						)'
						USING pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
							  pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
							  pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
							  pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id;

                    --RFC 184 - rate with 0 unit rate not to be uploaded
					ELSIF rates_check.matrix_type IN ('OF_FCL','OF_FCL_ADHOC','OF_FCLv2','OF_FCLv2_ADHOC') AND rates_check.cost_type_id=15 THEN
						EXECUTE IMMEDIATE 'INSERT INTO t_inb_rates_details(rates_det_id,rates_id,unit_type,range_from,range_to,currency_id,container_type,unit_rate,
						creation_date,modification_date,last_modified_by,active_status,flat_rate,free_days,cost_type_id,weightranges)
						SELECT INB_RATES_DET_SEQ.NEXTVAL,'||lv_rates_seq||' rates_id,'''||lv_unit_type||''' unit_type,NULL range_from, NULL range_to,currency_id,container_type,unit_rate,
						SYSDATE creation_date,SYSDATE modification_date,'''||lv_last_modified_by||''' last_modified_by,''Y'' active_status,NULL flat_rate,NULL free_days, NULL cost_type_id,NULL weightranges
						FROM
						(
						SELECT '||rates_check.stg_currency_column||'  currency_id,''20GP'' container_type ,dthc_20GP unit_rate
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:1 AND message_id=:2 AND '||rates_check.column_name||'=:3 AND dthc_20GP>0 AND status=:4 AND batch_id=:5
						UNION ALL
						SELECT '||rates_check.stg_currency_column||'  currency_id,''40GP'',dthc_40GP
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:6 AND message_id=:7 AND '||rates_check.column_name||'=:8 AND dthc_40GP>0 AND status=:9 AND batch_id=:10
						UNION ALL
						SELECT '||rates_check.stg_currency_column||'  currency_id,''40HC'',dthc_40HC
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:11 AND message_id=:12 AND '||rates_check.column_name||'=:13 AND dthc_40HC>0 AND status=:14 AND batch_id=:15
						UNION ALL
						SELECT '||rates_check.stg_currency_column||'  currency_id,''45HC'',dthc_45HC
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:16 AND message_id=:17 AND '||rates_check.column_name||'=:18 AND dthc_45HC>0 AND status=:19 AND batch_id=:20)'
						USING pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
							  pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
							  pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
							  pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id;

                    --RFC 184 - rate with 0 unit rate not to be uploaded
					ELSIF rates_check.matrix_type IN ('OF_FCL','OF_FCL_ADHOC','OF_FCLv2','OF_FCLv2_ADHOC') AND rates_check.cost_type_id=14 THEN
						EXECUTE IMMEDIATE 'INSERT INTO t_inb_rates_details(rates_det_id,rates_id,unit_type,range_from,range_to,currency_id,container_type,unit_rate,
						creation_date,modification_date,last_modified_by,active_status,flat_rate,free_days,cost_type_id,weightranges)
						SELECT INB_RATES_DET_SEQ.NEXTVAL,'||lv_rates_seq||' rates_id,'''||lv_unit_type||''' unit_type,NULL range_from, NULL range_to,currency_id,container_type,unit_rate,
						SYSDATE creation_date,SYSDATE modification_date,'''||lv_last_modified_by||''' last_modified_by,''Y'' active_status,NULL flat_rate,NULL free_days, NULL cost_type_id,NULL weightranges
						FROM
						(
						SELECT '||rates_check.stg_currency_column||'  currency_id,''20GP'' container_type ,ofoc_20GP_Allin unit_rate
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:1 AND message_id=:2 AND '||rates_check.column_name||'=:3 AND ofoc_20GP_Allin>0 AND status=:4 AND batch_id=:5
						UNION ALL
						SELECT '||rates_check.stg_currency_column||'  currency_id,''40GP'',ofoc_40GP_Allin
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:6 AND message_id=:7 AND '||rates_check.column_name||'=:8 AND ofoc_40GP_Allin>0 AND status=:9 AND batch_id=:10
						UNION ALL
						SELECT '||rates_check.stg_currency_column||'  currency_id,''40HC'',ofoc_40HC_Allin
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:11 AND message_id=:12 AND '||rates_check.column_name||'=:13 AND ofoc_40HC_Allin>0 AND status=:14 AND batch_id=:15
						UNION ALL
						SELECT '||rates_check.stg_currency_column||'  currency_id,''45HC'',ofoc_45HC_Allin
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:16 AND message_id=:17 AND '||rates_check.column_name||'=:18 AND ofoc_45HC_Allin>0 AND status=:19 AND batch_id=:20)'
						USING pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
							  pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
							  pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
							  pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id;

                    --RFC 184 - rate with 0 unit rate not to be uploaded
					ELSIF rates_check.matrix_type IN ('OF_FCL','OF_FCL_ADHOC','OF_FCLv2','OF_FCLv2_ADHOC') AND rates_check.cost_type_id=20 AND INSTR(rates_check.column_name,'TRUCK')>0 THEN
						EXECUTE IMMEDIATE 'INSERT INTO t_inb_rates_details(rates_det_id,rates_id,unit_type,range_from,range_to,currency_id,container_type,unit_rate,
						creation_date,modification_date,last_modified_by,active_status,flat_rate,free_days,cost_type_id,weightranges)
						SELECT INB_RATES_DET_SEQ.NEXTVAL,'||lv_rates_seq||' rates_id,'''||lv_unit_type||''' unit_type,NULL range_from, NULL range_to,currency_id,container_type,unit_rate,
						SYSDATE creation_date,SYSDATE modification_date,'''||lv_last_modified_by||''' last_modified_by,''Y'' active_status,NULL flat_rate,NULL free_days, NULL cost_type_id,NULL weightranges
						FROM
						(
						SELECT '||rates_check.stg_currency_column||'  currency_id,''20GP'' container_type,oc_20GP_truck unit_rate
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:1 AND message_id=:2 AND '||rates_check.column_name||'=:3 AND oc_20GP_truck>0 AND status=:4 AND batch_id=:5
						UNION ALL
						SELECT '||rates_check.stg_currency_column||'  currency_id,''40GP'',oc_40GP_truck
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:6 AND message_id=:7 AND '||rates_check.column_name||'=:8 AND oc_40GP_truck>0 AND status=:9 AND batch_id=:10
						UNION ALL
						SELECT '||rates_check.stg_currency_column||'  currency_id,''40HC'',oc_40HC_truck
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:11 AND message_id=:12 AND '||rates_check.column_name||'=:13 AND oc_40HC_truck>0 AND status=:14 AND batch_id=:15
						UNION ALL
						SELECT '||rates_check.stg_currency_column||'  currency_id,''45HC'',oc_45HC_truck
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:16 AND message_id=:17 AND '||rates_check.column_name||'=:18 AND oc_45HC_truck>0 AND status=:19 AND batch_id=:20)'
						USING pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
							  pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
							  pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
							  pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id;

                    --RFC 184 - rate with 0 unit rate not to be uploaded
					ELSIF rates_check.matrix_type IN ('OF_FCL','OF_FCL_ADHOC','OF_FCLv2','OF_FCLv2_ADHOC') AND rates_check.cost_type_id=20 AND INSTR(rates_check.column_name,'RAIL')>0 THEN
						EXECUTE IMMEDIATE 'INSERT INTO t_inb_rates_details(rates_det_id,rates_id,unit_type,range_from,range_to,currency_id,container_type,unit_rate,
						creation_date,modification_date,last_modified_by,active_status,flat_rate,free_days,cost_type_id,weightranges)
						SELECT INB_RATES_DET_SEQ.NEXTVAL,'||lv_rates_seq||' rates_id,'''||lv_unit_type||''' unit_type,NULL range_from, NULL range_to,currency_id,container_type,unit_rate,
						SYSDATE creation_date,SYSDATE modification_date,'''||lv_last_modified_by||''' last_modified_by,''Y'' active_status,NULL flat_rate,NULL free_days, NULL cost_type_id,NULL weightranges
						FROM
						(
						SELECT '||rates_check.stg_currency_column||'  currency_id,''20GP'' container_type,oc_20GP_rail unit_rate
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:1 AND message_id=:2 AND '||rates_check.column_name||'=:3 AND oc_20GP_rail>0 AND status=:4 AND batch_id=:5
						UNION ALL
						SELECT '||rates_check.stg_currency_column||'  currency_id,''40GP'',oc_40GP_rail
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:6 AND message_id=:7 AND '||rates_check.column_name||'=:8 AND oc_40GP_rail>0  AND status=:9 AND batch_id=:10
						UNION ALL
						SELECT '||rates_check.stg_currency_column||'  currency_id,''40HC'',oc_40HC_rail
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:11 AND message_id=:12 AND '||rates_check.column_name||'=:13 AND oc_40HC_rail>0 AND status=:14 AND batch_id=:15
						UNION ALL
						SELECT '||rates_check.stg_currency_column||'  currency_id,''45HC'',oc_45HC_rail
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:16 AND message_id=:17 AND '||rates_check.column_name||'=:18 AND oc_45HC_rail>0 AND status=:19 AND batch_id=:20)'
						USING pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
							  pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
							  pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
							  pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id;

					--RFC 184 - rate with 0 unit rate not to be uploaded
                    ELSIF rates_check.matrix_type in ('OF_FCL_Origin','OF_FCL_Origin_ADHOC') AND rates_check.cost_type_id=9  THEN
						EXECUTE IMMEDIATE 'INSERT INTO t_inb_rates_details(rates_det_id,rates_id,unit_type,range_from,range_to,currency_id,container_type,unit_rate,
						creation_date,modification_date,last_modified_by,active_status,flat_rate,free_days,cost_type_id,weightranges)
						SELECT INB_RATES_DET_SEQ.NEXTVAL,'||lv_rates_seq||' rates_id,'''||lv_unit_type||''' unit_type,NULL range_from, NULL range_to,currency_id,container_type,unit_rate,
						SYSDATE creation_date,SYSDATE modification_date,'''||lv_last_modified_by||''' last_modified_by,''Y'' active_status,NULL flat_rate,NULL free_days, NULL cost_type_id,NULL weightranges
						FROM
						(
						SELECT '||rates_check.stg_currency_column||'  currency_id,''20GP'' container_type,of_orig_cost_1008 unit_rate
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:1 AND message_id=:2 AND '||rates_check.column_name||'=:3 AND of_orig_cost_1008>0 AND status=:4 AND batch_id=:5
						UNION ALL
						SELECT '||rates_check.stg_currency_column||'  currency_id,''40GP'',of_orig_cost_1008
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:6 AND message_id=:7 AND '||rates_check.column_name||'=:8 AND of_orig_cost_1008>0 AND status=:9 AND batch_id=:10
						UNION ALL
						SELECT '||rates_check.stg_currency_column||'  currency_id,''40HC'',of_orig_cost_1008
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:11 AND message_id=:12 AND '||rates_check.column_name||'=:13 AND of_orig_cost_1008>0 AND status=:14 AND batch_id=:15
						UNION ALL
						SELECT '||rates_check.stg_currency_column||'  currency_id,''45HC'',of_orig_cost_1008
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:16 AND message_id=:17 AND '||rates_check.column_name||'=:18 AND of_orig_cost_1008>0 AND status=:19 AND batch_id=:20
						)'
						USING pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
							  pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
							  pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
							  pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id;

					--RFC 184 - rate with 0 unit rate not to be uploaded
                    ELSIF rates_check.matrix_type in ('OF_FCL_Origin','OF_FCL_Origin_ADHOC') AND rates_check.cost_type_id=139  THEN
						EXECUTE IMMEDIATE 'INSERT INTO t_inb_rates_details(rates_det_id,rates_id,unit_type,range_from,range_to,currency_id,container_type,unit_rate,
						creation_date,modification_date,last_modified_by,active_status,flat_rate,free_days,cost_type_id,weightranges)
						SELECT INB_RATES_DET_SEQ.NEXTVAL,'||lv_rates_seq||' rates_id,'''||lv_unit_type||''' unit_type,NULL range_from, NULL range_to,currency_id,container_type,unit_rate,
						SYSDATE creation_date,SYSDATE modification_date,'''||lv_last_modified_by||''' last_modified_by,''Y'' active_status,NULL flat_rate,NULL free_days, NULL cost_type_id,NULL weightranges
						FROM
						(
						SELECT '||rates_check.stg_currency_column||'  currency_id,''20GP'' container_type,of_orig_cost_1063 unit_rate
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:1 AND message_id=:2 AND '||rates_check.column_name||'=:3 AND of_orig_cost_1063>0 AND status=:4 AND batch_id=:5
						UNION ALL
						SELECT '||rates_check.stg_currency_column||'  currency_id,''40GP'',of_orig_cost_1063
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:6 AND message_id=:7 AND '||rates_check.column_name||'=:8 AND of_orig_cost_1063>0 AND status=:9 AND batch_id=:10
						UNION ALL
						SELECT '||rates_check.stg_currency_column||'  currency_id,''40HC'',of_orig_cost_1063
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:11 AND message_id=:12 AND '||rates_check.column_name||'=:13 AND of_orig_cost_1063>0 AND status=:14 AND batch_id=:15
						UNION ALL
						SELECT '||rates_check.stg_currency_column||'  currency_id,''45HC'',of_orig_cost_1063
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:16 AND message_id=:17 AND '||rates_check.column_name||'=:18 AND of_orig_cost_1063>0 AND status=:19 AND batch_id=:20
						)'
						USING pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
							  pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
							  pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
							  pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id;

                    --RFC 184 - rate with 0 unit rate not to be uploaded
					ELSIF rates_check.matrix_type in ('OF_FCL_Exp','OF_FCL_Exp_ADHOC') AND rates_check.cost_type_id=41  THEN
						EXECUTE IMMEDIATE 'INSERT INTO t_inb_rates_details(rates_det_id,rates_id,unit_type,range_from,range_to,currency_id,container_type,unit_rate,
						creation_date,modification_date,last_modified_by,active_status,flat_rate,free_days,cost_type_id,weightranges)
						SELECT INB_RATES_DET_SEQ.NEXTVAL,'||lv_rates_seq||' rates_id,'''||lv_unit_type||''' unit_type,NULL range_from, NULL range_to,currency_id,container_type,unit_rate,
						SYSDATE creation_date,SYSDATE modification_date,'''||lv_last_modified_by||''' last_modified_by,''Y'' active_status,NULL flat_rate,NULL free_days, NULL cost_type_id,NULL weightranges
						FROM
						(
						SELECT '||rates_check.stg_currency_column||'  currency_id,''20GP'' container_type,of_cost_1041 unit_rate
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:1 AND message_id=:2 AND '||rates_check.column_name||'=:3 AND of_cost_1041>0 AND status=:4 AND batch_id=:5
						UNION ALL
						SELECT '||rates_check.stg_currency_column||'  currency_id,''40GP'',of_cost_1041
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:6 AND message_id=:7 AND '||rates_check.column_name||'=:8 AND of_cost_1041>0 AND status=:9 AND batch_id=:10
						UNION ALL
						SELECT '||rates_check.stg_currency_column||'  currency_id,''40HC'',of_cost_1041
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:11 AND message_id=:12 AND '||rates_check.column_name||'=:13 AND of_cost_1041>0 AND status=:14 AND batch_id=:15
						UNION ALL
						SELECT '||rates_check.stg_currency_column||'  currency_id,''45HC'',of_cost_1041
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:16 AND message_id=:17 AND '||rates_check.column_name||'=:18 AND of_cost_1041>0 AND status=:19 AND batch_id=:20
						)'
						USING pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
							  pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
							  pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
							  pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id;

					--RFC 184 - rate with 0 unit rate not to be uploaded
                    ELSIF rates_check.matrix_type in ('OF_FCL_Exp','OF_FCL_Exp_ADHOC') AND rates_check.cost_type_id=48  THEN
						EXECUTE IMMEDIATE 'INSERT INTO t_inb_rates_details(rates_det_id,rates_id,unit_type,range_from,range_to,currency_id,container_type,unit_rate,
						creation_date,modification_date,last_modified_by,active_status,flat_rate,free_days,cost_type_id,weightranges)
						SELECT INB_RATES_DET_SEQ.NEXTVAL,'||lv_rates_seq||' rates_id,'''||lv_unit_type||''' unit_type,NULL range_from, NULL range_to,currency_id,container_type,unit_rate,
						SYSDATE creation_date,SYSDATE modification_date,'''||lv_last_modified_by||''' last_modified_by,''Y'' active_status,NULL flat_rate,NULL free_days, NULL cost_type_id,NULL weightranges
						FROM
						(
						SELECT '||rates_check.stg_currency_column||'  currency_id,''20GP'' container_type,of_cost_1048 unit_rate
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:1 AND message_id=:2 AND '||rates_check.column_name||'=:3 AND of_cost_1048>0 AND status=:4 AND batch_id=:5
						UNION ALL
						SELECT '||rates_check.stg_currency_column||'  currency_id,''40GP'',of_cost_1048
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:6 AND message_id=:7 AND '||rates_check.column_name||'=:8 AND of_cost_1048>0 AND status=:9 AND batch_id=:10
						UNION ALL
						SELECT '||rates_check.stg_currency_column||'  currency_id,''40HC'',of_cost_1048
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:11 AND message_id=:12 AND '||rates_check.column_name||'=:13 AND of_cost_1048>0 AND status=:14 AND batch_id=:15
						UNION ALL
						SELECT '||rates_check.stg_currency_column||'  currency_id,''45HC'',of_cost_1048
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:16 AND message_id=:17 AND '||rates_check.column_name||'=:18 AND of_cost_1048>0 AND status=:19 AND batch_id=:20
						)'
						USING pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
							  pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
							  pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
							  pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id;

					--RFC 184 - rate with 0 unit rate not to be uploaded
                    ELSIF rates_check.matrix_type in ('OF_FCL_Origin','OF_FCL_Origin_ADHOC') AND rates_check.cost_type_id=1  THEN
						EXECUTE IMMEDIATE 'INSERT INTO t_inb_rates_details(rates_det_id,rates_id,unit_type,range_from,range_to,currency_id,container_type,unit_rate,
						creation_date,modification_date,last_modified_by,active_status,flat_rate,free_days,cost_type_id,weightranges)
						SELECT INB_RATES_DET_SEQ.NEXTVAL,'||lv_rates_seq||' rates_id,'''||lv_unit_type||''' unit_type,NULL range_from, NULL range_to,currency_id,container_type,unit_rate,
						SYSDATE creation_date,SYSDATE modification_date,'''||lv_last_modified_by||''' last_modified_by,''Y'' active_status,NULL flat_rate,NULL free_days, NULL cost_type_id,NULL weightranges
						FROM
						(
						SELECT '||rates_check.stg_currency_column||'  currency_id,''20GP'' container_type ,of_orig_20DC_1000 unit_rate
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:1 AND message_id=:2 AND '||rates_check.column_name||'=:3 AND of_orig_20DC_1000 >0 AND status=:4 AND batch_id=:5
						UNION ALL
						SELECT '||rates_check.stg_currency_column||'  currency_id,''40GP'',of_orig_40DC_1000
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:6 AND message_id=:7 AND '||rates_check.column_name||'=:8 AND of_orig_40DC_1000 >0 AND status=:9 AND batch_id=:10
						UNION ALL
						SELECT '||rates_check.stg_currency_column||'  currency_id,''40HC'',of_orig_40HC_1000
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:11 AND message_id=:12 AND '||rates_check.column_name||'=:13 AND of_orig_40HC_1000 >0 AND status=:14 AND batch_id=:15
						UNION ALL
						SELECT '||rates_check.stg_currency_column||'  currency_id,''45HC'',of_orig_45HC_1000
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:16 AND message_id=:17 AND '||rates_check.column_name||'=:18 AND of_orig_45HC_1000 >0 AND status=:19 AND batch_id=:20
						)'
						USING pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
							  pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
							  pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
							  pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id;

                    --RFC 184 - rate with 0 unit rate not to be uploaded
					ELSIF rates_check.matrix_type in ('OF_MCC','OF_MCC_ADHOC') AND rates_check.cost_type_id=28  THEN
						EXECUTE IMMEDIATE 'INSERT INTO t_inb_rates_details(rates_det_id,rates_id,unit_type,range_from,range_to,currency_id,container_type,unit_rate,
						creation_date,modification_date,last_modified_by,active_status,flat_rate,free_days,cost_type_id,weightranges)
						SELECT INB_RATES_DET_SEQ.NEXTVAL,'||lv_rates_seq||' rates_id,'''||lv_unit_type||''' unit_type,NULL range_from,NULL range_to,currency_id,container_type,unit_rate,
						SYSDATE creation_date,SYSDATE modification_date,'''||lv_last_modified_by||''' last_modified_by,''Y'' active_status,NULL flat_rate,NULL free_days,NULL cost_type_id,NULL weightranges
						FROM
						(
						SELECT '||rates_check.stg_currency_column||' currency_id,''20GP'' container_type,of_cost_20DC_1028 unit_rate
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:1 AND message_id=:2 AND '||rates_check.column_name||'=:3 AND of_cost_20DC_1028>0 AND status=:4 AND batch_id=:5
						UNION ALL
						SELECT '||rates_check.stg_currency_column||' currency_id,''40GP'',of_cost_40DC_1028
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:6 AND message_id=:7 AND '||rates_check.column_name||'=:8 AND of_cost_40DC_1028>0 AND status=:9 AND batch_id=:10
						UNION ALL
						SELECT '||rates_check.stg_currency_column||' currency_id,''40HC'',of_cost_40HC_1028
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:11 AND message_id=:12 AND '||rates_check.column_name||'=:13 AND of_cost_40HC_1028>0 AND status=:14 AND batch_id=:15
						UNION ALL
						SELECT '||rates_check.stg_currency_column||' currency_id,''45HC'',of_cost_45HC_1028
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:16 AND message_id=:17 AND '||rates_check.column_name||'=:18 AND of_cost_45HC_1028>0 AND status=:19 AND batch_id=:20
						)'
						USING pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
							  pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
							  pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
							  pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id;

                    --RFC 184 - rate with 0 unit rate not to be uploaded
					ELSIF rates_check.matrix_type in ('OF_MCC','OF_MCC_ADHOC') AND rates_check.cost_type_id=29  THEN
						EXECUTE IMMEDIATE 'INSERT INTO t_inb_rates_details(rates_det_id,rates_id,unit_type,range_from,range_to,currency_id,container_type,unit_rate,
						creation_date,modification_date,last_modified_by,active_status,flat_rate,free_days,cost_type_id,weightranges)
						SELECT INB_RATES_DET_SEQ.NEXTVAL,'||lv_rates_seq||' rates_id ,'''||lv_unit_type||''' unit_type,NULL  range_from,NULL range_to,currency_id,container_type,unit_rate,
						SYSDATE creation_date,SYSDATE modification_date,'''||lv_last_modified_by||''' last_modified_by,''Y'' active_status,NULL  flat_rate,NULL  free_days,NULL cost_type_id,NULL weightranges
						FROM
						(
						SELECT '||rates_check.stg_currency_column||' currency_id,''20GP'' container_type,of_cost_20DC_1029 unit_rate
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:1 AND message_id=:2 AND '||rates_check.column_name||'=:3 AND of_cost_20DC_1029>0 AND status=:4 AND batch_id=:5
						UNION ALL
						SELECT '||rates_check.stg_currency_column||' currency_id,''40GP'',of_cost_40DC_1029
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:6 AND message_id=:7 AND '||rates_check.column_name||'=:8 AND of_cost_40DC_1029>0 AND status=:9 AND batch_id=:10
						UNION ALL
						SELECT '||rates_check.stg_currency_column||' currency_id,''40HC'',of_cost_40HC_1029
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:11 AND message_id=:12 AND '||rates_check.column_name||'=:13 AND of_cost_40HC_1029> 0 AND status=:14 AND batch_id=:15
						UNION ALL
						SELECT '||rates_check.stg_currency_column||' currency_id,''45HC'',of_cost_45HC_1029
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:16 AND message_id=:17 AND '||rates_check.column_name||'=:18 AND of_cost_45HC_1029>0 AND status=:19 AND batch_id=:20
						)'
						USING pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
							  pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
							  pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
							  pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id;

                    --RFC 184 - rate with 0 unit rate not to be uploaded
					ELSIF rates_check.matrix_type in ('OF_MCC','OF_MCC_ADHOC') AND rates_check.cost_type_id=30  THEN
						EXECUTE IMMEDIATE 'INSERT INTO t_inb_rates_details(rates_det_id,rates_id,unit_type,range_from,range_to,currency_id,container_type,unit_rate,
						creation_date,modification_date,last_modified_by,active_status,flat_rate,free_days,cost_type_id,weightranges)
						SELECT INB_RATES_DET_SEQ.NEXTVAL,'||lv_rates_seq||' rates_id,'''||lv_unit_type||''' unit_type,NULL range_from,NULL range_to,currency_id,container_type,unit_rate,
						SYSDATE creation_date,SYSDATE modification_date,'''||lv_last_modified_by||''' last_modified_by,''Y'' active_status,NULL flat_rate,NULL free_days,NULL cost_type_id,NULL weightranges
						FROM
						(
						SELECT '||rates_check.stg_currency_column||' currency_id,''20GP'' container_type,of_cost_20DC_1030 unit_rate
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:1 AND message_id=:2 AND '||rates_check.column_name||'=:3 AND of_cost_20DC_1030>0 AND status=:4 AND batch_id=:5
						UNION ALL
						SELECT '||rates_check.stg_currency_column||' currency_id,''40GP'',of_cost_40DC_1030
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:6 AND message_id=:7 AND '||rates_check.column_name||'=:8 AND of_cost_40DC_1030>0 AND status=:9 AND batch_id=:10
						UNION ALL
						SELECT '||rates_check.stg_currency_column||' currency_id,''40HC'',of_cost_40HC_1030
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:11 AND message_id=:12 AND '||rates_check.column_name||'=:13 AND of_cost_40HC_1030>0 AND status=:14 AND batch_id=:15
						UNION ALL
						SELECT '||rates_check.stg_currency_column||' currency_id,''45HC'',of_cost_45HC_1030
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:16 AND message_id=:17 AND '||rates_check.column_name||'=:18 AND of_cost_45HC_1030>0 AND status=:19 AND batch_id=:20
						)'
						USING pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
							  pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
							  pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
							  pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id;

                    --RFC 184 - rate with 0 unit rate not to be uploaded
					ELSIF rates_check.matrix_type IN ('OF_FCL_LCL_Origin3','OF_FCLv2','OF_FCLv2_ADHOC') AND rates_check.cost_type_id=2  THEN
						EXECUTE IMMEDIATE 'INSERT INTO t_inb_rates_details(rates_det_id,rates_id,unit_type,range_from,range_to,currency_id,container_type,unit_rate,
						creation_date,modification_date,last_modified_by,active_status,flat_rate,free_days,cost_type_id,weightranges)
						SELECT INB_RATES_DET_SEQ.NEXTVAL,'||lv_rates_seq||' rates_id,'''||lv_unit_type||''' unit_type,NULL range_from,NULL range_to,currency_id,container_type,unit_rate,
						SYSDATE creation_date,SYSDATE modification_date,'''||lv_last_modified_by||''' last_modified_by,''Y'' active_status,NULL flat_rate,NULL free_days,NULL cost_type_id,NULL weightranges
						FROM
						(
						SELECT '||rates_check.stg_currency_column||' currency_id,''20GP'' container_type,of_orig_20GP_1009 unit_rate
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:1 AND message_id=:2 AND '||rates_check.column_name||'=:3 AND of_orig_20GP_1009>0  AND status=:4 AND batch_id=:5
						UNION ALL
						SELECT '||rates_check.stg_currency_column||' currency_id,''40GP'',of_orig_40GP_1009
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:6 AND message_id=:7 AND '||rates_check.column_name||'=:8 AND of_orig_40GP_1009>0 AND status=:9 AND batch_id=:10
						UNION ALL
						SELECT '||rates_check.stg_currency_column||' currency_id,''40HC'',of_orig_40HC_1009
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:11 AND message_id=:12 AND '||rates_check.column_name||'=:13 AND of_orig_40HC_1009>0 AND status=:14 AND batch_id=:15
						UNION ALL
						SELECT '||rates_check.stg_currency_column||' currency_id,''45HC'',of_orig_45HC_1009
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:16 AND message_id=:17 AND '||rates_check.column_name||'=:18 AND of_orig_45HC_1009>0 AND status=:19 AND batch_id=:20
						)'
						USING pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
							  pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
							  pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
							  pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id;

					ELSIF rates_check.matrix_type='OF_FCL_LCL_Origin3' AND rates_check.cost_type_id=2  THEN
						EXECUTE IMMEDIATE 'INSERT INTO t_inb_rates_details(rates_det_id,rates_id,unit_type,range_from,range_to,currency_id,container_type,unit_rate,
						creation_date,modification_date,last_modified_by,active_status,flat_rate,free_days,cost_type_id,weightranges)
						SELECT INB_RATES_DET_SEQ.NEXTVAL,'||lv_rates_seq||' rates_id ,'''||lv_unit_type||''' unit_type,NULL range_from,NULL range_to,currency_id,container_type,unit_rate,
						SYSDATE creation_date,SYSDATE modification_date,'''||lv_last_modified_by||''' last_modified_by,''Y'' active_status,NULL flat_rate,NULL free_days,NULL cost_type_id,NULL weightranges
						FROM
						(
						SELECT '||rates_check.stg_currency_column||' currency_id,''20GP'' container_type,of_orig_20GP_1009
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:1 AND message_id=:2 AND '||rates_check.column_name||'=:3 AND of_orig_20GP_1009 IS NOT NULL AND status=:4 AND batch_id=:5
						UNION ALL
						SELECT '||rates_check.stg_currency_column||' currency_id,''40GP'',of_orig_40GP_1009
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:6 AND message_id=:7 AND '||rates_check.column_name||'=:8 AND of_orig_40GP_1009 IS NOT NULL AND status=:9 AND batch_id=:10
						UNION ALL
						SELECT '||rates_check.stg_currency_column||' currency_id,''40HC'',of_orig_40HC_1009
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:11 AND message_id=:12 AND '||rates_check.column_name||'=:13 AND of_orig_40HC_1009 IS NOT NULL AND status=:14 AND batch_id=:15
						UNION ALL
						SELECT '||rates_check.stg_currency_column||' currency_id,''45HC'',of_orig_45HC_1009
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:16 AND message_id=:17 AND '||rates_check.column_name||'=:18 AND of_orig_45HC_1009 IS NOT NULL AND status=:19 AND batch_id=:20
						)'
						USING pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
							  pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
							  pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
							  pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id;

					/*ELSIF rates_check.matrix_type in ('OF_MCC','OF_MCC_ADHOC') AND rates_check.cost_type_id=27  THEN

						EXECUTE IMMEDIATE 'INSERT INTO t_inb_rates_details(rates_det_id,rates_id,unit_type,range_from,range_to,currency_id,container_type,unit_rate,
						creation_date,modification_date,last_modified_by,active_status,flat_rate,free_days,cost_type_id,weightranges)
						SELECT INB_RATES_DET_SEQ.NEXTVAL,'||lv_rates_seq||' rates_id,'''||lv_unit_type||''' unit_type,range_from,range_to,currency_id,container_type,unit_rate,
						SYSDATE creation_date,SYSDATE modification_date,'''||lv_last_modified_by||''' last_modified_by,''Y'' active_status,NULL flat_rate,NULL free_days,NULL cost_type_id, NULL weightranges
						FROM
						(
						SELECT of_freedays_1027+1 range_from,9999 range_to,'||rates_check.stg_currency_column||'  currency_id,NULL container_type,of_cost_1027 unit_rate
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:1 AND message_id=:2 AND '||rates_check.column_name||'=:3 AND of_cost_1027 IS NOT NULL AND status=:4 AND batch_id=:5
						UNION ALL
						SELECT 0,of_freedays_1027,'||rates_check.stg_currency_column||'  currency_id,NULL,0
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:6 AND message_id=:7 AND '||rates_check.column_name||'=:8 AND of_cost_1027 IS NOT NULL AND status=:9 AND batch_id=:10
						)'
						USING pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
							  pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id;*/

					--RFC 184 - rate with 0 unit rate not to be uploaded
                    ELSIF rates_check.matrix_type in ('OF_LCL_Origin2','OF_LCL_Origin2_ADHOC') AND rates_check.cost_type_id=12  THEN

						EXECUTE IMMEDIATE 'INSERT INTO t_inb_rates_details(rates_det_id,rates_id,unit_type,range_from,range_to,currency_id,container_type,unit_rate,
						creation_date,modification_date,last_modified_by,active_status,flat_rate,free_days,cost_type_id,weightranges)
						SELECT INB_RATES_DET_SEQ.NEXTVAL,'||lv_rates_seq||' rates_id,'''||lv_unit_type||''' unit_type,range_from,range_to,currency_id,container_type,unit_rate,
						SYSDATE creation_date,SYSDATE modification_date,'''||lv_last_modified_by||''' last_modified_by,''Y'' active_status,NULL flat_rate,NULL free_days,NULL cost_type_id, NULL weightranges
						FROM
						(
						SELECT of_orig_freedays_1012+1 range_from,9999 range_to,'||rates_check.stg_currency_column||' currency_id,NULL container_type,of_orig_cost_1012 unit_rate
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:1 AND message_id=:2 AND '||rates_check.column_name||'=:3 AND COST_TYPE_ID_12 IS NOT NULL AND status=:4 AND batch_id=:5 AND of_orig_cost_1012>0
						UNION ALL
						SELECT 0,of_orig_freedays_1012,'||rates_check.stg_currency_column||' currency_id,NULL,0
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:6 AND message_id=:7 AND '||rates_check.column_name||'=:8 AND COST_TYPE_ID_12 IS NOT NULL AND status=:9 AND batch_id=:10
						)'
						USING pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
							  pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id;

                    --RFC 184 - rate with 0 unit rate not to be uploaded
					ELSIF rates_check.matrix_type in ('OF_MCC','OF_MCC_ADHOC') AND rates_check.cost_type_id=27  THEN

						EXECUTE IMMEDIATE 'INSERT INTO t_inb_rates_details(rates_det_id,rates_id,unit_type,range_from,range_to,currency_id,container_type,unit_rate,
						creation_date,modification_date,last_modified_by,active_status,flat_rate,free_days,cost_type_id,weightranges)
						SELECT INB_RATES_DET_SEQ.NEXTVAL,'||lv_rates_seq||' rates_id,'''||lv_unit_type||''' unit_type,range_from,range_to,currency_id,container_type,unit_rate,
						SYSDATE creation_date,SYSDATE modification_date,'''||lv_last_modified_by||''' last_modified_by,''Y'' active_status,NULL flat_rate,NULL free_days,NULL cost_type_id,NULL weightranges
						FROM
						(
						SELECT of_freedays_1027+1 range_from,9999 range_to,'||rates_check.stg_currency_column||' currency_id,NULL container_type,of_cost_1027 unit_rate
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:1 AND message_id=:2 AND '||rates_check.column_name||'=:3 AND of_cost_1027>0 AND status=:4 AND batch_id=:5
						UNION ALL
						SELECT 0,of_freedays_1027,'||rates_check.stg_currency_column||' currency_id,NULL,0
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:6 AND message_id=:7 AND '||rates_check.column_name||'=:8 AND of_cost_1027>0 AND status=:9 AND batch_id=:10)'
						USING pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
							  pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id;

                     --CR 89
                     --RFC 184 - rate with 0 unit rate not to be uploaded
                     ELSIF rates_check.matrix_type in ('OF_LCL','OF_LCL_ADHOC') AND rates_check.cost_type_id=18  THEN

						EXECUTE IMMEDIATE 'INSERT INTO t_inb_rates_details(rates_det_id,rates_id,unit_type,range_from,range_to,currency_id,container_type,unit_rate,
						creation_date,modification_date,last_modified_by,active_status,flat_rate,free_days,cost_type_id,weightranges)
						SELECT INB_RATES_DET_SEQ.NEXTVAL,'||lv_rates_seq||' rates_id,'''||lv_unit_type||''' unit_type,range_from,range_to,currency_id,container_type,unit_rate,
						SYSDATE creation_date,SYSDATE modification_date,'''||lv_last_modified_by||''' last_modified_by,''Y'' active_status,NULL flat_rate,NULL free_days,NULL cost_type_id, NULL weightranges
						FROM
						(
						SELECT of_freedays_1023+1 range_from,9999 range_to,'||rates_check.stg_currency_column||' currency_id,NULL container_type,OF_COST_1023 unit_rate
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:1 AND message_id=:2 AND '||rates_check.column_name||'=:3 AND COST_TYPE_ID_18 IS NOT NULL AND status=:4 AND batch_id=:5 AND OF_COST_1023>0
						UNION ALL
						SELECT 0,of_freedays_1023,'||rates_check.stg_currency_column||' currency_id,NULL,0
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:6 AND message_id=:7 AND '||rates_check.column_name||'=:8 AND COST_TYPE_ID_18 IS NOT NULL AND status=:9 AND batch_id=:10
						)'
						USING pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
							  pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id;

					--As per mail from Ashish about CR 111, LCL On carriage has min value that should be inserted in Flat rate column
                    --RFC 184 - rate with 0 unit rate not to be uploaded
					ELSIF rates_check.matrix_type in ('OF_LCL','OF_LCL_ADHOC') AND rates_check.cost_type_id=20  THEN
						EXECUTE IMMEDIATE 'INSERT INTO t_inb_rates_details(rates_det_id,rates_id,unit_type,range_from,range_to,currency_id,container_type,unit_rate,
						creation_date,modification_date,last_modified_by,active_status,flat_rate,free_days,cost_type_id,weightranges)
						SELECT INB_RATES_DET_SEQ.NEXTVAL,'||lv_rates_seq||' rates_id ,'''||lv_unit_type||''' unit_type,range_from,range_to,currency_id,container_type,unit_rate,
						SYSDATE creation_date,SYSDATE modification_date,'''||lv_last_modified_by||''' last_modified_by,''Y'' active_status,flat_rate flat_rate,NULL free_days,NULL cost_type_id,NULL weightranges
						FROM (
						SELECT 0 range_from,1.5 range_to,'||rates_check.stg_currency_column||' currency_id,NULL container_type,of_cost_range1_1025 unit_rate,of_costmin_1025 flat_rate
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:6 AND message_id=:7 AND '||rates_check.column_name||'=:8 AND of_cost_range1_1025>0 AND status=:9 AND batch_id=:10
						UNION ALL
						SELECT 1.5,3,'||rates_check.stg_currency_column||' currency_id,NULL,of_cost_range2_1025,of_costmin_1025
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:11 AND message_id=:12 AND '||rates_check.column_name||'=:13 AND of_cost_range2_1025>0 AND status=:14 AND batch_id=:15
						UNION ALL
						SELECT 3,4.5,'||rates_check.stg_currency_column||' currency_id,NULL,of_cost_range3_1025,of_costmin_1025
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:16 AND message_id=:17 AND '||rates_check.column_name||'=:18 AND of_cost_range3_1025>0 AND status=:19 AND batch_id=:20
						UNION ALL
						SELECT 4.5,6.1,'||rates_check.stg_currency_column||' currency_id,NULL,of_cost_range4_1025,of_costmin_1025
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:21 AND message_id=:22 AND '||rates_check.column_name||'=:23 AND of_cost_range4_1025>0 AND status=:34 AND batch_id=:25
						UNION ALL
						SELECT 6.1,7.6,'||rates_check.stg_currency_column||' currency_id,NULL,of_cost_range5_1025,of_costmin_1025
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:26 AND message_id=:27 AND '||rates_check.column_name||'=:28 AND of_cost_range5_1025>0 AND status=:29 AND batch_id=:30
						UNION ALL
						SELECT 7.6,9.1,'||rates_check.stg_currency_column||' currency_id,NULL,of_cost_range6_1025,of_costmin_1025
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:31 AND message_id=:32 AND '||rates_check.column_name||'=:33 AND of_cost_range6_1025>0 AND status=:34 AND batch_id=:35
						UNION ALL
						SELECT 9.1,10.6,'||rates_check.stg_currency_column||' currency_id,NULL,of_cost_range7_1025,of_costmin_1025
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:36 AND message_id=:37 AND '||rates_check.column_name||'=:38 AND of_cost_range7_1025>0 AND status=:39 AND batch_id=:40
						UNION ALL
						SELECT 10.6,12.1,'||rates_check.stg_currency_column||' currency_id,NULL,of_cost_range8_1025,of_costmin_1025
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:41 AND message_id=:42 AND '||rates_check.column_name||'=:43 AND of_cost_range8_1025>0 AND status=:44 AND batch_id=:45
						UNION ALL
						SELECT 12.1,20,'||rates_check.stg_currency_column||' currency_id,NULL,of_cost_range9_1025,of_costmin_1025
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:46 AND message_id=:47 AND '||rates_check.column_name||'=:48 AND of_cost_range9_1025>0 AND status=:49 AND batch_id=:50)
						'
						USING pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
							  pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
							  pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
							  pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
							  pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
							  pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
							  pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
							  pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
							  pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id
							  ;

				ELSIF rates_check.matrix_type in ('OF_FCL_DnD','OF_FCL_DnD_ADHOC') AND rates_check.cost_type_id=23  THEN
                --dbms_output.put_line('Inserting data into t_inb_rates_details');
						EXECUTE IMMEDIATE 'INSERT INTO t_inb_rates_details(rates_det_id,rates_id,unit_type,range_from,range_to,currency_id,container_type,unit_rate,
						creation_date,modification_date,last_modified_by,active_status,flat_rate,free_days,cost_type_id,weightranges)
						SELECT INB_RATES_DET_SEQ.NEXTVAL,'||lv_rates_seq||' rates_id , unit_type,range_from,range_to,currency_id,container_type,unit_rate,
						SYSDATE creation_date,SYSDATE modification_date,'''||lv_last_modified_by||''' last_modified_by,''Y'' active_status,NULL flat_rate,NULL free_days,NULL cost_type_id,NULL weightranges
						FROM
						(
						SELECT '||rates_check.stg_currency_column||' currency_id,''20GP'' container_type,dnd_dem_20gp_1020 unit_rate,dnd_dem_from_1020 range_from,dnd_dem_to_1020 range_to,''Demurrage'' unit_type
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:1 AND dd_group_id=:2 AND '||rates_check.column_name||'=:3 AND dnd_dem_20gp_1020 IS NOT NULL AND status=:4 AND batch_id=:5
						UNION ALL
						SELECT '||rates_check.stg_currency_column||' currency_id,''40GP'',dnd_dem_40gp_1020,dnd_dem_from_1020 range_from,dnd_dem_to_1020 range_to,''Demurrage'' unit_type
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:6 AND dd_group_id=:7 AND '||rates_check.column_name||'=:8 AND dnd_dem_40gp_1020 IS NOT NULL AND status=:9 AND batch_id=:10
						UNION ALL
						SELECT '||rates_check.stg_currency_column||' currency_id,''40HC'',dnd_dem_40hc_1020,dnd_dem_from_1020 range_from,dnd_dem_to_1020 range_to,''Demurrage'' unit_type
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:11 AND dd_group_id=:12 AND '||rates_check.column_name||'=:13 AND dnd_dem_40hc_1020 IS NOT NULL AND status=:14 AND batch_id=:15
						UNION ALL
						SELECT '||rates_check.stg_currency_column||' currency_id,''45HC'',dnd_dem_45hc_1020,dnd_dem_from_1020 range_from,dnd_dem_to_1020 range_to,''Demurrage'' unit_type
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:16 AND dd_group_id=:17 AND '||rates_check.column_name||'=:18 AND dnd_dem_45hc_1020 IS NOT NULL AND status=:19 AND batch_id=:20
						UNION ALL
						SELECT '||rates_check.stg_currency_column||' currency_id,''20GP'' container_type,dnd_det_20gp_1021,dnd_det_from_1021 range_from,dnd_det_to_1021 range_to,''Detention'' unit_type
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:21 AND dd_group_id=:22 AND '||rates_check.column_name||'=:23 AND dnd_det_20gp_1021 IS NOT NULL AND status=:24 AND batch_id=:25
						UNION ALL
						SELECT '||rates_check.stg_currency_column||' currency_id,''40GP'',dnd_det_40gp_1021,dnd_det_from_1021 range_from,dnd_det_to_1021 range_to,''Detention'' unit_type
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:26 AND dd_group_id=:27 AND '||rates_check.column_name||'=:28 AND dnd_det_40gp_1021 IS NOT NULL AND status=:29 AND batch_id=:30
						UNION ALL
						SELECT '||rates_check.stg_currency_column||' currency_id,''40HC'',dnd_det_40hc_1021,dnd_det_from_1021 range_from,dnd_det_to_1021 range_to,''Detention'' unit_type
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:31 AND dd_group_id=:32 AND '||rates_check.column_name||'=:33 AND dnd_det_40hc_1021 IS NOT NULL AND status=:34 AND batch_id=:35
						UNION ALL
						SELECT '||rates_check.stg_currency_column||' currency_id,''45HC'',dnd_det_45hc_1021,dnd_det_from_1021 range_from,dnd_det_to_1021 range_to,''Detention'' unit_type
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:36 AND dd_group_id=:37 AND '||rates_check.column_name||'=:38 AND dnd_det_45hc_1021 IS NOT NULL AND status=:39 AND batch_id=:40
						UNION ALL
						SELECT '||rates_check.stg_currency_column||' currency_id,''20GP'' container_type,dnd_prtstrg_20gp_1023,dnd_prtstrg_from_1023 range_from,dnd_prtstrg_to_1023 range_to,''Local Port Storage'' unit_type
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:41 AND dd_group_id=:42 AND '||rates_check.column_name||'=:43 AND dnd_prtstrg_20gp_1023 IS NOT NULL AND status=:44 AND batch_id=:45
						UNION ALL
						SELECT '||rates_check.stg_currency_column||' currency_id,''40GP'',dnd_prtstrg_40gp_1023,dnd_prtstrg_from_1023 range_from,dnd_prtstrg_to_1023 range_to,''Local Port Storage'' unit_type
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:46 AND dd_group_id=:47 AND '||rates_check.column_name||'=:48 AND dnd_prtstrg_40gp_1023 IS NOT NULL AND status=:49 AND batch_id=:50
						UNION ALL
						SELECT '||rates_check.stg_currency_column||' currency_id,''40HC'',dnd_prtstrg_40hc_1023,dnd_prtstrg_from_1023 range_from,dnd_prtstrg_to_1023 range_to,''Local Port Storage'' unit_type
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:51 AND dd_group_id=:52 AND '||rates_check.column_name||'=:53 AND dnd_prtstrg_40hc_1023 IS NOT NULL AND status=:54 AND batch_id=:55
						UNION ALL
						SELECT '||rates_check.stg_currency_column||' currency_id,''45HC'',dnd_prtstrg_45hc_1023,dnd_prtstrg_from_1023 range_from,dnd_prtstrg_to_1023 range_to,''Local Port Storage'' unit_type
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:56 AND dd_group_id=:57 AND '||rates_check.column_name||'=:58 AND dnd_prtstrg_45hc_1023 IS NOT NULL AND status=:59 AND batch_id=:60
						)'
						USING pi_json_message_id,pi_dd_grouping_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
							  pi_json_message_id,pi_dd_grouping_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
							  pi_json_message_id,pi_dd_grouping_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
							  pi_json_message_id,pi_dd_grouping_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,

							  pi_json_message_id,pi_dd_grouping_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
							  pi_json_message_id,pi_dd_grouping_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
							  pi_json_message_id,pi_dd_grouping_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
							  pi_json_message_id,pi_dd_grouping_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,

							  pi_json_message_id,pi_dd_grouping_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
							  pi_json_message_id,pi_dd_grouping_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
							  pi_json_message_id,pi_dd_grouping_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
							  pi_json_message_id,pi_dd_grouping_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id;


                --RFC 167
                ELSIF  rates_check.matrix_type in ('TRUCK_COMBINED','TRUCK_COMBINED_ADHOC') AND rates_check.cost_type_id =220
                THEN
                  EXECUTE IMMEDIATE 'INSERT INTO t_inb_rates_details(rates_det_id,rates_id,unit_type,range_from,range_to,currency_id,container_type,unit_rate,
						creation_date,modification_date,last_modified_by,active_status,flat_rate,free_days,cost_type_id,weightranges)
						SELECT INB_RATES_DET_SEQ.NEXTVAL,'||lv_rates_seq||' rates_id ,'''||lv_unit_type||''' unit_type,range_from,range_to,currency_id,container_type,unit_rate,
						SYSDATE creation_date,SYSDATE modification_date,'''||lv_last_modified_by||''' last_modified_by,''Y'' active_status,NULL flat_rate,NULL free_days,:50 cost_type_id,weightranges
						FROM (
						SELECT 0 range_from,3 range_to,'||rates_check.stg_currency_column||' currency_id,NULL container_type,TR_LTL_0_3_CBM_3011 unit_rate,NULL flat_rate, ''0_3'' weightranges
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:1 AND message_id=:2 AND TR_LTL_0_3_CBM_3011 IS NOT NULL AND '||rates_check.column_name||'=:3 AND status=:4 AND batch_id=:5
						UNION ALL
                        SELECT 3.1 range_from,5.0 range_to,'||rates_check.stg_currency_column||' currency_id,NULL container_type,TR_LTL_3_5_CBM_3011 unit_rate,NULL flat_rate, ''3.1_5.0'' weightranges
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:6 AND message_id=:7 AND TR_LTL_3_5_CBM_3011 IS NOT NULL AND '||rates_check.column_name||'=:8 AND status=:9 AND batch_id=:10
                        UNION ALL
						SELECT 5.1 range_from,10.0 range_to,'||rates_check.stg_currency_column||' currency_id,NULL container_type,TR_LTL_5_10_CBM_3011 unit_rate,NULL flat_rate, ''5.1_10'' weightranges
                        FROM t_inb_keelvar_rate_stg WHERE json_message_id=:11 AND message_id=:12 AND TR_LTL_5_10_CBM_3011 IS NOT NULL AND '||rates_check.column_name||'=:13 AND status=:14 AND batch_id=:15
                        UNION ALL
                        SELECT 10.1 range_from,15.0 range_to,'||rates_check.stg_currency_column||' currency_id,NULL container_type,TR_LTL_10_15_CBM_3011 unit_rate,NULL flat_rate, ''10.1_15'' weightranges
                        FROM t_inb_keelvar_rate_stg WHERE json_message_id=:16 AND message_id=:17 AND TR_LTL_10_15_CBM_3011 IS NOT NULL AND '||rates_check.column_name||'=:18 AND status=:19 AND batch_id=:20
                        UNION ALL
                        SELECT 15.1 range_from,25.0 range_to,'||rates_check.stg_currency_column||' currency_id,NULL container_type,TR_LTL_15_25_CBM_3011 unit_rate,NULL flat_rate, ''15.1_25'' weightranges
                        FROM t_inb_keelvar_rate_stg WHERE json_message_id=:21 AND message_id=:22 AND TR_LTL_15_25_CBM_3011 IS NOT NULL AND '||rates_check.column_name||'=:23 AND status=:24 AND batch_id=:25
                        UNION ALL
                        SELECT 25.1 range_from,30.0 range_to,'||rates_check.stg_currency_column||' currency_id,NULL container_type,TR_LTL_25_30_CBM_3011 unit_rate,NULL flat_rate, ''25.1_30'' weightranges
                        FROM t_inb_keelvar_rate_stg WHERE json_message_id=:26 AND message_id=:27 AND TR_LTL_25_30_CBM_3011 IS NOT NULL AND '||rates_check.column_name||'=:28 AND status=:29 AND batch_id=:30
                        UNION ALL
                        SELECT 30.1 range_from,50.0 range_to,'||rates_check.stg_currency_column||' currency_id,NULL container_type,TR_LTL_30_50_CBM_3011 unit_rate,NULL flat_rate, ''30.1_50'' weightranges
                        FROM t_inb_keelvar_rate_stg WHERE json_message_id=:31 AND message_id=:32 AND TR_LTL_30_50_CBM_3011 IS NOT NULL AND '||rates_check.column_name||'=:33 AND status=:34 AND batch_id=:35
                        UNION ALL
                        SELECT 50.1 range_from,60.0 range_to,'||rates_check.stg_currency_column||' currency_id,NULL container_type,TR_LTL_50_60_CBM_3011 unit_rate,NULL flat_rate, ''50.1_60'' weightranges
                        FROM t_inb_keelvar_rate_stg WHERE json_message_id=:36 AND message_id=:37 AND TR_LTL_50_60_CBM_3011 IS NOT NULL AND '||rates_check.column_name||'=:38 AND status=:39 AND batch_id=:40
                        UNION ALL
                        SELECT 60.1 range_from,NULL range_to,'||rates_check.stg_currency_column||' currency_id,NULL container_type,TR_LTL_60_ABOVE_CBM_3011 unit_rate,NULL flat_rate, ''60.1_above'' weightranges
                        FROM t_inb_keelvar_rate_stg WHERE json_message_id=:41 AND message_id=:42 AND TR_LTL_60_ABOVE_CBM_3011 IS NOT NULL AND '||rates_check.column_name||'=:43 AND status=:44 AND batch_id=:45)'
                        USING
                        rates_check.cost_type_id,
                        pi_json_message_id, pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
                        pi_json_message_id, pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
                        pi_json_message_id, pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
                        pi_json_message_id, pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
                        pi_json_message_id, pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
                        pi_json_message_id, pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
                        pi_json_message_id, pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
                        pi_json_message_id, pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
                        pi_json_message_id, pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id;

                ELSIF rates_check.matrix_type in ('TRUCK_COMBINED','TRUCK_COMBINED_ADHOC')  AND rates_check.cost_type_id in (217, 218, 219, 221, 222, 223)
                THEN
                EXECUTE IMMEDIATE 'INSERT INTO t_inb_rates_details(rates_det_id,rates_id,unit_type,range_from,range_to,currency_id,container_type,
                                                                   unit_rate,creation_date,modification_date,last_modified_by,active_status,flat_rate,
                                                                   free_days,cost_type_id,allocation)
                                   SELECT INB_RATES_DET_SEQ.NEXTVAL,'||lv_rates_seq||' rates_id,'''||lv_unit_type||''' unit_type,NULL range_from,NULL range_to,currency_id,NULL container_type,
                                                                    '||rates_check.stg_column_name||' unit_rate,SYSDATE creation_date,SYSDATE modification_date,'''||lv_last_modified_by||''' last_modified_by,''Y'' active_status,NULL flat_rate,
                                                                            NULL free_days ,:2 cost_type_id, allocation
                                   FROM t_inb_keelvar_rate_stg
                                   WHERE json_message_id=:3  AND message_id=:4 AND '||rates_check.column_name||'=:5 AND status=:6 AND batch_id=:7'
                                   USING rates_check.cost_type_id,pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status,pi_batch_id;

                ELSIF rates_check.matrix_type in ('TRUCK_COMBINED','TRUCK_COMBINED_ADHOC')  AND rates_check.cost_type_id in (209, 210, 211, 212, 213, 214, 215 )
                THEN
                EXECUTE IMMEDIATE 'INSERT INTO t_inb_rates_details(rates_det_id,rates_id,unit_type,range_from,range_to,currency_id,container_type,
                                                                   unit_rate,creation_date,modification_date,last_modified_by,active_status,flat_rate,
                                                                   free_days,cost_type_id,allocation)
                                   SELECT INB_RATES_DET_SEQ.NEXTVAL,'||lv_rates_seq||' rates_id,'''||lv_unit_type||''' unit_type,NULL range_from,NULL range_to,currency_id,NULL container_type,
                                                                    '||rates_check.stg_column_name||' unit_rate,SYSDATE creation_date,SYSDATE modification_date,'''||lv_last_modified_by||''' last_modified_by,''Y'' active_status,NULL flat_rate,
                                                                            CASE WHEN  :1 = 211 THEN TR_WHS_STORAGE_FREE_DAYS_3002 ELSE NULL END free_days ,:2 cost_type_id, allocation
                                   FROM t_inb_keelvar_rate_stg
                                   WHERE json_message_id=:3  AND message_id=:4 AND '||rates_check.column_name||'=:5 AND status=:6 AND batch_id=:7'
                                   USING rates_check.cost_type_id,rates_check.cost_type_id,pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status,pi_batch_id;
                --RFC 167 Ends

				--GLC250 - Origin_Inland_Trucking
				ELSIF rates_check.matrix_type in ('OF_FCL_ORIGIN_2020','OF_FCL_ORIGIN_2020_ADHOC') AND rates_check.cost_type_id=1  THEN
						EXECUTE IMMEDIATE 'INSERT INTO t_inb_rates_details(rates_det_id,rates_id,unit_type,range_from,range_to,currency_id,container_type,unit_rate,
						creation_date,modification_date,last_modified_by,active_status,flat_rate,free_days,cost_type_id,weightranges)
						SELECT INB_RATES_DET_SEQ.NEXTVAL,'||lv_rates_seq||' rates_id,'''||lv_unit_type||''' unit_type,NULL range_from, NULL range_to,currency_id,container_type,unit_rate,
						SYSDATE creation_date,SYSDATE modification_date,'''||lv_last_modified_by||''' last_modified_by,''Y'' active_status,NULL flat_rate,NULL free_days, NULL cost_type_id,NULL weightranges
						FROM
						(
						SELECT '||rates_check.stg_currency_column||'  currency_id,''20GP'' container_type ,of_orig_20DC_1000 unit_rate
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:1 AND message_id=:2 AND '||rates_check.column_name||'=:3 AND of_orig_20DC_1000 >0 AND status=:4 AND batch_id=:5
						UNION ALL
						SELECT '||rates_check.stg_currency_column||'  currency_id,''40GP'',of_orig_40DC_1000
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:6 AND message_id=:7 AND '||rates_check.column_name||'=:8 AND of_orig_40DC_1000 >0 AND status=:9 AND batch_id=:10
						UNION ALL
						SELECT '||rates_check.stg_currency_column||'  currency_id,''40HC'',of_orig_40HC_1000
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:11 AND message_id=:12 AND '||rates_check.column_name||'=:13 AND of_orig_40HC_1000 >0 AND status=:14 AND batch_id=:15
						UNION ALL
						SELECT '||rates_check.stg_currency_column||'  currency_id,''45HC'',of_orig_45HC_1000
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:16 AND message_id=:17 AND '||rates_check.column_name||'=:18 AND of_orig_45HC_1000 >0 AND status=:19 AND batch_id=:20
						UNION ALL
						SELECT '||rates_check.stg_currency_column||'  currency_id,''40HREF'',of_orig_40NOR_1000
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:21 AND message_id=:22 AND '||rates_check.column_name||'=:23 AND of_orig_40NOR_1000 >0 AND status=:24 AND batch_id=:25
						)'
						USING pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
							  pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
							  pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
							  pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
							  pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id;

                      ELSIF rates_check.matrix_type IN ('OF_FCL_EXP_2022','OF_FCL_EXP_2022_ADHOC','RAIL_2020','RAIL_2020_ADHOC') AND rates_check.cost_type_id=2  THEN
						EXECUTE IMMEDIATE 'INSERT INTO t_inb_rates_details(rates_det_id,rates_id,unit_type,range_from,range_to,currency_id,container_type,unit_rate,
						creation_date,modification_date,last_modified_by,active_status,flat_rate,free_days,cost_type_id,weightranges)
						SELECT INB_RATES_DET_SEQ.NEXTVAL,'||lv_rates_seq||' rates_id,'''||lv_unit_type||''' unit_type,NULL range_from,NULL range_to,currency_id,container_type,unit_rate,
						SYSDATE creation_date,SYSDATE modification_date,'''||lv_last_modified_by||''' last_modified_by,''Y'' active_status,NULL flat_rate,NULL free_days,NULL cost_type_id,NULL weightranges
						FROM
						(
						SELECT '||rates_check.stg_currency_column||' currency_id,''20GP'' container_type,of_orig_20GP_1009 unit_rate
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:1 AND message_id=:2 AND '||rates_check.column_name||'=:3 AND of_orig_20GP_1009>0  AND status=:4 AND batch_id=:5
						UNION ALL
						SELECT '||rates_check.stg_currency_column||' currency_id,''40GP'',of_orig_40GP_1009
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:6 AND message_id=:7 AND '||rates_check.column_name||'=:8 AND of_orig_40GP_1009>0 AND status=:9 AND batch_id=:10
						UNION ALL
						SELECT '||rates_check.stg_currency_column||' currency_id,''40HC'',of_orig_40HC_1009
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:11 AND message_id=:12 AND '||rates_check.column_name||'=:13 AND of_orig_40HC_1009>0 AND status=:14 AND batch_id=:15
						UNION ALL
						SELECT '||rates_check.stg_currency_column||' currency_id,''45HC'',of_orig_45HC_1009
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:16 AND message_id=:17 AND '||rates_check.column_name||'=:18 AND of_orig_45HC_1009>0 AND status=:19 AND batch_id=:20
						UNION ALL
						SELECT '||rates_check.stg_currency_column||' currency_id,''40HREF'',of_orig_40NOR_1009
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:21 AND message_id=:22 AND '||rates_check.column_name||'=:23 AND of_orig_40NOR_1009>0 AND status=:24 AND batch_id=:25
						)'
						USING pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
							  pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
							  pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
							  pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
                              pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id;

                       ELSIF rates_check.matrix_type IN ('OF_FCL_EXP_2022','OF_FCL_EXP_2022_ADHOC','RAIL_2020','RAIL_2020_ADHOC') AND rates_check.cost_type_id=13 THEN
						EXECUTE IMMEDIATE 'INSERT INTO t_inb_rates_details(rates_det_id,rates_id,unit_type,range_from,range_to,currency_id,container_type,unit_rate,
						creation_date,modification_date,last_modified_by,active_status,flat_rate,free_days,cost_type_id,weightranges)
						SELECT INB_RATES_DET_SEQ.NEXTVAL,rates_id,unit_type,range_from,range_to,currency_id,container_type,unit_rate,
						creation_date,modification_date,last_modified_by,active_status,flat_rate,free_days,cost_type_id,weightranges
						FROM
						(
						SELECT '||lv_rates_seq||' rates_id,'''||lv_unit_type||''' unit_type,NULL range_from,NULL range_to,'||rates_check.stg_currency_column||' currency_id,''20GP'' container_type,of_20GP unit_rate,SYSDATE creation_date,
						SYSDATE modification_date,'''||lv_last_modified_by||''' last_modified_by,''Y'' active_status,NULL flat_rate,NULL free_days,NULL cost_type_id,NULL weightranges
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:1 AND message_id=:2 AND '||rates_check.column_name||'=:3 AND of_20GP>0 AND status=:4 AND batch_id=:5
						UNION ALL
						SELECT '||lv_rates_seq||','''||lv_unit_type||''',NULL,NULL,'||rates_check.stg_currency_column||' currency_id,''40GP'',of_40GP,SYSDATE,SYSDATE,'''||lv_last_modified_by||''',''Y'',NULL,NULL,NULL,NULL
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:6 AND message_id=:7 AND '||rates_check.column_name||'=:8 AND of_40GP>0 AND status=:9 AND batch_id=:10
						UNION ALL
						SELECT '||lv_rates_seq||','''||lv_unit_type||''',NULL,NULL,'||rates_check.stg_currency_column||' currency_id,''40HC'',of_40HC,SYSDATE,SYSDATE,'''||lv_last_modified_by||''',''Y'',NULL,NULL,NULL,NULL
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:11 AND message_id=:12 AND '||rates_check.column_name||'=:13 AND of_40HC>0 AND status=:14 AND batch_id=:15
						UNION ALL
						SELECT '||lv_rates_seq||','''||lv_unit_type||''',NULL,NULL,'||rates_check.stg_currency_column||'  currency_id,''45HC'',of_45HC,SYSDATE,SYSDATE,'''||lv_last_modified_by||''',''Y'',NULL,NULL,NULL,NULL
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:16 AND message_id=:17 AND '||rates_check.column_name||'=:18 AND of_45HC>0 AND status=:19 AND batch_id=:20
						UNION ALL
						SELECT '||lv_rates_seq||','''||lv_unit_type||''',NULL,NULL,'||rates_check.stg_currency_column||'  currency_id,''40HREF'',of_40NOR,SYSDATE,SYSDATE,'''||lv_last_modified_by||''',''Y'',NULL,NULL,NULL,NULL
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:21 AND message_id=:22 AND '||rates_check.column_name||'=:23 AND of_40NOR>0 AND status=:24 AND batch_id=:25
						)'
						USING pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
							  pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
							  pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
							  pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
                              pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id;

                     ELSIF rates_check.matrix_type IN ('OF_FCL_EXP_2022','OF_FCL_EXP_2022_ADHOC','RAIL_2020','RAIL_2020_ADHOC') AND rates_check.cost_type_id=20 THEN
                     --AND INSTR(rates_check.column_name,'TRUCK')>0 THEN
						EXECUTE IMMEDIATE 'INSERT INTO t_inb_rates_details(rates_det_id,rates_id,unit_type,range_from,range_to,currency_id,container_type,unit_rate,
						creation_date,modification_date,last_modified_by,active_status,flat_rate,free_days,cost_type_id,weightranges)
						SELECT INB_RATES_DET_SEQ.NEXTVAL,'||lv_rates_seq||' rates_id,'''||lv_unit_type||''' unit_type,NULL range_from, NULL range_to,currency_id,container_type,unit_rate,
						SYSDATE creation_date,SYSDATE modification_date,'''||lv_last_modified_by||''' last_modified_by,''Y'' active_status,NULL flat_rate,NULL free_days, NULL cost_type_id,NULL weightranges
						FROM
						(
						SELECT '||rates_check.stg_currency_column||'  currency_id,''20GP'' container_type,
                        oc_20GP_truck unit_rate
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:1 AND message_id=:2 AND '||rates_check.column_name||'=:3 AND oc_20GP_truck>0 AND status=:4 AND batch_id=:5
						UNION
						SELECT '||rates_check.stg_currency_column||'  currency_id,''40GP'',
                        oc_40GP_truck
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:6 AND message_id=:7 AND '||rates_check.column_name||'=:8 AND oc_40GP_truck>0 AND status=:9 AND batch_id=:10
						UNION
						SELECT '||rates_check.stg_currency_column||'  currency_id,''40HC'',
                        oc_40HC_truck
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:11 AND message_id=:12 AND '||rates_check.column_name||'=:13 AND oc_40HC_truck>0 AND status=:14 AND batch_id=:15
						UNION ALL
						SELECT '||rates_check.stg_currency_column||'  currency_id,''45HC'',
                        oc_45HC_truck
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:16 AND message_id=:17 AND '||rates_check.column_name||'=:18 AND oc_45HC_truck>0 AND status=:19 AND batch_id=:20
                        UNION ALL
                        SELECT '||rates_check.stg_currency_column||'  currency_id,''40HREF'',
                        oc_40NOR_truck
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:21 AND message_id=:22 AND '||rates_check.column_name||'=:23 AND oc_40NOR_truck>0 AND status=:24 AND batch_id=:25
                        )'
						USING pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
							  pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
							  pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
							  pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
                              pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id;

                  ELSIF rates_check.matrix_type IN ('OF_FCL_EXP_2022','OF_FCL_EXP_2022_ADHOC','RAIL_2020','RAIL_2020_ADHOC') AND rates_check.cost_type_id=15 THEN
						EXECUTE IMMEDIATE 'INSERT INTO t_inb_rates_details(rates_det_id,rates_id,unit_type,range_from,range_to,currency_id,container_type,unit_rate,
						creation_date,modification_date,last_modified_by,active_status,flat_rate,free_days,cost_type_id,weightranges)
						SELECT INB_RATES_DET_SEQ.NEXTVAL,'||lv_rates_seq||' rates_id,'''||lv_unit_type||''' unit_type,NULL range_from, NULL range_to,currency_id,container_type,unit_rate,
						SYSDATE creation_date,SYSDATE modification_date,'''||lv_last_modified_by||''' last_modified_by,''Y'' active_status,NULL flat_rate,NULL free_days, NULL cost_type_id,NULL weightranges
						FROM
						(
						SELECT '||rates_check.stg_currency_column||'  currency_id,''20GP'' container_type ,dthc_20GP unit_rate
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:1 AND message_id=:2 AND '||rates_check.column_name||'=:3 AND dthc_20GP>0 AND status=:4 AND batch_id=:5
						UNION ALL
						SELECT '||rates_check.stg_currency_column||'  currency_id,''40GP'',dthc_40GP
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:6 AND message_id=:7 AND '||rates_check.column_name||'=:8 AND dthc_40GP>0 AND status=:9 AND batch_id=:10
						UNION ALL
						SELECT '||rates_check.stg_currency_column||'  currency_id,''40HC'',dthc_40HC
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:11 AND message_id=:12 AND '||rates_check.column_name||'=:13 AND dthc_40HC>0 AND status=:14 AND batch_id=:15
						UNION ALL
						SELECT '||rates_check.stg_currency_column||'  currency_id,''45HC'',dthc_45HC
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:16 AND message_id=:17 AND '||rates_check.column_name||'=:18 AND dthc_45HC>0 AND status=:19 AND batch_id=:20
                        UNION ALL
						SELECT '||rates_check.stg_currency_column||'  currency_id,''40HREF'',dthc_40NOR
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:21 AND message_id=:22 AND '||rates_check.column_name||'=:23 AND dthc_40NOR>0 AND status=:24 AND batch_id=:25
                        )'
						USING pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
							  pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
							  pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
							  pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
                              pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id;

                 ELSIF rates_check.matrix_type IN ('OF_FCL_EXP_2022','OF_FCL_EXP_2022_ADHOC', 'RAIL_2020','RAIL_2020_ADHOC') AND rates_check.cost_type_id=22 THEN
						EXECUTE IMMEDIATE 'INSERT INTO t_inb_rates_details(rates_det_id,rates_id,unit_type,range_from,range_to,currency_id,container_type,unit_rate,
						creation_date,modification_date,last_modified_by,active_status,flat_rate,free_days,cost_type_id,weightranges)
						SELECT INB_RATES_DET_SEQ.NEXTVAL,'||lv_rates_seq||' rates_id,:26 unit_type,NULL range_from, NULL range_to,currency_id,container_type,unit_rate,
						SYSDATE creation_date,SYSDATE modification_date,'''||lv_last_modified_by||''' last_modified_by,''Y'' active_status,NULL flat_rate, free_days, NULL cost_type_id,NULL weightranges
						FROM
						(
						SELECT '||rates_check.stg_currency_column||'  currency_id,''20GP'' container_type ,dnd_dem_20gp_1020 unit_rate, dnd_dem_to_1020 free_days
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:1 AND message_id=:2 AND '||rates_check.column_name||'=:3 AND dnd_dem_20gp_1020>0 AND status=:4 AND batch_id=:5
						UNION ALL
						SELECT '||rates_check.stg_currency_column||'  currency_id,''40GP'',dnd_dem_40gp_1020, dnd_dem_to_1020
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:6 AND message_id=:7 AND '||rates_check.column_name||'=:8 AND dnd_dem_40gp_1020>0 AND status=:9 AND batch_id=:10
						UNION ALL
						SELECT '||rates_check.stg_currency_column||'  currency_id,''40HC'',dnd_dem_40hc_1020, dnd_dem_to_1020
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:11 AND message_id=:12 AND '||rates_check.column_name||'=:13 AND dnd_dem_40hc_1020>0 AND status=:14 AND batch_id=:15
						UNION ALL
						SELECT '||rates_check.stg_currency_column||'  currency_id,''45HC'',dnd_dem_45hc_1020, dnd_dem_to_1020
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:16 AND message_id=:17 AND '||rates_check.column_name||'=:18 AND dnd_dem_45hc_1020>0 AND status=:19 AND batch_id=:20
                        UNION ALL
						SELECT '||rates_check.stg_currency_column||'  currency_id,''40HREF'',dnd_dem_40nor_1020, dnd_dem_to_1020
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:21 AND message_id=:22 AND '||rates_check.column_name||'=:23 AND dnd_dem_40nor_1020>0 AND status=:24 AND batch_id=:25
                        )'
						USING 'Demurrage',pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
							  pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
							  pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
							  pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
                              pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id;

                ELSIF rates_check.matrix_type IN ('OF_FCL_EXP_2022','OF_FCL_EXP_2022_ADHOC','RAIL_2020','RAIL_2020_ADHOC') AND rates_check.cost_type_id=18 THEN
						EXECUTE IMMEDIATE 'INSERT INTO t_inb_rates_details(rates_det_id,rates_id,unit_type,range_from,range_to,currency_id,container_type,unit_rate,
						creation_date,modification_date,last_modified_by,active_status,flat_rate,free_days,cost_type_id,weightranges)
						SELECT INB_RATES_DET_SEQ.NEXTVAL,'||lv_rates_seq||' rates_id,'''||lv_unit_type||''' unit_type,NULL range_from, NULL range_to,currency_id,container_type,unit_rate,
						SYSDATE creation_date,SYSDATE modification_date,'''||lv_last_modified_by||''' last_modified_by,''Y'' active_status,NULL flat_rate, free_days, NULL cost_type_id,NULL weightranges
						FROM
						(
						SELECT '||rates_check.stg_currency_column||'  currency_id,''20GP'' container_type ,dnd_prtstrg_20gp_1023 unit_rate, dnd_prtstrg_to_1023 free_days
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:1 AND message_id=:2 AND '||rates_check.column_name||'=:3 AND dnd_prtstrg_20gp_1023>0 AND status=:4 AND batch_id=:5
						UNION ALL
						SELECT '||rates_check.stg_currency_column||'  currency_id,''40GP'',dnd_prtstrg_40gp_1023, dnd_prtstrg_to_1023
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:6 AND message_id=:7 AND '||rates_check.column_name||'=:8 AND dnd_prtstrg_40gp_1023>0 AND status=:9 AND batch_id=:10
						UNION ALL
						SELECT '||rates_check.stg_currency_column||'  currency_id,''40HC'',dnd_prtstrg_40hc_1023, dnd_prtstrg_to_1023
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:11 AND message_id=:12 AND '||rates_check.column_name||'=:13 AND dnd_prtstrg_40hc_1023>0 AND status=:14 AND batch_id=:15
						UNION ALL
						SELECT '||rates_check.stg_currency_column||'  currency_id,''45HC'',dnd_prtstrg_45hc_1023, dnd_prtstrg_to_1023
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:16 AND message_id=:17 AND '||rates_check.column_name||'=:18 AND dnd_prtstrg_45hc_1023>0 AND status=:19 AND batch_id=:20
                        UNION ALL
						SELECT '||rates_check.stg_currency_column||'  currency_id,''40HREF'',dnd_prtstrg_40nor_1023, dnd_prtstrg_to_1023
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:21 AND message_id=:22 AND '||rates_check.column_name||'=:23 AND dnd_prtstrg_40nor_1023>0 AND status=:24 AND batch_id=:25
                        )'
						USING pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
							  pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
							  pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
							  pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
                              pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id;

                       ELSIF rates_check.matrix_type in ('RAIL_2020','RAIL_2020_ADHOC') AND rates_check.cost_type_id=1  THEN
						EXECUTE IMMEDIATE 'INSERT INTO t_inb_rates_details(rates_det_id,rates_id,unit_type,range_from,range_to,currency_id,container_type,unit_rate,
						creation_date,modification_date,last_modified_by,active_status,flat_rate,free_days,cost_type_id,weightranges)
						SELECT INB_RATES_DET_SEQ.NEXTVAL,'||lv_rates_seq||' rates_id,'''||lv_unit_type||''' unit_type,NULL range_from, NULL range_to,currency_id,container_type,unit_rate,
						SYSDATE creation_date,SYSDATE modification_date,'''||lv_last_modified_by||''' last_modified_by,''Y'' active_status,NULL flat_rate,NULL free_days, NULL cost_type_id,NULL weightranges
						FROM
						(
						SELECT '||rates_check.stg_currency_column||'  currency_id,''20GP'' container_type ,of_orig_20DC_1000 unit_rate
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:1 AND message_id=:2 AND '||rates_check.column_name||'=:3 AND of_orig_20DC_1000 >0 AND status=:4 AND batch_id=:5
						UNION ALL
						SELECT '||rates_check.stg_currency_column||'  currency_id,''40GP'',of_orig_40DC_1000
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:6 AND message_id=:7 AND '||rates_check.column_name||'=:8 AND of_orig_40DC_1000 >0 AND status=:9 AND batch_id=:10
						UNION ALL
						SELECT '||rates_check.stg_currency_column||'  currency_id,''40HC'',of_orig_40HC_1000
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:11 AND message_id=:12 AND '||rates_check.column_name||'=:13 AND of_orig_40HC_1000 >0 AND status=:14 AND batch_id=:15
						UNION ALL
						SELECT '||rates_check.stg_currency_column||'  currency_id,''45HC'',of_orig_45HC_1000
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:16 AND message_id=:17 AND '||rates_check.column_name||'=:18 AND of_orig_45HC_1000 >0 AND status=:19 AND batch_id=:20
						UNION ALL
						SELECT '||rates_check.stg_currency_column||'  currency_id,''40HREF'',of_orig_45HC_1000
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:21 AND message_id=:22 AND '||rates_check.column_name||'=:23 AND of_orig_40NOR_1000 >0 AND status=:24 AND batch_id=:25
						)'
						USING pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
							  pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
							  pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
							  pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
                              pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id;

                  ELSIF rates_check.matrix_type in ('OF_FCL_EXP_2022','OF_FCL_EXP_2022_ADHOC') AND rates_check.cost_type_id=122  THEN
                  	EXECUTE IMMEDIATE 'INSERT INTO t_inb_rates_details(rates_det_id,rates_id,unit_type,range_from,range_to,currency_id,container_type,unit_rate,
						creation_date,modification_date,last_modified_by,active_status,flat_rate,free_days,cost_type_id,weightranges)
						SELECT INB_RATES_DET_SEQ.NEXTVAL,'||lv_rates_seq||' rates_id,'''||lv_unit_type||''' unit_type,NULL range_from, NULL range_to,currency_id,container_type,unit_rate,
						SYSDATE creation_date,SYSDATE modification_date,'''||lv_last_modified_by||''' last_modified_by,''Y'' active_status,NULL flat_rate,NULL free_days, NULL cost_type_id,NULL weightranges
						FROM
						(
						SELECT '||rates_check.stg_currency_column||'  currency_id,''20GP'' container_type ,of_cost_1057 unit_rate
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:1 AND message_id=:2 AND '||rates_check.column_name||'=:3 AND of_cost_1057 >0 AND status=:4 AND batch_id=:5
						UNION ALL
						SELECT '||rates_check.stg_currency_column||'  currency_id,''40GP'',of_cost_1057
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:6 AND message_id=:7 AND '||rates_check.column_name||'=:8 AND of_cost_1057 >0 AND status=:9 AND batch_id=:10
						UNION ALL
						SELECT '||rates_check.stg_currency_column||'  currency_id,''40HC'',of_cost_1057
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:11 AND message_id=:12 AND '||rates_check.column_name||'=:13 AND of_cost_1057 >0 AND status=:14 AND batch_id=:15
						UNION ALL
						SELECT '||rates_check.stg_currency_column||'  currency_id,''45HC'',of_cost_1057
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:16 AND message_id=:17 AND '||rates_check.column_name||'=:18 AND of_cost_1057 >0 AND status=:19 AND batch_id=:20
						UNION ALL
						SELECT '||rates_check.stg_currency_column||'  currency_id,''40HREF'',of_cost_1057
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:21 AND message_id=:22 AND '||rates_check.column_name||'=:23 AND of_cost_1057 >0 AND status=:24 AND batch_id=:25
						)'
						USING pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
							  pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
							  pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
							  pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
                              pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id;

                   ELSIF rates_check.matrix_type in ('OF_FCL_EXP_2022','OF_FCL_EXP_2022_ADHOC') AND rates_check.cost_type_id=276  THEN
						EXECUTE IMMEDIATE 'INSERT INTO t_inb_rates_details(rates_det_id,rates_id,unit_type,range_from,range_to,currency_id,container_type,unit_rate,
						creation_date,modification_date,last_modified_by,active_status,flat_rate,free_days,cost_type_id,weightranges)
						SELECT INB_RATES_DET_SEQ.NEXTVAL,'||lv_rates_seq||' rates_id,'''||lv_unit_type||''' unit_type,NULL range_from, NULL range_to,currency_id,container_type,unit_rate,
						SYSDATE creation_date,SYSDATE modification_date,'''||lv_last_modified_by||''' last_modified_by,''Y'' active_status,NULL flat_rate, free_days, NULL cost_type_id,NULL weightranges
						FROM
						(
						SELECT '||rates_check.stg_currency_column||'  currency_id,''20GP'' container_type ,of_cost_1133 unit_rate, dest_unload_freetime_1133 free_days
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:1 AND message_id=:2 AND '||rates_check.column_name||'=:3 AND of_cost_1133 >0 AND status=:4 AND batch_id=:5
						UNION ALL
						SELECT '||rates_check.stg_currency_column||'  currency_id,''40GP'',of_cost_1133, dest_unload_freetime_1133
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:6 AND message_id=:7 AND '||rates_check.column_name||'=:8 AND of_cost_1133 >0 AND status=:9 AND batch_id=:10
						UNION ALL
						SELECT '||rates_check.stg_currency_column||'  currency_id,''40HC'',of_cost_1133, dest_unload_freetime_1133
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:11 AND message_id=:12 AND '||rates_check.column_name||'=:13 AND of_cost_1133 >0 AND status=:14 AND batch_id=:15
						UNION ALL
						SELECT '||rates_check.stg_currency_column||'  currency_id,''45HC'',of_cost_1133, dest_unload_freetime_1133
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:16 AND message_id=:17 AND '||rates_check.column_name||'=:18 AND of_cost_1133 >0 AND status=:19 AND batch_id=:20
						UNION ALL
						SELECT '||rates_check.stg_currency_column||'  currency_id,''40HREF'',of_cost_1133, dest_unload_freetime_1133
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:21 AND message_id=:22 AND '||rates_check.column_name||'=:23 AND of_cost_1133 >0 AND status=:24 AND batch_id=:25
						)'
						USING pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
							  pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
							  pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
							  pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
                              pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id;

                   ELSIF rates_check.matrix_type in ('OF_FCL_EXP_2022','OF_FCL_EXP_2022_ADHOC') AND rates_check.cost_type_id=41  THEN
                  	EXECUTE IMMEDIATE 'INSERT INTO t_inb_rates_details(rates_det_id,rates_id,unit_type,range_from,range_to,currency_id,container_type,unit_rate,
						creation_date,modification_date,last_modified_by,active_status,flat_rate,free_days,cost_type_id,weightranges)
						SELECT INB_RATES_DET_SEQ.NEXTVAL,'||lv_rates_seq||' rates_id,'''||lv_unit_type||''' unit_type,NULL range_from, NULL range_to,currency_id,container_type,unit_rate,
						SYSDATE creation_date,SYSDATE modification_date,'''||lv_last_modified_by||''' last_modified_by,''Y'' active_status,NULL flat_rate,NULL free_days, NULL cost_type_id,NULL weightranges
						FROM
						(
						SELECT '||rates_check.stg_currency_column||'  currency_id,''20GP'' container_type ,of_cost_1041 unit_rate
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:1 AND message_id=:2 AND '||rates_check.column_name||'=:3 AND of_cost_1041 >0 AND status=:4 AND batch_id=:5
						UNION ALL
						SELECT '||rates_check.stg_currency_column||'  currency_id,''40GP'',of_cost_1041
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:6 AND message_id=:7 AND '||rates_check.column_name||'=:8 AND of_cost_1041 >0 AND status=:9 AND batch_id=:10
						UNION ALL
						SELECT '||rates_check.stg_currency_column||'  currency_id,''40HC'',of_cost_1041
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:11 AND message_id=:12 AND '||rates_check.column_name||'=:13 AND of_cost_1041 >0 AND status=:14 AND batch_id=:15
						UNION ALL
						SELECT '||rates_check.stg_currency_column||'  currency_id,''45HC'',of_cost_1041
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:16 AND message_id=:17 AND '||rates_check.column_name||'=:18 AND of_cost_1041 >0 AND status=:19 AND batch_id=:20
						UNION ALL
						SELECT '||rates_check.stg_currency_column||'  currency_id,''40HREF'',of_cost_1041
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:21 AND message_id=:22 AND '||rates_check.column_name||'=:23 AND of_cost_1041 >0 AND status=:24 AND batch_id=:25
						)'
						USING pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
							  pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
							  pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
							  pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
                              pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id;

                ELSE
					EXECUTE IMMEDIATE 'INSERT INTO t_inb_rates_details(rates_det_id,rates_id,unit_type,range_from,range_to,currency_id,container_type,unit_rate,creation_date,modification_date,
																		last_modified_by,active_status,flat_rate,free_days,cost_type_id,weightranges,af_transit_time,
																		allocation)
									   SELECT INB_RATES_DET_SEQ.nextval,'||lv_rates_seq||','''||lv_unit_type||''' unit_type,NULL,NULL,
                                       '||rates_check.stg_currency_column||' currency_id,NULL,'||rates_check.stg_column_name||' unit_rate,
                                       SYSDATE,SYSDATE,'''||lv_last_modified_by||''' lasted_modified,
									   ''Y'',CASE WHEN :8 =179 THEN af_cost_4014_min WHEN :9=176 THEN af_cost_4011_min
												  WHEN :10=180 THEN af_mincost_4015
												  WHEN :11=172 THEN af_mincost_4007
												  WHEN :12=170 THEN af_mincost_4005
												  WHEN :14=264 THEN saf_mincost_6015
                                                  WHEN :18=268 THEN af_mincost_prem_4047
                                                  WHEN :20=20 THEN of_costmin_1025
                                                  WHEN :21=13 THEN of_costmin_1013
                                                  WHEN :21=1 THEN of_orig_cost_min_1000
												  END flat_rate,
									   CASE WHEN :7=178 THEN af_freedays_4013
											WHEN :13=171 THEN af_freedays_4006
                                            WHEN :17=211 THEN TR_WHS_STORAGE_FREE_DAYS_3002
                                            WHEN :19=18 THEN of_freedays_1023
                                            END free_days,
									   CASE WHEN ('''||rates_check.matrix_type||''' IN (''AF_Origin'',''AF_Origin_ADHOC'',''AF_OC'',''AF_OC_ADHOC'',''AF_P2P'',''AF_P2P_ADHOC'',''AF_COMBINED_V2'',''AF_COMBINED_V2_ADHOC'') OR ('''||rates_check.matrix_type||'''=''OF_FCLv2'' AND ship_mode_id=5)) OR ('''||rates_check.matrix_type||''' IN (''TRUCK_COMBINED'',''TRUCK_COMBINED_ADHOC'')) THEN :6 END cost_type_id,NULL,
									   CASE WHEN :15 IN (180,264) THEN af_transit_time END af_transit_time,
									   CASE WHEN :16 IN (180,264) THEN allocation END allocation
									   FROM t_inb_keelvar_rate_stg WHERE json_message_id=:1
										  AND message_id=:2
										  AND '||rates_check.column_name||'=:3
										  AND status =:4 AND batch_id=:5'
										USING rates_check.cost_type_id,rates_check.cost_type_id,
										rates_check.cost_type_id,rates_check.cost_type_id,rates_check.cost_type_id,
										rates_check.cost_type_id,rates_check.cost_type_id,rates_check.cost_type_id,
										rates_check.cost_type_id,rates_check.cost_type_id,rates_check.cost_type_id,
										rates_check.cost_type_id,rates_check.cost_type_id,rates_check.cost_type_id,
                                        rates_check.cost_type_id,rates_check.cost_type_id,rates_check.cost_type_id,
										pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id;
       				END IF;
                  --  dbms_output.put_line('LOG 9 : ');
			END IF;
         --   dbms_output.put_line('LOG 10 : ');
		END IF;
      --  dbms_output.put_line('LOG 11 : ');


          --  dbms_output.put_line('LOG ELSE : ' || lv_count);
      END IF;

    dbms_output.put_line('LOG 12 : ');
            --RFC 168 starts
			EXCEPTION
            WHEN main_prst_for_adhoc_mtrx THEN

            dbms_output.put_line('LOG 13 : ');
	        lv_exiting_adhoc_rate_msg :=nvl(lv_exiting_adhoc_rate_msg,'Rate is present for main Matrix for cost type')||' '||rates_check.cost_type_id;
            --RFC 168 ends

            WHEN OTHERS THEN
					ROLLBACK;
                    dbms_output.put_line(dbms_utility.format_error_backtrace);
					pkg_common_util.pr_error_log
					(
						p_event_id        => NULL,
						p_error_type      => pkg_common_util.v_technical_error,
						p_error_process   => pkg_common_util.v_inb_err_process_inld,
						p_log_level       => pkg_common_util.v_error_5,
						p_log_message     => 'Json Message id:'||pi_json_message_id||' -- Message id:'||pi_message_id||' Cost type('||rates_check.cost_type_id||') rates insertion inside steps Check Error:'||DBMS_UTILITY.FORMAT_ERROR_BACKTRACE||'-'||SUBSTR(SQLERRM,1,200),--v_err_msg,
						p_created_by      => gv_interface_name
					);
					po_error_message:=' Rates insertion Problem occurs for this cost type:('||rates_check.cost_type_id||')';
					RETURN 2;
			END;

		IF rates_check.message IS NOT NULL AND lv_rates_seq IS NOT NULL THEN
			EXECUTE IMMEDIATE 'UPDATE t_inb_rates SET '||rates_check.message||' WHERE rates_id=:1' USING lv_rates_seq;
		END IF;

	END LOOP;

    IF lv_exiting_adhoc_rate_msg IS NOT NULL
    THEN
    EXECUTE IMMEDIATE 'update t_inb_keelvar_rate_stg set  error_message = error_message||:1 where json_message_id = :2 and message_id = :3'
            USING  lv_exiting_adhoc_rate_msg, pi_json_message_id,pi_message_id;
    END IF ;
	COMMIT;
	RETURN 0;


EXCEPTION
	WHEN OTHERS THEN
		po_error_message:='Problem During Rates insertion/updation Process'||SUBSTR(SQLERRM,1,200)||dbms_utility.format_error_backtrace;
		RETURN 2;
END fn_rates_exists_or_not;



PROCEDURE sp_mail_sending
(
	pi_batch_id					IN 			VARCHAR2
)
IS

	lv_mail_from          varchar2(100) := 'fip_it_support@adidas-group.com';
	lv_mail_server        varchar2(30);
	lv_mail_footer        constant varchar2(1000) := '</font></body></html>';
	lv_recip				VARCHAR2(200);

	v_connection             UTL_SMTP.connection;
	-- mime blocks (the sections of the email body that can become attachments)
	-- must be delimited by a string, this particular string is just an example
	c_mime_boundary CONSTANT VARCHAR2(256) := '-----AABCDEFBBCCC0123456789DE';

BEGIN
	--Mailing Server
	SELECT key_value
	INTO   lv_mail_server
	FROM   t_fia_config
	WHERE  key_category = 'EMAIL' AND key_name = 'HOST_NAME';

	SELECT key_value
	INTO   lv_recip
	FROM   t_fia_config
	WHERE  key_category = 'TE_RATES_NOTIFICATION' AND key_name = 'RECIEVERS';

    v_connection := UTL_SMTP.open_connection(lv_mail_server);
    UTL_SMTP.helo(v_connection, lv_mail_server);
    UTL_SMTP.mail(v_connection, lv_mail_from);

	For i IN (SELECT ''||(column_value)||'' rec FROM  xmltable(('"'|| REPLACE(lv_recip, ',', '","')|| '"')))
	LOOP
		UTL_SMTP.rcpt(v_connection, i.rec);
	END LOOP;
    UTL_SMTP.open_data(v_connection);

    UTL_SMTP.write_data(v_connection, 'From: ' || lv_mail_from || UTL_TCP.crlf);
    UTL_SMTP.write_data(v_connection, 'To: ' || lv_recip || UTL_TCP.crlf);
    UTL_SMTP.write_data(v_connection, 'Subject: '||'Keelvar Rates Upload Summary '||TO_CHAR(SYSTIMESTAMP,'YYYY-MON-DD HH24:MI:SS.FF6') || UTL_TCP.crlf);
    UTL_SMTP.write_data(v_connection, 'MIME-Version: 1.0' || UTL_TCP.crlf);
    UTL_SMTP.write_data(v_connection, 'Content-Type: multipart/mixed; boundary="' || c_mime_boundary || '"' || UTL_TCP.crlf);


    UTL_SMTP.write_data(v_connection,'This is a multi-part message in MIME format.' || UTL_TCP.crlf);
    UTL_SMTP.write_data(v_connection, '--' || c_mime_boundary || UTL_TCP.crlf);

    UTL_SMTP.write_data(v_connection, 'Content-Type: text/html "' || UTL_TCP.crlf||  UTL_TCP.crlf);
	UTL_SMTP.write_data(v_connection, 'Hi Team,</BR>');
	UTL_SMTP.write_data(v_connection, UTL_TCP.crlf||UTL_TCP.crlf);
	utl_smtp.write_data(v_connection,'<table cellspacing="0" cellpadding="0" border = 2>');

			utl_smtp.write_data(v_connection,
			  '<H3><tr>'||
			  '<td width="60"><font face="Calibri">'||' JSON Message id'||
			  '<td width="220"><font face="Calibri">'||'Batch id'||
			  '<td width="180"><font face="Calibri">'||'Total No of Records'||
			  '<td width="800"><font face="Calibri">'||'Failed Cnt'||
			  '<td width="1000"><font face="Calibri">'||'Success Cnt'||
			  '</tr></H3>'||UTL_TCP.crlf
			  )	;

		FOR i IN (SELECT json_message_id,batch_id,COUNT(1) total_no_records,COUNT(CASE WHEN status<>gv_success THEN 1 END) failed_cnt,COUNT(CASE WHEN status=gv_success THEN 1 END) success_cnt
		          FROM t_inb_keelvar_rate_stg WHERE batch_id=pi_batch_id
				  GROUP BY json_message_id,batch_id
				  )
		LOOP
			utl_smtp.write_data(v_connection,
			  '<tr>'||
			  '<td width="60"><font face="Calibri">'||i.json_message_id||
			  '<td width="220"><font face="Calibri">'||i.batch_id||
			  '<td width="180"><font face="Calibri">'||i.total_no_records||
			  '<td width="800"><font face="Calibri">'||i.failed_cnt||
			  '<td width="1000"><font face="Calibri">'||i.success_cnt||
			  '</tr>'||UTL_TCP.crlf
			  );
		END LOOP;

		utl_smtp.write_data(v_connection,'</table>');
		utl_smtp.write_data(v_connection,'</BR></BR>Note:Batch id is dynamically changed');
		UTL_SMTP.write_data(v_connection, 'Thanks &'||' Regards,');
		utl_smtp.write_data(v_connection,'</BR>FIP Team');
		UTL_SMTP.write_data(v_connection, UTL_TCP.crlf);
		UTL_SMTP.write_data(v_connection, '--' || c_mime_boundary || '--' || UTL_TCP.crlf);

		utl_smtp.close_data(v_connection);
		utl_smtp.quit(v_connection);

EXCEPTION
	WHEN OTHERS THEN
	pkg_common_util.pr_error_log
	(
		p_event_id        => NULL,
		p_error_type      => pkg_common_util.v_technical_error,
		p_error_process   => pkg_common_util.v_inb_err_process_inld,
		p_log_level       => pkg_common_util.v_error_5,
		p_log_message     => DBMS_UTILITY.FORMAT_ERROR_BACKTRACE||'-Error:'||SUBSTR(SQLERRM,1,500),--v_err_msg,
		p_created_by      => 'SP_MAIL_SENDING'
	);
END sp_mail_sending;

PROCEDURE pr_revalidate_invoice_batch
(
    no_of_days          IN NUMBER DEFAULT NULL
)
IS
    TYPE type_rates_rec IS RECORD
    (
        rates_id                t_inb_rates.rates_id%type,
        shiptype_id             t_inb_rates.shiptype_id%type,
        cost_type_id            t_inb_rates.cost_type_id%type,
        carrier_id              t_inb_rates.carrier_id%type,
        factory_id              t_inb_rates.factory_id%type,
        port_loading_id         t_inb_rates.port_loading_id%type,
        discharge_port_id       t_inb_rates.discharge_port_id%type,
        final_dest_id           t_inb_rates.final_dest_id%type,
        ship_mode_id            t_inb_rates.ship_mode_id%type,
        start_date              t_inb_rates.start_date%type,
        end_date                t_inb_rates.end_date%type,
        mcc_hub_id              t_inb_rates.mcc_hub_id%type,
        discharge_country_id    t_inb_rates.discharge_country_id%type
    );

    TYPE type_rates IS TABLE OF type_rates_rec;
    col_rates                   type_rates := type_rates();

    col_inv_id                  type_inv_id := type_inv_id();
    col_inv_id_temp             type_inv_id := type_inv_id();
    col_inv_id_cn_requested     type_inv_id := type_inv_id();

    v_statement_def         VARCHAR2 (4000):= NULL;
    v_statement_cont_line   VARCHAR2 (4000):= NULL;
    v_statement_bl_line     VARCHAR2 (4000):= NULL;
    v_statement_so          VARCHAR2 (4000):= NULL;
    v_factory_id            t_inb_rates.factory_id%type;
    v_port_loading_id       t_inb_rates.port_loading_id%type;
    v_discharge_port_id     t_inb_rates.discharge_port_id%type;
    v_final_dest_id         t_inb_rates.final_dest_id%type;
    v_cost_type_id          t_inb_rates.cost_type_id%type;
    v_start_date            t_inb_rates.start_date%type;
    v_end_date              t_inb_rates.end_date%type;
    v_ship_mode_id          t_inb_rates.ship_mode_id%type;
    v_carrier_id            t_inb_rates.carrier_id%type;
    v_shiptype_id           t_inb_rates.shiptype_id%type;
    v_mcc_hub_id            t_inb_rates.mcc_hub_id%type;
    v_discharge_country_id  t_inb_rates.discharge_country_id%type;
    v_inv_id_list           VARCHAR2 (10000) := '';
    v_flag                  BOOLEAN;
    v_element_count         NUMBER;
    v_temp_count            NUMBER;
    v_interface_name        VARCHAR2 (30) := 'PKG_TENDER_EASY_RATES_UPLOAD'; -- Package Name
    v_batch_procedure_name  VARCHAR2 (30) ;
    v_batch_event_id        NUMBER ;
    v_last_modified_by      VARCHAR2 (30) := 'PR_REVALIDATE_INVOICE_BATCH';
    v_no_of_rec_proces      NUMBER;
    v_process_id            NUMBER;
    lr_fia_conf_rec			t_fia_config%ROWTYPE;
    v_status				NUMBER;
    v_last_run              DATE;

BEGIN
      v_batch_procedure_name := 'PR_REVALIDATE_INVOICE_BATCH';
      v_batch_event_id       := sq_event_id.NEXTVAL;
      v_process_id           := sq_job_id.NEXTVAL;

      IF no_of_days IS NULL
      THEN
        BEGIN
          v_status:=pkg_common_util.fn_get_fia_config_det
                    (
                        pi_key_category		=> 'BATCH_JOB',
                        pi_key_name			=> 'TE_RATES_UPLOAD',
                        po_config_rec		=> lr_fia_conf_rec
                    );
          v_last_run:= TO_DATE(lr_fia_conf_rec.key_value, 'DD-MON-YYYY HH24:MI:SS');
        EXCEPTION
        WHEN OTHERS THEN
            v_last_run := TRUNC(SYSDATE - 1);
        END;
      ELSE
          v_last_run := TRUNC(SYSDATE - no_of_days);
      END IF;

 -- log event into t_fia_event_log table with Started status
      pkg_common_util.pr_event_log (
         p_event_id          => v_batch_event_id,
         p_process_id        => v_process_id,
         p_proc_name         => v_batch_procedure_name,
         p_no_of_rec_proce   => 0,
         p_status            => pkg_common_util.v_status_start,
         p_process_name      => v_interface_name,
         p_last_modified_by  => v_last_modified_by);

-- retrieving entries from rates and rates details to apply for the invoices
--GLC 194 - cost type 253 and 268 added
    SELECT
        rates_id,
        shiptype_id,
        cost_type_id,
        carrier_id,
        factory_id,
        port_loading_id,
        discharge_port_id,
        final_dest_id,
        ship_mode_id,
        r.start_date,
        r.end_date,
        r.mcc_hub_id,
        r.discharge_country_id
    BULK COLLECT INTO
        col_rates
    FROM
        t_inb_rates r
    WHERE
        active_status = 'Y'
        AND   cost_type_id IS NOT NULL
        AND   ship_mode_id IN(pkg_common_util.v_ocean_shipmode_1,pkg_common_util.v_truck_shipmode_2,pkg_common_util.v_air_shipmode_3)
        AND   (
            r.creation_date > v_last_run
            OR    r.modification_date > v_last_run
        )
    UNION
    SELECT
        distinct r.rates_id,
        shiptype_id,
        rd.cost_type_id,
        carrier_id,
        factory_id,
        CASE
                WHEN rd.cost_type_id IN (
                    174,175,176,177,178,179,253
                ) THEN NULL
                ELSE port_loading_id
            END,
        CASE
                WHEN rd.cost_type_id IN (
                    166,168,169,170,171,172,173,181,182
                ) THEN NULL
                ELSE discharge_port_id
            END,
        CASE
                WHEN rd.cost_type_id IN (
                    166,168,169,170,171,172,173,174,175,
                    176,177,178,180, 181,182, 209,210,211,
                    212,213,214,215,217,218,219,220,221,222,
                    223,225,226,227,228,229,230,231,268
                ) THEN NULL
                ELSE final_dest_id
            END,
        ship_mode_id,
        r.start_date,
        r.end_date,
        r.mcc_hub_id,
        r.discharge_country_id
    FROM
        t_inb_rates r,
        t_inb_rates_details rd
    WHERE
        r.cost_type_id IS NULL
        AND   r.active_status = 'Y'
        AND   rd.active_status = 'Y'
        AND   r.ship_mode_id IN(pkg_common_util.v_ocean_shipmode_1,pkg_common_util.v_truck_shipmode_2,pkg_common_util.v_air_shipmode_3)
        AND   r.rates_id = rd.rates_id
        AND   (
            r.creation_date > v_last_run
            OR    r.modification_date > v_last_run
        );

 	FOR rec_rates IN 1 .. col_rates.COUNT
	LOOP
        BEGIN
            v_factory_id            :=col_rates(rec_rates).factory_id;
            v_port_loading_id       :=col_rates(rec_rates).port_loading_id;
            v_discharge_port_id     :=col_rates(rec_rates).discharge_port_id;
            v_final_dest_id         :=col_rates(rec_rates).final_dest_id;
            v_cost_type_id          :=col_rates(rec_rates).cost_type_id;
            v_start_date            :=col_rates(rec_rates).start_date;
            v_end_date              :=col_rates(rec_rates).end_date;
            v_ship_mode_id          :=col_rates(rec_rates).ship_mode_id;
            v_carrier_id            :=col_rates(rec_rates).carrier_id;
            v_shiptype_id           :=col_rates(rec_rates).shiptype_id;
            v_mcc_hub_id            :=col_rates(rec_rates).mcc_hub_id;
            v_discharge_country_id  :=col_rates(rec_rates).discharge_country_id;
            v_flag                  := false;

-- preparing query to get the invoices applicable for the rates added
            v_statement_def := 'SELECT DISTINCT
                                    inv_id
                                FROM
                                    t_inb_invoice inv
                                WHERE
                                    inv_version = '||pkg_common_util.v_inb_inv_version_def||'
                                    AND   active_status = '''||pkg_common_util.v_y_status||'''
                                    AND   IS_CANCELLED_CN IS NULL
									AND status=320
                                    AND   inv_credit_note_indicator = '''||pkg_common_util.v_inv_indicator||'''
                                    AND   (
                                        invoice_status IS NULL
                                        OR    invoice_status IN (
                                            5,
                                            12,
                                            14
                                        )
                                    )
                                    AND   carrier_id = '||v_carrier_id||'
                                    AND   ship_mode_id = '||v_ship_mode_id||'
                                    AND exists ( ';

            v_statement_cont_line := ' SELECT
                                            invc.cost_type_id
                                        FROM
                                            t_inb_inv_cont_line_item invc
                                        WHERE
                                            inv.inv_id = invc.inv_id
                                            AND   invc.inv_version = '||pkg_common_util.v_inb_inv_version_def||'
                                            AND   invc.cost_type_id = '||v_cost_type_id||'
                                            AND   invc.active_status = '''||pkg_common_util.v_y_status||'''';

   --PRB0052824 Automatic re-validation for DND invoices after rate update
   IF v_cost_type_id<>23 THEN
	v_statement_cont_line :=  v_statement_cont_line || ' AND   invc.cost_type_id = '||v_cost_type_id;
	ELSE
	v_statement_cont_line :=  v_statement_cont_line || ' AND   invc.cost_type_id IN (18,19,21,22,23)';
    END IF;

            v_statement_bl_line := ' SELECT
                                        invb.cost_type_id
                                    FROM
                                        t_inb_inv_bl_line_item invb
                                    WHERE
                                        inv.inv_id = invb.inv_id
                                        AND   invb.inv_version = '||pkg_common_util.v_inb_inv_version_def||'
                                        AND   invb.cost_type_id = '||v_cost_type_id||'
                                        AND   invb.active_status = '''||pkg_common_util.v_y_status||'''';

            v_statement_so := ' SELECT
                                    invsl.cost_type_id
                                FROM
                                    t_inb_inv_so_line_item invsl,
                                    t_inb_inv_so invs
                                WHERE
                                    inv.inv_id = invsl.inv_id
                                    AND   invs.inv_id = invsl.inv_id
                                    AND   invsl.inv_so_id = invs.inv_so_id
                                    AND   invsl.inv_version = '||pkg_common_util.v_inb_inv_version_def||'
                                    AND   invs.inv_version = '||pkg_common_util.v_inb_inv_version_def||'
                                    AND   invsl.cost_type_id = '||v_cost_type_id||'
                                    AND   invs.active_status = '''||pkg_common_util.v_y_status||'''
                                    AND   invsl.active_status = '''||pkg_common_util.v_y_status||'''';

            IF v_ship_mode_id = pkg_common_util.v_ocean_shipmode_1
            THEN
                v_statement_def := v_statement_def||v_statement_cont_line||' UNION '||v_statement_bl_line||')';
            ELSIF v_ship_mode_id = pkg_common_util.v_air_shipmode_3
            THEN
                v_statement_def := v_statement_def||v_statement_bl_line||')';
            END IF;

            IF v_factory_id IS NOT NULL
            THEN
                v_statement_def := v_statement_def||' AND inv.factory_id = '||v_factory_id;
            END IF;

            IF v_port_loading_id IS NOT NULL
            THEN
                IF v_ship_mode_id = pkg_common_util.v_truck_shipmode_2
                THEN
                    v_statement_def := v_statement_def||v_statement_bl_line||' UNION '||v_statement_so||' AND invs.origin_port_id = '||v_port_loading_id;
                    v_flag := true;
                ELSE
                    v_statement_def := v_statement_def||' AND inv.trans_origin_port_id = '||v_port_loading_id;
                END IF;
            END IF;

            IF v_discharge_port_id IS NOT NULL
            THEN
                IF v_ship_mode_id = pkg_common_util.v_truck_shipmode_2
                THEN
                    IF NOT v_flag
                    THEN
                        v_statement_def := v_statement_def||v_statement_bl_line||' UNION '||v_statement_so||' AND invs.destination_port_id = '||v_discharge_port_id||')';
                        v_flag := true;
                    ELSE
                        v_statement_def := v_statement_def||' AND invs.destination_port_id = '||v_discharge_port_id||')';
                    END IF;
                ELSE
                    v_statement_def := v_statement_def||' AND inv.trans_dest_port_id = '||v_discharge_port_id;
                END IF;
            ELSIF v_ship_mode_id = pkg_common_util.v_truck_shipmode_2 AND v_flag
            THEN
                v_statement_def := v_statement_def||')';
            END IF;

            IF v_final_dest_id IS NOT NULL
            THEN
                IF v_ship_mode_id = pkg_common_util.v_truck_shipmode_2 AND NOT v_flag
                THEN
                    v_statement_def := v_statement_def||v_statement_bl_line||' UNION '||v_statement_so||') AND inv.trans_final_dest_city_id = '||v_final_dest_id;
                    v_flag := true;
                ELSE
                    v_statement_def := v_statement_def||' AND inv.trans_final_dest_city_id = '||v_final_dest_id;
                END IF;
            END IF;

            IF v_ship_mode_id = pkg_common_util.v_truck_shipmode_2 AND NOT v_flag
            THEN
                v_statement_def := v_statement_def||v_statement_bl_line||' UNION '||v_statement_so||')';
            END IF;

            IF v_mcc_hub_id IS NOT NULL
            THEN
                v_statement_def := v_statement_def||' AND inv.mcc_hub_id = '||v_mcc_hub_id;
            END IF;

            IF v_discharge_country_id IS NOT NULL AND v_ship_mode_id <> pkg_common_util.v_truck_shipmode_2
            THEN
                v_statement_def := v_statement_def||' AND inv.dest_ctry_id = '||v_discharge_country_id;
            END IF;

            IF v_ship_mode_id = pkg_common_util.v_ocean_shipmode_1
            THEN
                v_statement_def := v_statement_def||' AND shiptype_id = '||v_shiptype_id;
            END IF;
            EXECUTE IMMEDIATE v_statement_def BULK COLLECT INTO col_inv_id_temp;
            col_inv_id := col_inv_id MULTISET UNION DISTINCT col_inv_id_temp;

        END;
    END LOOP;

        IF col_inv_id IS NOT NULL THEN
-- collecting invoices which are in CN Requested status to update back the status to CN Requested if the status becomes Assigned and Disputed Internal after Revalidating
            SELECT
                inv_id
            BULK COLLECT INTO
                col_inv_id_cn_requested
            FROM
                t_inb_invoice
            WHERE
                inv_id IN (SELECT column_value from TABLE(col_inv_id))
                and invoice_status = pkg_common_util.v_cn_requested_status;

            v_temp_count := TRUNC(col_inv_id.COUNT/100);
            v_inv_id_list := '';

            FOR counter IN 1 .. col_inv_id.COUNT
            LOOP

-- passing 100 entries at a time to revalidate invoice
            BEGIN
                v_inv_id_list := v_inv_id_list||','||col_inv_id(counter);
                IF v_temp_count >= 1 and MOD(counter,100) = 0 THEN
                    v_inv_id_list := LTRIM(v_inv_id_list,',');
                    PKG_LOAD_INB_INV_VERIFICATION.pr_revalidate_invoice(v_inv_id_list,v_last_modified_by);
                    v_inv_id_list := '';
                    v_temp_count := v_temp_count - 1;
                ELSIF v_temp_count = 0 AND col_inv_id.NEXT(counter) IS NULL THEN
                    v_inv_id_list := LTRIM(v_inv_id_list,',');
                    PKG_LOAD_INB_INV_VERIFICATION.pr_revalidate_invoice(v_inv_id_list,v_last_modified_by);
                END IF;

            EXCEPTION
                WHEN OTHERS THEN
                 pkg_common_util.pr_event_log (
                     p_event_id          => v_batch_event_id,
                     p_process_id        => v_process_id,
                     p_proc_name         => v_batch_procedure_name,
                     p_no_of_rec_proce   => col_inv_id.count,
                     p_status            => pkg_common_util.v_status_error,
                     p_error_message     => SUBSTR(SQLERRM,1,200),
                     p_process_name      => v_interface_name,
                     p_last_modified_by  => v_last_modified_by);
            END;
            END LOOP;
        END IF;

-- Updating status for the invoices which were in CN Requested but updated to Assigned or Disputed internal after revalidating invoice
        FORALL idx IN col_inv_id_cn_requested.first..col_inv_id_cn_requested.last
            UPDATE t_inb_invoice
                SET
                    job_id = v_process_id,
                    last_modified_by = v_last_modified_by,
                    invoice_status =
                        CASE
                            WHEN invoice_status = pkg_common_util.v_assigned_status
                                 OR invoice_status = pkg_common_util.v_disputed_internal THEN pkg_common_util.v_cn_requested_status
                        END
            WHERE
                inv_id = col_inv_id_cn_requested(idx)
                AND   invoice_status IN (
                    pkg_common_util.v_assigned_status,
                    pkg_common_util.v_disputed_internal
                );

        UPDATE t_fia_config
            SET
                key_value = TO_CHAR(SYSDATE, 'DD-MON-YYYY HH24:MI:SS')
				WHERE  key_category = 'BATCH_JOB'
            AND   key_name = 'TE_RATES_UPLOAD';

        COMMIT;

       pkg_common_util.pr_event_log (
         p_event_id          => v_batch_event_id,
         p_process_id        => v_process_id,
         p_proc_name         => v_batch_procedure_name,
         p_no_of_rec_proce   => col_inv_id.count,
         p_status            => pkg_common_util.v_status_end,
         p_process_name      => v_interface_name,
         p_last_modified_by  => v_last_modified_by);

EXCEPTION
	WHEN OTHERS THEN
         pkg_common_util.pr_event_log (
             p_event_id          => v_batch_event_id,
             p_process_id        => v_process_id,
             p_proc_name         => v_batch_procedure_name,
             p_no_of_rec_proce   => col_inv_id.count,
             p_status            => pkg_common_util.v_status_error,
             p_error_message     => SUBSTR(SQLERRM,1,200),
             p_process_name      => v_interface_name,
             p_last_modified_by  => v_last_modified_by);
END pr_revalidate_invoice_batch;



PROCEDURE sp_dd_rates_checking
(
	pi_json_message_id 			IN		VARCHAR2,
	pi_batch_id					IN		VARCHAR2
)
IS
	lv_count					NUMBER;
BEGIN
	--Update sequence 1 related DDS Flag to other sequences of same set.
	UPDATE t_inb_keelvar_rate_stg stg
	SET dnd_all_combined=
	(
		SELECT inq.dnd_all_combined
		FROM
		(
			SELECT dd_group_id,MAX(dnd_all_combined) dnd_all_combined
			FROM t_inb_keelvar_rate_stg
			WHERE matrix_type='OF_FCL_DnD'
				  AND status = gv_inprocess_status
				  AND batch_id=pi_batch_id
				  AND json_message_id=pi_json_message_id
				  AND dnd_sequence=1
				  AND dnd_all_combined IS NOT NULL
			GROUP BY dd_group_id
		) inq
		WHERE inq.dd_group_id=stg.dd_group_id
	)
	WHERE EXISTS
	(
		SELECT inq.dnd_all_combined
		FROM
		(
			SELECT dd_group_id,MAX(dnd_all_combined) dnd_all_combined
			FROM t_inb_keelvar_rate_stg
			WHERE matrix_type='OF_FCL_DnD'
				  AND status = gv_inprocess_status
				  AND batch_id=pi_batch_id
				  AND json_message_id=pi_json_message_id
				  AND dnd_sequence=1
				  AND dnd_all_combined IS NOT NULL
			GROUP BY dd_group_id
		) inq
		WHERE inq.dd_group_id=stg.dd_group_id
	)
	AND matrix_type='OF_FCL_DnD'
	  AND status = gv_inprocess_status
	  AND batch_id=pi_batch_id
	  AND json_message_id=pi_json_message_id
	  AND dnd_sequence<>1;



	UPDATE  t_inb_keelvar_rate_stg SET status=gv_mandatory_fields_failed,last_modified_by='Keelvar',error_message=RTRIM(LTRIM(error_message||'|'||'Invalid DDS Combination Flag','|'),'|')
	WHERE dd_group_id IN (
	SELECT dd_group_id
	FROM  t_inb_keelvar_rate_stg
	WHERE matrix_type in ('OF_FCL_DnD','OF_FCL_DnD_ADHOC')
		  AND status IN (gv_inprocess_status,gv_mandatory_fields_failed)
		  AND batch_id=pi_batch_id
		  AND json_message_id=pi_json_message_id
		  AND NVL(dnd_all_combined,'-') NOT IN ('Demurrage + Detention + Port Storage','Demurrage + Detention Only','Not Combined')
	GROUP BY   dd_group_id
	)
	AND  matrix_type in ('OF_FCL_DnD','OF_FCL_DnD_ADHOC')
		  AND status IN (gv_inprocess_status,gv_mandatory_fields_failed)
		  AND batch_id=pi_batch_id
		  AND json_message_id=pi_json_message_id;
	COMMIT;


	---Inproper Sequencing
	UPDATE t_inb_keelvar_rate_stg SET status=gv_mandatory_fields_failed,last_modified_by='Keelvar',error_message=RTRIM(LTRIM(error_message||'|'||'Data set should start with sequence 1','|'),'|')
	WHERE dd_group_id IN (
	SELECT DISTINCT dd_group_id
	FROM  t_inb_keelvar_rate_stg
	WHERE matrix_type in ('OF_FCL_DnD','OF_FCL_DnD_ADHOC')
		  AND status IN (gv_inprocess_status,gv_mandatory_fields_failed)
		  AND batch_id=pi_batch_id
		  AND json_message_id=pi_json_message_id
	MINUS
	SELECT DISTINCT dd_group_id
	FROM  t_inb_keelvar_rate_stg
	WHERE matrix_type in ('OF_FCL_DnD','OF_FCL_DnD_ADHOC')
		  AND status IN (gv_inprocess_status,gv_mandatory_fields_failed)
		  AND batch_id=pi_batch_id
		  AND json_message_id=pi_json_message_id
		  AND dnd_sequence=1)
	AND  matrix_type in ('OF_FCL_DnD','OF_FCL_DnD_ADHOC')
		  AND status IN (gv_inprocess_status,gv_mandatory_fields_failed)
		  AND batch_id=pi_batch_id
		  AND json_message_id=pi_json_message_id;
	COMMIT;

	---Inproper sequencing order or repeating same sequence
	UPDATE  t_inb_keelvar_rate_stg SET status=gv_mandatory_fields_failed,last_modified_by='Keelvar',error_message=RTRIM(LTRIM(error_message||'|'||'Data set has improper sequence order or same sequence is repeated or empty sequence','|'),'|')
	WHERE dd_group_id IN (
	SELECT dd_group_id
	FROM  t_inb_keelvar_rate_stg
	WHERE matrix_type in ('OF_FCL_DnD','OF_FCL_DnD_ADHOC')
		  AND status IN (gv_inprocess_status,gv_mandatory_fields_failed)
		  AND batch_id=pi_batch_id
		  AND json_message_id=pi_json_message_id
	GROUP BY   dd_group_id
	HAVING COUNT(1)<>COUNT(DISTINCT dnd_sequence)
	)
	AND  matrix_type in ('OF_FCL_DnD','OF_FCL_DnD_ADHOC')
		  AND status IN (gv_inprocess_status,gv_mandatory_fields_failed)
		  AND batch_id=pi_batch_id
		  AND json_message_id=pi_json_message_id;
	COMMIT;

	--Mandatory Fields checking...
	UPDATE  t_inb_keelvar_rate_stg stg SET
    (status,error_message,last_modified_by)=
    (
        SELECT gv_mandatory_fields_failed,RTRIM(LTRIM(stg.error_message||'|'||error_messages,'|'),'|'),'Keelvar'
        FROM
		(
			SELECT dd_group_id,
			CASE WHEN (COUNT(1)<>COUNT(carrier_id) OR COUNT(DISTINCT carrier_id)>1) THEN 'Data set should have same carrier or provide valid carrier|' END||
			CASE WHEN (COUNT(1)<>COUNT(dest_cntry_id) OR COUNT(DISTINCT dest_cntry_id)>1) THEN 'Data set should have same Dest country or provide valid Dest country|' END||
			CASE WHEN COUNT(DISTINCT CASE WHEN dest_port_car IS NOT NULL THEN dest_port_car END)<>COUNT(DISTINCT dest_port_id) THEN 'Data set should have same Dest Port or provide valid Dest|' END||
			CASE WHEN  COUNT(DISTINCT currency_id)>1 THEN 'Data set should have same Currency|' END||
			CASE WHEN  COUNT(CASE WHEN currency_id IS NULL THEN 1 END)>0 THEN 'Provide valid Currency|' END||
			CASE WHEN  (COUNT(1)<>COUNT(dnd_all_combined) OR COUNT(DISTINCT dnd_all_combined)>1) THEN 'Data set should have same DDS Flag|' END			error_messages
			FROM  t_inb_keelvar_rate_stg
			WHERE matrix_type in ('OF_FCL_DnD','OF_FCL_DnD_ADHOC')
				  AND status IN (gv_inprocess_status,gv_mandatory_fields_failed)
				  AND batch_id=pi_batch_id
				  AND json_message_id=pi_json_message_id
			GROUP BY   dd_group_id
		) ins
		WHERE ins.error_messages IS NOT NULL
			  AND ins.dd_group_id=stg.dd_group_id
    )
    WHERE EXISTS
    (
        SELECT 1
        FROM (
        SELECT dd_group_id,
        CASE WHEN (COUNT(1)<>COUNT(carrier_id) OR COUNT(DISTINCT carrier_id)>1) THEN 'Data set should have same carrier or provide valid carrier|' END||
        CASE WHEN (COUNT(1)<>COUNT(dest_cntry_id) OR COUNT(DISTINCT dest_cntry_id)>1) THEN 'Data set should have same Dest country or provide valid Dest country|' END||
        CASE WHEN COUNT(DISTINCT CASE WHEN dest_port_car IS NOT NULL THEN dest_port_car END)<>COUNT(DISTINCT dest_port_id) THEN 'Data set should have same Dest Port or provide valid Dest|' END||
        CASE WHEN  COUNT(DISTINCT currency_id)>1 THEN 'Data set should have same Currency|' END||
		CASE WHEN  COUNT(CASE WHEN currency_id IS NULL THEN 1 END)>0 THEN 'Provide valid Currency|' END||
		CASE WHEN (COUNT(1)<>COUNT(dnd_all_combined) OR COUNT(DISTINCT dnd_all_combined)>1) THEN 'Data set should have same DD Comb Flag or provide valid Dest|' END 	error_messages
        FROM  t_inb_keelvar_rate_stg
        WHERE matrix_type in ('OF_FCL_DnD','OF_FCL_DnD_ADHOC')
              AND status IN (gv_inprocess_status,gv_mandatory_fields_failed)
              AND batch_id=pi_batch_id
              AND json_message_id=pi_json_message_id
        GROUP BY   dd_group_id
		) ins
    WHERE ins.error_messages IS NOT NULL
    AND ins.dd_group_id=stg.dd_group_id
	)
	AND  matrix_type in ('OF_FCL_DnD','OF_FCL_DnD_ADHOC')
		  AND status IN (gv_inprocess_status,gv_mandatory_fields_failed)
		  AND batch_id=pi_batch_id
		  AND json_message_id=pi_json_message_id;
	COMMIT;

	--DD Countries only having Ports....
	UPDATE t_inb_keelvar_rate_stg
	SET status=gv_mandatory_fields_failed,last_modified_by='Keelvar',error_message=RTRIM(LTRIM(error_message||'|'||'Destination Port based cost is not applicable to <'||dest_cntry||'>','|'),'|')
	WHERE dd_group_id IN
	(
	SELECT DISTINCT dd_group_id
	FROM  t_inb_keelvar_rate_stg
	WHERE  matrix_type in ('OF_FCL_DnD','OF_FCL_DnD_ADHOC')
		  AND status IN (gv_inprocess_status,gv_mandatory_fields_failed)
		  AND batch_id=pi_batch_id
		  AND json_message_id=pi_json_message_id
		  AND dest_cntry IS NOT NULL
		  AND INSTR(','||gv_dd_countries||',',','||dest_cntry||',')=0
		  AND dest_port_car IS NOT NULL
	) AND matrix_type in ('OF_FCL_DnD','OF_FCL_DnD_ADHOC')
		  AND status IN (gv_inprocess_status,gv_mandatory_fields_failed)
		  AND batch_id=pi_batch_id
		  AND json_message_id=pi_json_message_id;
	COMMIT;


	UPDATE t_inb_keelvar_rate_stg
	SET status=gv_mandatory_fields_failed,last_modified_by='Keelvar',error_message=RTRIM(LTRIM(error_message||'|'||' Destination Port is Mandatory for <'||gv_dd_countries||'>','|'),'|')
	WHERE dd_group_id IN
	(
	SELECT DISTINCT dd_group_id
	FROM  t_inb_keelvar_rate_stg
	WHERE  matrix_type in ('OF_FCL_DnD','OF_FCL_DnD_ADHOC')
		  AND status IN (gv_inprocess_status,gv_mandatory_fields_failed)
		  AND batch_id=pi_batch_id
		  AND json_message_id=pi_json_message_id
		  AND dest_cntry IS NOT NULL
		  AND INSTR(','||gv_dd_countries||',',','||dest_cntry||',')>0
		  AND dest_port_car IS NULL
	) AND matrix_type in ('OF_FCL_DnD','OF_FCL_DnD_ADHOC')
		  AND status IN (gv_inprocess_status,gv_mandatory_fields_failed)
		  AND batch_id=pi_batch_id
		  AND json_message_id=pi_json_message_id;
	COMMIT;

	--Cost type data is checking...
	UPDATE t_inb_keelvar_rate_stg SET status=gv_duplicate_records,error_message=RTRIM(LTRIM(error_message||'|'||'Atleast One cost type combination should be present ','|'),'|')
	WHERE dd_group_id IN
	(
	SELECT DISTINCT dd_group_id
	FROM  t_inb_keelvar_rate_stg
	WHERE matrix_type in ('OF_FCL_DnD','OF_FCL_DnD_ADHOC')
		  AND status IN (gv_inprocess_status,gv_mandatory_fields_failed)
		  AND batch_id=pi_batch_id
		  AND json_message_id=pi_json_message_id
		  AND dnd_dem_20gp_1020 IS NULL AND dnd_dem_40gp_1020 IS NULL AND dnd_dem_40hc_1020 IS NULL AND dnd_dem_45hc_1020 IS NULL
		  AND dnd_det_20gp_1021 IS NULL AND dnd_det_40gp_1021 IS NULL AND dnd_det_40hc_1021 IS NULL AND dnd_det_45hc_1021 IS NULL
		  AND dnd_prtstrg_20gp_1023 IS NULL AND dnd_prtstrg_40gp_1023 IS NULL AND dnd_prtstrg_40hc_1023 IS NULL AND dnd_prtstrg_45hc_1023 IS NULL
	) AND matrix_type in ('OF_FCL_DnD','OF_FCL_DnD_ADHOC')
		  AND status IN (gv_inprocess_status,gv_mandatory_fields_failed)
		  AND batch_id=pi_batch_id
		  AND json_message_id=pi_json_message_id
		 ;
	COMMIT;


--'Demurrage + Detention + Port Storage','Demurrage + Detention Only','Not Combined'
	--DD Flag based check
	UPDATE t_inb_keelvar_rate_stg SET status=gv_mandatory_fields_failed,last_modified_by='Keelvar',error_message=RTRIM(LTRIM(error_message||'|'||'Invalid Combinations are present for DDS flag <'||dnd_all_combined||'>','|'),'|')
	WHERE dd_group_id IN
	(
	SELECT DISTINCT dd_group_id
	FROM  t_inb_keelvar_rate_stg
	WHERE matrix_type in ('OF_FCL_DnD','OF_FCL_DnD_ADHOC')
		  AND status IN (gv_inprocess_status,gv_mandatory_fields_failed)
		  AND batch_id=pi_batch_id
		  AND json_message_id=pi_json_message_id
		  AND
		  (
		  -- (
		   -- dnd_all_combined=''
		   -- AND (dnd_dem_from_1020 IS NOT NULL OR dnd_dem_to_1020 IS NOT NULL )
		   -- AND dnd_dem_20gp_1020 IS NOT NULL AND dnd_dem_40gp_1020 IS NOT NULL
		   -- AND dnd_dem_40hc_1020 IS NOT NULL AND dnd_dem_45hc_1020 IS NOT NULL
		   -- )
		  -- OR
		  (
		  dnd_all_combined IN ('Demurrage + Detention + Port Storage','Demurrage + Detention Only')
		  AND
		  (dnd_det_from_1021 IS NOT NULL OR dnd_det_to_1021 IS NOT NULL
		  OR   dnd_det_20gp_1021 IS NOT NULL OR dnd_det_40gp_1021 IS NOT NULL
		  OR dnd_det_40hc_1021 IS NOT NULL OR dnd_det_45hc_1021 IS NOT NULL
		  )
		  )
		  OR
		  (dnd_all_combined IN ('Demurrage + Detention + Port Storage')
		  AND (dnd_prtstrg_from_1023 IS NOT NULL OR dnd_prtstrg_to_1023 IS NOT NULL
		  OR  dnd_prtstrg_20gp_1023 IS NOT NULL OR dnd_prtstrg_40gp_1023 IS NOT NULL
		  OR dnd_prtstrg_40hc_1023 IS NOT NULL OR dnd_prtstrg_45hc_1023 IS NOT NULL)
		  )
		  OR
		  (
			dnd_all_combined IN ('Not Combined','Demurrage + Detention Only','Demurrage + Detention + Port Storage')
			--AND ((dnd_dem_from_1020 IS NOT NULL OR dnd_dem_to_1020 IS NOT NULL OR AND dnd_sequence=1)
			AND ((dnd_dem_from_1020 IS NULL OR dnd_dem_to_1020 IS NULL OR dnd_dem_20gp_1020 IS NULL OR dnd_dem_40gp_1020 IS NULL
		          OR dnd_dem_40hc_1020 IS NULL OR dnd_dem_45hc_1020 IS NULL) AND dnd_sequence=1)
		  )
		  OR
		  (
			dnd_all_combined IN ('Not Combined')
			--AND ((dnd_det_from_1021 IS NOT NULL OR dnd_det_to_1021 IS NOT NULL) AND dnd_sequence=1)
			AND ((dnd_det_from_1021 IS NULL OR dnd_det_to_1021 IS NULL OR dnd_det_20gp_1021 IS NULL OR dnd_det_40gp_1021 IS NULL
				OR dnd_det_40hc_1021 IS NULL OR dnd_det_45hc_1021 IS NULL) AND dnd_sequence=1)
		  )
		  OR
		  (
			dnd_all_combined IN ('Not Combined','Demurrage + Detention Only')
			--AND ((dnd_prtstrg_from_1023 IS NOT NULL OR dnd_prtstrg_to_1023 IS NOT NULL) AND dnd_sequence=1)
			AND ((dnd_prtstrg_from_1023 IS NULL OR dnd_prtstrg_to_1023 IS NULL OR dnd_prtstrg_20gp_1023 IS NULL OR dnd_prtstrg_40gp_1023 IS NULL
				 OR dnd_prtstrg_40hc_1023 IS NULL OR dnd_prtstrg_45hc_1023 IS NULL) AND dnd_sequence=1)
		  )
		  )
	) AND matrix_type in ('OF_FCL_DnD','OF_FCL_DnD_ADHOC')
		  AND status IN (gv_inprocess_status,gv_mandatory_fields_failed)
		  AND batch_id=pi_batch_id
		  AND json_message_id=pi_json_message_id		  ;
	COMMIT;

	--Ranges are missing
	UPDATE t_inb_keelvar_rate_stg SET status=gv_mandatory_fields_failed,last_modified_by='Keelvar',error_message=error_message||'|'||dnd_all_combined||' based cost type data or ranges are missed '
	WHERE dd_group_id IN
	(
		SELECT DISTINCT dd_group_id
		FROM  t_inb_keelvar_rate_stg
		WHERE matrix_type in ('OF_FCL_DnD','OF_FCL_DnD_ADHOC')
			  AND status IN (gv_inprocess_status,gv_mandatory_fields_failed)
			  AND batch_id=pi_batch_id
			  AND json_message_id=pi_json_message_id
			  AND
			  (
			  (
			   dnd_all_combined IN ('Not Combined','Demurrage + Detention Only','Demurrage + Detention + Port Storage')
			   AND
			   (
			          (dnd_dem_from_1020 IS NOT NULL AND dnd_dem_to_1020 IS NOT NULL )
			    )
			   AND
			   (dnd_dem_20gp_1020 IS NULL OR dnd_dem_40gp_1020 IS NULL OR dnd_dem_40hc_1020 IS NULL OR dnd_dem_45hc_1020 IS NULL)
			   )
			  )
	) AND matrix_type='OF_FCL_DnD'
		  AND status IN (gv_inprocess_status,gv_mandatory_fields_failed)
		  AND batch_id=pi_batch_id
		  AND json_message_id=pi_json_message_id ;
	COMMIT;

	UPDATE t_inb_keelvar_rate_stg SET status=gv_mandatory_fields_failed,last_modified_by='Keelvar',error_message=RTRIM(LTRIM(error_message||'|One or more rates are missing for <Detention>','|'),'|')
	WHERE dd_group_id IN
	(
		SELECT DISTINCT dd_group_id
		FROM  t_inb_keelvar_rate_stg
		WHERE matrix_type='OF_FCL_DnD'
			  AND status IN (gv_inprocess_status,gv_mandatory_fields_failed)
			  AND batch_id=pi_batch_id
			  AND json_message_id=pi_json_message_id
			  AND
			  (
			   (
			   dnd_all_combined IN ('Not Combined')
			   AND
			   (
			            (dnd_det_from_1021 IS NOT NULL AND dnd_det_to_1021 IS NOT NULL )
			   ) AND (dnd_det_20gp_1021 IS NULL OR dnd_det_40gp_1021 IS NULL OR dnd_det_40hc_1021 IS NULL OR dnd_det_45hc_1021 IS NULL)
			  )
			  )
	) AND matrix_type='OF_FCL_DnD'
		  AND status IN (gv_inprocess_status,gv_mandatory_fields_failed)
		  AND batch_id=pi_batch_id
		  AND json_message_id=pi_json_message_id ;
	COMMIT;

	UPDATE t_inb_keelvar_rate_stg SET status=gv_mandatory_fields_failed,last_modified_by='Keelvar',error_message=RTRIM(LTRIM(error_message||'|One or more rates are missing for <Local Port storage>','|'),'|')
	WHERE dd_group_id IN
	(
		SELECT DISTINCT dd_group_id
		FROM  t_inb_keelvar_rate_stg
		WHERE matrix_type='OF_FCL_DnD'
			  AND status IN (gv_inprocess_status,gv_mandatory_fields_failed)
			  AND batch_id=pi_batch_id
			  AND json_message_id=pi_json_message_id
			  AND
			  (
			  (
			   dnd_all_combined IN ('Not Combined','Demurrage + Detention Only')
			   AND
			   (
			    (        dnd_prtstrg_from_1023 IS NOT NULL AND dnd_prtstrg_to_1023 IS NOT NULL )
				) AND (dnd_prtstrg_20gp_1023 IS NULL OR dnd_prtstrg_40gp_1023 IS NULL OR dnd_prtstrg_40hc_1023 IS NULL OR dnd_prtstrg_45hc_1023 IS NULL)
			  )
			  )
	) AND matrix_type='OF_FCL_DnD'
		  AND status IN (gv_inprocess_status,gv_mandatory_fields_failed)
		  AND batch_id=pi_batch_id
		  AND json_message_id=pi_json_message_id ;
	COMMIT;


	UPDATE t_inb_keelvar_rate_stg SET status=gv_mandatory_fields_failed,last_modified_by='Keelvar',error_message=RTRIM(LTRIM(error_message||'|Ranges are missing for <Demurrage>','|'),'|')
	WHERE dd_group_id IN
	(
		SELECT DISTINCT dd_group_id
		FROM  t_inb_keelvar_rate_stg
		WHERE matrix_type='OF_FCL_DnD'
			  AND status IN (gv_inprocess_status,gv_mandatory_fields_failed)
			  AND batch_id=pi_batch_id
			  AND json_message_id=pi_json_message_id
			  AND
			  (
			  (
			   dnd_all_combined IN ('Not Combined','Demurrage + Detention Only','Demurrage + Detention + Port Storage')
			   AND
			   (
				  (dnd_dem_from_1020 IS NULL AND dnd_dem_to_1020 IS NULL )
			   )
			   AND
			   (dnd_dem_20gp_1020 IS NOT NULL OR dnd_dem_40gp_1020 IS NOT NULL OR dnd_dem_40hc_1020 IS NOT NULL OR dnd_dem_45hc_1020 IS NOT NULL)
			   )
			  )
	) AND matrix_type='OF_FCL_DnD'
		  AND status IN (gv_inprocess_status,gv_mandatory_fields_failed)
		  AND batch_id=pi_batch_id
		  AND json_message_id=pi_json_message_id ;
	COMMIT;

	UPDATE t_inb_keelvar_rate_stg SET status=gv_mandatory_fields_failed,last_modified_by='Keelvar',error_message=RTRIM(LTRIM(error_message||'|Ranges are missing for <Detention>','|'),'|')
	WHERE dd_group_id IN
	(
		SELECT DISTINCT dd_group_id
		FROM  t_inb_keelvar_rate_stg
		WHERE matrix_type='OF_FCL_DnD'
			  AND status IN (gv_inprocess_status,gv_mandatory_fields_failed)
			  AND batch_id=pi_batch_id
			  AND json_message_id=pi_json_message_id
			  AND
			  (
			  (
			   (
			   dnd_all_combined IN ('Not Combined')
			   AND
			   (
			     (dnd_det_from_1021 IS NULL AND dnd_det_to_1021 IS NULL )
			   ) AND (dnd_det_20gp_1021 IS NOT NULL OR dnd_det_40gp_1021 IS NOT NULL OR dnd_det_40hc_1021 IS NOT NULL OR dnd_det_45hc_1021 IS NOT NULL)
			  )
			  )
			  )
	) AND matrix_type='OF_FCL_DnD'
		  AND status IN (gv_inprocess_status,gv_mandatory_fields_failed)
		  AND batch_id=pi_batch_id
		  AND json_message_id=pi_json_message_id ;
	COMMIT;

	UPDATE t_inb_keelvar_rate_stg SET status=gv_mandatory_fields_failed,last_modified_by='Keelvar',error_message=RTRIM(LTRIM(error_message||'|Ranges are missing for <Local Port storage>','|'),'|')
	WHERE dd_group_id IN
	(
		SELECT DISTINCT dd_group_id
		FROM  t_inb_keelvar_rate_stg
		WHERE matrix_type='OF_FCL_DnD'
			  AND status IN (gv_inprocess_status,gv_mandatory_fields_failed)
			  AND batch_id=pi_batch_id
			  AND json_message_id=pi_json_message_id
			  AND
			  (
			  (
			   dnd_all_combined IN ('Not Combined','Demurrage + Detention Only')
			   AND
			   (
			      (dnd_prtstrg_from_1023 IS NULL AND dnd_prtstrg_to_1023 IS NULL )
				) AND (dnd_prtstrg_20gp_1023 IS NOT NULL OR dnd_prtstrg_40gp_1023 IS NOT NULL OR dnd_prtstrg_40hc_1023 IS NOT NULL OR dnd_prtstrg_45hc_1023 IS NOT NULL)
			  )
			  )
	)     AND matrix_type in ('OF_FCL_DnD','OF_FCL_DnD_ADHOC')
		  AND status IN (gv_inprocess_status,gv_mandatory_fields_failed)
		  AND batch_id=pi_batch_id
		  AND json_message_id=pi_json_message_id ;
	COMMIT;

	--Range over lapping or order missed
	UPDATE t_inb_keelvar_rate_stg SET status=gv_mandatory_fields_failed,last_modified_by='Keelvar',error_message=RTRIM(LTRIM(error_message||'|'||'From range/To ranges are missing for <Demurrage>','|'),'|')
	WHERE dd_group_id IN
	(
	SELECT dd_group_id
    FROM t_inb_keelvar_rate_stg
	WHERE matrix_type='OF_FCL_DnD'
		  AND status IN (gv_inprocess_status,gv_mandatory_fields_failed)
		  AND batch_id=pi_batch_id
		  AND json_message_id=pi_json_message_id
		  AND (dnd_dem_from_1020 IS NULL OR dnd_dem_to_1020 IS NULL)
		  AND dnd_all_combined IN ('Not Combined','Demurrage + Detention Only','Demurrage + Detention + Port Storage')
		  AND dnd_dem_20gp_1020 IS NOT NULL AND dnd_dem_40gp_1020 IS NOT NULL AND dnd_dem_40hc_1020 IS NOT NULL AND dnd_dem_45hc_1020 IS NOT NULL
	)
	AND matrix_type='OF_FCL_DnD'
		  AND status IN (gv_inprocess_status,gv_mandatory_fields_failed)
		  AND batch_id=pi_batch_id
		  AND json_message_id=pi_json_message_id ;
	COMMIT;

	UPDATE t_inb_keelvar_rate_stg SET status=gv_mandatory_fields_failed,last_modified_by='Keelvar',error_message=RTRIM(LTRIM(error_message||'|'||'Overlapping/Improper ranges are present for <Demurrage>','|'),'|')
	WHERE dd_group_id IN
	(
    SELECT
     dd_group_id
    FROM (
	SELECT dd_group_id,dnd_dem_from_1020,dnd_dem_to_1020,lag(nvl(dnd_dem_to_1020,-1)) over (partition by dd_group_id order by dd_group_id,dnd_dem_from_1020) next_val
    FROM t_inb_keelvar_rate_stg
	WHERE matrix_type in ('OF_FCL_DnD','OF_FCL_DnD_ADHOC')
		  AND status IN (gv_inprocess_status,gv_mandatory_fields_failed)
		  AND batch_id=pi_batch_id
		  AND json_message_id=pi_json_message_id
		  AND dnd_all_combined IN ('Not Combined','Demurrage + Detention Only','Demurrage + Detention + Port Storage')
		  AND dnd_dem_from_1020 IS NOT NULL AND dnd_dem_to_1020 IS NOT NULL
		  AND dnd_dem_20gp_1020 IS NOT NULL AND dnd_dem_40gp_1020 IS NOT NULL AND dnd_dem_40hc_1020 IS NOT NULL AND dnd_dem_45hc_1020 IS NOT NULL
    ) WHERE ((next_val+1<>dnd_dem_from_1020)	OR (dnd_dem_from_1020>dnd_dem_to_1020))
	)
	AND matrix_type in ('OF_FCL_DnD','OF_FCL_DnD_ADHOC')
		  AND status IN (gv_inprocess_status,gv_mandatory_fields_failed)
		  AND batch_id=pi_batch_id
		  AND json_message_id=pi_json_message_id
		  AND INSTR(NVL(error_message,'-'),'From range/To ranges are missing for <Demurrage>')=0;
	COMMIT;

	UPDATE t_inb_keelvar_rate_stg SET status=gv_mandatory_fields_failed,last_modified_by='Keelvar',error_message=RTRIM(LTRIM(error_message||'|'||'From range/To ranges are missing for <Local Port storage>','|'),'|')
	WHERE dd_group_id IN
	(
	SELECT dd_group_id
    FROM t_inb_keelvar_rate_stg
	WHERE matrix_type='OF_FCL_DnD'
		  AND status IN (gv_inprocess_status,gv_mandatory_fields_failed)
		  AND batch_id=pi_batch_id
		  AND json_message_id=pi_json_message_id
		  AND dnd_all_combined IN ('Not Combined','Demurrage + Detention Only')
		  AND (dnd_prtstrg_from_1023 IS NULL OR dnd_prtstrg_to_1023 IS NULL )
		  and dnd_prtstrg_20gp_1023 IS NOT NULL AND dnd_prtstrg_40gp_1023 IS NOT NULL AND dnd_prtstrg_40hc_1023 IS NOT NULL AND dnd_prtstrg_45hc_1023 IS NOT NULL
    )
	AND matrix_type='OF_FCL_DnD'
		  AND status IN (gv_inprocess_status,gv_mandatory_fields_failed)
		  AND batch_id=pi_batch_id
		  AND json_message_id=pi_json_message_id ;
	COMMIT;

	UPDATE t_inb_keelvar_rate_stg SET status=gv_mandatory_fields_failed,last_modified_by='Keelvar',error_message=error_message||'|'||'Overlapping or From range should not equal/greater to TO Ranges or Ranges are missed in Local Port storage'
	WHERE dd_group_id IN
	(
    SELECT
     dd_group_id
    FROM (
	SELECT dd_group_id,dnd_prtstrg_from_1023,dnd_prtstrg_to_1023,lag(nvl(dnd_prtstrg_to_1023,-1)) over (partition by dd_group_id order by dd_group_id,dnd_prtstrg_from_1023) next_val
    FROM t_inb_keelvar_rate_stg
	WHERE matrix_type in ('OF_FCL_DnD','OF_FCL_DnD_ADHOC')
		  AND status IN (gv_inprocess_status,gv_mandatory_fields_failed)
		  AND batch_id=pi_batch_id
		  AND json_message_id=pi_json_message_id
		  AND dnd_all_combined IN ('Not Combined','Demurrage + Detention Only')
		  AND dnd_prtstrg_from_1023 IS NOT NULL AND dnd_prtstrg_to_1023 IS NOT NULL
		  and dnd_prtstrg_20gp_1023 IS NOT NULL AND dnd_prtstrg_40gp_1023 IS NOT NULL AND dnd_prtstrg_40hc_1023 IS NOT NULL AND dnd_prtstrg_45hc_1023 IS NOT NULL
    ) WHERE ((next_val+1<>dnd_prtstrg_from_1023) OR dnd_prtstrg_from_1023=dnd_prtstrg_to_1023)
	)
	AND matrix_type='OF_FCL_DnD'
		  AND status IN (gv_inprocess_status,gv_mandatory_fields_failed)
		  AND batch_id=pi_batch_id
		  AND json_message_id=pi_json_message_id
		  AND INSTR(NVL(error_message,'-'),'From range/To ranges are missing for <Local Port storage>')=0;
	COMMIT;


	UPDATE t_inb_keelvar_rate_stg SET status=gv_mandatory_fields_failed,last_modified_by='Keelvar',error_message=RTRIM(LTRIM(error_message||'|'||'From range/To ranges are missing for <Detention>','|'),'|')
	WHERE dd_group_id IN
	(
	SELECT dd_group_id
    FROM t_inb_keelvar_rate_stg
	WHERE matrix_type='OF_FCL_DnD'
		  AND status IN (gv_inprocess_status,gv_mandatory_fields_failed)
		  AND batch_id=pi_batch_id
		  AND json_message_id=pi_json_message_id
		  AND dnd_all_combined IN ('Not Combined')
		  AND (dnd_det_to_1021 IS NULL OR dnd_det_from_1021 IS NULL)
		  AND dnd_det_20gp_1021 IS NOT NULL AND dnd_det_40gp_1021 IS NOT NULL AND dnd_det_40hc_1021 IS NOT NULL AND dnd_det_45hc_1021 IS NOT NULL
	)
	AND matrix_type='OF_FCL_DnD'
		  AND status IN (gv_inprocess_status,gv_mandatory_fields_failed)
		  AND batch_id=pi_batch_id
		  AND json_message_id=pi_json_message_id ;
	COMMIT;

	UPDATE t_inb_keelvar_rate_stg SET status=gv_mandatory_fields_failed,last_modified_by='Keelvar',error_message=error_message||'|'||'Overlapping or From range should not equal/greater to TO Ranges or Ranges are missed in Detension'
	WHERE dd_group_id IN
	(
    SELECT
     dd_group_id
    FROM (
	SELECT dd_group_id,dnd_det_from_1021,dnd_det_to_1021,lag(nvl(dnd_det_to_1021,-1)) over (partition by dd_group_id order by dd_group_id,dnd_det_from_1021) next_val
    FROM t_inb_keelvar_rate_stg
	WHERE matrix_type in ('OF_FCL_DnD','OF_FCL_DnD_ADHOC')
		  AND status IN (gv_inprocess_status,gv_mandatory_fields_failed)
		  AND batch_id=pi_batch_id
		  AND json_message_id=pi_json_message_id
		  AND dnd_all_combined IN ('Not Combined')
		  AND dnd_det_to_1021 IS NOT NULL AND dnd_det_from_1021 IS NOT NULL
		  AND dnd_det_20gp_1021 IS NOT NULL AND dnd_det_40gp_1021 IS NOT NULL AND dnd_det_40hc_1021 IS NOT NULL AND dnd_det_45hc_1021 IS NOT NULL
    ) WHERE ((next_val+1<>dnd_det_from_1021	) OR (dnd_det_from_1021>=dnd_det_to_1021))
	)
	AND matrix_type in ('OF_FCL_DnD','OF_FCL_DnD_ADHOC')
		  AND status IN (gv_inprocess_status,gv_mandatory_fields_failed)
		  AND batch_id=pi_batch_id
		  AND json_message_id=pi_json_message_id
		  AND INSTR(NVL(error_message,'-'),'From range/To ranges are missing for <Detention>')=0;
	COMMIT;

EXCEPTION
	WHEN OTHERS THEN
	dbms_output.put_line('DD Rates check:'||sqlerrm);
END sp_dd_rates_checking;

END pkg_keelvar_rates_upload;
/