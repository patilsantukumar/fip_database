-- T_INB_PO_STG2: added the primary key with name = PO_STG_ID and setting the values in this column for existing records using rownum
alter TABLE T_INB_PO_STG2 ADD po_stg_id NUMBER;
UPDATE T_INB_PO_STG2 SET PO_STG_ID = T_INB_PO_STG2_PK_SEQ.NEXTVAL;
ALTER TABLE t_inb_po_stg2 MODIFY po_stg_id primary key;

-- T_INB_MILESTONE_STG2: added the primary key with name = milestone_stg_id and setting the values in this column for existing records using rownum
alter TABLE T_INB_MILESTONE_STG2 ADD milestone_stg_id NUMBER;
UPDATE T_INB_MILESTONE_STG2 SET milestone_stg_id = T_INB_MILESTONE_STG2_PK_SEQ.NEXTVAL;
ALTER TABLE T_INB_MILESTONE_STG2 MODIFY milestone_stg_id primary key;

---- T_INB_SHP_STG2: added a new column
alter TABLE T_INB_SHP_STG2 ADD shipment_number VARCHAR2(255 CHAR) default null;

-- SOURCE_SYSTEM adding t_inb_po
alter TABLE T_INB_PO_STG2 ADD SOURCE_SYSTEM VARCHAR2(25 CHAR) default null;

-- insert new status

insert into t_inb_status_master VALUES(111,'ShipmentLoad-Final','T_INB_*', 'Records become in-active due to function code coming as cancel in com-asn',SYSDATE,SYSDATE,'FIP',null);

COMMIT;



