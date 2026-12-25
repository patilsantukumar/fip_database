CREATE TABLE t_vendor_update_temp(vendor_name VARCHAR2(500),
currency VARCHAR2(10),
service_provider_city VARCHAR2(100),
ps4 VARCHAR2(100),
rs4 VARCHAR2(100),
afs_vendor_code VARCHAR2(100));
/

SET DEFINE OFF;

INSERT INTO t_vendor_update_temp VALUES	('Damco Germany GmbH','EUR','Bremen','1000434469','1001095546','600001676');
INSERT INTO t_vendor_update_temp VALUES	('PANALPINA WELTTRANSPORT (DEUTSCHLAND) GMBH','EUR','Nurnberg','1000434499','1001095515','600001695');
INSERT INTO t_vendor_update_temp VALUES	('Damco Germany GmbH','EUR','Nurnberg','1000435044','1001094835','600002226');
INSERT INTO t_vendor_update_temp VALUES	('Panalpina Trasporti Mondiali Spa','EUR','Cerro Maggiore','1000435092','1001094768','600002284');
INSERT INTO t_vendor_update_temp VALUES	('MAERSK A/S BRANCH UK TRADING AS MAERSK A/S','USD','Liverpool','1000436312','1001092986','600003486');
INSERT INTO t_vendor_update_temp VALUES	('Damco Germany GmbH','USD','Bremen','1000436320','1001092974','600003494');
INSERT INTO t_vendor_update_temp VALUES	('PANALPINA WELTTRANSPORT (DEUTSCHLAND) GMBH','USD','Nurnberg','1000436321','1001092976','600003495');
INSERT INTO t_vendor_update_temp VALUES	('Damco Germany GmbH','USD','Nurnberg','1000436332','1001092952','600003506');
INSERT INTO t_vendor_update_temp VALUES	('Panalpina Trasporti Mondiali Spa','USD','Cerro Maggiore','1000436334','1001092944','600003508');
INSERT INTO t_vendor_update_temp VALUES	('PANALPINA TRASPORTI MONDIALI SPA IN LIQUIDAZIONE','USD','Cerro Maggiore','1000436334','1001092944','600003508');
INSERT INTO t_vendor_update_temp VALUES	('Damco Germany GmbH','USD','Hamburg','1000436338','1001092948','600003512');
INSERT INTO t_vendor_update_temp VALUES	('Maersk Line Cape Town','USD','Cape Town','1000436567','1001092641','600003745');
INSERT INTO t_vendor_update_temp VALUES	('Maersk South Africa (Durban)','USD','Cape Town','1000436567','1001092641','600003745');
INSERT INTO t_vendor_update_temp VALUES	('Maersk South Africa (Pty) Ltd','USD','Cape Town','1000436567','1001092641','600003745');
INSERT INTO t_vendor_update_temp VALUES	('Maersk Line Port Elizabeth','USD','Cape Town','1000436567','1001092641','600003745');
INSERT INTO t_vendor_update_temp VALUES	('DSV Air & Sea Ltd. - I701','USD','Hong Kong','1000437007','1001092060','600004189');
INSERT INTO t_vendor_update_temp VALUES	('DSV South Africa (Pty) Ltd.','USD','Johannesburg','1000437367','1001298216','600004555');
INSERT INTO t_vendor_update_temp VALUES	('DSV South Africa (Pty) Ltd.','USD','Cape Town','1000437367','1001298216','600004555');
INSERT INTO t_vendor_update_temp VALUES	('DSV South Africa (Pty) Ltd.','ZAR','Gauteng','1000471959','1000015246','5800001282');
INSERT INTO t_vendor_update_temp VALUES	('DSV South Africa (Pty) Ltd','ZAR','Gauteng','1000471959','1000015246','5800001282');
INSERT INTO t_vendor_update_temp VALUES	('DSV South Africa (Pty) Ltd.','ZAR','Johannesburg','1000471959','1000015246','5800001282');
INSERT INTO t_vendor_update_temp VALUES	('DSV South Africa (Pty) Ltd.','EUR','Johannesburg','1000471959','1000015246','5800001282');
INSERT INTO t_vendor_update_temp VALUES	('Maersk South Africa (Pty) Ltd','ZAR','Cape Town','1000472306','1000015302','5800001670');
INSERT INTO t_vendor_update_temp VALUES	('Maersk Line Cape Town','ZAR','Cape Town','1000472306','1000015302','5800001670');
INSERT INTO t_vendor_update_temp VALUES	('Maersk South Africa (Durban)','ZAR','Cape Town','1000472306','1000015302','5800001670');
INSERT INTO t_vendor_update_temp VALUES	('Maersk Line Port Elizabeth','ZAR','Cape Town','1000472306','1000015302','5800001670');
INSERT INTO t_vendor_update_temp VALUES	('Damco Logistics (Pty) Ltd','ZAR','Cape Town','1000472307','1000430213','5800001671');
INSERT INTO t_vendor_update_temp VALUES	('Damco Logistics (Pty) Ltd','USD','Cape Town','1000472308','1000430214','5800001672');
INSERT INTO t_vendor_update_temp VALUES	('Damco Logistics (Pty) Ltd.','USD','Cape Town','1000472308','1000430214','5800001672');
INSERT INTO t_vendor_update_temp VALUES	('Panalpina Trasporti Mondiali Spa','ZAR','Cerro Maggiore','1000472629','1000431983','5800002140');
INSERT INTO t_vendor_update_temp VALUES	('Damco Germany GmbH','ZAR','Hamburg','1000472630','1000015405','5800002141');
INSERT INTO t_vendor_update_temp VALUES	('PANALPINA WELTTRANSPORT (DEUTSCHLAND) GMBH','ZAR','Nurnberg','1000472631','1000431984','5800002142');
INSERT INTO t_vendor_update_temp VALUES	('Damco Germany GmbH','EUR','Hamburg','1001257498','','9999019646');
INSERT INTO t_vendor_update_temp VALUES	('DSV South Africa (Pty) Ltd.','MXN','Johannesburg','','','ZA01657730');

COMMIT;
/

ALTER TRIGGER trg_t_vendor_map DISABLE;
/

BEGIN 
     FOR i IN  (SELECT tvm.vendor_id,tvm.currency_id,tvm.final_dest_ctry_id,tvm.srv_prvdr_city_id,tvm.vendor_no old_vendor,temp.ps4 new_vendor,					 vendor_map_id
                  FROM t_vendor_update_temp temp,
                       t_vendor tv,
                       t_currency tc,
                       t_location_code tlc,
                       t_vendor_map tvm
                WHERE  temp.vendor_name = tv.vendor_name
                  AND  temp.currency = tc.currency
                  AND  temp.service_provider_city = tlc.location_name
                  AND  tv.vendor_id = tvm.vendor_id
                  AND  tvm.currency_id = tc.currency_id
                  AND  tvm.srv_prvdr_city_id = tlc.location_id
                  AND  tlc.active_status = 'Y'
                  AND  tvm.final_dest_ctry_id = 199
                  AND  tvm.active_status = 'Y'
				  AND  temp.ps4 IS NOT NULL) LOOP
                  
        UPDATE t_vendor_map
           SET vendor_no = i.new_vendor
         WHERE vendor_id = i.vendor_id  
          AND  currency_id = i.currency_id
          AND  final_dest_ctry_id = i.final_dest_ctry_id
          AND  srv_prvdr_city_id = i.srv_prvdr_city_id
          AND  final_dest_ctry_id = 199;
          
         pr_inb_audit_data_insert (
                                   p_old_val    => i.old_vendor,
                                   p_new_val    => i.new_vendor,
                                   p_column     => 'VENDOR_NO',
                                   p_user       => 'FIA',
                                   p_notes      => 'Modified as part of S4  RFC284 changes',
                                   p_action     => 'U',
                                   p_tbl_name   => 'T_VENDOR_MAP',
								   p_vendor_map_id  => i.vendor_map_id);
                                   
    END LOOP;
END;
/

ALTER TRIGGER trg_t_vendor_map ENABLE;
/