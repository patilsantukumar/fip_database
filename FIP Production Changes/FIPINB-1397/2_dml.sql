SET DEFINE OFF;
Insert into T_FIA_CONFIG (KEY_ID,KEY_CATEGORY,KEY_NAME,KEY_VALUE,KEY_DESCRIPTION) values (206,'GL_S4_DEFAULT_ACCT','GL_ACCT','4230104012','Default GL Account S4 postings');
COMMIT;


------------------------------------------------------------------------
------ adding new status in status master ------

update t_inb_status_master set process = 'PublishToSAP', table_name = 'T_INB_INV_*' , description = 'Publishing into inbound S4-HANA tables completed' where status = 670;
delete from t_inb_status_master where status = 671;
update t_inb_status_master set table_name = 'T_INB_PUBLISH_SAP_HANA_*' , description = 'Invoice successfully posted to S4 Kafka' where status = 680;
INSERT INTO t_inb_status_master VALUES (681,'InvoicePostingToS4','T_INB_PUBLISH_SAP_HANA_*','Error occurred while posting invoice to S4 Kafka',SYSDATE,SYSDATE,'FIA',null);
Insert into T_INB_STATUS_MASTER (STATUS,PROCESS,TABLE_NAME,DESCRIPTION,CREATION_DATE,MODIFICATION_DATE,LAST_MODIFIED_BY,UI_DESC) values (690,'InvoiceAckFromS4','T_INB_INVOICE','Successfully posted in S4',to_date('13-MAR-23','DD-MON-RR'),to_date('13-MAR-23','DD-MON-RR'),'FIP',null);
Insert into T_INB_STATUS_MASTER (STATUS,PROCESS,TABLE_NAME,DESCRIPTION,CREATION_DATE,MODIFICATION_DATE,LAST_MODIFIED_BY,UI_DESC) values (691,'InvoiceAckFromS4','T_INB_INVOICE','Errored in S4',to_date('13-MAR-23','DD-MON-RR'),to_date('13-MAR-23','DD-MON-RR'),'FIP',null);


------ adding configuration for adding country id which is on-boarded for S4-HANA ----
insert into t_fia_config values ((select  max(key_id) + 1 from t_fia_config), 'FIP_INB_INVOICE_POSTING_SAP_HANA', 'COUNTRY_ID_FOR_SAP_HANA','199','It contains country id of all countries which follows SAP-HANA flow.');
------------------------------------------------------------------------

INSERT INTO t_inb_gl_accounts_s4_temp  (mot,sail_type,cost_type,cost_type_desc,ship_type,po_or_gl,current_gl_acct,new_gl_acct) VALUES	('Air','Prepaid','A15C001','Air Freight','','PO level','411196','4230104031');
INSERT INTO t_inb_gl_accounts_s4_temp  (mot,sail_type,cost_type,cost_type_desc,ship_type,po_or_gl,current_gl_acct,new_gl_acct) VALUES	('Air','Prepaid','A15C002','Air Freight Premium','','PO level','411196','4230104031');
INSERT INTO t_inb_gl_accounts_s4_temp  (mot,sail_type,cost_type,cost_type_desc,ship_type,po_or_gl,current_gl_acct,new_gl_acct) VALUES	('Air','Prepaid','A11C001','Airport Terminal Handling','','PO level','411196','4230104031');
INSERT INTO t_inb_gl_accounts_s4_temp  (mot,sail_type,cost_type,cost_type_desc,ship_type,po_or_gl,current_gl_acct,new_gl_acct) VALUES	('Air','Prepaid','A05C001','Customs Clearance','','PO level','411196','4230104031');
INSERT INTO t_inb_gl_accounts_s4_temp  (mot,sail_type,cost_type,cost_type_desc,ship_type,po_or_gl,current_gl_acct,new_gl_acct) VALUES	('Air','Prepaid','A12C001','DESTINATION PALLETIZATION','','PO level','411196','4230104031');
INSERT INTO t_inb_gl_accounts_s4_temp  (mot,sail_type,cost_type,cost_type_desc,ship_type,po_or_gl,current_gl_acct,new_gl_acct) VALUES	('Air','Prepaid','A13C001','Destination Storage','','PO level','411196','4230104031');
INSERT INTO t_inb_gl_accounts_s4_temp  (mot,sail_type,cost_type,cost_type_desc,ship_type,po_or_gl,current_gl_acct,new_gl_acct) VALUES	('Air','Prepaid','A18C002','Exceptional charge - Cancellation Fee','','PO level','411196','4230104031');
INSERT INTO t_inb_gl_accounts_s4_temp  (mot,sail_type,cost_type,cost_type_desc,ship_type,po_or_gl,current_gl_acct,new_gl_acct) VALUES	('Air','Prepaid','A18C004','Exceptional charge - Documentation Amendment Fee','','PO level','411196','4230104031');
INSERT INTO t_inb_gl_accounts_s4_temp  (mot,sail_type,cost_type,cost_type_desc,ship_type,po_or_gl,current_gl_acct,new_gl_acct) VALUES	('Air','Prepaid','A18C0018','Exceptional charge - ENS - AMS fee','','PO level','411196','4230104031');
INSERT INTO t_inb_gl_accounts_s4_temp  (mot,sail_type,cost_type,cost_type_desc,ship_type,po_or_gl,current_gl_acct,new_gl_acct) VALUES	('Air','Prepaid','A18C0027','Exceptional charge - FTL Delivery','','PO level','411196','4230104031');
INSERT INTO t_inb_gl_accounts_s4_temp  (mot,sail_type,cost_type,cost_type_desc,ship_type,po_or_gl,current_gl_acct,new_gl_acct) VALUES	('Air','Prepaid','A18C0017','Exceptional charge - Waiting Time','','PO level','411196','4230104031');
INSERT INTO t_inb_gl_accounts_s4_temp  (mot,sail_type,cost_type,cost_type_desc,ship_type,po_or_gl,current_gl_acct,new_gl_acct) VALUES	('Air','Prepaid','A06C001','Export Documentation','','PO level','411196','4230104031');
INSERT INTO t_inb_gl_accounts_s4_temp  (mot,sail_type,cost_type,cost_type_desc,ship_type,po_or_gl,current_gl_acct,new_gl_acct) VALUES	('Air','Prepaid','A03C001','Export Handling','','PO level','411196','4230104031');
INSERT INTO t_inb_gl_accounts_s4_temp  (mot,sail_type,cost_type,cost_type_desc,ship_type,po_or_gl,current_gl_acct,new_gl_acct) VALUES	('Air','Prepaid','A09C001','Handling charge','','PO level','411196','4230104031');
INSERT INTO t_inb_gl_accounts_s4_temp  (mot,sail_type,cost_type,cost_type_desc,ship_type,po_or_gl,current_gl_acct,new_gl_acct) VALUES	('Air','Prepaid','A10C001','HANDOVER FEE','','PO level','411196','4230104031');
INSERT INTO t_inb_gl_accounts_s4_temp  (mot,sail_type,cost_type,cost_type_desc,ship_type,po_or_gl,current_gl_acct,new_gl_acct) VALUES	('Air','Prepaid','A07C001','Inland Trucking','','PO level','411196','4230104031');
INSERT INTO t_inb_gl_accounts_s4_temp  (mot,sail_type,cost_type,cost_type_desc,ship_type,po_or_gl,current_gl_acct,new_gl_acct) VALUES	('Air','Prepaid','A003C003','Origin Fumigation','','PO level','411196','4230104031');
INSERT INTO t_inb_gl_accounts_s4_temp  (mot,sail_type,cost_type,cost_type_desc,ship_type,po_or_gl,current_gl_acct,new_gl_acct) VALUES	('Air','Prepaid','A02C001','Origin Terminal Handling','','PO level','411196','4230104031');
INSERT INTO t_inb_gl_accounts_s4_temp  (mot,sail_type,cost_type,cost_type_desc,ship_type,po_or_gl,current_gl_acct,new_gl_acct) VALUES	('Air','Prepaid','A19C001','Origin Wrapping','','PO level','411196','4230104031');
INSERT INTO t_inb_gl_accounts_s4_temp  (mot,sail_type,cost_type,cost_type_desc,ship_type,po_or_gl,current_gl_acct,new_gl_acct) VALUES	('Air','Prepaid','A003C005','VAT AT DESTINATION-AF','','PO level','411196','4230104031');
INSERT INTO t_inb_gl_accounts_s4_temp  (mot,sail_type,cost_type,cost_type_desc,ship_type,po_or_gl,current_gl_acct,new_gl_acct) VALUES	('Air','Prepaid','A003C004','VAT at origin','','PO level','411196','4230104031');
INSERT INTO t_inb_gl_accounts_s4_temp  (mot,sail_type,cost_type,cost_type_desc,ship_type,po_or_gl,current_gl_acct,new_gl_acct) VALUES	('Air','Prepaid','A14C001','Warehouse delivery','','PO level','411196','4230104031');
INSERT INTO t_inb_gl_accounts_s4_temp  (mot,sail_type,cost_type,cost_type_desc,ship_type,po_or_gl,current_gl_acct,new_gl_acct) VALUES	('Air','Prepaid','A08C001','X-Ray','','PO level','411196','4230104031');
INSERT INTO t_inb_gl_accounts_s4_temp  (mot,sail_type,cost_type,cost_type_desc,ship_type,po_or_gl,current_gl_acct,new_gl_acct) VALUES	('Ocean','','S07C042','B/L fee at destination','FCL','PO level','411117','4230104029');
INSERT INTO t_inb_gl_accounts_s4_temp  (mot,sail_type,cost_type,cost_type_desc,ship_type,po_or_gl,current_gl_acct,new_gl_acct) VALUES	('Ocean','','S05C005','BL fee','MCC','PO level','411112','4230104027');
INSERT INTO t_inb_gl_accounts_s4_temp  (mot,sail_type,cost_type,cost_type_desc,ship_type,po_or_gl,current_gl_acct,new_gl_acct) VALUES	('Ocean','','S05C005','BL fee','FCL','PO level','411117','4230104027');
INSERT INTO t_inb_gl_accounts_s4_temp  (mot,sail_type,cost_type,cost_type_desc,ship_type,po_or_gl,current_gl_acct,new_gl_acct) VALUES	('Ocean','','S05C005','BL fee','LCL','PO level','411117','4230104027');
INSERT INTO t_inb_gl_accounts_s4_temp  (mot,sail_type,cost_type,cost_type_desc,ship_type,po_or_gl,current_gl_acct,new_gl_acct) VALUES	('Ocean','','S07C039','BOBTAIL FEE','FCL','PO level','411195','4230104025');
INSERT INTO t_inb_gl_accounts_s4_temp  (mot,sail_type,cost_type,cost_type_desc,ship_type,po_or_gl,current_gl_acct,new_gl_acct) VALUES	('Ocean','','S03C013','CFS Charges','LCL','PO level','411087','4230104015');
INSERT INTO t_inb_gl_accounts_s4_temp  (mot,sail_type,cost_type,cost_type_desc,ship_type,po_or_gl,current_gl_acct,new_gl_acct) VALUES	('Ocean','','S03C013','CFS Charges','FCL','PO level','411087','4230104015');
INSERT INTO t_inb_gl_accounts_s4_temp  (mot,sail_type,cost_type,cost_type_desc,ship_type,po_or_gl,current_gl_acct,new_gl_acct) VALUES	('Ocean','','S03C010','CFS Monitoring Fee','LCL','PO level','411087','4230104015');
INSERT INTO t_inb_gl_accounts_s4_temp  (mot,sail_type,cost_type,cost_type_desc,ship_type,po_or_gl,current_gl_acct,new_gl_acct) VALUES	('Ocean','','S03C011','CFS Sorting fee','LCL','PO level','411087','4230104015');
INSERT INTO t_inb_gl_accounts_s4_temp  (mot,sail_type,cost_type,cost_type_desc,ship_type,po_or_gl,current_gl_acct,new_gl_acct) VALUES	('Ocean','','S03C026','Customs Inspection','FCL','PO level','411182','4230104023');
INSERT INTO t_inb_gl_accounts_s4_temp  (mot,sail_type,cost_type,cost_type_desc,ship_type,po_or_gl,current_gl_acct,new_gl_acct) VALUES	('Ocean','','S03C026','Customs Inspection','LCL','PO level','411182','4230104023');
INSERT INTO t_inb_gl_accounts_s4_temp  (mot,sail_type,cost_type,cost_type_desc,ship_type,po_or_gl,current_gl_acct,new_gl_acct) VALUES	('Ocean','','S03C009','CY Monitoring Fee','FCL','PO level','411087','4230104015');
INSERT INTO t_inb_gl_accounts_s4_temp  (mot,sail_type,cost_type,cost_type_desc,ship_type,po_or_gl,current_gl_acct,new_gl_acct) VALUES	('Ocean','','S03C049','Destination palletization','LCL','PO level','411195','4230104025');
INSERT INTO t_inb_gl_accounts_s4_temp  (mot,sail_type,cost_type,cost_type_desc,ship_type,po_or_gl,current_gl_acct,new_gl_acct) VALUES	('Ocean','','S07C001','Destination Terminal Handling Charges','FCL','PO level','411113','4230104019');
INSERT INTO t_inb_gl_accounts_s4_temp  (mot,sail_type,cost_type,cost_type_desc,ship_type,po_or_gl,current_gl_acct,new_gl_acct) VALUES	('Ocean','','S07C001','Destination Terminal Handling Charges','LCL','PO level','411113','4230104019');
INSERT INTO t_inb_gl_accounts_s4_temp  (mot,sail_type,cost_type,cost_type_desc,ship_type,po_or_gl,current_gl_acct,new_gl_acct) VALUES	('Ocean','','S07C025','DIT HANDLING','FCL','PO level','411087','4230104015');
INSERT INTO t_inb_gl_accounts_s4_temp  (mot,sail_type,cost_type,cost_type_desc,ship_type,po_or_gl,current_gl_acct,new_gl_acct) VALUES	('Ocean','','S07C002','DO Fee (Delivery Order Fee)','FCL','PO level','411117','4230104029');
INSERT INTO t_inb_gl_accounts_s4_temp  (mot,sail_type,cost_type,cost_type_desc,ship_type,po_or_gl,current_gl_acct,new_gl_acct) VALUES	('Ocean','','S07C002','DO Fee (Delivery Order Fee)','LCL','PO level','411117','4230104029');
INSERT INTO t_inb_gl_accounts_s4_temp  (mot,sail_type,cost_type,cost_type_desc,ship_type,po_or_gl,current_gl_acct,new_gl_acct) VALUES	('Ocean','','S07C008','Exceptional charges - AMS fee','LCL','PO level','411117','4230104029');
INSERT INTO t_inb_gl_accounts_s4_temp  (mot,sail_type,cost_type,cost_type_desc,ship_type,po_or_gl,current_gl_acct,new_gl_acct) VALUES	('Ocean','','S07C008','Exceptional charges - AMS fee','FCL','PO level','411117','4230104029');
INSERT INTO t_inb_gl_accounts_s4_temp  (mot,sail_type,cost_type,cost_type_desc,ship_type,po_or_gl,current_gl_acct,new_gl_acct) VALUES	('Ocean','','S03C031','Exceptional charges - AMS/ACI Amendment Fee','FCL','PO level','411117','4230104029');
INSERT INTO t_inb_gl_accounts_s4_temp  (mot,sail_type,cost_type,cost_type_desc,ship_type,po_or_gl,current_gl_acct,new_gl_acct) VALUES	('Ocean','','S03C031','Exceptional charges - AMS/ACI Amendment Fee','LCL','PO level','411117','4230104029');
INSERT INTO t_inb_gl_accounts_s4_temp  (mot,sail_type,cost_type,cost_type_desc,ship_type,po_or_gl,current_gl_acct,new_gl_acct) VALUES	('Ocean','','S03C053','Exceptional charges - B/L Amendment fee','FCL','PO level','411117','4230104029');
INSERT INTO t_inb_gl_accounts_s4_temp  (mot,sail_type,cost_type,cost_type_desc,ship_type,po_or_gl,current_gl_acct,new_gl_acct) VALUES	('Ocean','','S03C053','Exceptional charges - B/L Amendment fee','LCL','PO level','411117','4230104029');
INSERT INTO t_inb_gl_accounts_s4_temp  (mot,sail_type,cost_type,cost_type_desc,ship_type,po_or_gl,current_gl_acct,new_gl_acct) VALUES	('Ocean','','S99C906','Exceptional charges - Cancellation fee','FCL','PO level','411195','4230104025');
INSERT INTO t_inb_gl_accounts_s4_temp  (mot,sail_type,cost_type,cost_type_desc,ship_type,po_or_gl,current_gl_acct,new_gl_acct) VALUES	('Ocean','','S99C934','Exceptional charges - Cancellation fee - container level','FCL','PO level','411195','4230104025');
INSERT INTO t_inb_gl_accounts_s4_temp  (mot,sail_type,cost_type,cost_type_desc,ship_type,po_or_gl,current_gl_acct,new_gl_acct) VALUES	('Ocean','','S99C907','Exceptional charges - Chassis rent','FCL','PO level','411195','4230104025');
INSERT INTO t_inb_gl_accounts_s4_temp  (mot,sail_type,cost_type,cost_type_desc,ship_type,po_or_gl,current_gl_acct,new_gl_acct) VALUES	('Ocean','','S99C935','Exceptional charges - Chassis rent - container level','FCL','PO level','411195','4230104025');
INSERT INTO t_inb_gl_accounts_s4_temp  (mot,sail_type,cost_type,cost_type_desc,ship_type,po_or_gl,current_gl_acct,new_gl_acct) VALUES	('Ocean','','S03C918','Exceptional Charges - Delay in Transit','FCL','PO level','411087','4230104015');
INSERT INTO t_inb_gl_accounts_s4_temp  (mot,sail_type,cost_type,cost_type_desc,ship_type,po_or_gl,current_gl_acct,new_gl_acct) VALUES	('Ocean','','S03C030','Exceptional charges - Diversion Fee','FCL','PO level','411195','4230104025');
INSERT INTO t_inb_gl_accounts_s4_temp  (mot,sail_type,cost_type,cost_type_desc,ship_type,po_or_gl,current_gl_acct,new_gl_acct) VALUES	('Ocean','','S03C030','Exceptional charges - Diversion Fee','LCL','PO level','411195','4230104025');
INSERT INTO t_inb_gl_accounts_s4_temp  (mot,sail_type,cost_type,cost_type_desc,ship_type,po_or_gl,current_gl_acct,new_gl_acct) VALUES	('Ocean','','S99C938','Exceptional charges - Diversion Fee - container level','FCL','PO level','411195','4230104025');
INSERT INTO t_inb_gl_accounts_s4_temp  (mot,sail_type,cost_type,cost_type_desc,ship_type,po_or_gl,current_gl_acct,new_gl_acct) VALUES	('Ocean','','S99C916','Exceptional charges - Drop Off Fee','FCL','PO level','411195','4230104025');
INSERT INTO t_inb_gl_accounts_s4_temp  (mot,sail_type,cost_type,cost_type_desc,ship_type,po_or_gl,current_gl_acct,new_gl_acct) VALUES	('Ocean','','S07C020','EXCEPTIONAL CHARGES - IMPORT CUSTOMS CLEARANCE','FCL','PO level','411182','4230104023');
INSERT INTO t_inb_gl_accounts_s4_temp  (mot,sail_type,cost_type,cost_type_desc,ship_type,po_or_gl,current_gl_acct,new_gl_acct) VALUES	('Ocean','','S07C020','EXCEPTIONAL CHARGES - IMPORT CUSTOMS CLEARANCE','LCL','PO level','411182','4230104023');
INSERT INTO t_inb_gl_accounts_s4_temp  (mot,sail_type,cost_type,cost_type_desc,ship_type,po_or_gl,current_gl_acct,new_gl_acct) VALUES	('Ocean','','S99C909','Exceptional charges - Multistop Add-on','FCL','PO level','411195','4230104025');
INSERT INTO t_inb_gl_accounts_s4_temp  (mot,sail_type,cost_type,cost_type_desc,ship_type,po_or_gl,current_gl_acct,new_gl_acct) VALUES	('Ocean','','S99C917','Exceptional charges - NMC (Non Manipulation Certificate) Charge','FCL','PO level','411182','4230104023');
INSERT INTO t_inb_gl_accounts_s4_temp  (mot,sail_type,cost_type,cost_type_desc,ship_type,po_or_gl,current_gl_acct,new_gl_acct) VALUES	('Ocean','','S99C917','Exceptional charges - NMC (Non Manipulation Certificate) Charge','LCL','PO level','411182','4230104023');
INSERT INTO t_inb_gl_accounts_s4_temp  (mot,sail_type,cost_type,cost_type_desc,ship_type,po_or_gl,current_gl_acct,new_gl_acct) VALUES	('Ocean','','S07C011','EXCEPTIONAL CHARGES - T1 TRANSIT DOCUMENT FEE','FCL','PO level','411182','4230104023');
INSERT INTO t_inb_gl_accounts_s4_temp  (mot,sail_type,cost_type,cost_type_desc,ship_type,po_or_gl,current_gl_acct,new_gl_acct) VALUES	('Ocean','','S07C011','EXCEPTIONAL CHARGES - T1 TRANSIT DOCUMENT FEE','LCL','PO level','411182','4230104023');
INSERT INTO t_inb_gl_accounts_s4_temp  (mot,sail_type,cost_type,cost_type_desc,ship_type,po_or_gl,current_gl_acct,new_gl_acct) VALUES	('Ocean','','S07C017','Exceptional charges - VGM Weighing fee','FCL','PO level','411087','4230104015');
INSERT INTO t_inb_gl_accounts_s4_temp  (mot,sail_type,cost_type,cost_type_desc,ship_type,po_or_gl,current_gl_acct,new_gl_acct) VALUES	('Ocean','','S07C017','Exceptional charges - VGM Weighing fee','LCL','PO level','411087','4230104015');
INSERT INTO t_inb_gl_accounts_s4_temp  (mot,sail_type,cost_type,cost_type_desc,ship_type,po_or_gl,current_gl_acct,new_gl_acct) VALUES	('Ocean','','S99C905','Exceptional charges - Waiting Time','FCL','PO level','411195','4230104025');
INSERT INTO t_inb_gl_accounts_s4_temp  (mot,sail_type,cost_type,cost_type_desc,ship_type,po_or_gl,current_gl_acct,new_gl_acct) VALUES	('Ocean','','S99C933','Exceptional charges - Waiting Time - container level','FCL','PO level','411195','4230104025');
INSERT INTO t_inb_gl_accounts_s4_temp  (mot,sail_type,cost_type,cost_type_desc,ship_type,po_or_gl,current_gl_acct,new_gl_acct) VALUES	('Ocean','','S03C005','Export Documentation','FCL','PO level','411087','4230104015');
INSERT INTO t_inb_gl_accounts_s4_temp  (mot,sail_type,cost_type,cost_type_desc,ship_type,po_or_gl,current_gl_acct,new_gl_acct) VALUES	('Ocean','','S03C005','Export Documentation','LCL','PO level','411087','4230104015');
INSERT INTO t_inb_gl_accounts_s4_temp  (mot,sail_type,cost_type,cost_type_desc,ship_type,po_or_gl,current_gl_acct,new_gl_acct) VALUES	('Ocean','','S03C004','FCR document amendment fee','FCL','PO level','411087','4230104015');
INSERT INTO t_inb_gl_accounts_s4_temp  (mot,sail_type,cost_type,cost_type_desc,ship_type,po_or_gl,current_gl_acct,new_gl_acct) VALUES	('Ocean','','S03C004','FCR document amendment fee','LCL','PO level','411087','4230104015');
INSERT INTO t_inb_gl_accounts_s4_temp  (mot,sail_type,cost_type,cost_type_desc,ship_type,po_or_gl,current_gl_acct,new_gl_acct) VALUES	('Ocean','','S03C003','FCR document fee','FCL','PO level','411087','4230104015');
INSERT INTO t_inb_gl_accounts_s4_temp  (mot,sail_type,cost_type,cost_type_desc,ship_type,po_or_gl,current_gl_acct,new_gl_acct) VALUES	('Ocean','','S03C003','FCR document fee','LCL','PO level','411087','4230104015');
INSERT INTO t_inb_gl_accounts_s4_temp  (mot,sail_type,cost_type,cost_type_desc,ship_type,po_or_gl,current_gl_acct,new_gl_acct) VALUES	('Ocean','','S03C048','FCR late document fee','FCL','PO level','411087','4230104015');
INSERT INTO t_inb_gl_accounts_s4_temp  (mot,sail_type,cost_type,cost_type_desc,ship_type,po_or_gl,current_gl_acct,new_gl_acct) VALUES	('Ocean','','S03C048','FCR late document fee','LCL','PO level','411087','4230104015');
INSERT INTO t_inb_gl_accounts_s4_temp  (mot,sail_type,cost_type,cost_type_desc,ship_type,po_or_gl,current_gl_acct,new_gl_acct) VALUES	('Ocean','','S02C001','Inland Trucking','FCL','PO level','411087','4230104015');
INSERT INTO t_inb_gl_accounts_s4_temp  (mot,sail_type,cost_type,cost_type_desc,ship_type,po_or_gl,current_gl_acct,new_gl_acct) VALUES	('Ocean','','S02C001','Inland Trucking','LCL','PO level','411087','4230104015');
INSERT INTO t_inb_gl_accounts_s4_temp  (mot,sail_type,cost_type,cost_type_desc,ship_type,po_or_gl,current_gl_acct,new_gl_acct) VALUES	('Ocean','','S03C027','Inspection Fee Import','FCL','PO level','411182','4230104023');
INSERT INTO t_inb_gl_accounts_s4_temp  (mot,sail_type,cost_type,cost_type_desc,ship_type,po_or_gl,current_gl_acct,new_gl_acct) VALUES	('Ocean','','S03C027','Inspection Fee Import','LCL','PO level','411182','4230104023');
INSERT INTO t_inb_gl_accounts_s4_temp  (mot,sail_type,cost_type,cost_type_desc,ship_type,po_or_gl,current_gl_acct,new_gl_acct) VALUES	('Ocean','','S05C003','MCC Cargo Management fee','MCC','PO level','411112','4230104027');
INSERT INTO t_inb_gl_accounts_s4_temp  (mot,sail_type,cost_type,cost_type_desc,ship_type,po_or_gl,current_gl_acct,new_gl_acct) VALUES	('Ocean','','S05C002','MCC Container handling/loading','MCC','PO level','411112','4230104027');
INSERT INTO t_inb_gl_accounts_s4_temp  (mot,sail_type,cost_type,cost_type_desc,ship_type,po_or_gl,current_gl_acct,new_gl_acct) VALUES	('Ocean','','S05C001','MCC Storage','MCC','PO level','411112','4230104027');
INSERT INTO t_inb_gl_accounts_s4_temp  (mot,sail_type,cost_type,cost_type_desc,ship_type,po_or_gl,current_gl_acct,new_gl_acct) VALUES	('Ocean','','S05C004','MCC Terminal Handling charges','MCC','PO level','411112','4230104027');
INSERT INTO t_inb_gl_accounts_s4_temp  (mot,sail_type,cost_type,cost_type_desc,ship_type,po_or_gl,current_gl_acct,new_gl_acct) VALUES	('Ocean','','S06C001','Ocean Freight','MCC','PO level','411112','4230104027');
INSERT INTO t_inb_gl_accounts_s4_temp  (mot,sail_type,cost_type,cost_type_desc,ship_type,po_or_gl,current_gl_acct,new_gl_acct) VALUES	('Ocean','','S06C001','Ocean Freight','FCL','PO level','411111','4230104027');
INSERT INTO t_inb_gl_accounts_s4_temp  (mot,sail_type,cost_type,cost_type_desc,ship_type,po_or_gl,current_gl_acct,new_gl_acct) VALUES	('Ocean','','S06C001','Ocean Freight','LCL','PO level','411111','4230104027');
INSERT INTO t_inb_gl_accounts_s4_temp  (mot,sail_type,cost_type,cost_type_desc,ship_type,po_or_gl,current_gl_acct,new_gl_acct) VALUES	('Ocean','','S08C001','Oncarriage','FCL','PO level','411115','4230104021');
INSERT INTO t_inb_gl_accounts_s4_temp  (mot,sail_type,cost_type,cost_type_desc,ship_type,po_or_gl,current_gl_acct,new_gl_acct) VALUES	('Ocean','','S08C001','Oncarriage','LCL','PO level','411115','4230104021');
INSERT INTO t_inb_gl_accounts_s4_temp  (mot,sail_type,cost_type,cost_type_desc,ship_type,po_or_gl,current_gl_acct,new_gl_acct) VALUES	('Ocean','','S03C017','ORIGIN FUMIGATION','LCL','PO level','411195','4230104025');
INSERT INTO t_inb_gl_accounts_s4_temp  (mot,sail_type,cost_type,cost_type_desc,ship_type,po_or_gl,current_gl_acct,new_gl_acct) VALUES	('Ocean','','S03C017','ORIGIN FUMIGATION','FCL','PO level','411195','4230104025');
INSERT INTO t_inb_gl_accounts_s4_temp  (mot,sail_type,cost_type,cost_type_desc,ship_type,po_or_gl,current_gl_acct,new_gl_acct) VALUES	('Ocean','','S03C015','ORIGIN PALLETIZATION','LCL','PO level','411195','4230104025');
INSERT INTO t_inb_gl_accounts_s4_temp  (mot,sail_type,cost_type,cost_type_desc,ship_type,po_or_gl,current_gl_acct,new_gl_acct) VALUES	('Ocean','','S03C015','ORIGIN PALLETIZATION','FCL','PO level','411195','4230104025');
INSERT INTO t_inb_gl_accounts_s4_temp  (mot,sail_type,cost_type,cost_type_desc,ship_type,po_or_gl,current_gl_acct,new_gl_acct) VALUES	('Ocean','','S03C012','Origin Storage','LCL','PO level','411087','4230104015');
INSERT INTO t_inb_gl_accounts_s4_temp  (mot,sail_type,cost_type,cost_type_desc,ship_type,po_or_gl,current_gl_acct,new_gl_acct) VALUES	('Ocean','','S03C012','Origin Storage','FCL','PO level','411087','4230104015');
INSERT INTO t_inb_gl_accounts_s4_temp  (mot,sail_type,cost_type,cost_type_desc,ship_type,po_or_gl,current_gl_acct,new_gl_acct) VALUES	('Ocean','','S03C002','Origin Terminal Handling Charges','FCL','PO level','411087','4230104015');
INSERT INTO t_inb_gl_accounts_s4_temp  (mot,sail_type,cost_type,cost_type_desc,ship_type,po_or_gl,current_gl_acct,new_gl_acct) VALUES	('Ocean','','S03C002','Origin Terminal Handling Charges','LCL','PO level','411087','4230104015');
INSERT INTO t_inb_gl_accounts_s4_temp  (mot,sail_type,cost_type,cost_type_desc,ship_type,po_or_gl,current_gl_acct,new_gl_acct) VALUES	('Ocean','','S03C016','Origin Wrapping','LCL','PO level','411195','4230104025');
INSERT INTO t_inb_gl_accounts_s4_temp  (mot,sail_type,cost_type,cost_type_desc,ship_type,po_or_gl,current_gl_acct,new_gl_acct) VALUES	('Ocean','','S03C016','Origin Wrapping','FCL','PO level','411195','4230104025');
INSERT INTO t_inb_gl_accounts_s4_temp  (mot,sail_type,cost_type,cost_type_desc,ship_type,po_or_gl,current_gl_acct,new_gl_acct) VALUES	('Ocean','','S07021','PRE-PULL CHARGE','FCL','PO level','411195','4230104025');
INSERT INTO t_inb_gl_accounts_s4_temp  (mot,sail_type,cost_type,cost_type_desc,ship_type,po_or_gl,current_gl_acct,new_gl_acct) VALUES	('Ocean','','S07C043','VAT at Destination','FCL','PO level','411195','4230104025');
INSERT INTO t_inb_gl_accounts_s4_temp  (mot,sail_type,cost_type,cost_type_desc,ship_type,po_or_gl,current_gl_acct,new_gl_acct) VALUES	('Ocean','','S07C043','VAT at Destination','LCL','PO level','411195','4230104025');
INSERT INTO t_inb_gl_accounts_s4_temp  (mot,sail_type,cost_type,cost_type_desc,ship_type,po_or_gl,current_gl_acct,new_gl_acct) VALUES	('Ocean','','S03C051','VAT at origin','FCL','PO level','411087','4230104015');
INSERT INTO t_inb_gl_accounts_s4_temp  (mot,sail_type,cost_type,cost_type_desc,ship_type,po_or_gl,current_gl_acct,new_gl_acct) VALUES	('Ocean','','S03C051','VAT at origin','LCL','PO level','411087','4230104015');
INSERT INTO t_inb_gl_accounts_s4_temp  (mot,sail_type,cost_type,cost_type_desc,ship_type,po_or_gl,current_gl_acct,new_gl_acct) VALUES	('Ocean','','S07C019','VGM FEE','FCL','PO level','411087','4230104015');
INSERT INTO t_inb_gl_accounts_s4_temp  (mot,sail_type,cost_type,cost_type_desc,ship_type,po_or_gl,current_gl_acct,new_gl_acct) VALUES	('Ocean','','S07C019','VGM FEE','LCL','PO level','411087','4230104015');
INSERT INTO t_inb_gl_accounts_s4_temp  (mot,sail_type,cost_type,cost_type_desc,ship_type,po_or_gl,current_gl_acct,new_gl_acct) VALUES	('Truck','Collect','T03C001','3PL Management','LTL','PO level','411350','4230104037');
INSERT INTO t_inb_gl_accounts_s4_temp  (mot,sail_type,cost_type,cost_type_desc,ship_type,po_or_gl,current_gl_acct,new_gl_acct) VALUES	('Truck','Prepaid','T03C001','3PL Management','LTL','PO level','411350','4230104037');
INSERT INTO t_inb_gl_accounts_s4_temp  (mot,sail_type,cost_type,cost_type_desc,ship_type,po_or_gl,current_gl_acct,new_gl_acct) VALUES	('Truck','Collect','T11C007','Customs Clearance from Tunesia and Turkey - Export','FTL','PO level','411182','4230104035');
INSERT INTO t_inb_gl_accounts_s4_temp  (mot,sail_type,cost_type,cost_type_desc,ship_type,po_or_gl,current_gl_acct,new_gl_acct) VALUES	('Truck','Collect','T11C007','Customs Clearance from Tunesia and Turkey - Export','LTL','PO level','411182','4230104035');
INSERT INTO t_inb_gl_accounts_s4_temp  (mot,sail_type,cost_type,cost_type_desc,ship_type,po_or_gl,current_gl_acct,new_gl_acct) VALUES	('Truck','Prepaid','T11C007','Customs Clearance from Tunesia and Turkey - Export','FTL','PO level','411182','4230104035');
INSERT INTO t_inb_gl_accounts_s4_temp  (mot,sail_type,cost_type,cost_type_desc,ship_type,po_or_gl,current_gl_acct,new_gl_acct) VALUES	('Truck','Prepaid','T11C007','Customs Clearance from Tunesia and Turkey - Export','LTL','PO level','411182','4230104035');
INSERT INTO t_inb_gl_accounts_s4_temp  (mot,sail_type,cost_type,cost_type_desc,ship_type,po_or_gl,current_gl_acct,new_gl_acct) VALUES	('Truck','Collect','T06C001','Documentation fee carnet TIR','FTL','PO level','411350','4230104037');
INSERT INTO t_inb_gl_accounts_s4_temp  (mot,sail_type,cost_type,cost_type_desc,ship_type,po_or_gl,current_gl_acct,new_gl_acct) VALUES	('Truck','Collect','T06C001','Documentation fee carnet TIR','LTL','PO level','411350','4230104037');
INSERT INTO t_inb_gl_accounts_s4_temp  (mot,sail_type,cost_type,cost_type_desc,ship_type,po_or_gl,current_gl_acct,new_gl_acct) VALUES	('Truck','Prepaid','T06C001','Documentation fee carnet TIR','FTL','PO level','411350','4230104037');
INSERT INTO t_inb_gl_accounts_s4_temp  (mot,sail_type,cost_type,cost_type_desc,ship_type,po_or_gl,current_gl_acct,new_gl_acct) VALUES	('Truck','Prepaid','T06C001','Documentation fee carnet TIR','LTL','PO level','411350','4230104037');
INSERT INTO t_inb_gl_accounts_s4_temp  (mot,sail_type,cost_type,cost_type_desc,ship_type,po_or_gl,current_gl_acct,new_gl_acct) VALUES	('Truck','Collect','T06C002','Documentation fee cmr/dn','FTL','PO level','411350','4230104037');
INSERT INTO t_inb_gl_accounts_s4_temp  (mot,sail_type,cost_type,cost_type_desc,ship_type,po_or_gl,current_gl_acct,new_gl_acct) VALUES	('Truck','Collect','T06C002','Documentation fee cmr/dn','LTL','PO level','411350','4230104037');
INSERT INTO t_inb_gl_accounts_s4_temp  (mot,sail_type,cost_type,cost_type_desc,ship_type,po_or_gl,current_gl_acct,new_gl_acct) VALUES	('Truck','Prepaid','T06C002','Documentation fee cmr/dn','FTL','PO level','411350','4230104037');
INSERT INTO t_inb_gl_accounts_s4_temp  (mot,sail_type,cost_type,cost_type_desc,ship_type,po_or_gl,current_gl_acct,new_gl_acct) VALUES	('Truck','Prepaid','T06C002','Documentation fee cmr/dn','LTL','PO level','411350','4230104037');
INSERT INTO t_inb_gl_accounts_s4_temp  (mot,sail_type,cost_type,cost_type_desc,ship_type,po_or_gl,current_gl_acct,new_gl_acct) VALUES	('Truck','Collect','T06C003','Documentation fee T1','FTL','PO level','411350','4230104037');
INSERT INTO t_inb_gl_accounts_s4_temp  (mot,sail_type,cost_type,cost_type_desc,ship_type,po_or_gl,current_gl_acct,new_gl_acct) VALUES	('Truck','Collect','T06C003','Documentation fee T1','LTL','PO level','411350','4230104037');
INSERT INTO t_inb_gl_accounts_s4_temp  (mot,sail_type,cost_type,cost_type_desc,ship_type,po_or_gl,current_gl_acct,new_gl_acct) VALUES	('Truck','Prepaid','T06C003','Documentation fee T1','FTL','PO level','411350','4230104037');
INSERT INTO t_inb_gl_accounts_s4_temp  (mot,sail_type,cost_type,cost_type_desc,ship_type,po_or_gl,current_gl_acct,new_gl_acct) VALUES	('Truck','Prepaid','T06C003','Documentation fee T1','LTL','PO level','411350','4230104037');
INSERT INTO t_inb_gl_accounts_s4_temp  (mot,sail_type,cost_type,cost_type_desc,ship_type,po_or_gl,current_gl_acct,new_gl_acct) VALUES	('Truck','Collect','T09C001','Express FTL rate','FTL','PO level','411116','4230104033');
INSERT INTO t_inb_gl_accounts_s4_temp  (mot,sail_type,cost_type,cost_type_desc,ship_type,po_or_gl,current_gl_acct,new_gl_acct) VALUES	('Truck','Prepaid','T09C001','Express FTL rate','FTL','PO level','411116','4230104033');
INSERT INTO t_inb_gl_accounts_s4_temp  (mot,sail_type,cost_type,cost_type_desc,ship_type,po_or_gl,current_gl_acct,new_gl_acct) VALUES	('Truck','Collect','T08C002','FTL rate(Box trailer)','FTL','PO level','411116','4230104033');
INSERT INTO t_inb_gl_accounts_s4_temp  (mot,sail_type,cost_type,cost_type_desc,ship_type,po_or_gl,current_gl_acct,new_gl_acct) VALUES	('Truck','Prepaid','T08C002','FTL rate(Box trailer)','FTL','PO level','411116','4230104033');
INSERT INTO t_inb_gl_accounts_s4_temp  (mot,sail_type,cost_type,cost_type_desc,ship_type,po_or_gl,current_gl_acct,new_gl_acct) VALUES	('Truck','Collect','T08C001','FTL rate(Tilt trailer)','FTL','PO level','411116','4230104033');
INSERT INTO t_inb_gl_accounts_s4_temp  (mot,sail_type,cost_type,cost_type_desc,ship_type,po_or_gl,current_gl_acct,new_gl_acct) VALUES	('Truck','Prepaid','T08C001','FTL rate(Tilt trailer)','FTL','PO level','411116','4230104033');
INSERT INTO t_inb_gl_accounts_s4_temp  (mot,sail_type,cost_type,cost_type_desc,ship_type,po_or_gl,current_gl_acct,new_gl_acct) VALUES	('Truck','Collect','T05C001','Loading fee','LTL','PO level','411350','4230104037');
INSERT INTO t_inb_gl_accounts_s4_temp  (mot,sail_type,cost_type,cost_type_desc,ship_type,po_or_gl,current_gl_acct,new_gl_acct) VALUES	('Truck','Collect','T05C001','Loading fee','FTL','PO level','411350','4230104037');
INSERT INTO t_inb_gl_accounts_s4_temp  (mot,sail_type,cost_type,cost_type_desc,ship_type,po_or_gl,current_gl_acct,new_gl_acct) VALUES	('Truck','Prepaid','T05C001','Loading fee','LTL','PO level','411350','4230104037');
INSERT INTO t_inb_gl_accounts_s4_temp  (mot,sail_type,cost_type,cost_type_desc,ship_type,po_or_gl,current_gl_acct,new_gl_acct) VALUES	('Truck','Prepaid','T05C001','Loading fee','FTL','PO level','411350','4230104037');
INSERT INTO t_inb_gl_accounts_s4_temp  (mot,sail_type,cost_type,cost_type_desc,ship_type,po_or_gl,current_gl_acct,new_gl_acct) VALUES	('Truck','Collect','T07C001','LTL rate','LTL','PO level','411116','4230104033');
INSERT INTO t_inb_gl_accounts_s4_temp  (mot,sail_type,cost_type,cost_type_desc,ship_type,po_or_gl,current_gl_acct,new_gl_acct) VALUES	('Truck','Prepaid','T07C001','LTL rate','LTL','PO level','411116','4230104033');
INSERT INTO t_inb_gl_accounts_s4_temp  (mot,sail_type,cost_type,cost_type_desc,ship_type,po_or_gl,current_gl_acct,new_gl_acct) VALUES	('Truck','Collect','T02C002','Pick up handling charge','LTL','PO level','411350','4230104037');
INSERT INTO t_inb_gl_accounts_s4_temp  (mot,sail_type,cost_type,cost_type_desc,ship_type,po_or_gl,current_gl_acct,new_gl_acct) VALUES	('Truck','Prepaid','T02C002','Pick up handling charge','LTL','PO level','411350','4230104037');
INSERT INTO t_inb_gl_accounts_s4_temp  (mot,sail_type,cost_type,cost_type_desc,ship_type,po_or_gl,current_gl_acct,new_gl_acct) VALUES	('Truck','Collect','T02C003','Pick up warehouse storage','LTL','PO level','411350','4230104037');
INSERT INTO t_inb_gl_accounts_s4_temp  (mot,sail_type,cost_type,cost_type_desc,ship_type,po_or_gl,current_gl_acct,new_gl_acct) VALUES	('Truck','Prepaid','T02C003','Pick up warehouse storage','LTL','PO level','411350','4230104037');
INSERT INTO t_inb_gl_accounts_s4_temp  (mot,sail_type,cost_type,cost_type_desc,ship_type,po_or_gl,current_gl_acct,new_gl_acct) VALUES	('Truck','Collect','T02C001','Pick-up rate','LTL','PO level','411350','4230104037');
INSERT INTO t_inb_gl_accounts_s4_temp  (mot,sail_type,cost_type,cost_type_desc,ship_type,po_or_gl,current_gl_acct,new_gl_acct) VALUES	('Truck','Prepaid','T02C001','Pick-up rate','LTL','PO level','411350','4230104037');
INSERT INTO t_inb_gl_accounts_s4_temp  (mot,sail_type,cost_type,cost_type_desc,ship_type,po_or_gl,current_gl_acct,new_gl_acct) VALUES	('Truck','Collect','T04C001','Special Handling DE','LTL','PO level','411350','4230104037');
INSERT INTO t_inb_gl_accounts_s4_temp  (mot,sail_type,cost_type,cost_type_desc,ship_type,po_or_gl,current_gl_acct,new_gl_acct) VALUES	('Truck','Prepaid','T04C001','Special Handling DE','LTL','PO level','411350','4230104037');
INSERT INTO t_inb_gl_accounts_s4_temp  (mot,sail_type,cost_type,cost_type_desc,ship_type,po_or_gl,current_gl_acct,new_gl_acct) VALUES	('Truck','Collect','T04C003','Special Handling FR','LTL','PO level','411350','4230104037');
INSERT INTO t_inb_gl_accounts_s4_temp  (mot,sail_type,cost_type,cost_type_desc,ship_type,po_or_gl,current_gl_acct,new_gl_acct) VALUES	('Truck','Prepaid','T04C003','Special Handling FR','LTL','PO level','411350','4230104037');
INSERT INTO t_inb_gl_accounts_s4_temp  (mot,sail_type,cost_type,cost_type_desc,ship_type,po_or_gl,current_gl_acct,new_gl_acct) VALUES	('Truck','Collect','T04C002','Special Handling UK','LTL','PO level','411350','4230104037');
INSERT INTO t_inb_gl_accounts_s4_temp  (mot,sail_type,cost_type,cost_type_desc,ship_type,po_or_gl,current_gl_acct,new_gl_acct) VALUES	('Truck','Prepaid','T04C002','Special Handling UK','LTL','PO level','411350','4230104037');
INSERT INTO t_inb_gl_accounts_s4_temp  (mot,sail_type,cost_type,cost_type_desc,ship_type,po_or_gl,current_gl_acct,new_gl_acct) VALUES	('Truck','Collect','T10C001','Unloading','FTL','PO level','411350','4230104037');
INSERT INTO t_inb_gl_accounts_s4_temp  (mot,sail_type,cost_type,cost_type_desc,ship_type,po_or_gl,current_gl_acct,new_gl_acct) VALUES	('Truck','Collect','T10C001','Unloading','LTL','PO level','411350','4230104037');
INSERT INTO t_inb_gl_accounts_s4_temp  (mot,sail_type,cost_type,cost_type_desc,ship_type,po_or_gl,current_gl_acct,new_gl_acct) VALUES	('Truck','Prepaid','T10C001','Unloading','FTL','PO level','411350','4230104037');
INSERT INTO t_inb_gl_accounts_s4_temp  (mot,sail_type,cost_type,cost_type_desc,ship_type,po_or_gl,current_gl_acct,new_gl_acct) VALUES	('Truck','Prepaid','T10C001','Unloading','LTL','PO level','411350','4230104037');
INSERT INTO t_inb_gl_accounts_s4_temp  (mot,sail_type,cost_type,cost_type_desc,ship_type,po_or_gl,current_gl_acct,new_gl_acct) VALUES	('Air','Collect','A15C001','Air Freight','','GL level','411191','4230104006');
INSERT INTO t_inb_gl_accounts_s4_temp  (mot,sail_type,cost_type,cost_type_desc,ship_type,po_or_gl,current_gl_acct,new_gl_acct) VALUES	('Air','Collect','A15C002','Air Freight Premium','','GL level','411191','4230104006');
INSERT INTO t_inb_gl_accounts_s4_temp  (mot,sail_type,cost_type,cost_type_desc,ship_type,po_or_gl,current_gl_acct,new_gl_acct) VALUES	('Air','Collect','A11C001','Airport Terminal Handling','','GL level','411193','4230104008');
INSERT INTO t_inb_gl_accounts_s4_temp  (mot,sail_type,cost_type,cost_type_desc,ship_type,po_or_gl,current_gl_acct,new_gl_acct) VALUES	('Air','Collect','A05C001','Customs Clearance','','GL level','411320','4230104013');
INSERT INTO t_inb_gl_accounts_s4_temp  (mot,sail_type,cost_type,cost_type_desc,ship_type,po_or_gl,current_gl_acct,new_gl_acct) VALUES	('Air','Collect','A12C001','DESTINATION PALLETIZATION','','GL level','411193','4230104008');
INSERT INTO t_inb_gl_accounts_s4_temp  (mot,sail_type,cost_type,cost_type_desc,ship_type,po_or_gl,current_gl_acct,new_gl_acct) VALUES	('Air','Collect','A13C001','Destination Storage','','GL level','411194','4230104009');
INSERT INTO t_inb_gl_accounts_s4_temp  (mot,sail_type,cost_type,cost_type_desc,ship_type,po_or_gl,current_gl_acct,new_gl_acct) VALUES	('Air','Collect','A18C002','Exceptional charge - Cancellation Fee','','GL level','411320','4230104013');
INSERT INTO t_inb_gl_accounts_s4_temp  (mot,sail_type,cost_type,cost_type_desc,ship_type,po_or_gl,current_gl_acct,new_gl_acct) VALUES	('Air','Collect','A18C003','Exceptional charge - Customs Inspection At Airport','','GL level','411182','4230103006');
INSERT INTO t_inb_gl_accounts_s4_temp  (mot,sail_type,cost_type,cost_type_desc,ship_type,po_or_gl,current_gl_acct,new_gl_acct) VALUES	('Air','Prepaid','A18C003','Exceptional charge - Customs Inspection At Airport','','GL level','411182','4230103006');
INSERT INTO t_inb_gl_accounts_s4_temp  (mot,sail_type,cost_type,cost_type_desc,ship_type,po_or_gl,current_gl_acct,new_gl_acct) VALUES	('Air','Collect','A18C004','Exceptional charge - Documentation Amendment Fee','','GL level','411320','4230104013');
INSERT INTO t_inb_gl_accounts_s4_temp  (mot,sail_type,cost_type,cost_type_desc,ship_type,po_or_gl,current_gl_acct,new_gl_acct) VALUES	('Air','Collect','A18C0018','Exceptional charge - ENS - AMS fee','','GL level','411320','4230104013');
INSERT INTO t_inb_gl_accounts_s4_temp  (mot,sail_type,cost_type,cost_type_desc,ship_type,po_or_gl,current_gl_acct,new_gl_acct) VALUES	('Air','Collect','A18C0027','Exceptional charge - FTL Delivery','','GL level','411320','4230104013');
INSERT INTO t_inb_gl_accounts_s4_temp  (mot,sail_type,cost_type,cost_type_desc,ship_type,po_or_gl,current_gl_acct,new_gl_acct) VALUES	('Air','Collect','A18C0013','Exceptional charge - Physical Inspection','','GL level','411182','4230103006');
INSERT INTO t_inb_gl_accounts_s4_temp  (mot,sail_type,cost_type,cost_type_desc,ship_type,po_or_gl,current_gl_acct,new_gl_acct) VALUES	('Air','Prepaid','A18C0013','Exceptional charge - Physical Inspection','','GL level','411182','4230103006');
INSERT INTO t_inb_gl_accounts_s4_temp  (mot,sail_type,cost_type,cost_type_desc,ship_type,po_or_gl,current_gl_acct,new_gl_acct) VALUES	('Air','Collect','A18C0017','Exceptional charge - Waiting Time','','GL level','411320','4230104013');
INSERT INTO t_inb_gl_accounts_s4_temp  (mot,sail_type,cost_type,cost_type_desc,ship_type,po_or_gl,current_gl_acct,new_gl_acct) VALUES	('Air','Collect','A06C001','Export Documentation','','GL level','411320','4230104013');
INSERT INTO t_inb_gl_accounts_s4_temp  (mot,sail_type,cost_type,cost_type_desc,ship_type,po_or_gl,current_gl_acct,new_gl_acct) VALUES	('Air','Collect','A03C001','Export Handling','','GL level','411320','4230104013');
INSERT INTO t_inb_gl_accounts_s4_temp  (mot,sail_type,cost_type,cost_type_desc,ship_type,po_or_gl,current_gl_acct,new_gl_acct) VALUES	('Air','Collect','A09C001','Handling charge','','GL level','411193','4230104008');
INSERT INTO t_inb_gl_accounts_s4_temp  (mot,sail_type,cost_type,cost_type_desc,ship_type,po_or_gl,current_gl_acct,new_gl_acct) VALUES	('Air','Collect','A10C001','HANDOVER FEE','','GL level','411193','4230104008');
INSERT INTO t_inb_gl_accounts_s4_temp  (mot,sail_type,cost_type,cost_type_desc,ship_type,po_or_gl,current_gl_acct,new_gl_acct) VALUES	('Air','Collect','A07C001','Inland Trucking','','GL level','411320','4230104013');
INSERT INTO t_inb_gl_accounts_s4_temp  (mot,sail_type,cost_type,cost_type_desc,ship_type,po_or_gl,current_gl_acct,new_gl_acct) VALUES	('Air','Collect','A003C003','Origin Fumigation','','GL level','411320','4230104013');
INSERT INTO t_inb_gl_accounts_s4_temp  (mot,sail_type,cost_type,cost_type_desc,ship_type,po_or_gl,current_gl_acct,new_gl_acct) VALUES	('Air','Collect','A02C001','Origin Terminal Handling','','GL level','411320','4230104013');
INSERT INTO t_inb_gl_accounts_s4_temp  (mot,sail_type,cost_type,cost_type_desc,ship_type,po_or_gl,current_gl_acct,new_gl_acct) VALUES	('Air','Collect','A19C001','Origin Wrapping','','GL level','411320','4230104013');
INSERT INTO t_inb_gl_accounts_s4_temp  (mot,sail_type,cost_type,cost_type_desc,ship_type,po_or_gl,current_gl_acct,new_gl_acct) VALUES	('Air','Collect','S99C919','OTHER (ROUNDING)','','GL level','411195','4230104012');
INSERT INTO t_inb_gl_accounts_s4_temp  (mot,sail_type,cost_type,cost_type_desc,ship_type,po_or_gl,current_gl_acct,new_gl_acct) VALUES	('Air','Prepaid','S99C919','OTHER (ROUNDING)','','GL level','411195','4230104012');
INSERT INTO t_inb_gl_accounts_s4_temp  (mot,sail_type,cost_type,cost_type_desc,ship_type,po_or_gl,current_gl_acct,new_gl_acct) VALUES	('Air','Collect','A003C005','VAT AT DESTINATION-AF','','GL level','411320','4230104013');
INSERT INTO t_inb_gl_accounts_s4_temp  (mot,sail_type,cost_type,cost_type_desc,ship_type,po_or_gl,current_gl_acct,new_gl_acct) VALUES	('Air','Collect','A003C004','VAT at origin','','GL level','411320','4230104013');
INSERT INTO t_inb_gl_accounts_s4_temp  (mot,sail_type,cost_type,cost_type_desc,ship_type,po_or_gl,current_gl_acct,new_gl_acct) VALUES	('Air','Collect','A14C001','Warehouse delivery','','GL level','411193','4230104008');
INSERT INTO t_inb_gl_accounts_s4_temp  (mot,sail_type,cost_type,cost_type_desc,ship_type,po_or_gl,current_gl_acct,new_gl_acct) VALUES	('Air','Collect','A08C001','X-Ray','','GL level','411320','4230104013');
INSERT INTO t_inb_gl_accounts_s4_temp  (mot,sail_type,cost_type,cost_type_desc,ship_type,po_or_gl,current_gl_acct,new_gl_acct) VALUES	('Ocean','','S07C005','Demurrage','FCL','GL level','411114','4230104005');
INSERT INTO t_inb_gl_accounts_s4_temp  (mot,sail_type,cost_type,cost_type_desc,ship_type,po_or_gl,current_gl_acct,new_gl_acct) VALUES	('Ocean','','S09C003','Demurrage / Detention / PortStorage Combined','FCL','GL level','411114','4230104005');
INSERT INTO t_inb_gl_accounts_s4_temp  (mot,sail_type,cost_type,cost_type_desc,ship_type,po_or_gl,current_gl_acct,new_gl_acct) VALUES	('Ocean','','S09C002','Demurrage / Detention Combined','FCL','GL level','411114','4230104005');
INSERT INTO t_inb_gl_accounts_s4_temp  (mot,sail_type,cost_type,cost_type_desc,ship_type,po_or_gl,current_gl_acct,new_gl_acct) VALUES	('Ocean','','S07C029','DESTINATION OFF-DOCK HANDLING - OF','FCL','GL level','411114','4230104005');
INSERT INTO t_inb_gl_accounts_s4_temp  (mot,sail_type,cost_type,cost_type_desc,ship_type,po_or_gl,current_gl_acct,new_gl_acct) VALUES	('Ocean','','S07C004','Destination Port Storage','FCL','GL level','411114','4230104005');
INSERT INTO t_inb_gl_accounts_s4_temp  (mot,sail_type,cost_type,cost_type_desc,ship_type,po_or_gl,current_gl_acct,new_gl_acct) VALUES	('Ocean','','S09C001','Detention','FCL','GL level','411114','4230104005');
INSERT INTO t_inb_gl_accounts_s4_temp  (mot,sail_type,cost_type,cost_type_desc,ship_type,po_or_gl,current_gl_acct,new_gl_acct) VALUES	('Ocean','','S03C023','Exceptional charges - Storage Charges at Rail Yard','FCL','GL level','411114','4230104005');
INSERT INTO t_inb_gl_accounts_s4_temp  (mot,sail_type,cost_type,cost_type_desc,ship_type,po_or_gl,current_gl_acct,new_gl_acct) VALUES	('Ocean','','S03C024','Exceptional charges - Storage Charges at Truckers Yard','FCL','GL level','411114','4230104005');
INSERT INTO t_inb_gl_accounts_s4_temp  (mot,sail_type,cost_type,cost_type_desc,ship_type,po_or_gl,current_gl_acct,new_gl_acct) VALUES	('Ocean','','S06C042','Ocean Freight Premium','FCL','GL level','411330','4230104012');
INSERT INTO t_inb_gl_accounts_s4_temp  (mot,sail_type,cost_type,cost_type_desc,ship_type,po_or_gl,current_gl_acct,new_gl_acct) VALUES	('Ocean','','S06C042','Ocean Freight Premium','LCL','GL level','411330','4230104012');


COMMIT;


-----------------------------------------------Ayan Changes---------------------------------------------------------
Insert into T_COMPANY_CODES (COUNTRY_ID,COUNTRY_CODE,COMPANY_CODE,ACTIVE_STATUS,CREATION_DATE,CREATED_BY,MODIFICATION_DATE,LAST_MODIFIED_BY,COMPANY_CODE_S4) values (208,'CH',null,'Y',to_date('03-APR-23','DD-MON-RR'),'FIP',null,null,'CH01');

UPDATE t_company_codes SET
COMPANY_CODE_S4 = 'ZA01'
WHERE country_id = 199;

update T_COUNTRY_COSTTYPE_BILLTO_MAP set
is_material_country = 'N'
where final_dest_ctry_id in  (199) 
and is_material_country = 'Y';

COMMIT;
/

