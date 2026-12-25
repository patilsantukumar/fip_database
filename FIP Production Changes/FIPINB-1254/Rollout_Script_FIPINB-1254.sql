update T_INB_RATES_details
set UNIT_TYPE='PerContainer',
modification_date=sysdate,
last_modified_by='agnihvai'
where RATES_ID in
(select A.RATES_ID from t_inb_rates a where 
a.cost_type_id=2 AND A.COST_UNIT='PerCBM'
AND TRUNC(A.END_DATE)>'01-JAN-23'
AND A.ACTIVE_STATUS='Y'
AND A.SHIPTYPE_ID=6);

update T_INB_RATES
set cost_unit='PerContainer',
modification_date=sysdate,
last_modified_by='agnihvai'
WHERE RATES_ID IN
(select A.RATES_ID from t_inb_rates a where 
a.cost_type_id=2 AND A.COST_UNIT='PerCBM'
AND TRUNC(A.END_DATE)>'01-JAN-23'
AND A.ACTIVE_STATUS='Y'
AND A.SHIPTYPE_ID=6);

commit;

update T_INB_RATES_details
set UNIT_TYPE='PerCBM',
modification_date=sysdate,
last_modified_by='agnihvai'
where RATES_ID in
(select A.RATES_ID from t_inb_rates a where 
a.cost_type_id=2 AND A.COST_UNIT='PerContainer'
--AND TRUNC(A.END_DATE)>'01-JAN-23'
AND A.ACTIVE_STATUS='Y'
AND A.SHIPTYPE_ID=7);

update T_INB_RATES
set cost_unit='PerCBM',
modification_date=sysdate,
last_modified_by='agnihvai'
WHERE RATES_ID IN
(select A.RATES_ID from t_inb_rates a where 
a.cost_type_id=2 AND A.COST_UNIT='PerContainer'
--AND TRUNC(A.END_DATE)>'01-JAN-23'
AND A.ACTIVE_STATUS='Y'
AND A.SHIPTYPE_ID=7);