Insert into T_CARRIER_MAP (SOURCE_CARRIER_CODE,CARRIER_CODE,CARRIER_NAME,CREATION_DATE,MODIFICATION_DATE,LAST_MODIFIED_BY,MOT_ID) values ('GOLA','GOLA','DB Schenker',sysdate,sysdate,'FIA',1);


Insert into T_CARRIER (CARRIER_ID,CARRIER_CODE,CARRIER_NAME,ACTIVE_STATUS,CREATION_DATE,MODIFICATION_DATE,LAST_MODIFIED_BY,SHW_ON_DSHBRD,LOAD_FLAG,LOAD_LOGIC,CALCULATION_LOGIC,CARRIER_TYPE,INB_OUTB_ID,MOT_ID,INVOICE_CARRIER_NAME,IS_INVOICE_CARRIER) values (79,'GOLA','DB Schenker','Y',sysdate,sysdate,'FIA','Y','Y',null,null,'Carrier',1,1,null,'N');
Insert into T_CARRIER (CARRIER_ID,CARRIER_CODE,CARRIER_NAME,ACTIVE_STATUS,CREATION_DATE,MODIFICATION_DATE,LAST_MODIFIED_BY,SHW_ON_DSHBRD,LOAD_FLAG,LOAD_LOGIC,CALCULATION_LOGIC,CARRIER_TYPE,INB_OUTB_ID,MOT_ID,INVOICE_CARRIER_NAME,IS_INVOICE_CARRIER) values (80,'GOLA','DB Schenker','Y',sysdate,sysdate,'FIA','Y','Y',null,null,'Carrier',1,7,null,'N');
Insert into T_CARRIER (CARRIER_ID,CARRIER_CODE,CARRIER_NAME,ACTIVE_STATUS,CREATION_DATE,MODIFICATION_DATE,LAST_MODIFIED_BY,SHW_ON_DSHBRD,LOAD_FLAG,LOAD_LOGIC,CALCULATION_LOGIC,CARRIER_TYPE,INB_OUTB_ID,MOT_ID,INVOICE_CARRIER_NAME,IS_INVOICE_CARRIER) values (81,'GOLA','DB Schenker','Y',sysdate,sysdate,'FIA','Y','Y',null,null,'Carrier',1,8,null,'N');


insert into T_CARRIER_COSTTYPE_MAP values(10894,6,79,282,'Y');
insert into T_CARRIER_COSTTYPE_MAP values(10895,7,79,282,'Y');
insert into T_CARRIER_COSTTYPE_MAP values(10896,6,79,295,'Y');
insert into T_CARRIER_COSTTYPE_MAP values(10897,6,79,279,'Y');
insert into T_CARRIER_COSTTYPE_MAP values(10898,6,79,249,'Y');
insert into T_CARRIER_COSTTYPE_MAP values(10899,7,79,249,'Y');
insert into T_CARRIER_COSTTYPE_MAP values(10900,6,79,296,'Y');
insert into T_CARRIER_COSTTYPE_MAP values(10901,6,79,297,'Y');
insert into T_CARRIER_COSTTYPE_MAP values(10902,6,79,276,'Y');
insert into T_CARRIER_COSTTYPE_MAP values(10903,6,79,280,'Y');
insert into T_CARRIER_COSTTYPE_MAP values(10904,6,79,281,'Y');
insert into T_CARRIER_COSTTYPE_MAP values(10905,6,79,298,'Y');
insert into T_CARRIER_COSTTYPE_MAP values(10906,7,79,298,'Y');
insert into T_CARRIER_COSTTYPE_MAP values(10907,7,79,299,'Y');
insert into T_CARRIER_COSTTYPE_MAP values(10908,6,79,299,'Y');


insert into t_tolerance values(1016,79,6,100,7,sysdate,sysdate,'agnihvai','Y',null,1,11,999999,830,'agnihvai',1);
insert into t_tolerance values(1017,79,7,100,7,sysdate,sysdate,'agnihvai','Y',null,1,11,999999,830,'agnihvai',1);
insert into t_tolerance values(1018,79,7,100,7,sysdate,sysdate,'agnihvai','Y',null,1,1,999999,50,'agnihvai',1);
insert into t_tolerance values(1019,79,6,100,7,sysdate,sysdate,'agnihvai','Y',null,1,1,999999,50,'agnihvai',1);
insert into t_tolerance values(1020,79,8,100,7,sysdate,sysdate,'agnihvai','Y',null,1,1,999999,50,'agnihvai',1);
insert into t_tolerance values(1021,79,8,100,7,sysdate,sysdate,'agnihvai','Y',null,1,4,999999,50,'agnihvai',1);
insert into t_tolerance values(1022,79,6,100,7,sysdate,sysdate,'agnihvai','Y',null,1,4,999999,50,'agnihvai',1);
insert into t_tolerance values(1023,79,7,100,7,sysdate,sysdate,'agnihvai','Y',null,1,4,999999,50,'agnihvai',1);
insert into t_tolerance values(1024,79,6,100,7,sysdate,sysdate,'agnihvai','Y',null,1,6,999999,6533,'agnihvai',1);
insert into t_tolerance values(1025,79,7,100,7,sysdate,sysdate,'agnihvai','Y',null,1,6,999999,6533,'agnihvai',1);
insert into t_tolerance values(1026,79,6,100,7,sysdate,sysdate,'agnihvai','Y',null,1,2,999999,50,'agnihvai',1);
insert into t_tolerance values(1027,79,8,100,7,sysdate,sysdate,'agnihvai','Y',null,1,2,999999,50,'agnihvai',1);
insert into t_tolerance values(1028,79,7,100,7,sysdate,sysdate,'agnihvai','Y',null,1,2,999999,50,'agnihvai',1);
insert into t_tolerance values(1029,79,6,100,7,sysdate,sysdate,'agnihvai','Y',null,1,7,999999,222,'agnihvai',1);
insert into t_tolerance values(1030,79,7,100,7,sysdate,sysdate,'agnihvai','Y',null,1,7,999999,222,'agnihvai',1);
insert into t_tolerance values(1031,79,8,100,7,sysdate,sysdate,'agnihvai','Y',null,1,7,999999,222,'agnihvai',1);
insert into t_tolerance values(1032,79,6,100,7,sysdate,sysdate,'agnihvai','Y',null,1,13,999999,468,'agnihvai',1);
insert into t_tolerance values(1033,79,7,100,7,sysdate,sysdate,'agnihvai','Y',null,1,13,999999,468,'agnihvai',1);
insert into t_tolerance values(1034,79,8,100,7,sysdate,sysdate,'agnihvai','Y',null,1,13,999999,468,'agnihvai',1);
insert into t_tolerance values(1035,79,6,100,7,sysdate,sysdate,'agnihvai','Y',null,1,19,999999,76,'agnihvai',1);
insert into t_tolerance values(1036,79,7,100,7,sysdate,sysdate,'agnihvai','Y',null,1,19,999999,76,'agnihvai',1);
insert into t_tolerance values(1037,79,8,100,7,sysdate,sysdate,'agnihvai','Y',null,1,19,999999,76,'agnihvai',1);
insert into t_tolerance values(1038,79,6,100,7,sysdate,sysdate,'agnihvai','Y',null,1,23,999999,6520,'agnihvai',1);
insert into t_tolerance values(1039,79,7,100,7,sysdate,sysdate,'agnihvai','Y',null,1,23,999999,6520,'agnihvai',1);
insert into t_tolerance values(1040,79,8,100,7,sysdate,sysdate,'agnihvai','Y',null,1,23,999999,6520,'agnihvai',1);
insert into t_tolerance values(1041,79,6,100,7,sysdate,sysdate,'agnihvai','Y',null,1,16,99999,99,'agnihvai',1);
insert into t_tolerance values(1042,79,6,100,7,sysdate,sysdate,'agnihvai','Y',null,1,5,999999,50,'agnihvai',1);


Insert into T_TE_RATES_CARRIER_MAPPING (TE_CARRIER_NAME,FIP_CARRIER_NAME) values ('DB Schenker_Gola','DB Schenker');
commit;


create or replace procedure scac_code_change
(v_old_carrier_id in t_inb_rates.carrier_id%type,
v_new_carrier_id in t_inb_rates.carrier_id%type)
is
current_id  t_inb_rates.rates_id%type;
--current_det_id  t_inb_rates_details.rates_det_id%type;
po_error_message varchar2(1000);
c_rec t_inb_rates%ROWTYPE;
rec t_inb_rates_details%ROWTYPE;
cursor c1 is 
select * from t_inb_rates where carrier_id=v_old_carrier_id and active_status = 'Y'
order by rates_id asc;
cursor c2 is 
select * from t_inb_rates_details where rates_id = current_id;
Begin
--#current_id - has the rate_id of the first record
for c_rec in c1
loop
current_id:=c_rec.rates_id;
insert into t_inb_rates(rates_id,shiptype_id,cost_type_id,carrier_id,factory_id,origin_region_id,origin_country_id,port_loading_name,dest_region_id,discharge_country_id,discharge_port_name,final_dest_country_id,final_dest_name,
port_loading_id,discharge_port_id,final_dest_id,mcc_hub_id,yard_door,oncarriage_trans_mode,demurrage_detention,demurrage_detention_storage,cost_unit,start_date,end_date,notes,misc_flag1,misc_flag2,
creation_date,modification_date,created_by,last_modified_by,active_status,dest_mode_of_transport,main_carrier_port_in_use,ship_mode_id,ata_flag,ata_type,breakdown,rate_category_id,te_bid_id,message_id,
of_lt_fast,of_lt_slow,of_lt_oc_p2d_truck,of_lt_oc_p2d_rail,of_lcl_lt_p2p,of_lcl_lt_p2d,allocation,rail_lead_time,origin_factory_port_id,origin_factory_country_id,matrix_type,tender_label,matrix_label,te_matrix_type,
rate_type,service_level_id,dest_railramp_cntry_id,dest_railramp_port_id,service_type_id,rt_matrix_type,lot_name)
VALUES(inb_rates_seq.nextval,c_rec.shiptype_id,c_rec.cost_type_id,v_new_carrier_id,c_rec.factory_id,c_rec.origin_region_id,c_rec.origin_country_id,c_rec.port_loading_name,c_rec.dest_region_id,c_rec.discharge_country_id,c_rec.discharge_port_name,c_rec.final_dest_country_id,
c_rec.final_dest_name,c_rec.port_loading_id,c_rec.discharge_port_id,c_rec.final_dest_id,c_rec.mcc_hub_id,c_rec.yard_door,c_rec.oncarriage_trans_mode,c_rec.demurrage_detention,c_rec.demurrage_detention_storage,c_rec.cost_unit,
c_rec.start_date,c_rec.end_date,current_id,c_rec.misc_flag1,c_rec.misc_flag2,sysdate,sysdate,c_rec.created_by,c_rec.last_modified_by,c_rec.active_status,c_rec.dest_mode_of_transport,c_rec.main_carrier_port_in_use,c_rec.ship_mode_id,c_rec.ata_flag,c_rec.ata_type,c_rec.breakdown,c_rec.rate_category_id,c_rec.te_bid_id,c_rec.message_id,
c_rec.of_lt_fast,c_rec.of_lt_slow,c_rec.of_lt_oc_p2d_truck,c_rec.of_lt_oc_p2d_rail,c_rec.of_lcl_lt_p2p,c_rec.of_lcl_lt_p2d,c_rec.allocation,c_rec.rail_lead_time,c_rec.origin_factory_port_id,c_rec.origin_factory_country_id,c_rec.matrix_type,
c_rec.tender_label,c_rec.matrix_label,c_rec.te_matrix_type,c_rec.rate_type,c_rec.service_level_id,c_rec.dest_railramp_cntry_id,c_rec.dest_railramp_port_id,c_rec.service_type_id,c_rec.rt_matrix_type,c_rec.lot_name);

for rec in c2
loop
 insert into t_inb_rates_details (rates_det_id,rates_id,unit_type,range_from,range_to,currency_id,container_type,unit_rate,
 creation_date,modification_date,last_modified_by,active_status,flat_rate,free_days,cost_type_id,weightranges,af_transit_time,allocation) 
VALUES (inb_rates_det_seq.nextval,inb_rates_seq.currval,rec.unit_type,rec.range_from,rec.range_to,rec.currency_id,rec.container_type,rec.unit_rate,
 sysdate,sysdate,'Keelvar-RFC272',rec.active_status,rec.flat_rate,rec.free_days,rec.cost_type_id,rec.weightranges,rec.af_transit_time,rec.allocation);

 commit;
end loop;
end loop;
exception WHEN OTHERS THEN
rollback;
		po_error_message:='Problem During Rates insertion/updation Process'||SUBSTR(SQLERRM,1,200)||dbms_utility.format_error_backtrace;

End scac_code_change;


--Execute below script after compiling above procedure 

execute scac_code_change(56,79);
commit;

