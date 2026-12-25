--FIPINB-1368
UPDATE t_inb_costtype_mandatory_fields
   SET rates_query_stmt = 'SELECT RATES_ID FROM T_INB_RATES WHERE ACTIVE_STATUS = ''Y'' AND shiptype_id = 6 AND cost_type_id = 2 AND carrier_id = :carrierId AND service_level_id = :serviceLevelId AND to_date(:shipmentDate) BETWEEN start_date AND end_date AND port_loading_id =  :portOfLoadingId AND rownum = 1'
       ,discharge_country = 'N',
       final_dest_country = 'N',
       port_of_discharge = 'N',
       final_destination = 'N'
WHERE key_id IN (166,99);
/
UPDATE t_inb_costtype_mandatory_fields
   SET rates_query_stmt = 'SELECT RATES_ID FROM T_INB_RATES WHERE ACTIVE_STATUS = ''Y'' AND shiptype_id = 7 AND cost_type_id = 2 AND carrier_id = :carrierId AND service_level_id = :serviceLevelId AND to_date(:shipmentDate) BETWEEN start_date AND end_date AND port_loading_id =  :portOfLoadingId AND rownum = 1'
       ,discharge_country = 'N',
       final_dest_country = 'N',
       port_of_discharge = 'N',
       final_destination = 'N'
WHERE key_id IN (142);
/
UPDATE t_keelvar_rates_config
   SET conditions = 'rates.shiptype_id = stg.shiptype_id AND  rates.port_loading_id = stg.origin_port_id  '
WHERE  config_type = 'RATES_CHECK'
  AND  cost_type_id = 2 
  AND  matrix_type = 'OF_MF_FCL_2024';
/
UPDATE t_keelvar_rates_config
   SET conditions = '(carrier_id is null or origin_port_id is null or origin_currency_id is null or service_level_id is null)'
WHERE  config_type = 'MANDATORY'
  AND  cost_type_id = 2 
  AND  matrix_type = 'OF_MF_FCL_2024';
/
DELETE t_shiptype_costtype_mapping 
WHERE  cost_type_code = 'S03C002' 
 AND   shiptype_code = 'FCL'
 AND  calc_units = 'PerCBM';
COMMIT;
/