UPDATE t_keelvar_rates_config
   SET conditions = REPLACE(conditions,'NVL(stg.dest_railramp_port_id,9999)','NVL(DECODE(stg.service_type_id,6,NULL,stg.dest_railramp_port_id),9999)')
WHERE  matrix_type = 'OF_MF_FCL_2024' 
AND config_type = 'RATES_CHECK'
AND conditions LIKE '%NVL(stg.dest_railramp_port_id,9999)%'; 
/

UPDATE t_keelvar_rates_config
   SET conditions = REPLACE(conditions,'stg.dest_railramp_port_id','DECODE(stg.service_type_id,5,NULL,stg.dest_railramp_port_id)')
WHERE  matrix_type = 'OF_MF_FCL_2024' 
AND config_type = 'RATES_CHECK'
AND conditions NOT LIKE '%NVL(DECODE(stg.service_type_id,5,NULL,stg.dest_railramp_port_id),9999)%';  

/


REM INSERTING into T_KEELVAR_RATES_CONFIG
SET DEFINE OFF;
delete from T_KEELVAR_RATES_CONFIG where te_config_id in (2280,2285);
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2280,'adidas Global Ocean Freight Tender 2024-2025 / MAIN FREIGHT','OF_MF_FCL_2024','FCL','RATES_CHECK','rates.shiptype_id = stg.shiptype_id AND  rates.port_loading_id = stg.origin_port_id AND rates.discharge_port_id = stg.dest_port_id  AND (( rates.oncarriage_trans_mode IS NOT NULL AND upper(rates.oncarriage_trans_mode)  = (select UPPER(mode_desc) from t_inb_oncarriage_trans_mode where INSTR('',''||UPPER(te_mapping)||'','','',''||UPPER(stg.on_carr_mot)||'','') >0)) OR (rates.oncarriage_trans_mode IS NULL))  AND CASE WHEN upper(rates.oncarriage_trans_mode) in (''RAIL'',''RAIL-TRUCK'',''RAIL/TRUCK'') THEN TO_CHAR(NVL(rates.dest_railramp_port_id,9999)) ELSE ''1'' END = CASE WHEN upper(rates.oncarriage_trans_mode) in (''RAIL'',''RAIL-TRUCK'',''RAIL/TRUCK'') THEN TO_CHAR(NVL(DECODE(stg.service_type_id,6,NULL,stg.dest_railramp_port_id),9999)) ELSE ''1'' END AND rates.service_type_id = stg.service_type_id',18,'COST_TYPE_ID_18','mcc_hub_id=null,factory_id=null,of_lt_slow=null,of_lt_oc_p2d_truck=null,of_lt_oc_p2d_rail=null,of_lcl_lt_p2p=null,allocation=null,origin_factory_country_id=null,dest_mode_of_transport=null',null,'dest_currency_id');
Insert into T_KEELVAR_RATES_CONFIG (TE_CONFIG_ID,EVENT_NAME,MATRIX_TYPE,SHIPTYPE_CODE,CONFIG_TYPE,CONDITIONS,COST_TYPE_ID,COLUMN_NAME,MESSAGE,STG_COLUMN_NAME,STG_CURRENCY_COLUMN) values (2285,'adidas Global Ocean Freight Tender 2024-2025 / MAIN FREIGHT','OF_MF_FCL_2024','FCL','RATES_CHECK','  rates.shiptype_id = stg.shiptype_id AND  rates.port_loading_id = stg.origin_port_id AND rates.discharge_port_id = stg.dest_port_id AND (( rates.oncarriage_trans_mode IS NOT NULL AND upper(rates.oncarriage_trans_mode)  = (select UPPER(mode_desc) from t_inb_oncarriage_trans_mode where INSTR('',''||UPPER(te_mapping)||'','','',''||UPPER(stg.on_carr_mot)||'','') >0)) OR (rates.oncarriage_trans_mode IS NULL)) AND CASE WHEN upper(rates.oncarriage_trans_mode) in (''RAIL'',''RAIL-TRUCK'',''RAIL/TRUCK'') THEN TO_CHAR(NVL(rates.dest_railramp_port_id,9999)) ELSE ''1'' END = CASE WHEN upper(rates.oncarriage_trans_mode) in (''RAIL'',''RAIL-TRUCK'',''RAIL/TRUCK'') THEN TO_CHAR(NVL(DECODE(stg.service_type_id,6,NULL,stg.dest_railramp_port_id),9999)) ELSE ''1'' END AND rates.service_type_id = stg.service_type_id',22,'COST_TYPE_ID_22','mcc_hub_id=null,factory_id=null,of_lt_slow=null,of_lt_oc_p2d_truck=null,of_lt_oc_p2d_rail=null,of_lcl_lt_p2p=null,allocation=null,origin_factory_country_id=null,dest_mode_of_transport=null',null,'dest_currency_id');

UPDATE t_inb_rates 
SET dest_railramp_cntry_id = NULL,
dest_railramp_port_id = NULL
WHERE rt_matrix_type IN ('OF_OC_FCL_2024','OF_MF_FCL_2024')
AND service_type_id = 6
AND active_status = 'Y';
/

COMMIT;
/


