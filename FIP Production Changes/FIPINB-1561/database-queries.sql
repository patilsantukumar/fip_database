----- status master entries -----
-- mandatory check status for customer data
insert into t_inb_status_master values (411, 'FIP-INBOUND-CUSTOMER-LISTENER', 't_customer_stg', 'Mandatory fields missing in customer data',SYSDATE,SYSDATE,'FIA',null);

-- cancel flag status for shipment data in staging
insert into t_inb_status_master values (23, 'ShipmentLoad-Final', 'T_INB_*', 'Records become in-active in staging tables due to function code coming as cancel in com-asn',SYSDATE,SYSDATE,'FIA',null);

----- alter queries
alter TABLE t_customer_stg ADD error_message varchar2(4000 char);