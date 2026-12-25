UPDATE t_inb_keelvar_fip_map_config 
SET fip_column_name = 'dest_railramp_port_car'
WHERE  field_label = 'DESTINATION CY UNLOCODE (supplier)';
/
UPDATE t_inb_keelvar_fip_map_config 
SET fip_column_name = 'dest_railramp_port_adi'
WHERE  field_label = 'DESTINATION CY UNLOCODE (adidas)';
/
UPDATE t_inb_costtype_mandatory_fields
SET rates_query_stmt = 'SELECT RATES_ID FROM T_INB_RATES WHERE ACTIVE_STATUS = ''Y''  AND shiptype_id = 6 
                        AND cost_type_id = 13   AND carrier_id = :carrierId   AND service_level_id = :serviceLevelId 
                        AND to_date(:shipmentDate) BETWEEN start_date AND end_date 
                        AND port_loading_id =  :portOfLoadingId 
                        AND discharge_port_id = :portOfDischargeId
                        AND CASE WHEN NVL(:destRailRampId,9999) = 9999 THEN 9999 ELSE dest_railramp_port_id END = CASE WHEN NVL(:destRailRampId,9999) = 9999 THEN 9999 ELSE :destRailRampId END						
                        AND ((CASE WHEN NVL(:destRailRampId,9999) <> 9999 THEN dest_railramp_port_id END <> CASE WHEN NVL(:destRailRampId,9999) <>  9999 THEN discharge_port_id END)
                        OR (CASE WHEN NVL(:destRailRampId,9999) = 9999 THEN NVL(dest_railramp_port_id,discharge_port_id) END = CASE WHEN NVL(:destRailRampId,9999) =  9999 THEN discharge_port_id END))'
WHERE cost_type_id = '13' 
  AND shiptype_id = '6' 
  AND shpt_date_valid_from = '01-JUL-2024 00:00:00';
/ 
UPDATE t_inb_costtype_mandatory_fields
SET rates_query_stmt = 'SELECT RATES_ID FROM T_INB_RATES WHERE ACTIVE_STATUS = ''Y'' AND shiptype_id = 6 AND cost_type_id = 20 AND carrier_id = :carrierId AND service_level_id = :serviceLevelId AND to_date(:shipmentDate) BETWEEN start_date AND end_date AND discharge_port_id = CASE WHEN NVL(:destRailRampId,9999) = 9999 THEN :portOfDischargeId ELSE :destRailRampId END AND final_dest_id = :finalDestinationId AND oncarriage_trans_mode = :onCarriageTransMode '
WHERE cost_type_id = '20' 
  AND shiptype_id = '6' 
  AND shpt_date_valid_from = '01-JUL-2024 00:00:00'; 
/
UPDATE t_inb_costtype_mandatory_fields SET rates_query_stmt = 'SELECT RATES_ID FROM T_INB_RATES WHERE ACTIVE_STATUS = ''Y'' AND shiptype_id = 6 AND cost_type_id = 15 AND carrier_id = :carrierId AND service_level_id = :serviceLevelId AND to_date(:shipmentDate) BETWEEN start_date AND end_date AND port_loading_id =  :portOfLoadingId AND discharge_port_id = :portOfDischargeId 
AND CASE WHEN NVL(:destRailRampId,9999) = 9999 THEN 9999 ELSE dest_railramp_port_id END = CASE WHEN NVL(:destRailRampId,9999) = 9999 THEN 9999 ELSE :destRailRampId END AND ((CASE WHEN NVL(:destRailRampId,9999) <> 9999 THEN dest_railramp_port_id END <> CASE WHEN NVL(:destRailRampId,9999) <>  9999 THEN discharge_port_id END)
                        OR (CASE WHEN NVL(:destRailRampId,9999) = 9999 THEN NVL(dest_railramp_port_id,discharge_port_id) END = CASE WHEN NVL(:destRailRampId,9999) =  9999 THEN discharge_port_id END))'
WHERE  cost_type_id = 15 
  AND shpt_date_valid_from = '01-JUL-2024 00:00:00';
/
UPDATE t_inb_costtype_mandatory_fields SET rates_query_stmt = 'SELECT RATES_ID FROM T_INB_RATES WHERE ACTIVE_STATUS = ''Y'' AND shiptype_id = 6 AND cost_type_id = 2 AND carrier_id = :carrierId AND service_level_id = :serviceLevelId AND to_date(:shipmentDate) BETWEEN start_date AND end_date AND port_loading_id =  :portOfLoadingId AND rownum = 1 AND CASE WHEN NVL(:destRailRampId,9999) = 9999 THEN 9999 ELSE dest_railramp_port_id END = CASE WHEN NVL(:destRailRampId,9999) = 9999 THEN 9999 ELSE :destRailRampId END 
AND ((CASE WHEN NVL(:destRailRampId,9999) <> 9999 THEN dest_railramp_port_id END <> CASE WHEN NVL(:destRailRampId,9999) <>  9999 THEN discharge_port_id END)
                        OR (CASE WHEN NVL(:destRailRampId,9999) = 9999 THEN NVL(dest_railramp_port_id,discharge_port_id) END = CASE WHEN NVL(:destRailRampId,9999) =  9999 THEN discharge_port_id END))'
WHERE  cost_type_id = 2
AND shpt_date_valid_from = '01-JUL-2024 00:00:00';
/
UPDATE t_inb_costtype_mandatory_fields SET rates_query_stmt = 'SELECT RATES_ID FROM T_INB_RATES WHERE ACTIVE_STATUS = ''Y'' AND shiptype_id = 6 AND cost_type_id = 31 AND carrier_id = :carrierId AND service_level_id = :serviceLevelId AND to_date(:shipmentDate) BETWEEN start_date AND end_date AND port_loading_id =  :portOfLoadingId AND discharge_port_id = :portOfDischargeId
AND CASE WHEN NVL(:destRailRampId,9999) = 9999 THEN 9999 ELSE dest_railramp_port_id END = CASE WHEN NVL(:destRailRampId,9999) = 9999 THEN 9999 ELSE :destRailRampId END
AND ((CASE WHEN NVL(:destRailRampId,9999) <> 9999 THEN dest_railramp_port_id END <> CASE WHEN NVL(:destRailRampId,9999) <>  9999 THEN discharge_port_id END)
                        OR (CASE WHEN NVL(:destRailRampId,9999) = 9999 THEN NVL(dest_railramp_port_id,discharge_port_id) END = CASE WHEN NVL(:destRailRampId,9999) =  9999 THEN discharge_port_id END))
                            '
WHERE  cost_type_id = 31
AND shiptype_id = 6
AND TRUNC(shpt_date_valid_from) = '01-JUL-2024';
/
UPDATE t_inb_costtype_mandatory_fields SET rates_query_stmt = 'SELECT RATES_ID FROM T_INB_RATES WHERE ACTIVE_STATUS = ''Y'' AND shiptype_id = 6 AND cost_type_id = 53 AND carrier_id = :carrierId AND service_level_id = :serviceLevelId AND to_date(:shipmentDate) BETWEEN start_date AND end_date AND port_loading_id =  :portOfLoadingId AND discharge_port_id = :portOfDischargeId
AND CASE WHEN NVL(:destRailRampId,9999) = 9999 THEN 9999 ELSE dest_railramp_port_id END = CASE WHEN NVL(:destRailRampId,9999) = 9999 THEN 9999 ELSE :destRailRampId END
 AND ((CASE WHEN NVL(:destRailRampId,9999) <> 9999 THEN dest_railramp_port_id END <> CASE WHEN NVL(:destRailRampId,9999) <>  9999 THEN discharge_port_id END)
                        OR (CASE WHEN NVL(:destRailRampId,9999) = 9999 THEN NVL(dest_railramp_port_id,discharge_port_id) END = CASE WHEN NVL(:destRailRampId,9999) =  9999 THEN discharge_port_id END))'
WHERE  cost_type_id = 53
AND shiptype_id = 6
AND TRUNC(shpt_date_valid_from) = '01-JUL-2024';
/
UPDATE t_inb_costtype_mandatory_fields SET rates_query_stmt = 'SELECT RATES_ID FROM (SELECT r.RATES_ID FROM T_INB_RATES r, T_INB_RATES_DETAILS rd WHERE r.RATES_ID = rd.RATES_ID AND r.ACTIVE_STATUS = ''Y'' AND r.shiptype_id = 6 AND r.cost_type_id = 22 AND r.carrier_id = :carrierId AND r.service_level_id = :serviceLevelId AND to_date(:shipmentDate) BETWEEN r.start_date AND r.end_date AND r.port_loading_id =  :portOfLoadingId AND r.discharge_port_id = :portOfDischargeId  AND ((CASE WHEN NVL(:destRailRampId,9999) <> 9999 THEN dest_railramp_port_id END <> CASE WHEN NVL(:destRailRampId,9999) <>  9999 THEN discharge_port_id END) OR (CASE WHEN NVL(:destRailRampId,9999) = 9999 THEN NVL(dest_railramp_port_id,discharge_port_id) END = CASE WHEN NVL(:destRailRampId,9999) =  9999 THEN discharge_port_id END)) AND CASE WHEN NVL(:destRailRampId,9999) = 9999 THEN 9999 ELSE dest_railramp_port_id END = CASE WHEN NVL(:destRailRampId,9999) = 9999 THEN 9999 ELSE :destRailRampId END AND CASE WHEN :onCarriageTransMode = ''XXXX'' THEN ''XXXX'' ELSE UPPER(r.oncarriage_trans_mode) END = CASE WHEN :onCarriageTransMode = ''XXXX'' THEN ''XXXX'' ELSE UPPER(:onCarriageTransMode) END AND rd.CONTAINER_TYPE = :containerType ORDER BY rd.UNIT_RATE ASC) WHERE ROWNUM = 1'
WHERE  cost_type_id = 22
AND shiptype_id = 6
AND TRUNC(shpt_date_valid_from) = '01-JUL-2024';
/
UPDATE t_inb_costtype_mandatory_fields SET rates_query_stmt = 'SELECT RATES_ID FROM T_INB_RATES WHERE ACTIVE_STATUS = ''Y'' AND shiptype_id = 6 AND cost_type_id = 16 AND carrier_id = :carrierId AND service_level_id = :serviceLevelId AND to_date(:shipmentDate) BETWEEN start_date AND end_date AND discharge_port_id = :portOfDischargeId
AND CASE WHEN NVL(:destRailRampId,9999) = 9999 THEN 9999 ELSE dest_railramp_port_id END = CASE WHEN NVL(:destRailRampId,9999) = 9999 THEN 9999 ELSE :destRailRampId END 
AND ((CASE WHEN NVL(:destRailRampId,9999) <> 9999 THEN dest_railramp_port_id END <> CASE WHEN NVL(:destRailRampId,9999) <>  9999 THEN discharge_port_id END)
                        OR (CASE WHEN NVL(:destRailRampId,9999) = 9999 THEN NVL(dest_railramp_port_id,discharge_port_id) END = CASE WHEN NVL(:destRailRampId,9999) =  9999 THEN discharge_port_id END))'
WHERE  cost_type_id = 16
AND shiptype_id = 6
AND TRUNC(shpt_date_valid_from) = '01-JUL-2024';
/
UPDATE t_inb_costtype_mandatory_fields SET rates_query_stmt = 'SELECT RATES_ID FROM T_INB_RATES WHERE ACTIVE_STATUS = ''Y'' AND shiptype_id = 6 AND cost_type_id = 49 AND carrier_id = :carrierId AND service_level_id = :serviceLevelId AND to_date(:shipmentDate) BETWEEN start_date AND end_date AND discharge_port_id = :portOfDischargeId
AND CASE WHEN NVL(:destRailRampId,9999) = 9999 THEN 9999 ELSE dest_railramp_port_id END = CASE WHEN NVL(:destRailRampId,9999) = 9999 THEN 9999 ELSE :destRailRampId END

AND ((CASE WHEN NVL(:destRailRampId,9999) <> 9999 THEN dest_railramp_port_id END <> CASE WHEN NVL(:destRailRampId,9999) <>  9999 THEN discharge_port_id END)
                        OR (CASE WHEN NVL(:destRailRampId,9999) = 9999 THEN NVL(dest_railramp_port_id,discharge_port_id) END = CASE WHEN NVL(:destRailRampId,9999) =  9999 THEN discharge_port_id END))'
WHERE  cost_type_id = 49
AND shiptype_id = 6
AND TRUNC(shpt_date_valid_from) = '01-JUL-2024';
/
UPDATE t_inb_costtype_mandatory_fields SET rates_query_stmt = 'SELECT RATES_ID FROM T_INB_RATES WHERE ACTIVE_STATUS = ''Y'' AND shiptype_id = 6 AND cost_type_id = 156 AND carrier_id = :carrierId AND service_level_id = :serviceLevelId AND to_date(:shipmentDate) BETWEEN start_date AND end_date  AND discharge_port_id =  :portOfDischargeId

AND CASE WHEN NVL(:destRailRampId,9999) = 9999 THEN 9999 ELSE dest_railramp_port_id END = CASE WHEN NVL(:destRailRampId,9999) = 9999 THEN 9999 ELSE :destRailRampId END

AND ((CASE WHEN NVL(:destRailRampId,9999) <> 9999 THEN dest_railramp_port_id END <> CASE WHEN NVL(:destRailRampId,9999) <>  9999 THEN discharge_port_id END)
                        OR (CASE WHEN NVL(:destRailRampId,9999) = 9999 THEN NVL(dest_railramp_port_id,discharge_port_id) END = CASE WHEN NVL(:destRailRampId,9999) =  9999 THEN discharge_port_id END))'
WHERE  cost_type_id = 156
AND shiptype_id = 6
AND TRUNC(shpt_date_valid_from) = '01-JUL-2024';
/
UPDATE t_inb_costtype_mandatory_fields SET rates_query_stmt = 'SELECT RATES_ID FROM T_INB_RATES WHERE ACTIVE_STATUS = ''Y'' AND shiptype_id = 6 AND cost_type_id = 249 AND carrier_id = :carrierId AND service_level_id = :serviceLevelId AND to_date(:shipmentDate) BETWEEN start_date AND end_date AND 
origin_country_id = :originCountryId 

AND CASE WHEN NVL(:destRailRampId,9999) = 9999 THEN 9999 ELSE dest_railramp_port_id END = CASE WHEN NVL(:destRailRampId,9999) = 9999 THEN 9999 ELSE :destRailRampId END

AND ((CASE WHEN NVL(:destRailRampId,9999) <> 9999 THEN dest_railramp_port_id END <> CASE WHEN NVL(:destRailRampId,9999) <>  9999 THEN discharge_port_id END)
                        OR (CASE WHEN NVL(:destRailRampId,9999) = 9999 THEN NVL(dest_railramp_port_id,discharge_port_id) END = CASE WHEN NVL(:destRailRampId,9999) =  9999 THEN discharge_port_id END))'
WHERE  cost_type_id = 249
AND shiptype_id = 6
AND TRUNC(shpt_date_valid_from) = '01-JUL-2024';
/
UPDATE t_inb_costtype_mandatory_fields
SET rates_query_stmt = 'SELECT RATES_ID FROM T_INB_RATES WHERE ACTIVE_STATUS = ''Y'' AND shiptype_id = 6 AND cost_type_id = 37 AND carrier_id = :carrierId AND to_date(:shipmentDate) BETWEEN start_date AND end_date 
AND discharge_port_id = CASE WHEN NVL(:destRailRampId,9999) = 9999 THEN :portOfDischargeId ELSE :destRailRampId END 
'
WHERE cost_type_id = '37' 
  AND shiptype_id = '6' 
  AND shpt_date_valid_from = '01-JUL-2024 00:00:00';
/  
UPDATE t_inb_costtype_mandatory_fields
SET rates_query_stmt = 'SELECT RATES_ID FROM T_INB_RATES WHERE ACTIVE_STATUS = ''Y'' AND shiptype_id = 6 AND cost_type_id = 48 AND carrier_id = :carrierId AND to_date(:shipmentDate) BETWEEN start_date AND end_date  AND final_dest_id = :finalDestinationId 
AND discharge_port_id = CASE WHEN NVL(:destRailRampId,9999) = 9999 THEN :portOfDischargeId ELSE :destRailRampId END 
'
WHERE cost_type_id = '48' 
  AND shiptype_id = '6' 
  AND shpt_date_valid_from = '01-JUL-2024 00:00:00';  
/
COMMIT;  
/