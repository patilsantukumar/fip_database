ALTER TABLE t_inb_shp_stg2 ADD (dnd_days NUMBER,dps_days NUMBER);
ALTER TABLE t_inb_shipment ADD (dnd_days NUMBER,dps_days NUMBER);
ALTER TABLE t_inb_inv_cont_line_item ADD (applicable_days NUMBER);
ALTER TABLE t_inb_inv_bl_line_item ADD (applicable_days NUMBER);

UPDATE t_shiptype_costtype_mapping  SET approval = 'Auto' WHERE cost_type_code = 'S07C004' and shiptype_code = 'FCL';

UPDATE t_shiptype_costtype_mapping  SET approval = 'Auto' WHERE cost_type_code = 'S09C002' and shiptype_code = 'FCL';

COMMIT;