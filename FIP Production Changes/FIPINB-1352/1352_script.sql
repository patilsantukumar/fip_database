CREATE TABLE t_inb_temp_fipinb1352 AS
SELECT shipment_id,shp_version,carrier_code old_carrier_code,'DMCQ' new_carrier_code 
FROM t_inb_shp_Stg2 WHERE carrier_code = 'MZLY';

UPDATE t_inb_shp_Stg2
SET carrier_code = 'DMCQ', status = '20'
WHERE carrier_code = 'MZLY';

COMMIT;