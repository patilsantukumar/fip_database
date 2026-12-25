delete from t_carrier_map where carrier_code='GOLA';

delete from t_carrier where carrier_code='GOLA';

delete from t_carrier_costtype_map where carrier_id in (79,80,81);

delete from t_te_rates_carrier_mapping where te_carrier_name='DB Schenker_Gola';

delete from t_tolerance where carrier_id=79;

delete from t_inb_rates_details WHERE rates_id in
(select rates_id from t_inb_rates
where carrier_id=79
and active_status='Y');

delete from t_inb_rates
where carrier_id=79
and active_status='Y';