UPDATE t_keelvar_rates_config 
SET conditions = '(carrier_id is null or origin_port_id is null or dest_port_id is null or dest_currency_id is null or service_level_id is null
or (service_type_id = 5 AND dest_railramp_port_id is null))'
,message = 'CASE WHEN carrier_id is null THEN ''Provide Valid Carrier or Carrier should not empty|'' END||
CASE WHEN origin_port_id is null THEN ''Provide Valid Origin Port or Should not empty|'' END||
CASE WHEN dest_port_id is null THEN ''Provide Valid Destination Port or Should not empty|'' END||
CASE WHEN service_level_id is null THEN ''Provide Valid Service Level or Should not empty|'' END||
CASE WHEN (service_type_id = 5 AND dest_railramp_port_id is null) THEN ''Provide Valid Destination rail ramp port for service type port-destination rail ramp or should not be empty|'' END||
CASE WHEN dest_currency_id is null THEN ''Provide Valid Destination Currency or Should not empty|'' END'
WHERE matrix_type = 'OF_MF_FCL_2024' 
AND cost_type_id = 15 
AND config_type = 'MANDATORY';
/

UPDATE t_keelvar_rates_config 
SET conditions = '(carrier_id is null or origin_port_id is null or origin_currency_id is null or service_level_id is null
or (service_type_id = 5 AND dest_railramp_port_id is null))'
,message = 'CASE WHEN carrier_id is null THEN ''Provide Valid Carrier or Carrier should not empty|'' END||
CASE WHEN origin_port_id is null THEN ''Provide Valid Origin Port or Should not empty|'' END||
CASE WHEN dest_port_id is null THEN ''Provide Valid Destination Port or Should not empty|'' END||
CASE WHEN service_level_id is null THEN ''Provide Valid Service Level or Should not empty|'' END||
CASE WHEN (service_type_id = 5 AND dest_railramp_port_id is null) THEN ''Provide Valid Destination rail ramp port for service type port-destination rail ramp or should not be empty|'' END||
CASE WHEN origin_currency_id is null THEN ''Provide Valid Origin Currency or Should not empty|'' END' 
WHERE matrix_type = 'OF_MF_FCL_2024'
AND cost_type_id = 2
AND config_type = 'MANDATORY';
/

UPDATE t_keelvar_rates_config 
SET conditions = '(carrier_id is null or origin_port_id is null or dest_port_id is null or currency_id is null or service_level_id is null
or (service_type_id = 5 AND dest_railramp_port_id is null))'
,message = 'CASE WHEN carrier_id is null THEN ''Provide Valid Carrier or Carrier should not empty|'' END||
CASE WHEN origin_port_id is null THEN ''Provide Valid Origin Port or Should not empty|'' END||
CASE WHEN dest_port_id is null THEN ''Provide Valid Destination Port or Should not empty|'' END||
CASE WHEN service_level_id is null THEN ''Provide Valid Service Level or Should not empty|'' END||
CASE WHEN (service_type_id = 5 AND dest_railramp_port_id is null) THEN ''Provide Valid Destination rail ramp port for service type port-destination rail ramp or should not be empty|'' END||
CASE WHEN currency_id is null THEN ''Provide Valid Currency or Should not empty|'' END' 
WHERE matrix_type = 'OF_MF_FCL_2024'
AND cost_type_id = 13
AND config_type = 'MANDATORY';
/

UPDATE t_keelvar_rates_config 
SET conditions = '(carrier_id is null or origin_port_id is null or dest_port_id is null or origin_currency_id is null or service_level_id is null
or (service_type_id = 5 AND dest_railramp_port_id is null))'
,message = 'CASE WHEN carrier_id is null THEN ''Provide Valid Carrier or Carrier should not empty|'' END||
CASE WHEN origin_port_id is null THEN ''Provide Valid Origin Port or Should not empty|'' END||
CASE WHEN dest_port_id is null THEN ''Provide Valid Destination Port or Should not empty|'' END||
CASE WHEN service_level_id is null THEN ''Provide Valid Service Level or Should not empty|'' END||
CASE WHEN (service_type_id = 5 AND dest_railramp_port_id is null) THEN ''Provide Valid Destination rail ramp port for service type port-destination rail ramp or should not be empty|'' END||
CASE WHEN origin_currency_id is null THEN ''Provide Valid Origin Currency or Should not empty|'' END' 
WHERE matrix_type = 'OF_MF_FCL_2024'
AND cost_type_id = 31
AND config_type = 'MANDATORY';
/

UPDATE t_keelvar_rates_config 
SET conditions = '(carrier_id is null or origin_port_id is null or dest_port_id is null or currency_id is null or service_level_id is null
or (service_type_id = 5 AND dest_railramp_port_id is null))'
,message = 'CASE WHEN carrier_id is null THEN ''Provide Valid Carrier or Carrier should not empty|'' END||
CASE WHEN origin_port_id is null THEN ''Provide Valid Origin Port or Should not empty|'' END||
CASE WHEN dest_port_id is null THEN ''Provide Valid Destination Port or Should not empty|'' END||
CASE WHEN service_level_id is null THEN ''Provide Valid Service Level or Should not empty|'' END||
CASE WHEN (service_type_id = 5 AND dest_railramp_port_id is null) THEN ''Provide Valid Destination rail ramp port for service type port-destination rail ramp or should not be empty|'' END||
CASE WHEN currency_id is null THEN ''Provide Valid Currency or Should not empty|'' END'
WHERE matrix_type = 'OF_MF_FCL_2024' 
AND cost_type_id = 53
AND config_type = 'MANDATORY';
/

UPDATE t_keelvar_rates_config 
SET conditions = '(carrier_id is null or origin_port_id is null or dest_port_id is null or
(UPPER(on_carr_mot) in (''RAIL'',''RAIL-TRUCK'') AND dest_railramp_port_id is null) or dest_currency_id is null or service_level_id is null
or (service_type_id = 5 AND dest_railramp_port_id is null))'
,message = 'CASE WHEN carrier_id is null THEN ''Provide Valid Carrier or Carrier should not empty|'' END||
CASE WHEN origin_port_id is null THEN ''Provide Valid Origin Port or Should not empty|'' END||
CASE WHEN dest_port_id is null THEN ''Provide Valid Destination Port or Should not empty|'' END||
CASE WHEN (upper(on_carr_mot) in (''RAIL'',''RAIL-TRUCK'') AND dest_railramp_port_id is null) THEN ''Provide Valid Destination Rail Ramp Port or Should not empty|'' END||
CASE WHEN service_level_id is null THEN ''Provide Valid Service Level or Should not empty|'' END||
CASE WHEN (service_type_id = 5 AND dest_railramp_port_id is null) THEN ''Provide Valid Destination rail ramp port for service type port-destination rail ramp or should not be empty|'' END||
CASE WHEN dest_currency_id is null THEN ''Provide Valid Destination Currency or Should not empty|'' END' 
WHERE matrix_type = 'OF_MF_FCL_2024'
AND cost_type_id = 22
AND config_type = 'MANDATORY';
/

UPDATE t_keelvar_rates_config 
SET conditions = '(carrier_id is null or origin_port_id is null or dest_port_id is null or
(UPPER(on_carr_mot) in (''RAIL'',''RAIL-TRUCK'') AND dest_railramp_port_id is null) or dest_currency_id is null or service_level_id is null
or (service_type_id = 5 AND dest_railramp_port_id is null))'
,message = 'CASE WHEN carrier_id is null THEN ''Provide Valid Carrier or Carrier should not empty|'' END||
CASE WHEN origin_port_id is null THEN ''Provide Valid Origin Port or Should not empty|'' END||
CASE WHEN dest_port_id is null THEN ''Provide Valid Destination Port or Should not empty|'' END||
CASE WHEN (upper(on_carr_mot) in (''RAIL'',''RAIL-TRUCK'') AND dest_railramp_port_id is null) THEN ''Provide Valid Destination Rail Ramp Port or Should not empty|'' END||
CASE WHEN service_level_id is null THEN ''Provide Valid Service Level or Should not empty|'' END||
CASE WHEN (service_type_id = 5 AND dest_railramp_port_id is null) THEN ''Provide Valid Destination rail ramp port for service type port-destination rail ramp or should not be empty|'' END||
CASE WHEN dest_currency_id is null THEN ''Provide Valid Destination Currency or Should not empty|'' END' 
WHERE matrix_type = 'OF_MF_FCL_2024'
AND cost_type_id = 18
AND config_type = 'MANDATORY';
/

UPDATE t_keelvar_rates_config 
SET conditions = '(carrier_id is null or dest_currency_id is null or dest_port_id is null) or origin_port_id is null 
or (service_type_id = 5 AND dest_railramp_port_id is null))'
,message = 'CASE WHEN carrier_id is null THEN ''Provide Valid Carrier or Carrier should not empty|'' END||
CASE WHEN dest_port_id is null THEN ''Provide Valid Destination Port or Should not empty|'' END||
CASE WHEN service_level_id is null THEN ''Provide Valid Service Level or Should not empty|'' END||
CASE WHEN (service_type_id = 5 AND dest_railramp_port_id is null) THEN ''Provide Valid Destination rail ramp port for service type port-destination rail ramp or should not be empty|'' END||
CASE WHEN dest_currency_id is null THEN ''Provide Valid Destination Currency or Should not empty|'' END' 
WHERE matrix_type = 'OF_MF_FCL_2024'
AND cost_type_id = 16
AND config_type = 'MANDATORY';
/

UPDATE t_keelvar_rates_config 
SET conditions = '(carrier_id is null or dest_currency_id is null or dest_port_id is null
or (service_type_id = 5 AND dest_railramp_port_id is null))'
,message = 'CASE WHEN carrier_id is null THEN ''Provide Valid Carrier or Carrier should not empty|'' END||
CASE WHEN dest_port_id is null THEN ''Provide Valid Destination Port or Should not empty|'' END||
CASE WHEN service_level_id is null THEN ''Provide Valid Service Level or Should not empty|'' END||
CASE WHEN (service_type_id = 5 AND dest_railramp_port_id is null) THEN ''Provide Valid Destination rail ramp port for service type port-destination rail ramp or should not be empty|'' END||
CASE WHEN dest_currency_id is null THEN ''Provide Valid Destination Currency or Should not empty|'' END'
WHERE matrix_type = 'OF_MF_FCL_2024' 
AND cost_type_id = 49
AND config_type = 'MANDATORY';
/


UPDATE t_keelvar_rates_config 
SET conditions = '(carrier_id is null or dest_currency_id is null or dest_port_id is null
or (service_type_id = 5 AND dest_railramp_port_id is null))'
,message = 'CASE WHEN carrier_id is null THEN ''Provide Valid Carrier or Carrier should not empty|'' END||
CASE WHEN dest_port_id is null THEN ''Provide Valid Destination Port or Should not empty|'' END||
CASE WHEN service_level_id is null THEN ''Provide Valid Service Level or Should not empty|'' END||
CASE WHEN (service_type_id = 5 AND dest_railramp_port_id is null) THEN ''Provide Valid Destination rail ramp port for service type port-destination rail ramp or should not be empty|'' END||
CASE WHEN dest_currency_id is null THEN ''Provide Valid Destination Currency or Should not empty|'' END'
WHERE matrix_type = 'OF_MF_FCL_2024' 
AND cost_type_id = 156
AND config_type = 'MANDATORY';
/

UPDATE t_keelvar_rates_config 
SET conditions = '(carrier_id is null or origin_cntry_id is null or origin_currency_id is null or
(service_type_id = 5 AND dest_railramp_port_id is null))'
,message = 'CASE WHEN carrier_id is null THEN ''Provide Valid Carrier or Carrier should not empty|'' END||
CASE WHEN origin_cntry_id is null THEN ''Provide Valid Origin Country or Should not empty|'' END||
CASE WHEN (service_type_id = 5 AND dest_railramp_port_id is null) THEN ''Provide Valid Destination rail ramp port for service type port-destination rail ramp or should not be empty|'' END||
CASE WHEN origin_currency_id is null THEN ''Provide Valid Origin Currency or Should not empty|'' END'
WHERE matrix_type = 'OF_MF_FCL_2024' 
AND cost_type_id = 249
AND config_type = 'MANDATORY';
/

commit;