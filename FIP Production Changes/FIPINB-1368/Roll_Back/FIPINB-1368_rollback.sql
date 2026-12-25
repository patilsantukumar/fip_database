--FIPINB-1368 rollback
SET DEFINE OFF;
UPDATE t_inb_costtype_mandatory_fields
   SET rates_query_stmt = 'SELECT RATES_ID FROM T_INB_RATES WHERE ACTIVE_STATUS = ''Y'' AND shiptype_id = 6 AND cost_type_id = 2 AND carrier_id = :carrierId AND service_level_id = :serviceLevelId AND to_date(:shipmentDate) BETWEEN start_date AND end_date AND port_loading_id =  :portOfLoadingId AND discharge_port_id = :portOfDischargeId AND final_dest_id = :finalDestinationId '
       ,discharge_country = 'Y',
       final_dest_country = 'Y',
       port_of_discharge = 'Y',
       final_destination = 'Y'
WHERE key_id IN (166,99);
/
UPDATE t_inb_costtype_mandatory_fields
   SET rates_query_stmt = 'SELECT RATES_ID FROM T_INB_RATES WHERE ACTIVE_STATUS = ''Y'' AND shiptype_id = 7 AND cost_type_id = 2 AND carrier_id = :carrierId AND service_level_id = :serviceLevelId AND to_date(:shipmentDate) BETWEEN start_date AND end_date AND port_loading_id =  :portOfLoadingId '
       ,discharge_country = 'Y',
       final_dest_country = 'Y',
       port_of_discharge = 'Y',
       final_destination = 'Y'
WHERE key_id IN (142);
/

Insert into T_SHIPTYPE_COSTTYPE_MAPPING (MAP_ID,INB_OUTB_ID,SHIPTYPE_CODE,COST_TYPE_CODE,COST_TYPE_DESC,CALC_UNITS,CONT_BL_LEVEL,RATE_CATEGORY,ACTIVE_STATUS,SHIPMENT_LEG,IS_EXP_OR_NO_CAL_COSTTYPE,SHPT_DATE_VALID_FROM,SHPT_DATE_VALID_TO,APPROVAL) values (3,1,'FCL','S03C002','Origin Terminal Handling Charges','PerCBM','CTN','Origin Terminal Handling Charges - 1009','Y','O',null,to_date('01-JAN-2016 00:00:00','DD-MON-YYYY HH24:MI:SS'),to_date('31-DEC-2022 12:00:00','DD-MON-YYYY HH24:MI:SS'),'Auto');
Insert into T_SHIPTYPE_COSTTYPE_MAPPING (MAP_ID,INB_OUTB_ID,SHIPTYPE_CODE,COST_TYPE_CODE,COST_TYPE_DESC,CALC_UNITS,CONT_BL_LEVEL,RATE_CATEGORY,ACTIVE_STATUS,SHIPMENT_LEG,IS_EXP_OR_NO_CAL_COSTTYPE,SHPT_DATE_VALID_FROM,SHPT_DATE_VALID_TO,APPROVAL) values (364,1,'FCL','S03C002','Origin Terminal Handling Charges','PerCBM','CTN','Origin Terminal Handling Charges - 1009','N','O',null,to_date('01-OCT-2022 00:00:00','DD-MON-YYYY HH24:MI:SS'),to_date('31-DEC-2030 00:00:00','DD-MON-YYYY HH24:MI:SS'),'Auto');


COMMIT;