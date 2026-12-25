set define off;
Insert into T_SHIPTYPE_COSTTYPE_MAPPING (MAP_ID,INB_OUTB_ID,SHIPTYPE_CODE,COST_TYPE_CODE,COST_TYPE_DESC,CALC_UNITS,CONT_BL_LEVEL,RATE_CATEGORY,ACTIVE_STATUS,SHIPMENT_LEG,IS_EXP_OR_NO_CAL_COSTTYPE,SHPT_DATE_VALID_FROM,SHPT_DATE_VALID_TO,APPROVAL) values (365,1,'LCL','S03C002','Origin Terminal Handling Charges','PerCBM','CTN','Origin Terminal Handling Charges - 1009','Y','O',null,to_date('01-OCT-22 12.00.00','DD-MON-RR HH.MI.SS'),to_date('31-DEC-30 12.00.00','DD-MON-RR HH.MI.SS'),'Auto');


update T_SHIPTYPE_COSTTYPE_MAPPING
set SHPT_DATE_VALID_TO='30-SEP-22 12.00.00'
where map_id=12;

create or replace PACKAGE pkg_keelvar_rates_upload
IS
	TYPE nt_master_data IS TABLE OF NUMBER INDEX BY VARCHAR2(100);
	gv_location_codes			nt_master_data;
	gv_country_codes			nt_master_data;
	gv_costtype_codes			nt_master_data;
	gv_costtype_id				nt_master_data;
	gv_region_codes				nt_master_data;
	gv_shiptype_codes			nt_master_data;
	gv_shipmode					nt_master_data;
	gv_currency					nt_master_data;
	gv_category					nt_master_data;
	gv_carrier					nt_master_data;
	gv_factory					nt_master_data;
    gv_srvclvl		    		nt_master_data;
    gv_location_cntry    		nt_master_data;
    gv_srvctype                 nt_master_data;
	gv_error_status				VARCHAR2(2):='N';
	gv_duplicate_cost_type_check nt_master_data;
	gv_count					NUMBER;

	gv_loading_status				NUMBER:=10000;
	gv_inprocess_status				NUMBER:=110;
	gv_rates_miss_matrix			NUMBER:=115;
	gv_mandatory_fields_failed		NUMBER:=120;
	gv_duplicate_records			NUMBER:=130;
	gv_same_combination_exists		NUMBER:=140;
	gv_rates_insert_problem			NUMBER:=145;
	gv_rates_cost_logic_miss		NUMBER:=145;
	gv_error_status					NUMBER:=150;
	gv_success						NUMBER:=200;

	gv_job_id				NUMBER:=40;--This value should populate from common utility
	gv_process_id			NUMBER;
	gv_interface_name		VARCHAR2(30):='PKG_KEELVAR_RATES_UPLOAD';

	gv_dd_countries			VARCHAR2(200);
    gv_shiptype_LCL         NUMBER:=7;

	PROCEDURE sp_rates_master_data_setup;

	PROCEDURE sp_keelvar_rates_cost_types_update
	(
		pi_json_message_id 			IN		VARCHAR2,
		pi_batch_id					IN		VARCHAR2
	);

	PROCEDURE sp_keelvar_rates_duplicate_check
	(
		pi_json_message_id 			IN		VARCHAR2,
		pi_batch_id					IN		VARCHAR2
	);

	PROCEDURE sp_keelvar_matrix_costtype_miss
	(
		pi_json_message_id 			IN		VARCHAR2,
		pi_batch_id					IN		VARCHAR2
	);

	PROCEDURE sp_keelvar_rates_mandatory_check
	(
		pi_json_message_id 			IN		VARCHAR2,
		pi_batch_id					IN		VARCHAR2
	);

	FUNCTION fn_rates_exists_or_not
	(
		pi_json_message_id				IN VARCHAR2,
		pi_message_id					IN VARCHAR2,
        pi_matrix_type					IN VARCHAR2,
		pi_batch_id						IN VARCHAR2,
		pi_ship_mode_id					IN NUMBER,
		po_error_message				OUT VARCHAR2,
		pi_publish_flag					IN 	VARCHAR2,
		pi_dd_grouping_id				IN  NUMBER,
        pi_start_date                   IN DATE,
        pi_end_date                     IN DATE
	) RETURN NUMBER;

	PROCEDURE sp_keelvar_rates_upload_controller	;

	PROCEDURE sp_keelvar_rates_upload_main;

	PROCEDURE sp_mail_sending
	(
		pi_batch_id					IN 			VARCHAR2
	);

	--RFC 133
    PROCEDURE pr_revalidate_invoice_batch
    (
        no_of_days                  IN          NUMBER  DEFAULT NULL
    );

	PROCEDURE sp_dd_rates_checking
	(
		pi_json_message_id 			IN		VARCHAR2,
		pi_batch_id					IN		VARCHAR2
	);

END pkg_keelvar_rates_upload;

--Package Body--

create or replace PACKAGE BODY     pkg_keelvar_rates_upload
IS

--Master data
PROCEDURE sp_rates_master_data_setup
IS
BEGIN

dbms_output.put_line('IN call sp_rates_master_data_setup');
	--Location codes

	FOR loc IN (SELECT location_code,location_id FROM t_location_code)
	LOOP
		BEGIN
			gv_location_codes(loc.location_code):=loc.location_id;
		EXCEPTION
			WHEN OTHERS THEN
				NULL;
		END;
	END LOOP;

	--Country
	FOR country IN (SELECT country_code,country_id,country_name FROM t_country)
	LOOP
		BEGIN
			gv_country_codes(country.country_code):=country.country_id;
		EXCEPTION
			WHEN OTHERS THEN
				NULL;
		END;
	END LOOP;

	--Cost type description
	FOR cost IN (SELECT cost_type_id,cost_type_desc FROM t_costtype)
	LOOP
		BEGIN
			gv_costtype_codes(cost.cost_type_desc):=cost.cost_type_id;
		EXCEPTION
			WHEN OTHERS THEN
				NULL;
		END;
	END LOOP;

	--Region
	FOR region IN (SELECT region_code,region_id FROM t_region)
	LOOP
		BEGIN
			gv_region_codes(region.region_code):=region.region_id;
		EXCEPTION
			WHEN OTHERS THEN
				NULL;
		END;
	END LOOP;

	--Shiptype code
	FOR shiptype IN (SELECT shiptype_id,shiptype_code FROM t_shiptype WHERE inb_outb_id=1 AND active_status='Y')
	LOOP
		BEGIN
			gv_shiptype_codes(shiptype.shiptype_code):=shiptype.shiptype_id;
		EXCEPTION
			WHEN OTHERS THEN
				NULL;
		END;
	END LOOP;
	--shipmodes
	FOR ship_modes IN (SELECT ship_mode_id,UPPER(TRIM(ship_mode)) ship_mode FROM t_shipmode WHERE active_status='Y')
	LOOP
		BEGIN
			gv_shipmode(ship_modes.ship_mode):=ship_modes.ship_mode_id;
		EXCEPTION
			WHEN OTHERS THEN
				NULL;
		END;
	END LOOP;


	--Currency
	FOR currency IN (SELECT currency,currency_id FROM t_currency)
	LOOP
		BEGIN
			gv_currency(currency.currency):=currency.currency_id;
		EXCEPTION
			WHEN OTHERS THEN
				NULL;
		END;
	END LOOP;

	--Category
	FOR category IN (SELECT category_name,category_id FROM t_inb_rate_category s)
	LOOP
		BEGIN
			gv_category(category.category_name):=category.category_id;
		EXCEPTION
			WHEN OTHERS THEN
				NULL;
		END;
	END LOOP;

	FOR carrier IN (SELECT carrier_code,carrier_id,mot_id,UPPER(carrier_name) carrier_name FROM t_carrier s WHERE s.inb_outb_id=1 AND active_status='Y')
	LOOP
		BEGIN
			gv_carrier(carrier.mot_id||'#'||carrier.carrier_name):=carrier.carrier_id;
		EXCEPTION
			WHEN OTHERS THEN
				NULL;
		END;
	END LOOP;

    --Service_level
    FOR srvc_lvl IN (SELECT service_level_id, description FROM T_INB_SERVICE_LEVEL WHERE active_status='Y')
	LOOP
		BEGIN
			gv_srvclvl(UPPER(srvc_lvl.description)):=srvc_lvl.service_level_id;
		EXCEPTION
			WHEN OTHERS THEN
				NULL;
		END;
	END LOOP;

    --Service_type
    /*FOR srvc_type IN (SELECT service_type_id, service_type FROM t_inb_service_type WHERE active_status='Y')
	LOOP
		BEGIN
			gv_srvctype(UPPER(srvc_type.service_type)):=srvc_type.service_type_id;
		EXCEPTION
			WHEN OTHERS THEN
				NULL;
		END;
	END LOOP;*/

    --Country from location
    FOR loc IN (SELECT location_code,country_id FROM t_location_code)
	LOOP
		BEGIN
			gv_location_cntry(loc.location_code):=loc.country_id;
		EXCEPTION
			WHEN OTHERS THEN
				NULL;
		END;
	END LOOP;

	--Cost type ids
	FOR cost_type_ids IN (SELECT DISTINCT cost.cost_type_id,map.edi_cost_code
						  FROM   t_costtype cost,t_costcode_mapping map
						  WHERE  cost.cost_type_code = map.fip_cost_type_code)
	LOOP
		BEGIN
			gv_costtype_id(cost_type_ids.edi_cost_code):=cost_type_ids.cost_type_id;
		EXCEPTION
			WHEN OTHERS THEN
				NULL;
		END;
	END LOOP;

	FOR factory IN (SELECT factory_code,factory_id FROM t_factory WHERE status='Y')
	LOOP
		BEGIN
			gv_factory(factory.factory_code):=factory.factory_id;
		EXCEPTION
			WHEN OTHERS THEN
				NULL;
		END;

	END LOOP;

EXCEPTION
	WHEN OTHERS THEN
		NULL;
END sp_rates_master_data_setup;

PROCEDURE sp_keelvar_rates_cost_types_update
(
	pi_json_message_id 			IN		VARCHAR2,
	pi_batch_id					IN		VARCHAR2
)
IS
	lv_query					VARCHAR2(2000);
BEGIN
	FOR matrix_types IN (SELECT DISTINCT matrix_type,ship_type FROM t_inb_keelvar_rate_stg WHERE  json_message_id = pi_json_message_id AND batch_id=pi_batch_id AND status = gv_inprocess_status)
	LOOP
		BEGIN
			FOR cost_type_matrix_types IN (SELECT  column_name,cost_type_id,conditions,matrix_type
			                               FROM t_keelvar_rates_config WHERE matrix_type=matrix_types.matrix_type
										   AND  config_type='COSTTYPE' AND conditions IS NOT NULL )
			LOOP
				BEGIN
                lv_query:='UPDATE t_inb_keelvar_rate_stg SET '||cost_type_matrix_types.column_name||'='||cost_type_matrix_types.cost_type_id||' WHERE json_message_id = :1 AND batch_id=:2 AND status =:3  AND  '||cost_type_matrix_types.conditions||' AND matrix_type=:4';
                EXECUTE IMMEDIATE 	lv_query USING pi_json_message_id,pi_batch_id,gv_inprocess_status,cost_type_matrix_types.matrix_type;
					COMMIT;
				EXCEPTION
					WHEN OTHERS THEN
							-- log record into t_fia_error_log table for the failure records
						pkg_common_util.pr_error_log
						(
							p_event_id        => NULL,
							p_error_type      => pkg_common_util.v_technical_error,
							p_error_process   => pkg_common_util.v_inb_err_process_inld,
							p_log_level       => pkg_common_util.v_error_5,
							p_log_message     => 'Json Message id:'||pi_json_message_id||' - Matrix Type:'||matrix_types.matrix_type||' Error:'||DBMS_UTILITY.FORMAT_ERROR_BACKTRACE||'-'||SUBSTR(SQLERRM,1,200),--v_err_msg,
							p_created_by      => gv_interface_name
						);
				END;
				COMMIT;
			END LOOP;
		EXCEPTION
			WHEN OTHERS THEN
				NULL;
		END;
		COMMIT;
	END LOOP;

EXCEPTION
	WHEN OTHERS THEN
		pkg_common_util.pr_error_log
		(
			p_event_id        => NULL,
			p_error_type      => pkg_common_util.v_technical_error,
			p_error_process   => pkg_common_util.v_inb_err_process_inld,
			p_log_level       => pkg_common_util.v_error_5,
			p_log_message     => 'Json Message id:'||pi_json_message_id||' Cost type update Error:'||DBMS_UTILITY.FORMAT_ERROR_BACKTRACE||'-'||SUBSTR(SQLERRM,1,200),--v_err_msg,
			p_created_by      => gv_interface_name
		);
END sp_keelvar_rates_cost_types_update;

--This Procedure is used to check, No cost types are find for given Matrix type
PROCEDURE sp_keelvar_matrix_costtype_miss
(
	pi_json_message_id 			IN		VARCHAR2,
	pi_batch_id					IN		VARCHAR2
)
IS
	lv_query					VARCHAR2(2000);
BEGIN
	FOR matrix_types IN (SELECT DISTINCT matrix_type FROM t_inb_keelvar_rate_stg WHERE  json_message_id = pi_json_message_id AND batch_id=pi_batch_id AND status = gv_inprocess_status)
	LOOP
		BEGIN
			FOR cost_type_matrix_types IN (SELECT  conditions,message,matrix_type
			                               FROM t_keelvar_rates_config WHERE matrix_type=matrix_types.matrix_type
										   AND  config_type='NON_EXISTS')
			LOOP
				BEGIN
					lv_query:='UPDATE t_inb_keelvar_rate_stg SET status=CASE WHEN is_all_cost_types_dup=''Y'' THEN '||gv_duplicate_records||' ELSE :1 END,error_message=CASE WHEN is_all_cost_types_dup=''Y'' THEN ''All cost types having duplicate combinations'' ELSE error_message||:2 END WHERE json_message_id = :3 AND batch_id=:4 AND status =:5  AND  '||cost_type_matrix_types.conditions||' AND matrix_type=:6';
					EXECUTE IMMEDIATE 	lv_query USING gv_rates_miss_matrix,'Matrix should have atleast one cost type combination',pi_json_message_id,pi_batch_id,gv_inprocess_status,cost_type_matrix_types.matrix_type;
					COMMIT;

				EXCEPTION
					WHEN OTHERS THEN
						pkg_common_util.pr_error_log
						(
							p_event_id        => NULL,
							p_error_type      => pkg_common_util.v_technical_error,
							p_error_process   => pkg_common_util.v_inb_err_process_inld,
							p_log_level       => pkg_common_util.v_error_5,
							p_log_message     => 'Json Message id:'||pi_json_message_id||' - Matrix Type:'||matrix_types.matrix_type||' Cost type Missing Error:'||DBMS_UTILITY.FORMAT_ERROR_BACKTRACE||'-'||SUBSTR(SQLERRM,1,200),--v_err_msg,
							p_created_by      => gv_interface_name
						);
				END;
				COMMIT;
			END LOOP;
		EXCEPTION
			WHEN OTHERS THEN
				NULL;
		END;
		COMMIT;
	END LOOP;

EXCEPTION
	WHEN OTHERS THEN
		pkg_common_util.pr_error_log
		(
			p_event_id        => NULL,
			p_error_type      => pkg_common_util.v_technical_error,
			p_error_process   => pkg_common_util.v_inb_err_process_inld,
			p_log_level       => pkg_common_util.v_error_5,
			p_log_message     => 'Json Message id:'||pi_json_message_id||' Cost type Missing Error:'||DBMS_UTILITY.FORMAT_ERROR_BACKTRACE||'-'||SUBSTR(SQLERRM,1,200),--v_err_msg,
			p_created_by      => gv_interface_name
		);
END sp_keelvar_matrix_costtype_miss;

PROCEDURE sp_keelvar_rates_duplicate_check
(
	pi_json_message_id 			IN		VARCHAR2,
	pi_batch_id					IN		VARCHAR2
)
IS
	lv_query					VARCHAR2(2000);
    lv_ship_type_id             NUMBER;

	CURSOR cur_dup_rec IS
	SELECT rowid rowids,message_id,error_message FROM t_inb_keelvar_rate_stg WHERE 1=2;

	TYPE nt_dup_rec IS TABLE OF cur_dup_rec%ROWTYPE;
	nt_dup_rec_val				nt_dup_rec;

BEGIN

	FOR matrix_types IN (SELECT DISTINCT matrix_type FROM t_inb_keelvar_rate_stg WHERE  json_message_id = pi_json_message_id AND batch_id=pi_batch_id AND status = gv_inprocess_status)
	LOOP
		BEGIN
			FOR cost_type_matrix_types IN (SELECT  SHIPTYPE_CODE,conditions,message,cost_type_id,column_name,matrix_type
			                               FROM t_keelvar_rates_config WHERE matrix_type=matrix_types.matrix_type
										   AND  config_type='DUPLICATE_CHECK' AND conditions IS NOT NULL)
			LOOP
				BEGIN
					-- lv_query:='UPDATE t_inb_keelvar_rate_stg SET status=:1,error_message=:2
					           -- WHERE json_message_id = :3 AND batch_id=:4 AND status =:5  AND  '||cost_type_matrix_types.column_name||'=:6 AND
							   -- ROWID NOT IN ( SELECT MAX(ROWID) FROM t_inb_keelvar_rate_stg WHERE json_message_id = :7 AND batch_id=:8 AND status =:9
							                  -- AND '||cost_type_matrix_types.column_name||'=:10
							   -- GROUP BY '||cost_type_matrix_types.conditions||' )';
					-- EXECUTE IMMEDIATE 	lv_query USING gv_duplicate_records,'Duplicate Combination exists for cost type('||cost_type_matrix_types.cost_type_id||')',pi_json_message_id,pi_batch_id,gv_inprocess_status,
					                                   -- cost_type_matrix_types.cost_type_id,pi_json_message_id,pi_batch_id,gv_inprocess_status,cost_type_matrix_types.cost_type_id  ;

					-- lv_query:='UPDATE t_inb_keelvar_rate_stg SET '||cost_type_matrix_types.column_name||'=NULL,error_message_dup=error_message_dup||''|''||:2,is_all_cost_types_dup=''Y''
					           -- WHERE json_message_id = :3 AND batch_id=:4 AND status =:5  AND  '||cost_type_matrix_types.column_name||'=:6 AND
							   -- ROWID IN ( SELECT ROWIDS FROM
									     -- ( SELECT stg.rowid rowids,message_id, ROW_NUMBER() OVER (PARTITION BY '||cost_type_matrix_types.conditions||' ORDER BY message_id) rr
										   -- FROM t_inb_keelvar_rate_stg stg WHERE json_message_id = :7 AND batch_id=:8 AND status =:9
							                  -- AND '||cost_type_matrix_types.column_name||'=:10)
										 -- WHERE rr<>1 )';
					-- EXECUTE IMMEDIATE 	lv_query USING 'Duplicate Combination exists for cost type('||cost_type_matrix_types.cost_type_id||')',pi_json_message_id,pi_batch_id,gv_inprocess_status,
					                                   -- cost_type_matrix_types.cost_type_id,pi_json_message_id,pi_batch_id,gv_inprocess_status,cost_type_matrix_types.cost_type_id  ;
					-- COMMIT;


					-- lv_query:='UPDATE t_inb_keelvar_rate_stg stg SET
					-- '||cost_type_matrix_types.column_name||'=NULL,
					-- is_all_cost_types_dup=''Y'' ,
					-- error_message_dup=
					-- (
				  -- SELECT error_message_dup||''|''||max_message_id||''-''||:2
				  -- FROM
				  -- (
					-- SELECT rowids,message_id,max_message_id
					-- FROM
					-- (
					  -- SELECT stg.rowid rowids,message_id,
					  -- ROW_NUMBER() OVER (PARTITION BY '||cost_type_matrix_types.conditions||'
					  -- ORDER BY message_id) rr,
					  -- MIN(message_id) KEEP (DENSE_RANK FIRST ORDER BY message_id) OVER (PARTITION BY '||cost_type_matrix_types.conditions||') AS max_message_id
					  -- FROM t_inb_keelvar_rate_stg stg WHERE json_message_id = :3 AND batch_id=:4
					  -- AND status =:4
					  -- AND '||cost_type_matrix_types.column_name||'=:5
					  -- AND matrix_type=:14
					-- ) WHERE rr<>1
				  -- ) rr
				  -- WHERE rr.rowids=stg.rowid
				-- )
				-- WHERE EXISTS
				-- (
				  -- SELECT max_message_id
				  -- FROM
				  -- (
					-- SELECT rowids,message_id,max_message_id
					-- FROM
					-- (
					  -- SELECT stg.rowid rowids,message_id,
					  -- ROW_NUMBER() OVER (PARTITION BY '||cost_type_matrix_types.conditions||'
					  -- ORDER BY message_id) rr,
					  -- MIN(message_id) KEEP (DENSE_RANK FIRST ORDER BY message_id) OVER (PARTITION BY '||cost_type_matrix_types.conditions||') AS max_message_id
					  -- FROM t_inb_keelvar_rate_stg stg WHERE json_message_id = :6 AND batch_id=:7
					  -- AND status =:8
					  -- AND '||cost_type_matrix_types.column_name||'=:9
					  -- AND matrix_type=:15
					-- ) WHERE rr<>1
				  -- ) rr
				  -- WHERE rr.rowids=stg.rowid
				-- )  AND json_message_id = :10 AND batch_id=:11
					  -- AND status =:12
					  -- AND '||cost_type_matrix_types.column_name||'=:13
					  -- AND matrix_type=:16';

				-- EXECUTE IMMEDIATE 	lv_query USING 'Duplicate Combination exists for cost type('||cost_type_matrix_types.cost_type_id||')',pi_json_message_id,pi_batch_id,gv_inprocess_status,
							   -- cost_type_matrix_types.cost_type_id,cost_type_matrix_types.matrix_type,pi_json_message_id,pi_batch_id,gv_inprocess_status,cost_type_matrix_types.cost_type_id,cost_type_matrix_types.matrix_type,
						       -- pi_json_message_id,pi_batch_id,gv_inprocess_status,cost_type_matrix_types.cost_type_id,cost_type_matrix_types.matrix_type;


				-- COMMIT;

                lv_ship_type_id:=gv_shiptype_codes(UPPER(TRIM(cost_type_matrix_types.SHIPTYPE_CODE)));
                --Publish_flag check added as part of PRB0054761
                EXECUTE IMMEDIATE 'SELECT rowids,max_message_id,''|''||max_message_id||''-Duplicate Combination exists for cost type('||cost_type_matrix_types.cost_type_id||')''
				  FROM
				  (
					SELECT rowids,message_id,max_message_id
					FROM
					(
					  SELECT stg.rowid rowids,message_id,
					  ROW_NUMBER() OVER (PARTITION BY '||cost_type_matrix_types.conditions||'
					  ORDER BY message_id) rr,
					  MIN(message_id) KEEP (DENSE_RANK FIRST ORDER BY message_id) OVER (PARTITION BY '||cost_type_matrix_types.conditions||') AS max_message_id
					  FROM t_inb_keelvar_rate_stg stg WHERE json_message_id = :3 AND batch_id=:4
					  AND status =:4
					  AND '||cost_type_matrix_types.column_name||'=:5
					  AND matrix_type=:14 AND stg.shiptype_id = :15
                      AND (publish_flag is NULL OR publish_flag=''Y'')
					) WHERE rr<>1 ) ' BULK COLLECT INTO nt_dup_rec_val USING  pi_json_message_id,pi_batch_id,gv_inprocess_status,cost_type_matrix_types.cost_type_id,cost_type_matrix_types.matrix_type,lv_ship_type_id;

					IF nt_dup_rec_val IS NOT NULL THEN
						FORALL i IN nt_dup_rec_val.FIRST..nt_dup_rec_val.COUNT SAVE EXCEPTIONS
						EXECUTE IMMEDIATE 'UPDATE t_inb_keelvar_rate_stg SET is_all_cost_types_dup=''Y'','||cost_type_matrix_types.column_name||'=NULL,
						error_message_dup=error_message_dup||:1 WHERE rowid=:2'
						USING nt_dup_rec_val(i).error_message,nt_dup_rec_val(i).rowids;
						--'|'||nt_dup_rec_val(i).message_id||'-Duplicate Combination exists for cost type('||cost_type_matrix_types.cost_type_id||')',nt_dup_rec_val(i).rowids;
						COMMIT;

					END IF;

				EXCEPTION
					WHEN OTHERS THEN
						pkg_common_util.pr_error_log
						(
							p_event_id        => NULL,
							p_error_type      => pkg_common_util.v_technical_error,
							p_error_process   => pkg_common_util.v_inb_err_process_inld,
							p_log_level       => pkg_common_util.v_error_5,
							p_log_message     => 'Json Message id:'||pi_json_message_id||'- Matrix type:'||matrix_types.matrix_type||' Cost type Duplicate Error:'||DBMS_UTILITY.FORMAT_ERROR_BACKTRACE||'-'||SUBSTR(SQLERRM,1,200),--v_err_msg,
							p_created_by      => gv_interface_name
						);
				END;
				COMMIT;
			END LOOP;
		EXCEPTION
			WHEN OTHERS THEN
				NULL;
		END;
		COMMIT;
	END LOOP;

EXCEPTION
	WHEN OTHERS THEN
		pkg_common_util.pr_error_log
		(
			p_event_id        => NULL,
			p_error_type      => pkg_common_util.v_technical_error,
			p_error_process   => pkg_common_util.v_inb_err_process_inld,
			p_log_level       => pkg_common_util.v_error_5,
			p_log_message     => 'Json Message id:'||pi_json_message_id||' Cost type Duplicate Error:'||DBMS_UTILITY.FORMAT_ERROR_BACKTRACE||'-'||SUBSTR(SQLERRM,1,200),--v_err_msg,
			p_created_by      => gv_interface_name
		);
END	sp_keelvar_rates_duplicate_check;


PROCEDURE sp_keelvar_rates_mandatory_check
(
	pi_json_message_id 			IN		VARCHAR2,
	pi_batch_id					IN		VARCHAR2
)
IS
	lv_query					VARCHAR2(2000);

BEGIN

	FOR matrix_types IN (SELECT DISTINCT matrix_type FROM t_inb_keelvar_rate_stg WHERE  json_message_id = pi_json_message_id AND batch_id=pi_batch_id AND status = gv_inprocess_status)
	LOOP
		BEGIN
			FOR cost_type_matrix_types IN (SELECT  conditions,message,cost_type_id,column_name,matrix_type
			                               FROM t_keelvar_rates_config WHERE matrix_type=matrix_types.matrix_type
										   AND  config_type='MANDATORY' AND conditions IS NOT NULL )
			LOOP
				BEGIN

                  lv_query:='UPDATE t_inb_keelvar_rate_stg SET status=:1,error_message='||cost_type_matrix_types.message ||'
					           WHERE json_message_id = :3 AND batch_id=:4 AND status =:5  AND  '||cost_type_matrix_types.column_name||'=:6
                               AND '||cost_type_matrix_types.conditions||' AND matrix_type=:7';

                    EXECUTE IMMEDIATE 	lv_query  USING gv_mandatory_fields_failed,pi_json_message_id,pi_batch_id,gv_inprocess_status,
					                                   cost_type_matrix_types.cost_type_id,cost_type_matrix_types.matrix_type;

					COMMIT;
				EXCEPTION
					WHEN OTHERS THEN
						pkg_common_util.pr_error_log
						(
							p_event_id        => NULL,
							p_error_type      => pkg_common_util.v_technical_error,
							p_error_process   => pkg_common_util.v_inb_err_process_inld,
							p_log_level       => pkg_common_util.v_error_5,
							p_log_message     => 'Json Message id:'||pi_json_message_id||'- Matrix type:'||matrix_types.matrix_type||' Cost type'||cost_type_matrix_types.cost_type_id||' Mandatory Error:'||DBMS_UTILITY.FORMAT_ERROR_BACKTRACE||'-'||SUBSTR(SQLERRM,1,200),--v_err_msg,
							p_created_by      => gv_interface_name
						);
				END;
				COMMIT;
			END LOOP;
		EXCEPTION
			WHEN OTHERS THEN
				NULL;
		END;
		COMMIT;
	END LOOP;

EXCEPTION
	WHEN OTHERS THEN
		pkg_common_util.pr_error_log
		(
			p_event_id        => NULL,
			p_error_type      => pkg_common_util.v_technical_error,
			p_error_process   => pkg_common_util.v_inb_err_process_inld,
			p_log_level       => pkg_common_util.v_error_5,
			p_log_message     => 'Json Message id:'||pi_json_message_id||' Cost type Mandatory Error:'||DBMS_UTILITY.FORMAT_ERROR_BACKTRACE||'-'||SUBSTR(SQLERRM,1,200),--v_err_msg,
			p_created_by      => gv_interface_name
		);
END	sp_keelvar_rates_mandatory_check;


PROCEDURE sp_te_rates_nonzero_check
(
	pi_json_message_id 			IN		VARCHAR2,
	pi_batch_id					IN		VARCHAR2
)
IS
 CURSOR cur_0_unitrate_rec IS
	SELECT rowid rowids,message_id,lot_uuid,error_message  FROM t_inb_keelvar_rate_stg WHERE 1=2;

	TYPE nt_0_unitrate_rec IS TABLE OF cur_0_unitrate_rec%ROWTYPE;
	nt_0_unitrate_rec_val				nt_0_unitrate_rec;

	lv_query					VARCHAR2(2000);

BEGIN
	FOR matrix_types IN (SELECT DISTINCT matrix_type FROM t_inb_keelvar_rate_stg WHERE  json_message_id = pi_json_message_id AND batch_id=pi_batch_id AND status = gv_inprocess_status)
	LOOP
		BEGIN
			FOR cost_type_matrix_types IN (SELECT  conditions,message,cost_type_id,column_name,matrix_type
			                               FROM t_keelvar_rates_config WHERE matrix_type=matrix_types.matrix_type
										   AND  config_type='0_UNIT_RATE' AND conditions IS NOT NULL )
			LOOP
				BEGIN

                  ----AND  '||cost_type_matrix_types.column_name||'=:6

                 /* lv_query:='UPDATE t_inb_keelvar_rate_stg SET error_message= error_message|| '''||cost_type_matrix_types.message ||' for cost type' ||cost_type_matrix_types.cost_type_id||'''
					           WHERE json_message_id = :3 AND batch_id=:4 AND status =:5
                               AND '||cost_type_matrix_types.conditions||'
                               AND matrix_type=:7';

                               dbms_output.put_line('Checking for cost type :'||cost_type_matrix_types.cost_type_id);
                               dbms_output.put_line('Query :'||lv_query);
					EXECUTE IMMEDIATE 	lv_query  USING pi_json_message_id,pi_batch_id,gv_inprocess_status,
					                                  -- cost_type_matrix_types.cost_type_id,
                                                      cost_type_matrix_types.matrix_type;

					COMMIT;*/

        EXECUTE IMMEDIATE  'SELECT stg.rowid rowids,message_id,lot_uuid,'''||cost_type_matrix_types.message||'''
					  FROM t_inb_keelvar_rate_stg stg WHERE json_message_id = :1 AND batch_id=:2
					  AND status =:3
					  AND '||cost_type_matrix_types.conditions||'
					  AND matrix_type=:4 '
					 BULK COLLECT INTO nt_0_unitrate_rec_val USING  pi_json_message_id,pi_batch_id,gv_inprocess_status,cost_type_matrix_types.matrix_type;

					IF nt_0_unitrate_rec_val IS NOT NULL THEN
						FORALL i IN nt_0_unitrate_rec_val.FIRST..nt_0_unitrate_rec_val.COUNT SAVE EXCEPTIONS
						EXECUTE IMMEDIATE 'UPDATE t_inb_keelvar_rate_stg SET error_message=error_message||:1
                        WHERE rowid=:2'
						USING nt_0_unitrate_rec_val(i).error_message
                        ,nt_0_unitrate_rec_val(i).rowids;
                        --nt_0_unitrate_rec_val(i).error_message,--||' for cost type ' ||cost_type_matrix_types.cost_type_id,
                        --nt_0_unitrate_rec_val(i).rowids;
						--'|'||nt_o_unitrate_rec_val(i).message_id||'-Duplicate Combination exists for cost type('||cost_type_matrix_types.cost_type_id||')',nt_o_unitrate_rec_val(i).rowids;
						COMMIT;

					END IF;

				EXCEPTION
					WHEN OTHERS THEN
						pkg_common_util.pr_error_log
						(
							p_event_id        => NULL,
							p_error_type      => pkg_common_util.v_technical_error,
							p_error_process   => pkg_common_util.v_inb_err_process_inld,
							p_log_level       => pkg_common_util.v_error_5,
							p_log_message     => 'Json Message id:'||pi_json_message_id||'- Matrix type:'||matrix_types.matrix_type||' Cost type'||cost_type_matrix_types.cost_type_id||' 0 unit rate Error:'||DBMS_UTILITY.FORMAT_ERROR_BACKTRACE||'-'||SUBSTR(SQLERRM,1,200),--v_err_msg,
							p_created_by      => gv_interface_name
						);
				END;
				COMMIT;
			END LOOP;
		EXCEPTION
			WHEN OTHERS THEN
				NULL;
		END;
		COMMIT;
	END LOOP;

EXCEPTION
	WHEN OTHERS THEN
		pkg_common_util.pr_error_log
		(
			p_event_id        => NULL,
			p_error_type      => pkg_common_util.v_technical_error,
			p_error_process   => pkg_common_util.v_inb_err_process_inld,
			p_log_level       => pkg_common_util.v_error_5,
			p_log_message     => 'Json Message id:'||pi_json_message_id||' Cost type 0 unit rate Error:'||DBMS_UTILITY.FORMAT_ERROR_BACKTRACE||'-'||SUBSTR(SQLERRM,1,200),--v_err_msg,
			p_created_by      => gv_interface_name
		);
END	sp_te_rates_nonzero_check;


PROCEDURE sp_keelvar_rates_upload_main
IS
	lv_batch_id				VARCHAR2(30);
	lv_ship_mode_id			NUMBER;
	lv_shiptype_id			NUMBER;
	lv_carrier_id			NUMBER;
	lv_origin_cntry_id		NUMBER;
	lv_dest_cntry_id		NUMBER;
	lv_final_dest_cntry_id	NUMBER;
	lv_origin_port_id		NUMBER;
	lv_dest_port_id			NUMBER;
	lv_final_dest_port_id	NUMBER;
	lv_currency_id			NUMBER;
	lv_dest_currency_id		NUMBER;
	lv_origin_currency_id	NUMBER;
	lv_error_message		VARCHAR2(2000);
	lv_matrix_types			VARCHAR2(200);
	lv_status				NUMBER;
	lv_factory_id			NUMBER;
	lv_mcc_hub_id			NUMBER;
	lv_air_matrix			VARCHAR2(500):='|AF_Origin|AF_Origin_ADHOC|AF_OC|AF_OC_ADHOC|AF_P2P|AF_P2P_ADHOC|AF_COMBINED_V2|AF_COMBINED_V2_ADHOC|';
	lv_batch_event_id  		NUMBER:= sq_event_id.NEXTVAL;
	lv_batch_proc_name		VARCHAR2(30):='sp_keelvar_rates_upload_main';
	lv_looping_cnt			NUMBER:=0;
	lv_procesing_message	VARCHAR2(200);
	TYPE nt_assoc_seq_steps	IS TABLE OF NUMBER INDEX BY VARCHAR2(30);
	nt_assoc_seq_steps_val				nt_assoc_seq_steps;
	lv_count				NUMBER;
	lv_carrier_name			VARCHAR2(100);
	lv_cost_logic_miss		NUMBER;
	lv_factory_location_id	NUMBER;
    lv_hub_1_city_id        NUMBER;
    lv_service_level_id     NUMBER; --GLC250
    lv_dest_railramp_cntry_id NUMBER; --GLC250
    lv_dest_railramp_port_id NUMBER; --GLC250
    lv_service_type_id      NUMBER; --GLC250
    lv_2020_matrices         VARCHAR2(400) := 'OF_FCL_2020,OF_FCL_ORIGIN_2020,RAIL_2020,OF_LCL_MCC_2020,OF_LCL_EXP_2020,OF_FCL_EXP_2020,OF_FCL_2020_ADHOC,OF_FCL_EXP_2020_ADHOC,OF_FCL_ORIGIN_2020_ADHOC,OF_LCL_EXP_2020_ADHOC,OF_LCL_MCC_2020_ADHOC,RAIL_2020_ADHOC,OF_FCL_EXP_2022,OF_FCL_EXP_2022_ADHOC,OF_LCL_MCC_EXP_2022,OF_LCL_MCC_EXP_2022_ADHOC'; --GLC250 /* Added new matrix for FIPINB 972 changes*/
BEGIN

	nt_assoc_seq_steps_val('IDS_POPULATION')	:=sq_event_id.NEXTVAL;
	nt_assoc_seq_steps_val('VALIDATION_STEPS')	:=sq_event_id.NEXTVAL;
	nt_assoc_seq_steps_val('RATES')				:=sq_event_id.NEXTVAL;

	pkg_common_util.pr_event_log
	(
		p_event_id          => lv_batch_event_id,
		p_process_id        => gv_process_id,
		p_proc_name         => lv_batch_proc_name,
		p_no_of_rec_proce   => gv_count,
		p_status            => pkg_common_util.v_status_start,
		p_process_name      => 'sp_keelvar_rates_upload_main'
	);
	dbms_output.put_line('sp_keelvar_rates_upload_main');

	BEGIN
		SELECT key_value INTO gv_dd_countries
		FROM t_fia_config s
		WHERE  s.key_id=112;
	EXCEPTION
		WHEN OTHERS THEN
			NULL;
	END;

	pkg_common_util.pr_event_log
	(
		p_event_id          => nt_assoc_seq_steps_val('IDS_POPULATION'),
		p_process_id        => gv_process_id,
		p_proc_name         => lv_batch_proc_name,
		p_no_of_rec_proce   => gv_count,
		p_status            => pkg_common_util.v_status_start,
		p_error_message		=> 'IDS Population:',
		p_process_name      => 'IDS_POPULATION'
	);

for rec in (select event_name,bidder_name,status,message_id from t_inb_keelvar_rate_stg WHERE  status = gv_loading_status)
LOOP
		BEGIN
        update t_inb_keelvar_rate_stg set carrier=rec.bidder_name where message_id=rec.message_id and carrier is null;
        commit;
        update t_inb_keelvar_rate_stg st set (matrix_type,SHIP_MODE,SHIP_TYPE,last_modified_by)=
                 (select distinct matrix_type,SHIP_MODE,SHIP_TYPE,'Keelvar' from t_keelvar_event_matrix t where st.event_name =t.event_name )
        where message_id=rec.message_id and status=gv_loading_status;
        commit;
        update t_inb_keelvar_rate_stg set status=gv_mandatory_fields_failed ,last_modified_by='Keelvar',error_message='Provide event name in Config table'
        where matrix_type is null and  message_id=rec.message_id and status=gv_loading_status;
        commit;
        END;
END LOOP;

	lv_batch_id:=TO_CHAR(SYSTIMESTAMP,'YYYYMMDDHH24MISSFF6');
	--UPDATE THEN
	UPDATE t_inb_keelvar_rate_stg
	SET 	status = gv_inprocess_status ,
			batch_id = lv_batch_id,
			error_message =null,
			ship_mode_id= NULL,
			shiptype_id= NULL,
			origin_port_id= NULL,
			origin_cntry_id= NULL,
			hub_id= NULL,
			final_dest_port_id= NULL,
			final_dest_cntry_id= NULL,
			factory_id= NULL,
			dest_port_id= NULL,
			dest_currency_id= NULL,
			dest_cntry_id= NULL,
			currency_id= NULL,
			cost_type_id_truck_20= NULL,
			cost_type_id_rail_20= NULL,
			cost_type_id_9= NULL,
			--cost_type_id_6= NULL,
			cost_type_id_54= NULL,
			cost_type_id_53= NULL,
			cost_type_id_5= NULL,
			cost_type_id_49= NULL,
			cost_type_id_48= NULL,
			cost_type_id_41= NULL,
			cost_type_id_40= NULL,
			cost_type_id_4= NULL,
			cost_type_id_37= NULL,
			cost_type_id_31= NULL,
			cost_type_id_30= NULL,
			cost_type_id_3= NULL,
			cost_type_id_29= NULL,
			cost_type_id_28= NULL,
			cost_type_id_27= NULL,
			cost_type_id_250= NULL,
			cost_type_id_253= NULL,
			cost_type_id_252= NULL,
			cost_type_id_251= NULL,
			cost_type_id_249= NULL,
			cost_type_id_245= NULL,
			cost_type_id_243= NULL,
			cost_type_id_242= NULL,
			cost_type_id_20= NULL,
			cost_type_id_2= NULL,
			cost_type_id_182= NULL,
			cost_type_id_181= NULL,
			cost_type_id_180= NULL,
			cost_type_id_18= NULL,
			cost_type_id_179= NULL,
			cost_type_id_178= NULL,
			cost_type_id_177= NULL,
			cost_type_id_176= NULL,
			cost_type_id_175= NULL,
			cost_type_id_174= NULL,
			cost_type_id_173= NULL,
			cost_type_id_172= NULL,
			cost_type_id_171= NULL,
			cost_type_id_170= NULL,
			cost_type_id_168= NULL,
			cost_type_id_166= NULL,
			cost_type_id_16= NULL,
			cost_type_id_156= NULL,
			cost_type_id_15= NULL,
			cost_type_id_145= NULL,
			cost_type_id_144= NULL,
			cost_type_id_143= NULL,
			cost_type_id_142= NULL,
			cost_type_id_141= NULL,
			cost_type_id_140= NULL,
			cost_type_id_14= NULL,
			cost_type_id_139= NULL,
			cost_type_id_134= NULL,
			cost_type_id_13= NULL,
			cost_type_id_122= NULL,
			cost_type_id_12= NULL,
			cost_type_id_11= NULL,
			cost_type_id_103= NULL,
			cost_type_id_1= NULL,
			carrier_id= NULL,
			currency = CASE WHEN matrix_type IN ('AF_Origin','AF_Origin_ADHOC','OF_FCL_Origin','OF_FCL_Origin_ADHOC','OF_LCL_Origin2','OF_LCL_Origin2_ADHOC','OF_FCL_LCL_Origin3','OF_FCL_LCL_Origin3_AHDOC') THEN origin_currency ELSE currency END,
			error_message_dup= NULL,
			cost_type_id_264=NULL,
			cost_type_id_265=NULL,
			cost_type_id_266=NULL,
			--Sea air data will populate under air columns only due this we are manually moving the data
			--PRB0053404
			saf_mincost_6015	= CASE WHEN SHIP_MODE ='SEAAIR' THEN af_mincost_4015 ELSE NULL END,
			saf_cost_6015       = CASE WHEN SHIP_MODE ='SEAAIR' THEN af_cost_4015 ELSE NULL END ,
			saf_cost_6016		= CASE WHEN SHIP_MODE ='SEAAIR' THEN af_cost_4016 ELSE NULL END ,
			saf_cost_6017		= CASE WHEN SHIP_MODE ='SEAAIR' THEN af_cost_4017 ELSE NULL END ,
			saf_all_in			= CASE WHEN SHIP_MODE ='SEAAIR' THEN af_all_in ELSE NULL END ,
			origin_currency_id	=NULL,
			factory_location_id =NULL,
			cost_type_id_258	=NULL,
			cost_type_id_260	=NULL,
			cost_type_id_23		=CASE WHEN matrix_type in ('OF_FCL_DnD','OF_FCL_DnD_ADHOC') THEN 23 END,
            COST_TYPE_ID_209    =NULL,
            COST_TYPE_ID_210    =NULL,
            COST_TYPE_ID_211    =NULL,
            COST_TYPE_ID_212    =NULL,
            COST_TYPE_ID_213    =NULL,
            COST_TYPE_ID_214    =NULL,
            COST_TYPE_ID_215    =NULL,
            COST_TYPE_ID_217    =NULL,
            COST_TYPE_ID_218    =NULL,
            COST_TYPE_ID_219    =NULL,
            COST_TYPE_ID_220    =NULL,
            COST_TYPE_ID_221    =NULL,
            COST_TYPE_ID_222    =NULL,
            COST_TYPE_ID_254    = NULL,
            final_dest_cntry    = final_dest_cntry
           -- OF_COST_1119        = NULL --Temporarily added as part of RFC 173. Should be removed once configuration is done in TIBCO
           -- As the issue #INC6456744 commenting below and added final_dest_cntry as final_dest_cntry only
           -- final_dest_cntry = CASE WHEN matrix_type in ('OF_LCL_EXP_2020','OF_LCL_EXP_2020_ADHOC','OF_FCL_EXP_2020','OF_FCL_EXP_2020_ADHOC')
                      --       THEN origin_cntry ELSE final_dest_cntry END

	WHERE  status = gv_loading_status;
	COMMIT;

	--master data setup
	sp_rates_master_data_setup;

dbms_output.put_line('After call sp_rates_master_data_setup');
	--List of All Matrix types
	BEGIN
		SELECT ','||UPPER(conditions)||',' INTO lv_matrix_types
		FROM t_keelvar_rates_config WHERE config_type='MATRIX_TYPES';
	EXCEPTION
		WHEN OTHERS THEN
			NULL;
	END;

	--Mandatory Fields Checking
	FOR mandatory_fields IN (SELECT te.rowid rowids,matrix_type,ship_mode,ship_type,carrier,origin_cntry,
    origin_port_adi,dest_cntry,dest_port_adi,final_dest_cntry,final_dest_port_adi,currency,dest_currency,start_date,end_date,message_id,json_message_id,factory_code
									,mcc_hub,lot_uuid,NVL(publish_flag,'Y') publish_flag,
									origin_currency,factory_location_code,hub_1_city_code,service_level,dest_railramp_cntry,dest_railramp_port_adi,dest_railramp_port_car, service_type, shipping_mode,
                                    origin_port_car,final_dest_port_car,dest_port_car
							 FROM t_inb_keelvar_rate_stg te WHERE  status = gv_inprocess_status AND batch_id = lv_batch_id)
	LOOP
		BEGIN
			lv_ship_mode_id			:=NULL;
			lv_shiptype_id			:=NULL;
			lv_carrier_id			:=NULL;
			lv_origin_cntry_id		:=NULL;
			lv_dest_cntry_id		:=NULL;
			lv_final_dest_cntry_id	:=NULL;
			lv_origin_port_id		:=NULL;
			lv_dest_port_id			:=NULL;
			lv_final_dest_port_id	:=NULL;
			lv_currency_id			:=NULL;
			lv_dest_currency_id		:=NULL;
			lv_error_message		:=NULL;
			lv_factory_id			:=NULL;
			lv_looping_cnt:=lv_looping_cnt+1;
			lv_carrier_name			:=NULL;
			lv_mcc_hub_id			:=NULL;
			lv_origin_currency_id	:=NULL;
			lv_factory_location_id	:=NULL;
            lv_hub_1_city_id        :=NULL;
            lv_service_level_id     :=NULL;
            lv_dest_railramp_cntry_id :=NULL;
            lv_dest_railramp_port_id :=NULL;
            lv_service_type_id      :=NULL;

			IF MOD(lv_looping_cnt,100)=0 THEN
				lv_procesing_message:='IDS Population-->Processed Records:'||lv_looping_cnt||' Out of '||gv_count;
				pkg_common_util.pr_event_log
				(
					p_event_id          => nt_assoc_seq_steps_val('IDS_POPULATION'),
					p_process_id        => gv_process_id,
					p_proc_name         => lv_batch_proc_name,
					p_no_of_rec_proce   => gv_count,
					p_status            => 'Inprocess',
					p_error_message		=> lv_procesing_message,
					p_process_name      => 'IDS_POPULATION'
				);
			END IF;

			IF mandatory_fields.lot_uuid IS NULL THEN
				lv_error_message:='Bid Id should not empty|';
			END IF;

			IF NVL(mandatory_fields.publish_flag,'-') NOT IN ('Y','N') THEN
				lv_error_message:=lv_error_message||'| Provide Valid Publish Flag (Y/N)';
			END IF;

			IF INSTR(lv_matrix_types,UPPER(TRIM(','||mandatory_fields.matrix_type||',')))=0 THEN
				lv_error_message:=lv_error_message||'|Provide Valid Matrix types';
			END IF;

            --GLC250
            IF (INSTR(lv_2020_matrices,mandatory_fields.matrix_type)= 0 AND INSTR(UPPER(mandatory_fields.matrix_type),'ORIGIN')=0)
            AND mandatory_fields.ship_mode='Ocean' and mandatory_fields.ship_type in ('FCL','LCL','MCC') AND mandatory_fields.end_date>=pkg_common_util.v_start_date_new_ocean_tender THEN
                 lv_error_message:=lv_error_message||'| End date for matrix '||mandatory_fields.matrix_type||' should not be greater than 30-JUN-2020';
			END IF;

             IF INSTR(lv_2020_matrices,mandatory_fields.matrix_type)> 0 AND mandatory_fields.ship_mode='Ocean' and mandatory_fields.ship_type in ('FCL','LCL','MCC') AND mandatory_fields.start_date<pkg_common_util.v_start_date_new_ocean_tender THEN
                 lv_error_message:=lv_error_message||'| Start date for matrix '||mandatory_fields.matrix_type||' should not be less than 01-JUL-2020';
			END IF;

			--Shipmode
			--change here
			BEGIN
				/*
				IF INSTR(lv_air_matrix,'|'||mandatory_fields.matrix_type||'|')>0 THEN
					lv_ship_mode_id:=3;--Air
				ELSE
					lv_ship_mode_id:=gv_shipmode(UPPER(mandatory_fields.ship_mode));
				END IF;
				*/
				lv_ship_mode_id:=gv_shipmode(UPPER(mandatory_fields.ship_mode));
			EXCEPTION
				WHEN OTHERS THEN
					lv_error_message:=lv_error_message||'|Provide Valid Ship mode';
			END;

			--Ship type
			--If ship mode is SeaAir then also marked shiptype as NAN
			BEGIN
				IF INSTR(lv_air_matrix,'|'||mandatory_fields.matrix_type||'|')>0 OR lv_ship_mode_id=6 THEN
					lv_shiptype_id:=11;
				ELSIF mandatory_fields.matrix_type in ('OF_FCL_LCL_Origin3','OF_FCL_LCL_Origin3_ADHOC') AND lv_ship_mode_id=2 THEN
					lv_shiptype_id:=NULL;
                ELSIF mandatory_fields.matrix_type in ('OF_LCL_MCC_EXP_2022','OF_LCL_MCC_EXP_2022_ADHOC') AND mandatory_fields.shipping_mode ='LCL' THEN
                    lv_shiptype_id:=7;
                ELSIF mandatory_fields.matrix_type in ('OF_LCL_MCC_EXP_2022','OF_LCL_MCC_EXP_2022_ADHOC') AND mandatory_fields.shipping_mode ='LCL MCC' THEN
                    lv_shiptype_id:=8;
				ELSE
					lv_shiptype_id:=gv_shiptype_codes(UPPER(TRIM(mandatory_fields.ship_type)));
				END IF;
			EXCEPTION
				WHEN OTHERS THEN
					lv_error_message:=lv_error_message||'|Provide Valid Shiptype';
			END;

			--Carrier Mapping
			BEGIN
				EXECUTE IMMEDIATE 'SELECT UPPER(fip_carrier_name) FROM t_te_rates_carrier_mapping WHERE TRIM(UPPER(te_carrier_name))=:1' INTO lv_carrier_name USING TRIM(UPPER(mandatory_fields.carrier));
			EXCEPTION
				WHEN OTHERS THEN
					lv_carrier_name:=TRIM(UPPER(mandatory_fields.carrier));
			END;

			--Carrier check
			BEGIN
				lv_carrier_id:=gv_carrier(lv_ship_mode_id||'#'||lv_carrier_name);
			EXCEPTION
				WHEN OTHERS THEN
                    IF lv_ship_mode_id IS NOT NULL THEN
                        lv_error_message:=lv_error_message||'|Provide Valid Carrier';
                    END IF;
			END;

			IF mandatory_fields.start_date IS NULL OR mandatory_fields.end_date IS NULL THEN
				lv_error_message:=lv_error_message||'|Start date or End date should not empty';
			END IF;

			IF mandatory_fields.start_date > mandatory_fields.end_date THEN
				lv_error_message:=lv_error_message||'|Start date should not greater than End date';
			END IF;

			--Currency check
			BEGIN
				lv_currency_id:=gv_currency(UPPER(TRIM(mandatory_fields.currency)));
			EXCEPTION
				WHEN OTHERS THEN
					NULL;
			END;

			--Dest currency check
			BEGIN
				lv_dest_currency_id:=gv_currency(UPPER(TRIM(mandatory_fields.dest_currency)));
			EXCEPTION
				WHEN OTHERS THEN
					NULL;
			END;

			--Origin currency check
			BEGIN
				lv_origin_currency_id:=gv_currency(UPPER(TRIM(mandatory_fields.origin_currency)));
			EXCEPTION
				WHEN OTHERS THEN
					NULL;
			END;

			--Origin Country
			BEGIN
				lv_origin_cntry_id:=gv_country_codes(UPPER(TRIM(mandatory_fields.origin_cntry)));
			EXCEPTION
				WHEN OTHERS THEN
					NULL;
			END;

			--Destination country
			BEGIN
				lv_dest_cntry_id:=gv_country_codes(UPPER(TRIM(mandatory_fields.dest_cntry)));
			EXCEPTION
				WHEN OTHERS THEN
					NULL;
			END;

			--Final dest cntry
			BEGIN
				lv_final_dest_cntry_id:=gv_country_codes(UPPER(TRIM(mandatory_fields.final_dest_cntry)));
			EXCEPTION
				WHEN OTHERS THEN
					NULL;
			END;

	/*		--Origin Port Adi
			BEGIN
				lv_origin_port_id:=gv_location_codes(UPPER(TRIM(mandatory_fields.origin_port_adi)));
			EXCEPTION
				WHEN OTHERS THEN
					NULL;
			END;

			--Dest Port Adi
			BEGIN
				lv_dest_port_id:=gv_location_codes(UPPER(TRIM(mandatory_fields.dest_port_adi)));
			EXCEPTION
				WHEN OTHERS THEN
					NULL;
			END;

			--Final Dest Port Adi
			BEGIN
				lv_final_dest_port_id:=gv_location_codes(UPPER(TRIM(mandatory_fields.final_dest_port_adi)));
			EXCEPTION
				WHEN OTHERS THEN
					NULL;
			END;*/
            --Origin Port Car
			BEGIN
				lv_origin_port_id:=gv_location_codes(UPPER(TRIM(mandatory_fields.origin_port_car)));
			EXCEPTION
				WHEN OTHERS THEN
					NULL;
			END;

			--Dest Port Car
			BEGIN
				lv_dest_port_id:=gv_location_codes(UPPER(TRIM(mandatory_fields.dest_port_car)));
			EXCEPTION
				WHEN OTHERS THEN
					NULL;
			END;

			--Final Dest Port Car
			BEGIN
				lv_final_dest_port_id:=gv_location_codes(UPPER(TRIM(mandatory_fields.final_dest_port_car)));
			EXCEPTION
				WHEN OTHERS THEN
					NULL;
			END;

			--Factory location id
			BEGIN
				lv_factory_location_id:=gv_location_codes(UPPER(TRIM(mandatory_fields.factory_location_code)));
			EXCEPTION
				WHEN OTHERS THEN
					NULL;
			END;

			BEGIN
				lv_factory_id:=gv_factory(UPPER(TRIM(mandatory_fields.factory_code)));
			EXCEPTION
				WHEN OTHERS THEN
					NULL;
			END;

			--Hub id
			BEGIN
				lv_mcc_hub_id:=gv_location_codes(UPPER(TRIM(mandatory_fields.mcc_hub)));
			EXCEPTION
				WHEN OTHERS THEN
					NULL;
			END;

            --hub_1_city_id
            BEGIN
				lv_hub_1_city_id:=gv_location_codes(UPPER(TRIM(mandatory_fields.hub_1_city_code)));
			EXCEPTION
				WHEN OTHERS THEN
					NULL;
			END;

            --Service_level_id
            BEGIN
				lv_service_level_id:=gv_srvclvl(UPPER(mandatory_fields.service_level));
			EXCEPTION
				WHEN OTHERS THEN
					NULL;
			END;

            --Service_type_id
            BEGIN
				--lv_service_type_id:=gv_srvctype(UPPER(mandatory_fields.service_type));
                SELECT service_type_id INTO lv_service_type_id FROM t_inb_service_type
                WHERE INSTR(','||UPPER(te_mapping)||',',','||UPPER(mandatory_fields.service_type)||',')>0;
			EXCEPTION
				WHEN OTHERS THEN
					NULL;
			END;

          /*  --Dest_Railramp_cntry_id
            BEGIN
				lv_dest_railramp_cntry_id:=gv_location_cntry(UPPER(TRIM(mandatory_fields.dest_railramp_port_adi)));
			EXCEPTION
				WHEN OTHERS THEN
					NULL;
			END;

            --Dest_Railramp_port_id
            BEGIN
				lv_dest_railramp_port_id:=gv_location_codes(UPPER(TRIM(mandatory_fields.dest_railramp_port_adi)));
			EXCEPTION
				WHEN OTHERS THEN
					NULL;
			END;*/
               --Dest_Railramp_cntry_id
            BEGIN
				lv_dest_railramp_cntry_id:=gv_location_cntry(UPPER(TRIM(mandatory_fields.dest_railramp_port_car)));
			EXCEPTION
				WHEN OTHERS THEN
					NULL;
			END;

            --Dest_Railramp_port_id
            BEGIN
				lv_dest_railramp_port_id:=gv_location_codes(UPPER(TRIM(mandatory_fields.dest_railramp_port_car)));
			EXCEPTION
				WHEN OTHERS THEN
					NULL;
			END;
--dbms_output.put_line('gv_inprocess_status'||gv_inprocess_status);
			EXECUTE IMMEDIATE 'UPDATE t_inb_keelvar_rate_stg SET carrier_id=:1,shiptype_id=:2,ship_mode_id=:3,origin_cntry_id=:4,dest_cntry_id=:5,final_dest_cntry_id=:6,origin_port_id=:7,dest_port_id=:8,
                                      final_dest_port_id=:9,currency_id=:10,dest_currency_id=:11,
									  error_message=:12,status=:13,factory_id=:15,hub_id=:16,factory_location_id=:17,origin_currency_id=:18, hub_1_city_id=:19, service_level_id=:20, dest_railramp_cntry_id=:21, dest_railramp_port_id=:22, SERVICE_TYPE_ID=:23
							   WHERE rowid=:14' USING lv_carrier_id,lv_shiptype_id,lv_ship_mode_id,lv_origin_cntry_id,lv_dest_cntry_id,lv_final_dest_cntry_id,
							                     lv_origin_port_id, lv_dest_port_id ,lv_final_dest_port_id  ,lv_currency_id,lv_dest_currency_id,
												 LTRIM(lv_error_message,'|'),CASE WHEN lv_error_message IS NOT NULL THEN gv_mandatory_fields_failed ELSE gv_inprocess_status END,
												 lv_factory_id,lv_mcc_hub_id,lv_factory_location_id,lv_origin_currency_id,lv_hub_1_city_id,
                                                 lv_service_level_id,
                                                 lv_dest_railramp_cntry_id,lv_dest_railramp_port_id,lv_service_type_id,
												 mandatory_fields.rowids;

			COMMIT;

		EXCEPTION
			WHEN OTHERS THEN
				pkg_common_util.pr_error_log
				(
					p_event_id        => nt_assoc_seq_steps_val('IDS_POPULATION'),
					p_error_type      => pkg_common_util.v_technical_error,
					p_error_process   => pkg_common_util.v_inb_err_process_inld,
					p_log_level       => pkg_common_util.v_error_5,
					p_log_message     => 'Json Message id:'||mandatory_fields.json_message_id||' -- Message id:'||mandatory_fields.message_id||' Cost type Mandatory Check Error:'||DBMS_UTILITY.FORMAT_ERROR_BACKTRACE||'-'||SUBSTR(SQLERRM,1,200),--v_err_msg,
					p_created_by      => gv_interface_name
				);
				UPDATE t_inb_keelvar_rate_stg SET status=gv_mandatory_fields_failed,last_modified_by='Keelvar',error_message='Problem During Mandatory Fields Checking' WHERE rowid=mandatory_fields.rowids;
				COMMIT;
		END;
	END LOOP;

	pkg_common_util.pr_event_log
	(
		p_event_id          => nt_assoc_seq_steps_val('IDS_POPULATION'),
		p_process_id        => gv_process_id,
		p_proc_name         => lv_batch_proc_name,
		p_no_of_rec_proce   => gv_count,
		p_status            => pkg_common_util.v_status_end,
		p_error_message		=> NULL,
		p_process_name      => 'IDS_POPULATION'
	);

	pkg_common_util.pr_event_log
	(
		p_event_id          => nt_assoc_seq_steps_val('VALIDATION_STEPS'),
		p_process_id        => gv_process_id,
		p_proc_name         => lv_batch_proc_name,
		p_no_of_rec_proce   => NULL,
		p_status            => 'Started',
		p_error_message		=> 'Validation Steps--> 1 out of 4 Steps completed and '||lv_looping_cnt||' Out of '||lv_count||' JSON Message ids completed',
		p_process_name      => 'VALIDATION_STEPS'
	);

	lv_looping_cnt:=0;
	lv_procesing_message:=NULL;

	SELECT COUNT(DISTINCT json_message_id) INTO lv_count
	FROM t_inb_keelvar_rate_stg WHERE status = gv_inprocess_status;

    --dbms_output.put_line('1. DnD Grouping ');
	--DND Rates grouping ....
	UPDATE t_inb_keelvar_rate_stg stg
	SET stg.dd_group_id=
	(
		SELECT g_id
		FROM
		(
			SELECT rowid rowids,CARRIER, DEST_CNTRY, DEST_PORT_CAR,START_DATE,END_DATE,
			DENSE_RANK() OVER (ORDER BY json_message_id,  CARRIER, DEST_CNTRY, DEST_PORT_CAR,START_DATE,END_DATE) g_id
			FROM   t_inb_keelvar_rate_stg
			WHERE matrix_type in ('OF_FCL_DnD','OF_FCL_DnD_ADHOC') AND status=gv_inprocess_status
			AND batch_id = lv_batch_id
		) g WHERE g.rowids=stg.rowid
	)
	WHERE EXISTS
	(
		SELECT g_id
		FROM
		(
			SELECT rowid rowids,CARRIER, DEST_CNTRY, DEST_PORT_CAR,START_DATE,END_DATE,
			DENSE_RANK() OVER (ORDER BY json_message_id,  CARRIER, DEST_CNTRY, DEST_PORT_CAR,START_DATE,END_DATE) g_id
			FROM   t_inb_keelvar_rate_stg
			WHERE matrix_type in ('OF_FCL_DnD','OF_FCL_DnD_ADHOC') AND status=gv_inprocess_status
			AND batch_id = lv_batch_id
		) g WHERE g.rowids=stg.rowid
	);
	COMMIT;

	FOR batch_process IN (SELECT DISTINCT json_message_id,batch_id FROM t_inb_keelvar_rate_stg WHERE status = gv_inprocess_status)
	LOOP
		BEGIN
        --dbms_output.put_line('2. Validation ');
			lv_looping_cnt:=lv_looping_cnt+1;
			--updating cost types based on keys
			sp_keelvar_rates_cost_types_update(batch_process.json_message_id,batch_process.batch_id);
			pkg_common_util.pr_event_log
			(
				p_event_id          => nt_assoc_seq_steps_val('VALIDATION_STEPS'),
				p_process_id        => gv_process_id,
				p_proc_name         => lv_batch_proc_name,
				p_no_of_rec_proce   => NULL,
				p_status            => 'Inprocess',
				p_error_message		=> 'Validation Steps--> 1 out of 4 Steps completed and '||lv_looping_cnt||' Out of '||lv_count||' JSON Message ids completed',
				p_process_name      => 'VALIDATION_STEPS'
			);

			--Update Non US related data of Matrix FCL BID SHEET 2018	OF_FCL
			UPDATE t_inb_keelvar_rate_stg SET cost_type_id_14=NULL
			WHERE json_message_id=batch_process.json_message_id AND batch_id=batch_process.batch_id
				  AND NVL(dest_cntry,'-')<>'US' AND matrix_type IN ('OF_FCL','OF_FCL_ADHOC','OF_FCLv2','OF_FCLv2_ADHOC');
			COMMIT;

			--For US Destination country exists then no need to load rest of cost types of particular line
			UPDATE t_inb_keelvar_rate_stg SET cost_type_id_13=NULL,cost_type_id_15=NULL,cost_type_id_truck_20=NULL,cost_type_id_rail_20=NULL
			WHERE json_message_id=batch_process.json_message_id AND batch_id=batch_process.batch_id
				  AND dest_cntry='US' AND matrix_type IN ('OF_FCL','OF_FCL_ADHOC','OF_FCLv2','OF_FCLv2_ADHOC');
			COMMIT;

			--If matrix type is 'OF_FCLv2' and ship mode is RAIL then dont consider all values....
			UPDATE t_inb_keelvar_rate_stg SET cost_type_id_13=NULL,cost_type_id_15=NULL,cost_type_id_truck_20=NULL,cost_type_id_rail_20=NULL,
			cost_type_id_14=NULL,cost_type_id_2=NULL,cost_type_id_31=NULL,cost_type_id_249=NULL
			WHERE json_message_id=batch_process.json_message_id AND batch_id=batch_process.batch_id
				  AND matrix_type IN ('OF_FCLv2','OF_FCLv2_ADHOC')
				  AND ship_mode_id=5;

			UPDATE t_inb_keelvar_rate_stg SET cost_type_id_258=NULL,cost_type_id_260=NULL
			WHERE json_message_id=batch_process.json_message_id AND batch_id=batch_process.batch_id
				  AND matrix_type IN ('OF_FCLv2','OF_FCLv2_ADHOC')
				  AND ship_mode_id=1;

			--If matrix type AF_P2P and ship mode 3 then no need to load SeaAir rates if exists and vice versa
			UPDATE t_inb_keelvar_rate_stg SET  COST_TYPE_ID_264 =NULL, COST_TYPE_ID_265 =NULL, COST_TYPE_ID_266=NULL
			WHERE matrix_type in ('AF_P2P','AF_P2P_ADHOC') AND ship_mode_id=3
				  AND json_message_id=batch_process.json_message_id AND batch_id=batch_process.batch_id;

			UPDATE t_inb_keelvar_rate_stg SET COST_TYPE_ID_180=NULL, COST_TYPE_ID_181=NULL, COST_TYPE_ID_182=NULL
			WHERE matrix_type in ('AF_P2P','AF_P2P_ADHOC') AND ship_mode_id=6
				  AND json_message_id=batch_process.json_message_id AND batch_id=batch_process.batch_id;
			/*
			--For US LCL OF charges are converted to All charges
			UPDATE t_inb_keelvar_rate_stg SET cost_type_id_13=NULL
			WHERE json_message_id=batch_process.json_message_id AND batch_id=batch_process.batch_id
				  AND NVL(dest_cntry,'-')='US' AND matrix_type='OF_LCL';
			COMMIT;

			--For Non US LCL OF charges are no need to convert to All charges
			UPDATE t_inb_keelvar_rate_stg SET cost_type_id_14=NULL
			WHERE json_message_id=batch_process.json_message_id AND batch_id=batch_process.batch_id
				  AND NVL(dest_cntry,'-')<>'US' AND matrix_type='OF_LCL';
			COMMIT;
			*/

			--change here
			--nullify if there is anyother costtypes related to seafright.....


			--mandatory fields checking

			sp_keelvar_rates_mandatory_check(batch_process.json_message_id,batch_process.batch_id);
			pkg_common_util.pr_event_log
			(
				p_event_id          => nt_assoc_seq_steps_val('VALIDATION_STEPS'),
				p_process_id        => gv_process_id,
				p_proc_name         => lv_batch_proc_name,
				p_no_of_rec_proce   => NULL,
				p_status            => 'Inprocess',
				p_error_message		=> 'Validation Steps--> 2 out of 4 Steps completed and '||lv_looping_cnt||' Out of '||lv_count||' JSON Message ids completed',
				p_process_name      => 'VALIDATION_STEPS'
			);

            sp_te_rates_nonzero_check(batch_process.json_message_id,batch_process.batch_id);
			pkg_common_util.pr_event_log
			(
				p_event_id          => nt_assoc_seq_steps_val('VALIDATION_STEPS'),
				p_process_id        => gv_process_id,
				p_proc_name         => lv_batch_proc_name,
				p_no_of_rec_proce   => NULL,
				p_status            => 'Inprocess',
				p_error_message		=> 'Validation Steps--> 2 out of 4 Steps completed and '||lv_looping_cnt||' Out of '||lv_count||' JSON Message ids completed',
				p_process_name      => 'VALIDATION_STEPS'
			);

			--Duplicate combination existing for cost type
			sp_keelvar_rates_duplicate_check(batch_process.json_message_id,batch_process.batch_id);
			pkg_common_util.pr_event_log
			(
				p_event_id          => nt_assoc_seq_steps_val('VALIDATION_STEPS'),
				p_process_id        => gv_process_id,
				p_proc_name         => lv_batch_proc_name,
				p_no_of_rec_proce   => NULL,
				p_status            => 'Inprocess',
				p_error_message		=> 'Validation Steps--> 3 out of 4 Steps completed and '||lv_looping_cnt||' Out of '||lv_count||' JSON Message ids completed',
				p_process_name      => 'VALIDATION_STEPS'
			);

			--update the cost types missed for matrix
			sp_keelvar_matrix_costtype_miss(batch_process.json_message_id,batch_process.batch_id);
			pkg_common_util.pr_event_log
			(
				p_event_id          => nt_assoc_seq_steps_val('VALIDATION_STEPS'),
				p_process_id        => gv_process_id,
				p_proc_name         => lv_batch_proc_name,
				p_no_of_rec_proce   => NULL,
				p_status            => 'Inprocess',
				p_error_message		=> 'Validation Steps--> 4 out of 4 Steps completed and '||lv_looping_cnt||' Out of '||lv_count||' Json Message ids completed',
				p_process_name      => 'VALIDATION_STEPS'
			);
			--DD Checking...
			--dbms_output.put_line('Processing...'||batch_process.json_message_id);
			sp_dd_rates_checking(batch_process.json_message_id,batch_process.batch_id);

		EXCEPTION
			WHEN OTHERS THEN
				pkg_common_util.pr_error_log
				(
					p_event_id        => NULL,
					p_error_type      => pkg_common_util.v_technical_error,
					p_error_process   => pkg_common_util.v_inb_err_process_inld,
					p_log_level       => pkg_common_util.v_error_5,
					p_log_message     => 'Json Message id:'||batch_process.json_message_id||' -- Batch id:'||batch_process.batch_id||' Cost type initital steps Check Error:'||DBMS_UTILITY.FORMAT_ERROR_BACKTRACE||'-'||SUBSTR(SQLERRM,1,200),--v_err_msg,
					p_created_by      => gv_interface_name
				);
		END;
	END LOOP;

	pkg_common_util.pr_event_log
	(
		p_event_id          => nt_assoc_seq_steps_val('VALIDATION_STEPS'),
		p_process_id        => gv_process_id,
		p_proc_name         => lv_batch_proc_name,
		p_no_of_rec_proce   => NULL,
		p_status            => pkg_common_util.v_status_end,
		p_error_message		=> NULL,
		p_process_name      => 'VALIDATION_STEPS'
	);

	lv_looping_cnt:=0;

	pkg_common_util.pr_event_log
	(
		p_event_id          => nt_assoc_seq_steps_val('RATES'),
		p_process_id        => gv_process_id,
		p_proc_name         => lv_batch_proc_name,
		p_no_of_rec_proce   => gv_count,
		p_status            => 'Inprocess',
		p_error_message		=> 'Rates Processing:',
		p_process_name      => 'RATES'
	);

	SELECT COUNT(1) INTO lv_count FROM t_inb_keelvar_rate_stg s WHERE status = gv_inprocess_status AND batch_id = lv_batch_id;
	--dbms_output.put_line('total processing:'||lv_count);
	--Rates checking
	FOR rates IN (SELECT s.*,s.rowid rowids FROM t_inb_keelvar_rate_stg s WHERE status = gv_inprocess_status AND batch_id = lv_batch_id)
	LOOP
		BEGIN
				lv_error_message:=NULL;
				lv_looping_cnt:=lv_looping_cnt+1;
			IF MOD(lv_looping_cnt,100)=0 THEN
				lv_procesing_message:='Rates Processing:-->Processed Records:'||lv_looping_cnt||' Out of '||lv_count;
				pkg_common_util.pr_event_log
				(
					p_event_id          => nt_assoc_seq_steps_val('RATES'),
					p_process_id        => gv_process_id,
					p_proc_name         => lv_batch_proc_name,
					p_no_of_rec_proce   => lv_count,
					p_status            => 'Inprocess',
					p_error_message		=> lv_procesing_message,
					p_process_name      => 'RATES'
				);
			END IF;

			--D and D rates having multiple rows and we will insert only one rate
			IF ((rates.matrix_type in ('OF_FCL_DnD','OF_FCL_DnD_ADHOC') AND rates.dnd_sequence=1) OR rates.matrix_type not in ('OF_FCL_DnD','OF_FCL_DnD_ADHOC')) THEN
				--dbms_output.put_line(' ok :'||rates.message_id);
                --dbms_output.put_line('1341 - Rates exists or not check');
				lv_status:=fn_rates_exists_or_not
				(
					pi_json_message_id	=> rates.json_message_id,
					pi_message_id		=> rates.message_id,
					pi_matrix_type		=> rates.matrix_type,
					pi_batch_id			=> rates.batch_id,
					pi_ship_mode_id		=> rates.ship_mode_id,
					po_error_message	=> lv_error_message,
					pi_publish_flag		=> rates.publish_flag,
					pi_dd_grouping_id	=> rates.dd_group_id,
                    pi_start_date       => rates.start_date,
                    pi_end_date         => rates.end_date
				);
				dbms_output.put_line(' ok1 :'||lv_status);
				IF lv_status<>0 THEN
					IF rates.matrix_type in ('OF_FCL_DnD','OF_FCL_DnD_ADHOC') THEN
						UPDATE t_inb_keelvar_rate_stg SET status = gv_rates_insert_problem,error_message=lv_error_message
						WHERE  status = gv_inprocess_status AND batch_id = lv_batch_id AND json_message_id=rates.json_message_id
								AND dd_group_id=rates.dd_group_id;
					ELSE
						UPDATE t_inb_keelvar_rate_stg SET status = gv_rates_insert_problem,error_message=lv_error_message
						WHERE  status = gv_inprocess_status AND batch_id = lv_batch_id AND json_message_id=rates.json_message_id
								AND message_id=rates.message_id;
					END IF;
					COMMIT;
				END IF;
			END IF;

		EXCEPTION
			WHEN OTHERS THEN
				pkg_common_util.pr_error_log
				(
					p_event_id        => nt_assoc_seq_steps_val('RATES'),
					p_error_type      => pkg_common_util.v_technical_error,
					p_error_process   => pkg_common_util.v_inb_err_process_inld,
					p_log_level       => pkg_common_util.v_error_5,
					p_log_message     => 'Json Message id:'||rates.json_message_id||' -- Message id:'||rates.message_id||' Cost type rates insertion steps Check Error:'||DBMS_UTILITY.FORMAT_ERROR_BACKTRACE||'-'||SUBSTR(SQLERRM,1,200),--v_err_msg,
					p_created_by      => gv_interface_name
				);
				UPDATE t_inb_keelvar_rate_stg SET status=gv_rates_insert_problem,error_message='Problem During Rates Process' WHERE
				rowid=rates.rowids;
				COMMIT;

		END;

		--EXECUTE IMMEDIATE 'SELECT COUNT(1) FROM t_inb_rates s where s.message_id=:1' INTO lv_cost_logic_miss USING rates.message_id;

		UPDATE t_inb_keelvar_rate_stg SET status = gv_success,last_modified_by='Keelvar'--CASE WHEN lv_cost_logic_miss=0 THEN gv_rates_cost_logic_miss ELSE gv_success END--,
								     --error_message=CASE WHEN lv_cost_logic_miss=0 THEN 'One of the cost type insertion logic is not defined' END
		WHERE  rowid=rates.rowids AND status = gv_inprocess_status AND batch_id = lv_batch_id ;
		COMMIT;
	END LOOP;

	UPDATE t_inb_rates s SET s.origin_country_id = (SELECT country_id FROM t_location_code WHERE location_id=port_loading_id) WHERE port_loading_id IS NOT NULL AND origin_country_id IS NULL;
	UPDATE t_inb_rates s SET s.discharge_country_id = (SELECT country_id FROM t_location_code WHERE location_id=discharge_port_id) WHERE discharge_port_id IS NOT NULL AND discharge_country_id IS NULL;
	UPDATE t_inb_rates s SET s.final_dest_country_id = (SELECT country_id FROM t_location_code WHERE location_id=final_dest_id) WHERE final_dest_id IS NOT NULL AND final_dest_country_id IS NULL;
	UPDATE t_inb_rates s SET s.origin_factory_country_id = (SELECT country_id FROM t_location_code WHERE location_id=origin_factory_port_id) WHERE origin_factory_port_id IS NOT NULL AND  origin_factory_country_id IS NULL;
	COMMIT;


	--Mail Sending
	sp_mail_sending(pi_batch_id		=>lv_batch_id);

	pkg_common_util.pr_event_log
	(
		p_event_id          => nt_assoc_seq_steps_val('RATES'),
		p_process_id        => gv_process_id,
		p_proc_name         => lv_batch_proc_name,
		p_no_of_rec_proce   => lv_count,
		p_status            => pkg_common_util.v_status_end,
		p_error_message		=> NULL,
		p_process_name      => 'RATES'
	);

	pkg_common_util.pr_event_log
	(
		p_event_id          => lv_batch_event_id,
		p_process_id        => gv_process_id,
		p_proc_name         => lv_batch_proc_name,
		p_no_of_rec_proce   => gv_count,
		p_status            => pkg_common_util.v_status_end,
		p_error_message		=> NULL,
		p_process_name      => 'sp_keelvar_rates_upload_main'
	);

EXCEPTION
	WHEN OTHERS THEN
		pkg_common_util.pr_event_log
		(
			p_event_id          => lv_batch_event_id,
			p_process_id        => gv_process_id,
			p_proc_name         => lv_batch_proc_name,
			p_no_of_rec_proce   => gv_count,
			p_status            => 'Error',
			p_error_message		=> DBMS_UTILITY.FORMAT_ERROR_BACKTRACE||'-'||SUBSTR(SQLERRM,1,200),
			p_process_name      => 'sp_keelvar_rates_upload_main'
		);
END sp_keelvar_rates_upload_main;


PROCEDURE sp_keelvar_rates_upload_controller
IS
	lv_batch_proc_name			VARCHAR2(50);
	lv_batch_event_id			NUMBER;
	lv_status_flag				VARCHAR2(2);
	lv_enable_flag				VARCHAR2(2);
	lv_count					NUMBER;
BEGIN
    lv_batch_proc_name :='sp_keelvar_rates_upload_controller';
    lv_batch_event_id  := sq_event_id.NEXTVAL;
    gv_process_id      := sq_job_id.NEXTVAL;
    gv_count:=NULL;
	-- Get the status
    lv_status_flag := pkg_common_util.fn_check_job (gv_job_id);

	-- Get the enable flag
	lv_enable_flag := pkg_common_util.fn_enable_flag (gv_job_id);
   -- dbms_output.put_line('sp_keelvar_rates_upload_controller gv_job_id 1'||gv_job_id);
    -- update t_inb_keelvar_rate_stg with mtrix type from config table
  /*  dbms_output.put_line('sp_keelvar_rates_upload_controller 2');
    update t_inb_keelvar_rate_stg a set a.matrix_type= (select distinct b.matrix_type from t_keelvar_rates_config b where a.event_name=b.event_name and b.matrix_type is not null);
	commit;

    dbms_output.put_line('sp_keelvar_rates_upload_controller');
    update t_inb_keelvar_rate_stg a set ship_mode=substr(shipping_mode,1,instr(shipping_mode,' ',1,1)-1),
    ship_type=substr(shipping_mode,instr(shipping_mode,' ',1,1)+1,length(shipping_mode)-length(substr(shipping_mode,1,instr(shipping_mode,' ',1,1))));
    commit;*/
  /*  update t_inb_keelvar_rate_stg set carrier=bidder_name where carrier is null;
    commit;
    update t_inb_keelvar_rate_stg st set (matrix_type,SHIP_MODE,SHIP_TYPE)=
(select matrix_type,SHIP_MODE,SHIP_TYPE from t_keelvar_event_matrix t where st.event_name =t.event_name)
where status=gv_loading_status;
commit;*/
    IF lv_enable_flag = pkg_common_util.v_y_status THEN
		IF lv_status_flag = pkg_common_util.v_n_status THEN
			--This will mark the job status to Y before start
			pkg_common_util.pr_update_start_t_job(gv_job_id,pkg_common_util.v_y_status);

			SELECT COUNT(1) INTO lv_count
			FROM  t_inb_keelvar_rate_stg
			WHERE status = gv_loading_status;
			--dbms_output.put_line('lv_count:'||lv_count);

			IF lv_count = 0 THEN
				-- if no invoice available to process, log the event in t_fia_event_log table
				pkg_common_util.pr_event_log
				(
					p_event_id          => lv_batch_event_id,
					p_process_id        => gv_process_id,
					p_proc_name         => lv_batch_proc_name,
					p_no_of_rec_proce   => 0,
					p_status            => pkg_common_util.v_no_records_to_process,
					p_process_name      => gv_interface_name
				);
			ELSE
				-- log event into t_fia_event_log table with Started status
				gv_count:=	lv_count;
				pkg_common_util.pr_event_log
				(
					p_event_id          => lv_batch_event_id,
					p_process_id        => gv_process_id,
					p_proc_name         => lv_batch_proc_name,
					p_no_of_rec_proce   => lv_count,
					p_status            => pkg_common_util.v_status_start,
					p_error_message		=> NULL,
					p_process_name      => gv_interface_name
				);

			-- calling to micro strategy procedure
			sp_keelvar_rates_upload_main;
            --Revalidating invoices based on the rates
            pr_revalidate_invoice_batch;
			END IF;

			--This will mark the job status to N, once the loading is completed
			pkg_common_util.pr_update_t_job(gv_job_id,pkg_common_util.v_n_status);
		ELSE
		--This will log in the event log that the job is already running
			pkg_common_util.pr_event_log
			(
				p_event_id          => lv_batch_event_id,
				p_process_id        => gv_process_id,
				p_proc_name         => lv_batch_proc_name,
				p_no_of_rec_proce   => 0,
				p_status            => pkg_common_util.v_status_running,
				p_process_name      => gv_interface_name
			);
		END IF;
	ELSE
		-- if job enable flag is N this will log in the t_fia_event_log table that the job is disabled
		pkg_common_util.pr_event_log
		(
			p_event_id          => lv_batch_event_id,
			p_process_id        => gv_process_id,
			p_proc_name         => lv_batch_proc_name,
			p_no_of_rec_proce   => 0,
			p_status            => pkg_common_util.v_status_job_disabled,
			p_process_name      => gv_interface_name
		);
	END IF;

	--Mail notification is required or not

    --Revalidating invoices based on the rates
    --pr_revalidate_invoice_batch;

	-- log event into t_fia_event_log table with Completed status
	pkg_common_util.pr_event_log
	(
		p_event_id          => lv_batch_event_id,
		p_process_id        => gv_process_id,
		p_proc_name         => lv_batch_proc_name,
		p_no_of_rec_proce   => lv_count,
		p_status            => pkg_common_util.v_status_end,
		p_error_message		=> NULL,
		p_process_name      => gv_interface_name
	);



EXCEPTION
	WHEN OTHERS THEN
	-- log record into t_fia_error_log table for the failure records
	pkg_common_util.pr_error_log
	(
		p_event_id        => lv_batch_event_id,
		p_error_type      => pkg_common_util.v_technical_error,
		p_error_process   => pkg_common_util.v_inb_err_process_inld,
		p_log_level       => pkg_common_util.v_error_5,
		p_log_message     => DBMS_UTILITY.FORMAT_ERROR_BACKTRACE||'-'||SUBSTR(SQLERRM,1,200),--v_err_msg,
		p_created_by      => gv_interface_name
	);
	-- update current status back to N, when there is an exception during the loading
	pkg_common_util.pr_update_t_job(gv_job_id,pkg_common_util.v_n_status);
END sp_keelvar_rates_upload_controller;


FUNCTION fn_rates_exists_or_not
(
	pi_json_message_id				IN VARCHAR2,
	pi_message_id					IN VARCHAR2,
	pi_matrix_type					IN VARCHAR2,
	pi_batch_id						IN VARCHAR2,
	pi_ship_mode_id					IN NUMBER,
	po_error_message				OUT VARCHAR2,
	pi_publish_flag					IN 	VARCHAR2,
	pi_dd_grouping_id				IN  NUMBER,
    pi_start_date                   IN DATE,
    pi_end_date                     IN DATE
) RETURN NUMBER
IS
	lv_count						NUMBER;
	lv_rates_seq						NUMBER;
	lv_last_modified_by					VARCHAR2(200):='Keelvar';
	lv_unit_type						VARCHAR2(30);
    lv_unit_type_flag					NUMBER := 0;
	lv_sql_query					VARCHAR2(6000);
	lv_air_matrix					VARCHAR2(500):='|AF_Origin|AF_Origin_ADHOC|AF_OC|AF_OC_ADHOC|AF_P2P|AF_P2P_ADHOC|AF_COMBINED_V2|AF_COMBINED_V2_ADHOC|';
	TYPE nt_assoc_rates IS TABLE OF VARCHAR2(100) INDEX BY VARCHAR2(100);
	nt_assoc_rates_air						nt_assoc_rates;

	TYPE nt_existing_rates IS TABLE OF NUMBER;
	nt_existing_rates_val					nt_existing_rates;
	lv_error_message					VARCHAR2(200);
	lv_air_check						NUMBER;
	lv_rate_caregory					NUMBER;
	lv_ship_type_id						NUMBER;
    lv_hub_city_id  NUMBER; --RFC 167
	main_prst_for_adhoc_mtrx    EXCEPTION; --RFC 168
    lv_exiting_adhoc_rate_msg          VARCHAR2(200) :=NULL; --RFC 168
    lv_ext_adhoc_new_adhoc           VARCHAR2(200); --RFC 168
    nt_existing_rates_val_adhoc   nt_existing_rates; --RFC 168
    lv_2020_matrices                 VARCHAR2(400) := 'OF_FCL_2020,OF_FCL_ORIGIN_2020,RAIL_2020,OF_LCL_MCC_2020,OF_LCL_EXP_2020,OF_FCL_EXP_2020,OF_FCL_2020_ADHOC,OF_FCL_EXP_2020_ADHOC,OF_FCL_ORIGIN_2020_ADHOC,OF_LCL_EXP_2020_ADHOC,OF_LCL_MCC_2020_ADHOC,RAIL_2020_ADHOC,OF_FCL_EXP_2022,OF_FCL_EXP_2022_ADHOC,OF_LCL_MCC_EXP_2022'; --GLC250 /* Added new matrix for FIPINB 972 changes*/
    v_status_stg    NUMBER;
BEGIN
	FOR rates_check IN (SELECT * FROM t_keelvar_rates_config WHERE matrix_type=pi_matrix_type AND config_type='RATES_CHECK' AND conditions IS NOT NULL)
	LOOP
		--dbms_output.put_line('message id:'||pi_message_id);
		lv_rates_seq:=NULL;
		BEGIN
			lv_unit_type:=NULL;

			EXECUTE IMMEDIATE 'SELECT COUNT(1) FROM t_inb_keelvar_rate_stg WHERE message_id=:1 AND status=:2 AND '||rates_check.column_name||'=:3'
			INTO lv_count USING pi_message_id,gv_inprocess_status,rates_check.cost_type_id;

            dbms_output.put_line('Log Count: '||lv_count||'MSG ID: '||pi_message_id||'-status-'||gv_inprocess_status||'-Matrix type-'||pi_matrix_type||'-CosttypeID-'||rates_check.cost_type_id);

			IF lv_count <> 0 THEN
			lv_count:=NULL;
			lv_rates_seq:=NULL;
			nt_existing_rates_val:=NULL;
            nt_existing_rates_val_adhoc :=NULL;
			lv_rate_caregory:=NULL;

			--Finding Rate category of cost type
			BEGIN
				EXECUTE IMMEDIATE 'SELECT category_id FROM t_costtype WHERE cost_type_id=:1' INTO lv_rate_caregory USING rates_check.cost_type_id;

			EXCEPTION
				WHEN OTHERS THEN
					NULL;
			END;


			--N Means in-activate the records
			--Consider SeaAir records as well
			--Consider Rail records as well
           IF pi_publish_flag ='N' THEN
           -- dbms_output.put_line('1668'||rates_check.conditions||'ship:'||pi_ship_mode_id);
				IF rates_check.conditions IS NOT NULL THEN
            --    dbms_output.put_line('1670');
					IF INSTR(lv_air_matrix,'|'||rates_check.matrix_type||'|')>0 OR pi_ship_mode_id = 6  OR pi_ship_mode_id = 2 THEN

                        IF
                            pi_ship_mode_id = 2
                            THEN lv_ship_type_id:= CASE WHEN rates_check.shiptype_code='LTL' THEN 10 ELSE 9 END; --RFC 167
						ELSE
							lv_ship_type_id:=11;
						END IF;
						BEGIN
							--PRB0047987
							lv_air_check:=nt_assoc_rates_air(pi_json_message_id||'#'||lv_rate_caregory);
						EXCEPTION
							WHEN OTHERS THEN
							--For Air
							-- lv_rate_caregory:=CASE WHEN rates_check.cost_type_id IN (176,174,179,175,178,177) THEN 54
												   -- WHEN rates_check.cost_type_id IN (166,168,172,170,173,171,254,251,252,253) THEN 55
												   -- WHEN rates_check.cost_type_id IN (180,181,182) THEN 53 END;

							EXECUTE IMMEDIATE 'SELECT DISTINCT rates.rates_id
											   FROM   t_inb_rates rates,
													  t_inb_keelvar_rate_stg stg
											   WHERE  stg.json_message_id=:1
													  AND stg.message_id=:2
													  AND stg.carrier_id=rates.carrier_id
													  AND rates.shiptype_id=CASE WHEN rates.ship_mode_id =2 THEN rates.shiptype_id ELSE :3 END
													  AND rates.active_status=''Y''
													  AND status =:5 AND batch_id=:6
													  AND '||rates_check.conditions||'
													  AND rate_category_id ='||lv_rate_caregory||'
													   AND
													  (
															(rates.start_date  BETWEEN stg.START_DATE and stg.END_DATE)
															OR
															( rates.end_date  BETWEEN stg.START_DATE and stg.END_DATE)
															OR
															( stg.start_date  BETWEEN rates.START_DATE and rates.END_DATE)
															OR
															( stg.end_date  BETWEEN rates.START_DATE and rates.END_DATE)
														) AND rates.te_bid_id=stg.event_uuid||stg.bidder_uuid||stg.lot_uuid ' BULK COLLECT INTO nt_existing_rates_val USING pi_json_message_id,pi_message_id,lv_ship_type_id,gv_inprocess_status, pi_batch_id;
						--dbms_output.put_line('1726 2nt_existing_rates_val');
                        END;

                    ELSE
                   -- dbms_output.put_line('Ocean stmt');
                   -- dbms_output.put_line(pi_json_message_id||','||pi_message_id||','||rates_check.cost_type_id||','||rates_check.cost_type_id||','||gv_inprocess_status||','||pi_batch_id);
					--dbms_output.put_line('rates_check.column_name:'||rates_check.column_name||','||rates_check.conditions);
                    --For Ocean
						EXECUTE IMMEDIATE 'SELECT DISTINCT rates_id
										   FROM   t_inb_rates rates,
												  t_inb_keelvar_rate_stg stg
										   WHERE  stg.json_message_id=:1
												  AND stg.message_id=:2
												  AND stg.carrier_id=rates.carrier_id
												  AND '||rates_check.column_name||'=:3
												  AND rates.cost_type_id=:4
												  AND rates.active_status=''Y''
												  AND status =:5 AND batch_id=:6
												  AND rates.shiptype_id=CASE WHEN '''||rates_check.matrix_type||'''=''OF_FCL_LCL_Origin3'' AND '''||rates_check.shiptype_code||'''=''FCL'' THEN 6
													  WHEN '''||rates_check.matrix_type||'''=''OF_FCL_LCL_Origin3'' AND '''||rates_check.shiptype_code||'''=''LCL''	THEN 7 ELSE stg.shiptype_id END
												  AND '||rates_check.conditions||'
												   AND
												  (
														(rates.start_date  BETWEEN stg.START_DATE and stg.END_DATE)
														OR
														( rates.end_date  BETWEEN stg.START_DATE and stg.END_DATE)
														OR
														( stg.start_date  BETWEEN rates.START_DATE and rates.END_DATE)
														OR
														( stg.end_date  BETWEEN rates.START_DATE and rates.END_DATE)

													) AND rates.te_bid_id=stg.event_uuid||stg.bidder_uuid||stg.lot_uuid ' BULK COLLECT INTO nt_existing_rates_val USING pi_json_message_id,pi_message_id,rates_check.cost_type_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id;
					END IF;
				END IF;
				--If record already exists
               -- dbms_output.put_line('update aleady oaded data as N:');
               IF nt_existing_rates_val IS NOT NULL THEN
					IF nt_existing_rates_val.COUNT<>0 THEN
                        FORALL i IN nt_existing_rates_val.FIRST..nt_existing_rates_val.COUNT
                        execute immediate 'dbms_output.put_line(''1703 ::: rates_id = ''||:1)' using nt_existing_rates_val(i);
						--Inactivate rates
						FORALL i IN nt_existing_rates_val.FIRST..nt_existing_rates_val.COUNT
                        UPDATE t_inb_rates SET active_status='N',notes=notes||' Inactive as part of Keelvar Upload-'||pi_message_id,last_modified_by='Keelvar',modification_date=SYSDATE where rates_id=nt_existing_rates_val(i);


						--Inactive rates details
						FORALL i IN nt_existing_rates_val.FIRST..nt_existing_rates_val.COUNT
						UPDATE t_inb_rates_details SET active_status='N',last_modified_by='Keelvar',modification_date=SYSDATE where rates_id=nt_existing_rates_val(i);

					END IF;
				END IF;

			ELSE
				IF rates_check.conditions IS NOT NULL THEN
                    IF INSTR(lv_air_matrix,'|'||rates_check.matrix_type||'|')>0
                    OR pi_ship_mode_id = 6  OR  pi_ship_mode_id = 2  THEN
						IF pi_ship_mode_id = 5 THEN
							lv_ship_type_id:=6;
                         ELSIF
                            pi_ship_mode_id = 2
                            THEN lv_ship_type_id:= CASE WHEN rates_check.shiptype_code='LTL' THEN 10 ELSE 9 END; --RFC 167
						ELSE
							lv_ship_type_id:=11;
						END IF;
						BEGIN
							--PRB0047987
							lv_air_check:=nt_assoc_rates_air(pi_json_message_id||'#'||lv_rate_caregory);
						EXCEPTION
							WHEN OTHERS THEN
                          --  dbms_output.put_line('Error '||dbms_utility.format_error_backtrace||sqlerrm);
								-- lv_rate_caregory:=CASE WHEN rates_check.cost_type_id IN (176,174,179,175,178,177) THEN 54
													   -- WHEN rates_check.cost_type_id IN (166,168,172,170,173,171,254,251,252,253) THEN 55
													   -- WHEN rates_check.cost_type_id IN (180,181,182) THEN 53 END;
							--For Air
                            IF INSTR(rates_check.matrix_type,'ADHOC') = 0 --RFC 168
                            THEN
							EXECUTE IMMEDIATE 'SELECT DISTINCT rates.rates_id
											   FROM   t_inb_rates rates,
													  t_inb_keelvar_rate_stg stg
											   WHERE  stg.json_message_id=:1
													  AND stg.message_id=:2
													  AND stg.carrier_id=rates.carrier_id
													  AND rates.shiptype_id=CASE WHEN rates.ship_mode_id =:7 THEN rates.shiptype_id ELSE :3 END
													  AND rates.active_status=''Y''
													  AND status =:5 AND batch_id=:6
													  AND '||rates_check.conditions||'
													  AND rate_category_id = '||lv_rate_caregory||'
													   AND
													  (
															(rates.start_date  BETWEEN stg.START_DATE and stg.END_DATE)
															OR
															( rates.end_date  BETWEEN stg.START_DATE and stg.END_DATE)
															OR
															( stg.start_date  BETWEEN rates.START_DATE and rates.END_DATE)
															OR
															( stg.end_date  BETWEEN rates.START_DATE and rates.END_DATE)
														) ' BULK COLLECT INTO nt_existing_rates_val USING pi_json_message_id,pi_message_id,pi_ship_mode_id,lv_ship_type_id,gv_inprocess_status, pi_batch_id;

                           --RFC 168 starts
                           ELSE
                            EXECUTE IMMEDIATE 'SELECT DISTINCT rates.rates_id
											   FROM   t_inb_rates rates,
													  t_inb_keelvar_rate_stg stg
											   WHERE  stg.json_message_id=:1
													  AND stg.message_id=:2
													  AND stg.carrier_id=rates.carrier_id
													  AND rates.shiptype_id=CASE WHEN rates.ship_mode_id =:7 THEN rates.shiptype_id ELSE :3 END
													  AND rates.active_status=''Y''
													  AND status =:5 AND batch_id=:6
													  AND '||rates_check.conditions||'
													  AND rate_category_id = '||lv_rate_caregory||'
													   AND
													  (
															(rates.start_date  BETWEEN stg.START_DATE and stg.END_DATE)
															OR
															( rates.end_date  BETWEEN stg.START_DATE and stg.END_DATE)
															OR
															( stg.start_date  BETWEEN rates.START_DATE and rates.END_DATE)
															OR
															( stg.end_date  BETWEEN rates.START_DATE and rates.END_DATE)
														) --AND NVL(rates.matrix_type,''MAIN'') = ''MAIN''
                                                        '
                                                        BULK COLLECT INTO nt_existing_rates_val
                                                        USING pi_json_message_id,pi_message_id,pi_ship_mode_id,lv_ship_type_id,gv_inprocess_status, pi_batch_id;

                                                IF nt_existing_rates_val IS NOT NULL
											    THEN
                                                      IF nt_existing_rates_val.COUNT<>0 THEN
                                                        FOR i IN nt_existing_rates_val.FIRST..nt_existing_rates_val.COUNT
                                                        LOOP
                                                        EXECUTE IMMEDIATE 'SELECT NVL(matrix_type,''MAIN'') FROM t_inb_rates WHERE RATES_ID = :1'
                                                        INTO lv_ext_adhoc_new_adhoc USING nt_existing_rates_val(i);
                                                        END LOOP;
                                                          IF lv_ext_adhoc_new_adhoc = 'MAIN' THEN
                                                          RAISE main_prst_for_adhoc_mtrx;
                                                          END IF;

                                                ELSE
                                                      EXECUTE IMMEDIATE 'SELECT DISTINCT rates.rates_id
											             FROM   t_inb_rates rates,
													     t_inb_keelvar_rate_stg stg
											          WHERE  stg.json_message_id=:1
													     AND stg.message_id=:2
													     AND stg.carrier_id=rates.carrier_id
													     AND rates.shiptype_id=CASE WHEN rates.ship_mode_id =:7 THEN rates.shiptype_id ELSE :3 END
													     AND rates.active_status=''Y''
													     AND status =:5 AND batch_id=:6
													     AND '||rates_check.conditions||'
													     AND rate_category_id = '||lv_rate_caregory||'
													     AND
													     (
															(rates.start_date  BETWEEN stg.START_DATE and stg.END_DATE)
															OR
															( rates.end_date  BETWEEN stg.START_DATE and stg.END_DATE)
															OR
															( stg.start_date  BETWEEN rates.START_DATE and rates.END_DATE)
															OR
															( stg.end_date  BETWEEN rates.START_DATE and rates.END_DATE)
														 ) --AND NVL(rates.matrix_type,''MAIN'') = ''ADHOC''
                                                         '
                                                        BULK COLLECT INTO nt_existing_rates_val_adhoc
                                                        USING pi_json_message_id,pi_message_id,pi_ship_mode_id,lv_ship_type_id,gv_inprocess_status, pi_batch_id;

                                                IF nt_existing_rates_val_adhoc IS NOT NULL
											    THEN
                                                   IF nt_existing_rates_val_adhoc.COUNT<>0 THEN
                                                   FOR i IN nt_existing_rates_val_adhoc.FIRST..nt_existing_rates_val_adhoc.COUNT
                                                     LOOP
                                                    --  dbms_output.put_line('1830 ::: rates_id = '||nt_existing_rates_val_adhoc(i));

					                        	      UPDATE t_inb_rates SET active_status='N',notes=notes||' Inactive as part of Keelvar Upload-'||pi_message_id,last_modified_by='Keelvar',modification_date=SYSDATE where rates_id=nt_existing_rates_val_adhoc(i);

						                              --Inactive rates details
						                              UPDATE t_inb_rates_details SET active_status='N',last_modified_by='Keelvar',modification_date=SYSDATE where rates_id=nt_existing_rates_val_adhoc(i);
                                                      end loop;
                                                    END IF ;
                                                   END IF;
                                            END IF;
                                          END IF; --RFC 168 Ends

                                   END IF;
                         END;
                   	ELSE
					--For Ocean
                    IF pi_ship_mode_id = 5 THEN
							lv_ship_type_id:=6;
                    END IF;
                    dbms_output.put_line( pi_json_message_id||','||pi_message_id||','||rates_check.cost_type_id||','||rates_check.cost_type_id||','||gv_inprocess_status||','||pi_batch_id||','||rates_check.conditions);
                    DBMS_OUTPUT.PUT_LINE('Line - 1844 ::: rates_check.matrix_type ::: '||rates_check.matrix_type||'-'||rates_check.shiptype_code||'-'||rates_check.cost_type_id);
					IF INSTR(rates_check.matrix_type,'ADHOC') = 0 --RFC 168
					 THEN
						EXECUTE IMMEDIATE 'SELECT DISTINCT rates_id
										   FROM   t_inb_rates rates,
												  t_inb_keelvar_rate_stg stg
										   WHERE  stg.json_message_id=:1
												  AND stg.message_id=:2
												  AND stg.carrier_id=rates.carrier_id
												  AND '||rates_check.column_name||'=:3
												  AND rates.cost_type_id=:4
												  AND rates.active_status=''Y''
												  AND status =:5 AND batch_id=:6
												  AND rates.shiptype_id=CASE WHEN '''||rates_check.matrix_type||''' in (''OF_FCL_LCL_Origin3'',''OF_FCL_LCL_Origin3_ADHOC'') AND '''||rates_check.shiptype_code||'''=''FCL'' THEN 6
													  WHEN '''||rates_check.matrix_type||''' in (''OF_FCL_LCL_Origin3'',''OF_FCL_LCL_Origin3_ADHOC'') AND '''||rates_check.shiptype_code||'''=''LCL''	THEN 7
													  WHEN '''||rates_check.matrix_type||''' in (''OF_LCL_MCC_EXP_2022'',''OF_LCL_MCC_EXP_2022_ADHOC'') AND '''||rates_check.shiptype_code||'''=''LCL''	THEN 7
													  WHEN '''||rates_check.matrix_type||''' in (''OF_LCL_MCC_EXP_2022'',''OF_LCL_MCC_EXP_2022_ADHOC'') AND  '''||rates_check.shiptype_code||''' =''MCC'' THEN 8
													  ELSE stg.shiptype_id END
												  AND '||rates_check.conditions||'
												   AND
												  (
														(rates.start_date  BETWEEN stg.START_DATE and stg.END_DATE)
														OR
														( rates.end_date  BETWEEN stg.START_DATE and stg.END_DATE)
														OR
														( stg.start_date  BETWEEN rates.START_DATE and rates.END_DATE)
														OR
														( stg.end_date  BETWEEN rates.START_DATE and rates.END_DATE)
													)  '
													BULK COLLECT INTO nt_existing_rates_val
													USING pi_json_message_id,pi_message_id,rates_check.cost_type_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id;


							ELSE --RFC 168 starts
                            dbms_output.put_line('1924 in else');
							EXECUTE IMMEDIATE 'SELECT DISTINCT rates_id
										   FROM   t_inb_rates rates,
												  t_inb_keelvar_rate_stg stg
										   WHERE  stg.json_message_id=:1
												  AND stg.message_id=:2
												  AND stg.carrier_id=rates.carrier_id
												  AND '||rates_check.column_name||'=:3
												  AND rates.cost_type_id=:4
												  AND rates.active_status=''Y''
												  AND status =:5 AND batch_id=:6
                                                  AND rates.shiptype_id=CASE WHEN '''||rates_check.matrix_type||''' in (''OF_FCL_LCL_Origin3'',''OF_FCL_LCL_Origin3_ADHOC'') AND '''||rates_check.shiptype_code||'''=''FCL'' THEN 6
                                                      WHEN '''||rates_check.matrix_type||''' in (''OF_FCL_LCL_Origin3'',''OF_FCL_LCL_Origin3_ADHOC'') AND '''||rates_check.shiptype_code||'''=''LCL''	THEN 7
                                                      WHEN '''||rates_check.matrix_type||''' in (''OF_LCL_MCC_EXP_2022'',''OF_LCL_MCC_EXP_2022_ADHOC'') AND '''||rates_check.shiptype_code||'''=''LCL''	THEN 7
                                                      WHEN '''||rates_check.matrix_type||''' in (''OF_LCL_MCC_EXP_2022'',''OF_LCL_MCC_EXP_2022_ADHOC'') AND  '''||rates_check.shiptype_code||''' =''LCL MCC'' THEN 8
                                                      ELSE stg.shiptype_id END
												  AND '||rates_check.conditions||'
												   AND
												  (
														(rates.start_date  BETWEEN stg.START_DATE and stg.END_DATE)
														OR
														( rates.end_date  BETWEEN stg.START_DATE and stg.END_DATE)
														OR
														( stg.start_date  BETWEEN rates.START_DATE and rates.END_DATE)
														OR
														( stg.end_date  BETWEEN rates.START_DATE and rates.END_DATE)
													)
												  AND NVL(rates.matrix_type,''MAIN'') = ''MAIN''  '
													BULK COLLECT INTO nt_existing_rates_val
													USING pi_json_message_id,pi_message_id,rates_check.cost_type_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id;

							                 IF nt_existing_rates_val IS NOT NULL
											    THEN

                                                      IF nt_existing_rates_val.COUNT<>0 THEN
                                                        FOR i IN nt_existing_rates_val.FIRST..nt_existing_rates_val.COUNT
                                                        LOOP
                                                        EXECUTE IMMEDIATE 'SELECT NVL(matrix_type,''MAIN'') FROM t_inb_rates WHERE RATES_ID = :1'
                                                        INTO lv_ext_adhoc_new_adhoc USING nt_existing_rates_val(i);
                                                        END LOOP;
                                                          IF lv_ext_adhoc_new_adhoc = 'MAIN' THEN
                                                          RAISE main_prst_for_adhoc_mtrx;
                                                          END IF;

                                                ELSE
                                               EXECUTE IMMEDIATE  'SELECT DISTINCT rates_id
										   FROM   t_inb_rates rates,
												  t_inb_keelvar_rate_stg stg
										   WHERE  stg.json_message_id=:1
												  AND stg.message_id=:2
												  AND stg.carrier_id=rates.carrier_id
												  AND '||rates_check.column_name||'=:3
												  AND rates.cost_type_id=:4
												  AND rates.active_status=''Y''
												  AND status =:5 AND batch_id=:6
												  AND rates.shiptype_id=CASE WHEN '''||rates_check.matrix_type||''' in (''OF_FCL_LCL_Origin3'',''OF_FCL_LCL_Origin3_ADHOC'') AND '''||rates_check.shiptype_code||'''=''FCL'' THEN 6
													  WHEN '''||rates_check.matrix_type||''' in (''OF_FCL_LCL_Origin3'',''OF_FCL_LCL_Origin3_ADHOC'') AND '''||rates_check.shiptype_code||'''=''LCL''	THEN 7
                                                      WHEN '''||rates_check.matrix_type||''' in (''OF_LCL_MCC_EXP_2022'',''OF_LCL_MCC_EXP_2022_ADHOC'') AND '''||rates_check.shiptype_code||'''=''LCL'' THEN 7
													  WHEN '''||rates_check.matrix_type||''' in (''OF_LCL_MCC_EXP_2022'',''OF_LCL_MCC_EXP_2022_ADHOC'') AND '''||rates_check.shiptype_code||'''=''MCC'' THEN 8
                                                      ELSE stg.shiptype_id END
												  AND '||rates_check.conditions||'
												   AND
												  (
														(rates.start_date  BETWEEN stg.START_DATE and stg.END_DATE)
														OR
														( rates.end_date  BETWEEN stg.START_DATE and stg.END_DATE)
														OR
														( stg.start_date  BETWEEN rates.START_DATE and rates.END_DATE)
														OR
														( stg.end_date  BETWEEN rates.START_DATE and rates.END_DATE)
													)
												  --AND NVL(rates.matrix_type,''MAIN'') = ''ADHOC''
                                                  '
                                                  BULK COLLECT INTO nt_existing_rates_val_adhoc
                                                        USING pi_json_message_id,pi_message_id,rates_check.cost_type_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id;

                                                IF nt_existing_rates_val_adhoc IS NOT NULL
											    THEN
                                                   IF nt_existing_rates_val_adhoc.COUNT<>0 THEN
                                                   FOR i IN nt_existing_rates_val_adhoc.FIRST..nt_existing_rates_val_adhoc.COUNT
                                                     LOOP
                                                   --   dbms_output.put_line('1954 ::: rates_id = '||nt_existing_rates_val_adhoc(i));

                                                      --inactivate rate
					                        	      UPDATE t_inb_rates SET active_status='N',notes=notes||' Inactive as part of Keelvar Upload-'||pi_message_id,last_modified_by='Keelvar',modification_date=SYSDATE where rates_id=nt_existing_rates_val_adhoc(i);

						                              --Inactive rates details
						                              UPDATE t_inb_rates_details SET active_status='N',last_modified_by='Keelvar',modification_date=SYSDATE where rates_id=nt_existing_rates_val_adhoc(i);
                                                      end loop;
                                                    END IF ;
                                                   END IF;
                                       END IF;
						   END IF;	    --RFC 168 Ends
                         END IF;
				 END IF;
				END IF;
               -- dbms_output.put_line(' 2049');
               -- dbms_output.put_line('2019:'||nt_existing_rates_val.COUNT);
				--If record already exists
				IF nt_existing_rates_val IS NOT NULL THEN
					IF nt_existing_rates_val.COUNT<>0 THEN
 --dbms_output.put_line('2019 inside');
						--Inactivate rates
						FORALL i IN nt_existing_rates_val.FIRST..nt_existing_rates_val.COUNT
						UPDATE t_inb_rates SET active_status='N',notes=notes||' Inactive as part of Keelvar Upload-'||pi_message_id,last_modified_by='Keelvar',modification_date=SYSDATE where rates_id=nt_existing_rates_val(i);

						--Inactive rates details
						FORALL i IN nt_existing_rates_val.FIRST..nt_existing_rates_val.COUNT
						UPDATE t_inb_rates_details SET active_status='N',last_modified_by='Keelvar',modification_date=SYSDATE where rates_id=nt_existing_rates_val(i);

					END IF;
				END IF;
              --  dbms_output.put_line('Check 1: '||rates_check.cost_type_id||','||rates_check.shiptype_code||','||pi_start_date||','||pi_end_date);
				BEGIN

                    BEGIN
                    dbms_output.put_line('2045'||rates_check.cost_type_id||','||rates_check.cost_type_id||','||rates_check.shiptype_code||','||pi_start_date||','||pi_end_date);
                        EXECUTE IMMEDIATE 'SELECT distinct calc_units FROM t_shiptype_costtype_mapping shi,t_costtype cs
                                            WHERE cs.cost_type_id=CASE WHEN :1 =103 THEN 2 ELSE :2 END
                                            AND cs.cost_type_code=shi.cost_type_code
                                                  AND shi.shiptype_code=CASE WHEN cs.mot_id IN (3,6) THEN ''NAS'' ELSE :3 END
                                                  AND SHPT_DATE_VALID_FROM <= :4
                                                  AND SHPT_DATE_VALID_TO >= :5
                                                  AND ROWNUM=1'
                                                  INTO lv_unit_type
                                                  USING rates_check.cost_type_id,rates_check.cost_type_id,rates_check.shiptype_code, pi_start_date, pi_end_date;

                        lv_unit_type_flag := 0;

                    EXCEPTION WHEN OTHERS THEN
                    dbms_output.put_line(dbms_utility.format_error_backtrace);

                    lv_unit_type_flag := 1;

                     pkg_common_util.pr_error_log
                    (
                        p_event_id        => NULL,
                        p_error_type      => pkg_common_util.v_technical_error,
                        p_error_process   => pkg_common_util.v_inb_err_process_inld,
                        p_log_level       => pkg_common_util.v_error_5,
                        p_log_message     => 'Json Message id:'||pi_json_message_id||' -- Message id:'||pi_message_id||'Unit Type Not Found:'||DBMS_UTILITY.FORMAT_ERROR_BACKTRACE||'-'||SUBSTR(SQLERRM,1,200),--v_err_msg,
                        p_created_by      => gv_interface_name
                    );

                    END;

				  EXCEPTION
					WHEN OTHERS THEN
                  --  dbms_output.put_line('Error:'||dbms_utility.format_error_backtrace||sqlerrm);
                 --   dbms_output.put_line(rates_check.cost_type_id||','||rates_check.shiptype_code||','||pi_start_date||','||pi_end_date);
                    pkg_common_util.pr_error_log
                    (
                        p_event_id        => NULL,
                        p_error_type      => pkg_common_util.v_technical_error,
                        p_error_process   => pkg_common_util.v_inb_err_process_inld,
                        p_log_level       => pkg_common_util.v_error_5,
                        p_log_message     => 'Json Message id:'||pi_json_message_id||' -- Message id:'||pi_message_id||' Problem while calculating Unit Type:'||DBMS_UTILITY.FORMAT_ERROR_BACKTRACE||'-'||SUBSTR(SQLERRM,1,200),--v_err_msg,
                        p_created_by      => gv_interface_name
                    );
                    UPDATE t_inb_keelvar_rate_stg SET status=gv_rates_insert_problem,error_message='Problem During Rates Process' WHERE
                    json_message_id = pi_json_message_id and
                    message_id = pi_message_id;
                    COMMIT;

				END;

                IF lv_unit_type_flag = 1 THEN

                    lv_count := 0;
                ELSE

                    EXECUTE IMMEDIATE 'SELECT  COUNT(1) FROM t_inb_keelvar_rate_stg
                                       WHERE  json_message_id=:1
                                              AND message_id=:2  AND '||rates_check.column_name||'=:3 AND status =:4 AND batch_id=:5'
                                              INTO lv_count USING pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id;
                END IF;

             --   dbms_output.put_line('LOG : ' ||rates_check.column_name||'--'||pi_json_message_id||'--'||pi_message_id||'--'||rates_check.cost_type_id||'--'||gv_inprocess_status||'--'||pi_batch_id);
             --   dbms_output.put_line('LOG 1 : ' ||lv_count);
             --   dbms_output.put_line('LOG Unit Type : ' ||lv_unit_type);



				IF lv_count>0 THEN
					--Air
					IF INSTR(lv_air_matrix,'|'||rates_check.matrix_type||'|')>0  OR pi_ship_mode_id = 6  OR pi_ship_mode_id = 2 THEN
						IF pi_ship_mode_id = 5 THEN
							lv_ship_type_id:=6;
                            ELSIF
                            pi_ship_mode_id = 2
                            THEN lv_ship_type_id:= CASE WHEN rates_check.shiptype_code='LTL' THEN 10 ELSE 9 END; --RFC 167
						ELSE
							lv_ship_type_id:=11;
						END IF;
                        dbms_output.put_line('LOG 2 : ');
						BEGIN
							--PRB0047987
                        --    dbms_output.put_line('LOG 4 : ');
							lv_rates_seq:=nt_assoc_rates_air(pi_json_message_id||'#'||lv_rate_caregory);
						EXCEPTION
							WHEN OTHERS THEN
								--nt_assoc_rates_air.DELETE;
                                dbms_output.put_line('LOG 3 : ');
								lv_rates_seq:=inb_rates_seq.NEXTVAL;
								nt_assoc_rates_air(pi_json_message_id||'#'||lv_rate_caregory):=lv_rates_seq;
								-- lv_rate_caregory:=CASE WHEN rates_check.cost_type_id IN (176,174,179,175,178,177) THEN 54
													   -- WHEN rates_check.cost_type_id IN (166,168,172,170,173,171,254,251,252,253) THEN 55
													   -- WHEN rates_check.cost_type_id IN (180,181,182) THEN 53 END;
								--Adding Lead time related fields for SSPT
                                --Matirx type AF_COMBINED_V2 and AF_COMBINED_V2_ADHOC are added as part of PRB0054830 for ATA_FLAG
                                --tender_label, matrix_label, te_matrix_type in main table are added as part of RFC 177
								dbms_output.put_line('load rates');
                                lv_sql_query:='INSERT INTO t_inb_rates(rates_id,shiptype_id,cost_type_id,carrier_id,factory_id,rate_type,origin_country_id,discharge_country_id,final_dest_country_id,port_loading_id,
												discharge_port_id,final_dest_id,mcc_hub_id,yard_door,oncarriage_trans_mode,demurrage_detention,demurrage_detention_storage,
												start_date,end_date,notes,creation_date,modification_date,created_by,last_modified_by,active_status,ship_mode_id,rate_category_id,te_bid_id,ata_flag,ata_type,cost_unit,message_id,
												origin_factory_port_id, matrix_type,tender_label--, matrix_label, te_matrix_type
												)
											   SELECT  :7 seq_no,:11 shiptype_id,NULL,carrier_id,factory_id,rate_type,origin_cntry_id,dest_cntry_id,final_dest_cntry_id,
                                                   origin_port_id,dest_port_id,
                                                    final_dest_port_id,NULL mcc_hub_id,NULL yard_door,NULL oncarriage_trans_mode,NULL dem,NULL det,
													start_date,end_date,NULL notes,SYSDATE,SYSDATE,NVL(created_by,''Keelvar'') created_by,NVL(updated_by,''Keelvar'') last_modified_by,''Y'',ship_mode_id,'||lv_rate_caregory||' rate_category_id,event_uuid||bidder_uuid||lot_uuid,
													CASE WHEN ( matrix_type in (''AF_P2P'',''AF_P2P_ADHOC'') OR (matrix_type in (''AF_COMBINED_V2'',''AF_COMBINED_V2_ADHOC'') AND '||lv_rate_caregory||'=53))  AND ship_mode_id=3 AND af_all_in=''Yes'' THEN 1
														 WHEN ( matrix_type in (''AF_P2P'',''AF_P2P_ADHOC'') OR (matrix_type in (''AF_COMBINED_V2'',''AF_COMBINED_V2_ADHOC'') AND '||lv_rate_caregory||'=53)) AND ship_mode_id=6 AND saf_all_in=''Yes'' THEN 1
														 WHEN ( matrix_type in (''AF_P2P'',''AF_P2P_ADHOC'') OR (matrix_type in (''AF_COMBINED_V2'',''AF_COMBINED_V2_ADHOC'') AND '||lv_rate_caregory||'=53)) THEN 0 END ata_flag,
													CASE WHEN ( matrix_type in (''AF_P2P'',''AF_P2P_ADHOC'') OR (matrix_type in (''AF_COMBINED_V2'',''AF_COMBINED_V2_ADHOC'') AND '||lv_rate_caregory||'=53)) THEN 1 END ata_type,
                                                    '''||lv_unit_type||''' cost_unit ,:10,
													factory_location_id,
													CASE WHEN INSTR(:12,''ADHOC'')>0 THEN ''ADHOC'' ELSE ''MAIN'' END,
                                                    event_name--, matrix_label, matrix_type
											   FROM t_inb_keelvar_rate_stg
											   WHERE  json_message_id=:1
													  AND message_id=:2  AND status =:4 AND batch_id=:5';
								EXECUTE IMMEDIATE lv_sql_query  USING lv_rates_seq,lv_ship_type_id,pi_message_id,rates_check.matrix_type,pi_json_message_id,pi_message_id,gv_inprocess_status, pi_batch_id ;

                      --RFC 167 ( For Truck pickup costs destination will be hub_1_city_id and for Truck main leg origin will be hub_1_city_id
                      EXECUTE IMMEDIATE  'update t_inb_rates t_rate
                      set t_rate.port_loading_id = ( SELECT CASE WHEN rate_category_id = 57 THEN t_stg.hub_1_city_id ELSE t_rate.port_loading_id END from t_inb_keelvar_rate_stg t_stg where json_message_id=:1 AND message_id=:2),
                          t_rate.discharge_port_id = ( SELECT CASE WHEN rate_category_id = 56 THEN t_stg.hub_1_city_id ELSE t_rate.discharge_port_id END from t_inb_keelvar_rate_stg t_stg where json_message_id=:3 AND message_id=:4)
                      where t_rate.te_bid_id = ( SELECT t_stg.event_uuid||t_stg.bidder_uuid||t_stg.lot_uuid from t_inb_keelvar_rate_stg t_stg where json_message_id=:5 AND message_id=:6)'
                      USING
                      pi_json_message_id,
                      pi_message_id,
                      pi_json_message_id,
                      pi_message_id,
                      pi_json_message_id,
                      pi_message_id;

						END;

					ELSE
						lv_rates_seq:=inb_rates_seq.NEXTVAL;
                        lv_ship_type_id:=gv_shiptype_codes(UPPER(TRIM(rates_check.shiptype_code)));
                      dbms_output.put_line('Line - 2091 ::: Inserting data in t_inb_rates');
                      --  dbms_output.put_line('Line - 2091 ::: Unit Type - '||lv_unit_type);
						--Adding Lead time related fields for SSPT
                        --tender_label, matrix_label, te_matrix_type in main table are added as part of RFC 177
						lv_sql_query:='INSERT INTO t_inb_rates(rates_id,shiptype_id,cost_type_id,carrier_id,factory_id,rate_type,origin_country_id,discharge_country_id,final_dest_country_id,port_loading_id,
							 			discharge_port_id,final_dest_id,mcc_hub_id,yard_door,oncarriage_trans_mode,
										start_date,end_date,notes,creation_date,modification_date,created_by,last_modified_by,active_status,ship_mode_id,rate_category_id,te_bid_id,cost_unit,message_id,
										of_lt_fast, of_lt_slow, of_lt_oc_p2d_truck, of_lt_oc_p2d_rail,of_lcl_lt_p2p,of_lcl_lt_p2d,allocation,dest_mode_of_transport,
										demurrage_detention_storage,demurrage_detention,matrix_type,  tender_label, --matrix_label, te_matrix_type ,
                                        service_level_id,dest_railramp_cntry_id, dest_railramp_port_id, service_type_id,rt_matrix_type,lot_name)
									   SELECT  :7 seq_no,CASE WHEN '''||rates_check.matrix_type||'''=''OF_FCL_LCL_Origin3'' AND '''||rates_check.shiptype_code||'''=''FCL'' THEN 6
															  WHEN '''||rates_check.matrix_type||'''=''OF_FCL_LCL_Origin3'' AND '''||rates_check.shiptype_code||'''=''LCL''	THEN 7
															  WHEN '''||rates_check.matrix_type||''' IN (''OF_LCL_MCC_EXP_2022'',''OF_LCL_MCC_EXP_2022_ADHOC'') AND '''||rates_check.shiptype_code||'''=''LCL'' THEN 7
															  WHEN '''||rates_check.matrix_type||''' IN (''OF_LCL_MCC_EXP_2022'',''OF_LCL_MCC_EXP_2022_ADHOC'') AND '''||rates_check.shiptype_code||'''=''MCC''	THEN 8
															  ELSE shiptype_id END shiptype_id,
                                                              '|| rates_check.cost_type_id||',carrier_id,factory_id,rate_type,origin_cntry_id,dest_cntry_id,final_dest_cntry_id,origin_port_id,
											dest_port_id,final_dest_port_id,hub_id mcc_hub_id,NULL yard_door,
                                            CASE WHEN (INSTR(:10,''2020'')>0 OR INSTR(:10,''2022'')>0)
                                            THEN (SELECT mode_desc FROM t_inb_oncarriage_trans_mode WHERE INSTR('',''||UPPER(te_mapping)||'','','',''||UPPER(on_carr_mot)||'','')>0)
                                            ELSE
                                            CASE WHEN '''||rates_check.column_name||''' IN (''COST_TYPE_ID_TRUCK_20'') THEN ''Truck'' WHEN '''||rates_check.column_name||''' IN (''COST_TYPE_ID_RAIL_20'') THEN ''Rail'' END END oncarriage_trans_mode,
											start_date,end_date,NULL notes,SYSDATE,SYSDATE,NVL(created_by,''Keelvar'') created_by,NVL(updated_by,''Keelvar'') last_modified_by,''Y'',ship_mode_id,NULL rate_category_id,event_uuid||bidder_uuid||lot_uuid,
                                            CASE WHEN '''||rates_check.matrix_type||''' in (''OF_FCL_EXP_2022'',''OF_FCL_EXP_2022_ADHOC'',''RAIL_2020'',''RAIL_2020_ADHOC'') AND '''||rates_check.column_name||'''=''COST_TYPE_ID_22'' THEN ''Demurrage''
                                                 WHEN '''||rates_check.matrix_type||'''=''OF_FCL_DnD'' THEN ''PerContainerPerDay''
                                            ELSE '''||lv_unit_type||''' END cost_unit,
                                            :8,
											of_lt_fast, of_lt_slow, of_lt_oc_p2d_truck, of_lt_oc_p2d_rail,of_lcl_lt_p2p,of_lcl_lt_p2d,allocation,null,
											CASE WHEN dnd_all_combined=''Demurrage + Detention + Port Storage'' THEN ''Yes''
											WHEN dnd_all_combined=''Demurrage + Detention Only'' THEN ''No''
											WHEN dnd_all_combined=''Not Combined'' THEN ''No'' END,
											CASE WHEN dnd_all_combined=''Demurrage + Detention + Port Storage'' THEN ''No''
											WHEN dnd_all_combined=''Demurrage + Detention Only'' THEN ''Yes''
											WHEN dnd_all_combined=''Not Combined'' THEN ''No'' END,
                                            CASE WHEN INSTR(:9,''ADHOC'')>0 THEN ''ADHOC'' ELSE ''MAIN'' END matrix_type,
                                            event_name,-- matrix_label, matrix_type,
                                            CASE WHEN (INSTR(:10,''2020'')>0 OR INSTR(:10,''2022'')>0) THEN nvl(service_level_id,1) ELSE NULL END,
                                            dest_railramp_cntry_id, dest_railramp_port_id,
                                            service_type_id,'''||rates_check.matrix_type||''',lot_name
									   FROM t_inb_keelvar_rate_stg
									   WHERE  json_message_id=:1
											  AND message_id=:2  AND '||rates_check.column_name||'=:3 AND status =:4 AND batch_id=:5
                                              AND shiptype_id = CASE WHEN '''||rates_check.matrix_type||''' in (''OF_LCL_MCC_EXP_2022'',''OF_LCL_MCC_EXP_2022_ADHOC'') AND shipping_mode='''||pkg_common_util.v_inb_shiping_mode||''' THEN '||pkg_common_util.v_inb_shiptype_mcc||'
                                                                     WHEN '''||rates_check.matrix_type||''' in (''OF_LCL_MCC_EXP_2022'',''OF_LCL_MCC_EXP_2022_ADHOC'') THEN '||pkg_common_util.v_inb_shiptype_lcl||' 
                                              ELSE :6 END ';
                        dbms_output.put_line('Line - 2132 ::: '||rates_check.matrix_type||'-'||rates_check.shiptype_code||':'||lv_ship_type_id||'-'||rates_check.cost_type_id);
--dbms_output.put_line('lv_sql_query: '||lv_sql_query);
						EXECUTE IMMEDIATE lv_sql_query
                                USING lv_rates_seq,rates_check.matrix_type,rates_check.matrix_type,pi_message_id,rates_check.matrix_type,rates_check.matrix_type,rates_check.matrix_type,
                                   pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,lv_ship_type_id;
--dbms_output.put_line('after lv_sql_query: '||lv_sql_query);
					END IF;
               --   dbms_output.put_line('LOG 5 : ');
			--	dbms_output.put_line(' rates seq:'||sql%ROWCOUNT||'-'||pi_message_id);
				--Rates Insertion
					IF sql%ROWCOUNT=0 THEN
						lv_rates_seq:=NULL;
					END IF;

                    IF INSTR(rates_check.matrix_type, 'RAIL_2020')>0
                    THEN
                    dbms_output.put_line('update factory_id'||pi_json_message_id||','||pi_message_id);
                     EXECUTE IMMEDIATE  'update t_inb_rates t_rate
                      set t_rate.origin_factory_port_id = ( SELECT t_stg.origin_port_id from t_inb_keelvar_rate_stg t_stg where json_message_id=:1 AND message_id=:2 ),
                          t_rate.port_loading_id = ( SELECT t_stg.origin_railramp_port_id from t_inb_keelvar_rate_stg t_stg where json_message_id=:3 AND message_id=:4),
                          t_rate.discharge_port_id = ( SELECT t_stg.dest_railramp_port_id from t_inb_keelvar_rate_stg t_stg where json_message_id=:5 AND message_id=:6)
                      where t_rate.te_bid_id = ( SELECT t_stg.event_uuid||t_stg.bidder_uuid||t_stg.lot_uuid from t_inb_keelvar_rate_stg t_stg where json_message_id=:7 AND message_id=:8)'
                      USING
                      pi_json_message_id,pi_message_id,
                      pi_json_message_id,pi_message_id,
                      pi_json_message_id,pi_message_id,
                      pi_json_message_id,pi_message_id;


                    EXECUTE IMMEDIATE ' update t_inb_rates t_rate
                    set t_rate.origin_factory_country_id = (SELECT loc.country_id FROM t_location_code loc WHERE location_id = t_rate.origin_factory_port_id),
                        t_rate.origin_country_id = (SELECT loc.country_id FROM t_location_code loc WHERE location_id = t_rate.port_loading_id),
                        t_rate.discharge_country_id = (SELECT loc.country_id FROM t_location_code loc WHERE location_id = t_rate.discharge_port_id)
                    where t_rate.te_bid_id = ( SELECT t_stg.event_uuid||t_stg.bidder_uuid||t_stg.lot_uuid from t_inb_keelvar_rate_stg t_stg where json_message_id=:1 AND message_id=:2)'
                      USING
                      pi_json_message_id,pi_message_id ;
                    END IF;
                  --  dbms_output.put_line('LOG 6 : ');
				END IF;

--dbms_output.put_line('before individual check:'||lv_rates_seq);

				IF lv_rates_seq IS NOT NULL THEN

                       dbms_output.put_line('LOG 7 : ');

					IF rates_check.matrix_type IN ('OF_FCL','OF_FCL_ADHOC','OF_FCLv2','OF_FCLv2_ADHOC') AND rates_check.cost_type_id=13 THEN

                       dbms_output.put_line('LOG 8 : ');
                        --RFC 184 - rate with 0 unit rate not to be uploaded
						EXECUTE IMMEDIATE 'INSERT INTO t_inb_rates_details(rates_det_id,rates_id,unit_type,range_from,range_to,currency_id,container_type,unit_rate,
						creation_date,modification_date,last_modified_by,active_status,flat_rate,free_days,cost_type_id,weightranges)
						SELECT INB_RATES_DET_SEQ.NEXTVAL,rates_id,unit_type,range_from,range_to,currency_id,container_type,unit_rate,
						creation_date,modification_date,last_modified_by,active_status,flat_rate,free_days,cost_type_id,weightranges
						FROM
						(
						SELECT '||lv_rates_seq||' rates_id,'''||lv_unit_type||''' unit_type,NULL range_from,NULL range_to,'||rates_check.stg_currency_column||' currency_id,''20GP'' container_type,of_20GP unit_rate,SYSDATE creation_date,
						SYSDATE modification_date,'''||lv_last_modified_by||''' last_modified_by,''Y'' active_status,NULL flat_rate,NULL free_days,NULL cost_type_id,NULL weightranges
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:1 AND message_id=:2 AND '||rates_check.column_name||'=:3 AND of_20GP>0 AND status=:4 AND batch_id=:5
						UNION ALL
						SELECT '||lv_rates_seq||','''||lv_unit_type||''',NULL,NULL,'||rates_check.stg_currency_column||' currency_id,''40GP'',of_40GP,SYSDATE,SYSDATE,'''||lv_last_modified_by||''',''Y'',NULL,NULL,NULL,NULL
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:6 AND message_id=:7 AND '||rates_check.column_name||'=:8 AND of_40GP>0 AND status=:9 AND batch_id=:10
						UNION ALL
						SELECT '||lv_rates_seq||','''||lv_unit_type||''',NULL,NULL,'||rates_check.stg_currency_column||' currency_id,''40HC'',of_40HC,SYSDATE,SYSDATE,'''||lv_last_modified_by||''',''Y'',NULL,NULL,NULL,NULL
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:11 AND message_id=:12 AND '||rates_check.column_name||'=:13 AND of_40HC>0 AND status=:14 AND batch_id=:15
						UNION ALL
						SELECT '||lv_rates_seq||','''||lv_unit_type||''',NULL,NULL,'||rates_check.stg_currency_column||'  currency_id,''45HC'',of_45HC,SYSDATE,SYSDATE,'''||lv_last_modified_by||''',''Y'',NULL,NULL,NULL,NULL
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:16 AND message_id=:17 AND '||rates_check.column_name||'=:18 AND of_45HC>0 AND status=:19 AND batch_id=:20
						)'
						USING pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
							  pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
							  pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
							  pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id;

                    --RFC 184 - rate with 0 unit rate not to be uploaded
					ELSIF rates_check.matrix_type IN ('OF_FCL','OF_FCL_ADHOC','OF_FCLv2','OF_FCLv2_ADHOC') AND rates_check.cost_type_id=15 THEN
						EXECUTE IMMEDIATE 'INSERT INTO t_inb_rates_details(rates_det_id,rates_id,unit_type,range_from,range_to,currency_id,container_type,unit_rate,
						creation_date,modification_date,last_modified_by,active_status,flat_rate,free_days,cost_type_id,weightranges)
						SELECT INB_RATES_DET_SEQ.NEXTVAL,'||lv_rates_seq||' rates_id,'''||lv_unit_type||''' unit_type,NULL range_from, NULL range_to,currency_id,container_type,unit_rate,
						SYSDATE creation_date,SYSDATE modification_date,'''||lv_last_modified_by||''' last_modified_by,''Y'' active_status,NULL flat_rate,NULL free_days, NULL cost_type_id,NULL weightranges
						FROM
						(
						SELECT '||rates_check.stg_currency_column||'  currency_id,''20GP'' container_type ,dthc_20GP unit_rate
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:1 AND message_id=:2 AND '||rates_check.column_name||'=:3 AND dthc_20GP>0 AND status=:4 AND batch_id=:5
						UNION ALL
						SELECT '||rates_check.stg_currency_column||'  currency_id,''40GP'',dthc_40GP
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:6 AND message_id=:7 AND '||rates_check.column_name||'=:8 AND dthc_40GP>0 AND status=:9 AND batch_id=:10
						UNION ALL
						SELECT '||rates_check.stg_currency_column||'  currency_id,''40HC'',dthc_40HC
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:11 AND message_id=:12 AND '||rates_check.column_name||'=:13 AND dthc_40HC>0 AND status=:14 AND batch_id=:15
						UNION ALL
						SELECT '||rates_check.stg_currency_column||'  currency_id,''45HC'',dthc_45HC
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:16 AND message_id=:17 AND '||rates_check.column_name||'=:18 AND dthc_45HC>0 AND status=:19 AND batch_id=:20)'
						USING pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
							  pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
							  pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
							  pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id;

                    --RFC 184 - rate with 0 unit rate not to be uploaded
					ELSIF rates_check.matrix_type IN ('OF_FCL','OF_FCL_ADHOC','OF_FCLv2','OF_FCLv2_ADHOC') AND rates_check.cost_type_id=14 THEN
						EXECUTE IMMEDIATE 'INSERT INTO t_inb_rates_details(rates_det_id,rates_id,unit_type,range_from,range_to,currency_id,container_type,unit_rate,
						creation_date,modification_date,last_modified_by,active_status,flat_rate,free_days,cost_type_id,weightranges)
						SELECT INB_RATES_DET_SEQ.NEXTVAL,'||lv_rates_seq||' rates_id,'''||lv_unit_type||''' unit_type,NULL range_from, NULL range_to,currency_id,container_type,unit_rate,
						SYSDATE creation_date,SYSDATE modification_date,'''||lv_last_modified_by||''' last_modified_by,''Y'' active_status,NULL flat_rate,NULL free_days, NULL cost_type_id,NULL weightranges
						FROM
						(
						SELECT '||rates_check.stg_currency_column||'  currency_id,''20GP'' container_type ,ofoc_20GP_Allin unit_rate
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:1 AND message_id=:2 AND '||rates_check.column_name||'=:3 AND ofoc_20GP_Allin>0 AND status=:4 AND batch_id=:5
						UNION ALL
						SELECT '||rates_check.stg_currency_column||'  currency_id,''40GP'',ofoc_40GP_Allin
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:6 AND message_id=:7 AND '||rates_check.column_name||'=:8 AND ofoc_40GP_Allin>0 AND status=:9 AND batch_id=:10
						UNION ALL
						SELECT '||rates_check.stg_currency_column||'  currency_id,''40HC'',ofoc_40HC_Allin
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:11 AND message_id=:12 AND '||rates_check.column_name||'=:13 AND ofoc_40HC_Allin>0 AND status=:14 AND batch_id=:15
						UNION ALL
						SELECT '||rates_check.stg_currency_column||'  currency_id,''45HC'',ofoc_45HC_Allin
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:16 AND message_id=:17 AND '||rates_check.column_name||'=:18 AND ofoc_45HC_Allin>0 AND status=:19 AND batch_id=:20)'
						USING pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
							  pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
							  pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
							  pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id;

                    --RFC 184 - rate with 0 unit rate not to be uploaded
					ELSIF rates_check.matrix_type IN ('OF_FCL','OF_FCL_ADHOC','OF_FCLv2','OF_FCLv2_ADHOC') AND rates_check.cost_type_id=20 AND INSTR(rates_check.column_name,'TRUCK')>0 THEN
						EXECUTE IMMEDIATE 'INSERT INTO t_inb_rates_details(rates_det_id,rates_id,unit_type,range_from,range_to,currency_id,container_type,unit_rate,
						creation_date,modification_date,last_modified_by,active_status,flat_rate,free_days,cost_type_id,weightranges)
						SELECT INB_RATES_DET_SEQ.NEXTVAL,'||lv_rates_seq||' rates_id,'''||lv_unit_type||''' unit_type,NULL range_from, NULL range_to,currency_id,container_type,unit_rate,
						SYSDATE creation_date,SYSDATE modification_date,'''||lv_last_modified_by||''' last_modified_by,''Y'' active_status,NULL flat_rate,NULL free_days, NULL cost_type_id,NULL weightranges
						FROM
						(
						SELECT '||rates_check.stg_currency_column||'  currency_id,''20GP'' container_type,oc_20GP_truck unit_rate
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:1 AND message_id=:2 AND '||rates_check.column_name||'=:3 AND oc_20GP_truck>0 AND status=:4 AND batch_id=:5
						UNION ALL
						SELECT '||rates_check.stg_currency_column||'  currency_id,''40GP'',oc_40GP_truck
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:6 AND message_id=:7 AND '||rates_check.column_name||'=:8 AND oc_40GP_truck>0 AND status=:9 AND batch_id=:10
						UNION ALL
						SELECT '||rates_check.stg_currency_column||'  currency_id,''40HC'',oc_40HC_truck
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:11 AND message_id=:12 AND '||rates_check.column_name||'=:13 AND oc_40HC_truck>0 AND status=:14 AND batch_id=:15
						UNION ALL
						SELECT '||rates_check.stg_currency_column||'  currency_id,''45HC'',oc_45HC_truck
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:16 AND message_id=:17 AND '||rates_check.column_name||'=:18 AND oc_45HC_truck>0 AND status=:19 AND batch_id=:20)'
						USING pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
							  pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
							  pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
							  pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id;

                    --RFC 184 - rate with 0 unit rate not to be uploaded
					ELSIF rates_check.matrix_type IN ('OF_FCL','OF_FCL_ADHOC','OF_FCLv2','OF_FCLv2_ADHOC') AND rates_check.cost_type_id=20 AND INSTR(rates_check.column_name,'RAIL')>0 THEN
						EXECUTE IMMEDIATE 'INSERT INTO t_inb_rates_details(rates_det_id,rates_id,unit_type,range_from,range_to,currency_id,container_type,unit_rate,
						creation_date,modification_date,last_modified_by,active_status,flat_rate,free_days,cost_type_id,weightranges)
						SELECT INB_RATES_DET_SEQ.NEXTVAL,'||lv_rates_seq||' rates_id,'''||lv_unit_type||''' unit_type,NULL range_from, NULL range_to,currency_id,container_type,unit_rate,
						SYSDATE creation_date,SYSDATE modification_date,'''||lv_last_modified_by||''' last_modified_by,''Y'' active_status,NULL flat_rate,NULL free_days, NULL cost_type_id,NULL weightranges
						FROM
						(
						SELECT '||rates_check.stg_currency_column||'  currency_id,''20GP'' container_type,oc_20GP_rail unit_rate
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:1 AND message_id=:2 AND '||rates_check.column_name||'=:3 AND oc_20GP_rail>0 AND status=:4 AND batch_id=:5
						UNION ALL
						SELECT '||rates_check.stg_currency_column||'  currency_id,''40GP'',oc_40GP_rail
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:6 AND message_id=:7 AND '||rates_check.column_name||'=:8 AND oc_40GP_rail>0  AND status=:9 AND batch_id=:10
						UNION ALL
						SELECT '||rates_check.stg_currency_column||'  currency_id,''40HC'',oc_40HC_rail
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:11 AND message_id=:12 AND '||rates_check.column_name||'=:13 AND oc_40HC_rail>0 AND status=:14 AND batch_id=:15
						UNION ALL
						SELECT '||rates_check.stg_currency_column||'  currency_id,''45HC'',oc_45HC_rail
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:16 AND message_id=:17 AND '||rates_check.column_name||'=:18 AND oc_45HC_rail>0 AND status=:19 AND batch_id=:20)'
						USING pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
							  pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
							  pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
							  pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id;

					--RFC 184 - rate with 0 unit rate not to be uploaded
                    ELSIF rates_check.matrix_type in ('OF_FCL_Origin','OF_FCL_Origin_ADHOC') AND rates_check.cost_type_id=9  THEN
						EXECUTE IMMEDIATE 'INSERT INTO t_inb_rates_details(rates_det_id,rates_id,unit_type,range_from,range_to,currency_id,container_type,unit_rate,
						creation_date,modification_date,last_modified_by,active_status,flat_rate,free_days,cost_type_id,weightranges)
						SELECT INB_RATES_DET_SEQ.NEXTVAL,'||lv_rates_seq||' rates_id,'''||lv_unit_type||''' unit_type,NULL range_from, NULL range_to,currency_id,container_type,unit_rate,
						SYSDATE creation_date,SYSDATE modification_date,'''||lv_last_modified_by||''' last_modified_by,''Y'' active_status,NULL flat_rate,NULL free_days, NULL cost_type_id,NULL weightranges
						FROM
						(
						SELECT '||rates_check.stg_currency_column||'  currency_id,''20GP'' container_type,of_orig_cost_1008 unit_rate
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:1 AND message_id=:2 AND '||rates_check.column_name||'=:3 AND of_orig_cost_1008>0 AND status=:4 AND batch_id=:5
						UNION ALL
						SELECT '||rates_check.stg_currency_column||'  currency_id,''40GP'',of_orig_cost_1008
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:6 AND message_id=:7 AND '||rates_check.column_name||'=:8 AND of_orig_cost_1008>0 AND status=:9 AND batch_id=:10
						UNION ALL
						SELECT '||rates_check.stg_currency_column||'  currency_id,''40HC'',of_orig_cost_1008
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:11 AND message_id=:12 AND '||rates_check.column_name||'=:13 AND of_orig_cost_1008>0 AND status=:14 AND batch_id=:15
						UNION ALL
						SELECT '||rates_check.stg_currency_column||'  currency_id,''45HC'',of_orig_cost_1008
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:16 AND message_id=:17 AND '||rates_check.column_name||'=:18 AND of_orig_cost_1008>0 AND status=:19 AND batch_id=:20
						)'
						USING pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
							  pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
							  pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
							  pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id;

					--RFC 184 - rate with 0 unit rate not to be uploaded
                    ELSIF rates_check.matrix_type in ('OF_FCL_Origin','OF_FCL_Origin_ADHOC') AND rates_check.cost_type_id=139  THEN
						EXECUTE IMMEDIATE 'INSERT INTO t_inb_rates_details(rates_det_id,rates_id,unit_type,range_from,range_to,currency_id,container_type,unit_rate,
						creation_date,modification_date,last_modified_by,active_status,flat_rate,free_days,cost_type_id,weightranges)
						SELECT INB_RATES_DET_SEQ.NEXTVAL,'||lv_rates_seq||' rates_id,'''||lv_unit_type||''' unit_type,NULL range_from, NULL range_to,currency_id,container_type,unit_rate,
						SYSDATE creation_date,SYSDATE modification_date,'''||lv_last_modified_by||''' last_modified_by,''Y'' active_status,NULL flat_rate,NULL free_days, NULL cost_type_id,NULL weightranges
						FROM
						(
						SELECT '||rates_check.stg_currency_column||'  currency_id,''20GP'' container_type,of_orig_cost_1063 unit_rate
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:1 AND message_id=:2 AND '||rates_check.column_name||'=:3 AND of_orig_cost_1063>0 AND status=:4 AND batch_id=:5
						UNION ALL
						SELECT '||rates_check.stg_currency_column||'  currency_id,''40GP'',of_orig_cost_1063
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:6 AND message_id=:7 AND '||rates_check.column_name||'=:8 AND of_orig_cost_1063>0 AND status=:9 AND batch_id=:10
						UNION ALL
						SELECT '||rates_check.stg_currency_column||'  currency_id,''40HC'',of_orig_cost_1063
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:11 AND message_id=:12 AND '||rates_check.column_name||'=:13 AND of_orig_cost_1063>0 AND status=:14 AND batch_id=:15
						UNION ALL
						SELECT '||rates_check.stg_currency_column||'  currency_id,''45HC'',of_orig_cost_1063
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:16 AND message_id=:17 AND '||rates_check.column_name||'=:18 AND of_orig_cost_1063>0 AND status=:19 AND batch_id=:20
						)'
						USING pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
							  pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
							  pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
							  pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id;

                    --RFC 184 - rate with 0 unit rate not to be uploaded
					ELSIF rates_check.matrix_type in ('OF_FCL_Exp','OF_FCL_Exp_ADHOC') AND rates_check.cost_type_id=41  THEN
						EXECUTE IMMEDIATE 'INSERT INTO t_inb_rates_details(rates_det_id,rates_id,unit_type,range_from,range_to,currency_id,container_type,unit_rate,
						creation_date,modification_date,last_modified_by,active_status,flat_rate,free_days,cost_type_id,weightranges)
						SELECT INB_RATES_DET_SEQ.NEXTVAL,'||lv_rates_seq||' rates_id,'''||lv_unit_type||''' unit_type,NULL range_from, NULL range_to,currency_id,container_type,unit_rate,
						SYSDATE creation_date,SYSDATE modification_date,'''||lv_last_modified_by||''' last_modified_by,''Y'' active_status,NULL flat_rate,NULL free_days, NULL cost_type_id,NULL weightranges
						FROM
						(
						SELECT '||rates_check.stg_currency_column||'  currency_id,''20GP'' container_type,of_cost_1041 unit_rate
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:1 AND message_id=:2 AND '||rates_check.column_name||'=:3 AND of_cost_1041>0 AND status=:4 AND batch_id=:5
						UNION ALL
						SELECT '||rates_check.stg_currency_column||'  currency_id,''40GP'',of_cost_1041
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:6 AND message_id=:7 AND '||rates_check.column_name||'=:8 AND of_cost_1041>0 AND status=:9 AND batch_id=:10
						UNION ALL
						SELECT '||rates_check.stg_currency_column||'  currency_id,''40HC'',of_cost_1041
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:11 AND message_id=:12 AND '||rates_check.column_name||'=:13 AND of_cost_1041>0 AND status=:14 AND batch_id=:15
						UNION ALL
						SELECT '||rates_check.stg_currency_column||'  currency_id,''45HC'',of_cost_1041
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:16 AND message_id=:17 AND '||rates_check.column_name||'=:18 AND of_cost_1041>0 AND status=:19 AND batch_id=:20
						)'
						USING pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
							  pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
							  pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
							  pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id;

					--RFC 184 - rate with 0 unit rate not to be uploaded
                    ELSIF rates_check.matrix_type in ('OF_FCL_Exp','OF_FCL_Exp_ADHOC') AND rates_check.cost_type_id=48  THEN
						EXECUTE IMMEDIATE 'INSERT INTO t_inb_rates_details(rates_det_id,rates_id,unit_type,range_from,range_to,currency_id,container_type,unit_rate,
						creation_date,modification_date,last_modified_by,active_status,flat_rate,free_days,cost_type_id,weightranges)
						SELECT INB_RATES_DET_SEQ.NEXTVAL,'||lv_rates_seq||' rates_id,'''||lv_unit_type||''' unit_type,NULL range_from, NULL range_to,currency_id,container_type,unit_rate,
						SYSDATE creation_date,SYSDATE modification_date,'''||lv_last_modified_by||''' last_modified_by,''Y'' active_status,NULL flat_rate,NULL free_days, NULL cost_type_id,NULL weightranges
						FROM
						(
						SELECT '||rates_check.stg_currency_column||'  currency_id,''20GP'' container_type,of_cost_1048 unit_rate
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:1 AND message_id=:2 AND '||rates_check.column_name||'=:3 AND of_cost_1048>0 AND status=:4 AND batch_id=:5
						UNION ALL
						SELECT '||rates_check.stg_currency_column||'  currency_id,''40GP'',of_cost_1048
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:6 AND message_id=:7 AND '||rates_check.column_name||'=:8 AND of_cost_1048>0 AND status=:9 AND batch_id=:10
						UNION ALL
						SELECT '||rates_check.stg_currency_column||'  currency_id,''40HC'',of_cost_1048
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:11 AND message_id=:12 AND '||rates_check.column_name||'=:13 AND of_cost_1048>0 AND status=:14 AND batch_id=:15
						UNION ALL
						SELECT '||rates_check.stg_currency_column||'  currency_id,''45HC'',of_cost_1048
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:16 AND message_id=:17 AND '||rates_check.column_name||'=:18 AND of_cost_1048>0 AND status=:19 AND batch_id=:20
						)'
						USING pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
							  pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
							  pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
							  pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id;

					--RFC 184 - rate with 0 unit rate not to be uploaded
                    ELSIF rates_check.matrix_type in ('OF_FCL_Origin','OF_FCL_Origin_ADHOC') AND rates_check.cost_type_id=1  THEN
						EXECUTE IMMEDIATE 'INSERT INTO t_inb_rates_details(rates_det_id,rates_id,unit_type,range_from,range_to,currency_id,container_type,unit_rate,
						creation_date,modification_date,last_modified_by,active_status,flat_rate,free_days,cost_type_id,weightranges)
						SELECT INB_RATES_DET_SEQ.NEXTVAL,'||lv_rates_seq||' rates_id,'''||lv_unit_type||''' unit_type,NULL range_from, NULL range_to,currency_id,container_type,unit_rate,
						SYSDATE creation_date,SYSDATE modification_date,'''||lv_last_modified_by||''' last_modified_by,''Y'' active_status,NULL flat_rate,NULL free_days, NULL cost_type_id,NULL weightranges
						FROM
						(
						SELECT '||rates_check.stg_currency_column||'  currency_id,''20GP'' container_type ,of_orig_20DC_1000 unit_rate
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:1 AND message_id=:2 AND '||rates_check.column_name||'=:3 AND of_orig_20DC_1000 >0 AND status=:4 AND batch_id=:5
						UNION ALL
						SELECT '||rates_check.stg_currency_column||'  currency_id,''40GP'',of_orig_40DC_1000
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:6 AND message_id=:7 AND '||rates_check.column_name||'=:8 AND of_orig_40DC_1000 >0 AND status=:9 AND batch_id=:10
						UNION ALL
						SELECT '||rates_check.stg_currency_column||'  currency_id,''40HC'',of_orig_40HC_1000
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:11 AND message_id=:12 AND '||rates_check.column_name||'=:13 AND of_orig_40HC_1000 >0 AND status=:14 AND batch_id=:15
						UNION ALL
						SELECT '||rates_check.stg_currency_column||'  currency_id,''45HC'',of_orig_45HC_1000
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:16 AND message_id=:17 AND '||rates_check.column_name||'=:18 AND of_orig_45HC_1000 >0 AND status=:19 AND batch_id=:20
						)'
						USING pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
							  pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
							  pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
							  pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id;

                    --RFC 184 - rate with 0 unit rate not to be uploaded
					ELSIF rates_check.matrix_type in ('OF_MCC','OF_MCC_ADHOC') AND rates_check.cost_type_id=28  THEN
						EXECUTE IMMEDIATE 'INSERT INTO t_inb_rates_details(rates_det_id,rates_id,unit_type,range_from,range_to,currency_id,container_type,unit_rate,
						creation_date,modification_date,last_modified_by,active_status,flat_rate,free_days,cost_type_id,weightranges)
						SELECT INB_RATES_DET_SEQ.NEXTVAL,'||lv_rates_seq||' rates_id,'''||lv_unit_type||''' unit_type,NULL range_from,NULL range_to,currency_id,container_type,unit_rate,
						SYSDATE creation_date,SYSDATE modification_date,'''||lv_last_modified_by||''' last_modified_by,''Y'' active_status,NULL flat_rate,NULL free_days,NULL cost_type_id,NULL weightranges
						FROM
						(
						SELECT '||rates_check.stg_currency_column||' currency_id,''20GP'' container_type,of_cost_20DC_1028 unit_rate
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:1 AND message_id=:2 AND '||rates_check.column_name||'=:3 AND of_cost_20DC_1028>0 AND status=:4 AND batch_id=:5
						UNION ALL
						SELECT '||rates_check.stg_currency_column||' currency_id,''40GP'',of_cost_40DC_1028
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:6 AND message_id=:7 AND '||rates_check.column_name||'=:8 AND of_cost_40DC_1028>0 AND status=:9 AND batch_id=:10
						UNION ALL
						SELECT '||rates_check.stg_currency_column||' currency_id,''40HC'',of_cost_40HC_1028
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:11 AND message_id=:12 AND '||rates_check.column_name||'=:13 AND of_cost_40HC_1028>0 AND status=:14 AND batch_id=:15
						UNION ALL
						SELECT '||rates_check.stg_currency_column||' currency_id,''45HC'',of_cost_45HC_1028
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:16 AND message_id=:17 AND '||rates_check.column_name||'=:18 AND of_cost_45HC_1028>0 AND status=:19 AND batch_id=:20
						)'
						USING pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
							  pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
							  pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
							  pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id;

                    --RFC 184 - rate with 0 unit rate not to be uploaded
					ELSIF rates_check.matrix_type in ('OF_MCC','OF_MCC_ADHOC') AND rates_check.cost_type_id=29  THEN
						EXECUTE IMMEDIATE 'INSERT INTO t_inb_rates_details(rates_det_id,rates_id,unit_type,range_from,range_to,currency_id,container_type,unit_rate,
						creation_date,modification_date,last_modified_by,active_status,flat_rate,free_days,cost_type_id,weightranges)
						SELECT INB_RATES_DET_SEQ.NEXTVAL,'||lv_rates_seq||' rates_id ,'''||lv_unit_type||''' unit_type,NULL  range_from,NULL range_to,currency_id,container_type,unit_rate,
						SYSDATE creation_date,SYSDATE modification_date,'''||lv_last_modified_by||''' last_modified_by,''Y'' active_status,NULL  flat_rate,NULL  free_days,NULL cost_type_id,NULL weightranges
						FROM
						(
						SELECT '||rates_check.stg_currency_column||' currency_id,''20GP'' container_type,of_cost_20DC_1029 unit_rate
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:1 AND message_id=:2 AND '||rates_check.column_name||'=:3 AND of_cost_20DC_1029>0 AND status=:4 AND batch_id=:5
						UNION ALL
						SELECT '||rates_check.stg_currency_column||' currency_id,''40GP'',of_cost_40DC_1029
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:6 AND message_id=:7 AND '||rates_check.column_name||'=:8 AND of_cost_40DC_1029>0 AND status=:9 AND batch_id=:10
						UNION ALL
						SELECT '||rates_check.stg_currency_column||' currency_id,''40HC'',of_cost_40HC_1029
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:11 AND message_id=:12 AND '||rates_check.column_name||'=:13 AND of_cost_40HC_1029> 0 AND status=:14 AND batch_id=:15
						UNION ALL
						SELECT '||rates_check.stg_currency_column||' currency_id,''45HC'',of_cost_45HC_1029
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:16 AND message_id=:17 AND '||rates_check.column_name||'=:18 AND of_cost_45HC_1029>0 AND status=:19 AND batch_id=:20
						)'
						USING pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
							  pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
							  pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
							  pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id;

                    --RFC 184 - rate with 0 unit rate not to be uploaded
					ELSIF rates_check.matrix_type in ('OF_MCC','OF_MCC_ADHOC') AND rates_check.cost_type_id=30  THEN
						EXECUTE IMMEDIATE 'INSERT INTO t_inb_rates_details(rates_det_id,rates_id,unit_type,range_from,range_to,currency_id,container_type,unit_rate,
						creation_date,modification_date,last_modified_by,active_status,flat_rate,free_days,cost_type_id,weightranges)
						SELECT INB_RATES_DET_SEQ.NEXTVAL,'||lv_rates_seq||' rates_id,'''||lv_unit_type||''' unit_type,NULL range_from,NULL range_to,currency_id,container_type,unit_rate,
						SYSDATE creation_date,SYSDATE modification_date,'''||lv_last_modified_by||''' last_modified_by,''Y'' active_status,NULL flat_rate,NULL free_days,NULL cost_type_id,NULL weightranges
						FROM
						(
						SELECT '||rates_check.stg_currency_column||' currency_id,''20GP'' container_type,of_cost_20DC_1030 unit_rate
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:1 AND message_id=:2 AND '||rates_check.column_name||'=:3 AND of_cost_20DC_1030>0 AND status=:4 AND batch_id=:5
						UNION ALL
						SELECT '||rates_check.stg_currency_column||' currency_id,''40GP'',of_cost_40DC_1030
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:6 AND message_id=:7 AND '||rates_check.column_name||'=:8 AND of_cost_40DC_1030>0 AND status=:9 AND batch_id=:10
						UNION ALL
						SELECT '||rates_check.stg_currency_column||' currency_id,''40HC'',of_cost_40HC_1030
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:11 AND message_id=:12 AND '||rates_check.column_name||'=:13 AND of_cost_40HC_1030>0 AND status=:14 AND batch_id=:15
						UNION ALL
						SELECT '||rates_check.stg_currency_column||' currency_id,''45HC'',of_cost_45HC_1030
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:16 AND message_id=:17 AND '||rates_check.column_name||'=:18 AND of_cost_45HC_1030>0 AND status=:19 AND batch_id=:20
						)'
						USING pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
							  pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
							  pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
							  pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id;

                    --RFC 184 - rate with 0 unit rate not to be uploaded
					ELSIF rates_check.matrix_type IN ('OF_FCL_LCL_Origin3','OF_FCLv2','OF_FCLv2_ADHOC') AND rates_check.cost_type_id=2  THEN
						EXECUTE IMMEDIATE 'INSERT INTO t_inb_rates_details(rates_det_id,rates_id,unit_type,range_from,range_to,currency_id,container_type,unit_rate,
						creation_date,modification_date,last_modified_by,active_status,flat_rate,free_days,cost_type_id,weightranges)
						SELECT INB_RATES_DET_SEQ.NEXTVAL,'||lv_rates_seq||' rates_id,'''||lv_unit_type||''' unit_type,NULL range_from,NULL range_to,currency_id,container_type,unit_rate,
						SYSDATE creation_date,SYSDATE modification_date,'''||lv_last_modified_by||''' last_modified_by,''Y'' active_status,NULL flat_rate,NULL free_days,NULL cost_type_id,NULL weightranges
						FROM
						(
						SELECT '||rates_check.stg_currency_column||' currency_id,''20GP'' container_type,of_orig_20GP_1009 unit_rate
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:1 AND message_id=:2 AND '||rates_check.column_name||'=:3 AND of_orig_20GP_1009>0  AND status=:4 AND batch_id=:5
						UNION ALL
						SELECT '||rates_check.stg_currency_column||' currency_id,''40GP'',of_orig_40GP_1009
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:6 AND message_id=:7 AND '||rates_check.column_name||'=:8 AND of_orig_40GP_1009>0 AND status=:9 AND batch_id=:10
						UNION ALL
						SELECT '||rates_check.stg_currency_column||' currency_id,''40HC'',of_orig_40HC_1009
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:11 AND message_id=:12 AND '||rates_check.column_name||'=:13 AND of_orig_40HC_1009>0 AND status=:14 AND batch_id=:15
						UNION ALL
						SELECT '||rates_check.stg_currency_column||' currency_id,''45HC'',of_orig_45HC_1009
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:16 AND message_id=:17 AND '||rates_check.column_name||'=:18 AND of_orig_45HC_1009>0 AND status=:19 AND batch_id=:20
						)'
						USING pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
							  pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
							  pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
							  pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id;

					ELSIF rates_check.matrix_type='OF_FCL_LCL_Origin3' AND rates_check.cost_type_id=2  THEN
						EXECUTE IMMEDIATE 'INSERT INTO t_inb_rates_details(rates_det_id,rates_id,unit_type,range_from,range_to,currency_id,container_type,unit_rate,
						creation_date,modification_date,last_modified_by,active_status,flat_rate,free_days,cost_type_id,weightranges)
						SELECT INB_RATES_DET_SEQ.NEXTVAL,'||lv_rates_seq||' rates_id ,'''||lv_unit_type||''' unit_type,NULL range_from,NULL range_to,currency_id,container_type,unit_rate,
						SYSDATE creation_date,SYSDATE modification_date,'''||lv_last_modified_by||''' last_modified_by,''Y'' active_status,NULL flat_rate,NULL free_days,NULL cost_type_id,NULL weightranges
						FROM
						(
						SELECT '||rates_check.stg_currency_column||' currency_id,''20GP'' container_type,of_orig_20GP_1009
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:1 AND message_id=:2 AND '||rates_check.column_name||'=:3 AND of_orig_20GP_1009 IS NOT NULL AND status=:4 AND batch_id=:5
						UNION ALL
						SELECT '||rates_check.stg_currency_column||' currency_id,''40GP'',of_orig_40GP_1009
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:6 AND message_id=:7 AND '||rates_check.column_name||'=:8 AND of_orig_40GP_1009 IS NOT NULL AND status=:9 AND batch_id=:10
						UNION ALL
						SELECT '||rates_check.stg_currency_column||' currency_id,''40HC'',of_orig_40HC_1009
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:11 AND message_id=:12 AND '||rates_check.column_name||'=:13 AND of_orig_40HC_1009 IS NOT NULL AND status=:14 AND batch_id=:15
						UNION ALL
						SELECT '||rates_check.stg_currency_column||' currency_id,''45HC'',of_orig_45HC_1009
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:16 AND message_id=:17 AND '||rates_check.column_name||'=:18 AND of_orig_45HC_1009 IS NOT NULL AND status=:19 AND batch_id=:20
						)'
						USING pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
							  pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
							  pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
							  pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id;

					/*ELSIF rates_check.matrix_type in ('OF_MCC','OF_MCC_ADHOC') AND rates_check.cost_type_id=27  THEN

						EXECUTE IMMEDIATE 'INSERT INTO t_inb_rates_details(rates_det_id,rates_id,unit_type,range_from,range_to,currency_id,container_type,unit_rate,
						creation_date,modification_date,last_modified_by,active_status,flat_rate,free_days,cost_type_id,weightranges)
						SELECT INB_RATES_DET_SEQ.NEXTVAL,'||lv_rates_seq||' rates_id,'''||lv_unit_type||''' unit_type,range_from,range_to,currency_id,container_type,unit_rate,
						SYSDATE creation_date,SYSDATE modification_date,'''||lv_last_modified_by||''' last_modified_by,''Y'' active_status,NULL flat_rate,NULL free_days,NULL cost_type_id, NULL weightranges
						FROM
						(
						SELECT of_freedays_1027+1 range_from,9999 range_to,'||rates_check.stg_currency_column||'  currency_id,NULL container_type,of_cost_1027 unit_rate
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:1 AND message_id=:2 AND '||rates_check.column_name||'=:3 AND of_cost_1027 IS NOT NULL AND status=:4 AND batch_id=:5
						UNION ALL
						SELECT 0,of_freedays_1027,'||rates_check.stg_currency_column||'  currency_id,NULL,0
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:6 AND message_id=:7 AND '||rates_check.column_name||'=:8 AND of_cost_1027 IS NOT NULL AND status=:9 AND batch_id=:10
						)'
						USING pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
							  pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id;*/

					--RFC 184 - rate with 0 unit rate not to be uploaded
                    ELSIF rates_check.matrix_type in ('OF_LCL_Origin2','OF_LCL_Origin2_ADHOC') AND rates_check.cost_type_id=12  THEN

						EXECUTE IMMEDIATE 'INSERT INTO t_inb_rates_details(rates_det_id,rates_id,unit_type,range_from,range_to,currency_id,container_type,unit_rate,
						creation_date,modification_date,last_modified_by,active_status,flat_rate,free_days,cost_type_id,weightranges)
						SELECT INB_RATES_DET_SEQ.NEXTVAL,'||lv_rates_seq||' rates_id,'''||lv_unit_type||''' unit_type,range_from,range_to,currency_id,container_type,unit_rate,
						SYSDATE creation_date,SYSDATE modification_date,'''||lv_last_modified_by||''' last_modified_by,''Y'' active_status,NULL flat_rate,NULL free_days,NULL cost_type_id, NULL weightranges
						FROM
						(
						SELECT of_orig_freedays_1012+1 range_from,9999 range_to,'||rates_check.stg_currency_column||' currency_id,NULL container_type,of_orig_cost_1012 unit_rate
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:1 AND message_id=:2 AND '||rates_check.column_name||'=:3 AND COST_TYPE_ID_12 IS NOT NULL AND status=:4 AND batch_id=:5 AND of_orig_cost_1012>0
						UNION ALL
						SELECT 0,of_orig_freedays_1012,'||rates_check.stg_currency_column||' currency_id,NULL,0
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:6 AND message_id=:7 AND '||rates_check.column_name||'=:8 AND COST_TYPE_ID_12 IS NOT NULL AND status=:9 AND batch_id=:10
						)'
						USING pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
							  pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id;

                    --RFC 184 - rate with 0 unit rate not to be uploaded
					ELSIF rates_check.matrix_type in ('OF_MCC','OF_MCC_ADHOC') AND rates_check.cost_type_id=27  THEN

						EXECUTE IMMEDIATE 'INSERT INTO t_inb_rates_details(rates_det_id,rates_id,unit_type,range_from,range_to,currency_id,container_type,unit_rate,
						creation_date,modification_date,last_modified_by,active_status,flat_rate,free_days,cost_type_id,weightranges)
						SELECT INB_RATES_DET_SEQ.NEXTVAL,'||lv_rates_seq||' rates_id,'''||lv_unit_type||''' unit_type,range_from,range_to,currency_id,container_type,unit_rate,
						SYSDATE creation_date,SYSDATE modification_date,'''||lv_last_modified_by||''' last_modified_by,''Y'' active_status,NULL flat_rate,NULL free_days,NULL cost_type_id,NULL weightranges
						FROM
						(
						SELECT of_freedays_1027+1 range_from,9999 range_to,'||rates_check.stg_currency_column||' currency_id,NULL container_type,of_cost_1027 unit_rate
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:1 AND message_id=:2 AND '||rates_check.column_name||'=:3 AND of_cost_1027>0 AND status=:4 AND batch_id=:5
						UNION ALL
						SELECT 0,of_freedays_1027,'||rates_check.stg_currency_column||' currency_id,NULL,0
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:6 AND message_id=:7 AND '||rates_check.column_name||'=:8 AND of_cost_1027>0 AND status=:9 AND batch_id=:10)'
						USING pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
							  pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id;

                     --CR 89
                     --RFC 184 - rate with 0 unit rate not to be uploaded
                     ELSIF rates_check.matrix_type in ('OF_LCL','OF_LCL_ADHOC') AND rates_check.cost_type_id=18  THEN

						EXECUTE IMMEDIATE 'INSERT INTO t_inb_rates_details(rates_det_id,rates_id,unit_type,range_from,range_to,currency_id,container_type,unit_rate,
						creation_date,modification_date,last_modified_by,active_status,flat_rate,free_days,cost_type_id,weightranges)
						SELECT INB_RATES_DET_SEQ.NEXTVAL,'||lv_rates_seq||' rates_id,'''||lv_unit_type||''' unit_type,range_from,range_to,currency_id,container_type,unit_rate,
						SYSDATE creation_date,SYSDATE modification_date,'''||lv_last_modified_by||''' last_modified_by,''Y'' active_status,NULL flat_rate,NULL free_days,NULL cost_type_id, NULL weightranges
						FROM
						(
						SELECT of_freedays_1023+1 range_from,9999 range_to,'||rates_check.stg_currency_column||' currency_id,NULL container_type,OF_COST_1023 unit_rate
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:1 AND message_id=:2 AND '||rates_check.column_name||'=:3 AND COST_TYPE_ID_18 IS NOT NULL AND status=:4 AND batch_id=:5 AND OF_COST_1023>0
						UNION ALL
						SELECT 0,of_freedays_1023,'||rates_check.stg_currency_column||' currency_id,NULL,0
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:6 AND message_id=:7 AND '||rates_check.column_name||'=:8 AND COST_TYPE_ID_18 IS NOT NULL AND status=:9 AND batch_id=:10
						)'
						USING pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
							  pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id;

					--As per mail from Ashish about CR 111, LCL On carriage has min value that should be inserted in Flat rate column
                    --RFC 184 - rate with 0 unit rate not to be uploaded
					ELSIF rates_check.matrix_type in ('OF_LCL','OF_LCL_ADHOC') AND rates_check.cost_type_id=20  THEN
						EXECUTE IMMEDIATE 'INSERT INTO t_inb_rates_details(rates_det_id,rates_id,unit_type,range_from,range_to,currency_id,container_type,unit_rate,
						creation_date,modification_date,last_modified_by,active_status,flat_rate,free_days,cost_type_id,weightranges)
						SELECT INB_RATES_DET_SEQ.NEXTVAL,'||lv_rates_seq||' rates_id ,'''||lv_unit_type||''' unit_type,range_from,range_to,currency_id,container_type,unit_rate,
						SYSDATE creation_date,SYSDATE modification_date,'''||lv_last_modified_by||''' last_modified_by,''Y'' active_status,flat_rate flat_rate,NULL free_days,NULL cost_type_id,NULL weightranges
						FROM (
						SELECT 0 range_from,1.5 range_to,'||rates_check.stg_currency_column||' currency_id,NULL container_type,of_cost_range1_1025 unit_rate,of_costmin_1025 flat_rate
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:6 AND message_id=:7 AND '||rates_check.column_name||'=:8 AND of_cost_range1_1025>0 AND status=:9 AND batch_id=:10
						UNION ALL
						SELECT 1.5,3,'||rates_check.stg_currency_column||' currency_id,NULL,of_cost_range2_1025,of_costmin_1025
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:11 AND message_id=:12 AND '||rates_check.column_name||'=:13 AND of_cost_range2_1025>0 AND status=:14 AND batch_id=:15
						UNION ALL
						SELECT 3,4.5,'||rates_check.stg_currency_column||' currency_id,NULL,of_cost_range3_1025,of_costmin_1025
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:16 AND message_id=:17 AND '||rates_check.column_name||'=:18 AND of_cost_range3_1025>0 AND status=:19 AND batch_id=:20
						UNION ALL
						SELECT 4.5,6.1,'||rates_check.stg_currency_column||' currency_id,NULL,of_cost_range4_1025,of_costmin_1025
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:21 AND message_id=:22 AND '||rates_check.column_name||'=:23 AND of_cost_range4_1025>0 AND status=:34 AND batch_id=:25
						UNION ALL
						SELECT 6.1,7.6,'||rates_check.stg_currency_column||' currency_id,NULL,of_cost_range5_1025,of_costmin_1025
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:26 AND message_id=:27 AND '||rates_check.column_name||'=:28 AND of_cost_range5_1025>0 AND status=:29 AND batch_id=:30
						UNION ALL
						SELECT 7.6,9.1,'||rates_check.stg_currency_column||' currency_id,NULL,of_cost_range6_1025,of_costmin_1025
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:31 AND message_id=:32 AND '||rates_check.column_name||'=:33 AND of_cost_range6_1025>0 AND status=:34 AND batch_id=:35
						UNION ALL
						SELECT 9.1,10.6,'||rates_check.stg_currency_column||' currency_id,NULL,of_cost_range7_1025,of_costmin_1025
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:36 AND message_id=:37 AND '||rates_check.column_name||'=:38 AND of_cost_range7_1025>0 AND status=:39 AND batch_id=:40
						UNION ALL
						SELECT 10.6,12.1,'||rates_check.stg_currency_column||' currency_id,NULL,of_cost_range8_1025,of_costmin_1025
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:41 AND message_id=:42 AND '||rates_check.column_name||'=:43 AND of_cost_range8_1025>0 AND status=:44 AND batch_id=:45
						UNION ALL
						SELECT 12.1,20,'||rates_check.stg_currency_column||' currency_id,NULL,of_cost_range9_1025,of_costmin_1025
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:46 AND message_id=:47 AND '||rates_check.column_name||'=:48 AND of_cost_range9_1025>0 AND status=:49 AND batch_id=:50)
						'
						USING pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
							  pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
							  pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
							  pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
							  pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
							  pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
							  pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
							  pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
							  pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id
							  ;

				ELSIF rates_check.matrix_type in ('OF_FCL_DnD','OF_FCL_DnD_ADHOC') AND rates_check.cost_type_id=23  THEN
                --dbms_output.put_line('Inserting data into t_inb_rates_details');
						EXECUTE IMMEDIATE 'INSERT INTO t_inb_rates_details(rates_det_id,rates_id,unit_type,range_from,range_to,currency_id,container_type,unit_rate,
						creation_date,modification_date,last_modified_by,active_status,flat_rate,free_days,cost_type_id,weightranges)
						SELECT INB_RATES_DET_SEQ.NEXTVAL,'||lv_rates_seq||' rates_id , unit_type,range_from,range_to,currency_id,container_type,unit_rate,
						SYSDATE creation_date,SYSDATE modification_date,'''||lv_last_modified_by||''' last_modified_by,''Y'' active_status,NULL flat_rate,NULL free_days,NULL cost_type_id,NULL weightranges
						FROM
						(
						SELECT '||rates_check.stg_currency_column||' currency_id,''20GP'' container_type,dnd_dem_20gp_1020 unit_rate,dnd_dem_from_1020 range_from,dnd_dem_to_1020 range_to,''Demurrage'' unit_type
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:1 AND dd_group_id=:2 AND '||rates_check.column_name||'=:3 AND dnd_dem_20gp_1020 IS NOT NULL AND status=:4 AND batch_id=:5
						UNION ALL
						SELECT '||rates_check.stg_currency_column||' currency_id,''40GP'',dnd_dem_40gp_1020,dnd_dem_from_1020 range_from,dnd_dem_to_1020 range_to,''Demurrage'' unit_type
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:6 AND dd_group_id=:7 AND '||rates_check.column_name||'=:8 AND dnd_dem_40gp_1020 IS NOT NULL AND status=:9 AND batch_id=:10
						UNION ALL
						SELECT '||rates_check.stg_currency_column||' currency_id,''40HC'',dnd_dem_40hc_1020,dnd_dem_from_1020 range_from,dnd_dem_to_1020 range_to,''Demurrage'' unit_type
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:11 AND dd_group_id=:12 AND '||rates_check.column_name||'=:13 AND dnd_dem_40hc_1020 IS NOT NULL AND status=:14 AND batch_id=:15
						UNION ALL
						SELECT '||rates_check.stg_currency_column||' currency_id,''45HC'',dnd_dem_45hc_1020,dnd_dem_from_1020 range_from,dnd_dem_to_1020 range_to,''Demurrage'' unit_type
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:16 AND dd_group_id=:17 AND '||rates_check.column_name||'=:18 AND dnd_dem_45hc_1020 IS NOT NULL AND status=:19 AND batch_id=:20
						UNION ALL
						SELECT '||rates_check.stg_currency_column||' currency_id,''20GP'' container_type,dnd_det_20gp_1021,dnd_det_from_1021 range_from,dnd_det_to_1021 range_to,''Detention'' unit_type
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:21 AND dd_group_id=:22 AND '||rates_check.column_name||'=:23 AND dnd_det_20gp_1021 IS NOT NULL AND status=:24 AND batch_id=:25
						UNION ALL
						SELECT '||rates_check.stg_currency_column||' currency_id,''40GP'',dnd_det_40gp_1021,dnd_det_from_1021 range_from,dnd_det_to_1021 range_to,''Detention'' unit_type
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:26 AND dd_group_id=:27 AND '||rates_check.column_name||'=:28 AND dnd_det_40gp_1021 IS NOT NULL AND status=:29 AND batch_id=:30
						UNION ALL
						SELECT '||rates_check.stg_currency_column||' currency_id,''40HC'',dnd_det_40hc_1021,dnd_det_from_1021 range_from,dnd_det_to_1021 range_to,''Detention'' unit_type
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:31 AND dd_group_id=:32 AND '||rates_check.column_name||'=:33 AND dnd_det_40hc_1021 IS NOT NULL AND status=:34 AND batch_id=:35
						UNION ALL
						SELECT '||rates_check.stg_currency_column||' currency_id,''45HC'',dnd_det_45hc_1021,dnd_det_from_1021 range_from,dnd_det_to_1021 range_to,''Detention'' unit_type
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:36 AND dd_group_id=:37 AND '||rates_check.column_name||'=:38 AND dnd_det_45hc_1021 IS NOT NULL AND status=:39 AND batch_id=:40
						UNION ALL
						SELECT '||rates_check.stg_currency_column||' currency_id,''20GP'' container_type,dnd_prtstrg_20gp_1023,dnd_prtstrg_from_1023 range_from,dnd_prtstrg_to_1023 range_to,''Local Port Storage'' unit_type
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:41 AND dd_group_id=:42 AND '||rates_check.column_name||'=:43 AND dnd_prtstrg_20gp_1023 IS NOT NULL AND status=:44 AND batch_id=:45
						UNION ALL
						SELECT '||rates_check.stg_currency_column||' currency_id,''40GP'',dnd_prtstrg_40gp_1023,dnd_prtstrg_from_1023 range_from,dnd_prtstrg_to_1023 range_to,''Local Port Storage'' unit_type
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:46 AND dd_group_id=:47 AND '||rates_check.column_name||'=:48 AND dnd_prtstrg_40gp_1023 IS NOT NULL AND status=:49 AND batch_id=:50
						UNION ALL
						SELECT '||rates_check.stg_currency_column||' currency_id,''40HC'',dnd_prtstrg_40hc_1023,dnd_prtstrg_from_1023 range_from,dnd_prtstrg_to_1023 range_to,''Local Port Storage'' unit_type
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:51 AND dd_group_id=:52 AND '||rates_check.column_name||'=:53 AND dnd_prtstrg_40hc_1023 IS NOT NULL AND status=:54 AND batch_id=:55
						UNION ALL
						SELECT '||rates_check.stg_currency_column||' currency_id,''45HC'',dnd_prtstrg_45hc_1023,dnd_prtstrg_from_1023 range_from,dnd_prtstrg_to_1023 range_to,''Local Port Storage'' unit_type
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:56 AND dd_group_id=:57 AND '||rates_check.column_name||'=:58 AND dnd_prtstrg_45hc_1023 IS NOT NULL AND status=:59 AND batch_id=:60
						)'
						USING pi_json_message_id,pi_dd_grouping_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
							  pi_json_message_id,pi_dd_grouping_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
							  pi_json_message_id,pi_dd_grouping_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
							  pi_json_message_id,pi_dd_grouping_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,

							  pi_json_message_id,pi_dd_grouping_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
							  pi_json_message_id,pi_dd_grouping_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
							  pi_json_message_id,pi_dd_grouping_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
							  pi_json_message_id,pi_dd_grouping_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,

							  pi_json_message_id,pi_dd_grouping_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
							  pi_json_message_id,pi_dd_grouping_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
							  pi_json_message_id,pi_dd_grouping_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
							  pi_json_message_id,pi_dd_grouping_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id;


                --RFC 167
                ELSIF  rates_check.matrix_type in ('TRUCK_COMBINED','TRUCK_COMBINED_ADHOC') AND rates_check.cost_type_id =220
                THEN
                  EXECUTE IMMEDIATE 'INSERT INTO t_inb_rates_details(rates_det_id,rates_id,unit_type,range_from,range_to,currency_id,container_type,unit_rate,
						creation_date,modification_date,last_modified_by,active_status,flat_rate,free_days,cost_type_id,weightranges)
						SELECT INB_RATES_DET_SEQ.NEXTVAL,'||lv_rates_seq||' rates_id ,'''||lv_unit_type||''' unit_type,range_from,range_to,currency_id,container_type,unit_rate,
						SYSDATE creation_date,SYSDATE modification_date,'''||lv_last_modified_by||''' last_modified_by,''Y'' active_status,NULL flat_rate,NULL free_days,:50 cost_type_id,weightranges
						FROM (
						SELECT 0 range_from,3 range_to,'||rates_check.stg_currency_column||' currency_id,NULL container_type,TR_LTL_0_3_CBM_3011 unit_rate,NULL flat_rate, ''0_3'' weightranges
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:1 AND message_id=:2 AND TR_LTL_0_3_CBM_3011 IS NOT NULL AND '||rates_check.column_name||'=:3 AND status=:4 AND batch_id=:5
						UNION ALL
                        SELECT 3.1 range_from,5.0 range_to,'||rates_check.stg_currency_column||' currency_id,NULL container_type,TR_LTL_3_5_CBM_3011 unit_rate,NULL flat_rate, ''3.1_5.0'' weightranges
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:6 AND message_id=:7 AND TR_LTL_3_5_CBM_3011 IS NOT NULL AND '||rates_check.column_name||'=:8 AND status=:9 AND batch_id=:10
                        UNION ALL
						SELECT 5.1 range_from,10.0 range_to,'||rates_check.stg_currency_column||' currency_id,NULL container_type,TR_LTL_5_10_CBM_3011 unit_rate,NULL flat_rate, ''5.1_10'' weightranges
                        FROM t_inb_keelvar_rate_stg WHERE json_message_id=:11 AND message_id=:12 AND TR_LTL_5_10_CBM_3011 IS NOT NULL AND '||rates_check.column_name||'=:13 AND status=:14 AND batch_id=:15
                        UNION ALL
                        SELECT 10.1 range_from,15.0 range_to,'||rates_check.stg_currency_column||' currency_id,NULL container_type,TR_LTL_10_15_CBM_3011 unit_rate,NULL flat_rate, ''10.1_15'' weightranges
                        FROM t_inb_keelvar_rate_stg WHERE json_message_id=:16 AND message_id=:17 AND TR_LTL_10_15_CBM_3011 IS NOT NULL AND '||rates_check.column_name||'=:18 AND status=:19 AND batch_id=:20
                        UNION ALL
                        SELECT 15.1 range_from,25.0 range_to,'||rates_check.stg_currency_column||' currency_id,NULL container_type,TR_LTL_15_25_CBM_3011 unit_rate,NULL flat_rate, ''15.1_25'' weightranges
                        FROM t_inb_keelvar_rate_stg WHERE json_message_id=:21 AND message_id=:22 AND TR_LTL_15_25_CBM_3011 IS NOT NULL AND '||rates_check.column_name||'=:23 AND status=:24 AND batch_id=:25
                        UNION ALL
                        SELECT 25.1 range_from,30.0 range_to,'||rates_check.stg_currency_column||' currency_id,NULL container_type,TR_LTL_25_30_CBM_3011 unit_rate,NULL flat_rate, ''25.1_30'' weightranges
                        FROM t_inb_keelvar_rate_stg WHERE json_message_id=:26 AND message_id=:27 AND TR_LTL_25_30_CBM_3011 IS NOT NULL AND '||rates_check.column_name||'=:28 AND status=:29 AND batch_id=:30
                        UNION ALL
                        SELECT 30.1 range_from,50.0 range_to,'||rates_check.stg_currency_column||' currency_id,NULL container_type,TR_LTL_30_50_CBM_3011 unit_rate,NULL flat_rate, ''30.1_50'' weightranges
                        FROM t_inb_keelvar_rate_stg WHERE json_message_id=:31 AND message_id=:32 AND TR_LTL_30_50_CBM_3011 IS NOT NULL AND '||rates_check.column_name||'=:33 AND status=:34 AND batch_id=:35
                        UNION ALL
                        SELECT 50.1 range_from,60.0 range_to,'||rates_check.stg_currency_column||' currency_id,NULL container_type,TR_LTL_50_60_CBM_3011 unit_rate,NULL flat_rate, ''50.1_60'' weightranges
                        FROM t_inb_keelvar_rate_stg WHERE json_message_id=:36 AND message_id=:37 AND TR_LTL_50_60_CBM_3011 IS NOT NULL AND '||rates_check.column_name||'=:38 AND status=:39 AND batch_id=:40
                        UNION ALL
                        SELECT 60.1 range_from,NULL range_to,'||rates_check.stg_currency_column||' currency_id,NULL container_type,TR_LTL_60_ABOVE_CBM_3011 unit_rate,NULL flat_rate, ''60.1_above'' weightranges
                        FROM t_inb_keelvar_rate_stg WHERE json_message_id=:41 AND message_id=:42 AND TR_LTL_60_ABOVE_CBM_3011 IS NOT NULL AND '||rates_check.column_name||'=:43 AND status=:44 AND batch_id=:45)'
                        USING
                        rates_check.cost_type_id,
                        pi_json_message_id, pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
                        pi_json_message_id, pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
                        pi_json_message_id, pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
                        pi_json_message_id, pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
                        pi_json_message_id, pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
                        pi_json_message_id, pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
                        pi_json_message_id, pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
                        pi_json_message_id, pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
                        pi_json_message_id, pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id;

                ELSIF rates_check.matrix_type in ('TRUCK_COMBINED','TRUCK_COMBINED_ADHOC')  AND rates_check.cost_type_id in (217, 218, 219, 221, 222, 223)
                THEN
                EXECUTE IMMEDIATE 'INSERT INTO t_inb_rates_details(rates_det_id,rates_id,unit_type,range_from,range_to,currency_id,container_type,
                                                                   unit_rate,creation_date,modification_date,last_modified_by,active_status,flat_rate,
                                                                   free_days,cost_type_id,allocation)
                                   SELECT INB_RATES_DET_SEQ.NEXTVAL,'||lv_rates_seq||' rates_id,'''||lv_unit_type||''' unit_type,NULL range_from,NULL range_to,currency_id,NULL container_type,
                                                                    '||rates_check.stg_column_name||' unit_rate,SYSDATE creation_date,SYSDATE modification_date,'''||lv_last_modified_by||''' last_modified_by,''Y'' active_status,NULL flat_rate,
                                                                            NULL free_days ,:2 cost_type_id, allocation
                                   FROM t_inb_keelvar_rate_stg
                                   WHERE json_message_id=:3  AND message_id=:4 AND '||rates_check.column_name||'=:5 AND status=:6 AND batch_id=:7'
                                   USING rates_check.cost_type_id,pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status,pi_batch_id;

                ELSIF rates_check.matrix_type in ('TRUCK_COMBINED','TRUCK_COMBINED_ADHOC')  AND rates_check.cost_type_id in (209, 210, 211, 212, 213, 214, 215 )
                THEN
                EXECUTE IMMEDIATE 'INSERT INTO t_inb_rates_details(rates_det_id,rates_id,unit_type,range_from,range_to,currency_id,container_type,
                                                                   unit_rate,creation_date,modification_date,last_modified_by,active_status,flat_rate,
                                                                   free_days,cost_type_id,allocation)
                                   SELECT INB_RATES_DET_SEQ.NEXTVAL,'||lv_rates_seq||' rates_id,'''||lv_unit_type||''' unit_type,NULL range_from,NULL range_to,currency_id,NULL container_type,
                                                                    '||rates_check.stg_column_name||' unit_rate,SYSDATE creation_date,SYSDATE modification_date,'''||lv_last_modified_by||''' last_modified_by,''Y'' active_status,NULL flat_rate,
                                                                            CASE WHEN  :1 = 211 THEN TR_WHS_STORAGE_FREE_DAYS_3002 ELSE NULL END free_days ,:2 cost_type_id, allocation
                                   FROM t_inb_keelvar_rate_stg
                                   WHERE json_message_id=:3  AND message_id=:4 AND '||rates_check.column_name||'=:5 AND status=:6 AND batch_id=:7'
                                   USING rates_check.cost_type_id,rates_check.cost_type_id,pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status,pi_batch_id;
                --RFC 167 Ends

				--GLC250 - Origin_Inland_Trucking
				ELSIF rates_check.matrix_type in ('OF_FCL_ORIGIN_2020','OF_FCL_ORIGIN_2020_ADHOC') AND rates_check.cost_type_id=1  THEN
						EXECUTE IMMEDIATE 'INSERT INTO t_inb_rates_details(rates_det_id,rates_id,unit_type,range_from,range_to,currency_id,container_type,unit_rate,
						creation_date,modification_date,last_modified_by,active_status,flat_rate,free_days,cost_type_id,weightranges)
						SELECT INB_RATES_DET_SEQ.NEXTVAL,'||lv_rates_seq||' rates_id,'''||lv_unit_type||''' unit_type,NULL range_from, NULL range_to,currency_id,container_type,unit_rate,
						SYSDATE creation_date,SYSDATE modification_date,'''||lv_last_modified_by||''' last_modified_by,''Y'' active_status,NULL flat_rate,NULL free_days, NULL cost_type_id,NULL weightranges
						FROM
						(
						SELECT '||rates_check.stg_currency_column||'  currency_id,''20GP'' container_type ,of_orig_20DC_1000 unit_rate
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:1 AND message_id=:2 AND '||rates_check.column_name||'=:3 AND of_orig_20DC_1000 >0 AND status=:4 AND batch_id=:5
						UNION ALL
						SELECT '||rates_check.stg_currency_column||'  currency_id,''40GP'',of_orig_40DC_1000
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:6 AND message_id=:7 AND '||rates_check.column_name||'=:8 AND of_orig_40DC_1000 >0 AND status=:9 AND batch_id=:10
						UNION ALL
						SELECT '||rates_check.stg_currency_column||'  currency_id,''40HC'',of_orig_40HC_1000
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:11 AND message_id=:12 AND '||rates_check.column_name||'=:13 AND of_orig_40HC_1000 >0 AND status=:14 AND batch_id=:15
						UNION ALL
						SELECT '||rates_check.stg_currency_column||'  currency_id,''45HC'',of_orig_45HC_1000
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:16 AND message_id=:17 AND '||rates_check.column_name||'=:18 AND of_orig_45HC_1000 >0 AND status=:19 AND batch_id=:20
						UNION ALL
						SELECT '||rates_check.stg_currency_column||'  currency_id,''40HREF'',of_orig_40NOR_1000
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:21 AND message_id=:22 AND '||rates_check.column_name||'=:23 AND of_orig_40NOR_1000 >0 AND status=:24 AND batch_id=:25
						)'
						USING pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
							  pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
							  pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
							  pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
							  pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id;

                      ELSIF rates_check.matrix_type IN ('OF_FCL_EXP_2022','OF_FCL_EXP_2022_ADHOC','RAIL_2020','RAIL_2020_ADHOC') AND rates_check.cost_type_id=2  THEN
						EXECUTE IMMEDIATE 'INSERT INTO t_inb_rates_details(rates_det_id,rates_id,unit_type,range_from,range_to,currency_id,container_type,unit_rate,
						creation_date,modification_date,last_modified_by,active_status,flat_rate,free_days,cost_type_id,weightranges)
						SELECT INB_RATES_DET_SEQ.NEXTVAL,'||lv_rates_seq||' rates_id,'''||lv_unit_type||''' unit_type,NULL range_from,NULL range_to,currency_id,container_type,unit_rate,
						SYSDATE creation_date,SYSDATE modification_date,'''||lv_last_modified_by||''' last_modified_by,''Y'' active_status,NULL flat_rate,NULL free_days,NULL cost_type_id,NULL weightranges
						FROM
						(
						SELECT '||rates_check.stg_currency_column||' currency_id,''20GP'' container_type,of_orig_20GP_1009 unit_rate
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:1 AND message_id=:2 AND '||rates_check.column_name||'=:3 AND of_orig_20GP_1009>0  AND status=:4 AND batch_id=:5
						UNION ALL
						SELECT '||rates_check.stg_currency_column||' currency_id,''40GP'',of_orig_40GP_1009
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:6 AND message_id=:7 AND '||rates_check.column_name||'=:8 AND of_orig_40GP_1009>0 AND status=:9 AND batch_id=:10
						UNION ALL
						SELECT '||rates_check.stg_currency_column||' currency_id,''40HC'',of_orig_40HC_1009
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:11 AND message_id=:12 AND '||rates_check.column_name||'=:13 AND of_orig_40HC_1009>0 AND status=:14 AND batch_id=:15
						UNION ALL
						SELECT '||rates_check.stg_currency_column||' currency_id,''45HC'',of_orig_45HC_1009
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:16 AND message_id=:17 AND '||rates_check.column_name||'=:18 AND of_orig_45HC_1009>0 AND status=:19 AND batch_id=:20
						UNION ALL
						SELECT '||rates_check.stg_currency_column||' currency_id,''40HREF'',of_orig_40NOR_1009
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:21 AND message_id=:22 AND '||rates_check.column_name||'=:23 AND of_orig_40NOR_1009>0 AND status=:24 AND batch_id=:25
						)'
						USING pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
							  pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
							  pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
							  pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
                              pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id;

                       ELSIF rates_check.matrix_type IN ('OF_FCL_EXP_2022','OF_FCL_EXP_2022_ADHOC','RAIL_2020','RAIL_2020_ADHOC') AND rates_check.cost_type_id=13 THEN
						EXECUTE IMMEDIATE 'INSERT INTO t_inb_rates_details(rates_det_id,rates_id,unit_type,range_from,range_to,currency_id,container_type,unit_rate,
						creation_date,modification_date,last_modified_by,active_status,flat_rate,free_days,cost_type_id,weightranges)
						SELECT INB_RATES_DET_SEQ.NEXTVAL,rates_id,unit_type,range_from,range_to,currency_id,container_type,unit_rate,
						creation_date,modification_date,last_modified_by,active_status,flat_rate,free_days,cost_type_id,weightranges
						FROM
						(
						SELECT '||lv_rates_seq||' rates_id,'''||lv_unit_type||''' unit_type,NULL range_from,NULL range_to,'||rates_check.stg_currency_column||' currency_id,''20GP'' container_type,of_20GP unit_rate,SYSDATE creation_date,
						SYSDATE modification_date,'''||lv_last_modified_by||''' last_modified_by,''Y'' active_status,NULL flat_rate,NULL free_days,NULL cost_type_id,NULL weightranges
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:1 AND message_id=:2 AND '||rates_check.column_name||'=:3 AND of_20GP>0 AND status=:4 AND batch_id=:5
						UNION ALL
						SELECT '||lv_rates_seq||','''||lv_unit_type||''',NULL,NULL,'||rates_check.stg_currency_column||' currency_id,''40GP'',of_40GP,SYSDATE,SYSDATE,'''||lv_last_modified_by||''',''Y'',NULL,NULL,NULL,NULL
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:6 AND message_id=:7 AND '||rates_check.column_name||'=:8 AND of_40GP>0 AND status=:9 AND batch_id=:10
						UNION ALL
						SELECT '||lv_rates_seq||','''||lv_unit_type||''',NULL,NULL,'||rates_check.stg_currency_column||' currency_id,''40HC'',of_40HC,SYSDATE,SYSDATE,'''||lv_last_modified_by||''',''Y'',NULL,NULL,NULL,NULL
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:11 AND message_id=:12 AND '||rates_check.column_name||'=:13 AND of_40HC>0 AND status=:14 AND batch_id=:15
						UNION ALL
						SELECT '||lv_rates_seq||','''||lv_unit_type||''',NULL,NULL,'||rates_check.stg_currency_column||'  currency_id,''45HC'',of_45HC,SYSDATE,SYSDATE,'''||lv_last_modified_by||''',''Y'',NULL,NULL,NULL,NULL
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:16 AND message_id=:17 AND '||rates_check.column_name||'=:18 AND of_45HC>0 AND status=:19 AND batch_id=:20
						UNION ALL
						SELECT '||lv_rates_seq||','''||lv_unit_type||''',NULL,NULL,'||rates_check.stg_currency_column||'  currency_id,''40HREF'',of_40NOR,SYSDATE,SYSDATE,'''||lv_last_modified_by||''',''Y'',NULL,NULL,NULL,NULL
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:21 AND message_id=:22 AND '||rates_check.column_name||'=:23 AND of_40NOR>0 AND status=:24 AND batch_id=:25
						)'
						USING pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
							  pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
							  pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
							  pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
                              pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id;

                     ELSIF rates_check.matrix_type IN ('OF_FCL_EXP_2022','OF_FCL_EXP_2022_ADHOC','RAIL_2020','RAIL_2020_ADHOC') AND rates_check.cost_type_id=20 THEN
                     --AND INSTR(rates_check.column_name,'TRUCK')>0 THEN
						EXECUTE IMMEDIATE 'INSERT INTO t_inb_rates_details(rates_det_id,rates_id,unit_type,range_from,range_to,currency_id,container_type,unit_rate,
						creation_date,modification_date,last_modified_by,active_status,flat_rate,free_days,cost_type_id,weightranges)
						SELECT INB_RATES_DET_SEQ.NEXTVAL,'||lv_rates_seq||' rates_id,'''||lv_unit_type||''' unit_type,NULL range_from, NULL range_to,currency_id,container_type,unit_rate,
						SYSDATE creation_date,SYSDATE modification_date,'''||lv_last_modified_by||''' last_modified_by,''Y'' active_status,NULL flat_rate,NULL free_days, NULL cost_type_id,NULL weightranges
						FROM
						(
						SELECT '||rates_check.stg_currency_column||'  currency_id,''20GP'' container_type,
                        oc_20GP_truck unit_rate
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:1 AND message_id=:2 AND '||rates_check.column_name||'=:3 AND oc_20GP_truck>0 AND status=:4 AND batch_id=:5
						UNION
						SELECT '||rates_check.stg_currency_column||'  currency_id,''40GP'',
                        oc_40GP_truck
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:6 AND message_id=:7 AND '||rates_check.column_name||'=:8 AND oc_40GP_truck>0 AND status=:9 AND batch_id=:10
						UNION
						SELECT '||rates_check.stg_currency_column||'  currency_id,''40HC'',
                        oc_40HC_truck
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:11 AND message_id=:12 AND '||rates_check.column_name||'=:13 AND oc_40HC_truck>0 AND status=:14 AND batch_id=:15
						UNION ALL
						SELECT '||rates_check.stg_currency_column||'  currency_id,''45HC'',
                        oc_45HC_truck
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:16 AND message_id=:17 AND '||rates_check.column_name||'=:18 AND oc_45HC_truck>0 AND status=:19 AND batch_id=:20
                        UNION ALL
                        SELECT '||rates_check.stg_currency_column||'  currency_id,''40HREF'',
                        oc_40NOR_truck
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:21 AND message_id=:22 AND '||rates_check.column_name||'=:23 AND oc_40NOR_truck>0 AND status=:24 AND batch_id=:25
                        )'
						USING pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
							  pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
							  pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
							  pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
                              pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id;

                  ELSIF rates_check.matrix_type IN ('OF_FCL_EXP_2022','OF_FCL_EXP_2022_ADHOC','RAIL_2020','RAIL_2020_ADHOC') AND rates_check.cost_type_id=15 THEN
						EXECUTE IMMEDIATE 'INSERT INTO t_inb_rates_details(rates_det_id,rates_id,unit_type,range_from,range_to,currency_id,container_type,unit_rate,
						creation_date,modification_date,last_modified_by,active_status,flat_rate,free_days,cost_type_id,weightranges)
						SELECT INB_RATES_DET_SEQ.NEXTVAL,'||lv_rates_seq||' rates_id,'''||lv_unit_type||''' unit_type,NULL range_from, NULL range_to,currency_id,container_type,unit_rate,
						SYSDATE creation_date,SYSDATE modification_date,'''||lv_last_modified_by||''' last_modified_by,''Y'' active_status,NULL flat_rate,NULL free_days, NULL cost_type_id,NULL weightranges
						FROM
						(
						SELECT '||rates_check.stg_currency_column||'  currency_id,''20GP'' container_type ,dthc_20GP unit_rate
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:1 AND message_id=:2 AND '||rates_check.column_name||'=:3 AND dthc_20GP>0 AND status=:4 AND batch_id=:5
						UNION ALL
						SELECT '||rates_check.stg_currency_column||'  currency_id,''40GP'',dthc_40GP
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:6 AND message_id=:7 AND '||rates_check.column_name||'=:8 AND dthc_40GP>0 AND status=:9 AND batch_id=:10
						UNION ALL
						SELECT '||rates_check.stg_currency_column||'  currency_id,''40HC'',dthc_40HC
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:11 AND message_id=:12 AND '||rates_check.column_name||'=:13 AND dthc_40HC>0 AND status=:14 AND batch_id=:15
						UNION ALL
						SELECT '||rates_check.stg_currency_column||'  currency_id,''45HC'',dthc_45HC
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:16 AND message_id=:17 AND '||rates_check.column_name||'=:18 AND dthc_45HC>0 AND status=:19 AND batch_id=:20
                        UNION ALL
						SELECT '||rates_check.stg_currency_column||'  currency_id,''40HREF'',dthc_40NOR
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:21 AND message_id=:22 AND '||rates_check.column_name||'=:23 AND dthc_40NOR>0 AND status=:24 AND batch_id=:25
                        )'
						USING pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
							  pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
							  pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
							  pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
                              pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id;

                 ELSIF rates_check.matrix_type IN ('OF_FCL_EXP_2022','OF_FCL_EXP_2022_ADHOC', 'RAIL_2020','RAIL_2020_ADHOC') AND rates_check.cost_type_id=22 THEN
						EXECUTE IMMEDIATE 'INSERT INTO t_inb_rates_details(rates_det_id,rates_id,unit_type,range_from,range_to,currency_id,container_type,unit_rate,
						creation_date,modification_date,last_modified_by,active_status,flat_rate,free_days,cost_type_id,weightranges)
						SELECT INB_RATES_DET_SEQ.NEXTVAL,'||lv_rates_seq||' rates_id,:26 unit_type,NULL range_from, NULL range_to,currency_id,container_type,unit_rate,
						SYSDATE creation_date,SYSDATE modification_date,'''||lv_last_modified_by||''' last_modified_by,''Y'' active_status,NULL flat_rate, free_days, NULL cost_type_id,NULL weightranges
						FROM
						(
						SELECT '||rates_check.stg_currency_column||'  currency_id,''20GP'' container_type ,dnd_dem_20gp_1020 unit_rate, dnd_dem_to_1020 free_days
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:1 AND message_id=:2 AND '||rates_check.column_name||'=:3 AND dnd_dem_20gp_1020>0 AND status=:4 AND batch_id=:5
						UNION ALL
						SELECT '||rates_check.stg_currency_column||'  currency_id,''40GP'',dnd_dem_40gp_1020, dnd_dem_to_1020
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:6 AND message_id=:7 AND '||rates_check.column_name||'=:8 AND dnd_dem_40gp_1020>0 AND status=:9 AND batch_id=:10
						UNION ALL
						SELECT '||rates_check.stg_currency_column||'  currency_id,''40HC'',dnd_dem_40hc_1020, dnd_dem_to_1020
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:11 AND message_id=:12 AND '||rates_check.column_name||'=:13 AND dnd_dem_40hc_1020>0 AND status=:14 AND batch_id=:15
						UNION ALL
						SELECT '||rates_check.stg_currency_column||'  currency_id,''45HC'',dnd_dem_45hc_1020, dnd_dem_to_1020
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:16 AND message_id=:17 AND '||rates_check.column_name||'=:18 AND dnd_dem_45hc_1020>0 AND status=:19 AND batch_id=:20
                        UNION ALL
						SELECT '||rates_check.stg_currency_column||'  currency_id,''40HREF'',dnd_dem_40nor_1020, dnd_dem_to_1020
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:21 AND message_id=:22 AND '||rates_check.column_name||'=:23 AND dnd_dem_40nor_1020>0 AND status=:24 AND batch_id=:25
                        )'
						USING 'Demurrage',pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
							  pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
							  pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
							  pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
                              pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id;

                ELSIF rates_check.matrix_type IN ('OF_FCL_EXP_2022','OF_FCL_EXP_2022_ADHOC','RAIL_2020','RAIL_2020_ADHOC') AND rates_check.cost_type_id=18 THEN
						EXECUTE IMMEDIATE 'INSERT INTO t_inb_rates_details(rates_det_id,rates_id,unit_type,range_from,range_to,currency_id,container_type,unit_rate,
						creation_date,modification_date,last_modified_by,active_status,flat_rate,free_days,cost_type_id,weightranges)
						SELECT INB_RATES_DET_SEQ.NEXTVAL,'||lv_rates_seq||' rates_id,'''||lv_unit_type||''' unit_type,NULL range_from, NULL range_to,currency_id,container_type,unit_rate,
						SYSDATE creation_date,SYSDATE modification_date,'''||lv_last_modified_by||''' last_modified_by,''Y'' active_status,NULL flat_rate, free_days, NULL cost_type_id,NULL weightranges
						FROM
						(
						SELECT '||rates_check.stg_currency_column||'  currency_id,''20GP'' container_type ,dnd_prtstrg_20gp_1023 unit_rate, dnd_prtstrg_to_1023 free_days
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:1 AND message_id=:2 AND '||rates_check.column_name||'=:3 AND dnd_prtstrg_20gp_1023>0 AND status=:4 AND batch_id=:5
						UNION ALL
						SELECT '||rates_check.stg_currency_column||'  currency_id,''40GP'',dnd_prtstrg_40gp_1023, dnd_prtstrg_to_1023
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:6 AND message_id=:7 AND '||rates_check.column_name||'=:8 AND dnd_prtstrg_40gp_1023>0 AND status=:9 AND batch_id=:10
						UNION ALL
						SELECT '||rates_check.stg_currency_column||'  currency_id,''40HC'',dnd_prtstrg_40hc_1023, dnd_prtstrg_to_1023
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:11 AND message_id=:12 AND '||rates_check.column_name||'=:13 AND dnd_prtstrg_40hc_1023>0 AND status=:14 AND batch_id=:15
						UNION ALL
						SELECT '||rates_check.stg_currency_column||'  currency_id,''45HC'',dnd_prtstrg_45hc_1023, dnd_prtstrg_to_1023
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:16 AND message_id=:17 AND '||rates_check.column_name||'=:18 AND dnd_prtstrg_45hc_1023>0 AND status=:19 AND batch_id=:20
                        UNION ALL
						SELECT '||rates_check.stg_currency_column||'  currency_id,''40HREF'',dnd_prtstrg_40nor_1023, dnd_prtstrg_to_1023
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:21 AND message_id=:22 AND '||rates_check.column_name||'=:23 AND dnd_prtstrg_40nor_1023>0 AND status=:24 AND batch_id=:25
                        )'
						USING pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
							  pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
							  pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
							  pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
                              pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id;

                       ELSIF rates_check.matrix_type in ('RAIL_2020','RAIL_2020_ADHOC') AND rates_check.cost_type_id=1  THEN
						EXECUTE IMMEDIATE 'INSERT INTO t_inb_rates_details(rates_det_id,rates_id,unit_type,range_from,range_to,currency_id,container_type,unit_rate,
						creation_date,modification_date,last_modified_by,active_status,flat_rate,free_days,cost_type_id,weightranges)
						SELECT INB_RATES_DET_SEQ.NEXTVAL,'||lv_rates_seq||' rates_id,'''||lv_unit_type||''' unit_type,NULL range_from, NULL range_to,currency_id,container_type,unit_rate,
						SYSDATE creation_date,SYSDATE modification_date,'''||lv_last_modified_by||''' last_modified_by,''Y'' active_status,NULL flat_rate,NULL free_days, NULL cost_type_id,NULL weightranges
						FROM
						(
						SELECT '||rates_check.stg_currency_column||'  currency_id,''20GP'' container_type ,of_orig_20DC_1000 unit_rate
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:1 AND message_id=:2 AND '||rates_check.column_name||'=:3 AND of_orig_20DC_1000 >0 AND status=:4 AND batch_id=:5
						UNION ALL
						SELECT '||rates_check.stg_currency_column||'  currency_id,''40GP'',of_orig_40DC_1000
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:6 AND message_id=:7 AND '||rates_check.column_name||'=:8 AND of_orig_40DC_1000 >0 AND status=:9 AND batch_id=:10
						UNION ALL
						SELECT '||rates_check.stg_currency_column||'  currency_id,''40HC'',of_orig_40HC_1000
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:11 AND message_id=:12 AND '||rates_check.column_name||'=:13 AND of_orig_40HC_1000 >0 AND status=:14 AND batch_id=:15
						UNION ALL
						SELECT '||rates_check.stg_currency_column||'  currency_id,''45HC'',of_orig_45HC_1000
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:16 AND message_id=:17 AND '||rates_check.column_name||'=:18 AND of_orig_45HC_1000 >0 AND status=:19 AND batch_id=:20
						UNION ALL
						SELECT '||rates_check.stg_currency_column||'  currency_id,''40HREF'',of_orig_45HC_1000
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:21 AND message_id=:22 AND '||rates_check.column_name||'=:23 AND of_orig_40NOR_1000 >0 AND status=:24 AND batch_id=:25
						)'
						USING pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
							  pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
							  pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
							  pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
                              pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id;

                  ELSIF rates_check.matrix_type in ('OF_FCL_EXP_2022','OF_FCL_EXP_2022_ADHOC') AND rates_check.cost_type_id=122  THEN
                  	EXECUTE IMMEDIATE 'INSERT INTO t_inb_rates_details(rates_det_id,rates_id,unit_type,range_from,range_to,currency_id,container_type,unit_rate,
						creation_date,modification_date,last_modified_by,active_status,flat_rate,free_days,cost_type_id,weightranges)
						SELECT INB_RATES_DET_SEQ.NEXTVAL,'||lv_rates_seq||' rates_id,'''||lv_unit_type||''' unit_type,NULL range_from, NULL range_to,currency_id,container_type,unit_rate,
						SYSDATE creation_date,SYSDATE modification_date,'''||lv_last_modified_by||''' last_modified_by,''Y'' active_status,NULL flat_rate,NULL free_days, NULL cost_type_id,NULL weightranges
						FROM
						(
						SELECT '||rates_check.stg_currency_column||'  currency_id,''20GP'' container_type ,of_cost_1057 unit_rate
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:1 AND message_id=:2 AND '||rates_check.column_name||'=:3 AND of_cost_1057 >0 AND status=:4 AND batch_id=:5
						UNION ALL
						SELECT '||rates_check.stg_currency_column||'  currency_id,''40GP'',of_cost_1057
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:6 AND message_id=:7 AND '||rates_check.column_name||'=:8 AND of_cost_1057 >0 AND status=:9 AND batch_id=:10
						UNION ALL
						SELECT '||rates_check.stg_currency_column||'  currency_id,''40HC'',of_cost_1057
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:11 AND message_id=:12 AND '||rates_check.column_name||'=:13 AND of_cost_1057 >0 AND status=:14 AND batch_id=:15
						UNION ALL
						SELECT '||rates_check.stg_currency_column||'  currency_id,''45HC'',of_cost_1057
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:16 AND message_id=:17 AND '||rates_check.column_name||'=:18 AND of_cost_1057 >0 AND status=:19 AND batch_id=:20
						UNION ALL
						SELECT '||rates_check.stg_currency_column||'  currency_id,''40HREF'',of_cost_1057
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:21 AND message_id=:22 AND '||rates_check.column_name||'=:23 AND of_cost_1057 >0 AND status=:24 AND batch_id=:25
						)'
						USING pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
							  pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
							  pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
							  pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
                              pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id;

                   ELSIF rates_check.matrix_type in ('OF_FCL_EXP_2022','OF_FCL_EXP_2022_ADHOC') AND rates_check.cost_type_id=276  THEN
						EXECUTE IMMEDIATE 'INSERT INTO t_inb_rates_details(rates_det_id,rates_id,unit_type,range_from,range_to,currency_id,container_type,unit_rate,
						creation_date,modification_date,last_modified_by,active_status,flat_rate,free_days,cost_type_id,weightranges)
						SELECT INB_RATES_DET_SEQ.NEXTVAL,'||lv_rates_seq||' rates_id,'''||lv_unit_type||''' unit_type,NULL range_from, NULL range_to,currency_id,container_type,unit_rate,
						SYSDATE creation_date,SYSDATE modification_date,'''||lv_last_modified_by||''' last_modified_by,''Y'' active_status,NULL flat_rate, free_days, NULL cost_type_id,NULL weightranges
						FROM
						(
						SELECT '||rates_check.stg_currency_column||'  currency_id,''20GP'' container_type ,of_cost_1133 unit_rate, dest_unload_freetime_1133 free_days
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:1 AND message_id=:2 AND '||rates_check.column_name||'=:3 AND of_cost_1133 >0 AND status=:4 AND batch_id=:5
						UNION ALL
						SELECT '||rates_check.stg_currency_column||'  currency_id,''40GP'',of_cost_1133, dest_unload_freetime_1133
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:6 AND message_id=:7 AND '||rates_check.column_name||'=:8 AND of_cost_1133 >0 AND status=:9 AND batch_id=:10
						UNION ALL
						SELECT '||rates_check.stg_currency_column||'  currency_id,''40HC'',of_cost_1133, dest_unload_freetime_1133
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:11 AND message_id=:12 AND '||rates_check.column_name||'=:13 AND of_cost_1133 >0 AND status=:14 AND batch_id=:15
						UNION ALL
						SELECT '||rates_check.stg_currency_column||'  currency_id,''45HC'',of_cost_1133, dest_unload_freetime_1133
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:16 AND message_id=:17 AND '||rates_check.column_name||'=:18 AND of_cost_1133 >0 AND status=:19 AND batch_id=:20
						UNION ALL
						SELECT '||rates_check.stg_currency_column||'  currency_id,''40HREF'',of_cost_1133, dest_unload_freetime_1133
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:21 AND message_id=:22 AND '||rates_check.column_name||'=:23 AND of_cost_1133 >0 AND status=:24 AND batch_id=:25
						)'
						USING pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
							  pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
							  pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
							  pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
                              pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id;

                   ELSIF rates_check.matrix_type in ('OF_FCL_EXP_2022','OF_FCL_EXP_2022_ADHOC') AND rates_check.cost_type_id=41  THEN
                  	EXECUTE IMMEDIATE 'INSERT INTO t_inb_rates_details(rates_det_id,rates_id,unit_type,range_from,range_to,currency_id,container_type,unit_rate,
						creation_date,modification_date,last_modified_by,active_status,flat_rate,free_days,cost_type_id,weightranges)
						SELECT INB_RATES_DET_SEQ.NEXTVAL,'||lv_rates_seq||' rates_id,'''||lv_unit_type||''' unit_type,NULL range_from, NULL range_to,currency_id,container_type,unit_rate,
						SYSDATE creation_date,SYSDATE modification_date,'''||lv_last_modified_by||''' last_modified_by,''Y'' active_status,NULL flat_rate,NULL free_days, NULL cost_type_id,NULL weightranges
						FROM
						(
						SELECT '||rates_check.stg_currency_column||'  currency_id,''20GP'' container_type ,of_cost_1041 unit_rate
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:1 AND message_id=:2 AND '||rates_check.column_name||'=:3 AND of_cost_1041 >0 AND status=:4 AND batch_id=:5
						UNION ALL
						SELECT '||rates_check.stg_currency_column||'  currency_id,''40GP'',of_cost_1041
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:6 AND message_id=:7 AND '||rates_check.column_name||'=:8 AND of_cost_1041 >0 AND status=:9 AND batch_id=:10
						UNION ALL
						SELECT '||rates_check.stg_currency_column||'  currency_id,''40HC'',of_cost_1041
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:11 AND message_id=:12 AND '||rates_check.column_name||'=:13 AND of_cost_1041 >0 AND status=:14 AND batch_id=:15
						UNION ALL
						SELECT '||rates_check.stg_currency_column||'  currency_id,''45HC'',of_cost_1041
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:16 AND message_id=:17 AND '||rates_check.column_name||'=:18 AND of_cost_1041 >0 AND status=:19 AND batch_id=:20
						UNION ALL
						SELECT '||rates_check.stg_currency_column||'  currency_id,''40HREF'',of_cost_1041
						FROM t_inb_keelvar_rate_stg WHERE json_message_id=:21 AND message_id=:22 AND '||rates_check.column_name||'=:23 AND of_cost_1041 >0 AND status=:24 AND batch_id=:25
						)'
						USING pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
							  pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
							  pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
							  pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id,
                              pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id;

                ELSE
					EXECUTE IMMEDIATE 'INSERT INTO t_inb_rates_details(rates_det_id,rates_id,unit_type,range_from,range_to,currency_id,container_type,unit_rate,creation_date,modification_date,
																		last_modified_by,active_status,flat_rate,free_days,cost_type_id,weightranges,af_transit_time,
																		allocation)
									   SELECT INB_RATES_DET_SEQ.nextval,'||lv_rates_seq||','''||lv_unit_type||''' unit_type,NULL,NULL,
                                       '||rates_check.stg_currency_column||' currency_id,NULL,'||rates_check.stg_column_name||' unit_rate,
                                       SYSDATE,SYSDATE,'''||lv_last_modified_by||''' lasted_modified,
									   ''Y'',CASE WHEN :8 =179 THEN af_cost_4014_min WHEN :9=176 THEN af_cost_4011_min
												  WHEN :10=180 THEN af_mincost_4015
												  WHEN :11=172 THEN af_mincost_4007
												  WHEN :12=170 THEN af_mincost_4005
												  WHEN :14=264 THEN saf_mincost_6015
                                                  WHEN :18=268 THEN af_mincost_prem_4047
                                                  WHEN :20=20 THEN of_costmin_1025
                                                  WHEN :21=13 THEN of_costmin_1013
                                                  WHEN :21=1 THEN of_orig_cost_min_1000
												  END flat_rate,
									   CASE WHEN :7=178 THEN af_freedays_4013
											WHEN :13=171 THEN af_freedays_4006
                                            WHEN :17=211 THEN TR_WHS_STORAGE_FREE_DAYS_3002
                                            WHEN :19=18 THEN of_freedays_1023
                                            END free_days,
									   CASE WHEN ('''||rates_check.matrix_type||''' IN (''AF_Origin'',''AF_Origin_ADHOC'',''AF_OC'',''AF_OC_ADHOC'',''AF_P2P'',''AF_P2P_ADHOC'',''AF_COMBINED_V2'',''AF_COMBINED_V2_ADHOC'') OR ('''||rates_check.matrix_type||'''=''OF_FCLv2'' AND ship_mode_id=5)) OR ('''||rates_check.matrix_type||''' IN (''TRUCK_COMBINED'',''TRUCK_COMBINED_ADHOC'')) THEN :6 END cost_type_id,NULL,
									   CASE WHEN :15 IN (180,264) THEN af_transit_time END af_transit_time,
									   CASE WHEN :16 IN (180,264) THEN allocation END allocation
									   FROM t_inb_keelvar_rate_stg WHERE json_message_id=:1
										  AND message_id=:2
										  AND '||rates_check.column_name||'=:3
										  AND status =:4 AND batch_id=:5'
										USING rates_check.cost_type_id,rates_check.cost_type_id,
										rates_check.cost_type_id,rates_check.cost_type_id,rates_check.cost_type_id,
										rates_check.cost_type_id,rates_check.cost_type_id,rates_check.cost_type_id,
										rates_check.cost_type_id,rates_check.cost_type_id,rates_check.cost_type_id,
										rates_check.cost_type_id,rates_check.cost_type_id,rates_check.cost_type_id,
                                        rates_check.cost_type_id,rates_check.cost_type_id,rates_check.cost_type_id,
										pi_json_message_id,pi_message_id,rates_check.cost_type_id,gv_inprocess_status, pi_batch_id;
       				END IF;
                  --  dbms_output.put_line('LOG 9 : ');
			END IF;
         --   dbms_output.put_line('LOG 10 : ');
		END IF;
      --  dbms_output.put_line('LOG 11 : ');


          --  dbms_output.put_line('LOG ELSE : ' || lv_count);
      END IF;

    dbms_output.put_line('LOG 12 : ');
            --RFC 168 starts
			EXCEPTION
            WHEN main_prst_for_adhoc_mtrx THEN

            dbms_output.put_line('LOG 13 : ');
	        lv_exiting_adhoc_rate_msg :=nvl(lv_exiting_adhoc_rate_msg,'Rate is present for main Matrix for cost type')||' '||rates_check.cost_type_id;
            --RFC 168 ends

            WHEN OTHERS THEN
					ROLLBACK;
                    dbms_output.put_line(dbms_utility.format_error_backtrace);
					pkg_common_util.pr_error_log
					(
						p_event_id        => NULL,
						p_error_type      => pkg_common_util.v_technical_error,
						p_error_process   => pkg_common_util.v_inb_err_process_inld,
						p_log_level       => pkg_common_util.v_error_5,
						p_log_message     => 'Json Message id:'||pi_json_message_id||' -- Message id:'||pi_message_id||' Cost type('||rates_check.cost_type_id||') rates insertion inside steps Check Error:'||DBMS_UTILITY.FORMAT_ERROR_BACKTRACE||'-'||SUBSTR(SQLERRM,1,200),--v_err_msg,
						p_created_by      => gv_interface_name
					);
					po_error_message:=' Rates insertion Problem occurs for this cost type:('||rates_check.cost_type_id||')';
					RETURN 2;
			END;

		IF rates_check.message IS NOT NULL AND lv_rates_seq IS NOT NULL THEN
			EXECUTE IMMEDIATE 'UPDATE t_inb_rates SET '||rates_check.message||' WHERE rates_id=:1' USING lv_rates_seq;
		END IF;

	END LOOP;

    IF lv_exiting_adhoc_rate_msg IS NOT NULL
    THEN
    EXECUTE IMMEDIATE 'update t_inb_keelvar_rate_stg set  error_message = error_message||:1 where json_message_id = :2 and message_id = :3'
            USING  lv_exiting_adhoc_rate_msg, pi_json_message_id,pi_message_id;
    END IF ;
	COMMIT;
	RETURN 0;


EXCEPTION
	WHEN OTHERS THEN
		po_error_message:='Problem During Rates insertion/updation Process'||SUBSTR(SQLERRM,1,200)||dbms_utility.format_error_backtrace;
		RETURN 2;
END fn_rates_exists_or_not;



PROCEDURE sp_mail_sending
(
	pi_batch_id					IN 			VARCHAR2
)
IS

	lv_mail_from          varchar2(100) := 'fip_it_support@adidas-group.com';
	lv_mail_server        varchar2(30);
	lv_mail_footer        constant varchar2(1000) := '</font></body></html>';
	lv_recip				VARCHAR2(200);

	v_connection             UTL_SMTP.connection;
	-- mime blocks (the sections of the email body that can become attachments)
	-- must be delimited by a string, this particular string is just an example
	c_mime_boundary CONSTANT VARCHAR2(256) := '-----AABCDEFBBCCC0123456789DE';

BEGIN
	--Mailing Server
	SELECT key_value
	INTO   lv_mail_server
	FROM   t_fia_config
	WHERE  key_category = 'EMAIL' AND key_name = 'HOST_NAME';

	SELECT key_value
	INTO   lv_recip
	FROM   t_fia_config
	WHERE  key_category = 'TE_RATES_NOTIFICATION' AND key_name = 'RECIEVERS';

    v_connection := UTL_SMTP.open_connection(lv_mail_server);
    UTL_SMTP.helo(v_connection, lv_mail_server);
    UTL_SMTP.mail(v_connection, lv_mail_from);

	For i IN (SELECT ''||(column_value)||'' rec FROM  xmltable(('"'|| REPLACE(lv_recip, ',', '","')|| '"')))
	LOOP
		UTL_SMTP.rcpt(v_connection, i.rec);
	END LOOP;
    UTL_SMTP.open_data(v_connection);

    UTL_SMTP.write_data(v_connection, 'From: ' || lv_mail_from || UTL_TCP.crlf);
    UTL_SMTP.write_data(v_connection, 'To: ' || lv_recip || UTL_TCP.crlf);
    UTL_SMTP.write_data(v_connection, 'Subject: '||'Keelvar Rates Upload Summary '||TO_CHAR(SYSTIMESTAMP,'YYYY-MON-DD HH24:MI:SS.FF6') || UTL_TCP.crlf);
    UTL_SMTP.write_data(v_connection, 'MIME-Version: 1.0' || UTL_TCP.crlf);
    UTL_SMTP.write_data(v_connection, 'Content-Type: multipart/mixed; boundary="' || c_mime_boundary || '"' || UTL_TCP.crlf);


    UTL_SMTP.write_data(v_connection,'This is a multi-part message in MIME format.' || UTL_TCP.crlf);
    UTL_SMTP.write_data(v_connection, '--' || c_mime_boundary || UTL_TCP.crlf);

    UTL_SMTP.write_data(v_connection, 'Content-Type: text/html "' || UTL_TCP.crlf||  UTL_TCP.crlf);
	UTL_SMTP.write_data(v_connection, 'Hi Team,</BR>');
	UTL_SMTP.write_data(v_connection, UTL_TCP.crlf||UTL_TCP.crlf);
	utl_smtp.write_data(v_connection,'<table cellspacing="0" cellpadding="0" border = 2>');

			utl_smtp.write_data(v_connection,
			  '<H3><tr>'||
			  '<td width="60"><font face="Calibri">'||' JSON Message id'||
			  '<td width="220"><font face="Calibri">'||'Batch id'||
			  '<td width="180"><font face="Calibri">'||'Total No of Records'||
			  '<td width="800"><font face="Calibri">'||'Failed Cnt'||
			  '<td width="1000"><font face="Calibri">'||'Success Cnt'||
			  '</tr></H3>'||UTL_TCP.crlf
			  )	;

		FOR i IN (SELECT json_message_id,batch_id,COUNT(1) total_no_records,COUNT(CASE WHEN status<>gv_success THEN 1 END) failed_cnt,COUNT(CASE WHEN status=gv_success THEN 1 END) success_cnt
		          FROM t_inb_keelvar_rate_stg WHERE batch_id=pi_batch_id
				  GROUP BY json_message_id,batch_id
				  )
		LOOP
			utl_smtp.write_data(v_connection,
			  '<tr>'||
			  '<td width="60"><font face="Calibri">'||i.json_message_id||
			  '<td width="220"><font face="Calibri">'||i.batch_id||
			  '<td width="180"><font face="Calibri">'||i.total_no_records||
			  '<td width="800"><font face="Calibri">'||i.failed_cnt||
			  '<td width="1000"><font face="Calibri">'||i.success_cnt||
			  '</tr>'||UTL_TCP.crlf
			  );
		END LOOP;

		utl_smtp.write_data(v_connection,'</table>');
		utl_smtp.write_data(v_connection,'</BR></BR>Note:Batch id is dynamically changed');
		UTL_SMTP.write_data(v_connection, 'Thanks &'||' Regards,');
		utl_smtp.write_data(v_connection,'</BR>FIP Team');
		UTL_SMTP.write_data(v_connection, UTL_TCP.crlf);
		UTL_SMTP.write_data(v_connection, '--' || c_mime_boundary || '--' || UTL_TCP.crlf);

		utl_smtp.close_data(v_connection);
		utl_smtp.quit(v_connection);

EXCEPTION
	WHEN OTHERS THEN
	pkg_common_util.pr_error_log
	(
		p_event_id        => NULL,
		p_error_type      => pkg_common_util.v_technical_error,
		p_error_process   => pkg_common_util.v_inb_err_process_inld,
		p_log_level       => pkg_common_util.v_error_5,
		p_log_message     => DBMS_UTILITY.FORMAT_ERROR_BACKTRACE||'-Error:'||SUBSTR(SQLERRM,1,500),--v_err_msg,
		p_created_by      => 'SP_MAIL_SENDING'
	);
END sp_mail_sending;

PROCEDURE pr_revalidate_invoice_batch
(
    no_of_days          IN NUMBER DEFAULT NULL
)
IS
    TYPE type_rates_rec IS RECORD
    (
        rates_id                t_inb_rates.rates_id%type,
        shiptype_id             t_inb_rates.shiptype_id%type,
        cost_type_id            t_inb_rates.cost_type_id%type,
        carrier_id              t_inb_rates.carrier_id%type,
        factory_id              t_inb_rates.factory_id%type,
        port_loading_id         t_inb_rates.port_loading_id%type,
        discharge_port_id       t_inb_rates.discharge_port_id%type,
        final_dest_id           t_inb_rates.final_dest_id%type,
        ship_mode_id            t_inb_rates.ship_mode_id%type,
        start_date              t_inb_rates.start_date%type,
        end_date                t_inb_rates.end_date%type,
        mcc_hub_id              t_inb_rates.mcc_hub_id%type,
        discharge_country_id    t_inb_rates.discharge_country_id%type
    );

    TYPE type_rates IS TABLE OF type_rates_rec;
    col_rates                   type_rates := type_rates();

    col_inv_id                  type_inv_id := type_inv_id();
    col_inv_id_temp             type_inv_id := type_inv_id();
    col_inv_id_cn_requested     type_inv_id := type_inv_id();

    v_statement_def         VARCHAR2 (4000):= NULL;
    v_statement_cont_line   VARCHAR2 (4000):= NULL;
    v_statement_bl_line     VARCHAR2 (4000):= NULL;
    v_statement_so          VARCHAR2 (4000):= NULL;
    v_factory_id            t_inb_rates.factory_id%type;
    v_port_loading_id       t_inb_rates.port_loading_id%type;
    v_discharge_port_id     t_inb_rates.discharge_port_id%type;
    v_final_dest_id         t_inb_rates.final_dest_id%type;
    v_cost_type_id          t_inb_rates.cost_type_id%type;
    v_start_date            t_inb_rates.start_date%type;
    v_end_date              t_inb_rates.end_date%type;
    v_ship_mode_id          t_inb_rates.ship_mode_id%type;
    v_carrier_id            t_inb_rates.carrier_id%type;
    v_shiptype_id           t_inb_rates.shiptype_id%type;
    v_mcc_hub_id            t_inb_rates.mcc_hub_id%type;
    v_discharge_country_id  t_inb_rates.discharge_country_id%type;
    v_inv_id_list           VARCHAR2 (10000) := '';
    v_flag                  BOOLEAN;
    v_element_count         NUMBER;
    v_temp_count            NUMBER;
    v_interface_name        VARCHAR2 (30) := 'PKG_TENDER_EASY_RATES_UPLOAD'; -- Package Name
    v_batch_procedure_name  VARCHAR2 (30) ;
    v_batch_event_id        NUMBER ;
    v_last_modified_by      VARCHAR2 (30) := 'PR_REVALIDATE_INVOICE_BATCH';
    v_no_of_rec_proces      NUMBER;
    v_process_id            NUMBER;
    lr_fia_conf_rec			t_fia_config%ROWTYPE;
    v_status				NUMBER;
    v_last_run              DATE;
    lv_inv_counter_value    NUMBER;
BEGIN
      v_batch_procedure_name := 'PR_REVALIDATE_INVOICE_BATCH';
      v_batch_event_id       := sq_event_id.NEXTVAL;
      v_process_id           := sq_job_id.NEXTVAL;

      IF no_of_days IS NULL
      THEN
        BEGIN
          v_status:=pkg_common_util.fn_get_fia_config_det
                    (
                        pi_key_category		=> 'BATCH_JOB',
                        pi_key_name			=> 'TE_RATES_UPLOAD',
                        po_config_rec		=> lr_fia_conf_rec
                    );
          v_last_run:= TO_DATE(lr_fia_conf_rec.key_value, 'DD-MON-YYYY HH24:MI:SS');
        EXCEPTION
        WHEN OTHERS THEN
            v_last_run := TRUNC(SYSDATE - 1);
        END;
      ELSE
          v_last_run := TRUNC(SYSDATE - no_of_days);
      END IF;

 -- log event into t_fia_event_log table with Started status
      pkg_common_util.pr_event_log (
         p_event_id          => v_batch_event_id,
         p_process_id        => v_process_id,
         p_proc_name         => v_batch_procedure_name,
         p_no_of_rec_proce   => 0,
         p_status            => pkg_common_util.v_status_start,
         p_process_name      => v_interface_name,
         p_last_modified_by  => v_last_modified_by);

-- retrieving entries from rates and rates details to apply for the invoices
--GLC 194 - cost type 253 and 268 added
    SELECT
        rates_id,
        shiptype_id,
        cost_type_id,
        carrier_id,
        factory_id,
        port_loading_id,
        discharge_port_id,
        final_dest_id,
        ship_mode_id,
        r.start_date,
        r.end_date,
        r.mcc_hub_id,
        r.discharge_country_id
    BULK COLLECT INTO
        col_rates
    FROM
        t_inb_rates r
    WHERE
        active_status = 'Y'
        AND   cost_type_id IS NOT NULL
        AND   ship_mode_id IN(pkg_common_util.v_ocean_shipmode_1,pkg_common_util.v_truck_shipmode_2,pkg_common_util.v_air_shipmode_3)
        AND   (
            r.creation_date > v_last_run
            OR    r.modification_date > v_last_run
        )
    UNION
    SELECT
        distinct r.rates_id,
        shiptype_id,
        rd.cost_type_id,
        carrier_id,
        factory_id,
        CASE
                WHEN rd.cost_type_id IN (
                    174,175,176,177,178,179,253
                ) THEN NULL
                ELSE port_loading_id
            END,
        CASE
                WHEN rd.cost_type_id IN (
                    166,168,169,170,171,172,173,181,182
                ) THEN NULL
                ELSE discharge_port_id
            END,
        CASE
                WHEN rd.cost_type_id IN (
                    166,168,169,170,171,172,173,174,175,
                    176,177,178,180, 181,182, 209,210,211,
                    212,213,214,215,217,218,219,220,221,222,
                    223,225,226,227,228,229,230,231,268
                ) THEN NULL
                ELSE final_dest_id
            END,
        ship_mode_id,
        r.start_date,
        r.end_date,
        r.mcc_hub_id,
        r.discharge_country_id
    FROM
        t_inb_rates r,
        t_inb_rates_details rd
    WHERE
        r.cost_type_id IS NULL
        AND   r.active_status = 'Y'
        AND   rd.active_status = 'Y'
        AND   r.ship_mode_id IN(pkg_common_util.v_ocean_shipmode_1,pkg_common_util.v_truck_shipmode_2,pkg_common_util.v_air_shipmode_3)
        AND   r.rates_id = rd.rates_id
        AND   (
            r.creation_date > v_last_run
            OR    r.modification_date > v_last_run
        );

 	FOR rec_rates IN 1 .. col_rates.COUNT
	LOOP
        BEGIN
            v_factory_id            :=col_rates(rec_rates).factory_id;
            v_port_loading_id       :=col_rates(rec_rates).port_loading_id;
            v_discharge_port_id     :=col_rates(rec_rates).discharge_port_id;
            v_final_dest_id         :=col_rates(rec_rates).final_dest_id;
            v_cost_type_id          :=col_rates(rec_rates).cost_type_id;
            v_start_date            :=col_rates(rec_rates).start_date;
            v_end_date              :=col_rates(rec_rates).end_date;
            v_ship_mode_id          :=col_rates(rec_rates).ship_mode_id;
            v_carrier_id            :=col_rates(rec_rates).carrier_id;
            v_shiptype_id           :=col_rates(rec_rates).shiptype_id;
            v_mcc_hub_id            :=col_rates(rec_rates).mcc_hub_id;
            v_discharge_country_id  :=col_rates(rec_rates).discharge_country_id;
            v_flag                  := false;

-- preparing query to get the invoices applicable for the rates added
            v_statement_def := 'SELECT DISTINCT
                                    inv_id
                                FROM
                                    t_inb_invoice inv
                                WHERE
                                    inv_version = '||pkg_common_util.v_inb_inv_version_def||'
                                    AND   active_status = '''||pkg_common_util.v_y_status||'''
                                    AND   IS_CANCELLED_CN IS NULL
									AND status=320
                                    AND   inv_credit_note_indicator = '''||pkg_common_util.v_inv_indicator||'''
                                    AND   (
                                        invoice_status IS NULL
                                        OR    invoice_status IN (
                                            5,
                                            12,
                                            14
                                        )
                                    )
                                    AND   carrier_id = '||v_carrier_id||'
                                    AND   ship_mode_id = '||v_ship_mode_id||'
                                    AND exists ( ';

            v_statement_cont_line := ' SELECT
                                            invc.cost_type_id
                                        FROM
                                            t_inb_inv_cont_line_item invc
                                        WHERE
                                            inv.inv_id = invc.inv_id
                                            AND   invc.inv_version = '||pkg_common_util.v_inb_inv_version_def||'
                                            AND   invc.cost_type_id = '||v_cost_type_id||'
                                            AND   invc.active_status = '''||pkg_common_util.v_y_status||'''';

   --PRB0052824 Automatic re-validation for DND invoices after rate update
   IF v_cost_type_id<>23 THEN
	v_statement_cont_line :=  v_statement_cont_line || ' AND   invc.cost_type_id = '||v_cost_type_id;
	ELSE
	v_statement_cont_line :=  v_statement_cont_line || ' AND   invc.cost_type_id IN (18,19,21,22,23)';
    END IF;

            v_statement_bl_line := ' SELECT
                                        invb.cost_type_id
                                    FROM
                                        t_inb_inv_bl_line_item invb
                                    WHERE
                                        inv.inv_id = invb.inv_id
                                        AND   invb.inv_version = '||pkg_common_util.v_inb_inv_version_def||'
                                        AND   invb.cost_type_id = '||v_cost_type_id||'
                                        AND   invb.active_status = '''||pkg_common_util.v_y_status||'''';

            v_statement_so := ' SELECT
                                    invsl.cost_type_id
                                FROM
                                    t_inb_inv_so_line_item invsl,
                                    t_inb_inv_so invs
                                WHERE
                                    inv.inv_id = invsl.inv_id
                                    AND   invs.inv_id = invsl.inv_id
                                    AND   invsl.inv_so_id = invs.inv_so_id
                                    AND   invsl.inv_version = '||pkg_common_util.v_inb_inv_version_def||'
                                    AND   invs.inv_version = '||pkg_common_util.v_inb_inv_version_def||'
                                    AND   invsl.cost_type_id = '||v_cost_type_id||'
                                    AND   invs.active_status = '''||pkg_common_util.v_y_status||'''
                                    AND   invsl.active_status = '''||pkg_common_util.v_y_status||'''';

            IF v_ship_mode_id = pkg_common_util.v_ocean_shipmode_1
            THEN
                v_statement_def := v_statement_def||v_statement_cont_line||' UNION '||v_statement_bl_line||')';
            ELSIF v_ship_mode_id = pkg_common_util.v_air_shipmode_3
            THEN
                v_statement_def := v_statement_def||v_statement_bl_line||')';
            END IF;

            IF v_factory_id IS NOT NULL
            THEN
                v_statement_def := v_statement_def||' AND inv.factory_id = '||v_factory_id;
            END IF;

            IF v_port_loading_id IS NOT NULL
            THEN
                IF v_ship_mode_id = pkg_common_util.v_truck_shipmode_2
                THEN
                    v_statement_def := v_statement_def||v_statement_bl_line||' UNION '||v_statement_so||' AND invs.origin_port_id = '||v_port_loading_id;
                    v_flag := true;
                ELSE
                    v_statement_def := v_statement_def||' AND inv.trans_origin_port_id = '||v_port_loading_id;
                END IF;
            END IF;

            IF v_discharge_port_id IS NOT NULL
            THEN
                IF v_ship_mode_id = pkg_common_util.v_truck_shipmode_2
                THEN
                    IF NOT v_flag
                    THEN
                        v_statement_def := v_statement_def||v_statement_bl_line||' UNION '||v_statement_so||' AND invs.destination_port_id = '||v_discharge_port_id||')';
                        v_flag := true;
                    ELSE
                        v_statement_def := v_statement_def||' AND invs.destination_port_id = '||v_discharge_port_id||')';
                    END IF;
                ELSE
                    v_statement_def := v_statement_def||' AND inv.trans_dest_port_id = '||v_discharge_port_id;
                END IF;
            ELSIF v_ship_mode_id = pkg_common_util.v_truck_shipmode_2 AND v_flag
            THEN
                v_statement_def := v_statement_def||')';
            END IF;

            IF v_final_dest_id IS NOT NULL
            THEN
                IF v_ship_mode_id = pkg_common_util.v_truck_shipmode_2 AND NOT v_flag
                THEN
                    v_statement_def := v_statement_def||v_statement_bl_line||' UNION '||v_statement_so||') AND inv.trans_final_dest_city_id = '||v_final_dest_id;
                    v_flag := true;
                ELSE
                    v_statement_def := v_statement_def||' AND inv.trans_final_dest_city_id = '||v_final_dest_id;
                END IF;
            END IF;

            IF v_ship_mode_id = pkg_common_util.v_truck_shipmode_2 AND NOT v_flag
            THEN
                v_statement_def := v_statement_def||v_statement_bl_line||' UNION '||v_statement_so||')';
            END IF;

            IF v_mcc_hub_id IS NOT NULL
            THEN
                v_statement_def := v_statement_def||' AND inv.mcc_hub_id = '||v_mcc_hub_id;
            END IF;

            IF v_discharge_country_id IS NOT NULL AND v_ship_mode_id <> pkg_common_util.v_truck_shipmode_2
            THEN
                v_statement_def := v_statement_def||' AND inv.dest_ctry_id = '||v_discharge_country_id;
            END IF;

            IF v_ship_mode_id = pkg_common_util.v_ocean_shipmode_1
            THEN
                v_statement_def := v_statement_def||' AND shiptype_id = '||v_shiptype_id;
            END IF;
            EXECUTE IMMEDIATE v_statement_def BULK COLLECT INTO col_inv_id_temp;
            col_inv_id := col_inv_id MULTISET UNION DISTINCT col_inv_id_temp;

        END;
    END LOOP;

        IF col_inv_id IS NOT NULL THEN
-- collecting invoices which are in CN Requested status to update back the status to CN Requested if the status becomes Assigned and Disputed Internal after Revalidating
            SELECT
                inv_id
            BULK COLLECT INTO
                col_inv_id_cn_requested
            FROM
                t_inb_invoice
            WHERE
                inv_id IN (SELECT column_value from TABLE(col_inv_id))
                and invoice_status = pkg_common_util.v_cn_requested_status;

            v_temp_count := TRUNC(col_inv_id.COUNT/100);
            v_inv_id_list := '';

            FOR counter IN 1 .. col_inv_id.COUNT
            LOOP

-- passing 100 entries at a time to revalidate invoice
            BEGIN
             lv_inv_counter_value := 0;
            SELECT Inv_id INTO lv_inv_counter_value FROM t_inb_invoice WHERE status = 320 AND invoice_status IN (5,12,14) AND inv_id=col_inv_id(counter);
            IF lv_inv_counter_value>0 THEN
            v_inv_id_list := v_inv_id_list||','||col_inv_id(counter);
                IF v_temp_count >= 1 and MOD(counter,100) = 0 THEN
                    v_inv_id_list := LTRIM(v_inv_id_list,',');
                    PKG_LOAD_INB_INV_VERIFICATION.pr_revalidate_invoice(v_inv_id_list,v_last_modified_by);
                    v_inv_id_list := '';
                    v_temp_count := v_temp_count - 1;
                ELSIF v_temp_count = 0 AND col_inv_id.NEXT(counter) IS NULL THEN
                    v_inv_id_list := LTRIM(v_inv_id_list,',');
                    PKG_LOAD_INB_INV_VERIFICATION.pr_revalidate_invoice(v_inv_id_list,v_last_modified_by);
                END IF;
            END IF;
            EXCEPTION
                WHEN OTHERS THEN
                 pkg_common_util.pr_event_log (
                     p_event_id          => v_batch_event_id,
                     p_process_id        => v_process_id,
                     p_proc_name         => v_batch_procedure_name,
                     p_no_of_rec_proce   => col_inv_id.count,
                     p_status            => pkg_common_util.v_status_error,
                     p_error_message     => SUBSTR(SQLERRM,1,200),
                     p_process_name      => v_interface_name,
                     p_last_modified_by  => v_last_modified_by);
            END;
            END LOOP;
        END IF;

-- Updating status for the invoices which were in CN Requested but updated to Assigned or Disputed internal after revalidating invoice
        FORALL idx IN col_inv_id_cn_requested.first..col_inv_id_cn_requested.last
            UPDATE t_inb_invoice
                SET
                    job_id = v_process_id,
                    last_modified_by = v_last_modified_by,
                    invoice_status =
                        CASE
                            WHEN invoice_status = pkg_common_util.v_assigned_status
                                 OR invoice_status = pkg_common_util.v_disputed_internal THEN pkg_common_util.v_cn_requested_status
                        END
            WHERE
                inv_id = col_inv_id_cn_requested(idx)
                AND   invoice_status IN (
                    pkg_common_util.v_assigned_status,
                    pkg_common_util.v_disputed_internal
                );

        UPDATE t_fia_config
            SET
                key_value = TO_CHAR(SYSDATE, 'DD-MON-YYYY HH24:MI:SS')
				WHERE  key_category = 'BATCH_JOB'
            AND   key_name = 'TE_RATES_UPLOAD';

        COMMIT;

       pkg_common_util.pr_event_log (
         p_event_id          => v_batch_event_id,
         p_process_id        => v_process_id,
         p_proc_name         => v_batch_procedure_name,
         p_no_of_rec_proce   => col_inv_id.count,
         p_status            => pkg_common_util.v_status_end,
         p_process_name      => v_interface_name,
         p_last_modified_by  => v_last_modified_by);

EXCEPTION
	WHEN OTHERS THEN
         pkg_common_util.pr_event_log (
             p_event_id          => v_batch_event_id,
             p_process_id        => v_process_id,
             p_proc_name         => v_batch_procedure_name,
             p_no_of_rec_proce   => col_inv_id.count,
             p_status            => pkg_common_util.v_status_error,
             p_error_message     => SUBSTR(SQLERRM,1,200),
             p_process_name      => v_interface_name,
             p_last_modified_by  => v_last_modified_by);
END pr_revalidate_invoice_batch;



PROCEDURE sp_dd_rates_checking
(
	pi_json_message_id 			IN		VARCHAR2,
	pi_batch_id					IN		VARCHAR2
)
IS
	lv_count					NUMBER;
BEGIN
	--Update sequence 1 related DDS Flag to other sequences of same set.
	UPDATE t_inb_keelvar_rate_stg stg
	SET dnd_all_combined=
	(
		SELECT inq.dnd_all_combined
		FROM
		(
			SELECT dd_group_id,MAX(dnd_all_combined) dnd_all_combined
			FROM t_inb_keelvar_rate_stg
			WHERE matrix_type='OF_FCL_DnD'
				  AND status = gv_inprocess_status
				  AND batch_id=pi_batch_id
				  AND json_message_id=pi_json_message_id
				  AND dnd_sequence=1
				  AND dnd_all_combined IS NOT NULL
			GROUP BY dd_group_id
		) inq
		WHERE inq.dd_group_id=stg.dd_group_id
	)
	WHERE EXISTS
	(
		SELECT inq.dnd_all_combined
		FROM
		(
			SELECT dd_group_id,MAX(dnd_all_combined) dnd_all_combined
			FROM t_inb_keelvar_rate_stg
			WHERE matrix_type='OF_FCL_DnD'
				  AND status = gv_inprocess_status
				  AND batch_id=pi_batch_id
				  AND json_message_id=pi_json_message_id
				  AND dnd_sequence=1
				  AND dnd_all_combined IS NOT NULL
			GROUP BY dd_group_id
		) inq
		WHERE inq.dd_group_id=stg.dd_group_id
	)
	AND matrix_type='OF_FCL_DnD'
	  AND status = gv_inprocess_status
	  AND batch_id=pi_batch_id
	  AND json_message_id=pi_json_message_id
	  AND dnd_sequence<>1;



	UPDATE  t_inb_keelvar_rate_stg SET status=gv_mandatory_fields_failed,last_modified_by='Keelvar',error_message=RTRIM(LTRIM(error_message||'|'||'Invalid DDS Combination Flag','|'),'|')
	WHERE dd_group_id IN (
	SELECT dd_group_id
	FROM  t_inb_keelvar_rate_stg
	WHERE matrix_type in ('OF_FCL_DnD','OF_FCL_DnD_ADHOC')
		  AND status IN (gv_inprocess_status,gv_mandatory_fields_failed)
		  AND batch_id=pi_batch_id
		  AND json_message_id=pi_json_message_id
		  AND NVL(dnd_all_combined,'-') NOT IN ('Demurrage + Detention + Port Storage','Demurrage + Detention Only','Not Combined')
	GROUP BY   dd_group_id
	)
	AND  matrix_type in ('OF_FCL_DnD','OF_FCL_DnD_ADHOC')
		  AND status IN (gv_inprocess_status,gv_mandatory_fields_failed)
		  AND batch_id=pi_batch_id
		  AND json_message_id=pi_json_message_id;
	COMMIT;


	---Inproper Sequencing
	UPDATE t_inb_keelvar_rate_stg SET status=gv_mandatory_fields_failed,last_modified_by='Keelvar',error_message=RTRIM(LTRIM(error_message||'|'||'Data set should start with sequence 1','|'),'|')
	WHERE dd_group_id IN (
	SELECT DISTINCT dd_group_id
	FROM  t_inb_keelvar_rate_stg
	WHERE matrix_type in ('OF_FCL_DnD','OF_FCL_DnD_ADHOC')
		  AND status IN (gv_inprocess_status,gv_mandatory_fields_failed)
		  AND batch_id=pi_batch_id
		  AND json_message_id=pi_json_message_id
	MINUS
	SELECT DISTINCT dd_group_id
	FROM  t_inb_keelvar_rate_stg
	WHERE matrix_type in ('OF_FCL_DnD','OF_FCL_DnD_ADHOC')
		  AND status IN (gv_inprocess_status,gv_mandatory_fields_failed)
		  AND batch_id=pi_batch_id
		  AND json_message_id=pi_json_message_id
		  AND dnd_sequence=1)
	AND  matrix_type in ('OF_FCL_DnD','OF_FCL_DnD_ADHOC')
		  AND status IN (gv_inprocess_status,gv_mandatory_fields_failed)
		  AND batch_id=pi_batch_id
		  AND json_message_id=pi_json_message_id;
	COMMIT;

	---Inproper sequencing order or repeating same sequence
	UPDATE  t_inb_keelvar_rate_stg SET status=gv_mandatory_fields_failed,last_modified_by='Keelvar',error_message=RTRIM(LTRIM(error_message||'|'||'Data set has improper sequence order or same sequence is repeated or empty sequence','|'),'|')
	WHERE dd_group_id IN (
	SELECT dd_group_id
	FROM  t_inb_keelvar_rate_stg
	WHERE matrix_type in ('OF_FCL_DnD','OF_FCL_DnD_ADHOC')
		  AND status IN (gv_inprocess_status,gv_mandatory_fields_failed)
		  AND batch_id=pi_batch_id
		  AND json_message_id=pi_json_message_id
	GROUP BY   dd_group_id
	HAVING COUNT(1)<>COUNT(DISTINCT dnd_sequence)
	)
	AND  matrix_type in ('OF_FCL_DnD','OF_FCL_DnD_ADHOC')
		  AND status IN (gv_inprocess_status,gv_mandatory_fields_failed)
		  AND batch_id=pi_batch_id
		  AND json_message_id=pi_json_message_id;
	COMMIT;

	--Mandatory Fields checking...
	UPDATE  t_inb_keelvar_rate_stg stg SET
    (status,error_message,last_modified_by)=
    (
        SELECT gv_mandatory_fields_failed,RTRIM(LTRIM(stg.error_message||'|'||error_messages,'|'),'|'),'Keelvar'
        FROM
		(
			SELECT dd_group_id,
			CASE WHEN (COUNT(1)<>COUNT(carrier_id) OR COUNT(DISTINCT carrier_id)>1) THEN 'Data set should have same carrier or provide valid carrier|' END||
			CASE WHEN (COUNT(1)<>COUNT(dest_cntry_id) OR COUNT(DISTINCT dest_cntry_id)>1) THEN 'Data set should have same Dest country or provide valid Dest country|' END||
			CASE WHEN COUNT(DISTINCT CASE WHEN dest_port_car IS NOT NULL THEN dest_port_car END)<>COUNT(DISTINCT dest_port_id) THEN 'Data set should have same Dest Port or provide valid Dest|' END||
			CASE WHEN  COUNT(DISTINCT currency_id)>1 THEN 'Data set should have same Currency|' END||
			CASE WHEN  COUNT(CASE WHEN currency_id IS NULL THEN 1 END)>0 THEN 'Provide valid Currency|' END||
			CASE WHEN  (COUNT(1)<>COUNT(dnd_all_combined) OR COUNT(DISTINCT dnd_all_combined)>1) THEN 'Data set should have same DDS Flag|' END			error_messages
			FROM  t_inb_keelvar_rate_stg
			WHERE matrix_type in ('OF_FCL_DnD','OF_FCL_DnD_ADHOC')
				  AND status IN (gv_inprocess_status,gv_mandatory_fields_failed)
				  AND batch_id=pi_batch_id
				  AND json_message_id=pi_json_message_id
			GROUP BY   dd_group_id
		) ins
		WHERE ins.error_messages IS NOT NULL
			  AND ins.dd_group_id=stg.dd_group_id
    )
    WHERE EXISTS
    (
        SELECT 1
        FROM (
        SELECT dd_group_id,
        CASE WHEN (COUNT(1)<>COUNT(carrier_id) OR COUNT(DISTINCT carrier_id)>1) THEN 'Data set should have same carrier or provide valid carrier|' END||
        CASE WHEN (COUNT(1)<>COUNT(dest_cntry_id) OR COUNT(DISTINCT dest_cntry_id)>1) THEN 'Data set should have same Dest country or provide valid Dest country|' END||
        CASE WHEN COUNT(DISTINCT CASE WHEN dest_port_car IS NOT NULL THEN dest_port_car END)<>COUNT(DISTINCT dest_port_id) THEN 'Data set should have same Dest Port or provide valid Dest|' END||
        CASE WHEN  COUNT(DISTINCT currency_id)>1 THEN 'Data set should have same Currency|' END||
		CASE WHEN  COUNT(CASE WHEN currency_id IS NULL THEN 1 END)>0 THEN 'Provide valid Currency|' END||
		CASE WHEN (COUNT(1)<>COUNT(dnd_all_combined) OR COUNT(DISTINCT dnd_all_combined)>1) THEN 'Data set should have same DD Comb Flag or provide valid Dest|' END 	error_messages
        FROM  t_inb_keelvar_rate_stg
        WHERE matrix_type in ('OF_FCL_DnD','OF_FCL_DnD_ADHOC')
              AND status IN (gv_inprocess_status,gv_mandatory_fields_failed)
              AND batch_id=pi_batch_id
              AND json_message_id=pi_json_message_id
        GROUP BY   dd_group_id
		) ins
    WHERE ins.error_messages IS NOT NULL
    AND ins.dd_group_id=stg.dd_group_id
	)
	AND  matrix_type in ('OF_FCL_DnD','OF_FCL_DnD_ADHOC')
		  AND status IN (gv_inprocess_status,gv_mandatory_fields_failed)
		  AND batch_id=pi_batch_id
		  AND json_message_id=pi_json_message_id;
	COMMIT;

	--DD Countries only having Ports....
	UPDATE t_inb_keelvar_rate_stg
	SET status=gv_mandatory_fields_failed,last_modified_by='Keelvar',error_message=RTRIM(LTRIM(error_message||'|'||'Destination Port based cost is not applicable to <'||dest_cntry||'>','|'),'|')
	WHERE dd_group_id IN
	(
	SELECT DISTINCT dd_group_id
	FROM  t_inb_keelvar_rate_stg
	WHERE  matrix_type in ('OF_FCL_DnD','OF_FCL_DnD_ADHOC')
		  AND status IN (gv_inprocess_status,gv_mandatory_fields_failed)
		  AND batch_id=pi_batch_id
		  AND json_message_id=pi_json_message_id
		  AND dest_cntry IS NOT NULL
		  AND INSTR(','||gv_dd_countries||',',','||dest_cntry||',')=0
		  AND dest_port_car IS NOT NULL
	) AND matrix_type in ('OF_FCL_DnD','OF_FCL_DnD_ADHOC')
		  AND status IN (gv_inprocess_status,gv_mandatory_fields_failed)
		  AND batch_id=pi_batch_id
		  AND json_message_id=pi_json_message_id;
	COMMIT;


	UPDATE t_inb_keelvar_rate_stg
	SET status=gv_mandatory_fields_failed,last_modified_by='Keelvar',error_message=RTRIM(LTRIM(error_message||'|'||' Destination Port is Mandatory for <'||gv_dd_countries||'>','|'),'|')
	WHERE dd_group_id IN
	(
	SELECT DISTINCT dd_group_id
	FROM  t_inb_keelvar_rate_stg
	WHERE  matrix_type in ('OF_FCL_DnD','OF_FCL_DnD_ADHOC')
		  AND status IN (gv_inprocess_status,gv_mandatory_fields_failed)
		  AND batch_id=pi_batch_id
		  AND json_message_id=pi_json_message_id
		  AND dest_cntry IS NOT NULL
		  AND INSTR(','||gv_dd_countries||',',','||dest_cntry||',')>0
		  AND dest_port_car IS NULL
	) AND matrix_type in ('OF_FCL_DnD','OF_FCL_DnD_ADHOC')
		  AND status IN (gv_inprocess_status,gv_mandatory_fields_failed)
		  AND batch_id=pi_batch_id
		  AND json_message_id=pi_json_message_id;
	COMMIT;

	--Cost type data is checking...
	UPDATE t_inb_keelvar_rate_stg SET status=gv_duplicate_records,error_message=RTRIM(LTRIM(error_message||'|'||'Atleast One cost type combination should be present ','|'),'|')
	WHERE dd_group_id IN
	(
	SELECT DISTINCT dd_group_id
	FROM  t_inb_keelvar_rate_stg
	WHERE matrix_type in ('OF_FCL_DnD','OF_FCL_DnD_ADHOC')
		  AND status IN (gv_inprocess_status,gv_mandatory_fields_failed)
		  AND batch_id=pi_batch_id
		  AND json_message_id=pi_json_message_id
		  AND dnd_dem_20gp_1020 IS NULL AND dnd_dem_40gp_1020 IS NULL AND dnd_dem_40hc_1020 IS NULL AND dnd_dem_45hc_1020 IS NULL
		  AND dnd_det_20gp_1021 IS NULL AND dnd_det_40gp_1021 IS NULL AND dnd_det_40hc_1021 IS NULL AND dnd_det_45hc_1021 IS NULL
		  AND dnd_prtstrg_20gp_1023 IS NULL AND dnd_prtstrg_40gp_1023 IS NULL AND dnd_prtstrg_40hc_1023 IS NULL AND dnd_prtstrg_45hc_1023 IS NULL
	) AND matrix_type in ('OF_FCL_DnD','OF_FCL_DnD_ADHOC')
		  AND status IN (gv_inprocess_status,gv_mandatory_fields_failed)
		  AND batch_id=pi_batch_id
		  AND json_message_id=pi_json_message_id
		 ;
	COMMIT;


--'Demurrage + Detention + Port Storage','Demurrage + Detention Only','Not Combined'
	--DD Flag based check
	UPDATE t_inb_keelvar_rate_stg SET status=gv_mandatory_fields_failed,last_modified_by='Keelvar',error_message=RTRIM(LTRIM(error_message||'|'||'Invalid Combinations are present for DDS flag <'||dnd_all_combined||'>','|'),'|')
	WHERE dd_group_id IN
	(
	SELECT DISTINCT dd_group_id
	FROM  t_inb_keelvar_rate_stg
	WHERE matrix_type in ('OF_FCL_DnD','OF_FCL_DnD_ADHOC')
		  AND status IN (gv_inprocess_status,gv_mandatory_fields_failed)
		  AND batch_id=pi_batch_id
		  AND json_message_id=pi_json_message_id
		  AND
		  (
		  -- (
		   -- dnd_all_combined=''
		   -- AND (dnd_dem_from_1020 IS NOT NULL OR dnd_dem_to_1020 IS NOT NULL )
		   -- AND dnd_dem_20gp_1020 IS NOT NULL AND dnd_dem_40gp_1020 IS NOT NULL
		   -- AND dnd_dem_40hc_1020 IS NOT NULL AND dnd_dem_45hc_1020 IS NOT NULL
		   -- )
		  -- OR
		  (
		  dnd_all_combined IN ('Demurrage + Detention + Port Storage','Demurrage + Detention Only')
		  AND
		  (dnd_det_from_1021 IS NOT NULL OR dnd_det_to_1021 IS NOT NULL
		  OR   dnd_det_20gp_1021 IS NOT NULL OR dnd_det_40gp_1021 IS NOT NULL
		  OR dnd_det_40hc_1021 IS NOT NULL OR dnd_det_45hc_1021 IS NOT NULL
		  )
		  )
		  OR
		  (dnd_all_combined IN ('Demurrage + Detention + Port Storage')
		  AND (dnd_prtstrg_from_1023 IS NOT NULL OR dnd_prtstrg_to_1023 IS NOT NULL
		  OR  dnd_prtstrg_20gp_1023 IS NOT NULL OR dnd_prtstrg_40gp_1023 IS NOT NULL
		  OR dnd_prtstrg_40hc_1023 IS NOT NULL OR dnd_prtstrg_45hc_1023 IS NOT NULL)
		  )
		  OR
		  (
			dnd_all_combined IN ('Not Combined','Demurrage + Detention Only','Demurrage + Detention + Port Storage')
			--AND ((dnd_dem_from_1020 IS NOT NULL OR dnd_dem_to_1020 IS NOT NULL OR AND dnd_sequence=1)
			AND ((dnd_dem_from_1020 IS NULL OR dnd_dem_to_1020 IS NULL OR dnd_dem_20gp_1020 IS NULL OR dnd_dem_40gp_1020 IS NULL
		          OR dnd_dem_40hc_1020 IS NULL OR dnd_dem_45hc_1020 IS NULL) AND dnd_sequence=1)
		  )
		  OR
		  (
			dnd_all_combined IN ('Not Combined')
			--AND ((dnd_det_from_1021 IS NOT NULL OR dnd_det_to_1021 IS NOT NULL) AND dnd_sequence=1)
			AND ((dnd_det_from_1021 IS NULL OR dnd_det_to_1021 IS NULL OR dnd_det_20gp_1021 IS NULL OR dnd_det_40gp_1021 IS NULL
				OR dnd_det_40hc_1021 IS NULL OR dnd_det_45hc_1021 IS NULL) AND dnd_sequence=1)
		  )
		  OR
		  (
			dnd_all_combined IN ('Not Combined','Demurrage + Detention Only')
			--AND ((dnd_prtstrg_from_1023 IS NOT NULL OR dnd_prtstrg_to_1023 IS NOT NULL) AND dnd_sequence=1)
			AND ((dnd_prtstrg_from_1023 IS NULL OR dnd_prtstrg_to_1023 IS NULL OR dnd_prtstrg_20gp_1023 IS NULL OR dnd_prtstrg_40gp_1023 IS NULL
				 OR dnd_prtstrg_40hc_1023 IS NULL OR dnd_prtstrg_45hc_1023 IS NULL) AND dnd_sequence=1)
		  )
		  )
	) AND matrix_type in ('OF_FCL_DnD','OF_FCL_DnD_ADHOC')
		  AND status IN (gv_inprocess_status,gv_mandatory_fields_failed)
		  AND batch_id=pi_batch_id
		  AND json_message_id=pi_json_message_id		  ;
	COMMIT;

	--Ranges are missing
	UPDATE t_inb_keelvar_rate_stg SET status=gv_mandatory_fields_failed,last_modified_by='Keelvar',error_message=error_message||'|'||dnd_all_combined||' based cost type data or ranges are missed '
	WHERE dd_group_id IN
	(
		SELECT DISTINCT dd_group_id
		FROM  t_inb_keelvar_rate_stg
		WHERE matrix_type in ('OF_FCL_DnD','OF_FCL_DnD_ADHOC')
			  AND status IN (gv_inprocess_status,gv_mandatory_fields_failed)
			  AND batch_id=pi_batch_id
			  AND json_message_id=pi_json_message_id
			  AND
			  (
			  (
			   dnd_all_combined IN ('Not Combined','Demurrage + Detention Only','Demurrage + Detention + Port Storage')
			   AND
			   (
			          (dnd_dem_from_1020 IS NOT NULL AND dnd_dem_to_1020 IS NOT NULL )
			    )
			   AND
			   (dnd_dem_20gp_1020 IS NULL OR dnd_dem_40gp_1020 IS NULL OR dnd_dem_40hc_1020 IS NULL OR dnd_dem_45hc_1020 IS NULL)
			   )
			  )
	) AND matrix_type='OF_FCL_DnD'
		  AND status IN (gv_inprocess_status,gv_mandatory_fields_failed)
		  AND batch_id=pi_batch_id
		  AND json_message_id=pi_json_message_id ;
	COMMIT;

	UPDATE t_inb_keelvar_rate_stg SET status=gv_mandatory_fields_failed,last_modified_by='Keelvar',error_message=RTRIM(LTRIM(error_message||'|One or more rates are missing for <Detention>','|'),'|')
	WHERE dd_group_id IN
	(
		SELECT DISTINCT dd_group_id
		FROM  t_inb_keelvar_rate_stg
		WHERE matrix_type='OF_FCL_DnD'
			  AND status IN (gv_inprocess_status,gv_mandatory_fields_failed)
			  AND batch_id=pi_batch_id
			  AND json_message_id=pi_json_message_id
			  AND
			  (
			   (
			   dnd_all_combined IN ('Not Combined')
			   AND
			   (
			            (dnd_det_from_1021 IS NOT NULL AND dnd_det_to_1021 IS NOT NULL )
			   ) AND (dnd_det_20gp_1021 IS NULL OR dnd_det_40gp_1021 IS NULL OR dnd_det_40hc_1021 IS NULL OR dnd_det_45hc_1021 IS NULL)
			  )
			  )
	) AND matrix_type='OF_FCL_DnD'
		  AND status IN (gv_inprocess_status,gv_mandatory_fields_failed)
		  AND batch_id=pi_batch_id
		  AND json_message_id=pi_json_message_id ;
	COMMIT;

	UPDATE t_inb_keelvar_rate_stg SET status=gv_mandatory_fields_failed,last_modified_by='Keelvar',error_message=RTRIM(LTRIM(error_message||'|One or more rates are missing for <Local Port storage>','|'),'|')
	WHERE dd_group_id IN
	(
		SELECT DISTINCT dd_group_id
		FROM  t_inb_keelvar_rate_stg
		WHERE matrix_type='OF_FCL_DnD'
			  AND status IN (gv_inprocess_status,gv_mandatory_fields_failed)
			  AND batch_id=pi_batch_id
			  AND json_message_id=pi_json_message_id
			  AND
			  (
			  (
			   dnd_all_combined IN ('Not Combined','Demurrage + Detention Only')
			   AND
			   (
			    (        dnd_prtstrg_from_1023 IS NOT NULL AND dnd_prtstrg_to_1023 IS NOT NULL )
				) AND (dnd_prtstrg_20gp_1023 IS NULL OR dnd_prtstrg_40gp_1023 IS NULL OR dnd_prtstrg_40hc_1023 IS NULL OR dnd_prtstrg_45hc_1023 IS NULL)
			  )
			  )
	) AND matrix_type='OF_FCL_DnD'
		  AND status IN (gv_inprocess_status,gv_mandatory_fields_failed)
		  AND batch_id=pi_batch_id
		  AND json_message_id=pi_json_message_id ;
	COMMIT;


	UPDATE t_inb_keelvar_rate_stg SET status=gv_mandatory_fields_failed,last_modified_by='Keelvar',error_message=RTRIM(LTRIM(error_message||'|Ranges are missing for <Demurrage>','|'),'|')
	WHERE dd_group_id IN
	(
		SELECT DISTINCT dd_group_id
		FROM  t_inb_keelvar_rate_stg
		WHERE matrix_type='OF_FCL_DnD'
			  AND status IN (gv_inprocess_status,gv_mandatory_fields_failed)
			  AND batch_id=pi_batch_id
			  AND json_message_id=pi_json_message_id
			  AND
			  (
			  (
			   dnd_all_combined IN ('Not Combined','Demurrage + Detention Only','Demurrage + Detention + Port Storage')
			   AND
			   (
				  (dnd_dem_from_1020 IS NULL AND dnd_dem_to_1020 IS NULL )
			   )
			   AND
			   (dnd_dem_20gp_1020 IS NOT NULL OR dnd_dem_40gp_1020 IS NOT NULL OR dnd_dem_40hc_1020 IS NOT NULL OR dnd_dem_45hc_1020 IS NOT NULL)
			   )
			  )
	) AND matrix_type='OF_FCL_DnD'
		  AND status IN (gv_inprocess_status,gv_mandatory_fields_failed)
		  AND batch_id=pi_batch_id
		  AND json_message_id=pi_json_message_id ;
	COMMIT;

	UPDATE t_inb_keelvar_rate_stg SET status=gv_mandatory_fields_failed,last_modified_by='Keelvar',error_message=RTRIM(LTRIM(error_message||'|Ranges are missing for <Detention>','|'),'|')
	WHERE dd_group_id IN
	(
		SELECT DISTINCT dd_group_id
		FROM  t_inb_keelvar_rate_stg
		WHERE matrix_type='OF_FCL_DnD'
			  AND status IN (gv_inprocess_status,gv_mandatory_fields_failed)
			  AND batch_id=pi_batch_id
			  AND json_message_id=pi_json_message_id
			  AND
			  (
			  (
			   (
			   dnd_all_combined IN ('Not Combined')
			   AND
			   (
			     (dnd_det_from_1021 IS NULL AND dnd_det_to_1021 IS NULL )
			   ) AND (dnd_det_20gp_1021 IS NOT NULL OR dnd_det_40gp_1021 IS NOT NULL OR dnd_det_40hc_1021 IS NOT NULL OR dnd_det_45hc_1021 IS NOT NULL)
			  )
			  )
			  )
	) AND matrix_type='OF_FCL_DnD'
		  AND status IN (gv_inprocess_status,gv_mandatory_fields_failed)
		  AND batch_id=pi_batch_id
		  AND json_message_id=pi_json_message_id ;
	COMMIT;

	UPDATE t_inb_keelvar_rate_stg SET status=gv_mandatory_fields_failed,last_modified_by='Keelvar',error_message=RTRIM(LTRIM(error_message||'|Ranges are missing for <Local Port storage>','|'),'|')
	WHERE dd_group_id IN
	(
		SELECT DISTINCT dd_group_id
		FROM  t_inb_keelvar_rate_stg
		WHERE matrix_type='OF_FCL_DnD'
			  AND status IN (gv_inprocess_status,gv_mandatory_fields_failed)
			  AND batch_id=pi_batch_id
			  AND json_message_id=pi_json_message_id
			  AND
			  (
			  (
			   dnd_all_combined IN ('Not Combined','Demurrage + Detention Only')
			   AND
			   (
			      (dnd_prtstrg_from_1023 IS NULL AND dnd_prtstrg_to_1023 IS NULL )
				) AND (dnd_prtstrg_20gp_1023 IS NOT NULL OR dnd_prtstrg_40gp_1023 IS NOT NULL OR dnd_prtstrg_40hc_1023 IS NOT NULL OR dnd_prtstrg_45hc_1023 IS NOT NULL)
			  )
			  )
	)     AND matrix_type in ('OF_FCL_DnD','OF_FCL_DnD_ADHOC')
		  AND status IN (gv_inprocess_status,gv_mandatory_fields_failed)
		  AND batch_id=pi_batch_id
		  AND json_message_id=pi_json_message_id ;
	COMMIT;

	--Range over lapping or order missed
	UPDATE t_inb_keelvar_rate_stg SET status=gv_mandatory_fields_failed,last_modified_by='Keelvar',error_message=RTRIM(LTRIM(error_message||'|'||'From range/To ranges are missing for <Demurrage>','|'),'|')
	WHERE dd_group_id IN
	(
	SELECT dd_group_id
    FROM t_inb_keelvar_rate_stg
	WHERE matrix_type='OF_FCL_DnD'
		  AND status IN (gv_inprocess_status,gv_mandatory_fields_failed)
		  AND batch_id=pi_batch_id
		  AND json_message_id=pi_json_message_id
		  AND (dnd_dem_from_1020 IS NULL OR dnd_dem_to_1020 IS NULL)
		  AND dnd_all_combined IN ('Not Combined','Demurrage + Detention Only','Demurrage + Detention + Port Storage')
		  AND dnd_dem_20gp_1020 IS NOT NULL AND dnd_dem_40gp_1020 IS NOT NULL AND dnd_dem_40hc_1020 IS NOT NULL AND dnd_dem_45hc_1020 IS NOT NULL
	)
	AND matrix_type='OF_FCL_DnD'
		  AND status IN (gv_inprocess_status,gv_mandatory_fields_failed)
		  AND batch_id=pi_batch_id
		  AND json_message_id=pi_json_message_id ;
	COMMIT;

	UPDATE t_inb_keelvar_rate_stg SET status=gv_mandatory_fields_failed,last_modified_by='Keelvar',error_message=RTRIM(LTRIM(error_message||'|'||'Overlapping/Improper ranges are present for <Demurrage>','|'),'|')
	WHERE dd_group_id IN
	(
    SELECT
     dd_group_id
    FROM (
	SELECT dd_group_id,dnd_dem_from_1020,dnd_dem_to_1020,lag(nvl(dnd_dem_to_1020,-1)) over (partition by dd_group_id order by dd_group_id,dnd_dem_from_1020) next_val
    FROM t_inb_keelvar_rate_stg
	WHERE matrix_type in ('OF_FCL_DnD','OF_FCL_DnD_ADHOC')
		  AND status IN (gv_inprocess_status,gv_mandatory_fields_failed)
		  AND batch_id=pi_batch_id
		  AND json_message_id=pi_json_message_id
		  AND dnd_all_combined IN ('Not Combined','Demurrage + Detention Only','Demurrage + Detention + Port Storage')
		  AND dnd_dem_from_1020 IS NOT NULL AND dnd_dem_to_1020 IS NOT NULL
		  AND dnd_dem_20gp_1020 IS NOT NULL AND dnd_dem_40gp_1020 IS NOT NULL AND dnd_dem_40hc_1020 IS NOT NULL AND dnd_dem_45hc_1020 IS NOT NULL
    ) WHERE ((next_val+1<>dnd_dem_from_1020)	OR (dnd_dem_from_1020>dnd_dem_to_1020))
	)
	AND matrix_type in ('OF_FCL_DnD','OF_FCL_DnD_ADHOC')
		  AND status IN (gv_inprocess_status,gv_mandatory_fields_failed)
		  AND batch_id=pi_batch_id
		  AND json_message_id=pi_json_message_id
		  AND INSTR(NVL(error_message,'-'),'From range/To ranges are missing for <Demurrage>')=0;
	COMMIT;

	UPDATE t_inb_keelvar_rate_stg SET status=gv_mandatory_fields_failed,last_modified_by='Keelvar',error_message=RTRIM(LTRIM(error_message||'|'||'From range/To ranges are missing for <Local Port storage>','|'),'|')
	WHERE dd_group_id IN
	(
	SELECT dd_group_id
    FROM t_inb_keelvar_rate_stg
	WHERE matrix_type='OF_FCL_DnD'
		  AND status IN (gv_inprocess_status,gv_mandatory_fields_failed)
		  AND batch_id=pi_batch_id
		  AND json_message_id=pi_json_message_id
		  AND dnd_all_combined IN ('Not Combined','Demurrage + Detention Only')
		  AND (dnd_prtstrg_from_1023 IS NULL OR dnd_prtstrg_to_1023 IS NULL )
		  and dnd_prtstrg_20gp_1023 IS NOT NULL AND dnd_prtstrg_40gp_1023 IS NOT NULL AND dnd_prtstrg_40hc_1023 IS NOT NULL AND dnd_prtstrg_45hc_1023 IS NOT NULL
    )
	AND matrix_type='OF_FCL_DnD'
		  AND status IN (gv_inprocess_status,gv_mandatory_fields_failed)
		  AND batch_id=pi_batch_id
		  AND json_message_id=pi_json_message_id ;
	COMMIT;

	UPDATE t_inb_keelvar_rate_stg SET status=gv_mandatory_fields_failed,last_modified_by='Keelvar',error_message=error_message||'|'||'Overlapping or From range should not equal/greater to TO Ranges or Ranges are missed in Local Port storage'
	WHERE dd_group_id IN
	(
    SELECT
     dd_group_id
    FROM (
	SELECT dd_group_id,dnd_prtstrg_from_1023,dnd_prtstrg_to_1023,lag(nvl(dnd_prtstrg_to_1023,-1)) over (partition by dd_group_id order by dd_group_id,dnd_prtstrg_from_1023) next_val
    FROM t_inb_keelvar_rate_stg
	WHERE matrix_type in ('OF_FCL_DnD','OF_FCL_DnD_ADHOC')
		  AND status IN (gv_inprocess_status,gv_mandatory_fields_failed)
		  AND batch_id=pi_batch_id
		  AND json_message_id=pi_json_message_id
		  AND dnd_all_combined IN ('Not Combined','Demurrage + Detention Only')
		  AND dnd_prtstrg_from_1023 IS NOT NULL AND dnd_prtstrg_to_1023 IS NOT NULL
		  and dnd_prtstrg_20gp_1023 IS NOT NULL AND dnd_prtstrg_40gp_1023 IS NOT NULL AND dnd_prtstrg_40hc_1023 IS NOT NULL AND dnd_prtstrg_45hc_1023 IS NOT NULL
    ) WHERE ((next_val+1<>dnd_prtstrg_from_1023) OR dnd_prtstrg_from_1023=dnd_prtstrg_to_1023)
	)
	AND matrix_type='OF_FCL_DnD'
		  AND status IN (gv_inprocess_status,gv_mandatory_fields_failed)
		  AND batch_id=pi_batch_id
		  AND json_message_id=pi_json_message_id
		  AND INSTR(NVL(error_message,'-'),'From range/To ranges are missing for <Local Port storage>')=0;
	COMMIT;


	UPDATE t_inb_keelvar_rate_stg SET status=gv_mandatory_fields_failed,last_modified_by='Keelvar',error_message=RTRIM(LTRIM(error_message||'|'||'From range/To ranges are missing for <Detention>','|'),'|')
	WHERE dd_group_id IN
	(
	SELECT dd_group_id
    FROM t_inb_keelvar_rate_stg
	WHERE matrix_type='OF_FCL_DnD'
		  AND status IN (gv_inprocess_status,gv_mandatory_fields_failed)
		  AND batch_id=pi_batch_id
		  AND json_message_id=pi_json_message_id
		  AND dnd_all_combined IN ('Not Combined')
		  AND (dnd_det_to_1021 IS NULL OR dnd_det_from_1021 IS NULL)
		  AND dnd_det_20gp_1021 IS NOT NULL AND dnd_det_40gp_1021 IS NOT NULL AND dnd_det_40hc_1021 IS NOT NULL AND dnd_det_45hc_1021 IS NOT NULL
	)
	AND matrix_type='OF_FCL_DnD'
		  AND status IN (gv_inprocess_status,gv_mandatory_fields_failed)
		  AND batch_id=pi_batch_id
		  AND json_message_id=pi_json_message_id ;
	COMMIT;

	UPDATE t_inb_keelvar_rate_stg SET status=gv_mandatory_fields_failed,last_modified_by='Keelvar',error_message=error_message||'|'||'Overlapping or From range should not equal/greater to TO Ranges or Ranges are missed in Detension'
	WHERE dd_group_id IN
	(
    SELECT
     dd_group_id
    FROM (
	SELECT dd_group_id,dnd_det_from_1021,dnd_det_to_1021,lag(nvl(dnd_det_to_1021,-1)) over (partition by dd_group_id order by dd_group_id,dnd_det_from_1021) next_val
    FROM t_inb_keelvar_rate_stg
	WHERE matrix_type in ('OF_FCL_DnD','OF_FCL_DnD_ADHOC')
		  AND status IN (gv_inprocess_status,gv_mandatory_fields_failed)
		  AND batch_id=pi_batch_id
		  AND json_message_id=pi_json_message_id
		  AND dnd_all_combined IN ('Not Combined')
		  AND dnd_det_to_1021 IS NOT NULL AND dnd_det_from_1021 IS NOT NULL
		  AND dnd_det_20gp_1021 IS NOT NULL AND dnd_det_40gp_1021 IS NOT NULL AND dnd_det_40hc_1021 IS NOT NULL AND dnd_det_45hc_1021 IS NOT NULL
    ) WHERE ((next_val+1<>dnd_det_from_1021	) OR (dnd_det_from_1021>=dnd_det_to_1021))
	)
	AND matrix_type in ('OF_FCL_DnD','OF_FCL_DnD_ADHOC')
		  AND status IN (gv_inprocess_status,gv_mandatory_fields_failed)
		  AND batch_id=pi_batch_id
		  AND json_message_id=pi_json_message_id
		  AND INSTR(NVL(error_message,'-'),'From range/To ranges are missing for <Detention>')=0;
	COMMIT;

EXCEPTION
	WHEN OTHERS THEN
	dbms_output.put_line('DD Rates check:'||sqlerrm);
END sp_dd_rates_checking;

END pkg_keelvar_rates_upload;

create or replace PACKAGE BODY pkg_inb_inv_Cost_Calculation
IS
   /***************************************************************************************************************************************************
          NAME        : PKG_INB_INV_COST_CALCULATION
          PURPOSE     : This package is used for Invoice cost calculation
          REVISIONS   :
          VER            DATE                   AUTHOR             DESCRIPTION
          ---------  ----------            ---------------        -----------------------
          1.0        25/11/2015            Venkata Sudheer        CREATED THIS PACKAGE BODY
		  2.0		 24/08/2016            Naresh				  Added two cost types under lcc and fcc (i.e T1 Transit Document Fee,FCR Document Fees )
																  And change in DTHC cost type calculation logic (i.e added POL region in calculation login)
     ***************************************************************************************************************************************************/
	v_interface_name          VARCHAR2 (30) := 'PKG_INB_INV_COST_CALCULATION'; -- Package Name
	v_procedure_name          VARCHAR2 (30);                  -- Procedure Name
	v_last_modified_by        VARCHAR2 (30);
	v_no_of_rec_proces        NUMBER;
	v_process_id              NUMBER;
	v_err_msg                 VARCHAR2 (4000);
	v_idx                     NUMBER;
	v_errno                   NUMBER;
	v_event_id                NUMBER;
	idx                       NUMBER;
	v_CostTypeEligibility     INTEGER;
	v_container_type          VARCHAR2 (10);
	v_unit_rate               NUMBER (10, 3);
	v_dest_region_id          t_region.region_id%TYPE;
	v_mcc_hub_code            t_location_code.location_code%TYPE;
	v_mcc_hub_id              t_location_code.location_id%TYPE;
	v_calculated_cost         NUMBER (10, 2);
	v_volume                  NUMBER ;
	v_weight                  NUMBER ;
	v_shiptype                VARCHAR2 (20);
	v_factory                 VARCHAR2 (20);
	v_carrier                 VARCHAR2 (20);
	v_dest_ctry               VARCHAR2 (20);
	v_dest_region             VARCHAR2 (20);
	v_orig_ctry               VARCHAR2 (20);
	v_orig_port               VARCHAR2 (100);
	v_dest_port				  VARCHAR2 (100);
	v_service_level_code	  VARCHAR2 (50);
	V_ErrorStmt               VARCHAR2 (4000);
	v_costType                VARCHAR2 (20);
	v_idx_check               VARCHAR2 (10);
	v_idx_cmp_flg             INTEGER := 0;
	v_dem_det_storg_comb      VARCHAR(5);
	v_dem_det_comb            VARCHAR(5);
	v_calc_units              VARCHAR2(100);
	v_rates_id                VARCHAR2(40);
	v_inv_id                  NUMBER;
	lv_config_error_codes	 VARCHAR2(120);
	lv_status 				 NUMBER;
	lr_fia_conf_rec			 t_fia_config%ROWTYPE;
	lv_update_cnt			 NUMBER;
	v_oncarriage_err_msg     VARCHAR2(2000);
    v_Indonesia_city_id       VARCHAR2(1500);
    v_origin_costtype       varchar2(200);
	v_ship_date_tolerance      NUMBER;

    lv_sailtype_desc  	VARCHAR2(40);
    lv_costtype_desc  	VARCHAR2(40);
	TYPE RateCondition IS TABLE OF VARCHAR2 (1000) INDEX BY VARCHAR2 (10);
	RateCondition_stmt        RateCondition;
	RateError_Stmt            RateCondition;
	v_Statement_def           VARCHAR2 (4000);
	v_Statement_exec          VARCHAR2 (4000);

	TYPE Carrier_tab IS TABLE OF VARCHAR2 (20) INDEX BY PLS_INTEGER;
	TYPE cost_type_tab IS TABLE OF VARCHAR2 (225) INDEX BY PLS_INTEGER;
	TYPE ship_type_tab IS TABLE OF VARCHAR2 (20) INDEX BY PLS_INTEGER;
	TYPE country_tab IS TABLE OF VARCHAR2 (20) 	INDEX BY PLS_INTEGER;
	TYPE factory_tab IS TABLE OF VARCHAR2 (20) 	INDEX BY PLS_INTEGER;
	TYPE region_tab IS TABLE OF VARCHAR2 (20)	INDEX BY PLS_INTEGER;
	TYPE location_tab IS TABLE OF INTEGER 	INDEX BY VARCHAR2(20);
	TYPE location_id_tab IS  TABLE OF VARCHAR2(100) INDEX BY PLS_INTEGER;
	TYPE service_level_tab IS  TABLE OF VARCHAR2(100) INDEX BY PLS_INTEGER;

   carrier_rec      	carrier_tab;
   cost_type_rec 		cost_type_tab;
   ship_type_rec 		ship_type_tab;
   country_rec   		country_tab;
   factory_rec   		factory_tab;
   region_rec    		region_tab;
   location_rec  		location_tab;
   location_id_rec 		location_id_tab;
   cost_type_rec_comb 	cost_type_tab;
   service_level_rec 	service_level_tab;
   lv_exchange_rate_min 	NUMBER;
   lv_exchange_rate_max		NUMBER;

   lv_exchange_rate_min_cn 	NUMBER; --Min Exchange for China
   lv_exchange_rate_max_cn	NUMBER; --Max Exchange for China

   v_us_lcl_of_all_in_logic_flag	BOOLEAN := FALSE;
   --129
   v_DD_dependent_countries 	VARCHAR2(500);
   --CR115
   lv_vat_applicable_dest_ctry	t_fia_config.key_value%TYPE:='226';
   lv_vat_app_dest_ctry        t_fia_config.key_value%TYPE:='41';
   lv_vat_applicable_rcvr_ctry	t_fia_config.key_value%TYPE;
   lv_country_indonesia  NUMBER :=98;

Procedure pr_master_data
IS
      /*-----------------------------------------------------------------------------------------
            NAME:       PR_MASTER_DATA
            PURPOSE:    This procedure is used to load static master data into table type variables
                        for performance improvement
            REVISIONS:
            VER            DATE                   AUTHOR             DESCRIPTION
            ---------  ----------            ---------------     -------------------------
            1.0        15/12/2015             Venkata Sudheer       Created this Procedure.
   -------------------------------------------------------------------------------------------*/
	   CURSOR carrier     IS SELECT * FROM T_CARRIER;
	   CURSOR cost_type   IS SELECT * FROM T_COSTTYPE;
	   CURSOR ship_type   IS SELECT * FROM T_SHIPTYPE;
	   CURSOR country     IS SELECT * FROM T_COUNTRY;
	   CURSOR factory     IS SELECT * FROM T_FACTORY;
	   CURSOR region      IS SELECT * FROM T_REGION;
	   CURSOR location    IS SELECT * FROM T_LOCATION_CODE;
	   CURSOR serv_level  IS SELECT * FROM T_INB_SERVICE_LEVEL;

   BEGIN
       /* Load T_Carrier table data to Carrier_rec variable */
       FOR rec IN CARRIER
       LOOP
			Carrier_rec(rec.carrier_id) :=  rec.carrier_code;
       END LOOP;

       /* Load T_Costtype table data to Cost_type_rec variable */
       FOR rec IN cost_type
       LOOP
			cost_type_rec(rec.cost_type_id) :=  rec.cost_type_code;
			cost_type_rec_comb(rec.cost_type_id):=rec.cost_type_code||'-'||rec.cost_type_desc; --<<WAVE2 Requirement >>---- Fetching cost type description
       END LOOP;

       /* Load T_Shiptype table data to Ship_type_rec variable */
       FOR rec IN ship_type
       LOOP
			ship_type_rec(rec.shiptype_id) :=  rec.shiptype_code;
       END LOOP;

       /* Load T_Country table data to Country_rec variable */
       FOR rec IN country
       LOOP
			country_rec(rec.country_id) :=  rec.country_code;
       END LOOP;

       /* Load T_Factory table data to Factory_rec variable */
       FOR rec IN factory
       LOOP
			factory_rec(rec.factory_id) :=  rec.factory_code;
       END LOOP;

       /* Load T_Region table data to region_rec variable */
       FOR rec IN region
       LOOP
			region_rec(rec.region_id) :=  rec.region_code;
       END LOOP;

       /* Load T_location_code table data to location_rec variable */
       FOR rec IN location
       LOOP
			location_rec(rec.location_code) :=  rec.location_id;
       END LOOP;

	  /* Load T_location_code table data to location_rec_id variable */
	   FOR rec IN location
       LOOP
			location_id_rec(rec.location_id) :=  rec.location_code;
       END LOOP;

	   FOR rec IN serv_level
       LOOP
			service_level_rec(rec.service_level_id) :=  rec.service_level;
       END LOOP;

	   ----<<WAVE2 Requirement >>----
	   --Fetching Exchange Rate details to check Brazil country exchange rate tolerance
	BEGIN
		SELECT 	MAX(CASE WHEN key_name='MINIMUM' THEN key_value END),
				MAX(CASE WHEN key_name='MAXMIMU' THEN key_value END)	INTO lv_exchange_rate_min,lv_exchange_rate_max
		FROM   	t_fia_config
		WHERE  	key_category = 'EXCHANGE_RATE'
				AND key_name IN ('MINIMUM','MAXMIMU');

	EXCEPTION
		WHEN OTHERS THEN
			NULL;
		END;
	   --CR 6.26 China exchange rate checking
	   BEGIN
		SELECT MAX(CASE WHEN key_name='CHINA_MINIMUM' THEN key_value END),
			   MAX(CASE WHEN key_name='CHINA_MAXMIMU' THEN key_value END)	INTO lv_exchange_rate_min_cn,lv_exchange_rate_max_cn
		FROM   t_fia_config
		WHERE  key_category = 'EXCHANGE_RATE' AND key_name IN ('CHINA_MINIMUM','CHINA_MAXMIMU');

	   EXCEPTION
		WHEN OTHERS THEN
			NULL;
		END;

        BEGIN
         EXECUTE IMMEDIATE 'select listagg(location_id,'','') within group (order by location_id) from  T_LOCATION_CODE WHERE country_id=lv_country_indonesia' INTO v_Indonesia_city_id ;

         EXCEPTION
		WHEN OTHERS THEN
			NULL;
		END;

	--CR115
	BEGIN
   		SELECT 	key_value INTO lv_vat_applicable_dest_ctry
		FROM   	t_fia_config
		WHERE  	key_category = 'VAT_HEADER_LEVEL'
				AND key_name = 'COUNTRIES';
	EXCEPTION
		WHEN OTHERS THEN
			lv_vat_applicable_dest_ctry:='226';--Default Dubai
	END;

    --RFC226
	BEGIN
   		SELECT 	key_value INTO lv_vat_app_dest_ctry
		FROM   	t_fia_config
		WHERE  	key_category = 'VAT_DEST_HEADER_LEVEL'
				AND key_name = 'COUNTRIES';
	EXCEPTION
		WHEN OTHERS THEN
			lv_vat_app_dest_ctry:='41';--China
	END;
    BEGIN
   		SELECT 	key_value INTO lv_vat_applicable_rcvr_ctry
		FROM   	t_fia_config
		WHERE  	key_category = 'COUNTRIES'
				AND key_name = 'Receiver_countries_for_tax_check';
	END;

	--129

	BEGIN
   		SELECT 	key_value INTO v_DD_dependent_countries
		FROM   	t_fia_config
		WHERE  	key_name = 'DD_DEPENDENT_ON_POD_COUNTRY';
	EXCEPTION
		WHEN OTHERS THEN
			v_DD_dependent_countries:=NULL;--Default Null for Future purpose
	END;

    /* Origin cost types */
    BEGIN
             SELECT LISTAGG(cost_type_id,',')WITHIN GROUP (ORDER BY cost_type_id) INTO v_origin_costtype
             FROM ( SELECT DISTINCT cost_mode.cost_type_id cost_type_id FROM t_shiptype_costtype_mapping cost_type, t_costtype cost_mode
                       WHERE cost_type.shipment_leg='O'
                       AND cost_type.cost_type_code = cost_mode.cost_type_code
                       AND cost_mode.mot_id=1);
    END;

   END;





PROCEDURE pr_cost_type_validation ( p_job_id NUMBER)
IS
      /*----------------------------------------------------------------------------------
           NAME        : PR_COST_TYPE_VALIDATION
           PURPOSE     : This procedure is used for Cost Type Validation
           REVISIONS   :
           VER            DATE                   AUTHOR             DESCRIPTION
           ---------  ----------            ---------------        -----------------------
           1.0        25/11/2015            Venkata Sudheer        CREATED THIS PROCEDURE
      ------------------------------------------------------------------------------------*/

	TYPE FetchInvoice IS RECORD
	(
		inv_id          	t_inb_invoice.inv_id%TYPE,
		invoice_no      	t_inb_invoice.invoice_no%TYPE,
		carrier_id      	t_inb_invoice.carrier_id%TYPE
	);

	TYPE FetchInvoice_tab IS TABLE OF FetchInvoice;
	FetchInvoice_Rec FetchInvoice_tab;

	TYPE ValidateCostType IS RECORD
	(
		inv_id          	t_inb_invoice.inv_id%TYPE,
		invoice_no      	t_inb_invoice.invoice_no%TYPE,
		carrier_id      	t_inb_invoice.carrier_id%TYPE,
		incoterm_id     	t_inb_invoice.incoterm_id%TYPE,
		shiptype_id     	t_inb_invoice.shiptype_id%TYPE,
		ship_mode_id    	t_inb_invoice.ship_mode_id%TYPE,
		error_status    	t_inb_invoice.error_status%TYPE,
		status          	t_inb_invoice.status%TYPE,
		active_status   	t_inb_invoice.active_status%TYPE,
		is_material_ctry	VARCHAR2(1),  --<<WAVE2 Requirement >>----
		tax_level		 	t_inb_invoice.tax_level%TYPE,
		material_tax_code 	t_inb_invoice.material_tax_code%TYPE,
		final_destination_country t_inb_invoice.dest_ctry_id%TYPE,
		--CR115
		material_tax_percentage	t_inb_invoice.material_tax_percentage%TYPE,
		origin_cntry_id		t_inb_invoice.origin_ctry_id%TYPE,
		dest_cntry_id		t_inb_invoice.dest_ctry_id%TYPE,
        service_provider    t_inb_invoice.service_provider%TYPE,
        final_dest_ctry_id  t_inb_invoice.final_dest_ctry_id%TYPE,
        srv_prvdr_city_id   t_inb_invoice.srv_prvdr_city_id%TYPE,
        currency_id         t_inb_invoice.currency_id%TYPE,
        receiver_ctry_id    t_inb_invoice.receiver_ctry_id%TYPE
	);

	TYPE ValidateCostType_tab IS TABLE OF ValidateCostType;
	ValidateCostType_Rec    ValidateCostType_tab;

	idx                     NUMBER;
	v_CostTypeEligibility   INTEGER;
	v_inv_id                NUMBER;


	TYPE ValidateCostType_BL IS RECORD
	(
		invoice_no        	t_inb_invoice.invoice_no%TYPE,
		carrier_id        	t_inb_invoice.carrier_id%TYPE,
		bl_lne_itm_id     	t_inb_inv_bl_line_item.bl_lne_itm_id%TYPE,
		inv_id            	t_inb_invoice.inv_id%TYPE,
		incoterm_id       	t_incoterm.incoterm_id%TYPE,
		incoterm_code     	t_incoterm.incoterm_code%TYPE,
		cost_type_id      	t_costtype.cost_type_id%TYPE,
		is_material_ctry	VARCHAR2(1),  --<<WAVE2 Requirement >>----
		tax_level		 	t_inb_invoice.tax_level%TYPE,
		material_tax_code 	t_inb_invoice.material_tax_code%TYPE,
		final_destination_country t_inb_invoice.dest_ctry_id%TYPE,
        origin_ctry_id      t_inb_invoice.origin_ctry_id%TYPE,
		--Phase II
		sail_type_id		 	t_inb_invoice.sail_type_id%TYPE,
		ship_mode_id		t_inb_invoice.ship_mode_id%TYPE
	);

	TYPE ValidateCostType_BL_tab IS TABLE OF ValidateCostType_BL;
	ValidateCostType_BL_Rec ValidateCostType_BL_tab;

	TYPE ValidateCostType_Cont IS RECORD
	(
		invoice_no        	t_inb_invoice.invoice_no%TYPE,
		carrier_id        	t_inb_invoice.carrier_id%TYPE,
		cont_lne_itm_id   	t_inb_inv_cont_line_item.cont_lne_itm_id%TYPE,
		inv_id            	t_inb_invoice.inv_id%TYPE,
		incoterm_id       	t_incoterm.incoterm_id%TYPE,
		incoterm_code     	t_incoterm.incoterm_code%TYPE,
		cost_type_id      	t_costtype.cost_type_id%TYPE,
		is_material_ctry	VARCHAR2(1),  --<<WAVE2 Requirement >>----
		tax_level		 	t_inb_invoice.tax_level%TYPE,
		material_tax_code 	t_inb_invoice.material_tax_code%TYPE,
		final_destination_country t_inb_invoice.dest_ctry_id%TYPE,
        origin_ctry_id      t_inb_invoice.origin_ctry_id%TYPE,
		--Phase II
		sail_type_id		t_inb_invoice.sail_type_id%TYPE,
		ship_mode_id		t_inb_invoice.ship_mode_id%TYPE
	);

	TYPE ValidateCostType_Cont_tab IS TABLE OF ValidateCostType_Cont;
	ValidateCostType_Cont_Rec    ValidateCostType_Cont_tab;

	--Phase II
	TYPE ValidateCostType_SO IS RECORD
	(
		invoice_no        	t_inb_invoice.invoice_no%TYPE,
		carrier_id        	t_inb_invoice.carrier_id%TYPE,
		so_lne_itm_id     	t_inb_inv_so_line_item.so_lne_itm_id%TYPE,
		inv_id            	t_inb_invoice.inv_id%TYPE,
		incoterm_id       	t_incoterm.incoterm_id%TYPE,
		incoterm_code     	t_incoterm.incoterm_code%TYPE,
		cost_type_id      	t_costtype.cost_type_id%TYPE,
		is_material_ctry	VARCHAR2(1),  --<<WAVE2 Requirement >>----
		tax_level		 	t_inb_invoice.tax_level%TYPE,
		material_tax_code 	t_inb_invoice.material_tax_code%TYPE,
		final_destination_country t_inb_invoice.dest_ctry_id%TYPE,
		--Phase II
        Origin_ctry_id      t_inb_invoice.origin_ctry_id%TYPE,
		sail_type_id		t_inb_invoice.sail_type_id%TYPE,
		ship_mode_id		t_inb_invoice.ship_mode_id%TYPE
	);
	TYPE ValidateCostType_SO_tab IS TABLE OF ValidateCostType_SO;
	ValidateCostType_SO_Rec    ValidateCostType_SO_tab;

	v_incoterm_id           NUMBER;
	v_incoterm_code         t_incoterm.incoterm_code%TYPE;
	v_cost_type_desc        t_costtype.cost_type_desc%TYPE;
    v_origin_ctry_id        t_inb_invoice.origin_ctry_id%TYPE;
    v_fob_bypassed          t_fia_config.key_category%TYPE :='FOB_BYPASSED_CTRY';--CR 70
    v_incoterm_id_fob       NUMBER := 4;--CR 70
    --v_origin_costtype       varchar2(200);

	lv_prev_invoice		  	VARCHAR2(40);
	--<<WAVE2 Requirement >>----
	lv_tax_percentage		NUMBER;
	lv_tax_error_message	VARCHAR2(1000);
    v_ctry_costtype_fob     NUMBER; --CR 70

	TYPE sailtype_costtype_map IS TABLE OF VARCHAR2(100) INDEX BY VARCHAR2(100);
	sailtype_costtype_map_tab 	sailtype_costtype_map;
	lv_sailtype_costtype_check	VARCHAR2(10);

    TYPE Vendor_not IS RECORD
    ( invoice_no   t_inb_invoice.invoice_no%TYPE,
      carrier_id   t_inb_invoice.carrier_id%TYPE,
      service_provider VARCHAR2(50),
      country VARCHAR2(50),
      currency VARCHAR2(50),
      city VARCHAR2(50)
    );

    Vendor_not_rec    Vendor_not;
	--CR115
	lv_tax_code_check		NUMBER;
	lv_origin_cntry_code	t_country.country_code%TYPE;
	lv_dest_cntry_code		t_country.country_code%TYPE;
    lv_notification_reason  t_inb_invoice.failed_reason%TYPE;


BEGIN
    v_procedure_name := 'PR_COST_TYPE_VALIDATION';
	/* ------------------------------ Recording Event ------------------------------------- */
	/*  Logging an event in the event log table */
	v_no_of_rec_proces 		:= 0;
	v_event_id 				:= sq_event_id.NEXTVAL;
	v_last_modified_by 		:= v_interface_name;
	v_process_id 			:= p_job_id;

	/* Logging event in t_fia_event_log table */
	pkg_common_util.pr_event_log
	(
		p_event_id           => v_event_id,
		p_process_id         => v_process_id,
		p_proc_name          => v_procedure_name,
		p_no_of_rec_proce    => v_no_of_rec_proces,
		p_status             => pkg_common_util.v_status_start,
		p_process_name       => v_interface_name,
		p_last_modified_by   => v_last_modified_by
	);
	--Configured error codes fetching
	lv_status:=pkg_common_util.fn_get_fia_config_det
			(
				pi_key_category		=> 'INVOICE_LOADING_ERROR',
				pi_key_name			=> 'LOADING_ERROR',
				po_config_rec		=> lr_fia_conf_rec
			);
	lv_config_error_codes:=lr_fia_conf_rec.key_value;
    ----------------------------------------------------------------------------------------------------------------------------------------
	--Update the status of PO Missing uploaded to cost split completed...(248 to 240)
	--<<WAVE2 Requirement >>----

  --  DBMS_OUTPUT.PUT_LINE('Cost Type Verification : 1 '|| v_temp_status_check );
	UPDATE t_inb_invoice s
	SET s.status = pkg_common_util.g_cost_split_sts,
		s.job_id = p_job_id
	WHERE  s.inv_credit_note_indicator = '00'
			AND s.status = pkg_common_util.g_po_missing_uploaded
			--PRB0053005 Excluding the invoices which are not having PDF from revalidation
			AND s.invoice_file_name IS NOT NULL AND s.invoice_file_path IS NOT NULL;
	COMMIT;

	--PRB0055562 Updating job_id for the invoices which were re-linked in cost split package after one of the invoices in the set becomes Auto Approved CN
	UPDATE t_inb_invoice s
	SET job_id = p_job_id
	WHERE  s.inv_credit_note_indicator = '00'
			AND s.status = pkg_common_util.g_cost_split_sts
			AND NVL(invoice_status, -1) NOT IN (2,3,4,6,8)
			AND s.job_id <> p_job_id
			AND s.invoice_file_name IS NOT NULL AND s.invoice_file_path IS NOT NULL;
	COMMIT;

	UPDATE t_inb_invoice s
	SET    s.status = pkg_common_util.v_inb_inv_matching_completed,
           s.error_status='N', --CR 139
           s.error_message=NULL --CR 139 ( Error message was appended multiple times )
	WHERE  s.inv_credit_note_indicator = 'ZZ'
		   AND s.job_id = p_job_id
		   AND s.status IN ( pkg_common_util.g_po_missing_uploaded,pkg_common_util.g_ion_upd_sts,pkg_common_util.v_inb_inv_received_pdf)
		   --PRB0053005 Excluding the invoices which are not having PDF from revalidation
		   AND s.invoice_file_name IS NOT NULL AND s.invoice_file_path IS NOT NULL;

	/* To use noSegment Indexes created */
	EXECUTE IMMEDIATE 'ALTER SESSION SET "_use_nosegment_indexes" = TRUE';

	FOR i IN (SELECT sail_type_id,cost_type_id,applicable FROM t_sailtype_costtype_map)
	LOOP
		sailtype_costtype_map_tab(i.sail_type_id||'#'||i.cost_type_id):=i.applicable;
	END LOOP;


	/* Fetching records for which CostSplit and GL account updation have been completed */
	EXECUTE IMMEDIATE
	'SELECT  inv_id ,
			 invoice_no      ,
			 carrier_id
	 FROM    t_inb_invoice
	 WHERE   status = :1
			 AND    active_status = :2
			 AND    inv_version = :3
			 AND    job_id = :4
			 AND invoice_file_name IS NOT NULL AND invoice_file_path IS NOT NULL'--PRB0053005 Excluding the invoices which are not having PDF from revalidation
	BULK COLLECT INTO FetchInvoice_Rec
	USING pkg_common_util.g_cost_split_sts,pkg_common_util.v_y_status,pkg_common_util.v_inb_inv_version_def,p_job_id;

	/* Updating the records in Invoice table to Cost Calculation/Invoice Verification Start */
	/* CR66+69: Added new column validation_notes for storing validation errors */
	FORALL idx IN 1 .. FetchInvoice_Rec.COUNT SAVE EXCEPTIONS
	UPDATE /*+ NO_INDEX(inv IDX_INB_INVOICE_STATUS ) */ t_inb_invoice inv
	SET status = pkg_common_util.v_inb_inv_cost_calc_start,
		error_message = NULL,
		error_status  = NULL,
		modification_date =SYSDATE,
		validation_notes = NULL
	WHERE inv_id = FetchInvoice_Rec(idx).inv_id;


	/* Updating the records in Invoice BL line item table to Cost Calculation/Invoice Verification Start */
	FORALL idx IN 1 .. FetchInvoice_Rec.COUNT SAVE EXCEPTIONS
	UPDATE t_inb_inv_bl_line_item bl_item
	SET status = pkg_common_util.v_inb_inv_cost_calc_start,
		error_message = NULL,
		error_status  = NULL,
		modification_date =SYSDATE,
		job_id = p_job_id
	WHERE  inv_id = FetchInvoice_Rec(idx).inv_id
		   AND active_status = pkg_common_util.v_y_status;

	/* Updating the records in Invoice Container line item table to Cost Calculation/Invoice Verification Start */
	FORALL idx IN 1 .. FetchInvoice_Rec.COUNT SAVE EXCEPTIONS
	UPDATE t_inb_inv_cont_line_item cont_item
	SET status = pkg_common_util.v_inb_inv_cost_calc_start,
		error_message = NULL,
		error_status  = NULL,
		modification_date =SYSDATE,
		job_id = p_job_id
	WHERE inv_id = FetchInvoice_Rec(idx).inv_id
		  AND active_status = pkg_common_util.v_y_status;
	COMMIT;

	--Phase II
	/* Updating the records in Invoice SO line item table to Cost Calculation/Invoice Verification Start */
	FORALL idx IN 1 .. FetchInvoice_Rec.COUNT SAVE EXCEPTIONS
	UPDATE t_inb_inv_so_line_item so_item
	SET status = pkg_common_util.v_inb_inv_cost_calc_start,
		error_message = NULL,
		error_status  = NULL,
		modification_date =SYSDATE,
		job_id = p_job_id
	WHERE     inv_id = FetchInvoice_Rec(idx).inv_id
		AND active_status = pkg_common_util.v_y_status;
	COMMIT;

	/* Fetch Records from Invoice table with status as      Cost Calculation/Invoice Verification Start */
	EXECUTE IMMEDIATE
	'SELECT inv_id ,
			invoice_no      ,
			carrier_id      ,
			incoterm_id     ,
			shiptype_id     ,
			ship_mode_id    ,
			error_status    ,
			status          ,
			active_status   ,
			is_material_country,
			tax_level		,
			material_tax_code,
			final_dest_ctry_id,
			material_tax_percentage,
			origin_ctry_id,
			dest_ctry_id,
            service_provider,
            final_dest_ctry_id,
            srv_prvdr_city_id,
            currency_id,
            receiver_ctry_id
	FROM    t_inb_invoice
	WHERE   status = :1
			AND    active_status = :2
			AND    inv_version = :3
			AND    job_id = :4
			AND invoice_file_name IS NOT NULL AND invoice_file_path IS NOT NULL'--PRB0053005 Excluding the invoices which are not having PDF from revalidation
	BULK COLLECT INTO ValidateCostType_Rec
	USING pkg_common_util.v_inb_inv_cost_calc_start,pkg_common_util.v_y_status,	pkg_common_util.v_inb_inv_version_def,p_job_id;

	/* Fetch Records from Invoice BL Line Item table with status as  Cost Calculation/Invoice Verification Start */
 --destination country contains final destination country value
	EXECUTE IMMEDIATE
	'SELECT inv.invoice_no,
			inv.carrier_id,
			bl_item.bl_lne_itm_id ,
			inv.inv_id        ,
			inco.incoterm_id ,
			inco.incoterm_code,
			bl_item.cost_type_id,
			is_material_country,
			tax_level		,
			bl_item.material_tax_code,
			final_dest_ctry_id,
            origin_ctry_id,
			inv.sail_type_id,
			inv.ship_mode_id
	FROM   t_inb_inv_bl_line_item bl_item , t_inb_invoice inv , t_incoterm inco
	WHERE  bl_item.inv_id = inv.inv_id
			AND    inv.status = :1
			AND    inv.active_status = :2
			AND    inv.incoterm_id = inco.incoterm_id
			AND    inv.job_id = :3
			AND invoice_file_name IS NOT NULL AND invoice_file_path IS NOT NULL'--PRB0053005 Excluding the invoices which are not having PDF from revalidation
	BULK COLLECT INTO ValidateCostType_BL_Rec
	USING pkg_common_util.v_inb_inv_cost_calc_start,pkg_common_util.v_y_status,p_job_id;

	lv_prev_invoice:=NULL;

	/* Load T_Country table data to Country_rec variable */ --<<WAVE2 Requirement >>----
	FOR rec IN (SELECT * FROM t_country)
	LOOP
		country_rec(rec.country_id) :=  rec.country_code;
	END LOOP;

	/* Load T_Costtype table data to Cost_type_rec variable */ --<<WAVE2 Requirement >>----
	FOR rec IN (SELECT * FROM t_costtype)
	LOOP
		cost_type_rec_comb(rec.cost_type_id):=rec.cost_type_code||'-'||rec.cost_type_desc; --<<WAVE2 Requirement >>----
	END LOOP;

	/* Loop for getting the cost Type eligibility for BL line item level costTypes with Incoterm */
	FOR idx IN 1 .. ValidateCostType_BL_Rec.COUNT
	LOOP
		BEGIN
            v_CostTypeEligibility:=null;
			v_incoterm_id   := ValidateCostType_BL_Rec (idx).incoterm_id;
			v_incoterm_code := ValidateCostType_BL_Rec (idx).incoterm_code;
			v_inv_id := ValidateCostType_BL_Rec (idx).inv_id;
            v_origin_ctry_id := ValidateCostType_BL_Rec (idx).origin_ctry_id;
            v_ctry_costtype_fob:=NULL; --GLC-195


			/* Looking for eligibility of CostTypeId for Incoterm based on configuration in t_incoterm_costtype_map table
			Eligible  - if Applicable column value is Yes , MayBe
			Eligible  - if Applicable column value is No */
            --CR 70
            EXECUTE IMMEDIATE 'SELECT /*+ result_cache */  count(1)
            FROM T_FIA_CONFIG
            WHERE KEY_CATEGORY = :1
            AND instr(('',''||key_value||'',''),'',''||:2||'','')> 0'
            INTO v_ctry_costtype_fob
            USING v_fob_bypassed, v_origin_ctry_id;

            IF v_ctry_costtype_fob = 0
            THEN
			SELECT /*+ result_cache */
					DECODE (applicable, pkg_common_util.v_yes_value, pkg_common_util.v_eligible,
										pkg_common_util.v_maybe_value, pkg_common_util.v_eligible,
									    pkg_common_util.v_no_value, pkg_common_util.v_not_eligible) INTO v_CostTypeEligibility
			FROM 	t_incoterm_costtype_map inco
			WHERE   inco.cost_type_id = ValidateCostType_BL_Rec(idx).cost_type_id
					AND incoterm_id = v_incoterm_id;

            --Reset Error Message
            ELSE
            SELECT /*+ result_cache */CASE WHEN incoterm_id = v_incoterm_id_fob AND (INSTR (','||v_origin_costtype||',' , ','||ValidateCostType_BL_Rec(idx).cost_type_id||',') >0)
                                           THEN pkg_common_util.v_eligible
                                           ELSE DECODE (applicable, pkg_common_util.v_yes_value, pkg_common_util.v_eligible,
										        pkg_common_util.v_maybe_value, pkg_common_util.v_eligible,
                                                pkg_common_util.v_no_value, pkg_common_util.v_not_eligible) END
                                                INTO v_CostTypeEligibility
			FROM 	t_incoterm_costtype_map inco
			WHERE   inco.cost_type_id = ValidateCostType_BL_Rec(idx).cost_type_id
					AND incoterm_id = v_incoterm_id;


            END IF;

			v_err_msg := NULL;

			/* Creating Error Message if CostType is not eligible for Incoterm */
			IF v_CostTypeEligibility = pkg_common_util.v_not_eligible THEN
				SELECT /*+ result_cache */ cost_type_desc INTO v_cost_type_desc
				FROM 	t_costtype
				WHERE 	cost_type_id = ValidateCostType_BL_Rec(idx).cost_type_id;

				v_err_msg :='Cost type '|| ''''	|| v_cost_type_desc	|| ''''	|| ' is not valid for the incoterm '|| ''''|| v_incoterm_code|| '''';
			END IF;

			/* Updating CostType Eligibility value to 1 if eligible and 0 if not eligible
			Updating Error Status as Y if Cost Type is not eligible , N if eligible
			Updating Error Message if Error Status is Y */
			UPDATE 	t_inb_inv_bl_line_item
			SET 	cost_type_eligibility = v_CostTypeEligibility,
					error_status 		  =	DECODE(v_CostTypeEligibility,pkg_common_util.v_eligible, pkg_common_util.v_n_status,pkg_common_util.v_y_status),
					error_message 		  = DECODE (v_CostTypeEligibility,pkg_common_util.v_eligible, error_message,v_err_msg||'|'||error_message)
			WHERE   bl_lne_itm_id 		  = ValidateCostType_BL_Rec(idx).bl_lne_itm_id
					AND inv_id 			  = ValidateCostType_BL_Rec(idx).inv_id;
			COMMIT;

		EXCEPTION
			WHEN OTHERS THEN
            DBMS_OUTPUT.put_line(dbms_utility.format_error_backtrace);
				v_err_msg := 'No Configuration available in t_incoterm_costtype_map '||SUBSTR ( SQLERRM ,1,200);

				SELECT cost_type_desc INTO v_cost_type_desc
				FROM 	t_costtype
				WHERE 	cost_type_id = ValidateCostType_BL_Rec(idx).cost_type_id;

                --RFC 182 -Invoice Status disputed Internal is added - error message updated same as failed reason
				UPDATE t_inb_invoice
				SET status 		 = pkg_common_util.v_inb_inv_verification_error,
                    invoice_status = pkg_common_util.v_disputed_internal,
					failed_reason = REPLACE(REPLACE(pkg_common_util.v_incoterm_config_fld_reason,'XX',v_incoterm_code),'YY',v_cost_type_desc),--PRB0052468
					error_status = pkg_common_util.v_y_status,
					error_message= CASE WHEN INSTR(error_message,'Mapping not setup for Incoterm')>0 THEN error_message ELSE LTRIM(error_message||'|'||REPLACE(REPLACE(pkg_common_util.v_incoterm_config_fld_reason,'XX',v_incoterm_code),'YY',v_cost_type_desc),'|') END
				WHERE inv_id 	 = ValidateCostType_BL_Rec(idx).inv_id
					  AND status = pkg_common_util.v_inb_inv_cost_calc_start;

				lv_update_cnt:=sql%ROWCOUNT;

				pkg_common_util.pr_error_log
				(
					p_event_id        => v_event_id,
					p_invoice_no      => ValidateCostType_BL_Rec (idx).invoice_no,
					p_carrier_id      => ValidateCostType_BL_Rec (idx).carrier_id,
					p_error_type      => pkg_common_util.v_technical_error,
					p_error_process   => pkg_common_util.v_inb_inv_verf_error_process,
					p_log_level       => pkg_common_util.v_error_5,
					p_log_message     => v_err_msg ||' for cost type id:'||ValidateCostType_BL_Rec(idx).cost_type_id ,
					p_created_by      => v_interface_name
				);
				--Notification for incoterm and cost type configuration is missed
				--//6.10.1 Send notification to Carriers
                --RFC 182 - Notification sent to FIP support with reason same as invoice  failed reason
				IF INSTR(lv_config_error_codes,pkg_common_util.v_inb_inv_verification_error)>0 AND lv_update_cnt > 0 THEN

                  lv_notification_reason := NULL;

                  SELECT failed_reason INTO lv_notification_reason
                  FROM t_inb_invoice
                  WHERE invoice_no=ValidateCostType_BL_Rec (idx).invoice_no;

					pkg_load_inbound_invoices.sp_notification_rec_insertion
					(
						pi_invoice_no				=> ValidateCostType_BL_Rec (idx).invoice_no,
						pi_carrier_id				=> ValidateCostType_BL_Rec (idx).carrier_id,
						pi_notification_category	=> pkg_common_util.v_inb_costcalculation_cat,
						pi_notification_reason		=> lv_notification_reason,
						pi_market_user_id			=> 108 --pkg_load_inbound_invoices.fn_get_carrier_assigned_roleid(ValidateCostType_BL_Rec (idx).carrier_id)
					);
				END IF;
		END;
		-- TAX Validation Logic --<<WAVE2 Requirement >>----
		--If tax level is Item(cost type level)
		IF ValidateCostType_BL_Rec(idx).tax_level='I' THEN
			lv_tax_percentage		:=NULL;
			lv_tax_error_message	:=NULL;
		--Finding Matching record based on final destination country and cost type id and tax code
			--if this function return any value, it means one of the combination is missed
			--Destination country contains final destination value
			lv_tax_error_message:=	fn_mat_ctry_tax_validation
			(
				pi_tax_level				=> ValidateCostType_BL_Rec(idx).tax_level,
				pi_destination_ctry			=> ValidateCostType_BL_Rec(idx).final_destination_country,
				pi_cost_type_id				=> ValidateCostType_BL_Rec(idx).cost_type_id,
				pi_tax_code					=> ValidateCostType_BL_Rec(idx).material_tax_code,
				po_tax_percentage			=> lv_tax_percentage
			);

			UPDATE t_inb_inv_bl_line_item
			SET		error_status  =  CASE WHEN lv_tax_error_message IS NOT NULL THEN pkg_common_util.v_y_status ELSE error_status END,
					error_message = CASE WHEN lv_tax_error_message IS NOT NULL THEN error_message||'|'||lv_tax_error_message ELSE error_message END,
					calculated_tax_per = lv_tax_percentage
			WHERE   bl_lne_itm_id 	= ValidateCostType_BL_Rec(idx).bl_lne_itm_id
					AND inv_id 		= ValidateCostType_BL_Rec(idx).inv_id;

			IF 	lv_tax_error_message IS NOT NULL THEN
				UPDATE t_inb_invoice
				SET	   error_message = CASE WHEN INSTR(error_message,'Tax validation is failed for cost type and taxcode and Final Destination country combination')=0 THEN error_message||'|'||'Tax validation is failed for cost type and taxcode and Final Destination country combination'
									         ELSE error_message END,
					   error_status  = pkg_common_util.v_y_status
				WHERE  inv_id = ValidateCostType_BL_Rec(idx).inv_id
						AND status = pkg_common_util.v_inb_inv_cost_calc_start;
			END IF;
		END IF;
		--Sailtype Costtype Check
		IF ValidateCostType_BL_Rec(idx).ship_mode_id IN (pkg_common_util.v_truck_shipmode_2,pkg_common_util.v_air_shipmode_3) THEN
				lv_sailtype_costtype_check:=NULL;
				BEGIN
					lv_sailtype_costtype_check:=sailtype_costtype_map_tab(ValidateCostType_BL_Rec(idx).sail_type_id||'#'||ValidateCostType_BL_Rec(idx).cost_type_id);
				EXCEPTION
					WHEN OTHERS THEN
                    DBMS_OUTPUT.put_line('Error : '||dbms_utility.format_error_backtrace||sqlerrm);
						lv_sailtype_costtype_check:=NULL;
						v_err_msg := 'No Configuration available in t_incoterm_costtype_map '||SUBSTR ( SQLERRM ,1,200);

						SELECT cost_type_desc INTO lv_costtype_desc
						FROM 	t_costtype
						WHERE 	cost_type_id = ValidateCostType_BL_Rec(idx).cost_type_id;

						SELECT sail_type_desc INTO lv_sailtype_desc
						FROM 	t_sailtype
						WHERE 	sail_type_id = ValidateCostType_BL_Rec(idx).sail_type_id;

                        --RFC 182 -Invoice Status disputed Internal is added - error message updated same as failed reason
						UPDATE t_inb_invoice
						SET status 		 = pkg_common_util.v_inb_sail_costtype_mismatch,
                            invoice_status = pkg_common_util.v_disputed_internal,
							failed_reason = REPLACE(REPLACE(pkg_common_util.v_sailcost_failed_reason,'XX',lv_sailtype_desc),'YY',lv_costtype_desc),--PRB0052468
							error_status = pkg_common_util.v_y_status,
							error_message= CASE WHEN INSTR(error_message,'Mapping not setup for Sail Type')>0 THEN error_message
												ELSE LTRIM(error_message||'|'||REPLACE(REPLACE(pkg_common_util.v_sailcost_failed_reason,'XX',lv_sailtype_desc),'YY',lv_costtype_desc),'|') END
						WHERE inv_id 	 = ValidateCostType_BL_Rec(idx).inv_id
							  AND status = pkg_common_util.v_inb_inv_cost_calc_start;

						lv_update_cnt:=sql%ROWCOUNT;

						pkg_common_util.pr_error_log
						(
							p_event_id        => v_event_id,
							p_invoice_no      => ValidateCostType_BL_Rec (idx).invoice_no,
							p_carrier_id      => ValidateCostType_BL_Rec (idx).carrier_id,
							p_error_type      => pkg_common_util.v_technical_error,
							p_error_process   => pkg_common_util.v_inb_inv_verf_error_process,
							p_log_level       => pkg_common_util.v_error_5,
							p_log_message     => v_err_msg ||' for cost type id:'||ValidateCostType_BL_Rec(idx).cost_type_id ,
							p_created_by      => v_interface_name
						);
						--Notification for incoterm and cost type configuration is missed
						--//6.10.1 Send notification to Carriers
                        --RFC 182 - Notification sent to FIP support with reason same as invoice  failed reason
						IF INSTR(lv_config_error_codes,pkg_common_util.v_inb_sail_costtype_mismatch)>0 AND lv_update_cnt > 0 THEN
                        lv_notification_reason := NULL;

                          SELECT failed_reason INTO lv_notification_reason
                          FROM t_inb_invoice
                          WHERE invoice_no=ValidateCostType_BL_Rec (idx).invoice_no;

							pkg_load_inbound_invoices.sp_notification_rec_insertion
							(
								pi_invoice_no				=> ValidateCostType_BL_Rec (idx).invoice_no,
								pi_carrier_id				=> ValidateCostType_BL_Rec (idx).carrier_id,
								pi_notification_category	=> pkg_common_util.v_inb_costcalculation_cat,
								pi_notification_reason		=> lv_notification_reason,--'No Configuration available for Sail type cost type map',
								pi_market_user_id			=> 108 --pkg_load_inbound_invoices.fn_get_carrier_assigned_roleid(ValidateCostType_BL_Rec (idx).carrier_id)
							);
						END IF;
				END;
			IF  lv_sailtype_costtype_check = pkg_common_util.v_no_value	THEN
				UPDATE t_inb_invoice
				SET error_status = pkg_common_util.v_y_status,
					error_message= CASE WHEN INSTR(error_message,'One of More cost Types are not applicable for Sailtype')>0 THEN error_message
										ELSE LTRIM(error_message||'|'||'One of More cost Types are not applicable for Sailtype','|') END
				WHERE inv_id 	 = ValidateCostType_BL_Rec(idx).inv_id
					  AND INSTR(error_message,'One of More cost Types are not applicable for Sailtype')=0;
				COMMIT;
			END IF;
		END IF;

        ---------------------------------------- Newly added - RFC 257 -----------------------------------------

        IF ValidateCostType_BL_Rec(idx).ship_mode_id = pkg_common_util.v_ocean_shipmode_1 THEN

        UPDATE t_inb_invoice
		SET status 		     = pkg_common_util.v_inb_inv_matching_completed,
            invoice_status   = pkg_common_util.v_cn_auto_requested_status,
			validation_notes = '1063 - VGM fee - Cost type not applicable for Origin country -- ' || origin_port_id
        WHERE inv_id 	 = ValidateCostType_BL_Rec(idx).inv_id
            AND ValidateCostType_BL_Rec(idx).cost_type_id = 139
            AND origin_ctry_id NOT IN (16,202)
			AND status = pkg_common_util.v_inb_inv_cost_calc_start
            AND active_status = pkg_common_util.v_y_status;

			UPDATE t_inb_invoice inv
        SET status 		     = pkg_common_util.v_inb_inv_matching_completed,
            invoice_status   = pkg_common_util.v_cn_auto_requested_status,
            validation_notes = 'One of More cost Types are not applicable for Incoterm -- ' || incoterm_id
        WHERE inv_id 	 = ValidateCostType_BL_Rec(idx).inv_id
            AND ValidateCostType_BL_Rec(idx).cost_type_id = 31
            AND incoterm_id not in (SELECT incoterm_id FROM t_incoterm_costtype_map WHERE applicable=pkg_common_util.v_yes_value AND inv.incoterm_id=incoterm_id)
            AND status = pkg_common_util.v_inb_inv_cost_calc_start
            AND active_status = pkg_common_util.v_y_status;

        END IF;

	END LOOP;
	COMMIT;

	/* Fetch Records from Invoice Container Line Item table with status as  Cost Calculation/Invoice Verification Start */
	EXECUTE IMMEDIATE
	'SELECT inv.invoice_no,
			inv.carrier_id,
			cont_item.cont_lne_itm_id ,
			inv.inv_id          ,
			inco.incoterm_id ,
			inco.incoterm_code,
			cont_item.cost_type_id,
			is_material_country,
			tax_level		,
			cont_item.material_tax_code,
			final_dest_ctry_id,
            origin_ctry_id,
            inv.sail_type_id,
			inv.ship_mode_id
	FROM   t_inb_inv_cont_line_item cont_item , t_inb_invoice inv , t_incoterm inco
	WHERE  cont_item.inv_id = inv.inv_id
			AND    inv.status = :1
			AND    inv.active_status = :2
			AND    inv.incoterm_id = inco.incoterm_id
			AND    inv.job_id = :3
			AND invoice_file_name IS NOT NULL AND invoice_file_path IS NOT NULL'--PRB0053005 Excluding the invoices which are not having PDF from revalidation
	BULK COLLECT INTO ValidateCostType_Cont_Rec
	USING pkg_common_util.v_inb_inv_cost_calc_start, pkg_common_util.v_y_status, p_job_id;

	/* Loop for getting the cost Type eligibility for Container line item level costTypes with Incoterm */
	FOR idx IN 1 .. ValidateCostType_Cont_Rec.COUNT
	LOOP
		BEGIN
            v_CostTypeEligibility:=null;
			v_incoterm_id   := ValidateCostType_Cont_Rec (idx).incoterm_id;
			v_incoterm_code := ValidateCostType_Cont_Rec (idx).incoterm_code;
			v_inv_id 		:= ValidateCostType_Cont_Rec (idx).inv_id;
            v_origin_ctry_id := ValidateCostType_Cont_Rec (idx).origin_ctry_id;
            v_ctry_costtype_fob:=NULL; --GLC-195

		   /* Looking for eligibility of CostTypeId for Incoterm based on configuration in t_incoterm_costtype_map table
			  Eligible  - if Applicable column value is Yes , MayBe
			  Eligible  - if Applicable column value is No */
            --CR 70
            EXECUTE IMMEDIATE 'SELECT count(1)
            FROM T_FIA_CONFIG
            WHERE KEY_CATEGORY = :1
            AND instr(('',''||key_value||'',''),'',''||:3||'','')> 0'
            INTO v_ctry_costtype_fob
            using v_fob_bypassed,v_origin_ctry_id;

            IF v_ctry_costtype_fob = 0
            THEN
            SELECT /*+ result_cache */
				DECODE (applicable,pkg_common_util.v_yes_value, pkg_common_util.v_eligible,
                                   pkg_common_util.v_maybe_value, pkg_common_util.v_eligible,
                                   pkg_common_util.v_no_value, pkg_common_util.v_not_eligible) INTO v_CostTypeEligibility
			FROM	t_incoterm_costtype_map inco
			WHERE   inco.cost_type_id = ValidateCostType_Cont_Rec(idx).cost_type_id
					AND incoterm_id = v_incoterm_id;

            ELSE
            SELECT /*+ result_cache */CASE WHEN incoterm_id = v_incoterm_id_fob AND (INSTR (','||v_origin_costtype||',' , ','||ValidateCostType_cont_Rec(idx).cost_type_id||',') >0)
                                           THEN pkg_common_util.v_eligible
                                           ELSE DECODE (applicable, pkg_common_util.v_yes_value, pkg_common_util.v_eligible,
										        pkg_common_util.v_maybe_value, pkg_common_util.v_eligible,
                                                pkg_common_util.v_no_value, pkg_common_util.v_not_eligible) END
                                                INTO v_CostTypeEligibility
			FROM 	t_incoterm_costtype_map inco
			WHERE   inco.cost_type_id = ValidateCostType_cont_Rec(idx).cost_type_id
					AND incoterm_id = v_incoterm_id;
            END IF;

			--Reset Error Message
			v_err_msg := NULL;
			/* Creating Error Message if CostType is not eligible for Incoterm */
			IF v_CostTypeEligibility = pkg_common_util.v_not_eligible THEN
				SELECT /*+ result_cache */ cost_type_desc INTO v_cost_type_desc
				FROM 	t_costtype
				WHERE 	cost_type_id = ValidateCostType_Cont_Rec(idx).cost_type_id;

				v_err_msg :='Cost type '|| ''''|| v_cost_type_desc|| ''''|| ' is not valid for the incoterm '|| ''''|| v_incoterm_code|| '''';
		   END IF;

			/* Updating CostType Eligibility value to 1 if eligible and 0 if not eligible
			Updating Error Status as Y if Cost Type is not eligible , N if eligible
			Updating Error Message if Error Status is Y */


			UPDATE 	t_inb_inv_cont_line_item
			SET 	cost_type_eligibility = v_CostTypeEligibility,
					error_status 		  = DECODE(v_CostTypeEligibility,pkg_common_util.v_eligible, pkg_common_util.v_n_status,pkg_common_util.v_y_status),
					error_message 		  = DECODE (v_CostTypeEligibility,pkg_common_util.v_eligible, error_message,v_err_msg)
			WHERE   cont_lne_itm_id = ValidateCostType_Cont_Rec(idx).cont_lne_itm_id
					AND inv_id = ValidateCostType_Cont_Rec(idx).inv_id;
			COMMIT;

		EXCEPTION
			WHEN OTHERS THEN
            DBMS_OUTPUT.put_line(dbms_utility.format_error_backtrace);
				v_err_msg := 'No Configuration available in t_incoterm_costtype_map '||SUBSTR ( SQLERRM ,1,200) ;

				SELECT cost_type_desc INTO v_cost_type_desc
				FROM 	t_costtype
				WHERE 	cost_type_id = ValidateCostType_Cont_Rec(idx).cost_type_id;

                --RFC 182 -Invoice Status disputed Internal is added - error message updated same as failed reason
				UPDATE t_inb_invoice
				SET   	status = pkg_common_util.v_inb_inv_verification_error,
                        invoice_status = pkg_common_util.v_disputed_internal,
						failed_reason = REPLACE(REPLACE(pkg_common_util.v_incoterm_config_fld_reason,'XX',v_incoterm_code),'YY',v_cost_type_desc),--PRB0052468
						error_status = pkg_common_util.v_y_status,
						error_message =CASE WHEN INSTR(error_message,'Mapping not setup for Incoterm')>0 THEN error_message ELSE LTRIM(error_message||'|'||REPLACE(REPLACE(pkg_common_util.v_incoterm_config_fld_reason,'XX',v_incoterm_code),'YY',v_cost_type_desc),'|') END
				WHERE 	inv_id = ValidateCostType_Cont_Rec(idx).inv_id
						AND status = pkg_common_util.v_inb_inv_cost_calc_start;
				lv_update_cnt:=sql%ROWCOUNT;

				pkg_common_util.pr_error_log
				(
					p_event_id        => v_event_id,
					p_invoice_no      => ValidateCostType_Cont_Rec (idx).invoice_no,
					p_carrier_id      => ValidateCostType_Cont_Rec (idx).carrier_id,
					p_error_type      => pkg_common_util.v_technical_error,
					p_error_process   => pkg_common_util.v_inb_inv_verf_error_process,
					p_log_level       => pkg_common_util.v_error_5,
					p_log_message     => v_err_msg ||' for cost type id:'||ValidateCostType_Cont_Rec(idx).cost_type_id,
					p_created_by      => v_interface_name
				);

				--//6.10.1 Send notification to Carriers
                --RFC 182 - Notification sent to FIP support with reason same as invoice  failed reason
				IF INSTR(lv_config_error_codes,pkg_common_util.v_inb_inv_verification_error)>0 AND lv_update_cnt > 0 THEN

                  lv_notification_reason := NULL;

                  SELECT failed_reason INTO lv_notification_reason
                  FROM t_inb_invoice
                  WHERE invoice_no=ValidateCostType_Cont_Rec (idx).invoice_no;

					pkg_load_inbound_invoices.sp_notification_rec_insertion
					(
						pi_invoice_no				=> ValidateCostType_Cont_Rec (idx).invoice_no,
						pi_carrier_id				=> ValidateCostType_Cont_Rec (idx).carrier_id,
						pi_notification_category	=> pkg_common_util.v_inb_costcalculation_cat,
						pi_notification_reason		=> lv_notification_reason,
						pi_market_user_id			=> 108 --pkg_load_inbound_invoices.fn_get_carrier_assigned_roleid(ValidateCostType_Cont_Rec (idx).carrier_id)
					);
				END IF;
		END;

		-- TAX Validation Logic --<<WAVE2 Requirement >>----
		--If tax level is Item(cost type level)
		--Destination country contains final destination country
		IF ValidateCostType_Cont_Rec(idx).tax_level ='I' THEN
			lv_tax_percentage		:=NULL;
			lv_tax_error_message	:=NULL;
			lv_tax_error_message:=	fn_mat_ctry_tax_validation
			(
				pi_tax_level				=> ValidateCostType_Cont_Rec(idx).tax_level,
				pi_destination_ctry			=> ValidateCostType_Cont_Rec(idx).final_destination_country,
				pi_cost_type_id				=> ValidateCostType_Cont_Rec(idx).cost_type_id,
				pi_tax_code					=> ValidateCostType_Cont_Rec(idx).material_tax_code,
				po_tax_percentage			=> lv_tax_percentage
			);

			UPDATE t_inb_inv_cont_line_item
			SET		error_status  = CASE WHEN lv_tax_error_message IS NOT NULL THEN pkg_common_util.v_y_status ELSE error_status END,
					error_message = CASE WHEN lv_tax_error_message IS NOT NULL THEN error_message||'|'||lv_tax_error_message ELSE error_message END,
					calculated_tax_per = lv_tax_percentage
			WHERE   cont_lne_itm_id = ValidateCostType_Cont_Rec(idx).cont_lne_itm_id
					AND inv_id = ValidateCostType_Cont_Rec(idx).inv_id;

			IF 	lv_tax_error_message IS NOT NULL THEN
				UPDATE t_inb_invoice
				SET	   error_message = CASE WHEN INSTR(NVL(error_message,'-'),'Tax validation is failed for cost type and taxcode and Final Destination country combination')=0 THEN error_message||'|'||'Tax validation is failed for cost type and taxcode and Final Destination country combination' ELSE error_message END,
					   error_status  = pkg_common_util.v_y_status
				WHERE  inv_id = ValidateCostType_Cont_Rec(idx).inv_id
						AND status = pkg_common_util.v_inb_inv_cost_calc_start;
			END IF;
		END IF;

           ---------------------------------------- Newly added - RFC 257 -----------------------------------------

        IF ValidateCostType_Cont_Rec(idx).ship_mode_id = pkg_common_util.v_ocean_shipmode_1 THEN

        UPDATE t_inb_invoice
		SET status 		     =  pkg_common_util.v_inb_inv_matching_completed,
            invoice_status   =  pkg_common_util.v_cn_auto_requested_status,
			validation_notes = '1063 - VGM fee - Cost type not applicable for Origin country -- ' || origin_port_id
        WHERE inv_id 	 = ValidateCostType_Cont_Rec(idx).inv_id
            AND ValidateCostType_Cont_Rec(idx).cost_type_id = 139
            AND origin_ctry_id NOT IN (16,202)
			AND status = pkg_common_util.v_inb_inv_cost_calc_start
            AND active_status = pkg_common_util.v_y_status;

        END IF;

		COMMIT;
	END LOOP;
	COMMIT;

	/* Fetch Records from Invoice SO Line Item table with status as  Cost Calculation/Invoice Verification Start */
	EXECUTE IMMEDIATE
	'SELECT inv.invoice_no,
			inv.carrier_id,
			so_item.so_lne_itm_id ,
			inv.inv_id        ,
			inco.incoterm_id ,
			inco.incoterm_code,
			so_item.cost_type_id,
			is_material_country,
			tax_level		,
			NULL material_tax_code,
			final_dest_ctry_id,
            origin_ctry_id,
			inv.sail_type_id,
			inv.ship_mode_id
	FROM   t_inb_inv_so_line_item so_item , t_inb_invoice inv , t_incoterm inco
	WHERE  so_item.inv_id = inv.inv_id
			AND    inv.status = :1
			AND    inv.active_status = :2
			AND    inv.incoterm_id = inco.incoterm_id
			AND    inv.job_id = :3
			AND invoice_file_name IS NOT NULL AND invoice_file_path IS NOT NULL'--PRB0053005 Excluding the invoices which are not having PDF from revalidation

	BULK COLLECT INTO ValidateCostType_so_Rec
	USING pkg_common_util.v_inb_inv_cost_calc_start,pkg_common_util.v_y_status,p_job_id;

	/* Loop for getting the cost Type eligibility for SO line item level costTypes with Incoterm */
	FOR idx IN 1 .. ValidateCostType_SO_Rec.COUNT
	LOOP
		BEGIN
            v_CostTypeEligibility:=null;
			v_incoterm_id   := ValidateCostType_SO_Rec (idx).incoterm_id;
			v_incoterm_code := ValidateCostType_SO_Rec (idx).incoterm_code;
			v_inv_id := ValidateCostType_SO_Rec (idx).inv_id;
            v_origin_ctry_id := ValidateCostType_SO_Rec (idx).origin_ctry_id;
            v_ctry_costtype_fob:=NULL;  --GLC-195

			/* Looking for eligibility of CostTypeId for Incoterm based on configuration in t_incoterm_costtype_map table
			Eligible  - if Applicable column value is Yes , MayBe
			Eligible  - if Applicable column value is No */
            --CR 70
            EXECUTE IMMEDIATE 'SELECT /*+ result_cache */ count(1)
            FROM T_FIA_CONFIG
            WHERE KEY_CATEGORY = :1
            AND instr(('',''||key_value||'',''),'',''||:2||'','')> 0'
            INTO v_ctry_costtype_fob
            USING v_fob_bypassed,v_origin_ctry_id ;

            IF v_ctry_costtype_fob = 0
            THEN
			SELECT /*+ result_cache */ DECODE (applicable,pkg_common_util.v_yes_value, pkg_common_util.v_eligible,
												pkg_common_util.v_maybe_value, pkg_common_util.v_eligible,pkg_common_util.v_no_value, pkg_common_util.v_not_eligible)
										INTO v_CostTypeEligibility
			FROM 	t_incoterm_costtype_map inco
			WHERE   inco.cost_type_id = ValidateCostType_SO_Rec(idx).cost_type_id
					AND incoterm_id = v_incoterm_id;

            ELSE
            SELECT /*+ result_cache */CASE WHEN incoterm_id = v_incoterm_id_fob AND (INSTR (','||v_origin_costtype||',' , ','||ValidateCostType_SO_Rec(idx).cost_type_id||',') >0)
                                           THEN pkg_common_util.v_eligible
                                           ELSE DECODE (applicable, pkg_common_util.v_yes_value, pkg_common_util.v_eligible,
										        pkg_common_util.v_maybe_value, pkg_common_util.v_eligible,
                                                pkg_common_util.v_no_value, pkg_common_util.v_not_eligible) END
                                                INTO v_CostTypeEligibility
			FROM 	t_incoterm_costtype_map inco
			WHERE   inco.cost_type_id = ValidateCostType_SO_Rec(idx).cost_type_id
					AND incoterm_id = v_incoterm_id;
            END IF;

			--Reset Error Message
			v_err_msg := NULL;
			/* Creating Error Message if CostType is not eligible for Incoterm */
			IF v_CostTypeEligibility = pkg_common_util.v_not_eligible THEN
				SELECT /*+ result_cache */ cost_type_desc INTO v_cost_type_desc
				FROM 	t_costtype
				WHERE 	cost_type_id = ValidateCostType_SO_Rec(idx).cost_type_id;

				v_err_msg :='Cost type '|| ''''|| v_cost_type_desc|| ''''|| ' is not valid for the incoterm '|| ''''|| v_incoterm_code|| '''';
			END IF;

			/* Updating CostType Eligibility value to 1 if eligible and 0 if not eligible
			Updating Error Status as Y if Cost Type is not eligible , N if eligible
			Updating Error Message if Error Status is Y */
			UPDATE 	t_inb_inv_so_line_item
			SET 	cost_type_eligibility = v_CostTypeEligibility,
					error_status 		  = DECODE (v_CostTypeEligibility,pkg_common_util.v_eligible, pkg_common_util.v_n_status,pkg_common_util.v_y_status),
					error_message 		  =	DECODE (v_CostTypeEligibility,pkg_common_util.v_eligible, error_message,v_err_msg||'|'||error_message)
			WHERE   so_lne_itm_id = ValidateCostType_SO_Rec(idx).so_lne_itm_id
					AND inv_id = ValidateCostType_SO_Rec(idx).inv_id;
			COMMIT;

		EXCEPTION
			WHEN OTHERS THEN
             DBMS_OUTPUT.put_line(dbms_utility.format_error_backtrace);
				v_err_msg := 'No Configuration available in t_incoterm_costtype_map '||SUBSTR ( SQLERRM ,1,200) ;

				SELECT cost_type_desc INTO v_cost_type_desc
				FROM 	t_costtype
				WHERE 	cost_type_id = ValidateCostType_SO_Rec(idx).cost_type_id;

                --RFC 182 -Invoice Status disputed Internal is added - error message updated same as failed reason
				UPDATE t_inb_invoice
				SET status = pkg_common_util.v_inb_inv_verification_error,
                    invoice_status = pkg_common_util.v_disputed_internal,
					failed_reason = REPLACE(REPLACE(pkg_common_util.v_incoterm_config_fld_reason,'XX',v_incoterm_code),'YY',v_cost_type_desc),--PRB0052468
					error_status = pkg_common_util.v_y_status,
					error_message = CASE WHEN INSTR(error_message,'Mapping not setup for Incoterm')>0 THEN error_message ELSE LTRIM(error_message||'|'||REPLACE(REPLACE(pkg_common_util.v_incoterm_config_fld_reason,'XX',v_incoterm_code),'YY',v_cost_type_desc),'|') END
				WHERE inv_id = ValidateCostType_SO_Rec(idx).inv_id
					AND status = pkg_common_util.v_inb_inv_cost_calc_start;

				lv_update_cnt:=sql%ROWCOUNT;

				pkg_common_util.pr_error_log
				(
					p_event_id        => v_event_id,
					p_invoice_no      => ValidateCostType_SO_Rec (idx).invoice_no,
					p_carrier_id      => ValidateCostType_SO_Rec (idx).carrier_id,
					p_error_type      => pkg_common_util.v_technical_error,
					p_error_process   => pkg_common_util.v_inb_inv_verf_error_process,
					p_log_level       => pkg_common_util.v_error_5,
					p_log_message     => v_err_msg ||' for cost type id:'||ValidateCostType_SO_Rec(idx).cost_type_id ,
					p_created_by      => v_interface_name
				);
				--Notification for incoterm and cost type configuration is missed
				--//6.10.1 Send notification to Carriers
                --RFC 182 - Notification sent to FIP support with reason same as invoice  failed reason
				IF INSTR(lv_config_error_codes,pkg_common_util.v_inb_inv_verification_error)>0 AND lv_update_cnt > 0 THEN

                  lv_notification_reason := NULL;

                  SELECT failed_reason INTO lv_notification_reason
                  FROM t_inb_invoice
                  WHERE invoice_no=ValidateCostType_SO_Rec (idx).invoice_no;

					pkg_load_inbound_invoices.sp_notification_rec_insertion
					(
						pi_invoice_no				=> ValidateCostType_SO_Rec (idx).invoice_no,
						pi_carrier_id				=> ValidateCostType_SO_Rec (idx).carrier_id,
						pi_notification_category	=> pkg_common_util.v_inb_costcalculation_cat,
						pi_notification_reason		=> lv_notification_reason,
						pi_market_user_id			=> 108 --pkg_load_inbound_invoices.fn_get_carrier_assigned_roleid(ValidateCostType_SO_Rec (idx).carrier_id)
					);
				END IF;
		END;
		--Sailtype Costtype Check
		IF ValidateCostType_SO_Rec(idx).ship_mode_id IN (pkg_common_util.v_truck_shipmode_2,pkg_common_util.v_air_shipmode_3) THEN
				lv_sailtype_costtype_check:=NULL;
				BEGIN
					lv_sailtype_costtype_check:=sailtype_costtype_map_tab(ValidateCostType_SO_Rec(idx).sail_type_id||'#'||ValidateCostType_SO_Rec(idx).cost_type_id);
				EXCEPTION
					WHEN OTHERS THEN
						lv_sailtype_costtype_check:=NULL;
						v_err_msg := 'No Configuration available in t_incoterm_costtype_map '||SUBSTR ( SQLERRM ,1,200);

						SELECT cost_type_desc INTO lv_costtype_desc
						FROM 	t_costtype
						WHERE 	cost_type_id = ValidateCostType_SO_Rec(idx).cost_type_id;

						SELECT sail_type_desc INTO lv_sailtype_desc
						FROM 	t_sailtype
						WHERE 	sail_type_id = ValidateCostType_SO_Rec(idx).sail_type_id;

                        --RFC 182 -Invoice Status disputed Internal is added - error message updated same as failed reason
						UPDATE t_inb_invoice
						SET status 		 = pkg_common_util.v_inb_sail_costtype_mismatch,
                            invoice_status = pkg_common_util.v_disputed_internal,
							failed_reason = REPLACE(REPLACE(pkg_common_util.v_sailcost_failed_reason,'XX',lv_sailtype_desc),'YY',lv_costtype_desc),--PRB0052468
							error_status = pkg_common_util.v_y_status,
							error_message= CASE WHEN INSTR(error_message,'Mapping not setup for Sail Type')>0 THEN error_message
												ELSE LTRIM(error_message||'|'||REPLACE(REPLACE(pkg_common_util.v_sailcost_failed_reason,'XX',lv_sailtype_desc),'YY',lv_costtype_desc),'|') END
						WHERE inv_id 	 = ValidateCostType_SO_Rec(idx).inv_id
							  AND status = pkg_common_util.v_inb_inv_cost_calc_start;

						lv_update_cnt:=sql%ROWCOUNT;

						pkg_common_util.pr_error_log
						(
							p_event_id        => v_event_id,
							p_invoice_no      => ValidateCostType_SO_Rec (idx).invoice_no,
							p_carrier_id      => ValidateCostType_SO_Rec (idx).carrier_id,
							p_error_type      => pkg_common_util.v_technical_error,
							p_error_process   => pkg_common_util.v_inb_inv_verf_error_process,
							p_log_level       => pkg_common_util.v_error_5,
							p_log_message     => v_err_msg ||' for cost type id:'||ValidateCostType_SO_Rec(idx).cost_type_id ,
							p_created_by      => v_interface_name
						);
						--Notification for incoterm and cost type configuration is missed
						--//6.10.1 Send notification to Carriers
                        --RFC 182 - Notification sent to FIP support with reason same as invoice  failed reason
						IF INSTR(lv_config_error_codes,pkg_common_util.v_inb_sail_costtype_mismatch)>0 AND lv_update_cnt > 0 THEN
                        lv_notification_reason := NULL;

                          SELECT failed_reason INTO lv_notification_reason
                          FROM t_inb_invoice
                          WHERE invoice_no=ValidateCostType_SO_Rec (idx).invoice_no;

							pkg_load_inbound_invoices.sp_notification_rec_insertion
							(
								pi_invoice_no				=> ValidateCostType_SO_Rec (idx).invoice_no,
								pi_carrier_id				=> ValidateCostType_SO_Rec (idx).carrier_id,
								pi_notification_category	=> pkg_common_util.v_inb_costcalculation_cat,
								pi_notification_reason		=> lv_notification_reason,--'No Configuration available for Sail type cost type map',
								pi_market_user_id			=> 108 --pkg_load_inbound_invoices.fn_get_carrier_assigned_roleid(ValidateCostType_SO_Rec (idx).carrier_id)
							);
						END IF;
				END;
			IF  lv_sailtype_costtype_check = pkg_common_util.v_no_value	THEN
				UPDATE t_inb_invoice
				SET error_status = pkg_common_util.v_y_status,
					error_message= CASE WHEN INSTR(error_message,'One of More cost Types are not applicable for Sailtype')>0 THEN error_message
										ELSE LTRIM(error_message||'|'||'One of More cost Types are not applicable for Sailtype','|') END
				WHERE inv_id 	 = ValidateCostType_SO_Rec(idx).inv_id
					  AND INSTR(error_message,'One of More cost Types are not applicable for Sailtype')=0;
				COMMIT;
			END IF;
		END IF;
	END LOOP;
	COMMIT;
	FOR idx IN 1 .. ValidateCostType_Rec.COUNT
	LOOP
    --RFC 182 - Vendor Check moved from PKG_INB_INV_LEGAL_VERIFICATION to PKG_INB_INV_COST_CALCULATION
       UPDATE t_inb_invoice
          SET service_provider_code = NVL(pkg_inb_inv_legal_verification.fn_derive_vendor_no (ValidateCostType_Rec(idx).service_provider,ValidateCostType_Rec(idx).final_dest_ctry_id,ValidateCostType_Rec(idx).srv_prvdr_city_id,ValidateCostType_Rec(idx).currency_id),pkg_load_inbound_invoices.gv_def_vendor_no)
          WHERE  inv_id = ValidateCostType_Rec(idx).inv_id;
         COMMIT;


         UPDATE t_inb_invoice
         SET
             status = CASE WHEN service_provider_code = pkg_load_inbound_invoices.gv_def_vendor_no THEN pkg_common_util.v_inb_inv_legalCheck_error ELSE status END,
             invoice_status = CASE WHEN service_provider_code = pkg_load_inbound_invoices.gv_def_vendor_no THEN pkg_common_util.v_disputed_internal ELSE invoice_status END,
             modification_date = SYSDATE,
             last_modified_by = v_last_modified_by,
             error_status = CASE WHEN service_provider_code = pkg_load_inbound_invoices.gv_def_vendor_no THEN pkg_common_util.v_y_status ELSE error_status END,
             error_message = LTRIM(DECODE(service_provider_code,pkg_load_inbound_invoices.gv_def_vendor_no,error_message||'|Vendor Name to Vendor Number mapping not found',error_message),'|')
         WHERE      inv_id = ValidateCostType_Rec(idx).inv_id;
         COMMIT;

         IF INSTR(lv_config_error_codes,pkg_common_util.v_inb_inv_legalCheck_error)>0 THEN
             SELECT invoice_no,carrier_id,
						  service_provider ,
						  fn_get_common_description(final_dest_ctry_id,'COUNTRY') country ,
						  fn_get_common_description(currency_id,'CURRENCY_CODE') currency,
						  fn_get_column_descriptions('T_LOCATION_CODE','LOCATION_ID',srv_prvdr_city_id) city
                          INTO Vendor_not_rec
			              FROM t_inb_invoice WHERE inv_id = ValidateCostType_Rec(idx).inv_id;

				pkg_load_inbound_invoices.sp_notification_rec_insertion
				(
					pi_invoice_no				=> ValidateCostType_Rec(idx).invoice_no,
					pi_carrier_id				=> ValidateCostType_Rec(idx).carrier_id,
					pi_notification_category	=> pkg_common_util.v_inb_legal_cat,
					pi_notification_reason		=> pkg_common_util.v_inb_legal_processing_error||' Vendor <'||Vendor_not_rec.service_provider||'>, City<'||Vendor_not_rec.city||'>, Country<'||Vendor_not_rec.country||'>, Currency<'||Vendor_not_rec.currency||'>  combination in this invoice.',
					pi_market_user_id			=> 108 --pkg_load_inbound_invoices.fn_get_carrier_assigned_roleid(legal.carrier_id)
				);
         END IF;
        --RFC 182 ends

		/* Read the CostType eligibility from invoice BL , Container Line Item tables */
		SELECT 	COUNT (1) INTO v_CostTypeEligibility
		FROM 	t_inb_invoice inv
		WHERE 	inv_id = ValidateCostType_Rec(idx).inv_id
				AND NOT EXISTS
				(
					SELECT *
					FROM 	t_inb_inv_bl_line_item bl_item
					WHERE  bl_item.inv_id = inv.inv_id
					AND cost_type_eligibility = pkg_common_util.v_not_eligible
				)
				AND NOT EXISTS
				(
					SELECT 1
					FROM 	t_inb_inv_cont_line_item cont_item
					WHERE  cont_item.inv_id = inv.inv_id
					AND cost_type_eligibility = pkg_common_util.v_not_eligible
				)
				AND NOT EXISTS
				(
					SELECT 1
					FROM   t_inb_inv_so_line_item so_item
					WHERE  so_item.inv_id = inv.inv_id
					AND cost_type_eligibility = pkg_common_util.v_not_eligible
				) ;
		v_err_msg := 'One of More cost Types are not applicable for IncotermId';

		/* Updating Error Status to Y if  CostType of any of the line items is not eligible for Incoterm
		Updating Error Status to N if all the line items are eligible for incoterm */
		UPDATE 	t_inb_invoice
		SET 	Error_status = DECODE (v_CostTypeEligibility,pkg_common_util.v_eligible, pkg_common_util.v_n_status, pkg_common_util.v_y_status),
				error_message= DECODE (v_CostTypeEligibility,pkg_common_util.v_eligible, error_message,v_err_msg||'|'||error_message)
		WHERE 	inv_id = ValidateCostType_Rec (idx).inv_id;
		COMMIT;

		-- TAX Validation Logic --<<WAVE2 Requirement >>----
		-- If tax level is Header
		--Destination country contains final destination value
		IF ValidateCostType_Rec(idx).tax_level = 'H' THEN
			lv_tax_percentage		:=NULL;
			lv_tax_error_message	:=NULL;
			lv_tax_code_check		:=NULL;
			--CR115
			lv_origin_cntry_code	:=NULL;
			lv_dest_cntry_code		:=NULL;

			--CR 115
            --RFC 195 - Tax calculation to be done only for configured destination and receiver country ( AE and ZA for now). Both receiver and destination country should be same.
			IF  (INSTR(','||lv_vat_applicable_dest_ctry||',',','||ValidateCostType_Rec(idx).dest_cntry_id||',')>0
                AND INSTR(','||lv_vat_applicable_rcvr_ctry||',',','||ValidateCostType_Rec(idx).receiver_ctry_id||',')>0
                AND ValidateCostType_Rec(idx).dest_cntry_id = ValidateCostType_Rec(idx).receiver_ctry_id)
                or
                (INSTR(','||lv_vat_app_dest_ctry||',',','||ValidateCostType_Rec(idx).dest_cntry_id||',')>0)
         THEN
                EXECUTE IMMEDIATE 'SELECT COUNT(1) FROM t_taxcode WHERE tax_code=:1' INTO lv_tax_code_check USING ValidateCostType_Rec(idx).material_tax_code;

				IF lv_tax_code_check=0 THEN
					lv_tax_error_message:='Invalid VAT Taxcode <'||ValidateCostType_Rec(idx).material_tax_code||'>|';
				ELSE
					--Cost types and Destination coutnry and tax code check in T_TAX_VALIDATION
					BEGIN

						EXECUTE IMMEDIATE 'SELECT LISTAGG(cc.cost_type_desc,'','') WITHIN GROUP(ORDER BY NULL)
						FROM (
						SELECT cost_type_id
						FROM  t_inb_inv_cont_line_item
						WHERE inv_id=:1
						UNION
						SELECT cost_type_id
						FROM  t_inb_inv_bl_line_item
						WHERE inv_id=:2
						UNION
						SELECT cost_type_id
						FROM  t_inb_inv_so_line_item
						WHERE inv_id=:3
						) inv_cost,t_costtype cc
						WHERE NOT EXISTS
						(
							SELECT 1 FROM t_tax_validation tax
							WHERE tax.cost_type_id=inv_cost.cost_type_id
								  AND tax.destination_country=:4
								  AND tax.tax_code=:5
						)
						AND inv_cost.cost_type_id=cc.cost_type_id' INTO lv_tax_error_message USING 	ValidateCostType_Rec (idx).inv_id,
						ValidateCostType_Rec (idx).inv_id,ValidateCostType_Rec (idx).inv_id,ValidateCostType_Rec(idx).dest_cntry_id,
						ValidateCostType_Rec(idx).material_tax_code;

						IF lv_tax_error_message IS NOT NULL THEN

							BEGIN
								EXECUTE IMMEDIATE 'SELECT country_code FROM t_country WHERE country_id=:1' INTO lv_origin_cntry_code USING ValidateCostType_Rec(idx).origin_cntry_id;
								EXECUTE IMMEDIATE 'SELECT country_code FROM t_country WHERE country_id=:1' INTO lv_dest_cntry_code USING ValidateCostType_Rec(idx).dest_cntry_id;
							EXCEPTION
								WHEN OTHERS THEN
									NULL;
							END;

							lv_tax_error_message:='VAT Code <'||ValidateCostType_Rec(idx).material_tax_code||'>  is not applicable for Cost Type <'||lv_tax_error_message||'>  for Source Country<'||lv_origin_cntry_code||'> and Destination Country<'||lv_dest_cntry_code||'>|';

						END IF;

					EXCEPTION
						WHEN OTHERS THEN
							lv_tax_error_message:=NULL;
					END;

					--Percentage checking with master data and invoice material tax code percentage
					IF lv_tax_error_message IS NULL THEN
						lv_tax_code_check:=NULL;

						EXECUTE IMMEDIATE 'SELECT COUNT(1)
						FROM   t_tax_validation tax
						WHERE  tax.destination_country=:1
							   AND tax.tax_code=:2
							   AND EXISTS
							   (
								SELECT 1
								FROM
								 (
									SELECT cost_type_id
									FROM  t_inb_inv_cont_line_item
									WHERE inv_id=:3
									UNION
									SELECT cost_type_id
									FROM  t_inb_inv_bl_line_item
									WHERE inv_id=:4
									UNION
									SELECT cost_type_id
									FROM  t_inb_inv_so_line_item
									WHERE inv_id=:5
								) inv_cost
								WHERE tax.cost_type_id=inv_cost.cost_type_id
							   ) AND tax_percentage=:6
							   AND ROWNUM=1	' INTO 	lv_tax_code_check USING ValidateCostType_Rec(idx).dest_cntry_id,ValidateCostType_Rec(idx).material_tax_code,
							   ValidateCostType_Rec (idx).inv_id,ValidateCostType_Rec (idx).inv_id,ValidateCostType_Rec (idx).inv_id,ValidateCostType_Rec (idx).material_tax_percentage;

						--If relavent material percentage record does not exist then find the any record.
						IF lv_tax_code_check =0 THEN

							lv_tax_error_message:=	fn_mat_ctry_tax_validation
							(
								pi_tax_level				=> ValidateCostType_Rec(idx).tax_level,
								pi_destination_ctry			=> ValidateCostType_Rec(idx).dest_cntry_id,
								pi_cost_type_id				=> NULL,
								pi_tax_code					=> ValidateCostType_Rec(idx).material_tax_code,
								po_tax_percentage			=> lv_tax_percentage
							);

							lv_tax_error_message:=lv_tax_error_message||' VAT percentage mismatch: Received VAT Percentage <'||ValidateCostType_Rec (idx).material_tax_percentage||'%> does not match Expected VAT Code<'||lv_tax_percentage||'%> for VAT Code <'||ValidateCostType_Rec(idx).material_tax_code||'>|';
						ELSE
							lv_tax_percentage:=ValidateCostType_Rec (idx).material_tax_percentage;

						END IF;

					END IF;

				END IF;
                --RFC 195 - Skip tax calculation for non configured countries
			/*ELSE
				--Finding Tax percentage from destination country and tax code
				lv_tax_error_message:=	fn_mat_ctry_tax_validation
				(
					pi_tax_level				=> ValidateCostType_Rec(idx).tax_level,
					pi_destination_ctry			=> ValidateCostType_Rec(idx).final_destination_country,
					pi_cost_type_id				=> NULL,
					pi_tax_code					=> ValidateCostType_Rec(idx).material_tax_code,
					po_tax_percentage			=> lv_tax_percentage
				);*/
			END IF;

			UPDATE t_inb_invoice
			SET	    validation_notes = RTRIM(LTRIM(CASE WHEN lv_tax_error_message IS NOT NULL THEN validation_notes||'|'||lv_tax_error_message ELSE validation_notes END,'|'),'|'),
					error_status  = CASE WHEN lv_tax_error_message IS NOT NULL THEN pkg_common_util.v_y_status ELSE error_status END,
					calculated_tax_per = lv_tax_percentage
			WHERE  	inv_id = ValidateCostType_Rec(idx).inv_id
					AND status = pkg_common_util.v_inb_inv_cost_calc_start;
		END IF;
		v_no_of_rec_proces := v_no_of_rec_proces + 1;
	END LOOP;
	COMMIT;
	----------------------------------------------------------------------------------------------------------------------------------------
	-- Updating the event as completed
	pkg_common_util.pr_event_log
	(
		p_event_id           => v_event_id,
		p_process_id         => v_process_id,
		p_proc_name          => v_procedure_name,
		p_no_of_rec_proce    => v_no_of_rec_proces,
		p_status             => pkg_common_util.v_status_end,
		p_process_name       => v_interface_name,
		p_last_modified_by   => v_last_modified_by
	);
EXCEPTION
    WHEN OTHERS THEN
         -- Updating the event as error
		pkg_common_util.pr_event_log
		(
			p_event_id           => v_event_id,
			p_process_id         => v_process_id,
			p_proc_name          => v_procedure_name,
			p_no_of_rec_proce    => v_no_of_rec_proces,
			p_error_message      => SUBSTR(SQLERRM|| ' , '|| DBMS_UTILITY.FORMAT_ERROR_BACKTRACE (),0,300),
			p_status             => pkg_common_util.v_status_error,
			p_process_name       => v_interface_name,
			p_last_modified_by   => v_last_modified_by
		);
END pr_cost_type_validation;


/*----------------------------------------------------------------------------------
	   NAME        : PR_PREPARE_STATEMENT
	   PURPOSE     : This procedure is used to prepare statements for deriving rate
					 based on ShipType , CostType combination
	   REVISIONS   :
	   VER            DATE                   AUTHOR             DESCRIPTION
	   ---------  ----------            ---------------        -----------------------
	   1.0        25/11/2015            Venkata Sudheer        CREATED THIS PROCEDURE
  ------------------------------------------------------------------------------------*/
PROCEDURE pr_prepare_statement
(
	p_shiptype_id              NUMBER ,
	p_cost_type_id             NUMBER ,
	p_carrier_id               NUMBER ,
	p_shipment_date            DATE ,
	p_origin_port_id           NUMBER DEFAULT NULL,
	p_dest_port_id             NUMBER DEFAULT NULL,
	p_final_dest_ctry_id       NUMBER DEFAULT NULL,
	p_origin_ctry_id           NUMBER DEFAULT NULL,
	p_dest_region_id           NUMBER DEFAULT NULL,
	p_factory_id               NUMBER DEFAULT NULL,
	p_mcc_hub_code             VARCHAR2 DEFAULT NULL,
	p_mcc_hub_id               NUMBER DEFAULT NULL,
	p_oncarriage_trans_mode    VARCHAR2 DEFAULT NULL,
	p_inv_id				   NUMBER DEFAULT NULL,
	p_ship_mode_id			   NUMBER DEFAULT NULL,
	p_service_level_id		   NUMBER DEFAULT NULL,
    p_dest_railramp_port_id    NUMBER DEFAULT NULL,
	p_container_type		   VARCHAR2 DEFAULT NULL
)
IS
	lv_mcc_hub_code			 VARCHAR2(20);
	lr_rec					 t_inb_invoice%ROWTYPE;
	lv_final_dest_id		 NUMBER;
	lv_final_dest_code		 VARCHAR2(50);
	lv_destination_ctry		NUMBER;
	lv_destination_code		VARCHAR2(50);
	v_cr_dd_applicable		 VARCHAR2(1):='N';
	v_port_or_country_id	  NUMBER;

    v_DD_country_flag        NUMBER;
BEGIN

	v_Statement_def :='SELECT 	rates_id
					   FROM 	t_inb_rates
					   WHERE 	active_status = '''|| pkg_common_util.v_y_status|| '''
								AND shiptype_id = '|| p_shiptype_id|| '
								AND carrier_id = '|| p_carrier_id|| '
								AND to_date('''|| p_shipment_date|| ''') BETWEEN start_date AND end_date';

	--From UI rates are updated for cost type 23 demurrage_detention but we are getting cost types from carriers in different way
	--cost types 18,19,21,22,23 for this purpose we need to check the details table to fetching the rates based on cost type 23
	IF 	p_cost_type_id NOT IN (18,19,21,22,23) THEN
		v_Statement_def:=v_Statement_def|| '  AND cost_type_id = '|| p_cost_type_id;
	END IF;

	BEGIN
		v_shiptype    := ship_type_rec (p_shiptype_id);
	EXCEPTION WHEN OTHERS THEN NULL;
	END;

	BEGIN
		v_factory     := factory_rec(p_factory_id);
	EXCEPTION WHEN OTHERS THEN NULL;
	END;

	BEGIN
		v_carrier     := carrier_rec(p_carrier_id);
	EXCEPTION WHEN OTHERS THEN NULL;
	END;

	BEGIN
		v_costType    := cost_type_rec(p_cost_type_id);
	EXCEPTION WHEN OTHERS THEN NULL;
	END;

	BEGIN
		v_dest_ctry   := country_rec(p_final_dest_ctry_id);
	EXCEPTION WHEN OTHERS THEN NULL;
	END;

	BEGIN
		v_dest_region := region_rec(p_dest_region_id);
	EXCEPTION WHEN OTHERS THEN NULL;
	END;

	BEGIN
		v_orig_ctry   := country_rec(p_origin_ctry_id);
	EXCEPTION WHEN OTHERS THEN NULL;
	END;

	BEGIN
		v_orig_port   := location_id_rec ( p_origin_port_id);
	EXCEPTION WHEN OTHERS THEN NULL;
	END;

	BEGIN
		v_dest_port   := location_id_rec ( p_dest_port_id);
	EXCEPTION WHEN OTHERS THEN NULL;
	END;

	BEGIN
		lv_mcc_hub_code   := location_id_rec ( p_mcc_hub_id);
	EXCEPTION WHEN OTHERS THEN NULL;
	END;

	BEGIN
    v_service_level_code := service_level_rec (p_service_level_id);
	EXCEPTION WHEN OTHERS THEN NULL;
	END;

	lv_final_dest_id:=NULL;
	lv_final_dest_code:=NULL;

	BEGIN
		SELECT * INTO lr_rec
		FROM 	t_inb_invoice s
		WHERE 	s.inv_id = p_inv_id;

		lv_final_dest_id		 := NVL(lr_rec.trans_final_dest_city_id,lr_rec.final_dest_city_id);
		lv_final_dest_code		 := location_id_rec ( lv_final_dest_id);

        lv_destination_ctry		 := lr_rec.dest_ctry_id;
        lv_destination_code		 	 := country_rec(lv_destination_ctry);

            --CR 129
	        IF p_shiptype_id = 6 AND p_cost_type_id IN (18,19,21,22,23) AND (INSTR (v_dd_dependent_countries, lv_destination_code) > 0)
		    THEN
			   v_port_or_country_id		 	:= p_dest_port_id;
			   v_cr_dd_applicable		 	:='Y';
            ELSE
			   lv_destination_code		 	 := country_rec(lv_destination_ctry);
			   v_port_or_country_id		 	 := lr_rec.dest_ctry_id;
            END IF;

	EXCEPTION
		WHEN OTHERS THEN
		NULL;
	END;

	V_ErrorStmt :=' ShipType <'|| v_shiptype|| '>, CostType <'|| v_costType|| '>, '	|| 'Carrier <'|| v_carrier|| '>,';

	/*RFC-202 ends*/
	IF p_shipment_date < pkg_common_util.v_start_date_new_ocean_tender THEN
		IF p_shiptype_id = 6 AND p_cost_type_id = 1 THEN
		/* FCL -  Inland Trucking*/
		RateCondition_stmt ('6#1') := v_Statement_def|| ' AND port_loading_id = '||p_origin_port_id|| ' AND nvl(factory_id,0) = '||NVL(p_factory_id,0);
        RateError_Stmt 	   ('6#1') := V_ErrorStmt|| ' POL <'|| v_orig_port|| '>, Factory <'|| v_factory|| '>, ';

		/* FCL -  OTHC*/
		ELSIF p_shiptype_id = 6 AND p_cost_type_id = 2 THEN
			RateCondition_stmt ('6#2') := v_Statement_def || ' AND port_loading_id = ' || p_origin_port_id ;
			RateError_Stmt ('6#2') := V_ErrorStmt || ' POL <' || v_orig_port || '>, ';

		/* FCL - Doc Fee*/
		ELSIF  p_shiptype_id = 6 AND p_cost_type_id = 3 THEN
			RateCondition_stmt ('6#3') := v_Statement_def || ' AND port_loading_id = ' || p_origin_port_id ;
			RateError_Stmt ('6#3') := V_ErrorStmt || ' POL <' || v_orig_port || '>, ';

		/* FCL - Doc Amendement Fee*/
		ELSIF  p_shiptype_id = 6 AND p_cost_type_id = 4 THEN
			RateCondition_stmt ('6#4') := v_Statement_def || ' AND port_loading_id = ' || p_origin_port_id ;
			RateError_Stmt ('6#4') := V_ErrorStmt || ' POL <' || v_orig_port || '>, ';

		/* FCL - Export Documentation*/
		ELSIF  p_shiptype_id = 6 AND p_cost_type_id = 5 THEN
			RateCondition_stmt ('6#5') := v_Statement_def || ' AND port_loading_id = ' || p_origin_port_id ;
			RateError_Stmt ('6#5') := V_ErrorStmt || ' POL <' || v_orig_port || '>, ';

		/* FCL - Custom Clearance*/
		ELSIF  p_shiptype_id = 6 AND p_cost_type_id = 6 THEN
			RateCondition_stmt ('6#6') := v_Statement_def || ' AND port_loading_id = ' || p_origin_port_id ;
			RateError_Stmt ('6#6') := V_ErrorStmt || ' POL <' || v_orig_port || '>, ';

		/* FCL - Lift on Lift off*/
		ELSIF  p_shiptype_id = 6 AND p_cost_type_id = 7 THEN
			RateCondition_stmt ('6#7') := v_Statement_def || ' AND port_loading_id = ' || p_origin_port_id ;
			RateError_Stmt ('6#7') := V_ErrorStmt || ' POL <' || v_orig_port || '>, ';

		/* FCL - Port security*/
		ELSIF  p_shiptype_id = 6 AND p_cost_type_id = 8 THEN
			RateCondition_stmt ('6#8') := v_Statement_def || ' AND port_loading_id = ' || p_origin_port_id ;
			RateError_Stmt ('6#8') := V_ErrorStmt || ' POL <' || v_orig_port || '>, ';

		/* FCL - CY Monitoring*/
		ELSIF  p_shiptype_id = 6 AND p_cost_type_id = 9 THEN
			RateCondition_stmt ('6#9') := v_Statement_def || ' AND port_loading_id = ' || p_origin_port_id ;
			RateError_Stmt ('6#9') := V_ErrorStmt || ' POL <' || v_orig_port || '>, ';

		/*FCL -  ocean freight*/
		ELSIF  p_shiptype_id = 6 AND p_cost_type_id = 13 THEN
			RateCondition_stmt ('6#13') := v_Statement_def || ' AND port_loading_id = ' || p_origin_port_id || ' AND discharge_port_id = ' || p_dest_port_id;
			RateError_Stmt ('6#13') := V_ErrorStmt || ' POL <' || v_orig_port || '>, POD <' || v_dest_port || '>, ';

		/* FCL -  OceanFreight With oncarriage*/
		ELSIF  p_shiptype_id = 6 AND p_cost_type_id = 14 THEN
			RateCondition_stmt ('6#14') := v_Statement_def || ' AND port_loading_id = ' || p_origin_port_id || ' AND discharge_port_id = ' || p_dest_port_id || ' AND final_dest_id = '|| lv_final_dest_id;
			RateError_Stmt ('6#14') := V_ErrorStmt || ' POL <' || v_orig_port || '>, POD <' || v_dest_port || '>, DestCtry <' || v_dest_ctry || '>, FinalDestCity <' || lv_final_dest_code || '>, ';

		/* FCL - DTHC */
		ELSIF  p_shiptype_id = 6 AND p_cost_type_id = 15 THEN
			RateCondition_stmt ('6#15') := v_Statement_def || ' AND discharge_port_id = ' || p_dest_port_id;
			RateError_Stmt ('6#15') := V_ErrorStmt || ' POD <' || v_dest_port || '>, ';

		/* FCL - Delivery Order Fee*/
		ELSIF  p_shiptype_id = 6 AND p_cost_type_id = 16 THEN
			RateCondition_stmt ('6#16') := v_Statement_def || ' AND discharge_port_id = ' || p_dest_port_id ;
			RateError_Stmt ('6#16') := V_ErrorStmt || ' POD <' || v_dest_port || '>, ';

		/* FCL - Doc Amendement Fee*/
		ELSIF  p_shiptype_id = 6 AND p_cost_type_id = 17 THEN
			RateCondition_stmt ('6#17') := v_Statement_def || ' AND discharge_port_id = ' || p_dest_port_id;
			RateError_Stmt ('6#17') := V_ErrorStmt || ' POD <' || v_dest_port || '>, ';

		/* FCL - Destination Port Storage*/
		--CR 129
		ELSIF  p_shiptype_id = 6 AND p_cost_type_id = 18 THEN
		   RateCondition_stmt ('6#18') :=v_Statement_def
				 || ' AND  CASE WHEN '''||v_cr_dd_applicable||'''=''Y'' THEN nvl(discharge_port_id,0) ELSE nvl(discharge_country_id,0) END = ' || NVL (v_port_or_country_id, 0)
					 || ' AND cost_type_id = 23
					  AND EXISTS (SELECT 1 FROM t_inb_rates_details S WHERE s.rates_id = rates_id
					  AND s.unit_type=''Local Port Storage'' AND s.active_status ='''|| pkg_common_util.v_y_status||''')';
			RateError_Stmt ('6#18') := V_ErrorStmt || CASE WHEN v_cr_dd_applicable='Y' THEN ' POD <' || v_dest_port || '>, ' ELSE ' DestCtry <' || lv_destination_code || '>, ' END;

		 --CR 129
		ELSIF  p_shiptype_id = 6 AND p_cost_type_id = 19 THEN
			RateCondition_stmt ('6#19') :=v_Statement_def
					 || ' AND  CASE WHEN '''||v_cr_dd_applicable||'''=''Y'' THEN nvl(discharge_port_id,0) ELSE nvl(discharge_country_id,0) END = ' || NVL (v_port_or_country_id, 0)
					 || ' AND cost_type_id = 23
					  AND EXISTS (SELECT 1 FROM t_inb_rates_details S WHERE s.rates_id = rates_id
					  AND s.unit_type=''Demurrage'' AND s.active_status ='''|| pkg_common_util.v_y_status||''')';
			RateError_Stmt ('6#19') :=V_ErrorStmt || CASE WHEN v_cr_dd_applicable='Y' THEN ' POD <' || v_dest_port || '>, ' ELSE ' DestCtry <' || lv_destination_code || '>, ' END;

		/* FCL - OnCarriage */
		ELSIF  p_shiptype_id = 6 AND p_cost_type_id = 20  THEN
			RateCondition_stmt ('6#20') := v_Statement_def || ' AND final_dest_id = '|| lv_final_dest_id || ' AND discharge_port_id = ' || p_dest_port_id || ' AND oncarriage_trans_mode = ''' || p_oncarriage_trans_mode || '''';
			RateError_Stmt ('6#20') := V_ErrorStmt || ' DestCtry <' || v_dest_ctry || '>, POD <' || v_dest_port || '>, oncarriage_trans_mode <' || p_oncarriage_trans_mode || '>, FinalDestCity <' || lv_final_dest_code || '>, ';


		--CR 129
		ELSIF  p_shiptype_id = 6 AND p_cost_type_id = 21 THEN
			RateCondition_stmt ('6#21') :=v_Statement_def
					 || ' AND  CASE WHEN '''||v_cr_dd_applicable||'''=''Y'' THEN nvl(discharge_port_id,0) ELSE nvl(discharge_country_id,0) END = ' || NVL (v_port_or_country_id, 0)
					 || ' AND cost_type_id = 23
					  AND EXISTS (SELECT 1 FROM t_inb_rates_details S WHERE s.rates_id = rates_id
					  AND s.unit_type=''Detention'' AND s.active_status ='''|| pkg_common_util.v_y_status||''')';

			RateError_Stmt ('6#21') := V_ErrorStmt || CASE WHEN v_cr_dd_applicable='Y' THEN ' POD <' || v_dest_port || '>, ' ELSE ' DestCtry <' || lv_destination_code || '>, ' END;

		--CR 129
		ELSIF  p_shiptype_id = 6 AND p_cost_type_id = 22 THEN
			RateCondition_stmt ('6#22') :=v_Statement_def
					 || ' AND  CASE WHEN '''||v_cr_dd_applicable||'''=''Y'' THEN nvl(discharge_port_id,0) ELSE nvl(discharge_country_id,0) END = ' || NVL (v_port_or_country_id, 0)
					 || ' AND cost_type_id = 23
					  AND EXISTS (SELECT 1 FROM t_inb_rates_details S WHERE s.rates_id = rates_id
					  AND s.unit_type=''Demurrage'' AND s.active_status ='''|| pkg_common_util.v_y_status||''')';

			RateError_Stmt ('6#22') := V_ErrorStmt || CASE WHEN v_cr_dd_applicable='Y' THEN ' POD <' || v_dest_port || '>, ' ELSE ' DestCtry <' || lv_destination_code || '>, ' END;


		--CR 129
		ELSIF  p_shiptype_id = 6 AND p_cost_type_id = 23 THEN
			RateCondition_stmt ('6#23') :=v_Statement_def
					 || ' AND  CASE WHEN '''||v_cr_dd_applicable||'''=''Y'' THEN nvl(discharge_port_id,0) ELSE nvl(discharge_country_id,0) END = ' || NVL (v_port_or_country_id, 0)
					 || ' AND cost_type_id = 23
					  AND EXISTS (SELECT 1 FROM t_inb_rates_details S WHERE s.rates_id = rates_id
					  AND s.unit_type=''Demurrage'' AND s.active_status ='''|| pkg_common_util.v_y_status||''')';

			/* FCL -  Demurrage / Detention / PortStorage Combined*/
			RateError_Stmt ('6#23') := V_ErrorStmt || CASE WHEN v_cr_dd_applicable='Y' THEN ' POD <' || v_dest_port || '>, ' ELSE ' DestCtry <' || lv_destination_code || '>, ' END;

		/*FCL B/L fee - CR 108*/
		ELSIF 	p_shiptype_id = 6 AND p_cost_type_id = 31 THEN
			RateCondition_stmt ('6#31') :=v_Statement_def 		 || ' AND port_loading_id = '|| p_origin_port_id;
			RateError_Stmt ('6#31') :=V_ErrorStmt || ' POL <'|| v_orig_port|| '>, ';

		/*FCL Exceptional charges - Waiting Time - CR 108*/
		ELSIF 	p_shiptype_id = 6 AND p_cost_type_id = 37 THEN
			RateCondition_stmt ('6#37') :=v_Statement_def 		 || ' AND discharge_port_id = '|| p_dest_port_id;
			RateError_Stmt ('6#37') :=V_ErrorStmt || ' POD <'|| v_dest_port|| '>, ';

		/*FCL Exceptional charges - Physical Inspection - CR 108*/
		ELSIF 	p_shiptype_id = 6 AND p_cost_type_id = 40 THEN
			RateCondition_stmt ('6#40') :=v_Statement_def 		 || ' AND discharge_port_id = '|| p_dest_port_id;
			RateError_Stmt ('6#40') :=V_ErrorStmt || ' POD <'|| v_dest_port|| '>, ';

		/*FCL Exceptional charges - Multistop Add-on*/
		ELSIF 	p_shiptype_id = 6 AND p_cost_type_id = 41 THEN
			RateCondition_stmt ('6#41') :=v_Statement_def 		 || ' AND discharge_port_id = '|| p_dest_port_id;
			RateError_Stmt ('6#41') :=V_ErrorStmt || ' POD <'|| v_dest_port|| '>, ';

		/*FCL --Drop Off Fee*/
		ELSIF     p_shiptype_id = 6 AND p_cost_type_id = 48 THEN
			RateCondition_stmt ('6#48') :=v_Statement_def          || ' AND discharge_port_id = '|| p_dest_port_id || ' AND final_dest_id     = '|| lv_final_dest_id ;
			RateError_Stmt ('6#48') :=V_ErrorStmt || ' POD <'|| v_dest_port|| '>, DestCtry <' || v_dest_ctry || '>, FinalDestCity <' || lv_final_dest_code || '>, ';

		/*FCL Exceptional charges - NMC Charge*/
		ELSIF     p_shiptype_id = 6 AND p_cost_type_id = 49 THEN
			RateCondition_stmt ('6#49') :=v_Statement_def          || ' AND port_loading_id = '|| p_origin_port_id || ' AND discharge_port_id = '|| p_dest_port_id ;
			RateError_Stmt ('6#49') :=V_ErrorStmt || ' POL <'|| v_orig_port|| '>, POD <'|| v_dest_port|| '>,';

		 /*FCL -- AMS */
		ELSIF     p_shiptype_id = 6 AND p_cost_type_id = 53 THEN
			RateCondition_stmt ('6#53') :=v_Statement_def          || ' AND discharge_port_id = '|| p_dest_port_id ;
			RateError_Stmt ('6#53') :=V_ErrorStmt || ' POD <'|| v_dest_port|| '>, ';

		/*FCL --AdminFee*/
		ELSIF     p_shiptype_id = 6 AND p_cost_type_id = 61 THEN
			RateCondition_stmt ('6#61') :=v_Statement_def          || ' AND discharge_port_id = '|| p_dest_port_id || ' AND final_dest_id     = '|| lv_final_dest_id;
			RateError_Stmt ('6#61') :=V_ErrorStmt || ' POD <'|| v_dest_port|| '>, FinalDestCity <'|| lv_final_dest_code|| '>, ';

		/*FCL -- ImportDocFee */
		ELSIF     p_shiptype_id = 6 AND p_cost_type_id = 107 THEN
			RateCondition_stmt ('6#107') :=v_Statement_def          || ' AND discharge_port_id = '|| p_dest_port_id || ' AND final_dest_id     = '|| lv_final_dest_id;
			RateError_Stmt ('6#107') :=V_ErrorStmt || ' POD <'|| v_dest_port|| '>, DestCtry <' || v_dest_ctry || '>, FinalDestCity <'|| lv_final_dest_code|| '>, ';

		/*T1 Transit Document Fee*/
		ELSIF     p_shiptype_id = 6 AND p_cost_type_id = 122 THEN
			RateCondition_stmt ('6#122') :=v_Statement_def          || ' AND discharge_port_id = '|| p_dest_port_id;
			RateError_Stmt ('6#122') :=V_ErrorStmt || ' POD <'|| v_dest_port|| '>, ';

		/* FCR Document Fees */
		ELSIF     p_shiptype_id = 6 AND p_cost_type_id = 133 THEN
			RateCondition_stmt ('6#133') :=v_Statement_def          || ' AND discharge_port_id = '|| p_dest_port_id;
			RateError_Stmt ('6#133') :=V_ErrorStmt || ' POD <'|| v_dest_port|| '>, ';

		/*FCL Handover Fee*/
		ELSIF 	p_shiptype_id = 6 AND p_cost_type_id = 134 THEN
			RateCondition_stmt ('6#134') :=v_Statement_def 		 || ' AND discharge_port_id = '|| p_dest_port_id;
			RateError_Stmt ('6#134') :=V_ErrorStmt || ' POD <'|| v_dest_port|| '>, ';

		/* VGM_Filing_Fee */
		ELSIF     p_shiptype_id = 6 AND p_cost_type_id = 139 THEN
			RateCondition_stmt ('6#139') :=v_Statement_def          || ' AND port_loading_id = '|| p_origin_port_id;
			RateError_Stmt ('6#139') :=V_ErrorStmt || ' POL <'|| v_orig_port|| '>, ';

		/*VGM_Weighing_Fee */
	   /* ELSIF     p_shiptype_id = 6 AND p_cost_type_id = 140 THEN
			RateCondition_stmt ('6#140') :=v_Statement_def          || ' AND port_loading_id = '|| p_origin_port_id;
			RateError_Stmt ('6#140') :=V_ErrorStmt || ' POL <'|| v_orig_port|| '>, ';*/

		/*FCL Exceptional charges - Diversion Fee - CR 108*/
		ELSIF 	p_shiptype_id = 6 AND p_cost_type_id = 156 THEN
			RateCondition_stmt ('6#156') :=v_Statement_def 		 || ' AND discharge_port_id = '|| p_dest_port_id;
			RateError_Stmt ('6#156') :=V_ErrorStmt || ' POD <'|| v_dest_port|| '>, ';

		/*FCL Document fee - CR 108*/
		ELSIF 	p_shiptype_id = 6 AND p_cost_type_id = 242 THEN
			RateCondition_stmt ('6#242') :=v_Statement_def 		 || ' AND port_loading_id = '|| p_origin_port_id;
			RateError_Stmt ('6#242') :=V_ErrorStmt || ' POL <'|| v_orig_port|| '>, ';

		/*FCL VAT at Origin - RFC 143*/
		ELSIF 	p_shiptype_id = 6 AND p_cost_type_id = 245 THEN
			RateCondition_stmt ('6#245') :=v_Statement_def 		 || ' AND port_loading_id = '|| p_origin_port_id;
			RateError_Stmt ('6#245') :=V_ErrorStmt || ' POL <'|| v_orig_port|| '>, ';

		/*FCL B/L Amendment Fee - CR 108*/
		ELSIF 	p_shiptype_id = 6 AND p_cost_type_id = 249 THEN
			RateCondition_stmt ('6#249') :=v_Statement_def 		 || ' AND port_loading_id = '|| p_origin_port_id;
			RateError_Stmt ('6#249') :=V_ErrorStmt || ' POL <'|| v_orig_port|| '>, ';



		/*------------------- LCL rate statements ----------------*/

		/*LCL -  Inland Trucking */
		ELSIF p_shiptype_id = 7 AND p_cost_type_id = 1  THEN
			RateCondition_stmt ('7#1') := v_Statement_def || ' AND port_loading_id = ' || p_origin_port_id || ' AND nvl(factory_id,0) = ' || NVL (p_factory_id, 0);
		/*LCL -  Inland Trucking */
			RateError_Stmt ('7#1') := V_ErrorStmt || ' POL <' || v_orig_port || '>, Factory <' || v_factory || '>, ';

		/*LCL -  OTHC */
		ELSIF p_shiptype_id = 7 AND p_cost_type_id = 2 THEN
			RateCondition_stmt ('7#2') := v_Statement_def || ' AND port_loading_id = ' || p_origin_port_id ;
			RateError_Stmt ('7#2') := V_ErrorStmt || ' POL <' || v_orig_port || '>, ';

		/*LCL - Doc Fee */
		ELSIF p_shiptype_id = 7 AND p_cost_type_id = 3  THEN
			RateCondition_stmt ('7#3') := v_Statement_def || ' AND port_loading_id = ' || p_origin_port_id ;
			RateError_Stmt ('7#3') := V_ErrorStmt || ' POL <' || v_orig_port || '>, ';

		  /*LCL - Doc Amendement Fee */
		ELSIF p_shiptype_id = 7 AND p_cost_type_id = 4  THEN
			RateCondition_stmt ('7#4') := v_Statement_def || ' AND port_loading_id = ' || p_origin_port_id ;
			RateError_Stmt ('7#4') := V_ErrorStmt || ' POL <' || v_orig_port || '>, ';

		/*LCL -  Export Documentation */
		ELSIF p_shiptype_id = 7 AND p_cost_type_id = 5 THEN
			RateCondition_stmt ('7#5') := v_Statement_def || ' AND port_loading_id = ' || p_origin_port_id ;
			RateError_Stmt ('7#5') := V_ErrorStmt || ' POL <' || v_orig_port || '>, ';

		/*LCL - Custom Clearance */
		ELSIF p_shiptype_id = 7 AND p_cost_type_id = 6  THEN
			RateCondition_stmt ('7#6') := v_Statement_def || ' AND port_loading_id = ' || p_origin_port_id ;
			RateError_Stmt ('7#6') := V_ErrorStmt || ' POL <' || v_orig_port || '>, ';

		/*LCL - Lift on Lift off */
		ELSIF p_shiptype_id = 7 AND p_cost_type_id = 7 THEN
			RateCondition_stmt ('7#7') := v_Statement_def || ' AND port_loading_id = ' || p_origin_port_id ;
			RateError_Stmt ('7#7') := V_ErrorStmt || ' POL <' || v_orig_port || '>, ';

		  /*LCL -  Export Documentation - Port security */
		ELSIF p_shiptype_id = 7 AND p_cost_type_id = 8  THEN
			RateCondition_stmt ('7#8') := v_Statement_def || ' AND port_loading_id = ' || p_origin_port_id ;
			RateError_Stmt ('7#8') := V_ErrorStmt || ' POL <' || v_orig_port || '>,';

		/*LCL -  CFS Monitoring Fee */
		ELSIF p_shiptype_id = 7 AND p_cost_type_id = 10 THEN
			RateCondition_stmt ('7#10') := v_Statement_def || ' AND port_loading_id = ' || p_origin_port_id || ' AND nvl(factory_id,0) = ' || NVL (p_factory_id, 0);
			RateError_Stmt ('7#10') := V_ErrorStmt || ' POL <' || v_orig_port || '>, Factory <' || v_factory || '>, ';

		/*LCL -  CFS Sorting Fee */
		ELSIF p_shiptype_id = 7 AND p_cost_type_id = 11 THEN
			RateCondition_stmt ('7#11') := v_Statement_def || ' AND port_loading_id = ' || p_origin_port_id ;
			RateError_Stmt ('7#11') := V_ErrorStmt || ' POL <' || v_orig_port || '>, ';

		/*LCL -  Origin Storage */
		ELSIF p_shiptype_id = 7 AND p_cost_type_id = 12 THEN
			RateCondition_stmt ('7#12') := v_Statement_def || ' AND port_loading_id = ' || p_origin_port_id;
			RateError_Stmt ('7#12') := V_ErrorStmt || ' POL <' || v_orig_port || '>, ';

		/*LCL - Ocean Freight */
		ELSIF p_shiptype_id = 7 AND p_cost_type_id = 13 THEN
			RateCondition_stmt ('7#13') := v_Statement_def || ' AND port_loading_id = ' || p_origin_port_id || ' AND discharge_port_id = ' || p_dest_port_id;
			RateError_Stmt ('7#13') := V_ErrorStmt || ' POL <' || v_orig_port || '>, POD <' || v_dest_port || '>, ';

		/* FCL -  OceanFreight With oncarriage*/
		ELSIF p_shiptype_id = 7 AND p_cost_type_id = 14 THEN
			RateCondition_stmt ('7#14') := v_Statement_def || ' AND port_loading_id = ' || p_origin_port_id || ' AND discharge_port_id = ' || p_dest_port_id || ' AND final_dest_id = '|| lv_final_dest_id;
			RateError_Stmt ('7#14') := V_ErrorStmt || ' POL <' || v_orig_port || '>, POD <' || v_dest_port || '>, DestCtry <' || v_dest_ctry || '>, FinalDestCity <' || lv_final_dest_code || '>, ';

		/*LCL - DTHC */
		--Origin port added as part of RFC 176
		ELSIF p_shiptype_id = 7 AND p_cost_type_id = 15 THEN
			RateCondition_stmt ('7#15') := v_Statement_def || ' AND  discharge_port_id = ' || p_dest_port_id || ' AND port_loading_id = ' || p_origin_port_id;
			RateError_Stmt ('7#15') := V_ErrorStmt || ' POL <' || v_orig_port || '>, POD <' || v_dest_port || '>, ';

		/*LCL Port Storage  - CR 89*/
		ELSIF 	p_shiptype_id = 7 AND p_cost_type_id = 18 THEN
			RateCondition_stmt ('7#18') :=v_Statement_def ||' AND cost_type_id =  '||p_cost_type_id       || ' AND nvl(discharge_country_id,0) = '|| NVL (v_port_or_country_id, 0);
			RateError_Stmt ('7#18') :=V_ErrorStmt || ' DestCtry <' || lv_destination_code || '>, ';

		/*LCL -  On carriage */
		ELSIF p_shiptype_id = 7 AND p_cost_type_id = 20 THEN
			RateCondition_stmt ('7#20') := v_Statement_def || ' AND  discharge_port_id =' || p_dest_port_id || ' AND final_dest_id = '|| lv_final_dest_id;
			RateError_Stmt ('7#20') := V_ErrorStmt || ' POD <' || v_dest_port || '>, DestCtry <' || v_dest_ctry || '>, FinalDestCity <' || lv_final_dest_code || '>, ';

		/*LCL -  OTHER charges */
		ELSIF p_shiptype_id = 7 AND p_cost_type_id = 25  THEN
			RateCondition_stmt ('7#25') := v_Statement_def || ' AND  discharge_port_id =' || p_dest_port_id || ' AND nvl(factory_id,0) = ' || NVL (p_factory_id, 0);
			RateError_Stmt ('7#25') := V_ErrorStmt || ' POD <' || v_dest_port || '>, Factory <' || v_factory || '>, ';

		/*LCL -- LCL_ServiceCharge */
		ELSIF 	p_shiptype_id = 7 AND p_cost_type_id = 24 THEN
			RateCondition_stmt ('7#24') :=v_Statement_def
			|| ' AND discharge_port_id = '|| p_dest_port_id
			|| ' AND port_loading_id =   '|| p_origin_port_id
			|| ' AND final_dest_id     = '|| lv_final_dest_id
			|| ' AND origin_country_id = '|| p_origin_ctry_id;
			RateError_Stmt ('7#24') :=V_ErrorStmt || ' POD <'|| v_dest_port|| '>, FinalDestCity <'|| lv_final_dest_code|| '>, POL <' || v_orig_port || '>, POLCOUNTRY <'||v_orig_ctry||'>, ';

		/*LCL B/L fee - CR 108*/
		ELSIF 	p_shiptype_id = 7 AND p_cost_type_id = 31 THEN
			RateCondition_stmt ('7#31') :=v_Statement_def 		 || ' AND port_loading_id = '|| p_origin_port_id;
			RateError_Stmt ('7#31') :=V_ErrorStmt || ' POL <'|| v_orig_port|| '>, ';

		/*LCL -- AMS */
		--Origin port added as part of RFC 176
		ELSIF 	p_shiptype_id = 7 AND p_cost_type_id = 53 THEN
			RateCondition_stmt ('7#53') :=v_Statement_def 		 || ' AND discharge_port_id = '|| p_dest_port_id || ' AND port_loading_id = ' || p_origin_port_id ;
			RateError_Stmt ('7#53') :=V_ErrorStmt ||  ' POL <' || v_orig_port || '>, POD <' || v_dest_port || '>, ';

		/*HandlingCharges*/
		--Origin port added as part of RFC 176
		ELSIF 	p_shiptype_id = 7 AND p_cost_type_id = 54 THEN
			RateCondition_stmt ('7#54') :=v_Statement_def 		 || ' AND discharge_port_id = '|| p_dest_port_id || ' AND port_loading_id = ' || p_origin_port_id;
			RateError_Stmt ('7#54') :=V_ErrorStmt || ' POL <' || v_orig_port || '>, POD <' || v_dest_port || '>, ';

		/*LCL -- CFS Charges */
		ELSIF p_shiptype_id = 7 AND p_cost_type_id =103	THEN
			RateCondition_stmt ('7#103') :=v_Statement_def 		          || ' AND port_loading_id =   '|| p_origin_port_id ;
			RateError_Stmt ('7#103') :=V_ErrorStmt || ' POL <' || v_orig_port || '>, ';

		/*LCL -- AFR_SecurityFee */
		ELSIF 	p_shiptype_id = 7 AND p_cost_type_id = 104 THEN
			RateCondition_stmt ('7#104') :=v_Statement_def 		 || ' AND discharge_port_id = '|| p_dest_port_id ;
			RateError_Stmt ('7#104') :=V_ErrorStmt || ' POD <'|| v_dest_port|| '>, ';

		/*T1 Transit Document Fee*/
		ELSIF 	p_shiptype_id = 7 AND p_cost_type_id = 122 THEN
			RateCondition_stmt ('7#122') :=v_Statement_def 		 || ' AND discharge_port_id = '|| p_dest_port_id;
			RateError_Stmt ('7#122') :=V_ErrorStmt || ' POD <'|| v_dest_port|| '>, ';

		/* FCR Document Fees */
		ELSIF 	p_shiptype_id = 7 AND p_cost_type_id = 133 THEN
			RateCondition_stmt ('7#133') :=v_Statement_def 		 || ' AND discharge_port_id = '|| p_dest_port_id;
			RateError_Stmt ('7#133') :=V_ErrorStmt || ' POD <'|| v_dest_port|| '>, ';

		/*LCL Handover Fee*/
		--Origin port added as part of RFC 176
		ELSIF 	p_shiptype_id = 7 AND p_cost_type_id = 134 THEN
			RateCondition_stmt ('7#134') :=v_Statement_def 		 || ' AND discharge_port_id = '|| p_dest_port_id || ' AND port_loading_id = ' || p_origin_port_id;
			RateError_Stmt ('7#134') :=V_ErrorStmt ||  ' POL <' || v_orig_port || '>, POD <' || v_dest_port || '>, ';

		/* Origin_Cargo_Management */
		ELSIF     p_shiptype_id = 7 AND p_cost_type_id = 138 THEN
			RateCondition_stmt ('7#138') :=v_Statement_def          || ' AND port_loading_id = '|| p_origin_port_id;
			RateError_Stmt ('7#138') :=V_ErrorStmt || ' POL <'|| v_orig_port|| '>, ';

		/* VGM_Filing_Fee */
		ELSIF     p_shiptype_id = 7 AND p_cost_type_id = 139 THEN
			RateCondition_stmt ('7#139') :=v_Statement_def          || ' AND port_loading_id = '|| p_origin_port_id;
			RateError_Stmt ('7#139') :=V_ErrorStmt || ' POL <'|| v_orig_port|| '>, ';

		/*VGM_Weighing_Fee */
		ELSIF     p_shiptype_id = 7 AND p_cost_type_id = 140 THEN
			RateCondition_stmt ('7#140') :=v_Statement_def          || ' AND port_loading_id = '|| p_origin_port_id;
			RateError_Stmt ('7#140') :=V_ErrorStmt || ' POL <'|| v_orig_port|| '>, ';

		/*Palletization_Charges */
		ELSIF     p_shiptype_id = 7 AND p_cost_type_id = 141 THEN
			RateCondition_stmt ('7#141') :=v_Statement_def          || ' AND port_loading_id = '|| p_origin_port_id  || ' AND discharge_port_id = '|| p_dest_port_id;
			RateError_Stmt ('7#141') :=V_ErrorStmt || ' POL <'|| v_orig_port|| '>, POD <'|| v_dest_port|| '>,';

		/*Wrapping_Chargess */
		ELSIF     p_shiptype_id = 7 AND p_cost_type_id = 142 THEN
			RateCondition_stmt ('7#142') :=v_Statement_def          || ' AND port_loading_id = '|| p_origin_port_id || ' AND discharge_port_id = '|| p_dest_port_id ;
			RateError_Stmt ('7#142') :=V_ErrorStmt || ' POL <'|| v_orig_port|| '>, POD <'|| v_dest_port|| '>,';

		/*Fumigation_Charges */
		ELSIF     p_shiptype_id = 7 AND p_cost_type_id = 143 THEN
			RateCondition_stmt ('7#143') :=v_Statement_def          || ' AND port_loading_id = '|| p_origin_port_id || ' AND discharge_port_id = '|| p_dest_port_id ;
			RateError_Stmt ('7#143') :=V_ErrorStmt || ' POL <'|| v_orig_port|| '>, POD <'|| v_dest_port|| '>,';

		/*ACI Export*/
		ELSIF 	p_shiptype_id = 7 AND p_cost_type_id = 144 THEN
			RateCondition_stmt ('7#144') :=v_Statement_def 		 || ' AND discharge_port_id = '|| p_dest_port_id;
			RateError_Stmt ('7#144') :=V_ErrorStmt || ' POD <'|| v_dest_port|| '>, ';

	   /*Dock Fee */
		ELSIF     p_shiptype_id = 7 AND p_cost_type_id = 145 THEN
			RateCondition_stmt ('7#145') :=v_Statement_def          || ' AND port_loading_id = '|| p_origin_port_id || ' AND discharge_port_id = '|| p_dest_port_id ;
			RateError_Stmt ('7#145') :=V_ErrorStmt || ' POL <'|| v_orig_port|| '>, POD <'|| v_dest_port|| '>, ';

		/*LCL Security Fee*/
		ELSIF 	p_shiptype_id = 7 AND p_cost_type_id = 158 THEN
			RateCondition_stmt ('7#158') :=v_Statement_def 		 || ' AND discharge_port_id = '|| p_dest_port_id;
			RateError_Stmt ('7#158') :=V_ErrorStmt || ' POD <'|| v_dest_port|| '>, ';

		/*LCL LCL Deconsolidation / Unloading*/
		ELSIF 	p_shiptype_id = 7 AND p_cost_type_id = 159 THEN
			RateCondition_stmt ('7#159') :=v_Statement_def 		 || ' AND discharge_port_id = '|| p_dest_port_id;
			RateError_Stmt ('7#159') :=V_ErrorStmt || ' POD <'|| v_dest_port|| '>, ';

		/*LCL Document fee - CR 108*/
		ELSIF 	p_shiptype_id = 7 AND p_cost_type_id = 242 THEN
			RateCondition_stmt ('7#242') :=v_Statement_def 		 || ' AND port_loading_id = '|| p_origin_port_id;
			RateError_Stmt ('7#242') :=V_ErrorStmt || ' POL <'|| v_orig_port|| '>, ';

		/*LCL Destination palletization*/
		ELSIF 	p_shiptype_id = 7 AND p_cost_type_id = 243 THEN
			RateCondition_stmt ('7#243') :=v_Statement_def 		 || ' AND discharge_port_id = '|| p_dest_port_id;
			RateError_Stmt ('7#243') :=V_ErrorStmt || ' POD <'|| v_dest_port|| '>, ';

		/*LCL VAT at Origin RFC 143*/
		ELSIF 	p_shiptype_id = 7 AND p_cost_type_id = 245 THEN
			RateCondition_stmt ('7#245') :=v_Statement_def 		 || ' AND port_loading_id = '|| p_origin_port_id;
			RateError_Stmt ('7#245') :=V_ErrorStmt || ' POL <'|| v_orig_port|| '>, ';

		/*LCL B/L Amendment Fee - CR 108*/
		ELSIF 	p_shiptype_id = 7 AND p_cost_type_id = 249 THEN
			RateCondition_stmt ('7#249') :=v_Statement_def 		 || ' AND port_loading_id = '|| p_origin_port_id;
			RateError_Stmt ('7#249') :=V_ErrorStmt || ' POL <'|| v_orig_port|| '>, ';

		--//Cost calculation for new rate types RFC135
		ELSIF 	p_shiptype_id = 7 AND p_cost_type_id = 254 THEN
			RateCondition_stmt ('7#254') :=v_Statement_def 		 || ' AND discharge_port_id = '|| p_dest_port_id;
			RateError_Stmt ('7#254') :=V_ErrorStmt || ' POD <'|| v_dest_port|| '>, ';




		/*------------------- MCC rate statements ----------------*/

		/* MCC -OCean Freight cost type id has been changed from 26 to 13 */
		ELSIF p_shiptype_id = 8 AND p_cost_type_id = 13 THEN
			RateCondition_stmt ('8#13') := v_Statement_def || ' AND port_loading_id = ' || p_origin_port_id || ' AND NVL(mcc_hub_id,0)  = ' || NVL(p_mcc_hub_id,0);
			RateError_Stmt ('8#13') := V_ErrorStmt || ' POL <' || v_orig_port || '>, mcc_hub_code  <' || lv_mcc_hub_code || '>, ';

		/* MCC - Hub storage */
		ELSIF p_shiptype_id = 8 AND p_cost_type_id = 27 THEN
			RateCondition_stmt ('8#27') := v_Statement_def || ' AND NVL(mcc_hub_id,0)  = ' || NVL(p_mcc_hub_id,0);
			RateError_Stmt ('8#27') := V_ErrorStmt || ' mcc_hub_code  <' || lv_mcc_hub_code || '>, ';

		/* MCC -Handling Container Handling/Loading */--p_mcc_hub_code
		ELSIF p_shiptype_id = 8 AND p_cost_type_id = 28 THEN
			RateCondition_stmt ('8#28') := v_Statement_def || ' AND NVL(mcc_hub_id,0)  = ' || NVL(p_mcc_hub_id,0);
			RateError_Stmt ('8#28') :=          V_ErrorStmt || ' mcc_hub_code  <' || lv_mcc_hub_code || '>, ';

		/* MCC - Handling Hub Cargo Management Fee */--p_mcc_hub_code
		ELSIF p_shiptype_id = 8 AND p_cost_type_id = 29 THEN
			RateCondition_stmt ('8#29') := v_Statement_def || ' AND NVL(mcc_hub_id,0)  = ' || NVL(p_mcc_hub_id,0);
			RateError_Stmt ('8#29') := V_ErrorStmt || ' mcc_hub_code  <' || lv_mcc_hub_code || '>, ';

		/* MCC -Handling Container Handling/Loading */--p_mcc_hub_code
		ELSIF p_shiptype_id = 8 AND p_cost_type_id = 30 THEN
			RateCondition_stmt ('8#30') := v_Statement_def || ' AND NVL(mcc_hub_id,0)  = ' || NVL(p_mcc_hub_id,0);
			RateError_Stmt ('8#30') := V_ErrorStmt || ' mcc_hub_code  <' || lv_mcc_hub_code || '>, ';

		/* MCC -  Doc Fee ( B/L) */--p_mcc_hub_code
		ELSIF p_shiptype_id = 8 AND p_cost_type_id = 31 THEN
			RateCondition_stmt ('8#31') := v_Statement_def || ' AND NVL(mcc_hub_id,0)  = ' || NVL(p_mcc_hub_id,0);
			RateError_Stmt ('8#31') := V_ErrorStmt || ' mcc_hub_code  <' || lv_mcc_hub_code || '>, ';

		/* MCC -Handling Additional Charges */--p_mcc_hub_code
		ELSIF p_shiptype_id = 8 AND p_cost_type_id = 32 THEN
			RateCondition_stmt ('8#32') := v_Statement_def || ' AND NVL(mcc_hub_id,0)  = ' || NVL(p_mcc_hub_id,0);
			RateError_Stmt ('8#32') := V_ErrorStmt || ' mcc_hub_code  <' || lv_mcc_hub_code || '>, ';

		ELSE
			--CR 137
			RateCondition_stmt (p_shiptype_id||'#'||p_cost_type_id):=gv_no_cal_logic;

		END IF;

	ELSIF p_shipment_date >= pkg_common_util.v_start_date_new_ocean_tender THEN
		BEGIN
        DBMS_OUTPUT.put_line('p_cost_type_id at mandotry table'||p_cost_type_id||','||p_shiptype_id||','||p_shipment_date||','||pkg_common_util.v_y_status);
        DBMS_OUTPUT.put_line('p_carrier_id '||p_carrier_id||',p_service_level_id:'||p_service_level_id);
			EXECUTE IMMEDIATE 'SELECT RATES_QUERY_STMT, RATES_ERROR_STMT
			FROM T_INB_COSTTYPE_MANDATORY_FIELDS
			WHERE SHIPTYPE_ID = :1 AND COST_TYPE_ID = :2
			AND :3 BETWEEN SHPT_DATE_VALID_FROM AND SHPT_DATE_VALID_TO
			AND ACTIVE_STATUS = :4'
			INTO v_Statement_def, V_ErrorStmt
            USING p_shiptype_id, p_cost_type_id, p_shipment_date, pkg_common_util.v_y_status;
			--USING p_shiptype_id, case when p_cost_type_id=301 then 31 else p_cost_type_id end, p_shipment_date, pkg_common_util.v_y_status;
DBMS_OUTPUT.put_line('p_cost_type_id'||p_cost_type_id||','||v_Statement_def||','||V_ErrorStmt);
			IF v_Statement_def IS NULL THEN
            /*RFC-202 For the cost types that are invalid for the new tender period or no calculation logic - give the message No Calc logic */
				RateCondition_stmt(p_shiptype_id||'#'||p_cost_type_id) := gv_no_cal_logic;
			ELSE
            v_Statement_def := REPLACE(v_Statement_def, ':carrierId', p_carrier_id);
				v_Statement_def := REPLACE(v_Statement_def, ':shipmentDate', ''''||p_shipment_date||'''');
				v_Statement_def := REPLACE(v_Statement_def, ':factoryId', p_factory_id );
				v_Statement_def := REPLACE(v_Statement_def, ':portOfLoadingId', p_origin_port_id );
				v_Statement_def := REPLACE(v_Statement_def, ':portOfDischargeId', p_dest_port_id );
				v_Statement_def := REPLACE(v_Statement_def, ':finalDestinationId', lv_final_dest_id );
				v_Statement_def := REPLACE(v_Statement_def, ':originCountryId', p_origin_ctry_id );
				v_Statement_def := REPLACE(v_Statement_def, ':dischargeCountryId', lr_rec.dest_ctry_id );
				v_Statement_def := REPLACE(v_Statement_def, ':finalDestCountryId', p_final_dest_ctry_id );
				v_Statement_def := REPLACE(v_Statement_def, ':destRailRampId', p_dest_railramp_port_id);
				v_Statement_def := REPLACE(v_Statement_def, ':mccHubId', p_mcc_hub_id );
				v_Statement_def := REPLACE(v_Statement_def, ':onCarriageTransMode', ''''||RTRIM(p_oncarriage_trans_mode)||'''');
				v_Statement_def := REPLACE(v_Statement_def, ':serviceLevelId', p_service_level_id);
                v_Statement_def := REPLACE(v_Statement_def, ':containerType', ''''||TRIM(p_container_type)||'''');

				DBMS_OUTPUT.PUT_LINE('RFC-202::: Rates query for (shiptype,costtype,destPort_id) - ('||p_shiptype_id||','||p_cost_type_id||','||p_dest_port_id||') is ----  ' ||v_Statement_def);
				RateCondition_stmt(p_shiptype_id||'#'||p_cost_type_id) := v_Statement_def;

				V_ErrorStmt := REPLACE(V_ErrorStmt, ':shipTypeCode', ''||v_shiptype||'');
				V_ErrorStmt := REPLACE(V_ErrorStmt, ':costTypeCode', ''||v_costType||'');
				V_ErrorStmt := REPLACE(V_ErrorStmt, ':carrierCode', ''||v_carrier||'');
				V_ErrorStmt := REPLACE(V_ErrorStmt, ':shipmentDate', ''||p_shipment_date||'');
				V_ErrorStmt := REPLACE(V_ErrorStmt, ':factoryCode', ''||v_factory||'');
				V_ErrorStmt := REPLACE(V_ErrorStmt, ':portOfLoading', ''||v_orig_port||'');
				V_ErrorStmt := REPLACE(V_ErrorStmt, ':portOfDischarge', ''||v_dest_port||'');
				V_ErrorStmt := REPLACE(V_ErrorStmt, ':finalDestination', ''||lv_final_dest_code||'');
				V_ErrorStmt := REPLACE(V_ErrorStmt, ':originCountry', ''||v_orig_ctry||'');
				V_ErrorStmt := REPLACE(V_ErrorStmt, ':dischargeCountry', ''||v_dest_ctry||'');
				V_ErrorStmt := REPLACE(V_ErrorStmt, ':finalDestCountry', ''||v_dest_ctry||'');
				V_ErrorStmt := REPLACE(V_ErrorStmt, ':mccHubCode', ''||lv_mcc_hub_code||'');
				V_ErrorStmt := REPLACE(V_ErrorStmt, ':onCarriageTransMode', ''||RTRIM(p_oncarriage_trans_mode)||'');
				V_ErrorStmt := REPLACE(V_ErrorStmt, ':serviceLevelCode', ''||v_service_level_code||'');

				RateError_Stmt (p_shiptype_id||'#'||p_cost_type_id) := V_ErrorStmt;
			END IF;

		EXCEPTION WHEN OTHERS THEN
			/*RFC-202 For the cost types that are invalid for the new tender period or no calculation logic - give the message Lane Not Contracted */
			DBMS_OUTPUT.put_line(dbms_utility.format_error_backtrace||','||sqlerrm);
            RateCondition_stmt(p_shiptype_id||'#'||p_cost_type_id) := gv_lane_not_contracted;
		END;

	END IF;
	/*RFC-202 ends*/

END pr_prepare_statement;


PROCEDURE pr_cost_calculation ( p_job_id number)
IS
  /***************************************************************************************************************************************************
	   NAME        : PR_COST_CALCULATION
	   PURPOSE     : This procedure is used for Cost calculation based on configured values
	   REVISIONS   :
	   VER            DATE                   AUTHOR             DESCRIPTION
	   ---------  ----------            ---------------        -----------------------
	   1.0        25/11/2015            Venkata Sudheer        CREATED THIS PROCEDURE

  ***************************************************************************************************************************************************/

   TYPE DeriveRateId IS RECORD
   (
      inv_id               t_inb_invoice.inv_id%TYPE,
      invoice_no           t_inb_invoice.invoice_no%TYPE,
      carrier_id           t_inb_invoice.carrier_id%TYPE,
      incoterm_id          t_inb_invoice.incoterm_id%TYPE,
      shiptype_id          t_inb_invoice.shiptype_id%TYPE,
      ship_mode_id         t_inb_invoice.ship_mode_id%TYPE,
      final_dest_ctry_id   t_inb_invoice.final_dest_ctry_id%TYPE,
      origin_ctry_id       t_inb_invoice.origin_ctry_id%TYPE,
      dest_port_id         t_inb_invoice.trans_dest_port_id%TYPE,
      origin_port_id       t_inb_invoice.origin_port_id%TYPE,
      factory_id           t_inb_invoice.factory_id%TYPE,
      shipment_date        t_inb_invoice.shipment_date%TYPE,
      error_status         t_inb_invoice.error_status%TYPE,
      status               t_inb_invoice.status%TYPE,
      active_status        t_inb_invoice.active_status%TYPE,
	  is_material_country  VARCHAR2(1),--<<WAVE2 Requirement >>----
	  tax_level 		   VARCHAR2(2),
	  calculated_tax_per   NUMBER,
	  invoiced_cost		   NUMBER,
	  net_amount_include_tax NUMBER
   );

   TYPE DeriveRateId_tab IS TABLE OF DeriveRateId;

   DeriveRateId_Rec DeriveRateId_tab;
   --<<WAVE2 Requirement >>----
   lv_calculated_tax_amount  NUMBER;
   lv_tolerance_value		 VARCHAR2(200);
   lv_tolerance_check		 NUMBER;
   lv_tolerance_message		 VARCHAR2(1000);
   lv_of_cost_amount		 NUMBER;
   lv_iof_cost_amount_on_of	 NUMBER;
   v_sum_calcost_origin      NUMBER;
   v_count                   NUMBER;
   v_freight_cost_type       VARCHAR2(2);
   v_orig_shpt_leg           VARCHAR2(2);
   calc_cost_zero            NUMBER;
   v_VAT_at_origin_Ocean     NUMBER :=245;
   v_VAT_at_dest_Ocean       NUMBER :=299;
   v_VAT_at_origin_air       NUMBER :=253;
   v_VAT_at_dest_air       NUMBER :=300;
   EDI_VAT_Ocean             NUMBER :=1114;
   EDI_VAT_Air               NUMBER :=4046;
   v_validation_notes_Ocean  t_inb_invoice.validation_notes%TYPE;
   v_validation_notes_Air  t_inb_invoice.validation_notes%TYPE;
   v_cal_cost_org_BL          VARCHAR2(100);
   v_cal_cost_org_cont        VARCHAR2(100);
   v_cal_cost_null_bl         NUMBER ; --RFC 143
   v_cal_cost_null_cont       NUMBER := 0; --RFC 143
   v_valid_cntry              NUMBER; --RFC 143
   v_vat_costtype_bl          VARCHAR2(100); --RFC 143
   v_vat_costtype_cont        VARCHAR2(100); --RFC 143
   v_list_of_costtype_bl      VARCHAR2(100); --RFC 143
   v_list_of_costtype_cont    VARCHAR2(100); --RFC 143
   v_origin_OA                VARCHAR2(10);
   --Vat at dest
   v_cal_cost_dest_BL          VARCHAR2(100);
   v_cal_cost_dest_cont        VARCHAR2(100);
   v_cal_cost_dest_null_bl         NUMBER ; --RFC 222
   v_cal_cost_dest_null_cont       NUMBER := 0; --RFC 222
   v_valid_dest_cntry             NUMBER; --RFC 222
   v_vat_dest_costtype_BL          VARCHAR2(100); --RFC 222
   v_vat_dest_costtype_cont        VARCHAR2(100); --RFC 143
   v_dest_OA                VARCHAR2(10);
   lv_wht_applicable_dest_ctry	t_fia_config.key_value%TYPE; --RFC 228 Withhold Tax
   lv_wht_base_amt  number;
   lv_origin_storage_check      NUMBER := 1;

   BEGIN
	v_procedure_name := 'PR_COST_CALCULATION';
		/* ------------------------------ Recording Event ------------------------------------- */

		/*  Logging an event in the event log table */
		v_no_of_rec_proces 	:= 0;
		v_process_id 		:= p_job_id;
		v_event_id 			:= sq_event_id.NEXTVAL;
		v_last_modified_by 	:= v_interface_name;
        v_orig_shpt_leg     :='O';

		pkg_common_util.pr_event_log
		(
			p_event_id           => v_event_id,
			p_process_id         => v_process_id,
			p_proc_name          => v_procedure_name,
			p_no_of_rec_proce    => v_no_of_rec_proces,
			p_status             => pkg_common_util.v_status_start,
			p_process_name       => v_interface_name,
			p_last_modified_by   => v_last_modified_by
		);


		lv_status:=pkg_common_util.fn_get_fia_config_det
			(
				pi_key_category		=> pkg_common_util.v_ship_date_tolerance,
				pi_key_name			=> pkg_common_util.v_ship_date_key,
				po_config_rec		=> lr_fia_conf_rec
			);
		v_ship_date_tolerance:=NVL(lr_fia_conf_rec.key_value,30);

      ----------------------------------------------------------------------------------------------------------------------------------------
    EXECUTE IMMEDIATE 'ALTER SESSION ENABLE PARALLEL DML';
    EXECUTE IMMEDIATE 'ALTER SESSION SET "_use_nosegment_indexes" = TRUE';
    /* Executing master data procedure to load the static data into package variables */
	pr_master_data;

SELECT 	key_value INTO lv_wht_applicable_dest_ctry
FROM   	t_fia_config
WHERE  	key_category = 'WHT_COUNTRIES'
AND key_name = 'COUNTRIES';
	/* Updating BL Line Item to Verification Error status if BL CostType check has been failed
	BL Number , Cost type is already invoiced under some different invoice*/
    BEGIN

		/*Start PRB0047704 -- removed the logic of finding invoices for 'Disputed' scenario*/
		/*UPDATE 	t_inb_inv_bl_line_item
		SET 	error_status = pkg_common_util.v_y_status,
				error_message =LTRIM(error_message|| '|'|| 'BL '|| bl_no|| ' CostType '|| fn_get_common_description (cost_type_id,'COST_TYPE_CODE')|| ' is already invoiced','|')
		WHERE   bl_no_costtype_check = pkg_common_util.v_y_status
				AND status = pkg_common_util.v_inb_inv_cost_calc_start
				AND job_id = p_job_id;
		-- Updating Container Line Item to Verification Error status if Container CostType check has been failed
		-- Container Number (for the given Container number in the invoice) , Cost type is already invoiced under some different invoice
		UPDATE t_inb_inv_cont_line_item
		SET error_status = pkg_common_util.v_y_status,
			error_message = LTRIM(error_message|| '|'|| 'Container '|| container_no|| ' CostType '|| fn_get_common_description (cost_type_id,'COST_TYPE_CODE')|| ' is already invoiced','|')
		WHERE     container_no_costtype_check = pkg_common_util.v_y_status
			AND status = pkg_common_util.v_inb_inv_cost_calc_start
			AND job_id = p_job_id;

		-- Updating SO Line Item to Verification Error status if SO CostType check has been failed
		-- SO Number (for the given Container number in the invoice) , Cost type is already invoiced under some different invoice
		UPDATE t_inb_inv_so_line_item
		SET error_status = pkg_common_util.v_y_status,
			error_message = LTRIM(error_message|| '|'|| 'Container '|| so_no|| ' CostType '|| fn_get_common_description (cost_type_id,'COST_TYPE_CODE')|| ' is already invoiced','|')
		WHERE    so_no_costtype_check = pkg_common_util.v_y_status
			AND status = pkg_common_util.v_inb_inv_cost_calc_start
			AND job_id = p_job_id;*/
		/*End PRB0047704*/


      /* Updating Invoice Status to dispute If BL or Container were already invoiced under different Invoice No. */
	  --Moved this logic in Matching
    /*   UPDATE t_inb_invoice inv
         SET error_status = pkg_common_util.v_y_status,
             error_message =
                   LTRIM(error_message
                || '|'
                || 'Container or BL are already invoiced','|'),
             invoice_status = pkg_common_util.v_invoice_disputed
       WHERE     status = pkg_common_util.v_inb_inv_cost_calc_start
             AND active_status = pkg_common_util.v_y_status
             AND (   EXISTS
                        (SELECT *
                           FROM t_inb_inv_bl_line_item bl_item
                          WHERE     bl_item.inv_id = inv.inv_id
                               AND  bl_no_costtype_check = pkg_common_util.v_y_status)
                  OR EXISTS
                        (SELECT *
                           FROM t_inb_inv_cont_line_item cont_item
                          WHERE     cont_item.inv_id = inv.inv_id
                                AND container_no_costtype_check = pkg_common_util.v_y_status))
			AND job_id = p_job_id; */

      /* Updating Invoice to Verification Error Status if Count of BLs not matching with MBLcount ,
         and If BLno.  or ContainerNo. not exist in FIP      */
	  --Modified condition as And for Bl no check and container no check
        --START RFC136
      --  DBMS_OUTPUT.put_line('Debug ::: 1');
		UPDATE t_inb_invoice
		SET	error_status = pkg_common_util.v_y_status,
			error_message =LTRIM(CASE WHEN cmp_bl_count = pkg_common_util.v_not_matched	THEN error_message|| '|'|| 'Count of  BLs is not matching with MBLcount'
									  WHEN  container_no_check = pkg_common_util.v_n_status AND (bl_no_check = pkg_common_util.v_n_status AND sail_type_check is null) THEN error_message|| '|'|| 'BLno. or ContainerNo. not exist in FIP'
                                      WHEN  container_no_check = pkg_common_util.v_n_status AND (bl_no_check = pkg_common_util.v_n_status AND sail_type_check = 'N') THEN error_message|| '|'|| 'Sail-type not matching shipment data' END,'|')
		WHERE  status = pkg_common_util.v_inb_inv_cost_calc_start
				AND (   cmp_bl_count = pkg_common_util.v_not_matched OR  ( container_no_check = pkg_common_util.v_n_status AND (bl_no_check = pkg_common_util.v_n_status AND sail_type_check is null))
						OR (container_no_check = pkg_common_util.v_n_status AND (bl_no_check = pkg_common_util.v_n_status AND sail_type_check = 'N'))
					)
				AND job_id = p_job_id
				--PRB0053005 Excluding the invoices which are not having PDF from revalidation
				AND invoice_file_name IS NOT NULL AND invoice_file_path IS NOT NULL;
        --END RFC136
		UPDATE t_inb_invoice
		SET error_status = pkg_common_util.v_y_status,
			error_message =error_message|| '|'|| 'OTHC cost calculation needs service type to be fetched from shipment. Here, as the shipment data is not available, the cost calculation cannot be done'
			WHERE  status = pkg_common_util.v_inb_inv_cost_calc_start
				AND inv_id in (select inv_id from t_inb_inv_cont_line_item where service_type is null
				and cost_type_id=2)
				AND job_id = p_job_id
				--PRB0053005 Excluding the invoices which are not having PDF from revalidation
				AND invoice_file_name IS NOT NULL AND invoice_file_path IS NOT NULL;
     --   DBMS_OUTPUT.put_line('Debug ::: 2');
		/* Updating the status of CreditNote records to Invoice Verification completed */
		UPDATE 	t_inb_invoice
		SET 	status = pkg_common_util.v_inb_inv_cost_calc_completed
		WHERE   status = pkg_common_util.v_inb_inv_cost_calc_start
				AND inv_credit_note_indicator <> pkg_common_util.v_inv_indicator
				AND (   invoice_status IS NULL 	OR invoice_status <> pkg_common_util.v_invoice_disputed)
				AND active_status = pkg_common_util.v_y_status
				AND job_id = p_job_id
				--PRB0053005 Excluding the invoices which are not having PDF from revalidation
				AND invoice_file_name IS NOT NULL AND invoice_file_path IS NOT NULL;
        COMMIT;
     --   DBMS_OUTPUT.put_line('Debug ::: 3');
    EXCEPTION
		WHEN OTHERS THEN
        ROLLBACK;
		UPDATE 	t_inb_invoice
		SET 	status = pkg_common_util.v_inb_inv_verification_error,
				failed_reason = pkg_common_util.v_verification_failed_reason,
				error_message = pkg_common_util.v_verification_failed_reason,
				error_status = pkg_common_util.v_y_status--PRB0052468
		WHERE   status = pkg_common_util.v_inb_inv_cost_calc_start
				AND inv_credit_note_indicator <> pkg_common_util.v_inv_indicator
				AND (   invoice_status IS NULL		OR invoice_status <> pkg_common_util.v_invoice_disputed)
				AND active_status = pkg_common_util.v_y_status
				AND job_id = p_job_id
				--PRB0053005 Excluding the invoices which are not having PDF from revalidation
				AND invoice_file_name IS NOT NULL AND invoice_file_path IS NOT NULL;
        COMMIT;
    END;
/*     --If disputed invoices are approved from UI then those invoice should process further steps
	UPDATE t_inb_invoice
    SET      job_id = p_job_id
    WHERE     status = pkg_common_util.v_inb_inv_cost_calc_start
               AND invoice_status = pkg_common_util.v_invoice_approved
               AND active_status = pkg_common_util.v_y_status
			   AND inv_version = pkg_common_util.v_inb_inv_version_def
               AND job_id <> p_job_id;
	COMMIT;
 */


	/* Logic for fetching RateId and Cost Begins here */

	/* Loading Records from Invoice header table met with below criteria
	1) Status as Cost Calculation Started
	2) Invoice Credit Note Indicator as Invoice
	3) Invoice Status is Null or Invoice is not disputed
	*/

	SELECT /*+ ALL_ROWS */ inv_id,
		 invoice_no,
		 carrier_id,
		 incoterm_id,
		 shiptype_id,
		 ship_mode_id,
		 final_dest_ctry_id,
		 origin_ctry_id,
		 trans_dest_port_id,
		 trans_origin_port_id,
		 factory_id,
		 shipment_date,
		 error_status,
		 status,
		 active_status,
		 is_material_country,   --<<WAVE2 Requirement >>----
		 tax_level,
		 calculated_tax_per,
		 invoiced_cost,
		 net_amount_include_tax
	BULK COLLECT INTO DeriveRateId_Rec
	FROM T_INB_INVOICE
	WHERE     active_status = pkg_common_util.v_y_status
		 AND status = pkg_common_util.v_inb_inv_cost_calc_start
		 AND inv_credit_note_indicator = pkg_common_util.v_inv_indicator
		 AND (   invoice_status IS NULL  OR invoice_status <> pkg_common_util.v_invoice_disputed)
		 AND inv_version = pkg_common_util.v_inb_inv_version_def
		 AND job_id = p_job_id
		 --PRB0053005 Excluding the invoices which are not having PDF from revalidation
	     AND invoice_file_name IS NOT NULL AND invoice_file_path IS NOT NULL;

	/* Fetching Invoice BL Line items for the invoices having met the below criteria
	   1) Status as Cost Calculation Started
	   2) Invoice Credit Note Indicator as Invoice
	   3) Invoice Status is Null or Invoice is not disputed
	   4) Line item having CostTypeEligibility Set to 1
	  Sends the data fetched to Pipeline function  */
BEGIN
	SELECT  inv_id    ,
			invoice_no    ,
			bl_lne_itm_id    ,
			bl_no    ,
			incoterm_id    ,
			shiptype_id    ,
			carrier_id    ,
			cost_type_id    ,
			currency_id    ,
			ship_mode_id    ,
			final_dest_ctry_id    ,
			origin_ctry_id    ,
			dest_port_id    ,
			origin_port_id    ,
			factory_id    ,
			shipment_date    ,
			oncarriage_trans_mode    ,
			split_ratio    ,
			chargeable_days    ,
			qty    ,
			error_status    ,
			status    ,
			active_status    ,
			container_type    ,
			dest_region_id,
			mcc_hub_code    ,
			mcc_hub_id    ,
			rates_id    ,
			rate_qualifier    ,
			calculated_cost   ,
			calculated_rate   ,
			process_status,
			is_material_country,--<<WAVE2 Requirement >>----
			tax_level,
			calculated_tax_per,
			invoiced_cost,
			net_amount_include_tax,
			dest_ctry_id,
			exchange_rate,
			invoiced_exchange_net_amount,
			--Phase II
			volume,
			chargable_weight,
			actual_weight,
			trans_final_dest_city,
			ata_flag,
			error_message,
            carrier_shpt, --RFC 163
            shiptype_id_line,
			service_level_id
			BULK COLLECT INTO DeriveRateId_BL_Rec
		FROM
		TABLE(pipeline_rate_derive_bl
			 (
			   CURSOR(
					  SELECT /*+ PARALLEL(bl_item, 4) */
						   bl_item.inv_id,
						   bl_item.invoice_no,
						   bl_lne_itm_id,
						   bl_no,
						   incoterm_id,
						   inv.shiptype_id,
						   bl_item.carrier_id,
						   cost_type_id,
						   bl_item.currency_id,
						   ship_mode_id,
						   final_dest_ctry_id,
						   origin_ctry_id,
						   trans_dest_port_id,
						   trans_origin_port_id,
						   factory_id,
						   shipment_date,
						   oncarriage_trans_mode,
						   split_ratio,
						   chargeable_days,
						   bl_item.qty,
						   bl_item.error_status,
						   bl_item.status,
						   bl_item.active_status,
						   NULL container_type       ,
						   NULL dest_region_id  ,
						   NULL mcc_hub_code    ,
						   inv.mcc_hub_id mcc_hub_id      ,
						   NULL rates_id        ,
						   NULL rate_qualifier  ,
						   NULL calculated_cost ,
						   NULL calculated_rate   ,
						   NULL process_status  ,
						   inv.is_material_country,--<<WAVE2 Requirement >>----
						   inv.tax_level,
						   bl_item.calculated_tax_per,
						   bl_item.invoiced_cost,
						   bl_item.net_amount_include_tax,
						   inv.final_dest_ctry_id,
						   inv.exchange_rate,
						   NULL invoiced_exchange_net_amount,
						   --Phase II
						   bl_item.volume,
						   bl_item.chargeable_weight chargable_weight,
						   bl_item.actual_weight actual_weight,
						   inv.trans_final_dest_city_id trans_final_dest_city,
						   bl_item.ata_flag,
						   NULL error_message,
                           --PRB0057490 Restricting the carrier shipment calculation for OTHC and BL only
                           CASE WHEN bl_item.cost_type_id in (2,31) THEN
                          (select  distinct shpt.carrier_id from t_inb_inv_po inv_po, t_inb_po po, t_inb_shipment shpt
                                    where inv.invoice_no =inv_po.invoice_no
                                    and (FN_BL_NO_CHECK(po.bl_no, bl_item.bl_no,shpt.CARRIER_ID,shpt.FORWARDER_ID,bl_item.CARRIER_ID)=0)
                                    and inv_po.po_no = po.po_no
                                    and po.shipment_id = shpt.shipment_id
                                    and shpt.active_status='Y')
                           ELSE NULL END
                           carrier_shpt, --RFC 163
                           bl_item.shiptype_id,
						   inv.service_level_id
					  FROM t_inb_inv_bl_line_item bl_item,
						   t_inb_invoice inv
					 WHERE     bl_item.inv_id = inv.inv_id
						   AND inv.status = pkg_common_util.v_inb_inv_cost_calc_start
						   AND inv.active_status = pkg_common_util.v_y_status
						   AND bl_item.cost_type_eligibility = pkg_common_util.v_eligible
						   AND inv.inv_credit_note_indicator = pkg_common_util.v_inv_indicator
						   AND (   inv.invoice_status IS NULL  OR inv.invoice_status <> pkg_common_util.v_invoice_disputed)
						   AND inv.inv_version = pkg_common_util.v_inb_inv_version_def
						   AND inv.job_id = p_job_id
						   --PRB0053005 Excluding the invoices which are not having PDF from revalidation
						   AND inv.invoice_file_name IS NOT NULL AND inv.invoice_file_path IS NOT NULL
					)
				)
			) ;
    EXCEPTION WHEN OTHERS THEN
             --lv_error_message := lv_error_message ||' | '||'Some technical error happened while processing the invoice. Please contact support team';
                    DBMS_OUTPUT.put_line('--> SOme Exception : ');
                    pkg_common_util.pr_error_log
				 (
					p_event_id        => v_event_id,
					p_error_type      => pkg_common_util.v_technical_error,
					p_error_process   => pkg_common_util.v_inb_inv_verf_error_process,
					p_log_level       => pkg_common_util.v_error_5,
					p_log_message     => SUBSTR ( SQLERRM || ' , ' || DBMS_UTILITY.FORMAT_ERROR_BACKTRACE (),  0,300),
					p_created_by      => v_interface_name
				);
   END;

       --<<WAVE2 Requirement >>----
		--For Brazil country and cost type OF value should we in BRAZIL Country i.e multiple what ever value getting from USD from Rates with Exchange values.
		--Dest ctry id contains final destination country value
--        DBMS_OUTPUT.put_line('intial count'||DeriveRateId_bl_rec.count||'qualifier'||DeriveRateId_BL_Rec(2).rate_qualifier);
         FORALL idx IN  1 .. DeriveRateId_BL_Rec.COUNT SAVE EXCEPTIONS
                  UPDATE t_inb_inv_bl_line_item
				  SET    rates_id = DeriveRateId_BL_Rec(idx).rates_id ,
						 rate_qualifier = DeriveRateId_BL_Rec(idx).rate_qualifier ,
						 calculated_rate = DeriveRateId_BL_Rec(idx).calculated_rate,
						 calculated_cost = CASE WHEN DeriveRateId_BL_Rec(idx).final_dest_ctry_id = pkg_common_util.g_brazil_cntry_id
													  AND DeriveRateId_BL_Rec(idx).cost_type_id = 13
													  THEN NVL2(DeriveRateId_BL_Rec(idx).invoiced_exchange_net_amount,DeriveRateId_BL_Rec(idx).calculated_cost*DeriveRateId_BL_Rec(idx).exchange_rate,NULL)
												--WHEN DeriveRateId_BL_Rec(idx).final_dest_ctry_id = pkg_common_util.g_china_cntry_id
													-- THEN NVL2(DeriveRateId_BL_Rec(idx).invoiced_exchange_net_amount,DeriveRateId_BL_Rec(idx).calculated_cost*DeriveRateId_BL_Rec(idx).exchange_rate,NULL)
                                                  --  THEN NVL2(DeriveRateId_BL_Rec(idx).invoiced_exchange_net_amount,DeriveRateId_BL_Rec(idx).calculated_cost,NULL)
												ELSE DeriveRateId_BL_Rec(idx).calculated_cost END,
						 local_exchange_currency_id = CASE WHEN DeriveRateId_BL_Rec(idx).final_dest_ctry_id = pkg_common_util.g_brazil_cntry_id AND DeriveRateId_BL_Rec(idx).cost_type_id = 13 AND DeriveRateId_BL_Rec(idx).invoiced_exchange_net_amount IS NOT NULL THEN 2
														  -- WHEN DeriveRateId_BL_Rec(idx).final_dest_ctry_id = pkg_common_util.g_china_cntry_id AND DeriveRateId_BL_Rec(idx).invoiced_exchange_net_amount IS NOT NULL THEN 2
													  END,
						 calculated_exchange_net_amount = CASE WHEN DeriveRateId_BL_Rec(idx).final_dest_ctry_id = pkg_common_util.g_brazil_cntry_id AND DeriveRateId_BL_Rec(idx).cost_type_id = 13 AND DeriveRateId_BL_Rec(idx).invoiced_exchange_net_amount IS NOT NULL  THEN DeriveRateId_BL_Rec(idx).calculated_cost
															  -- WHEN DeriveRateId_BL_Rec(idx).final_dest_ctry_id = pkg_common_util.g_china_cntry_id  AND DeriveRateId_BL_Rec(idx).invoiced_exchange_net_amount IS NOT NULL THEN DeriveRateId_BL_Rec(idx).calculated_cost
														  END,
						 error_message = CASE 	WHEN DeriveRateId_BL_Rec(idx).final_dest_ctry_id = pkg_common_util.g_brazil_cntry_id
													AND DeriveRateId_BL_Rec(idx).cost_type_id = 13
													AND DeriveRateId_BL_Rec(idx).invoiced_exchange_net_amount IS NULL
													THEN error_message||'|'||'Exchange Rate  <'||DeriveRateId_BL_Rec(idx).exchange_rate||'> is not valid for this country <BR>'
											--	WHEN DeriveRateId_BL_Rec(idx).final_dest_ctry_id = pkg_common_util.g_china_cntry_id AND DeriveRateId_BL_Rec(idx).invoiced_exchange_net_amount IS NULL
											--		THEN error_message||'|'||'Exchange Rate  <'||DeriveRateId_BL_Rec(idx).exchange_rate||'> is not valid for this country <CN>'
												WHEN INSTR(DeriveRateId_BL_Rec(idx).error_message,'Already invoiced with invoices:')>0
													THEN error_message|| '|' || DeriveRateId_BL_Rec(idx).error_message
												ELSE error_message
										  END,
						 invoiced_exchange_net_amount = DeriveRateId_BL_Rec(idx).invoiced_exchange_net_amount,
						 error_status  = CASE WHEN DeriveRateId_BL_Rec(idx).final_dest_ctry_id = pkg_common_util.g_brazil_cntry_id
											   AND DeriveRateId_BL_Rec(idx).cost_type_id = 13
											   AND DeriveRateId_BL_Rec(idx).invoiced_exchange_net_amount IS NULL THEN   pkg_common_util.v_y_status
												WHEN DeriveRateId_BL_Rec(idx).final_dest_ctry_id = pkg_common_util.g_china_cntry_id
													AND DeriveRateId_BL_Rec(idx).invoiced_exchange_net_amount IS NULL THEN   pkg_common_util.v_y_status
												WHEN DeriveRateId_BL_Rec(idx).error_message IS NOT NULL THEN pkg_common_util.v_y_status
											   ELSE error_status END,
						 shiptype_id = DeriveRateId_BL_Rec(idx).shiptype_id_line
                   WHERE     bl_lne_itm_id = DeriveRateId_BL_Rec(idx).bl_lne_itm_id
                         AND inv_id = DeriveRateId_BL_Rec(idx).inv_id
                         AND active_status = pkg_common_util.v_y_status;
  /* DBMS_OUTPUT.put_line('---------------------------------------');
   DBMS_OUTPUT.put_line('WHT front');
   FOR idx IN 1 .. DeriveRateId_BL_Rec.COUNT
    LOOP
   IF INSTR(','||lv_wht_applicable_dest_ctry||',',','||DeriveRateId_bl_rec (idx).final_dest_ctry_id||',')>0
            THEN
            DBMS_OUTPUT.put_line('WHT cal for bl');
update T_INB_INV_BL_LINE_ITEM bl set wht_indicator=(select t.WHT_INDICATOR from t_tax_validation t where t.DESTINATION_COUNTRY=DeriveRateId_bl_rec(idx).final_dest_ctry_id
                                                 and INSTR(','||lv_wht_applicable_dest_ctry||',',','||DeriveRateId_bl_rec(idx).final_dest_ctry_id||',')>0
                                                and t.COST_TYPE_ID=bl.COST_TYPE_ID )
                                                where bl.inv_id=DeriveRateId_bl_rec(idx).inv_id and  bl.COST_TYPE_ID=DeriveRateId_bl_rec(idx).COST_TYPE_ID;
        commit;

  update T_INB_INV_BL_LINE_ITEM set wht_base_amt=(case  wht_indicator when 'Y' then invoiced_cost
                                                              when 'N' then 0
                                                              else null end)
    where inv_id=DeriveRateId_bl_rec(idx).inv_id and COST_TYPE_ID=DeriveRateId_bl_rec(idx).COST_TYPE_ID;
    commit;
END IF;
END LOOP;
   ----------------------------------------------*/
   --RFC 143 and RFC 144
	FOR idx IN 1 .. DeriveRateId_BL_Rec.COUNT
    LOOP
    v_cal_cost_dest_null_bl :=0;
    v_cal_cost_org_BL :=0;
    v_vat_costtype_bl :=0;
    v_valid_cntry :=0;
    v_cal_cost_null_bl :=0;
    v_cal_cost_dest_BL :=0;
    v_vat_dest_costtype_bl :=0;
    v_valid_dest_cntry :=0;
        --Checking sum of VAT eligible cost types at BL level
        v_origin_OA := location_id_rec(DeriveRateId_BL_Rec(idx).origin_port_id);

		IF DeriveRateId_BL_Rec(idx).dest_port_id IS NOT NULL
		THEN
			v_dest_OA := location_id_rec(DeriveRateId_BL_Rec(idx).dest_port_id);
			--v_dest_OA := location_id_rec(DeriveRateId_BL_Rec(idx).final_dest_ctry_id);
            DBMS_OUTPUT.put_line('dest'||DeriveRateId_BL_Rec(idx).dest_port_id);
            DBMS_OUTPUT.put_line('dest'||DeriveRateId_BL_Rec(idx).final_dest_ctry_id);


		END IF;

        EXECUTE IMMEDIATE 'SELECT SUM(line_items.calculated_cost), COUNT(*)
         FROM  t_inb_inv_bl_line_item line_items
         WHERE line_items.invoice_no=:1
         AND line_items.inv_id=:2
		 AND exists (SELECT 1 from t_inb_orgn_ctry_costtype costtype, t_costtype Cost_shiptype,
		               xmltable((''"''    || REPLACE(costtype.cost_type, '','', ''","'')      || ''"'')) master_costtype
		               WHERE  costtype.Origin_Country = substr(:3,1,2)
                       AND NVL(costtype.ship_type,-1) = NVL(:4,-1)
				       AND line_items.cost_type_id=TO_NUMBER(master_costtype.column_value)
                       AND Cost_shiptype.cost_type_id = TO_NUMBER(master_costtype.column_value)
                       AND Cost_shiptype.mot_id=:5)'
         INTO v_cal_cost_org_BL,  v_vat_costtype_bl
         USING DeriveRateId_BL_Rec(idx).invoice_no,
               DeriveRateId_BL_Rec(idx).inv_id,
               v_origin_OA,
               DeriveRateId_BL_Rec(idx).shiptype_id,
               DeriveRateId_BL_Rec(idx).ship_mode_id;

         --Checking if VAT costs are applicable for the country.

      SELECT COUNT(*) INTO v_valid_cntry
      FROM t_inb_orgn_ctry_costtype costtype
         WHERE costtype.Origin_Country = substr(location_id_rec(DeriveRateId_BL_Rec(idx).origin_port_id),1,2)
         AND NVL(costtype.ship_type,-1) = nvl(DeriveRateId_BL_Rec(idx).shiptype_id,-1);

         --Checking any line item with no calculated cost at BL level

         EXECUTE IMMEDIATE
         'SELECT COUNT(*)
         FROM  t_inb_inv_bl_line_item line_items
         WHERE line_items.invoice_no=:1
         AND line_items.inv_id=:2
         AND line_items.calculated_cost IS NULL
         AND line_items.cost_type_id <> CASE WHEN :3= 1 THEN :4 ELSE :5 END
		 AND exists (SELECT 1 from t_inb_orgn_ctry_costtype costtype, t_costtype Cost_shiptype,
		             xmltable((''"''    || REPLACE(costtype.cost_type, '','', ''","'')      || ''"'')) master_costtype
		             WHERE  costtype.Origin_Country = substr(:6,1,2)
				     AND NVL(costtype.ship_type,-1) = NVL(:7,-1)
				     AND line_items.cost_type_id=TO_NUMBER(master_costtype.column_value)
                     AND Cost_shiptype.cost_type_id = TO_NUMBER(master_costtype.column_value)
                     AND Cost_shiptype.mot_id=:8)'
         INTO v_cal_cost_null_bl
         USING DeriveRateId_BL_Rec(idx).invoice_no,
               DeriveRateId_BL_Rec(idx).inv_id,
               DeriveRateId_BL_Rec(idx).ship_mode_id,
               v_VAT_at_origin_Ocean,
               v_VAT_at_origin_air,
               v_origin_OA,
               DeriveRateId_BL_Rec(idx).shiptype_id,
               DeriveRateId_BL_Rec(idx).ship_mode_id;

			--vat at destination
            DBMS_OUTPUT.put_line('v_dest_OA '||v_dest_OA);
		EXECUTE IMMEDIATE 'SELECT SUM(line_items.calculated_cost), COUNT(*)
         FROM  t_inb_inv_bl_line_item line_items
         WHERE line_items.invoice_no=:1
         AND line_items.inv_id=:2
		 AND exists (SELECT 1 from t_inb_dest_ctry_costtype costtype, t_costtype Cost_shiptype,
		               xmltable((''"''    || REPLACE(costtype.cost_type, '','', ''","'')      || ''"'')) master_costtype
		               WHERE  costtype.dest_Country = substr(:3,1,2)
                       AND NVL(costtype.ship_type,-1) = NVL(:4,-1)
				       AND line_items.cost_type_id=TO_NUMBER(master_costtype.column_value)
                       AND Cost_shiptype.cost_type_id = TO_NUMBER(master_costtype.column_value)
                       AND Cost_shiptype.mot_id=:5)'
         INTO v_cal_cost_dest_BL,  v_vat_dest_costtype_bl
         USING DeriveRateId_BL_Rec(idx).invoice_no,
               DeriveRateId_BL_Rec(idx).inv_id,
               v_dest_OA,
               DeriveRateId_BL_Rec(idx).shiptype_id,
               DeriveRateId_BL_Rec(idx).ship_mode_id;

         --RFC-221 Checking if VAT at dest costs are applicable for the country.

      SELECT COUNT(*) INTO v_valid_dest_cntry
      FROM t_inb_dest_ctry_costtype costtype
         WHERE costtype.dest_Country = substr(location_id_rec(DeriveRateId_BL_Rec(idx).dest_port_id),1,2)
         AND NVL(costtype.ship_type,-1) = nvl(DeriveRateId_BL_Rec(idx).shiptype_id,-1);

			--PRB0054571 -- Included the below logic in same loop.
                IF DeriveRateId_BL_Rec(idx).cost_type_id=v_VAT_at_origin_air AND DeriveRateId_BL_Rec(idx).ship_mode_id = pkg_common_util.v_air_shipmode_3
                THEN
					--RFC-221 Checking any line item with no calculated cost at BL level vat at dest
					 EXECUTE IMMEDIATE
					 'SELECT COUNT(*)
					 FROM  t_inb_inv_bl_line_item line_items
					 WHERE line_items.invoice_no=:1
					 AND line_items.inv_id=:2
					 AND line_items.calculated_cost IS NULL
					AND line_items.cost_type_id <> :3
					 AND exists (SELECT 1 from t_inb_dest_ctry_costtype costtype, t_costtype Cost_shiptype,
								 xmltable((''"''    || REPLACE(costtype.cost_type, '','', ''","'')      || ''"'')) master_costtype
								 WHERE  costtype.dest_Country = substr(:6,1,2)
								 AND costtype.ship_type IS NULL
								 AND line_items.cost_type_id=TO_NUMBER(master_costtype.column_value)
								 AND Cost_shiptype.cost_type_id = TO_NUMBER(master_costtype.column_value)
								 AND Cost_shiptype.mot_id=3)'
					 INTO v_cal_cost_dest_null_bl
					 USING DeriveRateId_BL_Rec(idx).invoice_no,
						   DeriveRateId_BL_Rec(idx).inv_id,
						   v_VAT_at_dest_air,
						   v_dest_OA;

                    Update t_inb_inv_bl_line_item
                    Set calculated_cost=NULL
                     WHERE     cost_type_id = v_VAT_at_origin_AIR
                     AND bl_lne_itm_id = DeriveRateId_BL_Rec(idx).bl_lne_itm_id
                         AND inv_id = DeriveRateId_BL_Rec(idx).inv_id
                         AND invoice_no=DeriveRateId_BL_Rec(idx).invoice_no
                         AND active_status = pkg_common_util.v_y_status
                         AND inv_version=pkg_common_util.v_inb_inv_version_def;

                 IF v_valid_cntry = 0
                 THEN
                 --Updated to CN Auto Requested in case data is missing in master table
                 UPDATE t_inb_invoice
                     SET invoice_status= pkg_common_util.v_cn_auto_requested_status,
                     validation_notes = CASE WHEN INSTR(validation_notes,'4046 - Cost type not applicable for origin country '||substr(location_id_rec(DeriveRateId_BL_Rec(idx).origin_port_id),1,2))>0 THEN validation_notes
										ELSE LTRIM(validation_notes||'|'||'4046 - Cost type not applicable for origin country '||substr(location_id_rec(DeriveRateId_BL_Rec(idx).origin_port_id),1,2),'|') END
                     WHERE inv_id = DeriveRateId_BL_Rec(idx).inv_id
                         AND invoice_no=DeriveRateId_BL_Rec(idx).invoice_no
                         AND active_status = pkg_common_util.v_y_status
                         AND inv_version=pkg_common_util.v_inb_inv_version_def;

                 ELSE

                 IF (v_vat_costtype_BL = 0 )
                 THEN
                 --Updated to CN Auto Requested in case any on the VAT eligible cost type is not present at invoice level
                 UPDATE t_inb_invoice
                     SET invoice_status = pkg_common_util.v_cn_auto_requested_status,
                     validation_notes = CASE WHEN INSTR(validation_notes,'4046 - Cost type not applicable for dependent cost types')>0 THEN validation_notes
										ELSE LTRIM(validation_notes||'|'||'4046 - Cost type not applicable for dependent cost types','|') END
                     WHERE inv_id = DeriveRateId_BL_Rec(idx).inv_id
                         AND invoice_no=DeriveRateId_BL_Rec(idx).invoice_no
                         AND active_status = pkg_common_util.v_y_status
                         AND inv_version=pkg_common_util.v_inb_inv_version_def;
                 END IF;

                 IF (v_cal_cost_null_bl >0 )
                 THEN
                 --Updated to CN Auto Requested in case calculated cost is not found for any of the VAT eligible cost types
                  UPDATE t_inb_invoice
                     SET invoice_status = pkg_common_util.v_cn_auto_requested_status,
                     validation_notes = CASE WHEN INSTR(validation_notes,'4046 - One or more dependent cost types could not be calculated')>0 THEN validation_notes
										ELSE LTRIM(validation_notes||'|'||'4046 - One or more dependent cost types could not be calculated','|') END
                     WHERE inv_id = DeriveRateId_BL_Rec(idx).inv_id
                         AND invoice_no=DeriveRateId_BL_Rec(idx).invoice_no
                         AND active_status = pkg_common_util.v_y_status
                         AND inv_version=pkg_common_util.v_inb_inv_version_def;
                  END IF;

                IF  (v_valid_cntry <> 0
                       AND v_cal_cost_null_bl = 0
                       AND ((v_cal_cost_org_BL != 0) OR v_cal_cost_org_BL IS NOT NULL))
                THEN
                --Updating calculated cost of VAT at Origin as sum of VAT eligible cost types at BL and Container level
                UPDATE t_inb_inv_bl_line_item
                     SET  calculated_cost =  v_cal_cost_org_BL * calculated_rate /100
                     WHERE     cost_type_id = v_VAT_at_origin_air
                     AND bl_lne_itm_id = DeriveRateId_BL_Rec(idx).bl_lne_itm_id
                         AND inv_id = DeriveRateId_BL_Rec(idx).inv_id
                         AND invoice_no=DeriveRateId_BL_Rec(idx).invoice_no
                         AND active_status = pkg_common_util.v_y_status
                         AND inv_version=pkg_common_util.v_inb_inv_version_def;
                 END IF;
                END IF;
               END IF;
               ---------------------------------------------------------------------
               --RFC 221
                  IF DeriveRateId_BL_Rec(idx).cost_type_id=v_VAT_at_dest_air AND DeriveRateId_BL_Rec(idx).ship_mode_id = pkg_common_util.v_air_shipmode_3
                THEN
                DBMS_OUTPUT.put_line('vat at dest air cal loop');
                    Update t_inb_inv_bl_line_item
                    Set calculated_cost=NULL
                     WHERE     cost_type_id = v_VAT_at_dest_AIR
                     AND bl_lne_itm_id = DeriveRateId_BL_Rec(idx).bl_lne_itm_id
                         AND inv_id = DeriveRateId_BL_Rec(idx).inv_id
                         AND invoice_no=DeriveRateId_BL_Rec(idx).invoice_no
                         AND active_status = pkg_common_util.v_y_status
                         AND inv_version=pkg_common_util.v_inb_inv_version_def;

                 IF v_valid_dest_cntry = 0
                 THEN
                 --Updated to CN Auto Requested in case data is missing in master table
                 UPDATE t_inb_invoice
                     SET invoice_status= pkg_common_util.v_cn_auto_requested_status,
                     validation_notes = CASE WHEN INSTR(validation_notes,'4050 - Cost type not applicable for destination country '||substr(location_id_rec(DeriveRateId_BL_Rec(idx).dest_port_id),1,2))>0 THEN validation_notes
										ELSE LTRIM(validation_notes||'|'||'4050 - Cost type not applicable for destination country '||substr(location_id_rec(DeriveRateId_BL_Rec(idx).dest_port_id),1,2),'|') END
                     WHERE inv_id = DeriveRateId_BL_Rec(idx).inv_id
                         AND invoice_no=DeriveRateId_BL_Rec(idx).invoice_no
                         AND active_status = pkg_common_util.v_y_status
                         AND inv_version=pkg_common_util.v_inb_inv_version_def;

                 ELSE

                 IF (v_vat_dest_costtype_BL = 0 )
                 THEN
                 --Updated to CN Auto Requested in case any on the VAT eligible cost type is not present at invoice level
                 UPDATE t_inb_invoice
                     SET invoice_status = pkg_common_util.v_cn_auto_requested_status,
                     validation_notes = CASE WHEN INSTR(validation_notes,'4050 - Cost type not applicable for dependent cost types')>0 THEN validation_notes
										ELSE LTRIM(validation_notes||'|'||'4050 - Cost type not applicable for dependent cost types','|') END
                     WHERE inv_id = DeriveRateId_BL_Rec(idx).inv_id
                         AND invoice_no=DeriveRateId_BL_Rec(idx).invoice_no
                         AND active_status = pkg_common_util.v_y_status
                         AND inv_version=pkg_common_util.v_inb_inv_version_def;
                 END IF;

                 IF (v_cal_cost_dest_null_bl >0 )
                 THEN
                 --Updated to CN Auto Requested in case calculated cost is not found for any of the VAT eligible cost types
                  UPDATE t_inb_invoice
                     SET invoice_status = pkg_common_util.v_cn_auto_requested_status,
                     validation_notes = CASE WHEN INSTR(validation_notes,'4050 - One or more dependent cost types could not be calculated')>0 THEN validation_notes
										ELSE LTRIM(validation_notes||'|'||'4050 - One or more dependent cost types could not be calculated','|') END
                     WHERE inv_id = DeriveRateId_BL_Rec(idx).inv_id
                         AND invoice_no=DeriveRateId_BL_Rec(idx).invoice_no
                         AND active_status = pkg_common_util.v_y_status
                         AND inv_version=pkg_common_util.v_inb_inv_version_def;
                  END IF;
 DBMS_OUTPUT.put_line('v_valid_dest_cntry'||v_valid_dest_cntry||'v_cal_cost_dest_null_bl'||v_cal_cost_dest_null_bl||'v_cal_cost_dest_BL'||v_cal_cost_dest_BL);

                IF  (v_valid_dest_cntry <> 0
                       AND v_cal_cost_dest_null_bl = 0
                       AND ((v_cal_cost_dest_BL != 0) OR v_cal_cost_dest_BL IS NOT NULL))
                THEN
                --Updating calculated cost of VAT at Destination as sum of VAT eligible cost types at BL and Container level
               UPDATE t_inb_inv_bl_line_item
                     SET  calculated_cost =  v_cal_cost_dest_BL * calculated_rate /100
                     WHERE     cost_type_id = v_VAT_at_dest_air
                     AND bl_lne_itm_id = DeriveRateId_BL_Rec(idx).bl_lne_itm_id
                         AND inv_id = DeriveRateId_BL_Rec(idx).inv_id
                         AND invoice_no=DeriveRateId_BL_Rec(idx).invoice_no
                         AND active_status = pkg_common_util.v_y_status
                         AND inv_version=pkg_common_util.v_inb_inv_version_def;
                 END IF;
                END IF;
               END IF;
               --------------------------------------------------------------------
               END LOOP;


	FOR idx IN 1 .. DeriveRateId_BL_Rec.COUNT
	LOOP
    /* Delete Contents of RateError_Stmt Type variable */
		RateError_Stmt.DELETE;
		/* Identify record as error if RatesId or CalculatedCost is not identified */
		IF (DeriveRateId_BL_Rec(idx).rates_id IS NULL  OR DeriveRateId_BL_Rec(idx).Calculated_Cost IS NULL) THEN

			BEGIN
			IF (DeriveRateId_BL_Rec(idx).error_message IS NULL
				OR INSTR(DeriveRateId_BL_Rec(idx).error_message, gv_validity_period) >0
				OR INSTR(DeriveRateId_BL_Rec(idx).error_message, gv_lane_not_contracted) >0 )
			   AND DeriveRateId_BL_Rec(idx).ship_mode_id=1
				THEN

				/* Prepare Error statement for ShipType and CostType Combination */
                DBMS_OUTPUT.put_line('---> '||1);
			   pr_prepare_statement
			   (
					 p_shiptype_id             => DeriveRateId_BL_Rec(idx).shiptype_id,
					 p_cost_type_id            => DeriveRateId_BL_Rec(idx).cost_type_id,
					 p_carrier_id              => CASE WHEN DeriveRateId_BL_Rec(idx).shiptype_id = 6 AND DeriveRateId_BL_Rec(idx).cost_type_id = 31 THEN DeriveRateId_BL_Rec(idx).carrier_shpt --RFC 163
                                                     ELSE DeriveRateId_BL_Rec(idx).carrier_id END,
                     --DeriveRateId_BL_rec(idx).carrier_id,
					 p_shipment_date           => DeriveRateId_BL_Rec(idx).shipment_date,
					 p_origin_port_id          => DeriveRateId_BL_Rec(idx).origin_port_id,
					 p_dest_port_id            => DeriveRateId_BL_Rec(idx).dest_port_id,
					 p_final_dest_ctry_id      => DeriveRateId_BL_Rec(idx).final_dest_ctry_id,
					 p_origin_ctry_id          => DeriveRateId_BL_Rec(idx).origin_ctry_id,
					 p_dest_region_id          => DeriveRateId_BL_Rec(idx).dest_region_id,
					 p_factory_id              => DeriveRateId_BL_Rec(idx).factory_id,
					 p_mcc_hub_code            => DeriveRateId_BL_Rec(idx).mcc_hub_code,
					 p_mcc_hub_id              => DeriveRateId_BL_Rec(idx).mcc_hub_id,
					 p_oncarriage_trans_mode   => DeriveRateId_BL_Rec(idx).oncarriage_trans_mode,
					 p_inv_id				   => DeriveRateId_BL_Rec(idx).inv_id,
					 p_ship_mode_id			   => DeriveRateId_BL_Rec(idx).ship_mode_id
				);
				v_idx_check := RateError_Stmt.FIRST;
				v_idx_cmp_flg := 0;
				/* Checking if RateError Statement is available for ShipType , CostType combination*/
				IF (v_idx_check = DeriveRateId_BL_Rec(idx).shiptype_id || '#' || DeriveRateId_BL_Rec(idx).cost_type_id) THEN
					v_err_msg := CASE WHEN  INSTR(DeriveRateId_BL_Rec(idx).error_message,'volume')>0 THEN 'Volume is 0 for cost <'||cost_type_rec(DeriveRateId_BL_Rec(idx).cost_type_id)||'>'
                                   ELSE 'No rate found for ' || RateError_Stmt ( DeriveRateId_BL_Rec(idx).shiptype_id || '#' || DeriveRateId_BL_Rec(idx).cost_type_id) || ', shipmentDate <' || DeriveRateId_BL_Rec(idx).shipment_date || '>' END;
				ELSE
					/* Assigning default combination of rate fetch values to error message */
					v_err_msg := CASE WHEN INSTR(DeriveRateId_BL_Rec(idx).error_message,'volume')>0 THEN 'Volume is 0 for cost <'||cost_type_rec(DeriveRateId_BL_Rec(idx).cost_type_id)||'>'
                                    ELSE 'No rate found for ' || V_ErrorStmt || ', shipmentDate <' || DeriveRateId_BL_Rec(idx).shipment_date || '>' END;
				END IF;

				v_err_msg := CASE WHEN DeriveRateId_BL_Rec(idx).cost_type_id=31 AND DeriveRateId_BL_Rec(idx).shiptype_id=6 AND DeriveRateId_BL_Rec(idx).carrier_shpt IS NULL THEN 'Shipment Data not found' --RFC 163
                                  WHEN INSTR(DeriveRateId_BL_Rec(idx).error_message,'volume')>0 THEN 'Volume is 0 for cost <'||cost_type_rec(DeriveRateId_BL_Rec(idx).cost_type_id)||'>'
                                  ELSE v_err_msg || CASE WHEN INSTR(DeriveRateId_BL_Rec(idx).error_message, gv_validity_period) >0 THEN ' - ' ||gv_validity_period
											   WHEN INSTR(DeriveRateId_BL_Rec(idx).error_message, gv_lane_not_contracted) >0 THEN ' - '||gv_lane_not_contracted  END
                             END;
                    DBMS_OUTPUT.PUT_LINE('1. v_err_msg : '||v_err_msg);
			ELSE
				--137
				 v_err_msg:=CASE WHEN DeriveRateId_BL_Rec(idx).error_message=gv_no_cal_logic THEN DeriveRateId_BL_Rec(idx).error_message
                                 WHEN INSTR(DeriveRateId_BL_Rec(idx).error_message,'volume')>0 THEN 'Volume is 0 for cost <'||cost_type_rec(DeriveRateId_BL_Rec(idx).cost_type_id)||'>'
                                 WHEN INSTR(DeriveRateId_BL_Rec(idx).error_message,'Shipment Data')>0 THEN 'Shipment Data not found'
                                 ELSE 'No rate found for '||DeriveRateId_BL_Rec(idx).error_message END;
                 DBMS_OUTPUT.PUT_LINE('2. v_err_msg : '||v_err_msg);
			END IF;

				UPDATE 	t_inb_inv_bl_line_item
				SET 	error_status = pkg_common_util.v_y_status,
						error_message = DECODE (error_message,NULL , v_err_msg ,
						error_message || '|' || v_err_msg)
				WHERE 	bl_lne_itm_id = DeriveRateId_BL_Rec(idx).bl_lne_itm_id;

			EXCEPTION
				WHEN OTHERS THEN
				 --log record into t_fia_error_log table for the failure records
				 pkg_common_util.pr_error_log
				 (
					p_event_id        => v_event_id,
					p_invoice_no      => DeriveRateId_BL_Rec (idx).invoice_no,
					p_carrier_id      => DeriveRateId_BL_Rec (idx).carrier_id,
					p_error_type      => pkg_common_util.v_technical_error,
					p_error_process   => pkg_common_util.v_inb_inv_verf_error_process,
					p_log_level       => pkg_common_util.v_error_5,
					p_log_message     => SUBSTR ( SQLERRM || ' , ' || DBMS_UTILITY.FORMAT_ERROR_BACKTRACE (),  0,300),
					p_created_by      => v_interface_name
				);
			END;
		END IF;
		--<<WAVE2 Requirement >>----
		lv_calculated_tax_amount	:=NULL;
		lv_tolerance_value			:=NULL;
		lv_tolerance_check			:=NULL;
		lv_tolerance_message		:=NULL;
		IF DeriveRateId_BL_Rec(idx).Calculated_Cost IS NOT NULL THEN
			IF DeriveRateId_BL_Rec (idx).tax_level = 'I' THEN
				--If there is difference between invoiced cost with calculated amount then only check tolerance logic
				IF DeriveRateId_BL_Rec(idx).Calculated_Cost<>DeriveRateId_BL_Rec(idx).invoiced_cost THEN
					--Tolerance Check with Calculated cost and invoiced cost
					lv_tolerance_check:=pkg_inb_inv_matching.fn_tolerance_check
										(
											pi_actual_inv_cost				=> DeriveRateId_BL_Rec(idx).invoiced_cost,
											pi_calculated_inv_cost			=> DeriveRateId_BL_Rec(idx).Calculated_Cost,
											pi_shiptype_id					=> NVL(DeriveRateId_BL_Rec(idx).shiptype_id,pkg_common_util.v_not_applicable_shiptype),
											pi_carrier_id					=> DeriveRateId_BL_Rec(idx).carrier_id,
											pi_currency_id					=> DeriveRateId_BL_Rec(idx).currency_id,
											po_tolerance_val				=> lv_tolerance_value
										);

					IF lv_tolerance_check = 1 THEN
						lv_tolerance_message:='The Net amount <'||DeriveRateId_BL_Rec(idx).invoiced_cost||'> is not correct with Cost type<'||cost_type_rec_comb(DeriveRateId_Cont_Rec(idx).cost_type_id)||'>';
					END IF;
				END IF;
				--((Fetched tax percentage /100)*calculated cost)+calculated_cost
				lv_calculated_tax_amount:=((DeriveRateId_BL_Rec(idx).calculated_tax_per/100)*DeriveRateId_BL_Rec(idx).Calculated_Cost)+DeriveRateId_BL_Rec(idx).Calculated_Cost;

				IF lv_calculated_tax_amount<>DeriveRateId_BL_Rec(idx).net_amount_include_tax THEN
					--Tolerance Check with net amount with tax and calculated tax amount
					--Tolerance Check net amount with tax and calculated tax amount based on calculated cost...
					lv_tolerance_check:=pkg_inb_inv_matching.fn_tolerance_check
										(
											pi_actual_inv_cost				=> lv_calculated_tax_amount,
											pi_calculated_inv_cost			=> DeriveRateId_BL_Rec(idx).net_amount_include_tax,
											pi_shiptype_id					=> NVL(DeriveRateId_BL_Rec(idx).shiptype_id,pkg_common_util.v_not_applicable_shiptype),
											pi_carrier_id					=> DeriveRateId_BL_Rec(idx).carrier_id,
											pi_currency_id					=> DeriveRateId_BL_Rec(idx).currency_id,
											po_tolerance_val				=> lv_tolerance_value
										);

					IF lv_tolerance_check = 1 THEN
						lv_tolerance_message:=lv_tolerance_message||'|'||'Total VAT Amount<'||DeriveRateId_BL_Rec(idx).net_amount_include_tax||'> is incorrect';
					END IF;
				END IF;

			UPDATE t_inb_inv_bl_line_item
				SET error_status = CASE WHEN lv_tolerance_message IS NOT NULL THEN pkg_common_util.v_y_status ELSE error_status END,
					error_message = error_message||'|'||lv_tolerance_message,
					calculated_total_vat_amount = lv_calculated_tax_amount
				WHERE bl_lne_itm_id = DeriveRateId_BL_Rec(idx).bl_lne_itm_id;

				IF lv_tolerance_message IS NOT NULL THEN
					UPDATE t_inb_invoice
					SET    error_message = error_message||'|'||'Tax Validation or Tax Calculation Process is failed',
						   error_status  =  pkg_common_util.v_y_status
					WHERE  inv_id = DeriveRateId_BL_Rec(idx).inv_id
						   AND INSTR(error_message,'Tax Validation or Tax Calculation Process is failed')=0;
				END IF;

			END IF;
		END IF;

				--<<WAVE2 Requirement >>----	Cost type level
				--For Brazil country and cost type id 13 has exchange is not with in tolerance
				IF DeriveRateId_BL_Rec(idx).final_dest_ctry_Id = pkg_common_util.g_china_cntry_id OR (DeriveRateId_BL_Rec(idx).final_dest_ctry_Id = pkg_common_util.g_brazil_cntry_id AND DeriveRateId_BL_Rec(idx).cost_type_id IN (13,pkg_common_util.g_iof_costtype_id)) THEN

					UPDATE t_inb_invoice inv
					SET    error_message = error_message||'|'||'Exchange Rate is not valid for <BR> Country',
						   error_status  =  pkg_common_util.v_y_status
					WHERE  inv_id = DeriveRateId_BL_Rec(idx).inv_id
						   AND EXISTS (SELECT 1 FROM t_inb_inv_bl_line_item cont
										WHERE INSTR(error_message,'Exchange Rate  <')>0 AND cont.cost_type_id=13 AND cont.inv_id = inv.inv_id )
						   AND inv.final_dest_ctry_Id = pkg_common_util.g_brazil_cntry_id;
					COMMIT;
  --commenting the below update statement to exclude the exchage rate logic for china








			--<<WAVE2 Requirement >>----
			--Tolerance Logic with invoice cost and calculated cost
			IF DeriveRateId_BL_Rec(idx).calculated_cost IS NOT NULL THEN
					lv_tolerance_check:=pkg_inb_inv_matching.fn_tolerance_check
										(
											pi_actual_inv_cost				=> DeriveRateId_BL_Rec(idx).invoiced_cost,
											pi_calculated_inv_cost			=> DeriveRateId_BL_Rec(idx).calculated_cost,
											pi_shiptype_id					=> NVL(DeriveRateId_BL_Rec(idx).shiptype_id,pkg_common_util.v_not_applicable_shiptype),
											pi_carrier_id					=> DeriveRateId_BL_Rec(idx).carrier_id,
											pi_currency_id					=> DeriveRateId_BL_Rec(idx).currency_id,
											po_tolerance_val				=> lv_tolerance_value
										);
					IF lv_tolerance_check = 1 THEN
						lv_tolerance_message:=lv_tolerance_message||'|'||'The Calculated Amount <'||DeriveRateId_BL_Rec(idx).calculated_cost||'> is not identical to the shared Local Currency Amount <'||DeriveRateId_BL_Rec(idx).invoiced_cost||'>';
					END IF;

					IF lv_tolerance_check IS NOT NULL THEN
						UPDATE t_inb_inv_bl_line_item
						SET error_status = CASE WHEN lv_tolerance_message IS NOT NULL THEN pkg_common_util.v_y_status ELSE error_status END,
							error_message = error_message||'|'||lv_tolerance_message,
							calculated_total_vat_amount = lv_calculated_tax_amount
						WHERE bl_lne_itm_id = DeriveRateId_BL_Rec(idx).bl_lne_itm_id;

						IF lv_tolerance_message IS NOT NULL THEN
							UPDATE t_inb_invoice
							SET    error_message = error_message||'|'||'The Calculated Amount is not identical to Shared Local Currency Amount',
								   error_status  = pkg_common_util.v_y_status
							WHERE  inv_id = DeriveRateId_BL_Rec(idx).inv_id
								   AND INSTR(error_message,'The Calculated Amount is not identical to Shared Local Currency Amount')=0;
						END IF;
					END IF;
			END IF;

			--IOF Cost type checking ...
			lv_of_cost_amount		:=NULL;
			lv_iof_cost_amount_on_of:=NULL;
			lv_tolerance_check		:=NULL;
			IF DeriveRateId_BL_Rec(idx).cost_type_id = pkg_common_util.g_iof_costtype_id THEN
				BEGIN
					SELECT invoiced_exchange_net_amount INTO lv_of_cost_amount
					FROM   t_inb_inv_bl_line_item
					WHERE  inv_id = DeriveRateId_BL_Rec(idx).inv_id
						   AND cost_type_id = 13
						   AND bl_no = DeriveRateId_BL_Rec(idx).bl_no;

					lv_iof_cost_amount_on_of:=	ROUND((lv_of_cost_amount*pkg_common_util.g_iof_vat_percentage)/100 ,2);

					lv_tolerance_check:=pkg_inb_inv_matching.fn_tolerance_check
										(
											pi_actual_inv_cost				=> lv_iof_cost_amount_on_of,
											pi_calculated_inv_cost			=> ROUND(DeriveRateId_BL_Rec(idx).invoiced_cost/DeriveRateId_BL_Rec(idx).exchange_rate,2),
											pi_shiptype_id					=> NVL(DeriveRateId_BL_Rec(idx).shiptype_id,pkg_common_util.v_not_applicable_shiptype),
											pi_carrier_id					=> DeriveRateId_BL_Rec(idx).carrier_id,
											pi_currency_id					=> DeriveRateId_BL_Rec(idx).currency_id,
											po_tolerance_val				=> lv_tolerance_value
										);

					IF lv_tolerance_check = 1 THEN
						lv_tolerance_message:='The Net Amount <'||DeriveRateId_BL_Rec(idx).invoiced_cost||'> is incorrect for cost type <IOF>';
					END IF;


					UPDATE t_inb_inv_bl_line_item
					SET error_status = CASE WHEN lv_tolerance_message IS NOT NULL THEN pkg_common_util.v_y_status ELSE error_status END,
						error_message = error_message||'|'||lv_tolerance_message,
						calculated_cost = ROUND(lv_iof_cost_amount_on_of*DeriveRateId_BL_Rec(idx).exchange_rate,2)
					WHERE bl_lne_itm_id = DeriveRateId_BL_Rec(idx).bl_lne_itm_id;

					IF lv_tolerance_message IS NOT NULL THEN
						UPDATE t_inb_invoice
						SET    error_message = error_message||'|'||lv_tolerance_message,
							   error_status  = pkg_common_util.v_y_status
						WHERE  inv_id = DeriveRateId_BL_Rec(idx).inv_id;

					END IF;

				EXCEPTION
					WHEN OTHERS THEN
						NULL;
				END;
			END IF;
		END IF;
	  COMMIT;
	END LOOP;

	/* Fetching Invoice SO Line items for the invoices having met the below criteria
	   1) Status as Cost Calculation Started
	   2) Invoice Credit Note Indicator as Invoice
	   3) Invoice Status is Null or Invoice is not disputed
	   4) Line item having CostTypeEligibility Set to 1
	  Sends the data fetched to Pipeline function  */
	SELECT  inv_id,
			invoice_no,
			bl_lne_itm_id,
			bl_no,
			incoterm_id,
			shiptype_id,
			carrier_id,
			cost_type_id,
			currency_id,
			ship_mode_id,
			final_dest_ctry_id,
			origin_ctry_id,
			dest_port_id,
			origin_port_id,
			factory_id,
			shipment_date,
			oncarriage_trans_mode,
			split_ratio,
			chargeable_days,
			qty,
			error_status,
			status,
			active_status,
			container_type,
			dest_region_id,
			mcc_hub_code,
			mcc_hub_id,
			rates_id,
			rate_qualifier,
			calculated_cost,
			calculated_rate,
			process_status,
			is_material_country,
			tax_level,
			calculated_tax_per,
			invoiced_cost,
			net_amount_include_tax,
			dest_ctry_id,
			exchange_rate,
			invoiced_exchange_net_amount,
			volume,
			chargable_weight,
			actual_weight,
			trans_final_dest_city,
			ata_flag,
			error_message,
            carrier_shpt,
            shiptype_id_line,
			service_level_id
			BULK COLLECT INTO DeriveRateId_SO_Rec
		FROM
		TABLE(pipeline_rate_derive_bl
			 (
			   CURSOR(
					  SELECT /*+ PARALLEL(so_item, 4) */
						   so_item.inv_id,
						   so_item.invoice_no,
						   so_lne_itm_id,
						   bl_no,
						   incoterm_id,
						   inv.shiptype_id,
						   so_item.carrier_id,
						   cost_type_id,
						   so_item.currency_id,
						   ship_mode_id,
						   final_dest_ctry_id,
						   so.origin_ctry_id,
						   so.destination_port_id 	trans_dest_port_id,
						   so.origin_port_id 	trans_origin_port_id,
						   factory_id,
						   NVL(shipment_date,so.fcr_date) shipment_date, --As per PRB0046305
						   NULL oncarriage_trans_mode,
						   split_ratio,
						   chargeable_days,
						   so_item.qty,
						   so_item.error_status,
						   so_item.status,
						   so_item.active_status,
						   NULL container_type       ,
						   NULL dest_region_id  ,
						   NULL mcc_hub_code    ,
						   inv.mcc_hub_id mcc_hub_id,
						   NULL rates_id        ,
						   NULL rate_qualifier  ,
						   NULL calculated_cost ,
						   NULL calculated_rate   ,
						   NULL process_status  ,
						   inv.is_material_country,--<<WAVE2 Requirement >>----
						   inv.tax_level,
						   so_item.calculated_tax_per,
						   so_item.invoiced_cost,
						   so_item.net_amount_include_tax,
						   inv.dest_ctry_id,
						   inv.exchange_rate,
						   NULL invoiced_exchange_net_amount,
						   --Phase II
						   so_item.volume,
						   so_item.chargeable_weight chargable_weight,
						   so_item.actual_weight actual_weight,
						   inv.trans_final_dest_city_id trans_final_dest_city,
						   so_item.ata_flag,
						   NULL error_message,
                           NULL carrier_shpt, --RFC 163
                           so_item.shiptype_id,
						   inv.service_level_id
					  FROM t_inb_inv_so_line_item so_item,
						   t_inb_inv_so so,
						   t_inb_invoice inv
					 WHERE     so_item.inv_id = inv.inv_id
						   AND so.inv_id = inv.inv_id
						   AND so.inv_so_id = so_item.inv_so_id
						   AND so.active_status = pkg_common_util.v_y_status
						   AND inv.status = pkg_common_util.v_inb_inv_cost_calc_start
						   AND inv.active_status = pkg_common_util.v_y_status
						   --AND bl_item.cost_type_eligibility = pkg_common_util.v_eligible
						   AND inv.inv_credit_note_indicator = pkg_common_util.v_inv_indicator
						   AND (   inv.invoice_status IS NULL  OR inv.invoice_status <> pkg_common_util.v_invoice_disputed)
						   AND inv.inv_version = pkg_common_util.v_inb_inv_version_def
						   AND inv.job_id = p_job_id
						   --PRB0053005 Excluding the invoices which are not having PDF from revalidation
						   AND invoice_file_name IS NOT NULL AND invoice_file_path IS NOT NULL
					)
				)
			) ;

	FORALL idx IN  1 .. DeriveRateId_SO_Rec.COUNT SAVE EXCEPTIONS
	UPDATE 	t_inb_inv_so_line_item
	SET    	rates_id = DeriveRateId_SO_Rec(idx).rates_id ,
			rate_qualifier = DeriveRateId_SO_Rec(idx).rate_qualifier ,
			calculated_rate = DeriveRateId_SO_Rec(idx).calculated_rate,
			calculated_cost = DeriveRateId_SO_Rec(idx).calculated_cost
	WHERE   so_lne_itm_id = DeriveRateId_SO_Rec(idx).bl_lne_itm_id
			AND inv_id = DeriveRateId_SO_Rec(idx).inv_id
			AND active_status = pkg_common_util.v_y_status;

	FOR idx IN 1 .. DeriveRateId_SO_Rec.COUNT
	LOOP
		/* Delete Contents of RateError_Stmt Type variable */
		RateError_Stmt.DELETE;
		/* Identify record as error if RatesId or CalculatedCost is not identified */
		IF (DeriveRateId_SO_Rec(idx).rates_id IS NULL  OR DeriveRateId_SO_Rec(idx).Calculated_Cost IS NULL) THEN
			BEGIN
			IF DeriveRateId_SO_Rec(idx).error_message IS NULL THEN
				/* Prepare Error statement for ShipType and CostType Combination */
                DBMS_OUTPUT.put_line('---> '||2);
			   pr_prepare_statement
			   (
					 p_shiptype_id             => DeriveRateId_SO_Rec(idx).shiptype_id,
					 p_cost_type_id            => DeriveRateId_SO_Rec(idx).cost_type_id,
					 p_carrier_id              => DeriveRateId_SO_Rec(idx).carrier_id,
					 p_shipment_date           => DeriveRateId_SO_Rec(idx).shipment_date,
					 p_origin_port_id          => DeriveRateId_SO_Rec(idx).origin_port_id,
					 p_dest_port_id            => DeriveRateId_SO_Rec(idx).dest_port_id,
					 p_final_dest_ctry_id      => DeriveRateId_SO_Rec(idx).final_dest_ctry_id,
					 p_origin_ctry_id          => DeriveRateId_SO_Rec(idx).origin_ctry_id,
					 p_dest_region_id          => DeriveRateId_SO_Rec(idx).dest_region_id,
					 p_factory_id              => DeriveRateId_SO_Rec(idx).factory_id,
					 p_mcc_hub_code            => DeriveRateId_SO_Rec(idx).mcc_hub_code,
					 p_mcc_hub_id              => DeriveRateId_SO_Rec(idx).mcc_hub_id,
					 p_oncarriage_trans_mode   => DeriveRateId_SO_Rec(idx).oncarriage_trans_mode,
					 p_inv_id				   => DeriveRateId_SO_Rec(idx).inv_id,
					 p_ship_mode_id			   => DeriveRateId_SO_Rec(idx).ship_mode_id
				);
				v_idx_check := RateError_Stmt.FIRST;
				v_idx_cmp_flg := 0;
				/* Checking if RateError Statement is available for ShipType , CostType combination*/
				IF (v_idx_check = DeriveRateId_SO_Rec(idx).shiptype_id || '#' || DeriveRateId_SO_Rec(idx).cost_type_id) THEN
					v_err_msg := CASE WHEN INSTR(DeriveRateId_SO_Rec(idx).error_message,'volume')>0 THEN 'Volume is 0 for cost <'||cost_type_rec(DeriveRateId_SO_Rec(idx).cost_type_id)||'>'
                     ELSE 'No rate found for ' || RateError_Stmt ( DeriveRateId_SO_Rec(idx).shiptype_id || '#' || DeriveRateId_SO_Rec(idx).cost_type_id) || ', shipmentDate <' || DeriveRateId_SO_Rec(idx).shipment_date || '>' END;

				ELSE
					/* Assigning default combination of rate fetch values to error message */
                     v_err_msg := CASE WHEN INSTR(DeriveRateId_SO_Rec(idx).error_message,'volume')>0 THEN 'Volume is 0 for cost <'||cost_type_rec(DeriveRateId_SO_Rec(idx).cost_type_id)||'>'
                     ELSE 'No rate found for ' || V_ErrorStmt || ', shipmentDate <' || DeriveRateId_SO_Rec(idx).shipment_date || '>' END;

				END IF;
			ELSE
				--CR 137
				 v_err_msg:=CASE WHEN DeriveRateId_SO_Rec(idx).error_message=gv_no_cal_logic THEN DeriveRateId_SO_Rec(idx).error_message
                                 WHEN INSTR(DeriveRateId_SO_Rec(idx).error_message,'volume')>0 THEN 'Volume is 0 for cost <'||cost_type_rec(DeriveRateId_SO_Rec(idx).cost_type_id)||'>'
                                 ELSE 'No rate found for '||DeriveRateId_SO_Rec(idx).error_message END;
			END IF;
				UPDATE 	t_inb_inv_so_line_item
				SET 	error_status = pkg_common_util.v_y_status,
						error_message = DECODE (error_message,NULL , v_err_msg ,
						error_message || '|' || v_err_msg)
				WHERE 	so_lne_itm_id = DeriveRateId_SO_Rec(idx).bl_lne_itm_id;

			EXCEPTION
				WHEN OTHERS THEN
				 --log record into t_fia_error_log table for the failure records
				 pkg_common_util.pr_error_log
				 (
					p_event_id        => v_event_id,
					p_invoice_no      => DeriveRateId_SO_Rec (idx).invoice_no,
					p_carrier_id      => DeriveRateId_SO_Rec (idx).carrier_id,
					p_error_type      => pkg_common_util.v_technical_error,
					p_error_process   => pkg_common_util.v_inb_inv_verf_error_process,
					p_log_level       => pkg_common_util.v_error_5,
					p_log_message     => SUBSTR ( SQLERRM || ' , ' || DBMS_UTILITY.FORMAT_ERROR_BACKTRACE (),  0,300),
					p_created_by      => v_interface_name
				);
			END;
		END IF;
	  COMMIT;
	END LOOP;

	/* Fetch Container Line items for the invoices having met the below criteria
	1) Status as Cost Calculation Started
	2) Invoice Credit Note Indicator as Invoice
	3) Invoice Status is Null or Invoice is not disputed
	4) Line item having CostTypeEligibility Set to 1
	Sends the data fetched to Pipeline function  */

BEGIN
	SELECT   inv_id    ,
			invoice_no    ,
			cont_lne_itm_id    ,
			inv_cont_id    ,
			container_no   ,
			incoterm_id    ,
			shiptype_id    ,
			carrier_id     ,
			cost_type_id    ,
			currency_id    ,
			ship_mode_id    ,
			final_dest_ctry_id    ,
			origin_ctry_id    ,
			dest_port_id    ,
			origin_port_id    ,
			factory_id    ,
			shipment_date    ,
			oncarriage_trans_mode    ,
			split_ratio    ,
			chargeable_days    ,
			error_status    ,
			status    ,
			active_status    ,
			container_type    ,
			dest_region_id,
			mcc_hub_code    ,
			mcc_hub_id    ,
			rates_id        ,
			rate_qualifier    ,
			calculated_cost   ,
			calculated_rate   ,
			Process_status ,
			is_material_country,
			tax_level,
			calculated_tax_per,
			invoiced_cost,
			net_amount_include_tax,
			dest_ctry_id,
			exchange_rate,
			invoiced_exchange_net_amount,
			volume,
			chargable_weight,
			actual_weight,
			trans_final_dest_city,
			ata_flag,
			error_message,
            carrier_shpt,
            shiptype_id_line,
			service_level_id,
            dest_railramp_port_id
			BULK COLLECT INTO DeriveRateId_Cont_Rec
		FROM
		TABLE
		(
			pipeline_rate_derive_cont
			 (
				CURSOR(SELECT
					   inv.inv_id,
					   inv.invoice_no,
					   cont_lne_itm_id,
					   cont_item.inv_cont_id,
					   container_no,
					   incoterm_id,
					   inv.shiptype_id,
					   cont_item.carrier_id,
					   cont_item.cost_type_id,
					   cont_item.currency_id,
					   ship_mode_id,
					   final_dest_ctry_id,
					   origin_ctry_id,
					   trans_dest_port_id,
					   trans_origin_port_id,
					   factory_id,
					   shipment_date,
					   oncarriage_trans_mode,
					   split_ratio,
					   chargeable_days,
					   cont_item.error_status,
					   cont_item.status,
					   cont_item.active_status,
					   NULL container_type       ,
					   NULL dest_region_id  ,
					   NULL mcc_hub_code    ,
					   inv.mcc_hub_id mcc_hub_id      ,
					   NULL rates_id        ,
					   NULL rate_qualifier  ,
					   NULL calculated_cost ,
					   NULL calculated_rate   ,
					   NULL process_status ,
					   inv.is_material_country,--<<WAVE2 Requirement >>----
					   inv.tax_level,
					   cont_item.calculated_tax_per,
					   cont_item.invoiced_cost,
					   cont_item.net_amount_include_tax,
					   inv.dest_ctry_id,
					   inv.exchange_rate,
					   NULL invoiced_exchange_net_amount,
					   --Phase II
						NULL volume					,
						NULL chargable_weight		,
						NULL actual_weight			,
						inv.trans_final_dest_city_id trans_final_dest_city,
						NULL ata_flag,
						NULL error_message,
                        --PRB0057490 Restricting the carrier shipment calculation for OTHC and BL only
                        CASE WHEN cont_item.cost_type_id in (2)  and cont_item.service_type IN ('CY/CY')
						THEN (select  distinct shpt.carrier_id from t_inb_inv_po inv_po, t_inb_po po, t_inb_shipment shpt
                                    where inv.invoice_no =inv_po.invoice_no
                                    and (FN_BL_NO_CHECK(po.bl_no,inv.master_bl_no,shpt.CARRIER_ID,shpt.FORWARDER_ID,inv.CARRIER_ID)=0)
                                    and po.container_no = cont_item.container_no
                                    and inv_po.po_no = po.po_no
                                    and po.shipment_id = shpt.shipment_id
                                    and shpt.active_status='Y')
									WHEN cont_item.cost_type_id in (2) and cont_item.service_type IN ('CFS/CY','CFS/CFS')
						THEN (select  distinct inv_po.carrier_id from t_inb_inv_po inv_po, t_inb_po po, t_inb_shipment shpt
                                    where inv.invoice_no =inv_po.invoice_no
                                    and (FN_BL_NO_CHECK(po.bl_no,inv.master_bl_no,shpt.CARRIER_ID,shpt.FORWARDER_ID,inv.CARRIER_ID)=0)
                                    and po.container_no = cont_item.container_no
                                    and inv_po.po_no = po.po_no
                                    and po.shipment_id = shpt.shipment_id
                                    and shpt.active_status='Y')
									WHEN cont_item.cost_type_id in (31) --and cont.service_type='CY/CY'
						THEN (select  distinct shpt.carrier_id from t_inb_inv_po inv_po, t_inb_po po, t_inb_shipment shpt
                                    where inv.invoice_no =inv_po.invoice_no
                                    and (FN_BL_NO_CHECK(po.bl_no,inv.master_bl_no,shpt.CARRIER_ID,shpt.FORWARDER_ID,inv.CARRIER_ID)=0)
                                    and po.container_no = cont_item.container_no
                                    and inv_po.po_no = po.po_no
                                    and po.shipment_id = shpt.shipment_id
                                    and shpt.active_status='Y')
                        ELSE NULL END carrier_shpt, --RFC 163
                        cont_item.shiptype_id ,
						inv.service_level_id,
                        inv.dest_railramp_port_id
				FROM 	t_inb_inv_cont_line_item cont_item,
						t_inb_invoice inv
				WHERE   cont_item.inv_id = inv.inv_id
					AND inv.status = pkg_common_util.v_inb_inv_cost_calc_start
					AND inv.active_status = pkg_common_util.v_y_status
					AND cont_item.cost_type_eligibility = pkg_common_util.v_eligible
					AND inv.inv_credit_note_indicator = pkg_common_util.v_inv_indicator
					AND (   inv.invoice_status IS NULL 	OR inv.invoice_status <> pkg_common_util.v_invoice_disputed)
					AND inv.inv_version = pkg_common_util.v_inb_inv_version_def
					AND inv.job_id = p_job_id
					--PRB0053005 Excluding the invoices which are not having PDF from revalidation
					AND invoice_file_name IS NOT NULL AND invoice_file_path IS NOT NULL
				)
			)
		);

        FOR idx IN 1 .. DeriveRateId_Cont_Rec.COUNT LOOP
          DBMS_OUTPUT.PUT_LINE('3352 :::c '||DeriveRateId_Cont_Rec(idx).cost_type_id||','||DeriveRateId_Cont_Rec(idx).invoice_no||' -- rates_id -- '||DeriveRateId_Cont_Rec(idx).rates_id||' -- rate_qualifier -- '||DeriveRateId_Cont_Rec(idx).rate_qualifier||'cost'||DeriveRateId_Cont_Rec(idx).calculated_cost);
          DBMS_OUTPUT.PUT_LINE('3352 :::d '||DeriveRateId_Cont_Rec(idx).shiptype_id_line||','||DeriveRateId_Cont_Rec(idx).service_level_id);
        END LOOP;

    EXCEPTION WHEN OTHERS THEN
                    pkg_common_util.pr_error_log
				 (
					p_event_id        => v_event_id,
					p_error_type      => pkg_common_util.v_technical_error,
					p_error_process   => pkg_common_util.v_inb_inv_verf_error_process,
					p_log_level       => pkg_common_util.v_error_5,
					p_log_message     => SUBSTR ( SQLERRM || ' , ' || DBMS_UTILITY.FORMAT_ERROR_BACKTRACE (),  0,300),
					p_created_by      => v_interface_name
				);
    END;
           --Deriving RateId ,UniType and Cost for individual BL Line Items
		   --For Brazil country and cost type OF value should we in BRAZIL Country i.e multiple what ever value getting from USD from Rates with Exchange values.
		   /*
			 -- For Brazil country checking Exchange rate tolerance, if not dont populate rates ....
		   */
   --<<WAVE2 Requirement >>----
	FORALL idx IN 1 .. DeriveRateId_Cont_Rec.COUNT
	UPDATE t_inb_inv_cont_line_item
	 SET     rates_id 						= DeriveRateId_Cont_Rec(idx).rates_id ,
			 rate_qualifier 				= DeriveRateId_Cont_Rec(idx).rate_qualifier,
			 calculated_rate 				= DeriveRateId_Cont_Rec(idx).calculated_rate,
			 calculated_cost 				= CASE WHEN	DeriveRateId_Cont_Rec(idx).final_dest_ctry_Id = pkg_common_util.g_brazil_cntry_id
														AND DeriveRateId_Cont_Rec(idx).cost_type_id = 13
												   THEN NVL2(DeriveRateId_Cont_Rec(idx).invoiced_exchange_net_amount,DeriveRateId_Cont_Rec(idx).calculated_cost*DeriveRateId_Cont_Rec(idx).exchange_rate,NULL)
												  WHEN	DeriveRateId_Cont_Rec(idx).final_dest_ctry_Id = pkg_common_util.g_china_cntry_id
												  -- THEN NVL2(DeriveRateId_Cont_Rec(idx).invoiced_exchange_net_amount,DeriveRateId_Cont_Rec(idx).calculated_cost*DeriveRateId_Cont_Rec(idx).exchange_rate,NULL)
												THEN NVL2(DeriveRateId_Cont_Rec(idx).invoiced_exchange_net_amount,DeriveRateId_Cont_Rec(idx).calculated_cost,NULL)
												   ELSE DeriveRateId_Cont_Rec(idx).calculated_cost END,
			 local_exchange_currency_id 	= CASE WHEN DeriveRateId_Cont_Rec(idx).final_dest_ctry_Id = pkg_common_util.g_brazil_cntry_id
														AND DeriveRateId_Cont_Rec(idx).cost_type_id = 13
														AND DeriveRateId_Cont_Rec(idx).invoiced_exchange_net_amount IS NOT NULL
													THEN 2
												WHEN DeriveRateId_Cont_Rec(idx).final_dest_ctry_Id = pkg_common_util.g_china_cntry_id
													 AND DeriveRateId_Cont_Rec(idx).invoiced_exchange_net_amount IS NOT NULL
													THEN 2
													END,
			 calculated_exchange_net_amount = CASE WHEN DeriveRateId_Cont_Rec(idx).final_dest_ctry_Id = pkg_common_util.g_brazil_cntry_id
														AND DeriveRateId_Cont_Rec(idx).cost_type_id = 13
														AND DeriveRateId_Cont_Rec(idx).invoiced_exchange_net_amount IS NOT NULL
													THEN DeriveRateId_Cont_Rec(idx).calculated_cost
													WHEN DeriveRateId_Cont_Rec(idx).final_dest_ctry_Id = pkg_common_util.g_china_cntry_id
														AND DeriveRateId_Cont_Rec(idx).invoiced_exchange_net_amount IS NOT NULL
													THEN DeriveRateId_Cont_Rec(idx).calculated_cost
													END,
			 invoiced_exchange_net_amount  = DeriveRateId_Cont_Rec(idx).invoiced_exchange_net_amount,
			 error_message 				   = CASE WHEN DeriveRateId_Cont_Rec(idx).final_dest_ctry_Id = pkg_common_util.g_brazil_cntry_id
														AND DeriveRateId_Cont_Rec(idx).cost_type_id = 13 AND DeriveRateId_Cont_Rec(idx).invoiced_exchange_net_amount IS NULL
													THEN error_message||'|'||'Exchange Rate  <'||DeriveRateId_Cont_Rec(idx).exchange_rate||'> is not valid for this country <BR>'
												--	WHEN DeriveRateId_Cont_Rec(idx).final_dest_ctry_Id = pkg_common_util.g_china_cntry_id
												--		AND DeriveRateId_Cont_Rec(idx).invoiced_exchange_net_amount IS NULL
												--	THEN error_message||'|'||'Exchange Rate  <'||DeriveRateId_Cont_Rec(idx).exchange_rate||'> is not valid for this country <CN>'
													WHEN INSTR(DeriveRateId_Cont_Rec(idx).error_message,'Already invoiced with invoices:')>0
													THEN error_message || '|'||DeriveRateId_Cont_Rec(idx).error_message
													ELSE error_message
													END,
			error_status  =  CASE WHEN DeriveRateId_Cont_Rec(idx).final_dest_ctry_Id = pkg_common_util.g_brazil_cntry_id
														AND DeriveRateId_Cont_Rec(idx).cost_type_id = 13
														AND DeriveRateId_Cont_Rec(idx).invoiced_exchange_net_amount IS NULL
													THEN pkg_common_util.v_y_status
								WHEN DeriveRateId_Cont_Rec(idx).final_dest_ctry_Id = pkg_common_util.g_china_cntry_id
														AND DeriveRateId_Cont_Rec(idx).invoiced_exchange_net_amount IS NULL
													THEN pkg_common_util.v_y_status
								WHEN DeriveRateId_Cont_Rec(idx).error_message IS NOT NULL THEN 	pkg_common_util.v_y_status
													ELSE  error_status	END,
		   shiptype_id = DeriveRateId_Cont_Rec(idx).shiptype_id_line
	WHERE     cont_lne_itm_id = DeriveRateId_Cont_Rec(idx).cont_lne_itm_id
		 AND inv_id = DeriveRateId_Cont_Rec(idx).inv_id
		 AND active_status = pkg_common_util.v_y_status;

	FOR idx IN 1 .. DeriveRateId_BL_Rec.COUNT
	LOOP
		v_cal_cost_org_cont	:= 0;
		v_vat_costtype_cont := 0;
		v_cal_cost_null_cont:= 0;
		v_cal_cost_org_BL   := 0;
		v_vat_costtype_bl   := 0;
		v_cal_cost_null_bl  := 0;

		--245 ( BL + CONT)
		IF DeriveRateId_BL_Rec(idx).cost_type_id = v_VAT_at_origin_Ocean THEN
			--Checking sum of VAT eligible cost types at BL level
			EXECUTE IMMEDIATE
			'SELECT SUM(line_items.calculated_cost), COUNT(*)
			FROM  t_inb_inv_cont_line_item line_items
			WHERE line_items.invoice_no=:1
			AND line_items.inv_id=:2
			AND exists (SELECT 1 from t_inb_orgn_ctry_costtype costtype, t_costtype Cost_shiptype,
								  xmltable((''"''    || REPLACE(costtype.cost_type, '','', ''","'')      || ''"'')) master_costtype
								  WHERE  costtype.Origin_Country = substr(:3,1,2)
								  AND NVL(costtype.ship_type,-1) = NVL(:4,-1)
								  AND line_items.cost_type_id=TO_NUMBER(master_costtype.column_value)
								  AND Cost_shiptype.cost_type_id = TO_NUMBER(master_costtype.column_value)
								  AND Cost_shiptype.mot_id=:5)'
			INTO v_cal_cost_org_cont,  v_vat_costtype_cont
			USING DeriveRateId_BL_Rec(idx).invoice_no, DeriveRateId_BL_Rec(idx).inv_id,v_origin_OA,
				   DeriveRateId_BL_Rec(idx).shiptype_id,DeriveRateId_BL_Rec(idx).ship_mode_id;

			 --Checking any line item with no calculated cost at Cont level
			EXECUTE IMMEDIATE
			'SELECT COUNT(*)
			FROM  t_inb_inv_cont_line_item line_items
			WHERE line_items.invoice_no=:1
			AND line_items.inv_id=:2
			AND line_items.calculated_cost IS NULL
			AND line_items.cost_type_id <>:3
			AND exists (SELECT 1 from t_inb_orgn_ctry_costtype costtype, t_costtype Cost_shiptype,
								  xmltable((''"''    || REPLACE(costtype.cost_type, '','', ''","'')      || ''"'')) master_costtype
								  WHERE  costtype.Origin_Country = substr(:4,1,2)
								  AND NVL(costtype.ship_type,-1) = NVL(:5,-1)
								  AND line_items.cost_type_id=TO_NUMBER(master_costtype.column_value)
								  AND Cost_shiptype.cost_type_id = TO_NUMBER(master_costtype.column_value)
								  AND Cost_shiptype.mot_id=:6)'
			INTO v_cal_cost_null_cont
			USING DeriveRateId_BL_Rec(idx).invoice_no, DeriveRateId_BL_Rec(idx).inv_id,v_VAT_at_origin_Ocean,
				   v_origin_OA,DeriveRateId_BL_Rec(idx).shiptype_id,DeriveRateId_BL_Rec(idx).ship_mode_id;

			 --Checking any line item with no calculated cost at Cont level
			EXECUTE IMMEDIATE
			'SELECT COUNT(*)
			FROM  t_inb_inv_bl_line_item line_items
			WHERE line_items.invoice_no=:1
			AND line_items.inv_id=:2
			AND line_items.calculated_cost IS NULL
			AND line_items.cost_type_id <>:3
			AND exists (SELECT 1 from t_inb_orgn_ctry_costtype costtype, t_costtype Cost_shiptype,
								  xmltable((''"''    || REPLACE(costtype.cost_type, '','', ''","'')      || ''"'')) master_costtype
								  WHERE  costtype.Origin_Country = substr(:4,1,2)
								  AND NVL(costtype.ship_type,-1) = NVL(:5,-1)
								  AND line_items.cost_type_id=TO_NUMBER(master_costtype.column_value)
								  AND Cost_shiptype.cost_type_id = TO_NUMBER(master_costtype.column_value)
								  AND Cost_shiptype.mot_id=:6)'
			INTO v_cal_cost_null_bl
			USING DeriveRateId_BL_Rec(idx).invoice_no, DeriveRateId_BL_Rec(idx).inv_id,v_VAT_at_origin_Ocean,
				   v_origin_OA,DeriveRateId_BL_Rec(idx).shiptype_id,DeriveRateId_BL_Rec(idx).ship_mode_id;

			Update t_inb_inv_bl_line_item
			Set calculated_cost=NULL
			WHERE  cost_type_id = v_VAT_at_origin_Ocean
			AND bl_lne_itm_id = DeriveRateId_BL_Rec(idx).bl_lne_itm_id
			AND inv_id = DeriveRateId_BL_Rec(idx).inv_id
			AND invoice_no=DeriveRateId_BL_Rec(idx).invoice_no
			AND active_status = pkg_common_util.v_y_status
			AND inv_version=pkg_common_util.v_inb_inv_version_def;

             --Added as part of PRB0054571
			 SELECT COUNT(*) INTO v_valid_cntry
			 FROM t_inb_orgn_ctry_costtype costtype
			 WHERE costtype.Origin_Country = substr(location_id_rec(DeriveRateId_BL_Rec(idx).origin_port_id),1,2)
			AND NVL(costtype.ship_type,-1) = nvl(DeriveRateId_BL_Rec(idx).shiptype_id,-1);

			v_origin_OA := location_id_rec(DeriveRateId_BL_Rec(idx).origin_port_id);

            DBMS_OUTPUT.PUT_LINE('v_origin_OA : '||v_origin_OA);

			EXECUTE IMMEDIATE 'SELECT SUM(line_items.calculated_cost), COUNT(*)
			 FROM  t_inb_inv_bl_line_item line_items
			 WHERE line_items.invoice_no=:1
			 AND line_items.inv_id=:2
			 AND exists (SELECT 1 from t_inb_orgn_ctry_costtype costtype, t_costtype Cost_shiptype,
						   xmltable((''"''    || REPLACE(costtype.cost_type, '','', ''","'')      || ''"'')) master_costtype
						   WHERE  costtype.Origin_Country = substr(:3,1,2)
						   AND NVL(costtype.ship_type,-1) = NVL(:4,-1)
						   AND line_items.cost_type_id=TO_NUMBER(master_costtype.column_value)
						   AND Cost_shiptype.cost_type_id = TO_NUMBER(master_costtype.column_value)
						   AND Cost_shiptype.mot_id=:5)'
			INTO v_cal_cost_org_BL,  v_vat_costtype_bl
			USING DeriveRateId_BL_Rec(idx).invoice_no, DeriveRateId_BL_Rec(idx).inv_id, v_origin_OA,
			DeriveRateId_BL_Rec(idx).shiptype_id,DeriveRateId_BL_Rec(idx).ship_mode_id;

			IF v_valid_cntry = 0 THEN
				--Updated to CN Auto Requested in case data is missing in master table
				UPDATE t_inb_invoice
				SET invoice_status= pkg_common_util.v_cn_auto_requested_status,
				validation_notes = CASE WHEN INSTR(validation_notes,'1114 - Cost type not applicable for origin country '||substr(location_id_rec(DeriveRateId_BL_Rec(idx).origin_port_id),1,2))>0 THEN validation_notes
								ELSE LTRIM(validation_notes||'|'||'1114 - Cost type not applicable for origin country '||substr(location_id_rec(DeriveRateId_BL_Rec(idx).origin_port_id),1,2),'|') END
				WHERE inv_id = DeriveRateId_BL_Rec(idx).inv_id
				AND invoice_no=DeriveRateId_BL_Rec(idx).invoice_no
				AND active_status = pkg_common_util.v_y_status
				AND inv_version=pkg_common_util.v_inb_inv_version_def;

			ELSE

                DBMS_OUTPUT.PUT_LINE('v_vat_costtype_BL : '||v_vat_costtype_BL);
                DBMS_OUTPUT.PUT_LINE('v_vat_costtype_cont : '||v_vat_costtype_cont);

				IF (v_vat_costtype_BL = 0 OR v_vat_costtype_BL IS NULL) AND (v_vat_costtype_cont = 0 OR v_vat_costtype_cont IS NULL) THEN
					--Updated to CN Auto Requested in case any on the VAT eligible cost type is not presetn at invoice level
					UPDATE t_inb_invoice
					SET invoice_status = pkg_common_util.v_cn_auto_requested_status,
					validation_notes = CASE WHEN INSTR(validation_notes,'1114 - Cost type not applicable for dependent cost types')>0 THEN validation_notes
										ELSE LTRIM(validation_notes||'|'||'1114 - Cost type not applicable for dependent cost types','|') END
					WHERE inv_id = DeriveRateId_BL_Rec(idx).inv_id
					AND invoice_no=DeriveRateId_BL_Rec(idx).invoice_no
					AND active_status = pkg_common_util.v_y_status
					AND inv_version=pkg_common_util.v_inb_inv_version_def;
				END IF;

				IF (v_cal_cost_null_bl >0 OR v_cal_cost_null_cont >0) THEN
					--Updated to CN Auto Requested in case calculated cost is not found for any of the VAT eligible cost types
					UPDATE t_inb_invoice
					SET invoice_status = pkg_common_util.v_cn_auto_requested_status,
					validation_notes = CASE WHEN INSTR(validation_notes,'1114 - One or more dependent cost types could not be calculated')>0 THEN validation_notes
										ELSE LTRIM(validation_notes||'|'||'1114 - One or more dependent cost types could not be calculated','|') END
					WHERE inv_id = DeriveRateId_BL_Rec(idx).inv_id
					AND invoice_no=DeriveRateId_BL_Rec(idx).invoice_no
					AND active_status = pkg_common_util.v_y_status
					AND inv_version=pkg_common_util.v_inb_inv_version_def;
				END IF;

				IF  (v_valid_cntry <> 0 AND ( v_cal_cost_null_bl = 0 AND v_cal_cost_null_cont = 0)
					AND ((v_cal_cost_org_BL != 0 OR v_cal_cost_org_BL IS NOT NULL)
					  OR (v_cal_cost_org_Cont != 0 OR v_cal_cost_org_Cont IS NOT NULL) ) ) THEN
					--Updating calculated cost of VAT at Origin as sum of VAT eligible cost types at BL and Container level
					UPDATE t_inb_inv_bl_line_item
					SET  calculated_cost =  (NVL(v_cal_cost_org_BL,0) + nvl(v_cal_cost_org_Cont,0)) * calculated_rate /100
					WHERE     cost_type_id = v_VAT_at_origin_Ocean
					AND bl_lne_itm_id = DeriveRateId_BL_Rec(idx).bl_lne_itm_id
					AND inv_id = DeriveRateId_BL_Rec(idx).inv_id
					AND invoice_no=DeriveRateId_BL_Rec(idx).invoice_no
					AND active_status = pkg_common_util.v_y_status
					AND inv_version=pkg_common_util.v_inb_inv_version_def;
				END IF;

			END IF;
		END IF;
	END LOOP;


/*FOR idx IN 1 .. DeriveRateId_Cont_Rec.COUNT
    LOOP
        --Checking sum of VAT eligible cost types at BL level
    v_dest_OA := location_id_rec(DeriveRateId_Cont_Rec(idx).dest_port_id);

		EXECUTE IMMEDIATE 'SELECT SUM(line_items.calculated_cost), COUNT(*)
         FROM  t_inb_inv_cont_line_item line_items
         WHERE line_items.invoice_no=:1
         AND line_items.inv_id=:2
		 AND exists (SELECT 1 from t_inb_dest_ctry_costtype costtype, t_costtype Cost_shiptype,
		               xmltable((''"''    || REPLACE(costtype.cost_type, '','', ''","'')      || ''"'')) master_costtype
		               WHERE  costtype.dest_Country = substr(:3,1,2)
                       AND NVL(costtype.ship_type,-1) = NVL(:4,-1)
				       AND line_items.cost_type_id=TO_NUMBER(master_costtype.column_value)
                       AND Cost_shiptype.cost_type_id = TO_NUMBER(master_costtype.column_value)
                       AND Cost_shiptype.mot_id=:5)'
         INTO v_cal_cost_dest_cont,  v_vat_dest_costtype_cont
         USING DeriveRateId_Cont_Rec(idx).invoice_no,
               DeriveRateId_Cont_Rec(idx).inv_id,
               v_dest_OA,
               DeriveRateId_Cont_Rec(idx).shiptype_id,
               DeriveRateId_Cont_Rec(idx).ship_mode_id;

         --RFC-221 Checking if VAT at dest costs are applicable for the country.

      SELECT COUNT(*) INTO v_valid_dest_cntry
      FROM t_inb_dest_ctry_costtype costtype
         WHERE costtype.dest_Country = substr(location_id_rec(DeriveRateId_Cont_Rec(idx).dest_port_id),1,2)
         AND NVL(costtype.ship_type,-1) = nvl(DeriveRateId_Cont_Rec(idx).shiptype_id,-1);

 		     --RFC 221
                  IF DeriveRateId_Cont_Rec(idx).cost_type_id=v_VAT_at_dest_air AND DeriveRateId_Cont_Rec(idx).ship_mode_id = pkg_common_util.v_air_shipmode_3
                THEN
                    Update t_inb_inv_cont_line_item
                    Set calculated_cost=NULL
                     WHERE     cost_type_id = v_VAT_at_dest_AIR
                     AND cont_lne_itm_id = DeriveRateId_Cont_Rec(idx).cont_lne_itm_id
                         AND inv_id = DeriveRateId_Cont_Rec(idx).inv_id
                         AND invoice_no=DeriveRateId_Cont_Rec(idx).invoice_no
                         AND active_status = pkg_common_util.v_y_status
                         AND inv_version=pkg_common_util.v_inb_inv_version_def;

                 IF v_valid_dest_cntry = 0
                 THEN
                 --Updated to CN Auto Requested in case data is missing in master table
                 UPDATE t_inb_invoice
                     SET invoice_status= pkg_common_util.v_cn_auto_requested_status,
                     validation_notes = CASE WHEN INSTR(validation_notes,'4050 - Cost type not applicable for destination country '||substr(location_id_rec(DeriveRateId_Cont_Rec(idx).dest_port_id),1,2))>0 THEN validation_notes
										ELSE LTRIM(validation_notes||'|'||'4050 - Cost type not applicable for destination country '||substr(location_id_rec(DeriveRateId_Cont_Rec(idx).dest_port_id),1,2),'|') END
                     WHERE inv_id = DeriveRateId_Cont_Rec(idx).inv_id
                         AND invoice_no=DeriveRateId_Cont_Rec(idx).invoice_no
                         AND active_status = pkg_common_util.v_y_status
                         AND inv_version=pkg_common_util.v_inb_inv_version_def;

                 ELSE

                 IF (v_vat_dest_costtype_cont = 0 )
                 THEN
                 --Updated to CN Auto Requested in case any on the VAT eligible cost type is not present at invoice level
                 UPDATE t_inb_invoice
                     SET invoice_status = pkg_common_util.v_cn_auto_requested_status,
                     validation_notes = CASE WHEN INSTR(validation_notes,'4050 - Cost type not applicable for dependent cost types')>0 THEN validation_notes
										ELSE LTRIM(validation_notes||'|'||'4050 - Cost type not applicable for dependent cost types','|') END
                     WHERE inv_id = DeriveRateId_Cont_Rec(idx).inv_id
                         AND invoice_no=DeriveRateId_Cont_Rec(idx).invoice_no
                         AND active_status = pkg_common_util.v_y_status
                         AND inv_version=pkg_common_util.v_inb_inv_version_def;
                 END IF;

                 IF (v_cal_cost_dest_null_cont >0 )
                 THEN
                 --Updated to CN Auto Requested in case calculated cost is not found for any of the VAT eligible cost types
                  UPDATE t_inb_invoice
                     SET invoice_status = pkg_common_util.v_cn_auto_requested_status,
                     validation_notes = CASE WHEN INSTR(validation_notes,'4050 - One or more dependent cost types could not be calculated')>0 THEN validation_notes
										ELSE LTRIM(validation_notes||'|'||'4050 - One or more dependent cost types could not be calculated','|') END
                     WHERE inv_id = DeriveRateId_Cont_Rec(idx).inv_id
                         AND invoice_no=DeriveRateId_Cont_Rec(idx).invoice_no
                         AND active_status = pkg_common_util.v_y_status
                         AND inv_version=pkg_common_util.v_inb_inv_version_def;
                  END IF;

                IF  (v_valid_dest_cntry <> 0
                       AND v_cal_cost_dest_null_cont = 0
                       AND ((v_cal_cost_dest_cont != 0) OR v_cal_cost_dest_cont IS NOT NULL))
                THEN
                --Updating calculated cost of VAT at Destination as sum of VAT eligible cost types at BL and Container level
                UPDATE t_inb_inv_cont_line_item
                     SET  calculated_cost =  v_cal_cost_dest_cont * calculated_rate /100
                     WHERE     cost_type_id = v_VAT_at_dest_air
                     AND cont_lne_itm_id = DeriveRateId_Cont_Rec(idx).cont_lne_itm_id
                         AND inv_id = DeriveRateId_Cont_Rec(idx).inv_id
                         AND invoice_no=DeriveRateId_Cont_Rec(idx).invoice_no
                         AND active_status = pkg_common_util.v_y_status
                         AND inv_version=pkg_common_util.v_inb_inv_version_def;
                 END IF;
                END IF;
               END IF;
               --------------------------------------------------------------------
               END LOOP;*/

	FOR idx IN 1 .. DeriveRateId_Cont_Rec.COUNT LOOP
		/* Delete Contents of RateError_Stmt Type variable */
		RateError_Stmt.DELETE;
		 /* Identify record as error if RatesId or CalculatedCost is not identified */
         DBMS_OUTPUT.put_line('at prepare statement '||DeriveRateId_Cont_Rec(idx).Calculated_Cost||' cot type '||DeriveRateId_Cont_Rec(idx).cost_type_id);
		IF ( DeriveRateId_Cont_Rec(idx).rates_id IS NULL OR DeriveRateId_Cont_Rec(idx).Calculated_Cost IS NULL) THEN
			BEGIN
				IF DeriveRateId_Cont_Rec(idx).Process_status = 'C' THEN
                DBMS_OUTPUT.put_line('process status '||DeriveRateId_Cont_Rec(idx).cost_type_id);
					 v_err_msg:='Container Weight and Volume are mandatory for calculated Units PerCBM,PerCBMrange,PerCBMday';
				ELSE
					IF (DeriveRateId_Cont_Rec(idx).error_message IS NULL
						 OR INSTR(DeriveRateId_Cont_Rec(idx).error_message, gv_validity_period) > 0
						 OR INSTR(DeriveRateId_Cont_Rec(idx).error_message, gv_lane_not_contracted) > 0
					   ) THEN
						/* Prepare Error statement for ShipType and CostType Combination */
                        DBMS_OUTPUT.put_line('process status prepare '||DeriveRateId_Cont_Rec(idx).cost_type_id);
                        DBMS_OUTPUT.put_line('---> '||3);
                       -- DBMS_OUTPUT.put_line('DeriveRateId_Cont_Rec(idx).carrier_shpt '||DeriveRateId_Cont_Rec(idx).carrier_shpt);
						pr_prepare_statement
						(
							 p_shiptype_id             => DeriveRateId_Cont_Rec(idx).shiptype_id,
							 p_cost_type_id            => CASE WHEN v_us_lcl_of_all_in_logic_flag = TRUE
																	AND DeriveRateId_Cont_Rec(idx).shiptype_id = 7
																	AND DeriveRateId_Cont_Rec(idx).cost_type_id = 14
																	THEN 13
															   ELSE DeriveRateId_Cont_Rec(idx).cost_type_id END,
							 p_carrier_id              => CASE WHEN DeriveRateId_Cont_Rec(idx).shiptype_id = 6 AND DeriveRateId_Cont_Rec(idx).cost_type_id = 2 THEN DeriveRateId_Cont_Rec(idx).carrier_shpt --RFC 163
                                                          ELSE DeriveRateId_Cont_Rec(idx).carrier_id END,
                             --DeriveRateId_Cont_rec(idx).carrier_id,
							 p_shipment_date           => DeriveRateId_Cont_Rec(idx).shipment_date,
							 p_origin_port_id          => DeriveRateId_Cont_Rec(idx).origin_port_id,
							 p_dest_port_id            => DeriveRateId_Cont_Rec(idx).dest_port_id,
							 p_final_dest_ctry_id      => DeriveRateId_Cont_Rec(idx).final_dest_ctry_id,
							 p_origin_ctry_id          => DeriveRateId_Cont_Rec(idx).origin_ctry_id,
							 p_dest_region_id          => DeriveRateId_Cont_Rec(idx).dest_region_id,
							 p_factory_id              => DeriveRateId_Cont_Rec(idx).factory_id,
							 p_mcc_hub_code            => DeriveRateId_Cont_Rec(idx).mcc_hub_code,
							 p_mcc_hub_id              => DeriveRateId_Cont_Rec(idx).mcc_hub_id,
							 p_oncarriage_trans_mode   => DeriveRateId_Cont_Rec(idx).oncarriage_trans_mode,
							 p_inv_id				   => DeriveRateId_Cont_Rec(idx).inv_id,
							 p_ship_mode_id			   => DeriveRateId_Cont_Rec(idx).ship_mode_id
						);
						v_idx_check := RateError_Stmt.FIRST;
						v_idx_cmp_flg := 0;

						/* Checking if RateError Statement is available for ShipType , CostType combination*/
						IF (v_idx_check =  DeriveRateId_Cont_Rec(idx).shiptype_id || '#' || DeriveRateId_Cont_Rec(idx).cost_type_id) THEN
							v_err_msg := 'No rate found for ' || RateError_Stmt ( DeriveRateId_Cont_Rec(idx).shiptype_id  || '#' || DeriveRateId_Cont_Rec(idx).cost_type_id) || ', shipmentDate <' || DeriveRateId_Cont_Rec(idx).shipment_date || '>' ;
							v_idx_cmp_flg := pkg_common_util.v_matched;
						ELSE
							/* Assigning default combination of rate fetch values to error message */
                            v_err_msg := 'No rate found for ' || V_ErrorStmt || ', shipmentDate <' || DeriveRateId_Cont_Rec(idx).shipment_date || '>';
						END IF;

						v_err_msg := CASE WHEN DeriveRateId_Cont_Rec(idx).cost_type_id=2 AND DeriveRateId_Cont_Rec(idx).shiptype_id=6 AND DeriveRateId_Cont_Rec(idx).carrier_shpt IS NULL THEN 'Shipment data not found ' --RFC 163
                                          ELSE v_err_msg || CASE WHEN INSTR(DeriveRateId_Cont_Rec(idx).error_message, gv_validity_period) > 0 THEN ' - ' ||gv_validity_period
													   WHEN INSTR(DeriveRateId_Cont_Rec(idx).error_message, gv_lane_not_contracted) > 0 THEN ' - '||gv_lane_not_contracted
                                                       END
                                          END;
                        DBMS_OUTPUT.PUT_LINE('3. v_err_msg : '||v_err_msg);

					ELSE
						--CR 137
						v_err_msg:=CASE WHEN DeriveRateId_Cont_Rec(idx).error_message IN (gv_no_cal_logic,gv_oncarr_inv_not_found) THEN DeriveRateId_Cont_Rec(idx).error_message
                                        WHEN INSTR(DeriveRateId_Cont_Rec(idx).error_message,'Shipment Data')>0 THEN 'Shipment Data not found'
                                        ELSE 'No rate found for '||DeriveRateId_Cont_Rec(idx).error_message END;
                        DBMS_OUTPUT.PUT_LINE('4. v_err_msg : '||v_err_msg);
					END IF;
				END IF;


				IF(DeriveRateId_Cont_Rec(idx).rates_id IS NULL OR DeriveRateId_Cont_Rec(idx).Calculated_Cost IS NULL OR v_err_msg IS NOT NULL) THEN
					UPDATE t_inb_inv_cont_line_item
					SET error_status = pkg_common_util.v_y_status,
						error_message = DECODE (error_message, NULL, v_err_msg,error_message || '|' || v_err_msg)
					WHERE cont_lne_itm_id = DeriveRateId_Cont_Rec(idx).cont_lne_itm_id;
				END IF;
			EXCEPTION WHEN OTHERS THEN
					pkg_common_util.pr_error_log (
						p_event_id        => v_event_id,
						p_invoice_no      => DeriveRateId_Cont_Rec (idx).invoice_no,
						p_carrier_id      => DeriveRateId_Cont_Rec (idx).carrier_id,
						p_error_type      => pkg_common_util.v_technical_error,
						p_error_process   => pkg_common_util.v_inb_inv_verf_error_process,
						p_log_level       => pkg_common_util.v_error_5,
						p_log_message     => SUBSTR ( SQLERRM || ' , ' || DBMS_UTILITY.FORMAT_ERROR_BACKTRACE (), 0, 300),
						p_created_by      => v_interface_name
					);
			END ;
		END IF;

		COMMIT;
		lv_calculated_tax_amount	:=NULL;
		lv_tolerance_value		:=NULL;
		lv_tolerance_check		:=NULL;
		lv_tolerance_message		:=NULL;
		IF DeriveRateId_Cont_Rec(idx).Calculated_Cost IS NOT NULL THEN
			IF DeriveRateId_Cont_Rec(idx).tax_level = 'I' THEN
				--If there is difference between invoiced cost with calculated amount then only check tolerance logic
				IF DeriveRateId_Cont_Rec(idx).Calculated_Cost<>DeriveRateId_Cont_Rec(idx).invoiced_cost THEN
					--Tolerance Check with Calculated cost and invoiced cost
					lv_tolerance_check:=pkg_inb_inv_matching.fn_tolerance_check
										(
											pi_actual_inv_cost				=> DeriveRateId_Cont_Rec(idx).invoiced_cost,
											pi_calculated_inv_cost			=> DeriveRateId_Cont_Rec(idx).Calculated_Cost,
											pi_shiptype_id					=> NVL(DeriveRateId_Cont_Rec(idx).shiptype_id,pkg_common_util.v_not_applicable_shiptype),
											pi_carrier_id					=> DeriveRateId_Cont_Rec(idx).carrier_id,
											pi_currency_id					=> DeriveRateId_Cont_Rec(idx).currency_id,
											po_tolerance_val				=> lv_tolerance_value
										);

					IF lv_tolerance_check = 1 THEN
						lv_tolerance_message:='The Net amount <'||DeriveRateId_Cont_Rec(idx).invoiced_cost||'> is not correct with Cost type<'||cost_type_rec_comb(DeriveRateId_Cont_Rec(idx).cost_type_id)||'>';
					END IF;
				END IF;
				--((Fetched tax percentage /100)*calculated cost)+calculated_cost
				lv_calculated_tax_amount:=((DeriveRateId_Cont_Rec(idx).calculated_tax_per/100)*DeriveRateId_Cont_Rec(idx).Calculated_Cost)+DeriveRateId_Cont_Rec(idx).Calculated_Cost;

				IF lv_calculated_tax_amount<>DeriveRateId_Cont_Rec(idx).net_amount_include_tax THEN
					--Tolerance Check with net amount with tax and calculated tax amount
					--Tolerance Check net amount with tax and calculated tax amount based on calculated cost...
					lv_tolerance_check:=pkg_inb_inv_matching.fn_tolerance_check
										(
											pi_actual_inv_cost				=> lv_calculated_tax_amount,
											pi_calculated_inv_cost			=> DeriveRateId_Cont_Rec(idx).net_amount_include_tax,
											pi_shiptype_id					=> NVL(DeriveRateId_Cont_Rec(idx).shiptype_id,pkg_common_util.v_not_applicable_shiptype),
											pi_carrier_id					=> DeriveRateId_Cont_Rec(idx).carrier_id,
											pi_currency_id					=> DeriveRateId_Cont_Rec(idx).currency_id,
											po_tolerance_val				=> lv_tolerance_value
										);

					IF lv_tolerance_check = 1 THEN
						lv_tolerance_message:=lv_tolerance_message||'|'||'Total VAT Amount<'||DeriveRateId_Cont_Rec(idx).net_amount_include_tax||'> is incorrect';
					END IF;
				END IF;

				UPDATE t_inb_inv_cont_line_item
				SET error_status = CASE WHEN lv_tolerance_message IS NOT NULL THEN pkg_common_util.v_y_status ELSE error_status END,
					error_message = error_message||'|'||lv_tolerance_message,
					calculated_total_vat_amount = lv_calculated_tax_amount
				WHERE cont_lne_itm_id = DeriveRateId_Cont_Rec(idx).cont_lne_itm_id;

				IF lv_tolerance_message IS NOT NULL THEN
					UPDATE t_inb_invoice
					SET    error_message = error_message||'|'||'Tax Validation or Tax Calculation Process is failed',
						   error_status  = pkg_common_util.v_y_status
					WHERE  inv_id = DeriveRateId_Cont_Rec(idx).inv_id
						   AND INSTR(error_message,'Tax Validation or Tax Calculation Process is failed')=0;
				END IF;

			END IF;
		END IF;

		--<<WAVE2 Requirement >>----	Cost type level
		--For Brazil country and cost type id 13 has exchange is not with in tolerance
		--Need to change the
		IF DeriveRateId_Cont_Rec(idx).final_dest_ctry_Id = pkg_common_util.g_china_cntry_id
			OR (DeriveRateId_Cont_Rec(idx).final_dest_ctry_Id = pkg_common_util.g_brazil_cntry_id
				AND DeriveRateId_Cont_Rec(idx).cost_type_id IN (13,pkg_common_util.g_iof_costtype_id)) THEN

			lv_tolerance_message :=NULL;
			UPDATE t_inb_invoice inv
			SET    error_message = error_message||'|'||'Exchange Rate is not valid for <BR> Country',
				   error_status  = pkg_common_util.v_y_status
			WHERE  inv_id = DeriveRateId_Cont_Rec(idx).inv_id
				   AND EXISTS (SELECT 1 FROM t_inb_inv_cont_line_item cont
								WHERE INSTR(error_message,'Exchange Rate  <')>0 AND cont.cost_type_id=13 AND cont.inv_id = inv.inv_id )
					AND inv.final_dest_ctry_id = pkg_common_util.g_brazil_cntry_id			;
			COMMIT;

			UPDATE t_inb_invoice inv
			SET    error_message = error_message||'|'||'Exchange Rate is not valid for <CN> Country',
				   error_status  = pkg_common_util.v_y_status
			WHERE  inv_id = DeriveRateId_Cont_Rec(idx).inv_id
				   AND EXISTS (SELECT 1 FROM t_inb_inv_cont_line_item cont
								WHERE INSTR(error_message,'Exchange Rate  <')>0 AND cont.inv_id = inv.inv_id )
					AND inv.final_dest_ctry_id = pkg_common_util.g_china_cntry_id			;
			COMMIT;

			--Tolerance Logic with invoice cost and calculated cost
			IF DeriveRateId_Cont_Rec(idx).calculated_cost IS NOT NULL THEN

			lv_tolerance_check:=pkg_inb_inv_matching.fn_tolerance_check
								(
									pi_actual_inv_cost				=> DeriveRateId_Cont_Rec(idx).invoiced_cost,
									pi_calculated_inv_cost			=> DeriveRateId_Cont_Rec(idx).calculated_cost,
									pi_shiptype_id					=> DeriveRateId_Cont_Rec(idx).shiptype_id,
									pi_carrier_id					=> DeriveRateId_Cont_Rec(idx).carrier_id,
									pi_currency_id					=> DeriveRateId_Cont_Rec(idx).currency_id,
									po_tolerance_val				=> lv_tolerance_value
								);

			IF lv_tolerance_check = 1 THEN
				lv_tolerance_message:='The Calculated Amount <'||DeriveRateId_Cont_Rec(idx).calculated_cost||'> is not identical to the shared Local Currency Amount <'||DeriveRateId_Cont_Rec(idx).invoiced_cost||'>';
			END IF;

			IF lv_tolerance_check IS NOT NULL THEN
				UPDATE t_inb_inv_cont_line_item
				SET error_status = CASE WHEN lv_tolerance_message IS NOT NULL THEN pkg_common_util.v_y_status ELSE error_status END,
					error_message = error_message||'|'||lv_tolerance_message,
					calculated_total_vat_amount = lv_calculated_tax_amount
				WHERE cont_lne_itm_id = DeriveRateId_Cont_Rec(idx).cont_lne_itm_id;

				IF lv_tolerance_message IS NOT NULL THEN
					UPDATE t_inb_invoice
					SET    error_message = error_message||'|'||'The Calculated Amount is not identical to Shared Local Currency Amount',
						   error_status  = pkg_common_util.v_y_status
					WHERE  inv_id = DeriveRateId_Cont_Rec(idx).inv_id
						   AND INSTR(error_message,'The Calculated Amount is not identical to Shared Local Currency Amount')=0;
				END IF;
			END IF;
		END IF;

		--IOF Cost type checking ...
		lv_of_cost_amount:=NULL;
		lv_iof_cost_amount_on_of:=NULL;
		lv_tolerance_check:=NULL;
		IF DeriveRateId_Cont_Rec(idx).cost_type_id = pkg_common_util.g_iof_costtype_id THEN
			BEGIN
				SELECT invoiced_exchange_net_amount INTO lv_of_cost_amount
				FROM   t_inb_inv_cont_line_item
				WHERE  inv_id = DeriveRateId_Cont_Rec(idx).inv_id
				AND cost_type_id = 13
				AND container_no = DeriveRateId_Cont_Rec(idx).container_no;

				lv_iof_cost_amount_on_of:=	ROUND((lv_of_cost_amount*pkg_common_util.g_iof_vat_percentage)/100 ,2);

				lv_tolerance_check:=pkg_inb_inv_matching.fn_tolerance_check
								(
									pi_actual_inv_cost				=> lv_iof_cost_amount_on_of,
									pi_calculated_inv_cost			=> ROUND(DeriveRateId_Cont_Rec(idx).invoiced_cost/DeriveRateId_Cont_Rec(idx).exchange_rate,2),
									pi_shiptype_id					=> NVL(DeriveRateId_Cont_Rec(idx).shiptype_id,pkg_common_util.v_not_applicable_shiptype),
									pi_carrier_id					=> DeriveRateId_Cont_Rec(idx).carrier_id,
									pi_currency_id					=> DeriveRateId_Cont_Rec(idx).currency_id,
									po_tolerance_val				=> lv_tolerance_value
								);

				IF lv_tolerance_check = 1 THEN
					lv_tolerance_message:='The Net Amount <'||DeriveRateId_Cont_Rec(idx).invoiced_cost||'> is incorrect for cost type <IOF>';
				END IF;

				UPDATE t_inb_inv_cont_line_item
				SET error_status = CASE WHEN lv_tolerance_message IS NOT NULL THEN pkg_common_util.v_y_status ELSE error_status END,
					error_message = error_message||'|'||lv_tolerance_message,
					calculated_cost = ROUND(lv_iof_cost_amount_on_of*DeriveRateId_Cont_Rec(idx).exchange_rate,2)
				WHERE cont_lne_itm_id = DeriveRateId_Cont_Rec(idx).cont_lne_itm_id;

				IF lv_tolerance_message IS NOT NULL THEN
					UPDATE t_inb_invoice
					SET    error_message = error_message||'|'||lv_tolerance_message,
						   error_status  = pkg_common_util.v_y_status
					WHERE  inv_id = DeriveRateId_Cont_Rec(idx).inv_id;
				END IF;
			EXCEPTION WHEN OTHERS THEN
				NULL;
			END;

		END IF;
		END IF;
	COMMIT;
	END LOOP;


    FOR idx IN 1 .. DeriveRateId_Cont_Rec.COUNT
	LOOP
        IF DeriveRateId_Cont_Rec(idx).cost_type_id = 12 THEN
            lv_origin_storage_check := 0;
        END IF;
    END LOOP;


	FOR idx IN 1 .. DeriveRateId_Cont_Rec.COUNT
	LOOP
		DBMS_OUTPUT.put_line('inside the issue loop'||DeriveRateId_Cont_Rec(idx).shiptype_id||','||DeriveRateId_Cont_Rec(idx).cost_type_id);
		v_cal_cost_dest_null_cont	:=0;
		v_cal_cost_dest_bl			:=0;
  		v_vat_dest_costtype_bl		:=0;
		v_cal_cost_dest_null_bl		:=0;
		v_valid_dest_cntry          :=0;
		v_cal_cost_dest_cont        :=0;
		v_vat_dest_costtype_cont	:=0;
		--vat at deest
		--Checking sum of VAT eligible cost types at BL level
		IF DeriveRateId_Cont_Rec(idx).cost_type_id = v_VAT_at_dest_Ocean THEN
			v_dest_OA := location_id_rec(DeriveRateId_Cont_Rec(idx).dest_port_id);

			EXECUTE IMMEDIATE
				 'SELECT COUNT(*)
				 FROM  t_inb_inv_cont_line_item line_items
				 WHERE line_items.invoice_no=:1
				 AND line_items.inv_id=:2
				 AND line_items.calculated_cost IS NULL
				AND line_items.cost_type_id <> :3
				 AND exists (SELECT 1 from t_inb_dest_ctry_costtype costtype, t_costtype Cost_shiptype,
							 xmltable((''"''    || REPLACE(costtype.cost_type, '','', ''","'')      || ''"'')) master_costtype
							 WHERE  costtype.dest_Country = substr(:6,1,2)
							 AND NVL(costtype.ship_type,-1) = NVL(:7,-1)
							 AND line_items.cost_type_id=TO_NUMBER(master_costtype.column_value)
							 AND Cost_shiptype.cost_type_id = TO_NUMBER(master_costtype.column_value)
							 AND Cost_shiptype.mot_id=:8)'
				 INTO v_cal_cost_dest_null_cont
				 USING DeriveRateId_Cont_Rec(idx).invoice_no,
					   DeriveRateId_Cont_Rec(idx).inv_id,
					   v_VAT_at_dest_Ocean,
					   v_dest_OA,
					   DeriveRateId_Cont_Rec(idx).shiptype_id,
					   DeriveRateId_Cont_Rec(idx).ship_mode_id;

			 --Checking any line item with no calculated cost at BL level
			EXECUTE IMMEDIATE
			'SELECT COUNT(*)
			FROM  t_inb_inv_bl_line_item line_items
			WHERE line_items.invoice_no=:1
			AND line_items.inv_id=:2
			AND line_items.calculated_cost IS NULL
			AND line_items.cost_type_id <>:3
			AND exists (SELECT 1 from t_inb_dest_ctry_costtype costtype, t_costtype Cost_shiptype,
								  xmltable((''"''    || REPLACE(costtype.cost_type, '','', ''","'')      || ''"'')) master_costtype
								  WHERE  costtype.dest_Country = substr(:4,1,2)
								  AND NVL(costtype.ship_type,-1) = NVL(:5,-1)
								  AND line_items.cost_type_id=TO_NUMBER(master_costtype.column_value)
								  AND Cost_shiptype.cost_type_id = TO_NUMBER(master_costtype.column_value)
								  AND Cost_shiptype.mot_id=:6)'
			INTO v_cal_cost_dest_null_bl
			USING DeriveRateId_Cont_Rec(idx).invoice_no, DeriveRateId_Cont_Rec(idx).inv_id,v_VAT_at_dest_Ocean,
				   v_dest_OA,DeriveRateId_Cont_Rec(idx).shiptype_id,DeriveRateId_Cont_Rec(idx).ship_mode_id;

			EXECUTE IMMEDIATE
				'SELECT SUM(line_items.calculated_cost), COUNT(*)
				FROM  t_inb_inv_bl_line_item line_items
				WHERE line_items.invoice_no=:1
				AND line_items.inv_id=:2
				AND cost_type_id <> :10
				AND exists (SELECT 1 from t_inb_dest_ctry_costtype costtype, t_costtype Cost_shiptype,
									  xmltable((''"''    || REPLACE(costtype.cost_type, '','', ''","'')      || ''"'')) master_costtype
									  WHERE  costtype.dest_Country = substr(:3,1,2)
									  AND NVL(costtype.ship_type,-1) = NVL(:4,-1)
									  AND line_items.cost_type_id=TO_NUMBER(master_costtype.column_value)
									  AND Cost_shiptype.cost_type_id = TO_NUMBER(master_costtype.column_value)
									  AND Cost_shiptype.mot_id=:5)'
				INTO   v_cal_cost_dest_bl,  v_vat_dest_costtype_bl
				USING DeriveRateId_Cont_Rec(idx).invoice_no, DeriveRateId_Cont_Rec(idx).inv_id,v_VAT_at_dest_Ocean,v_dest_OA,
						DeriveRateId_Cont_Rec(idx).shiptype_id
					   ,DeriveRateId_Cont_Rec(idx).ship_mode_id;

				DBMS_OUTPUT.put_line('v_vat_dest_costtype_bl:ship_type_id '||DeriveRateId_Cont_Rec(idx).shiptype_id);

			--RFC-221 vat at dest
			Update t_inb_inv_cont_line_item
			Set calculated_cost=NULL
			WHERE  cost_type_id = v_VAT_at_dest_Ocean
			AND cont_lne_itm_id = DeriveRateId_Cont_Rec(idx).cont_lne_itm_id
			AND inv_id = DeriveRateId_Cont_Rec(idx).inv_id
			AND invoice_no=DeriveRateId_Cont_Rec(idx).invoice_no
			AND active_status = pkg_common_util.v_y_status
			AND inv_version=pkg_common_util.v_inb_inv_version_def;

			 --Added as part of PRB0054571
			 SELECT COUNT(*) INTO v_valid_dest_cntry
			 FROM t_inb_dest_ctry_costtype costtype
			 WHERE costtype.dest_Country = substr(location_id_rec(DeriveRateId_Cont_Rec(idx).dest_port_id),1,2)
			 AND NVL(costtype.ship_type,-1) = nvl(DeriveRateId_Cont_Rec(idx).shiptype_id,-1);

			EXECUTE IMMEDIATE 'SELECT SUM(line_items.calculated_cost), COUNT(*)
			 FROM  t_inb_inv_cont_line_item line_items
			 WHERE line_items.invoice_no=:1
			 AND line_items.inv_id=:2
			 AND line_items.cost_type_id<> :10
			 AND exists (SELECT 1 from t_inb_dest_ctry_costtype costtype, t_costtype Cost_shiptype,
						   xmltable((''"''    || REPLACE(costtype.cost_type, '','', ''","'')      || ''"'')) master_costtype
						   WHERE  costtype.DEST_COUNTRY = substr(:3,1,2)
						   AND NVL(costtype.ship_type,-1) = NVL(:4,-1)
						   AND line_items.cost_type_id=TO_NUMBER(master_costtype.column_value)
						   AND Cost_shiptype.cost_type_id = TO_NUMBER(master_costtype.column_value)
						   AND Cost_shiptype.mot_id=:5)'
			INTO v_cal_cost_dest_cont,  v_vat_dest_costtype_cont
			USING DeriveRateId_Cont_Rec(idx).invoice_no, DeriveRateId_Cont_Rec(idx).inv_id,v_VAT_at_dest_Ocean, v_dest_OA,
				  DeriveRateId_Cont_Rec(idx).shiptype_id
				  ,DeriveRateId_Cont_Rec(idx).ship_mode_id;

			IF v_valid_dest_cntry = 0 THEN
				--Updated to CN Auto Requested in case data is missing in master table
				UPDATE t_inb_invoice
				SET invoice_status= pkg_common_util.v_cn_auto_requested_status,
				validation_notes = CASE WHEN INSTR(validation_notes,'1143 - Cost type not applicable for dest country '||substr(location_id_rec(DeriveRateId_Cont_Rec(idx).dest_port_id),1,2))>0 THEN validation_notes
								ELSE LTRIM(validation_notes||'|'||'1143 - Cost type not applicable for dest country '||substr(location_id_rec(DeriveRateId_Cont_Rec(idx).dest_port_id),1,2),'|') END
				WHERE inv_id = DeriveRateId_Cont_Rec(idx).inv_id
				AND invoice_no=DeriveRateId_Cont_Rec(idx).invoice_no
				AND active_status = pkg_common_util.v_y_status
				AND inv_version=pkg_common_util.v_inb_inv_version_def;
			END IF;

			DBMS_OUTPUT.put_line('v_vat_dest_costtype_BL:'||v_vat_dest_costtype_BL||'v_vat_dest_costtype_cont:'||v_vat_dest_costtype_cont);
			IF (v_vat_dest_costtype_BL = 0 OR v_vat_dest_costtype_BL IS NULL) AND (v_vat_dest_costtype_cont = 0 OR v_vat_dest_costtype_cont IS NULL) THEN
			--Updated to CN Auto Requested in case any on the VAT eligible cost type is not presetn at invoice level
				UPDATE t_inb_invoice
				SET invoice_status = CASE WHEN lv_origin_storage_check = 0 THEN pkg_common_util.v_assigned_status
                                    ELSE pkg_common_util.v_cn_auto_requested_status END,
				validation_notes = CASE WHEN INSTR(validation_notes,'1143 - Cost type not applicable for dependent cost types')>0 THEN validation_notes
									ELSE LTRIM(validation_notes||'|'||'1143 - Cost type not applicable for dependent cost types','|') END
				WHERE inv_id = DeriveRateId_Cont_Rec(idx).inv_id
				AND invoice_no=DeriveRateId_Cont_Rec(idx).invoice_no
				AND active_status = pkg_common_util.v_y_status
				AND inv_version=pkg_common_util.v_inb_inv_version_def;
			END IF;

			IF (v_cal_cost_dest_null_cont >0 OR v_cal_cost_dest_null_bl >0) THEN

				--Updated to CN Auto Requested in case calculated cost is not found for any of the VAT eligible cost types
				UPDATE t_inb_invoice
				SET invoice_status = CASE WHEN lv_origin_storage_check = 0 THEN pkg_common_util.v_assigned_status
                                    ELSE pkg_common_util.v_cn_auto_requested_status END,
				validation_notes = CASE WHEN INSTR(validation_notes,'1143 - One or more dependent cost types could not be calculated')>0 THEN validation_notes
									ELSE LTRIM(validation_notes||'|'||'1143 - One or more dependent cost types could not be calculated','|') END
				WHERE inv_id = DeriveRateId_Cont_Rec(idx).inv_id
				AND invoice_no=DeriveRateId_Cont_Rec(idx).invoice_no
				AND active_status = pkg_common_util.v_y_status
				AND inv_version=pkg_common_util.v_inb_inv_version_def;
			END IF;

			IF  (v_valid_dest_cntry <> 0 AND ( v_cal_cost_dest_null_bl = 0 AND v_cal_cost_dest_null_cont = 0)
				AND ((v_cal_cost_dest_BL != 0 OR v_cal_cost_dest_BL IS NOT NULL)
					  OR (v_cal_cost_dest_Cont != 0 OR v_cal_cost_dest_Cont IS NOT NULL) ) ) THEN
				--Updating calculated cost of VAT at dest as sum of VAT eligible cost types at BL and Container level
                DBMS_OUTPUT.put_line('cost cal update loop');
				UPDATE t_inb_inv_cont_line_item
				SET  calculated_cost =  (nvl(v_cal_cost_dest_BL,0) + nvl(v_cal_cost_dest_Cont,0)) * calculated_rate /100
				WHERE     cost_type_id = v_VAT_at_dest_Ocean
				AND cont_lne_itm_id = DeriveRateId_Cont_Rec(idx).cont_lne_itm_id
				AND inv_id = DeriveRateId_Cont_Rec(idx).inv_id
				AND invoice_no=DeriveRateId_Cont_Rec(idx).invoice_no
				AND active_status = pkg_common_util.v_y_status
				AND inv_version=pkg_common_util.v_inb_inv_version_def;
                DBMS_OUTPUT.put_line('row_count'||sql%rowcount);
			END IF;
		END IF;		------------------------------------------------------------------------------------------------
	END LOOP;
----------------------------------------------------------------------------------------------------------------------------------------

	/* Updating the status of invoice as verification completed
	mark Error status as Y if any of the BL/Container line items are failed to derive cost */
	/*FORALL idx IN  1 .. DeriveRateId_Rec.COUNT SAVE EXCEPTIONS
	UPDATE 	t_inb_invoice inv
	SET 	error_status = pkg_common_util.v_y_status,
			error_message = error_message|| '|No rate found for One or More line items'
	WHERE   inv_id = DeriveRateId_Rec(idx).inv_id
			AND status = pkg_common_util.v_inb_inv_cost_calc_start
			AND active_status = pkg_common_util.v_y_status
			AND (
					 EXISTS	(
							 SELECT *
							 FROM 	t_inb_inv_bl_line_item bl_item
							 WHERE  bl_item.inv_id = inv.inv_id
									AND calculated_cost IS NULL
							)
					OR
					EXISTS(
							SELECT *
							FROM  t_inb_inv_cont_line_item cont_item
							WHERE  cont_item.inv_id = inv.inv_id
									AND calculated_cost IS NULL
							)
					OR
					EXISTS(
							SELECT *
							FROM  t_inb_inv_so_line_item cont_item
							WHERE  cont_item.inv_id = inv.inv_id
									AND calculated_cost IS NULL
							)
				);
			*/


	FORALL idx IN  1 .. DeriveRateId_Rec.COUNT SAVE EXCEPTIONS
	UPDATE 	t_inb_invoice inv
	SET 	error_status = pkg_common_util.v_y_status,
			error_message = error_message|| '|Container Weight and Volume are mandatory for calculated Units PerCBM,PerCBMrange,PerCBMday'
	WHERE   inv_id = DeriveRateId_Rec(idx).inv_id
			AND status = pkg_common_util.v_inb_inv_cost_calc_start
			AND active_status = pkg_common_util.v_y_status
			AND (
					 EXISTS	(
							 SELECT *
							 FROM 	t_inb_inv_bl_line_item bl_item
							 WHERE  bl_item.inv_id = inv.inv_id
									AND error_message LIKE '%Container Weight and Volume are mandatory for calculated Units PerCBM,PerCBMrange,PerCBMday%'
							)
					OR
					EXISTS(
							SELECT *
							FROM  t_inb_inv_cont_line_item cont_item
							WHERE  cont_item.inv_id = inv.inv_id
									AND error_message LIKE '%Container Weight and Volume are mandatory for calculated Units PerCBM,PerCBMrange,PerCBMday%'
							)
					OR
					EXISTS(
							SELECT *
							FROM  t_inb_inv_so_line_item cont_item
							WHERE  cont_item.inv_id = inv.inv_id
									AND error_message LIKE '%Container Weight and Volume are mandatory for calculated Units PerCBM,PerCBMrange,PerCBMday%'
							)
				);
	COMMIT;

	/* Updating the total calculated cost in t_inb_invoice
	Sum of Individual line items of BL  and Container gives the total calculated cost */
	FORALL idx IN  1 .. DeriveRateId_Rec.COUNT SAVE EXCEPTIONS
	UPDATE t_inb_invoice inv
	SET calculated_cost =NVL((SELECT SUM (calculated_cost)
							  FROM 	t_inb_inv_bl_line_item bl_item
							  WHERE bl_item.inv_id = inv.inv_id
									AND active_status =	pkg_common_util.v_y_status),0)
						+ NVL((SELECT SUM (calculated_cost)
								FROM t_inb_inv_cont_line_item cont_item
								WHERE cont_item.inv_id = inv.inv_id
								 AND  active_status = pkg_common_util.v_y_status),0)
						+ NVL((SELECT SUM (calculated_cost)
								FROM t_inb_inv_so_line_item cont_item
								WHERE cont_item.inv_id = inv.inv_id
								 AND  active_status = pkg_common_util.v_y_status),0),
		status = pkg_common_util.v_inv_verification_completed,
		error_status =  NVL2(ERROR_STATUS,error_status,'N'),
		error_message = rtrim(ltrim(error_message , '|'),'|')
	WHERE inv_id = DeriveRateId_Rec (idx).inv_id;

	FOR i IN 1 .. DeriveRateId_Rec.COUNT
	LOOP
	    --count no.of records for which Invoice calculation has been completed
	   v_no_of_rec_proces := v_no_of_rec_proces + SQL%BULK_ROWCOUNT (i);
	END LOOP;
    --updating whith hold tax indicator RFC 228
    DBMS_OUTPUT.put_line('WHT'||DeriveRateId_bl_rec.COUNT);
For idx IN 1 .. DeriveRateId_bl_rec.COUNT
Loop
DBMS_OUTPUT.put_line('inside loop WHT'||DeriveRateId_bl_rec (idx).final_dest_ctry_id);
IF INSTR(','||lv_wht_applicable_dest_ctry||',',','||DeriveRateId_bl_rec (idx).final_dest_ctry_id||',')>0
            THEN
            DBMS_OUTPUT.put_line('WHT cal for bl');
update T_INB_INV_BL_LINE_ITEM bl set wht_indicator=(select t.WHT_INDICATOR from t_tax_validation t where t.DESTINATION_COUNTRY=DeriveRateId_bl_rec(idx).final_dest_ctry_id
                                                 and INSTR(','||lv_wht_applicable_dest_ctry||',',','||DeriveRateId_bl_rec(idx).final_dest_ctry_id||',')>0
                                                and t.COST_TYPE_ID=bl.COST_TYPE_ID )
                                                where bl.inv_id=DeriveRateId_bl_rec(idx).inv_id and  bl.COST_TYPE_ID=DeriveRateId_bl_rec(idx).COST_TYPE_ID;
        commit;

  update T_INB_INV_BL_LINE_ITEM set wht_base_amt=(case  wht_indicator when 'Y' then invoiced_cost
                                                              when 'N' then 0
                                                              else null end)
    where inv_id=DeriveRateId_bl_rec(idx).inv_id and COST_TYPE_ID=DeriveRateId_bl_rec(idx).COST_TYPE_ID;
    commit;
END IF;
END Loop;
For idx IN 1 .. DeriveRateId_cont_rec.COUNT
Loop
DBMS_OUTPUT.put_line('inside loop WHT'||DeriveRateId_cont_rec (idx).final_dest_ctry_id);
IF INSTR(','||lv_wht_applicable_dest_ctry||',',','||DeriveRateId_cont_rec (idx).final_dest_ctry_id||',')>0
            THEN
            DBMS_OUTPUT.put_line('WHT cal for Cont');
update T_INB_INV_CONT_LINE_ITEM bl set wht_indicator=(select t.WHT_INDICATOR from t_tax_validation t where t.DESTINATION_COUNTRY=DeriveRateId_cont_rec(idx).final_dest_ctry_id
                                                 and INSTR(','||lv_wht_applicable_dest_ctry||',',','||DeriveRateId_cont_rec(idx).final_dest_ctry_id||',')>0
                                                and t.COST_TYPE_ID=bl.COST_TYPE_ID )
                                                where bl.inv_id=DeriveRateId_cont_rec(idx).inv_id and  bl.COST_TYPE_ID=DeriveRateId_cont_rec(idx).COST_TYPE_ID;
        commit;

  update T_INB_INV_CONT_LINE_ITEM set wht_base_amt=(case  wht_indicator when 'Y' then invoiced_cost
                                                              when 'N' then 0
                                                              else null end)
    where inv_id=DeriveRateId_cont_rec(idx).inv_id and COST_TYPE_ID=DeriveRateId_cont_rec(idx).COST_TYPE_ID;
    commit;
END IF;
END Loop;

    FOR idx IN  1 .. DeriveRateId_Rec.COUNT
    Loop
   update t_inb_invoice t set wht_indicator=(select wht_indicator from (select  wht_indicator from (
  select wht_indicator
  from t_inb_inv_cont_line_item cl
  where  cl.inv_id=t.inv_id
  UNION
  select wht_indicator
    from T_INB_INV_BL_LINE_ITEM bl
    where  bl.inv_id=t.inv_id )  order by wht_indicator desc nulls last ) where rownum<2 )
    where t.inv_id=DeriveRateId_Rec(idx).inv_id and INSTR(','||lv_wht_applicable_dest_ctry||',',','||DeriveRateId_Rec(idx).final_dest_ctry_id||',')>0;
    commit;
     update t_inb_invoice t set wht_BASE_amt=(select SUM(wht_BASE_amt) from (
    select nvl(wht_BASE_amt,0) as wht_BASE_amt
  from t_inb_inv_cont_line_item cl
  where  cl.inv_id=t.inv_id
  UNION all
  select nvl(wht_BASE_amt,0) as wht_BASE_amt
    from T_INB_INV_BL_LINE_ITEM bl
    where  bl.inv_id=t.inv_id))
     where t.inv_id=DeriveRateId_Rec(idx).inv_id and INSTR(','||lv_wht_applicable_dest_ctry||',',','||DeriveRateId_Rec(idx).final_dest_ctry_id||',')>0;

    end loop;


	FORALL idx IN  1 .. DeriveRateId_Rec.COUNT SAVE EXCEPTIONS
	UPDATE t_inb_inv_bl_line_item
	SET status = pkg_common_util.v_inv_verification_completed ,
		error_message = rtrim(ltrim(error_message , '|'),'|')
	WHERE inv_id = DeriveRateId_Rec (idx).inv_id;
	COMMIT;

	FORALL idx IN  1 .. DeriveRateId_Rec.COUNT SAVE EXCEPTIONS
	UPDATE t_inb_inv_cont_line_item
	SET status = pkg_common_util.v_inv_verification_completed,
		error_message = rtrim(ltrim(error_message , '|'),'|')
	WHERE inv_id = DeriveRateId_Rec (idx).inv_id;
	COMMIT;

	FORALL idx IN  1 .. DeriveRateId_Rec.COUNT SAVE EXCEPTIONS
	UPDATE t_inb_inv_so_line_item
	SET status = pkg_common_util.v_inv_verification_completed,
		error_message = rtrim(ltrim(error_message , '|'),'|')
	WHERE inv_id = DeriveRateId_Rec (idx).inv_id;
	COMMIT;

	/*
	FORALL idx IN  1 .. DeriveRateId_Rec.COUNT SAVE EXCEPTIONS
	UPDATE t_inb_invoice inv
	SET calculated_cost = CASE WHEN calculated_cost=0 AND INSTR(error_message,'No rate found')>0 THEN NULL
							ELSE calculated_cost END,
		error_message = rtrim(ltrim(error_message , '|'),'|')
	WHERE inv_id = DeriveRateId_Rec (idx).inv_id;
	COMMIT;
	*/
	--Above query is commented because if no rates exist then nullify the calculated cost and No rate found is no more we are using...
	FORALL idx IN  1 .. DeriveRateId_Rec.COUNT SAVE EXCEPTIONS
	UPDATE t_inb_invoice inv
	SET calculated_cost = NULL,
		error_message   = rtrim(ltrim(error_message , '|'),'|')
	WHERE calculated_cost=0
		  AND inv_id = DeriveRateId_Rec (idx).inv_id
		  AND inv_id IN
		  (
			SELECT inv_id
			FROM (
			select s.inv_id,s.calculated_cost
			from t_inb_inv_cont_line_item s
			where s.inv_id=DeriveRateId_Rec (idx).inv_id
			union all
			select s.inv_id,s.calculated_cost from t_inb_inv_so_line_item s where s.inv_id=DeriveRateId_Rec (idx).inv_id
			union all
			select s.inv_id,s.calculated_cost from t_inb_inv_bl_line_item s where s.inv_id=DeriveRateId_Rec (idx).inv_id
			)
			GROUP BY inv_id
			HAVING COUNT(inv_id)=COUNT(CASE WHEN calculated_cost IS NULL THEN 1 END)
		  );
	COMMIT;

	--//Start Add:6.11.1 Notification to be sent on Rate missing cases
	--Notification for rate missed invoices
	FOR i IN (SELECT invoice_no,carrier_id
			  FROM  t_inb_invoice s
			  WHERE s.job_id = p_job_id
					--PRB0053005 Excluding the invoices which are not having PDF from revalidation
					AND invoice_file_name IS NOT NULL AND invoice_file_path IS NOT NULL
					AND INSTR(s.error_message,'No rate found for One or More line items')>0
			 )
	LOOP
		pkg_load_inbound_invoices.sp_notification_rec_insertion
		(
			pi_invoice_no				=> i.invoice_no,
			pi_carrier_id				=> i.carrier_id,
			pi_notification_category	=> pkg_common_util.v_inb_inv_rates_missing_cat,
			pi_notification_reason		=> pkg_common_util.v_inb_inv_rates_missing_msg,
			pi_market_user_id			=> pkg_load_inbound_invoices.fn_get_carrier_assigned_roleid(i.carrier_id)
		);
	END LOOP;

    COMMIT;

	--TAX Calculation Logic for INVOICE LEVEL
	FOR i IN (
		SELECT /*+ ALL_ROWS */ inv_id,
			 invoice_no,
			 carrier_id,
			 shiptype_id,
			 is_material_country,   --<<WAVE2 Requirement >>----
			 tax_level,
			 calculated_tax_per,
			 invoiced_cost,
			 net_amount_include_tax,
			 calculated_cost,
			 currency_id,
			 dest_ctry_id,
			 material_tax_percentage,
			 ship_mode_id
		FROM T_INB_INVOICE
	   WHERE     active_status = pkg_common_util.v_y_status
			 AND status = pkg_common_util.v_inv_verification_completed
			 AND inv_version = pkg_common_util.v_inb_inv_version_def
			 AND job_id = p_job_id
			 AND tax_level = 'H'
			--PRB0053005 Excluding the invoices which are not having PDF from revalidation
			AND invoice_file_name IS NOT NULL AND invoice_file_path IS NOT NULL
			AND NOT (carrier_id = 25 AND shiptype_id = 6)
			 --AND is_material_country = pkg_common_util.v_y_status
            AND NOT EXISTS
                (
                    SELECT 1
                    FROM   t_inb_inv_bl_line_item bl_item
                    WHERE  bl_item.inv_id=inv_id
                    AND    bl_item.calculated_cost is null
                )
            AND NOT EXISTS
                (
                    SELECT 1
                    FROM   t_inb_inv_cont_line_item cont_item
                    WHERE  cont_item.inv_id=inv_id
                    AND    cont_item.calculated_cost is null
                )
                  AND NOT EXISTS
                (
                    SELECT 1
                    FROM   t_inb_inv_so_line_item so_item
                    WHERE  so_item.inv_id=inv_id
                    AND so_item.calculated_cost is null
                )
	)
	LOOP
		BEGIN
          --<<WAVE2 Requirement >>----	Invoice Level
		   lv_calculated_tax_amount	:=NULL;
		   lv_tolerance_value		:=NULL;
		   lv_tolerance_check		:=NULL;
		   lv_tolerance_message		:=NULL;
			IF i.Calculated_Cost IS NOT NULL THEN
            --If there is difference between invoiced cost with calculated amount then only check tolerance logic
					IF i.Calculated_Cost<>i.invoiced_cost THEN
						--Tolerance Check with Calculated cost and invoiced cost
						lv_tolerance_check:=pkg_inb_inv_matching.fn_tolerance_check
											(
												pi_actual_inv_cost				=> i.invoiced_cost,
												pi_calculated_inv_cost			=> i.Calculated_Cost,
												pi_shiptype_id					=> NVL(i.shiptype_id,pkg_common_util.v_not_applicable_shiptype),
												pi_carrier_id					=> i.carrier_id,
												pi_currency_id					=> i.currency_id,
												po_tolerance_val				=> lv_tolerance_value
											);

						IF lv_tolerance_check = 1 THEN

							--lv_tolerance_message:='The Gross Amount <'||i.invoiced_cost||'> is incorrect';
							lv_tolerance_message:='Deviation in Total Cost|';
						END IF;
					END IF;
					--((Fetched tax percentage /100)*calculated cost)+calculated_cost
					lv_calculated_tax_amount:=((i.calculated_tax_per/100)*i.Calculated_Cost)+i.Calculated_Cost;

					IF lv_calculated_tax_amount<>i.net_amount_include_tax THEN
						--Tolerance Check with net amount with tax and calculated tax amount
						--Tolerance Check net amount with tax and calculated tax amount based on calculated cost...
						lv_tolerance_check:=pkg_inb_inv_matching.fn_tolerance_check
											(
												pi_actual_inv_cost				=> i.net_amount_include_tax,
												pi_calculated_inv_cost			=> lv_calculated_tax_amount,
												pi_shiptype_id					=> NVL(i.shiptype_id,pkg_common_util.v_not_applicable_shiptype),
												pi_carrier_id					=> i.carrier_id,
												pi_currency_id					=> i.currency_id,
												po_tolerance_val				=> lv_tolerance_value
											);

						IF lv_tolerance_check = 1 THEN
							--lv_tolerance_message:=lv_tolerance_message||'|'||'The Gross VAT Amount<'||i.net_amount_include_tax||'> is incorrect';
							lv_tolerance_message:=lv_tolerance_message||'|'||'Deviation in net Amount with Tax|';

							/*IF INSTR(','||lv_vat_applicable_countries||',',','||i.dest_ctry_id||',')>0 AND i.ship_mode_id=1 THEN
								lv_tolerance_message:=lv_tolerance_message||' Calculate VAT Percentage<'||i.calculated_tax_per||'%> is not same as Invoiced VAT percentage<'||i.material_tax_percentage||'%>';
							END IF;
							*/
						END IF;
					END IF;

            UPDATE t_inb_invoice
					SET    validation_notes = CASE WHEN lv_tolerance_message IS NOT NULL THEN RTRIM(LTRIM(validation_notes||'|'||lv_tolerance_message,'|'),'|') ELSE validation_notes END,
						   --error_status  = CASE WHEN lv_tolerance_message IS NOT NULL THEN pkg_common_util.v_y_status ELSE error_status END,
						   calculated_gross_vat_amount = lv_calculated_tax_amount
					WHERE  inv_id = i.inv_id;
					COMMIT;
			END IF;
		EXCEPTION
			WHEN OTHERS THEN
				NULL;
		END;
	END LOOP;

    -- Updating the event as completed

   pkg_common_util.pr_event_log
	(
		p_event_id           => v_event_id,
		p_process_id         => v_process_id,
		p_proc_name          => v_procedure_name,
		p_no_of_rec_proce    => v_no_of_rec_proces,
		p_status             => pkg_common_util.v_status_end,
		p_process_name       => v_interface_name,
		p_last_modified_by   => v_last_modified_by
	);
EXCEPTION
    WHEN OTHERS THEN
         -- Updating the event as error
         pkg_common_util.pr_event_log
		 (
			p_event_id           => v_event_id,
			p_process_id         => v_process_id,
			p_proc_name          => v_procedure_name,
			p_no_of_rec_proce    => v_no_of_rec_proces,
			p_error_message      => SUBSTR ( SQLERRM || ' , ' || DBMS_UTILITY.FORMAT_ERROR_BACKTRACE (), 0, 300),
			p_status             => pkg_common_util.v_status_error,
			p_process_name       => v_interface_name,
			p_last_modified_by   => v_last_modified_by
		);
END pr_cost_calculation;

/*-----------------------------------------------------------------------------------------
       NAME        : FN_DERIVE_UNITTYPE
       PURPOSE     : This function is used to derive UnitType based on ShipType , CostType
       REVISIONS   :
       VER            DATE                   AUTHOR             DESCRIPTION
       ---------  ----------            ---------------        -----------------------
       1.0        25/11/2015            Venkata Sudheer        Created this Function
    ---------------------------------------------------------------------------------------*/
FUNCTION fn_derive_unittype
(
	p_cost_type_id       INTEGER,
	p_shiptype_id        INTEGER,
	p_rates_id           VARCHAR2,
	p_shipment_date		 DATE
)
RETURN VARCHAR2
IS
	p_calc_units  VARCHAR2(100);
BEGIN
	 /* Derive UnitType from ShipType CostType Mapping */
	 SELECT DISTINCT calc_units INTO p_calc_units
	 FROM 	t_shiptype_costtype_mapping
	 WHERE cost_type_code =  cost_type_rec (p_cost_type_id)
		   AND shiptype_code = ship_type_rec (p_shiptype_id)
		   AND p_shipment_date BETWEEN shpt_date_valid_from and shpt_date_valid_to
           --AND active_status = pkg_common_util.v_y_status
		   AND rownum = 1;
   DBMS_OUTPUT.PUT_LINE('pkg_inb_inv_cost_calculation' || 'fn_derive_unittype'||' p_calc_units: '||p_calc_units);
	 /* Fetch Demurrage_Detention Flag        and Demurrage_Detention_Storage Flag from T_Inb_Rates table */
	 SELECT NVL (demurrage_detention, pkg_common_util.v_no_value), NVL (demurrage_detention_storage, pkg_common_util.v_no_value)
			INTO v_dem_det_comb, v_dem_det_storg_comb
	  FROM 	t_inb_rates
	  WHERE rates_id = v_rates_id
			AND   active_status = pkg_common_util.v_y_status;

	IF  p_calc_units = pkg_common_util.v_inb_inv_unit_dem_det	THEN
		/* If Demurrage_Detention Flag is Set to Y , transform unitType to Demurrage */
		p_calc_units := CASE v_dem_det_comb WHEN pkg_common_util.v_yes_value THEN  pkg_common_util.v_inb_inv_unit_demurrage END;

	ELSIF p_calc_units = pkg_common_util.v_inb_inv_unit_dem_det_storg 	THEN
		/* If Demurrage_Detention-Storage Flag is Set to Y , transform unitType to Demurrage */
		p_calc_units := CASE v_dem_det_storg_comb WHEN pkg_common_util.v_yes_value THEN pkg_common_util.v_inb_inv_unit_demurrage END;
	END IF;



	RETURN p_calc_units;
   DBMS_OUTPUT.PUT_LINE('pkg_inb_inv_cost_calculation' || 'fn_derive_unittype'||' p_calc_units: '||p_calc_units);
	EXCEPTION
		WHEN OTHERS THEN
		/* Added below code for displaying error_message in case of no data found for unittype*/
-- DBMS_OUTPUT.put_line(dbms_utility.format_error_backtrace);
--	v_err_msg := 'No Configuration available in t_shiptype_costtype_mapping '||SUBSTR ( SQLERRM ,1,200);

			RETURN p_calc_units;
END fn_derive_unittype ;

/*-------------------------------------------------------------------------------------
   NAME        : FN_DERIVE_COST
   PURPOSE     : This function is used for Cost calculation based on UnitRate , UnitType
   REVISIONS   :
   VER            DATE                   AUTHOR             DESCRIPTION
   ---------  ----------            ---------------        -----------------------
   1.0        25/11/2015            Venkata Sudheer        Created this Function
---------------------------------------------------------------------------------------*/
FUNCTION fn_derive_cost
(
	p_rates_id           VARCHAR2,
	p_calc_units         VARCHAR2,
	p_currency_id        NUMBER,
	p_container_type     VARCHAR2 DEFAULT NULL,
	p_split_ratio        NUMBER,
	p_chargeable_days    NUMBER,
	p_weight             NUMBER DEFAULT NULL,
	p_volume             NUMBER DEFAULT NULL,
	p_quantity           NUMBER DEFAULT NULL,
	p_shiptype_id		 NUMBER DEFAULT NULL,
    p_cost_type_id		 NUMBER DEFAULT NULL
)
	RETURN cost_rec
IS
	v_cost_rec cost_rec ;
	ex_invalid_unit EXCEPTION;
	PRAGMA EXCEPTION_INIT( ex_invalid_unit, -20001 );
    rate_start_date  DATE;
BEGIN
    DBMS_OUTPUT.PUT_LINE('Rate : '||p_rates_id||' p_calc_units: '||p_calc_units||' p_currency_id: '||p_currency_id);
    DBMS_OUTPUT.PUT_LINE('p_container_type : '||p_container_type||' p_split_ratio: '||p_split_ratio||' p_chargeable_days: '||p_chargeable_days);
    DBMS_OUTPUT.PUT_LINE('p_weight : '||p_weight||' p_volume: '||p_volume||' p_quantity: '||p_quantity);
    DBMS_OUTPUT.PUT_LINE('p_shiptype_id : '||p_shiptype_id||' p_cost_type_id: '||p_cost_type_id);
    DBMS_OUTPUT.PUT_LINE('RFC-202::: fn_derive_cost');

	   CASE
        /* Unit - PerContainer Calculation is based on
           1) Unit Rate fetched from t_inb_rates_details
           2) SplitRatio
           Cost = SplitRatio * UnitRate
        */
        WHEN p_calc_units = pkg_common_util.v_inb_inv_unit_percontainer  THEN
			DBMS_OUTPUT.PUT_LINE('RFC-202::: fn_derive_cost -- 4215 PerContainer');
            DBMS_OUTPUT.PUT_LINE('RFC-202::: p_rates_id- '||p_rates_id||' p_container_type- '||p_container_type||' p_calc_units- '||p_calc_units||' p_split_ratio- '||p_split_ratio||' p_currency_id- '||p_currency_id);
			SELECT unit_rate * p_split_ratio , unit_rate, null
			INTO v_cost_rec
			FROM t_inb_rates_details
			WHERE     rates_id = p_rates_id
			   --AND DECODE(p_shiptype_id,lv_lcl_shiptype_id,'-1',container_type) = DECODE(p_shiptype_id,lv_lcl_shiptype_id,'-1',p_container_type)
			  AND (CASE WHEN p_shiptype_id = lv_lcl_shiptype_id THEN '-1'
						 WHEN p_shiptype_id = lv_mcc_shiptype_id AND p_container_type='MCC/LCL' THEN '-1'
						 ELSE container_type END) =
					(CASE WHEN p_shiptype_id = lv_lcl_shiptype_id THEN '-1'
						  WHEN p_shiptype_id = lv_mcc_shiptype_id AND p_container_type='MCC/LCL' THEN '-1'
						  ELSE p_container_type END)
			   AND currency_id = p_currency_id
			   AND active_status = pkg_common_util.v_y_status
			   AND unit_type = p_calc_units;
             DBMS_OUTPUT.PUT_LINE('RFC-202::: fn_derive_cost -- 4230 PerContainer');


         /* Unit - Demurrage / Detention / PortStorage
           Calculation is based on
           1) Unit Rate for each slab the Chargeable days falls In
           2) SplitRatio
           Cost = SplitRatio * UnitRate
         */
        WHEN (   p_calc_units = pkg_common_util.v_inb_inv_unit_demurrage
               OR p_calc_units = pkg_common_util.v_inb_inv_unit_detention
               OR p_calc_units = pkg_common_util.v_inb_inv_unit_portstorage)  THEN

            SELECT start_date INTO rate_start_date
            FROM t_inb_rates WHERE rates_id=p_rates_id;

            IF rate_start_date >= pkg_common_util.v_start_date_new_ocean_tender THEN
				SELECT p_split_ratio * (p_chargeable_days - free_days) * unit_rate, unit_rate, NULL
				INTO v_cost_rec
				FROM 	t_inb_rates_details
				WHERE   rates_id = p_rates_id
				AND currency_id = p_currency_id
				AND unit_type = p_calc_units
				AND container_type = p_container_type
				AND active_status = pkg_common_util.v_y_status
				AND free_days <= p_chargeable_days;
            ELSE
				SELECT  p_split_ratio * SUM(( LEAST (p_chargeable_days, range_to) - (range_from - 1)) * unit_rate) , max(unit_rate), null
				INTO v_cost_rec
				FROM t_inb_rates_details
				WHERE rates_id = p_rates_id
				AND currency_id = p_currency_id
				AND unit_type = p_calc_units
				AND (CASE WHEN p_shiptype_id = lv_lcl_shiptype_id THEN '-1'
						  WHEN p_shiptype_id = lv_mcc_shiptype_id AND p_container_type='MCC/LCL' THEN '-1'
						  ELSE container_type END) =
					(CASE WHEN p_shiptype_id = lv_lcl_shiptype_id THEN '-1'
						  WHEN p_shiptype_id = lv_mcc_shiptype_id AND p_container_type='MCC/LCL' THEN '-1'
						  ELSE p_container_type END)
				AND active_status = pkg_common_util.v_y_status
				AND p_chargeable_days >= range_from;
             END IF;

          /* Unit - PerCBM
           Calculation is based on
           1) Unit Rate for each slab the Chargeable days falls In
           2) SplitRatio
           3) Greatest of Volume and Weight/1000
           Cost = SplitRatio * UnitRate *Volume
          */
        WHEN p_calc_units = pkg_common_util.v_inb_inv_unit_percbm  AND p_cost_type_id not in (1,13) THEN
			SELECT p_split_ratio * GREATEST (p_volume, p_weight / 1000,1) * unit_rate , unit_rate , flat_rate
			INTO v_cost_rec
            FROM t_inb_rates_details
            WHERE rates_id = p_rates_id
            AND currency_id = p_currency_id
            AND active_status = pkg_common_util.v_y_status
            AND unit_type = p_calc_units;
DBMS_OUTPUT.put_line('p_volume:'||p_volume);
         WHEN p_calc_units = pkg_common_util.v_inb_inv_unit_percbm AND p_cost_type_id in (1,13)  THEN
			SELECT p_split_ratio * GREATEST (p_volume, p_weight / 1000) * unit_rate , unit_rate , flat_rate
			INTO v_cost_rec
            FROM t_inb_rates_details
            WHERE rates_id = p_rates_id
            AND currency_id = p_currency_id
            AND active_status = pkg_common_util.v_y_status
            AND unit_type = p_calc_units;

         /* Unit - PerCBMrange
           Calculation is based on
           1) Unit Rate of the Range Volume or Weight/1000 falls in
           2) SplitRatio
           Cost = SplitRatio * UnitRate
          */
        WHEN p_calc_units = pkg_common_util.v_inb_inv_unit_per_cbmrange  THEN
			SELECT p_split_ratio * unit_rate , unit_rate , flat_rate
			INTO v_cost_rec
			FROM t_inb_rates_details
			WHERE  rates_id = p_rates_id
			AND currency_id = p_currency_id
			AND unit_type = p_calc_units
			AND active_status = pkg_common_util.v_y_status
			AND GREATEST (p_volume, p_weight / 1000,1) > range_from -- RangeFrom - Exclusive
			AND GREATEST (p_volume, p_weight / 1000,1) <= range_to; -- RangeTo - Inclusive
			/* Unit - PerCBMday
			Calculation is based on
			1) Unit Rate for each slab the Chargeable days falls In
			2) SplitRatio
			3) Greatest of Volume and Weight/1000
			Cost = SplitRatio * UnitRate * Volume
			*/
         WHEN p_calc_units = pkg_common_util.v_inb_inv_unit_per_cbmday THEN
            SELECT start_date INTO rate_start_date
            FROM t_inb_rates WHERE rates_id=p_rates_id;
			IF rate_start_date >= pkg_common_util.v_start_date_new_ocean_tender THEN
                DBMS_OUTPUT.put_line('Start > IF');
			/*	SELECT   p_split_ratio* (p_chargeable_days - range_from + 1) * GREATEST (p_volume, p_weight / 1000,1)* unit_rate , unit_rate, null
				INTO v_cost_rec
				FROM t_inb_rates_details
				WHERE  rates_id = p_rates_id
                AND currency_id = p_currency_id
                AND unit_type = p_calc_units
                AND active_status = pkg_common_util.v_y_status
			--	AND free_days <= p_chargeable_days
                and p_chargeable_days between range_from and range_to; */


                 SELECT   p_split_ratio* (p_chargeable_days - free_days) * GREATEST (p_volume, p_weight / 1000,1)* unit_rate , unit_rate, null
				INTO v_cost_rec
				FROM t_inb_rates_details
				WHERE  rates_id = p_rates_id
                AND currency_id = p_currency_id
                AND unit_type = p_calc_units
                AND active_status = pkg_common_util.v_y_status
				AND NVL(free_days,0) <= p_chargeable_days;

                 DBMS_OUTPUT.put_line('Start > IF END');


			ELSE
                DBMS_OUTPUT.put_line('Start > ELSE');
				SELECT   p_split_ratio* SUM ((  LEAST (p_chargeable_days, range_to) - (range_from - 1))* GREATEST (p_volume, p_weight / 1000,1)* unit_rate) , max(unit_rate), null
				INTO v_cost_rec
				FROM t_inb_rates_details
				WHERE  rates_id = p_rates_id
			    AND currency_id = p_currency_id
			    AND unit_type = p_calc_units
			    AND active_status = pkg_common_util.v_y_status
			    AND p_chargeable_days >= range_from;
			END IF;


          /* Unit - PerBL
           Calculation is based on
           1) Unit Rate
           2) SplitRatio
           3) Quantity
           Cost = SplitRatio * UnitRate * Qty
          */
         WHEN p_calc_units = pkg_common_util.v_inb_inv_unit_per_bl   THEN
			SELECT p_split_ratio * p_quantity * unit_rate  , unit_rate, null
			INTO v_cost_rec
			FROM t_inb_rates_details
			WHERE     rates_id = p_rates_id
			AND currency_id = p_currency_id
			AND active_status = pkg_common_util.v_y_status
			AND unit_type = p_calc_units;

         /* Unit - PerUnit
           Calculation is based on
           1) Unit Rate
           2) SplitRatio
           3) Quantity
           Cost = SplitRatio * UnitRate * Qty
          */
		WHEN p_calc_units = pkg_common_util.v_inb_inv_unit_per_unit 		THEN
			SELECT p_split_ratio * p_quantity * unit_rate  , unit_rate, null
			INTO v_cost_rec
			FROM t_inb_rates_details
			WHERE     rates_id = p_rates_id
			AND currency_id = p_currency_id
			AND active_status = pkg_common_util.v_y_status
			AND unit_type = p_calc_units;

          /* Unit - Percentage
              Unit_rate holds the percentage */
        WHEN p_calc_units = pkg_common_util.v_inb_inv_unit_percentage THEN
            DBMS_OUTPUT.PUT_LINE('RFC-202::: fn_derive_cost -- PERCENTAGE ::');
            SELECT unit_rate  , unit_rate, null
			INTO v_cost_rec
			FROM t_inb_rates_details
			WHERE     rates_id = p_rates_id
			AND currency_id = p_currency_id
			AND active_status = pkg_common_util.v_y_status
			AND unit_type = p_calc_units;
        ELSE
            -- Raise error if Unit Type derived from ShipTypeCostType Mapping is not available in the above calculations
            ----DBMS_OUTPUT.put_line('exxception...');
            RAISE_APPLICATION_ERROR ('-20001','Unit Type is not found ');
    END CASE;
    DBMS_OUTPUT.put_line(v_cost_rec.v_calc_cost||','||v_cost_rec.v_unit_rate||','||v_cost_rec.v_min_cost);
      -- Returns calculated cost
    DBMS_OUTPUT.PUT_LINE('RFC-202::: fn_derive_cost -- 4374 end of fn_derive_cost');
    RETURN v_cost_rec;
END fn_derive_cost;

/* RFC 219 */
FUNCTION fn_bl_no_check (
        shp_bl_no             IN   VARCHAR2,
        inv_bl_no             IN   VARCHAR2,
        shp_carrier_id        IN   NUMBER,
        shp_carrier_frwd_id   IN   NUMBER,
        inv_carrier_id        IN   NUMBER
    ) RETURN NUMBER IS
        return_count          NUMBER;
        v_bl_match            NUMBER;
        v_bl_match_1          NUMBER;
        v_invoice_bl_match    NUMBER;
        v_shipment_bl_match   NUMBER;
    BEGIN
        IF ( length(shp_bl_no) = length(inv_bl_no) AND ( shp_bl_no = inv_bl_no ) ) THEN
            return_count := 0;
        ELSIF length(inv_bl_no) < length(shp_bl_no) THEN
            SELECT
                COUNT(*)
            INTO v_bl_match
            FROM
                dual
            WHERE
                shp_bl_no IN (
                    SELECT
                        c.carrier_code || inv_bl_no
                    FROM
                        t_carrier c
                    WHERE
                        c.carrier_id IN (
                            inv_carrier_id
                        )
                );

            IF v_bl_match > 0 THEN
                return_count := 0;
            ELSE
                SELECT
                    COUNT(*)
                INTO v_invoice_bl_match
                FROM
                    dual
                WHERE
                    shp_bl_no IN (
                        SELECT
                            cmap.source_carrier_code || inv_bl_no
                        FROM
                            t_carrier_map   cmap,
                            t_carrier       c
                        WHERE
                            c.carrier_id IN (
                                inv_carrier_id
                            )
                            AND c.carrier_code = cmap.carrier_code
                    );

                IF v_invoice_bl_match > 0 THEN
                    return_count := 0;
                END IF;
            END IF;

        ELSIF length(shp_bl_no) < length(inv_bl_no) THEN
            SELECT
                COUNT(*)
            INTO v_bl_match_1
            FROM
                dual
            WHERE
                inv_bl_no IN (
                    SELECT
                        c.carrier_code || shp_bl_no
                    FROM
                        t_carrier c
                    WHERE
                        c.carrier_id IN (
                            shp_carrier_id,
                            shp_carrier_frwd_id
                        )
                );

            IF v_bl_match_1 > 0 THEN
                return_count := 0;
            ELSE
                SELECT
                    COUNT(*)
                INTO v_shipment_bl_match
                FROM
                    dual
                WHERE
                    inv_bl_no IN (
                        SELECT
                            cmap.source_carrier_code || shp_bl_no
                        FROM
                            t_carrier_map   cmap,
                            t_carrier       c
                        WHERE
                            c.carrier_id IN (
                                shp_carrier_id,
                                shp_carrier_frwd_id
                            )
                            AND c.carrier_code = cmap.carrier_code
                    );

                IF v_shipment_bl_match > 0 THEN
                    return_count := 0;
                END IF;
            END IF;

        ELSE
            return_count := 1;
        END IF;

        RETURN return_count;
    EXCEPTION
        WHEN OTHERS THEN
            RETURN 1;
END fn_bl_no_check;

/* CR 110 starts */
FUNCTION fn_calculate_cost_of_oc
(
	p_shiptype_id				t_inb_invoice.shiptype_id%TYPE,
	p_cost_type_id				t_inb_inv_cont_line_item.cost_type_id%TYPE,
	p_carrier_id				t_inb_invoice.carrier_id%TYPE,
	p_shipment_date				DATE,
	p_origin_port_id			t_inb_invoice.origin_port_id%TYPE,
	p_dest_port_id				t_inb_invoice.trans_dest_port_id%TYPE,
	p_final_dest_ctry_id		t_inb_invoice.final_dest_ctry_id%TYPE,
	p_final_dest_city			t_inb_invoice.final_dest_city_id%TYPE,
	p_inv_id					t_inb_invoice.inv_id%TYPE,
	p_inv_cont_id				t_inb_inv_cont_line_item.inv_cont_id%TYPE,
	p_currency_id				t_inb_inv_cont_line_item.currency_id%TYPE,
	p_split_ratio				t_inb_inv_cont_line_item.split_ratio%TYPE,
	p_chargeable_days			t_inb_inv_cont_line_item.chargeable_days%TYPE,
	p_cont_lne_itm_id			t_inb_inv_cont_line_item.cont_lne_itm_id%TYPE,
	p_volume					NUMBER,
	p_weight					NUMBER,
	p_container_type			VARCHAR2,
	p_service_level_id			NUMBER
)
RETURN cost_rec
IS
	v_cost_rec		cost_rec ;
	lv_qty 			NUMBER;
	lv_invoice_rate NUMBER;
	ex_no_rates  	EXCEPTION;
BEGIN
    DBMS_OUTPUT.put_line('---> '||4);
	pr_prepare_statement
	(
		p_shiptype_id             => p_shiptype_id,
		p_cost_type_id            => p_cost_type_id,
		p_carrier_id              => p_carrier_id,
		p_shipment_date           => p_shipment_date,
		p_origin_port_id          => p_origin_port_id,
		p_dest_port_id            => p_dest_port_id,
		p_final_dest_ctry_id      => p_final_dest_ctry_id,
		p_inv_id				  => p_inv_id,
		p_service_level_id		  => p_service_level_id
	);


	BEGIN
		IF p_cost_type_id = 20 THEN
			BEGIN
				EXECUTE IMMEDIATE RateCondition_stmt (p_shiptype_id || '#' || p_cost_type_id) INTO v_rates_id;
                EXCEPTION WHEN OTHERS THEN
				BEGIN
					SELECT RATE INTO lv_invoice_rate FROM T_INB_INV_CONT_LINE_ITEM
					WHERE CONT_LNE_ITM_ID = p_cont_lne_itm_id;

					IF p_shiptype_id = 7 THEN
						EXECUTE IMMEDIATE ' SELECT r.RATES_ID FROM T_INB_RATES r, T_INB_RATES_DETAILS rd
							WHERE r.RATES_ID = rd.RATES_ID
							AND r.active_status = ''Y'' AND rd.active_status = ''Y'' AND r.shiptype_id = :1
							AND r.carrier_id = :2
							AND to_date('''||p_shipment_date||''') BETWEEN r.start_date AND r.end_date
							AND r.cost_type_id = :3 AND r.discharge_port_id = :4
							AND rd.UNIT_RATE = :5
							AND GREATEST ('||v_volume||', '||v_weight||' / 1000,1) > rd.range_from
							AND GREATEST ('||v_volume||', '||v_weight||' / 1000,1) <= rd.range_to
							AND ROWNUM = 1 '
							INTO v_rates_id
							USING p_shiptype_id, p_carrier_id, p_cost_type_id, p_dest_port_id, lv_invoice_rate ;
					END IF;

				EXCEPTION WHEN OTHERS THEN
					NULL;
				END;
			END;
		ELSE
			EXECUTE IMMEDIATE RateCondition_stmt (p_shiptype_id || '#' || p_cost_type_id) INTO v_rates_id;
		END IF;

		v_calc_units := fn_derive_unittype (p_cost_type_id , p_shiptype_id, v_rates_id, p_shipment_date );
		lv_qty:=NULL;

		BEGIN
			SELECT  QTY INTO lv_qty
			FROM 	t_inb_inv_cont_line_item ss
			WHERE 	ss.inv_id = p_inv_id
			AND ss.inv_cont_id = p_inv_cont_id
			AND ss.cost_type_id = p_cost_type_id;
		EXCEPTION
			WHEN OTHERS THEN
			lv_qty:=NULL;
		END;


		v_cost_rec  :=
		fn_derive_cost
		(
			p_rates_id          => v_rates_id,
			p_calc_units        => v_calc_units,
			p_currency_id       => CASE WHEN p_final_dest_ctry_id = pkg_common_util.g_brazil_cntry_id AND p_cost_type_id = 13 THEN 2
									--WHEN p_final_dest_ctry_id = pkg_common_util.g_china_cntry_id THEN 2
									ELSE p_currency_id END,
			p_container_type    => p_container_type,
			p_split_ratio       => p_split_ratio,
			p_chargeable_days   => p_chargeable_days,
			p_volume            => p_volume,
			p_weight            => p_weight,
			p_quantity          => lv_qty,
			p_shiptype_id		=> p_shiptype_id,
            p_cost_type_id		=> p_cost_type_id
		);

	EXCEPTION WHEN OTHERS THEN
		IF (p_shiptype_id = 7 AND p_cost_type_id = 20) THEN
			SELECT 0,0,0 INTO v_cost_rec FROM DUAL;
		ELSE RAISE ex_no_rates;
		END IF;
	END;

RETURN v_cost_rec;
END fn_calculate_cost_of_oc;

FUNCTION fn_derive_dnd_rate
(
	pi_inv_id 			NUMBER,
	pi_cost_type_id		NUMBER,
	pi_container_no 	VARCHAR2
)
RETURN dnd_rec
	IS
		lv_shipment_date 		DATE;
		lv_master_bl_no 		VARCHAR2(50);
		lv_service_type_id 		NUMBER(10,0);
		lv_carrier_id			NUMBER(10,0);
		lv_origin_port_id 		NUMBER(10,0);
		lv_dest_port_id			NUMBER(10,0);
		lv_dest_rail_ramp_id	NUMBER(10,0);
		lv_final_dest_id		NUMBER(10,0);
		lv_market_user_id		NUMBER(10,0);
		lv_oncarr_mot			VARCHAR2(50);
		lv_edi_code				NUMBER(10,0);

		v_dnd_rec	dnd_rec;
	BEGIN
		DBMS_OUTPUT.PUT_LINE('fn_derive_dnd_rate called for InvId: '||pi_inv_id||' CostTypeId: '||pi_cost_type_id||' ContainerNo: '||pi_container_no);

		SELECT inv.service_type_id, inv.carrier_id, inv.shipment_date, inv.master_bl_no, invoice_owner_group,
			   origin_port_id, dest_port_id, final_dest_city_id, dest_railramp_port_id
		INTO lv_service_type_id, lv_carrier_id, lv_shipment_date, lv_master_bl_no, lv_market_user_id,
			 lv_origin_port_id, lv_dest_port_id, lv_final_dest_id, lv_dest_rail_ramp_id
		FROM t_inb_invoice inv
		WHERE inv.inv_id = pi_inv_id;

		DBMS_OUTPUT.PUT_LINE(' lv_service_type_id: '||lv_service_type_id||' lv_carrier_id: '||lv_carrier_id||' lv_shipment_date: '||lv_shipment_date
							||' lv_master_bl_no: '||lv_master_bl_no||' lv_market_user_id'||lv_market_user_id||' lv_origin_port_id: '||lv_origin_port_id
							||' lv_dest_port_idL '||lv_dest_port_id||' lv_final_dest_id: '||lv_final_dest_id||' lv_dest_rail_ramp_id: '||lv_dest_rail_ramp_id);



		IF lv_dest_rail_ramp_id IS NOT NULL THEN
			DBMS_OUTPUT.PUT_LINE('RFC-202::: 4-port lane with MOT : POL-POD-Dest.RailRamp-FD-OnCarriageMOT');
			v_dnd_rec.v_invoice_status 		:= NULL;
			v_dnd_rec.v_market_user_grp_id 	:= NULL;
			v_dnd_rec.v_error_message		:= NULL;
			v_dnd_rec.v_dest_rail_ramp_id 	:= lv_dest_rail_ramp_id;
			v_dnd_rec.v_oncarr_mot 			:= lv_oncarr_mot;

		ELSE
			SELECT EDI_COST_CODE INTO lv_edi_code
			FROM T_COSTCODE_MAPPING
			WHERE FIP_COST_TYPE_CODE IN (SELECT COST_TYPE_CODE FROM T_COSTTYPE WHERE COST_TYPE_ID = pi_cost_type_id)
			AND ROWNUM = 1;
			DBMS_OUTPUT.PUT_LINE('lv_edi_code: '||lv_edi_code);

			IF lv_service_type_id IS NULL THEN
				DBMS_OUTPUT.PUT_LINE('RFC-202.1::: Determining service type');
				BEGIN
					SELECT SERVICE_TYPE_ID INTO lv_service_type_id
					FROM (SELECT SERVICE_TYPE_ID, preference, RANK() OVER(ORDER BY preference asc) rank_
							FROM (	SELECT distinct r.SERVICE_TYPE_ID,
									CASE r.SERVICE_TYPE_ID
											WHEN 4 then 1
											WHEN 5 then 2
											ELSE 		3 END preference
									FROM T_INB_RATES r
									WHERE r.active_Status = pkg_common_util.v_y_status
									AND r.port_loading_id = lv_origin_port_id AND discharge_port_id = lv_dest_port_id AND final_dest_id = lv_final_dest_id
									AND r.carrier_id = lv_carrier_id
									AND r.shiptype_id = 6 AND r.cost_type_id = pi_cost_type_id
                                    AND lv_shipment_date BETWEEN r.START_DATE AND r.END_DATE
								 )
						  )
					WHERE rank_ = 1;
				EXCEPTION WHEN OTHERS THEN
					DBMS_OUTPUT.PUT_LINE('RFC-202.1::: Lane not contracted');
					-- This will eventually lead to Lane Not Contracted scenario in pipeline_rate_derive_cont function as POL-POD-FD combination doesn't exist
					v_dnd_rec.v_invoice_status 		:= NULL;
					v_dnd_rec.v_market_user_grp_id 	:= NULL;
					v_dnd_rec.v_error_message		:= NULL;
					v_dnd_rec.v_dest_rail_ramp_id 	:= NULL;
					v_dnd_rec.v_oncarr_mot 			:= NULL;
				END;
			END IF;

			IF lv_service_type_id IS NOT NULL AND (lv_service_type_id = 4 OR lv_service_type_id = 5) THEN
				DBMS_OUTPUT.PUT_LINE('RFC-202.1::: Finding OnCarriage invoice and its MOT....');
				BEGIN
					--Find other OnCarriage invoice in the system with same container number, shipment (master BL No).
					--Pick the OnCarriage MOT from that rate picked for the oncarriage cost, if not available, MOT from invoice itself
					--If multiple invoices and hence multiple MOTs found - return the MOT based on the preference order.
					SELECT DISTINCT OnCarMOT INTO lv_oncarr_mot
					FROM (SELECT OnCarMOT,preference, RANK() OVER(ORDER BY preference asc) rank_
						  FROM (SELECT OnCarMOT, (CASE OnCarMOT WHEN 'RAIL/TRUCK' THEN 1 WHEN 'RAIL' THEN 2  WHEN 'TRUCK' then 3 end) preference
								FROM (SELECT UPPER((CASE WHEN cont.rates_id is null then cont.oncarriage_trans_mode
												ELSE (SELECT ONCARRIAGE_TRANS_MODE FROM T_INB_RATES WHERE RATES_ID = CONT.RATES_ID) END)) OnCarMOT
									  FROM T_INB_INVOICE inv, T_INB_INV_CONT_LINE_ITEM cont
									  where inv.inv_id = cont.inv_id
									  and inv.inv_version = pkg_common_util.v_inb_inv_version_def and inv.active_status = pkg_common_util.v_y_status
									  and cont.inv_version = pkg_common_util.v_inb_inv_version_def and cont.active_status = pkg_common_util.v_y_status
									  and inv.shiptype_id = 6 and cont.cost_type_id = 20
									  and cont.oncarriage_trans_mode is not null
									  and inv.inv_credit_note_indicator = pkg_common_util.v_inv_indicator
									  and inv.is_cancelled_cn is null
									  and NVL(inv.invoice_status,-1) NOT IN (pkg_common_util.v_inv_duplicate_status,pkg_common_util.v_reject_invoice)
									  and inv.master_bl_no = lv_master_bl_no
									  and cont.container_no = pi_container_no
									  )
								)
						) where rank_ = 1;
				EXCEPTION WHEN OTHERS THEN
					DBMS_OUTPUT.PUT_LINE('RFC-202.1::: No OnCarriage invoice found');
					lv_oncarr_mot := NULL;
				END;

				IF lv_oncarr_mot IS NULL THEN
					DBMS_OUTPUT.PUT_LINE('RFC-202.1::: Assigning to FIP Inbound group');
					v_dnd_rec.v_invoice_status 		:= 5;
					v_dnd_rec.v_market_user_grp_id 	:= 5;
					v_dnd_rec.v_error_message		:= lv_edi_code || ' - Awaiting OnCarriage invoice for this shipment to proceed with cost calculation';
					v_dnd_rec.v_dest_rail_ramp_id 	:= NULL;
					v_dnd_rec.v_oncarr_mot 			:= NULL;
				ELSE
					DBMS_OUTPUT.PUT_LINE('RFC-202::: 3-port lane with MOT : POL-POD-FD-OnCarriageMOT');
					v_dnd_rec.v_invoice_status 		:= NULL;
					v_dnd_rec.v_market_user_grp_id 	:= NULL;
					v_dnd_rec.v_error_message		:= NULL;
					v_dnd_rec.v_dest_rail_ramp_id 	:= NULL;
					v_dnd_rec.v_oncarr_mot 			:= lv_oncarr_mot;
				END IF;
			ELSE
				DBMS_OUTPUT.PUT_LINE('RFC-202::: 3-port lane without MOT : POL-POD-FD');
				v_dnd_rec.v_invoice_status 		:= NULL;
				v_dnd_rec.v_market_user_grp_id 	:= NULL;
				v_dnd_rec.v_error_message		:= NULL;
				v_dnd_rec.v_dest_rail_ramp_id 	:= NULL;
				v_dnd_rec.v_oncarr_mot 			:= NULL;
			END IF;
		END IF;
		RETURN v_dnd_rec;
	EXCEPTION WHEN OTHERS THEN
		DBMS_OUTPUT.PUT_LINE('RFC-202::: Exception --'||SQLERRM);
		RETURN v_dnd_rec;

END fn_derive_dnd_rate;

/* CR 110 ends */



/* Pipeline Function to derive Cost Per BL Line Item */

   /*-------------------------------------------------------------------------------------
       NAME        : PIPELINE_RATE_DERIVE_BL
       PURPOSE     : This function is used for reading the Invoice line items and get the RatesId ,
                     UnitType and Calculated cost for each line item.
                     Pipeline is used to process the records faster with parallelism technique
       REVISIONS   :
       VER            DATE                   AUTHOR             DESCRIPTION
       ---------  ----------            ---------------        -----------------------
       1.0        9/12/2015            Venkata Sudheer        Created this Function
    ---------------------------------------------------------------------------------------*/
FUNCTION pipeline_rate_derive_bl(
p_source_data_bl IN DeriveRateId_bl_rct
) RETURN invoice_bl_rec_tb PIPELINED IS

          var_invoice_bl_rec invoice_bl_rec_ob := invoice_bl_rec_ob(NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,
																	NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,
																	NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,
																	NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,
																	NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL);
          f_DeriveRateId_bl_rec DeriveRateId_BL_tab;
          v_cost_rec cost_rec;
		  lv_error_message	VARCHAR2(500);
		  v_query_string  VARCHAR2(4000);
		  v_rates_cnt_excl_date 	NUMBER;
		  v_rates_cnt_excl_curr 	NUMBER;
		  v_rates_id_wo_shpdate		VARCHAR2(40);
		  le_exception 				EXCEPTION; --CR 137
          lv_new_shiptype           NUMBER ;
          le_exc_no_comasan         EXCEPTION;
          lv_service_type_err       EXCEPTION;
		  v_sum_inv_cost			NUMBER;
		  v_invoices_list			VARCHAR2(1000);
		  v_tolerance_check			NUMBER;
		  lv_tolerance_val  		VARCHAR2(200);
		  lv_invoice_rate			NUMBER;
          lv_service_type           VARCHAR2(10);
         -- lv_wht_applicable_dest_ctry VARCHAR2(200);

BEGIN
/*SELECT 	key_value INTO lv_wht_applicable_dest_ctry
FROM   	t_fia_config
WHERE  	key_category = 'WHT_COUNTRIES'
AND key_name = 'COUNTRIES';*/
         LOOP
          FETCH  p_source_data_bl BULK COLLECT INTO f_DeriveRateId_bl_rec LIMIT pkg_common_util.v_inb_batch_size;

          EXIT WHEN f_DeriveRateId_bl_rec.COUNT = 0 ;
DBMS_OUTPUT.put_line('bl_count'||f_DeriveRateId_bl_rec.COUNT);
          FOR idx IN 1 .. f_DeriveRateId_bl_rec.COUNT
          LOOP
          BEGIN
			DBMS_OUTPUT.PUT_LINE('Inside pipeline_rate_derive_bl');

             /* Reset values to be derived */
			 RateCondition_stmt.DELETE;
             v_rates_id        := NULL;
             v_calculated_cost := NULL;
             v_calc_units      := NULL;
             v_cost_rec        := NULL;
			 v_mcc_hub_id	   := NULL;
			 v_mcc_hub_code	   := NULL;
			 v_rates_cnt_excl_date := NULL;
			 v_rates_cnt_excl_curr := NULL;
			 v_rates_id_wo_shpdate := NULL;
			 lv_error_message	   :=NULL;
			 lv_invoice_rate  := NULL;
             lv_new_shiptype  :=f_DeriveRateId_bl_rec(idx).shiptype_id;--Moved here as a part of PRB0056313
             lv_service_type :=NULL;






            /* Derive Destination Region based on Country and Market mapping */
             SELECT /*+ result_cache */ region_id INTO v_dest_region_id
             FROM t_market
             WHERE market_id IN (SELECT market_id FROM t_country WHERE country_id = f_DeriveRateId_bl_rec(idx).final_dest_ctry_id);


                /* Derive MCC Hub code if ShipType is MCC */
			 IF f_DeriveRateId_bl_rec(idx).shiptype_id = pkg_common_util.v_inb_shiptype_mcc THEN
				v_mcc_hub_id:=f_DeriveRateId_bl_rec(idx).mcc_hub_id;
			  END IF;

                --RFC 166
                IF  f_DeriveRateId_bl_rec(idx).ship_mode_id = pkg_common_util.v_ocean_shipmode_1 THEN
					BEGIN
						IF f_DeriveRateId_bl_rec(idx).shiptype_id= 6
							AND (INSTR (','||v_origin_costtype||',' , ','||f_DeriveRateId_bl_rec(idx).cost_type_id||',') >0 or
                            f_DeriveRateId_bl_rec(idx).cost_type_id=301)
                             THEN

							SELECT CASE WHEN f_DeriveRateId_bl_rec(idx).cost_type_id =301 then 6
                            WHEN  Service_type = 'CY/CY' THEN 6 WHEN  Service_type = 'CFS/CY' THEN 7 ELSE NULL END,Service_type
							INTO lv_new_shiptype,lv_service_type
							FROM ( SELECT DISTINCT service_type Service_type FROM t_inb_inv_po inv_po,  t_inb_container cont
									WHERE inv_po.container_no = cont.container_no
									AND inv_po.bl_no = f_DeriveRateId_bl_rec(idx).bl_no
								   -- AND cont.container_no = f_DeriveRateId_bl_rec(idx).container_no
									AND inv_po.inv_id=f_DeriveRateId_bl_rec(idx).inv_id
									AND inv_po.active_status='Y'
									AND cont.active_status='Y'
									AND ROWNUM=1);
						END IF;
                         DBMS_OUTPUT.PUT_LINE('lv_new_shiptype : '||lv_new_shiptype);
                         DBMS_OUTPUT.PUT_LINE('lv_service_type : '||lv_service_type);

                 /*       DBMS_OUTPUT.put_line('lv_service_type: '||lv_service_type||','||f_DeriveRateId_bl_rec(idx).shiptype_id||','||f_DeriveRateId_bl_rec(idx).cost_type_id);
                        lv_service_type:='CFS';
                        IF f_DeriveRateId_bl_rec(idx).shiptype_id= 6 AND f_DeriveRateId_bl_rec(idx).cost_type_id=301
                        and (lv_service_type <> 'CFS/CY' or lv_service_type is null) THEN
                         DBMS_OUTPUT.put_line('lv_service_type inside: '||lv_service_type);
                         RAISE lv_service_type_err;

                        END IF;*/

					EXCEPTION  WHEN OTHERS THEN
						RAISE le_exc_no_comasan;
					END;
                /*
                 DBMS_OUTPUT.put_line('--> lv_service_type: '||lv_service_type||','||f_DeriveRateId_bl_rec(idx).shiptype_id||','||f_DeriveRateId_bl_rec(idx).cost_type_id);
                        IF f_DeriveRateId_bl_rec(idx).shiptype_id= 6 AND f_DeriveRateId_bl_rec(idx).cost_type_id=301
                        and (lv_service_type <> 'CFS/CY' or lv_service_type is null) THEN
                         DBMS_OUTPUT.put_line('lv_service_type inside: '||lv_service_type);
                         RAISE lv_service_type_err;

                        END IF;

                */

                 DBMS_OUTPUT.put_line('--> lv_service_type: '||lv_service_type||','||f_DeriveRateId_bl_rec(idx).shiptype_id||','||f_DeriveRateId_bl_rec(idx).cost_type_id);
                        IF f_DeriveRateId_bl_rec(idx).cost_type_id=301 and (lv_service_type <> 'CFS/CY' or lv_service_type is null) THEN
                            DBMS_OUTPUT.put_line('ENTERED');
                         RAISE lv_service_type_err;

                        END IF;
                        /* Preparing Statement to derive RateId for ShipType , CostType combination */
                   -- DBMS_OUTPUT.put_line('5151:'||f_DeriveRateId_bl_rec(idx).service_level_id);
                   DBMS_OUTPUT.put_line('---> '||5);
					pr_prepare_statement (
						p_shiptype_id             => lv_new_shiptype,
						p_cost_type_id            => f_DeriveRateId_bl_rec(idx).cost_type_id,
						p_carrier_id              => CASE WHEN f_DeriveRateId_bl_rec(idx).shiptype_id = 6 AND f_DeriveRateId_bl_rec(idx).cost_type_id = 31 THEN f_DeriveRateId_bl_rec(idx).carrier_shpt --RFC 163
                                                     ELSE f_DeriveRateId_bl_rec(idx).carrier_id END,
						p_shipment_date           => f_DeriveRateId_bl_rec(idx).shipment_date,
						p_origin_port_id          => f_DeriveRateId_bl_rec(idx).origin_port_id,
						p_dest_port_id            => f_DeriveRateId_bl_rec(idx).dest_port_id,
						p_final_dest_ctry_id      => f_DeriveRateId_bl_rec(idx).final_dest_ctry_id,
						p_origin_ctry_id          => f_DeriveRateId_bl_rec(idx).origin_ctry_id,
						p_dest_region_id          => v_dest_region_id,
						p_factory_id              => f_DeriveRateId_bl_rec(idx).factory_id,
						p_mcc_hub_code            => v_mcc_hub_code,
						p_mcc_hub_id              => v_mcc_hub_id,
						p_oncarriage_trans_mode   => f_DeriveRateId_bl_rec(idx).oncarriage_trans_mode,
						p_inv_id				  => f_DeriveRateId_bl_rec(idx).inv_id,
						p_ship_mode_id			  => f_DeriveRateId_bl_rec(idx).ship_mode_id,
						p_service_level_id		  => f_DeriveRateId_bl_rec(idx).service_level_id
					);

                   --RFC-137 -202
				   IF RateCondition_stmt (lv_new_shiptype || '#' || f_DeriveRateId_bl_rec(idx).cost_type_id)=gv_no_cal_logic
						OR RateCondition_stmt (lv_new_shiptype || '#' || f_DeriveRateId_bl_rec(idx).cost_type_id)= gv_lane_not_contracted
						THEN
						RAISE le_exception;
					END IF;

                   -- DBMS_OUTPUT.PUT_LINE('----> v_rates_id: '||RateCondition_stmt (lv_new_shiptype || '#' || f_DeriveRateId_bl_rec(idx).cost_type_id));
					/*Fetching RateId from T_Inb_rates table for the appropriate combination of parameters using ShipType and CostType */
					EXECUTE IMMEDIATE RateCondition_stmt (lv_new_shiptype || '#' || f_DeriveRateId_bl_rec(idx).cost_type_id)
							INTO v_rates_id;

					DBMS_OUTPUT.PUT_LINE('pipeline_rate_derive_bl::: v_rates_id: '||v_rates_id);

					/* Fetch Container Type based to find rates perContainer*/
					BEGIN
						-- Comment : To be checked by Ashish
						SELECT 	DISTINCT conttype_for_rate_calc
						INTO 	v_container_type
						FROM 	t_inb_inv_po inv_po,
								t_inb_inv_container inv_cont,
								t_container cont
						WHERE   inv_po.inv_id = f_DeriveRateId_bl_rec(idx).inv_id
								AND inv_po.bl_no = f_DeriveRateId_bl_rec(idx).bl_no
								AND inv_po.container_no = inv_cont.container_no
								AND inv_cont.container_type_id = cont.container_id
								AND inv_cont.inv_id = f_DeriveRateId_bl_rec(idx).inv_id;
					EXCEPTION
						WHEN OTHERS THEN
						v_container_type:='MCC/LCL';
					END ;

					/* Deriving Unit Type for calulcating cost */
					v_calc_units := fn_derive_unittype (f_DeriveRateId_bl_rec(idx).cost_type_id ,
														lv_new_shiptype,
														v_rates_id,
														f_DeriveRateId_bl_rec(idx).shipment_date
														);

                   /* Calculate Cost based on Ratesid , UnitType , ContainerType , SplitRatio , Volume/Qty */
				   --For Brazil Country and Cost type OF rates are in USD, So for this country and cost type combination currency should be USD...
					v_cost_rec := fn_derive_cost
					(
                        p_rates_id          => v_rates_id,
                        p_calc_units        => v_calc_units,
                        p_currency_id       => CASE WHEN f_DeriveRateId_bl_rec(idx).final_dest_ctry_Id = pkg_common_util.g_brazil_cntry_id AND f_DeriveRateId_bl_rec(idx).cost_type_id = 13 THEN 2
													--WHEN f_DeriveRateId_bl_rec(idx).final_dest_ctry_Id = pkg_common_util.g_china_cntry_id THEN 2
												ELSE f_DeriveRateId_bl_rec(idx).currency_id END, --<<WAVE2 Requirement >>---- CR6.26 For China
                        p_container_type    => v_container_type,
                        p_split_ratio       => f_DeriveRateId_bl_rec(idx).split_ratio,
                        p_chargeable_days   => f_DeriveRateId_bl_rec(idx).chargeable_days,
                        p_quantity          => f_DeriveRateId_bl_rec(idx).qty,
						p_shiptype_id		=> lv_new_shiptype,
                        p_cost_type_id		=> f_DeriveRateId_bl_rec(idx).cost_type_id
					);
					/*  Status of Record is Set to Success (Y) */
						var_invoice_bl_rec.process_status        := 'Y';

                        DBMS_OUTPUT.PUT_LINE('pipeline_rate_derive_bl-- v_cost_rec: '||v_cost_rec.v_calc_cost);
					  /*RFC-151 For Maersk Line FCL invoices, for line items with non-null split ratio, consider auto approval of invoice
 					  comparing sum of invoiced costs of invoices with same BL number, cost type with the current invoice's calculated rate.
					  If sum(invoiced_cost) <= calculated_rate ===> eligible for auto-approval, else CN-Auto Requested */
						IF f_DeriveRateId_bl_rec(idx).carrier_id = 25 AND f_DeriveRateId_bl_rec(idx).shiptype_id = 6
							AND f_DeriveRateId_bl_rec(idx).split_ratio IS NOT NULL
							AND INSTR(','||PKG_LOAD_INBOUND_INVOICES.gv_calcunits_excl_link||',' , v_calc_units) > 0	THEN
                            DBMS_OUTPUT.PUT_LINE('----> Invoices List Check');
							EXECUTE IMMEDIATE 'SELECT SUM(INVOICED_COST), LISTAGG(invoice_no, '','') WITHIN GROUP (ORDER BY invoice_no)
							FROM T_INB_INV_BL_LINE_ITEM bl
							WHERE BL_NO = :1  AND SPLIT_RATIO IS NOT NULL AND bl.COST_TYPE_ID = :2
							AND bl.inv_version = :3 AND bl.ACTIVE_STATUS = :4
							AND EXISTS (SELECT 1 FROM T_INB_INVOICE inv
										WHERE inv.INV_ID = bl.INV_ID
										AND inv.inv_version = :5 AND inv.ACTIVE_STATUS = :6
										AND inv.INV_CREDIT_NOTE_INDICATOR = :7
										AND inv.IS_CANCELLED_CN IS NULL
										AND inv.CARRIER_ID = 25 AND inv.SHIPTYPE_ID = 6
										)
							AND bl.BL_LNE_ITM_ID <= :8
							'
							INTO v_sum_inv_cost, v_invoices_list
							USING f_DeriveRateId_bl_rec(idx).bl_no, f_DeriveRateId_bl_rec(idx).cost_type_id,
								  pkg_common_util.v_inb_inv_version_def , pkg_common_util.v_y_status,
								  pkg_common_util.v_inb_inv_version_def , pkg_common_util.v_y_status,
								  pkg_common_util.v_inv_indicator, f_DeriveRateId_bl_rec(idx).bl_lne_itm_id;


							v_tolerance_check:= NULL;

							v_tolerance_check := pkg_inb_inv_matching.fn_tolerance_check(
												pi_actual_inv_cost		=> v_sum_inv_cost,
												pi_calculated_inv_cost	=> v_cost_rec.v_unit_rate,
												pi_shiptype_id			=> f_DeriveRateId_bl_rec(idx).shiptype_id,
												pi_carrier_id			=> f_DeriveRateId_bl_rec(idx).carrier_id,
												pi_currency_id			=> f_DeriveRateId_bl_rec(idx).currency_id,
												po_tolerance_val		=> lv_tolerance_val
												);

							SELECT RATE INTO lv_invoice_rate
							FROM T_INB_INV_BL_LINE_ITEM
							WHERE BL_LNE_ITM_ID = f_DeriveRateId_bl_rec(idx).bl_lne_itm_id;

							IF v_tolerance_check = 0 THEN
								/* Sum of invoiced costs has not crossed the unit rate. Invoice is eligible for auto approval.
								  Calculated cost is set in ratio of invoiced rate and invoiced cost*/
								v_cost_rec.v_calc_cost := (f_DeriveRateId_bl_rec(idx).invoiced_cost / lv_invoice_rate) * v_cost_rec.v_unit_rate;
							ELSE
								/* Sum of invoiced costs has crossed the unit rate. Invoice would be CN Auto Requested.
								   Calculated cost is set in ratio of invoiced rate and invoiced cost */
								v_cost_rec.v_calc_cost := (f_DeriveRateId_bl_rec(idx).invoiced_cost / lv_invoice_rate) * v_cost_rec.v_unit_rate;
								v_invoices_list := REPLACE(v_invoices_list,f_DeriveRateId_bl_rec(idx).invoice_no,'');
								v_invoices_list := REPLACE(v_invoices_list,',,',',');
								lv_error_message:='Already invoiced with invoices: '||v_invoices_list;
							END IF;
						END IF;
						/*RFC-151 logic ends */

				ELSE
					--For AIR and Truck
                    --CR 118 - Split ratio (pi_split_ratio) is added
					sp_cost_calculation_air_truck
					(
                        pi_inv_id                   => f_DeriveRateId_bl_rec(idx).inv_id,
                        pi_lne_itm_id               => f_DeriveRateId_bl_rec(idx).bl_lne_itm_id,
						pi_cost_type_id				=> f_DeriveRateId_bl_rec(idx).cost_type_id,
						pi_ship_mode_id				=> f_DeriveRateId_bl_rec(idx).ship_mode_id,
						pi_carrier_id				=> f_DeriveRateId_bl_rec(idx).carrier_id,
						pi_shiptype_id				=> f_DeriveRateId_bl_rec(idx).shiptype_id,
						pi_trans_origin_port_id		=> f_DeriveRateId_bl_rec(idx).origin_port_id,
						pi_trans_dest_port_id		=> f_DeriveRateId_bl_rec(idx).dest_port_id,
						pi_trans_final_dest_port_id	=> f_DeriveRateId_bl_rec(idx).trans_final_dest_city,
						pi_shipment_date			=> f_DeriveRateId_bl_rec(idx).shipment_date,
						pi_qty						=> f_DeriveRateId_bl_rec(idx).qty,
						pi_actual_weight			=> f_DeriveRateId_bl_rec(idx).actual_weight,
						pi_chargable_weight			=> f_DeriveRateId_bl_rec(idx).chargable_weight,
						pi_chargable_days			=> f_DeriveRateId_bl_rec(idx).chargeable_days,
						pi_ata_flag					=> CASE WHEN f_DeriveRateId_bl_rec(idx).ata_flag ='ZZ' THEN 1
															WHEN f_DeriveRateId_bl_rec(idx).ata_flag='G2' THEN 0 END,
						pi_currency_id				=> f_DeriveRateId_bl_rec(idx).currency_id,
						pi_volume					=> f_DeriveRateId_bl_rec(idx).volume,
                        pi_split_ratio              => f_DeriveRateId_bl_rec(idx).split_ratio,
						po_rates_id					=> v_rates_id,
						po_unit_rate				=> v_cost_rec.v_unit_rate,
						po_calculated_cost			=> v_cost_rec.v_calc_cost,
						po_error_message			=> lv_error_message,
						po_unittype					=> v_calc_units,
						po_rates_cnt_excl_shpdate 	=> v_rates_cnt_excl_date,
						po_rates_cnt_excl_curr 		=> v_rates_cnt_excl_curr
					);
                    DBMS_OUTPUT.put_line('AFTER sp_cost_calculation_air_truck');
					/*  Status of Record is Set to Success (Y) */
					var_invoice_bl_rec.process_status        := 'Y';
                END IF;
               -- DBMS_OUTPUT.put_line('exchange check: ' ||f_DeriveRateId_bl_rec(idx).final_dest_ctry_Id||' '||lv_exchange_rate_min_cn||' '||lv_exchange_rate_max_cn||' '||f_DeriveRateId_bl_rec(idx).exchange_rate||' '||f_DeriveRateId_bl_rec(idx).invoiced_cost||' '||f_DeriveRateId_bl_rec(idx).exchange_rate);
				 --Exchange rate tolerance check---
				 IF f_DeriveRateId_bl_rec(idx).final_dest_ctry_Id = pkg_common_util.g_brazil_cntry_id AND f_DeriveRateId_bl_rec(idx).cost_type_id = 13 THEN
					--Exchange should be in configured limits
					IF f_DeriveRateId_bl_rec(idx).exchange_rate>=lv_exchange_rate_min AND f_DeriveRateId_bl_rec(idx).exchange_rate<=lv_exchange_rate_max THEN
						var_invoice_bl_rec.invoiced_exchange_net_amount 		  := ROUND(f_DeriveRateId_bl_rec(idx).invoiced_cost/f_DeriveRateId_bl_rec(idx).exchange_rate,2);
					END IF;
				ELSIF f_DeriveRateId_bl_rec(idx).final_dest_ctry_Id = pkg_common_util.g_china_cntry_id THEN
				--	IF f_DeriveRateId_bl_rec(idx).exchange_rate>=lv_exchange_rate_min_cn AND f_DeriveRateId_bl_rec(idx).exchange_rate<=lv_exchange_rate_max_cn THEN
				--		var_invoice_bl_rec.invoiced_exchange_net_amount 		  := ROUND(f_DeriveRateId_bl_rec(idx).invoiced_cost/f_DeriveRateId_bl_rec(idx).exchange_rate,2);
					--IF f_DeriveRateId_bl_rec(idx).exchange_rate>=lv_exchange_rate_min_cn AND f_DeriveRateId_bl_rec(idx).exchange_rate<=lv_exchange_rate_max_cn THEN
						var_invoice_bl_rec.invoiced_exchange_net_amount 		  := ROUND(f_DeriveRateId_bl_rec(idx).invoiced_cost,2);

                	--END IF;
                    DBMS_OUTPUT.put_line('var_invoice_bl_rec.invoiced_exchange_net_amount:'||var_invoice_bl_rec.invoiced_exchange_net_amount);
				 END IF;
           -- commit;
          EXCEPTION
                WHEN lv_service_type_err THEN
                DBMS_OUTPUT.PUT_LINE('EXCEPTION for service type'||f_DeriveRateId_bl_rec(idx).inv_id||','||f_DeriveRateId_bl_rec(idx).invoice_no);
                        lv_error_message:='B/L fee at Destination';

            WHEN le_exception THEN
					--RFC-137 -202
					lv_error_message:=RateCondition_stmt (lv_new_shiptype || '#' || f_DeriveRateId_bl_rec(idx).cost_type_id);
                WHEN le_exc_no_comasan THEN
                    DBMS_OUTPUT.PUT_LINE('5. v_err_msg : ');
                    lv_error_message:='Shipment Data not found';
				WHEN OTHERS THEN
				DBMS_OUTPUT.PUT_LINE('EXCEPTION in pipeline_rate_derive_bl :: '||SQLERRM||' Rate ID: '||v_rates_id);

			  /*  Status of Record is Set to Failure (N) */
				var_invoice_bl_rec.process_status        := 'N';
				IF v_rates_id IS NULL THEN
				--CR66+69 scenario 10 and 20
                    BEGIN
						v_query_string := RateCondition_stmt (f_DeriveRateId_bl_rec(idx).shiptype_id || '#' || f_DeriveRateId_bl_rec(idx).cost_type_id);
                        v_query_string := REPLACE(v_query_string, 'AND to_date('''|| f_DeriveRateId_bl_rec(idx).shipment_date|| ''') BETWEEN start_date AND end_date', '');
						DBMS_OUTPUT.PUT_LINE('pipeline_rate_derive_bl-- query w/o shpt date:: '||v_query_string);
                        EXECUTE IMMEDIATE v_query_string INTO v_rates_id_wo_shpdate;
                        IF v_rates_id_wo_shpdate IS NOT NULL THEN
                            lv_error_message := gv_validity_period;
                        END IF;
                    EXCEPTION
                        WHEN TOO_MANY_ROWS THEN	lv_error_message := gv_validity_period;
                        WHEN OTHERS	THEN	lv_error_message := gv_lane_not_contracted;
                    END;
					DBMS_OUTPUT.PUT_LINE('pipeline_rate_derive_bl-- lv_error_message -- '||lv_error_message);
                END IF;
          END;


                    /* Load the contents of Record to Bl line item object */
                  DBMS_OUTPUT.put_line('v_cost_rec.v_calc_cost : '||v_cost_rec.v_calc_cost);
                    var_invoice_bl_rec.inv_id                 := f_DeriveRateId_bl_rec(idx).inv_id;
                    var_invoice_bl_rec.invoice_no             := f_DeriveRateId_bl_rec(idx).invoice_no;
                    var_invoice_bl_rec.bl_lne_itm_id          := f_DeriveRateId_bl_rec(idx).bl_lne_itm_id;
                    var_invoice_bl_rec.bl_no                  := f_DeriveRateId_bl_rec(idx).bl_no;
                    var_invoice_bl_rec.incoterm_id            := f_DeriveRateId_bl_rec(idx).incoterm_id;
                    var_invoice_bl_rec.shiptype_id            := lv_new_shiptype;
                    var_invoice_bl_rec.carrier_id             := f_DeriveRateId_bl_rec(idx).carrier_id ;
                    var_invoice_bl_rec.cost_type_id           := f_DeriveRateId_bl_rec(idx).cost_type_id;
                    var_invoice_bl_rec.currency_id            := f_DeriveRateId_bl_rec(idx).currency_id;
                    var_invoice_bl_rec.ship_mode_id           := f_DeriveRateId_bl_rec(idx).ship_mode_id;
                    var_invoice_bl_rec.final_dest_ctry_id     := f_DeriveRateId_bl_rec(idx).final_dest_ctry_id;
                    var_invoice_bl_rec.origin_ctry_id         := f_DeriveRateId_bl_rec(idx).origin_ctry_id;
                    var_invoice_bl_rec.dest_port_id           := f_DeriveRateId_bl_rec(idx).dest_port_id;
                    var_invoice_bl_rec.origin_port_id         := f_DeriveRateId_bl_rec(idx).origin_port_id;
                    var_invoice_bl_rec.factory_id             := f_DeriveRateId_bl_rec(idx).factory_id;
                    var_invoice_bl_rec.shipment_date          := f_DeriveRateId_bl_rec(idx).shipment_date;
                    var_invoice_bl_rec.oncarriage_trans_mode  := f_DeriveRateId_bl_rec(idx).oncarriage_trans_mode;
                    var_invoice_bl_rec.split_ratio            := f_DeriveRateId_bl_rec(idx).split_ratio;
                    var_invoice_bl_rec.chargeable_days        := f_DeriveRateId_bl_rec(idx).chargeable_days;
                    var_invoice_bl_rec.qty                    := f_DeriveRateId_bl_rec(idx).qty;
                    var_invoice_bl_rec.error_status           := f_DeriveRateId_bl_rec(idx).error_status;
                    var_invoice_bl_rec.status                 := f_DeriveRateId_bl_rec(idx).status;
                    var_invoice_bl_rec.active_status          := f_DeriveRateId_bl_rec(idx).active_status;
                    var_invoice_bl_rec.container_type         := v_container_type;
                    var_invoice_bl_rec.dest_region_id         := v_dest_region_id;
                    var_invoice_bl_rec.mcc_hub_code           := v_mcc_hub_code;
                    var_invoice_bl_rec.mcc_hub_id             := v_mcc_hub_id;
                    var_invoice_bl_rec.rates_id               := v_rates_id;
                    var_invoice_bl_rec.rate_qualifier         := v_calc_units;
                    var_invoice_bl_rec.calculated_cost        := v_cost_rec.v_calc_cost;
                    var_invoice_bl_rec.calculated_rate        := v_cost_rec.v_unit_rate;
					--<<WAVE2 Requirement >>----
                    var_invoice_bl_rec.is_material_country    := f_DeriveRateId_bl_rec(idx).is_material_country;
                    var_invoice_bl_rec.tax_level        	  := f_DeriveRateId_bl_rec(idx).tax_level;
                    var_invoice_bl_rec.calculated_tax_per     := f_DeriveRateId_bl_rec(idx).calculated_tax_per;
					var_invoice_bl_rec.invoiced_cost     	  := f_DeriveRateId_bl_rec(idx).invoiced_cost;
					var_invoice_bl_rec.net_amount_include_tax := f_DeriveRateId_bl_rec(idx).net_amount_include_tax;
					var_invoice_bl_rec.dest_ctry_Id 		  := f_DeriveRateId_bl_rec(idx).dest_ctry_Id;
					var_invoice_bl_rec.exchange_rate 		  := f_DeriveRateId_bl_rec(idx).exchange_rate;
					--Phase II
					var_invoice_bl_rec.volume				:= f_DeriveRateId_bl_rec(idx).volume;
					var_invoice_bl_rec.chargable_weight		:= f_DeriveRateId_bl_rec(idx).chargable_weight;
					var_invoice_bl_rec.actual_weight		:= f_DeriveRateId_bl_rec(idx).actual_weight;
					var_invoice_bl_rec.trans_final_dest_city:= f_DeriveRateId_bl_rec(idx).trans_final_dest_city;
					var_invoice_bl_rec.ata_flag				:= f_DeriveRateId_bl_rec(idx).ata_flag;
					--CR66+69 changes
					var_invoice_bl_rec.error_message		:= CASE WHEN INSTR(lv_error_message,'volume') >0 THEN 'volume is 0'
                                                                   -- WHEN INSTR(lv_error_message,'shipment Data')>0 THEN 'Shipment Data not found'
                                                                    ELSE lv_error_message || CASE WHEN v_rates_cnt_excl_date = 0 THEN '| '||gv_lane_not_contracted
																								 WHEN v_rates_cnt_excl_date > 0 THEN '| '||gv_validity_period  END
																				|| CASE WHEN v_rates_cnt_excl_curr > 0 THEN '| invoice currency' END
                                                               END;
                    var_invoice_bl_rec.carrier_shpt			:= f_DeriveRateId_bl_rec(idx).carrier_shpt; --RFC 163
                    var_invoice_bl_rec.shiptype_id_line     := CASE WHEN lv_new_shiptype = f_DeriveRateId_bl_rec(idx).shiptype_id THEN NULL ELSE lv_new_shiptype END;

                    DBMS_OUTPUT.put_line('var_invoice_bl_rec.carrier_shpt : '||var_invoice_bl_rec.carrier_shpt);
					/* Make the object as Record type to   return as a Row object for Bulk Updates */
                    PIPE ROW (var_invoice_bl_rec);
                    DBMS_OUTPUT.put_line('before cal for bl');
 /*IF INSTR(','||lv_wht_applicable_dest_ctry||',',','||f_DeriveRateId_bl_rec (idx).final_dest_ctry_id||',')>0
            THEN
            DBMS_OUTPUT.put_line('WHT cal for bl');
update T_INB_INV_BL_LINE_ITEM bl set wht_indicator=(select t.WHT_INDICATOR from t_tax_validation t where t.DESTINATION_COUNTRY=f_DeriveRateId_bl_rec(idx).final_dest_ctry_id
                                                 and INSTR(','||lv_wht_applicable_dest_ctry||',',','||f_DeriveRateId_bl_rec(idx).final_dest_ctry_id||',')>0
                                                and t.COST_TYPE_ID=bl.COST_TYPE_ID )
                                                where bl.inv_id=f_DeriveRateId_bl_rec(idx).inv_id and  bl.COST_TYPE_ID=f_DeriveRateId_bl_rec(idx).COST_TYPE_ID;
        commit;

  update T_INB_INV_BL_LINE_ITEM set wht_base_amt=(case  wht_indicator when 'Y' then invoiced_cost
                                                              when 'N' then 0
                                                              else null end)
    where inv_id=f_DeriveRateId_bl_rec(idx).inv_id and COST_TYPE_ID=f_DeriveRateId_bl_rec(idx).COST_TYPE_ID;
    commit;
END IF;*/
            END LOOP;

          END LOOP;

          CLOSE p_source_data_bl;
          /* Return the entire Pipeline data */
          RETURN;

  END;


/* Pipeline Function to derive Cost Per Container Line Item */

/*-------------------------------------------------------------------------------------
       NAME        : PIPELINE_RATE_DERIVE_CONT
       PURPOSE     : This function is used for reading the Invoice line items and get the RatesId ,
                     UnitType and Calculated cost for each line item.
                     Pipeline is used to process the records faster with parallelism technique
       REVISIONS   :
       VER            DATE                   AUTHOR             DESCRIPTION
       ---------  ----------            ---------------        -----------------------
       1.0        9/12/2015            Venkata Sudheer        Created this Function
    ---------------------------------------------------------------------------------------*/
FUNCTION pipeline_rate_derive_cont(
p_source_data_cont IN DeriveRateId_cont_rct
) RETURN invoice_cont_rec_tb PIPELINED IS


          var_invoice_cont_rec invoice_cont_rec_ob := invoice_cont_rec_ob(NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,
																		  NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,
																		  NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,
																		  NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,
																		  NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL);
          f_DeriveRateId_cont_rec DeriveRateId_Cont_tab;
          v_cost_rec cost_rec;
		  v_cost_rec_of_ctry_us	cost_rec;
		  v_cost_rec_oc_ctry_us	cost_rec;
		  lv_qty 	NUMBER;
		  lv_error_message VARCHAR2(500);
		  v_oncarriage_config_countries VARCHAR2(500);
		  v_discharge_cntry VARCHAR2(500);
		  v_country_id NUMBER;
		  lv_invoice_rate NUMBER;
		  v_rates_id_of	VARCHAR2(20);
		  v_rates_id_oc	VARCHAR2(20);
		  v_query_string  VARCHAR2(4000);
		  v_rates_cnt_excl_date 	NUMBER;
		  v_rates_cnt_excl_curr 	NUMBER;
		  v_rates_id_wo_shpdate		VARCHAR2(40);
		  le_exception				EXCEPTION; ---CR 137
          lv_new_shiptype           NUMBER;
          le_exc_no_comasan         EXCEPTION;
		  v_sum_inv_cost			NUMBER;
		  v_invoices_list			VARCHAR2(1000);
		  v_tolerance_check			NUMBER;
		  lv_tolerance_val  		VARCHAR2(200);
          error_message_no_shpt  varchar2(2);
          v_dnd_rec    				dnd_rec;
		  lv_inv_status_derived		BOOLEAN := FALSE;
          v_query_str_cost  VARCHAR2(4000);
          lv_new_service_type           NUMBER;
         -- lv_wht_applicable_dest_ctry VARCHAR2(200);

BEGIN

/*SELECT 	key_value INTO lv_wht_applicable_dest_ctry
FROM   	t_fia_config
WHERE  	key_category = 'WHT_COUNTRIES'
AND key_name = 'COUNTRIES';*/
    LOOP
        FETCH  p_source_data_cont BULK COLLECT INTO f_DeriveRateId_cont_rec LIMIT pkg_common_util.v_inb_batch_size;
        EXIT WHEN f_DeriveRateId_cont_rec.COUNT = 0 ;
        FOR idx IN 1 .. f_DeriveRateId_cont_rec.COUNT LOOP
			BEGIN
            DBMS_OUTPUT.put_line('5496:'||f_DeriveRateId_cont_rec(idx).service_level_id);
				/* Removing the Contents of Table Type variable RateCondition_stmt */
				RateCondition_stmt.DELETE;

				/* Reset values to be derived */
				v_rates_id        := NULL;
				v_calculated_cost := NULL ;
				v_calc_units      := NULL;
				v_cost_rec        := NULL;
				v_mcc_hub_id	   := NULL;
				v_mcc_hub_code	   := NULL;
				v_rates_cnt_excl_date := NULL;
				v_rates_cnt_excl_curr := NULL;
				v_oncarriage_err_msg  := NULL;
				v_rates_id_wo_shpdate := NULL;
				lv_error_message	   :=NULL;
				lv_new_shiptype       := f_DeriveRateId_cont_rec(idx).shiptype_id;
				lv_invoice_rate   	 := NULL;
				v_query_string		:= NULL;
				v_dnd_rec			:= NULL;
				lv_inv_status_derived := FALSE;
                v_query_str_cost	:= NULL;
                lv_new_service_type :=null;

                 DBMS_OUTPUT.PUT_LINE('5108:::v_dest_region_id --- '||v_dest_region_id);
				SELECT /*+ result_cache */ region_id INTO v_dest_region_id
				FROM t_market
				WHERE market_id IN (SELECT market_id FROM t_country WHERE country_id = f_DeriveRateId_cont_rec(idx).final_dest_ctry_id);

		SELECT 	cont_shpmt_volume, cont_shpmt_weight
				INTO 	v_volume, v_weight
				FROM 	t_inb_inv_container
				WHERE   inv_id = f_DeriveRateId_cont_rec(idx).inv_id
				AND inv_cont_id = f_DeriveRateId_cont_rec(idx).inv_cont_id
				AND container_no = f_DeriveRateId_cont_rec(idx).container_no;

               SELECT 	DISTINCT conttype_for_rate_calc
				INTO 	v_container_type
				FROM 	t_inb_inv_container inv_cont, t_container cont
				WHERE   inv_cont.inv_id = f_DeriveRateId_cont_rec(idx).inv_id
				AND inv_cont.container_no = f_DeriveRateId_cont_rec(idx).container_no
				AND inv_cont.container_type_id = cont.container_id
				AND inv_cont.inv_cont_id = f_DeriveRateId_cont_rec(idx).inv_cont_id;
    DBMS_OUTPUT.PUT_LINE('5123:::v_container_type --- ' ||v_container_type);
				IF f_DeriveRateId_cont_rec(idx).shiptype_id = pkg_common_util.v_inb_shiptype_mcc THEN
					v_mcc_hub_id:=f_DeriveRateId_cont_rec(idx).mcc_hub_id;
				END IF;
    DBMS_OUTPUT.PUT_LINE('5127:::v_mcc_hub_id --- '||v_mcc_hub_id);
				IF f_DeriveRateId_cont_rec(idx).ship_mode_id = pkg_common_util.v_ocean_shipmode_1 THEN
					BEGIN
                  --  DBMS_OUTPUT.put_line('5548: inside if');
						IF f_DeriveRateId_cont_rec(idx).shiptype_id= 6
							AND INSTR (','||v_origin_costtype||',' , ','||f_DeriveRateId_cont_rec(idx).cost_type_id||',') >0 THEN
							SELECT CASE WHEN  Service_type = 'CY/CY'  THEN 6
										WHEN  Service_type = 'CFS/CY' THEN 7
										ELSE NULL END
									INTO lv_new_shiptype
							FROM ( SELECT DISTINCT service_type Service_type FROM t_inb_inv_po inv_po,  t_inb_po po, t_inb_container cont
									WHERE inv_po.container_no = cont.container_no
									AND inv_po.po_no = po.po_no
									AND po.shipment_id = cont.shipment_id
									AND cont.container_no = f_DeriveRateId_cont_rec(idx).container_no
								  --  AND inv_po.bl_no = f_DeriveRateId_cont_rec(idx).bl_no
									AND inv_po.inv_id=f_DeriveRateId_cont_rec(idx).inv_id
									AND po.active_status='Y'
									AND cont.active_status='Y');
						 END IF;
					EXCEPTION WHEN OTHERS THEN
					   lv_new_shiptype := NULL;
					END;
        DBMS_OUTPUT.PUT_LINE('5149:::lv_new_shiptype ---  '||lv_new_shiptype);
					/* Preparing Statement to derive RateId for ShipType , CostType combination */
					IF  lv_new_shiptype IS NULL THEN
						RAISE le_exc_no_comasan;
					ELSIF f_DeriveRateId_cont_rec(idx).cost_type_id in (18,22) AND f_DeriveRateId_cont_rec(idx).shiptype_id=6
						AND f_DeriveRateId_cont_rec(idx).shipment_date >= pkg_common_util.v_start_date_new_ocean_tender THEN

						v_dnd_rec := fn_derive_dnd_rate(f_DeriveRateId_cont_rec(idx).inv_id,
														f_DeriveRateId_cont_rec(idx).cost_type_id,
														f_DeriveRateId_cont_rec(idx).container_no);
						DBMS_OUTPUT.PUT_LINE('v_dnd_rec.v_invoice_status --'||v_dnd_rec.v_invoice_status
											||'v_dnd_rec.v_market_user_grp_id --'||v_dnd_rec.v_market_user_grp_id
											||'v_dnd_rec.v_error_message --'||v_dnd_rec.v_error_message
											||'v_dnd_rec.v_dest_rail_ramp_id --'||v_dnd_rec.v_dest_rail_ramp_id
											||'v_dnd_rec.v_oncarr_mot --'||v_dnd_rec.v_oncarr_mot);

						IF v_dnd_rec.v_invoice_status IS NULL THEN
                     --   DBMS_OUTPUT.put_line('5579:'||f_DeriveRateId_cont_rec(idx).service_level_id);
                            DBMS_OUTPUT.put_line('---> '||6);
							pr_prepare_statement
							(
								p_shiptype_id             => lv_new_shiptype,
								p_cost_type_id            => f_DeriveRateId_cont_rec(idx).cost_type_id,
								p_carrier_id              => f_DeriveRateId_cont_rec(idx).carrier_id,
								p_shipment_date           => f_DeriveRateId_cont_rec(idx).shipment_date,
								p_origin_port_id          => f_DeriveRateId_cont_rec(idx).origin_port_id,
								p_dest_port_id            => f_DeriveRateId_cont_rec(idx).dest_port_id,
								p_oncarriage_trans_mode   => NVL(v_dnd_rec.v_oncarr_mot,'XXXX'),
								p_inv_id				  => f_DeriveRateId_cont_rec(idx).inv_id,
								p_ship_mode_id            => f_DeriveRateId_cont_rec(idx).ship_mode_id,
								p_service_level_id		  => f_DeriveRateId_cont_rec(idx).service_level_id,
								p_dest_railramp_port_id   => NVL(v_dnd_rec.v_dest_rail_ramp_id,9999),
								p_container_type		  => v_container_type
							);
						ELSE
							lv_inv_status_derived := TRUE;
							lv_error_message := gv_oncarr_inv_not_found;
							DBMS_OUTPUT.PUT_LINE('pipeline_rate_derive_cont - Invoice should be Assigned to FIP Inbound group');
						END IF;
					ELSE
                    DBMS_OUTPUT.put_line('5600:'||f_DeriveRateId_cont_rec(idx).service_level_id);
                        DBMS_OUTPUT.put_line('---> '||7);
						pr_prepare_statement
						(
							p_shiptype_id             => lv_new_shiptype,
							p_cost_type_id            => f_DeriveRateId_cont_rec(idx).cost_type_id,
							p_carrier_id              => CASE WHEN f_DeriveRateId_cont_rec(idx).shiptype_id = 6 AND f_DeriveRateId_cont_rec(idx).cost_type_id = 2 THEN f_DeriveRateId_cont_rec(idx).carrier_shpt --RFC 163
															  ELSE f_DeriveRateId_cont_rec(idx).carrier_id END,
							p_shipment_date           => f_DeriveRateId_cont_rec(idx).shipment_date,
							p_origin_port_id          => f_DeriveRateId_cont_rec(idx).origin_port_id,
							p_dest_port_id            => f_DeriveRateId_cont_rec(idx).dest_port_id,
							p_final_dest_ctry_id      => f_DeriveRateId_cont_rec(idx).final_dest_ctry_id,
							p_origin_ctry_id          => f_DeriveRateId_cont_rec(idx).origin_ctry_id,
							p_dest_region_id          => v_dest_region_id,
							p_factory_id              => f_DeriveRateId_cont_rec(idx).factory_id,
							p_mcc_hub_code            => v_mcc_hub_code,
							p_mcc_hub_id              => v_mcc_hub_id,
							p_oncarriage_trans_mode   => f_DeriveRateId_cont_rec(idx).oncarriage_trans_mode,
							p_inv_id				  => f_DeriveRateId_cont_rec(idx).inv_id,
							p_ship_mode_id            => f_DeriveRateId_cont_rec(idx).ship_mode_id,
							p_service_level_id		  => f_DeriveRateId_cont_rec(idx).service_level_id
						);
					END IF;



					IF RateCondition_stmt (lv_new_shiptype || '#' || f_DeriveRateId_cont_rec(idx).cost_type_id) = gv_no_cal_logic
						OR RateCondition_stmt (lv_new_shiptype || '#' || f_DeriveRateId_cont_rec(idx).cost_type_id) = gv_lane_not_contracted THEN
						RAISE le_exception;
					END IF;


					--CR 103 starts --For OnCarriage, when rates are not found with final destination, search for rates without final destination in criteria
					IF f_DeriveRateId_cont_rec(idx).cost_type_id = 20 THEN

                        DBMS_OUTPUT.PUT_LINE('In IF ');
						BEGIN
							DBMS_OUTPUT.PUT_LINE('Cont pipeline: OnCarriage');
							DBMS_OUTPUT.PUT_LINE('Cont pipeline: OnCarriage: Rate Statement: '||RateCondition_stmt (f_DeriveRateId_cont_rec(idx).shiptype_id || '#' || f_DeriveRateId_cont_rec(idx).cost_type_id));
							EXECUTE IMMEDIATE RateCondition_stmt (f_DeriveRateId_cont_rec(idx).shiptype_id || '#' || f_DeriveRateId_cont_rec(idx).cost_type_id)
								INTO v_rates_id;
							DBMS_OUTPUT.PUT_LINE('Cont pipeline: OnCarriage - Rates Id: '||v_rates_id);
						EXCEPTION WHEN OTHERS THEN
							BEGIN
								DBMS_OUTPUT.PUT_LINE('Cont pipeline: OnCarriage - Rates not found - CR-103 starts');
								SELECT RATE INTO lv_invoice_rate FROM T_INB_INV_CONT_LINE_ITEM
								WHERE CONT_LNE_ITM_ID = f_DeriveRateId_cont_rec(idx).cont_lne_itm_id;

								IF f_DeriveRateId_cont_rec(idx).shiptype_id = 6 THEN
									 DBMS_OUTPUT.PUT_LINE('Cont pipeline: OnCarriage - CR-103 FCL');
									v_query_string := 'SELECT r.RATES_ID FROM T_INB_RATES r, T_INB_RATES_DETAILS rd
														WHERE r.RATES_ID = rd.RATES_ID
														AND r.active_status = ''Y'' AND rd.active_status = ''Y''
														AND r.shiptype_id = '||f_DeriveRateId_cont_rec(idx).shiptype_id||'
														AND r.cost_type_id = '||f_DeriveRateId_cont_rec(idx).cost_type_id||'
														AND r.carrier_id = '||f_DeriveRateId_cont_rec(idx).carrier_id||'
														AND to_date('''||f_DeriveRateId_cont_rec(idx).shipment_date||''') BETWEEN r.start_date AND r.end_date
														AND r.discharge_port_id = '||f_DeriveRateId_cont_rec(idx).dest_port_id||'
														AND (r.final_dest_id = '||f_DeriveRateId_cont_rec(idx).trans_final_dest_city||'
															 OR r.oncarriage_trans_mode = '''||f_DeriveRateId_cont_rec(idx).oncarriage_trans_mode||''' )
														AND rd.UNIT_RATE = '||lv_invoice_rate||'
														AND rd.container_type = '''||v_container_type||'''
														AND ROWNUM = 1 ';

									IF f_DeriveRateId_cont_rec(idx).shipment_date >= pkg_common_util.v_start_date_new_ocean_tender THEN
										v_query_string := v_query_string || ' AND r.port_loading_id = ' ||f_DeriveRateId_cont_rec(idx).origin_port_id
																		 || ' AND r.SERVICE_LEVEL_ID = '||f_DeriveRateId_cont_rec(idx).service_level_id;
									END IF;

								ELSIF f_DeriveRateId_cont_rec(idx).shiptype_id = 7 THEN
									DBMS_OUTPUT.PUT_LINE('Cont pipeline: OnCarriage - CR-103 LCL');
									v_query_string := 'SELECT r.RATES_ID FROM T_INB_RATES r, T_INB_RATES_DETAILS rd
										WHERE r.RATES_ID = rd.RATES_ID
										AND r.active_status = ''Y'' AND rd.active_status = ''Y''
										AND r.shiptype_id = '||f_DeriveRateId_cont_rec(idx).shiptype_id||'
										AND r.cost_type_id = '||f_DeriveRateId_cont_rec(idx).cost_type_id||'
										AND r.carrier_id = '||f_DeriveRateId_cont_rec(idx).carrier_id||'
										AND to_date('''||f_DeriveRateId_cont_rec(idx).shipment_date||''') BETWEEN r.start_date AND r.end_date
										AND r.discharge_port_id = '||f_DeriveRateId_cont_rec(idx).dest_port_id||'
										AND rd.UNIT_RATE = '||lv_invoice_rate||'
										AND ROWNUM = 1 ';

									IF f_DeriveRateId_cont_rec(idx).shipment_date >= pkg_common_util.v_start_date_new_ocean_tender THEN
										v_query_string := v_query_string || ' AND r.port_loading_id = ' ||f_DeriveRateId_cont_rec(idx).origin_port_id
																		 || ' AND r.SERVICE_LEVEL_ID = '||f_DeriveRateId_cont_rec(idx).service_level_id;
									ELSE
										v_query_string := v_query_string || ' AND GREATEST ('||v_volume||', '||v_weight||' / 1000,1) > rd.range_from
																		 AND GREATEST ('||v_volume||', '||v_weight||' / 1000,1) <= rd.range_to ';
									END IF;
								END IF;
								DBMS_OUTPUT.PUT_LINE('RFC-202::: v_query_string --- '||v_query_string);
								EXECUTE IMMEDIATE v_query_string INTO v_rates_id;
									v_oncarriage_err_msg := 'Rate not found for OnCarriage with both final destination and transport mode';

							EXCEPTION WHEN OTHERS THEN
									DBMS_OUTPUT.PUT_LINE('RFC-202::: Exception 5203--- '||SQLERRM);
								--start PRB0048659 (Issue: excluding shipment date query was executed on CR-103 query instead of original query for cost tyoe 20)
									BEGIN
										v_query_string := RateCondition_stmt (f_DeriveRateId_cont_rec(idx).shiptype_id || '#' || f_DeriveRateId_cont_rec(idx).cost_type_id);
										v_query_string := REPLACE(v_query_string, 'AND to_date('''|| f_DeriveRateId_cont_rec(idx).shipment_date|| ''') BETWEEN start_date AND end_date', '');
										DBMS_OUTPUT.PUT_LINE('Cont pipeline: EXCEPTION v_query_string : '||v_query_string);
										EXECUTE IMMEDIATE v_query_string INTO v_rates_id_wo_shpdate;
										DBMS_OUTPUT.PUT_LINE('Cont pipeline: EXCEPTION v_rates_id_wo_shpdate : '||v_rates_id_wo_shpdate);
										IF v_rates_id_wo_shpdate IS NOT NULL THEN
											v_oncarriage_err_msg := gv_validity_period;
											DBMS_OUTPUT.PUT_LINE('Cont pipeline: EXCEPTION Validity period scenario');
										END IF;
									EXCEPTION
										WHEN TOO_MANY_ROWS THEN	v_oncarriage_err_msg := gv_validity_period;
										WHEN OTHERS	THEN	v_oncarriage_err_msg := gv_lane_not_contracted;
									END;
									DBMS_OUTPUT.PUT_LINE('Cont pipeline: EXCEPTION v_oncarriage_err_msg -- '||v_oncarriage_err_msg);
								--end PRB0048659
							END;
						END;
					ELSIF (v_us_lcl_of_all_in_logic_flag = TRUE AND f_DeriveRateId_cont_rec(idx).shiptype_id = 7 AND f_DeriveRateId_cont_rec(idx).cost_type_id = 14) THEN
						 DBMS_OUTPUT.PUT_LINE('In Else IF ');
                        NULL;
                    ELSIF  f_DeriveRateId_cont_rec(idx).cost_type_id = 2 THEN

							SELECT CASE WHEN  Service_type = 'CY/CY'  THEN 1
										WHEN  Service_type IN ('CFS/CY','CFS/CFS') THEN 2
										ELSE NULL END
									INTO lv_new_service_type
							FROM ( SELECT DISTINCT service_type Service_type FROM t_inb_inv_po inv_po,  t_inb_po po, t_inb_container cont
									WHERE inv_po.container_no = cont.container_no
									AND inv_po.po_no = po.po_no
									AND po.shipment_id = cont.shipment_id
									AND cont.container_no = f_DeriveRateId_cont_rec(idx).container_no
									AND inv_po.inv_id=f_DeriveRateId_cont_rec(idx).inv_id
									AND po.active_status='Y'
									AND cont.active_status='Y');
                         IF lv_new_service_type = 1 THEN
                         v_query_str_cost := RateCondition_stmt (lv_new_shiptype || '#' || f_DeriveRateId_cont_rec(idx).cost_type_id)
                                             || ' AND discharge_port_id = ' ||f_DeriveRateId_cont_rec(idx).dest_port_id
                                             || ' AND final_dest_id = ' ||f_DeriveRateId_cont_rec(idx).trans_final_dest_city;
                         EXECUTE IMMEDIATE v_query_str_cost
							INTO v_rates_id;

                         ELSE

                          DBMS_OUTPUT.PUT_LINE('Rates else check' );
                          v_query_str_cost := RateCondition_stmt (lv_new_shiptype || '#' || f_DeriveRateId_cont_rec(idx).cost_type_id);
                          EXECUTE IMMEDIATE v_query_str_cost
							INTO v_rates_id;
                        END IF;

                        DBMS_OUTPUT.PUT_LINE('Rates_Id -- '||v_rates_id);

					ELSE
                        DBMS_OUTPUT.PUT_LINE('In Else  -- ');
						IF lv_inv_status_derived = FALSE THEN

							EXECUTE IMMEDIATE RateCondition_stmt (lv_new_shiptype || '#' || f_DeriveRateId_cont_rec(idx).cost_type_id)
							INTO v_rates_id;

						END IF;
                        DBMS_OUTPUT.PUT_LINE('Cont pipeline: Rates Id -- '||v_rates_id);
					END IF;
							--CR 103 ends

                    DBMS_OUTPUT.PUT_LINE('In after Else If -- ');


					/* CR 110 starts;
					For US invoices with LCL shiptype, sum of costs for Ocean Freight and OnCarriage should be treated as cost for OceanFreight all-in */
					IF (v_us_lcl_of_all_in_logic_flag = TRUE AND f_DeriveRateId_cont_rec(idx).shiptype_id = 7 AND f_DeriveRateId_cont_rec(idx).cost_type_id = 14) THEN
                   -- DBMS_OUTPUT.put_line('5730:'||f_DeriveRateId_cont_rec(idx).service_level_id);
						v_cost_rec_oc_ctry_us := fn_calculate_cost_of_oc(
							p_shiptype_id				=> 7,
							p_cost_type_id				=> 20,
							p_carrier_id				=> f_DeriveRateId_cont_rec(idx).carrier_id,
							p_shipment_date				=> f_DeriveRateId_cont_rec(idx).shipment_date,
							p_origin_port_id			=> f_DeriveRateId_cont_rec(idx).origin_port_id,
							p_dest_port_id				=> f_DeriveRateId_cont_rec(idx).dest_port_id,
							p_final_dest_ctry_id		=> f_DeriveRateId_cont_rec(idx).final_dest_ctry_id,
							p_final_dest_city			=> f_DeriveRateId_cont_rec(idx).trans_final_dest_city,
							p_inv_id					=> f_DeriveRateId_cont_rec(idx).inv_id,
							p_inv_cont_id				=> f_DeriveRateId_cont_rec(idx).inv_cont_id,
							p_currency_id				=> f_DeriveRateId_cont_rec(idx).currency_id,
							p_split_ratio				=> f_DeriveRateId_cont_rec(idx).split_ratio,
							p_chargeable_days			=> f_DeriveRateId_cont_rec(idx).chargeable_days,
							p_cont_lne_itm_id			=> f_DeriveRateId_cont_rec(idx).cont_lne_itm_id,
							p_volume					=> v_volume,
							p_weight					=> v_weight,
							p_container_type			=> v_container_type,
							p_service_level_id			=> f_DeriveRateId_cont_rec(idx).service_level_id
						);
						v_rates_id_oc := NVL(v_rates_id,0);
----DBMS_OUTPUT.put_line('5752:'||f_DeriveRateId_cont_rec(idx).service_level_id);
						v_cost_rec_of_ctry_us := fn_calculate_cost_of_oc(
							p_shiptype_id				=> 7,
							p_cost_type_id				=> 13,
							p_carrier_id				=> f_DeriveRateId_cont_rec(idx).carrier_id,
							p_shipment_date				=> f_DeriveRateId_cont_rec(idx).shipment_date,
							p_origin_port_id			=> f_DeriveRateId_cont_rec(idx).origin_port_id,
							p_dest_port_id				=> f_DeriveRateId_cont_rec(idx).dest_port_id,
							p_final_dest_ctry_id		=> f_DeriveRateId_cont_rec(idx).final_dest_ctry_id,
							p_final_dest_city			=> f_DeriveRateId_cont_rec(idx).trans_final_dest_city,
							p_inv_id					=> f_DeriveRateId_cont_rec(idx).inv_id,
							p_inv_cont_id				=> f_DeriveRateId_cont_rec(idx).inv_cont_id,
							p_currency_id				=> f_DeriveRateId_cont_rec(idx).currency_id,
							p_split_ratio				=> f_DeriveRateId_cont_rec(idx).split_ratio,
							p_chargeable_days			=> f_DeriveRateId_cont_rec(idx).chargeable_days,
							p_cont_lne_itm_id			=> f_DeriveRateId_cont_rec(idx).cont_lne_itm_id,
							p_volume					=> v_volume,
							p_weight					=> v_weight,
							p_container_type			=> v_container_type,
							p_service_level_id				=> f_DeriveRateId_cont_rec(idx).service_level_id
						);
						v_rates_id_of := v_rates_id;

						v_cost_rec.v_unit_rate := v_cost_rec_of_ctry_us.v_unit_rate + v_cost_rec_oc_ctry_us.v_unit_rate ;
						v_cost_rec.v_calc_cost := v_cost_rec_of_ctry_us.v_calc_cost + v_cost_rec_oc_ctry_us.v_calc_cost ;
						v_rates_id := RTRIM(v_rates_id_of||','||v_rates_id_oc , ',');

					/* CR 110 ends */
					ELSIF lv_inv_status_derived = FALSE THEN
						/* Deriving Unit Type for calulcating cost */
						v_calc_units := fn_derive_unittype (f_DeriveRateId_cont_rec(idx).cost_type_id,
															lv_new_shiptype,
															v_rates_id,
															f_DeriveRateId_cont_rec(idx).shipment_date );

						DBMS_OUTPUT.PUT_LINE('Cont pipeline: v_calc_units -- '||v_calc_units);

						--Checking Container Volume and Weight is mandatory for these calc units
						IF 	v_calc_units IN (pkg_common_util.v_inb_inv_unit_percbm,pkg_common_util.v_inb_inv_unit_per_cbmrange,pkg_common_util.v_inb_inv_unit_per_cbmday)
							AND (v_volume IS NULL OR v_weight IS NULL) THEN
							var_invoice_cont_rec.process_status        := 'C';
							v_rates_id								   := NULL;
						ELSE
							lv_qty:=NULL;
							BEGIN
								SELECT  QTY INTO lv_qty
								FROM 	t_inb_inv_cont_line_item ss
								WHERE 	ss.inv_id = f_DeriveRateId_cont_rec(idx).inv_id
										AND ss.inv_cont_id = f_DeriveRateId_cont_rec(idx).inv_cont_id
										AND ss.cost_type_id = f_DeriveRateId_cont_rec(idx).cost_type_id;
							EXCEPTION
								WHEN OTHERS THEN
									lv_qty:=NULL;
							END;
							/* Calculate Cost based on Ratesid , UnitType , ContainerType , SplitRatio , Volume/Qty */
							--For Brazil Country and Cost type OF rates are in USD, So for this country and cost type combination currency should be USD...
							v_cost_rec  :=
							fn_derive_cost
							(
								p_rates_id          => v_rates_id,
								p_calc_units        => v_calc_units,
								p_currency_id       => CASE WHEN f_DeriveRateId_cont_rec(idx).final_dest_ctry_Id = pkg_common_util.g_brazil_cntry_id AND f_DeriveRateId_cont_rec(idx).cost_type_id = 13 THEN 2
														--WHEN f_DeriveRateId_cont_rec(idx).final_dest_ctry_Id = pkg_common_util.g_china_cntry_id THEN 2
														ELSE f_DeriveRateId_cont_rec(idx).currency_id END,
								p_container_type    => v_container_type,
								p_split_ratio       => f_DeriveRateId_cont_rec(idx).split_ratio,
								p_chargeable_days   => f_DeriveRateId_cont_rec(idx).chargeable_days,
								p_volume            => v_volume,
								p_weight            => v_weight,
								p_quantity          => lv_qty,
								p_shiptype_id		=> lv_new_shiptype,
                                p_cost_type_id		=> f_DeriveRateId_cont_rec(idx).cost_type_id
							);

							----DBMS_OUTPUT.PUT_LINE('Cont pipeline: v_cost_rec.v_calc_cost -- '||v_cost_rec.v_calc_cost);

							--CR Set 5
							-- CR 87 (currently disabled by updating config item in July-2019): For only discharge countries Panama and Canada, OnCarriage LCL rate entered is perCBM, hence multiply the cost with volume
							-- CR 111: For cost type id 20 (for Panama and Canada),and cost type id 158, 159, consider the max of calculated cost and min cost
							-- RFC-202: For OnCarriage LCL for new Ocean tender period, always apply minimum cost logic
							IF (f_DeriveRateId_cont_rec(idx).cost_type_id = 20 AND f_DeriveRateId_cont_rec(idx).shiptype_id = 7) THEN
								IF f_DeriveRateId_cont_rec(idx).shipment_date >= pkg_common_util.v_start_date_new_ocean_tender THEN
									v_cost_rec.v_calc_cost := GREATEST(v_cost_rec.v_calc_cost, NVL(v_cost_rec.v_min_cost,0));
								ELSE
									SELECT KEY_VALUE INTO v_oncarriage_config_countries FROM T_FIA_CONFIG WHERE KEY_NAME = 'ONCARRIAGE_LCL_PERCBM_CTRY_LIST';
									SELECT COUNTRY_ID INTO v_country_id FROM T_LOCATION_CODE WHERE LOCATION_ID = f_DeriveRateId_cont_rec(idx).dest_port_id;
									v_discharge_cntry := country_rec(v_country_id);
									IF (INSTR (v_oncarriage_config_countries, v_discharge_cntry) > 0) THEN
										v_cost_rec.v_calc_cost := v_cost_rec.v_calc_cost * GREATEST (v_volume, v_weight / 1000,1);
										v_cost_rec.v_calc_cost := GREATEST(v_cost_rec.v_calc_cost, NVL(v_cost_rec.v_min_cost,0));
									END IF;
								END IF;
							ELSIF f_DeriveRateId_cont_rec(idx).shipment_date < pkg_common_util.v_start_date_new_ocean_tender
								  AND (f_DeriveRateId_cont_rec(idx).cost_type_id = 158 OR f_DeriveRateId_cont_rec(idx).cost_type_id = 159) THEN
								v_cost_rec.v_calc_cost := GREATEST(v_cost_rec.v_calc_cost, NVL(v_cost_rec.v_min_cost,0));

                            /* RFC 217 #4*/
                            ELSIF f_DeriveRateId_cont_rec(idx).shipment_date >= pkg_common_util.v_start_date_new_ocean_tender
								  AND (f_DeriveRateId_cont_rec(idx).cost_type_id = 13
                                  AND (f_DeriveRateId_cont_rec(idx).shiptype_id = 7 OR f_DeriveRateId_cont_rec(idx).shiptype_id = 8)) THEN
                                    v_cost_rec.v_calc_cost := GREATEST(v_cost_rec.v_calc_cost, NVL(v_cost_rec.v_min_cost,0));
                            ELSIF f_DeriveRateId_cont_rec(idx).shipment_date >= pkg_common_util.v_start_date_new_ocean_tender
								  AND (f_DeriveRateId_cont_rec(idx).cost_type_id = 1
                                  AND f_DeriveRateId_cont_rec(idx).shiptype_id = 7 ) THEN
                                    v_cost_rec.v_calc_cost := GREATEST(v_cost_rec.v_calc_cost, NVL(v_cost_rec.v_min_cost,0));
                            END IF;
							/* CR 87, 111 ends*/
							/*  Status of Record is Set to Success (Y) */
								var_invoice_cont_rec.process_status        := 'Y';

						END IF;
					END IF;

					/*RFC-151 For Maersk Line FCL invoices, for line items with non-null split ratio, consider auto approval of invoice
					  comparing sum of invoiced costs of invoices with same container number, cost type with the current invoice's calculated rate.
					  If sum(invoiced_cost) <= calculated_rate ===> eligible for auto-approval, else CN-Auto Requested */

					IF f_DeriveRateId_cont_rec(idx).carrier_id = 25 AND f_DeriveRateId_cont_rec(idx).shiptype_id = 6
						AND f_DeriveRateId_cont_rec(idx).split_ratio IS NOT NULL
						AND INSTR(','||PKG_LOAD_INBOUND_INVOICES.gv_calcunits_excl_link||',' , v_calc_units) > 0	THEN


						EXECUTE IMMEDIATE 'SELECT SUM(INVOICED_COST), LISTAGG(invoice_no, '','') WITHIN GROUP (ORDER BY invoice_no)
						FROM T_INB_INV_CONT_LINE_ITEM cont
						WHERE CONTAINER_NO = :1  AND SPLIT_RATIO IS NOT NULL AND cont.COST_TYPE_ID = :2
						AND cont.inv_version = :3 AND cont.ACTIVE_STATUS = :4
						AND EXISTS (SELECT 1 FROM T_INB_INVOICE inv
									WHERE inv.INV_ID = cont.INV_ID
									AND inv.inv_version = :5 AND inv.ACTIVE_STATUS = :6
									AND inv.INV_CREDIT_NOTE_INDICATOR = :7
									AND inv.IS_CANCELLED_CN IS NULL
									AND inv.CARRIER_ID = 25 AND inv.SHIPTYPE_ID = 6
									AND inv.SHIPMENT_DATE BETWEEN :8 - :9 AND :10 + :11
                                    AND NVL(inv.INVOICE_STATUS,-1) NOT IN (2,6)
								   )
						AND cont.CONT_LNE_ITM_ID <= :8'
						INTO v_sum_inv_cost, v_invoices_list
						USING f_DeriveRateId_cont_rec(idx).container_no, f_DeriveRateId_cont_rec(idx).cost_type_id,
							  pkg_common_util.v_inb_inv_version_def , pkg_common_util.v_y_status,
							  pkg_common_util.v_inb_inv_version_def , pkg_common_util.v_y_status,
							  pkg_common_util.v_inv_indicator,
							  f_DeriveRateId_cont_rec(idx).shipment_date, v_ship_date_tolerance,
							  f_DeriveRateId_cont_rec(idx).shipment_date, v_ship_date_tolerance,
							  f_DeriveRateId_cont_rec(idx).cont_lne_itm_id;

                        -- DBMS_OUTPUT.PUT_LINE('RFC-151 v_sum_inv_cost: '||v_sum_inv_cost||' unit rate: '||v_cost_rec.v_unit_rate||' v_invoices_list '||v_invoices_list);
						v_tolerance_check:= NULL;

						v_tolerance_check := pkg_inb_inv_matching.fn_tolerance_check(
							pi_actual_inv_cost		=> v_sum_inv_cost,
							pi_calculated_inv_cost	=> v_cost_rec.v_unit_rate,
							pi_shiptype_id			=> f_DeriveRateId_cont_rec(idx).shiptype_id,
							pi_carrier_id			=> f_DeriveRateId_cont_rec(idx).carrier_id,
							pi_currency_id			=> f_DeriveRateId_cont_rec(idx).currency_id,
							po_tolerance_val		=> lv_tolerance_val
						);

						SELECT RATE INTO lv_invoice_rate
						FROM T_INB_INV_CONT_LINE_ITEM
						WHERE CONT_LNE_ITM_ID = f_DeriveRateId_cont_rec(idx).cont_lne_itm_id;
                       -- DBMS_OUTPUT.PUT_LINE('v_tolerance_check: '||v_tolerance_check);
						IF v_tolerance_check = 0 THEN
							/* Sum of invoiced costs has not crossed the unit rate. Invoice is eligible for auto approval.
							  Calculated cost is set in ratio of invoiced rate and invoiced cost*/
							v_cost_rec.v_calc_cost := (f_DeriveRateId_cont_rec(idx).invoiced_cost / lv_invoice_rate) * v_cost_rec.v_unit_rate;
						ELSE
							/* Sum of invoiced costs has crossed the unit rate. Invoice would be CN Auto Requested.
							   Calculated cost is set in ratio of invoiced rate and invoiced cost */
							v_cost_rec.v_calc_cost := (f_DeriveRateId_cont_rec(idx).invoiced_cost / lv_invoice_rate) * v_cost_rec.v_unit_rate;
                            v_invoices_list := REPLACE(v_invoices_list,f_DeriveRateId_cont_rec(idx).invoice_no,'');
                            v_invoices_list := REPLACE(v_invoices_list,',,',',');
                            lv_error_message:='Already invoiced with invoices: '||v_invoices_list;
						END IF;
					END IF;
					/*RFC-151 logic ends */

				ELSE
					--For AIR and Truck
					--CR 118 - Split Ratio ( pi_split_ratio ) is added.
					sp_cost_calculation_air_truck
					(
						pi_inv_id                   => f_DeriveRateId_cont_rec(idx).inv_id,
						pi_lne_itm_id               => NULL,
						pi_cost_type_id				=> f_DeriveRateId_cont_rec(idx).cost_type_id,
						pi_ship_mode_id				=> f_DeriveRateId_cont_rec(idx).ship_mode_id,
						pi_carrier_id				=> f_DeriveRateId_cont_rec(idx).carrier_id,
						pi_shiptype_id				=> f_DeriveRateId_cont_rec(idx).shiptype_id,
						pi_trans_origin_port_id		=> f_DeriveRateId_cont_rec(idx).origin_port_id,
						pi_trans_dest_port_id		=> f_DeriveRateId_cont_rec(idx).dest_port_id,
						pi_trans_final_dest_port_id	=> f_DeriveRateId_cont_rec(idx).trans_final_dest_city,
						pi_shipment_date			=> f_DeriveRateId_cont_rec(idx).shipment_date,
						pi_qty						=> NULL,  --No of Pallets
						pi_actual_weight			=> f_DeriveRateId_cont_rec(idx).actual_weight,
						pi_chargable_weight			=> f_DeriveRateId_cont_rec(idx).chargable_weight,
						pi_chargable_days			=> f_DeriveRateId_cont_rec(idx).chargeable_days,
						pi_ata_flag					=> CASE WHEN f_DeriveRateId_cont_rec(idx).ata_flag ='ZZ' THEN 1
															WHEN f_DeriveRateId_cont_rec(idx).ata_flag ='G2' THEN 0 END,
						pi_currency_id				=> f_DeriveRateId_cont_rec(idx).currency_id,
						pi_volume					=> f_DeriveRateId_cont_rec(idx).volume,
						pi_split_ratio              => f_DeriveRateId_cont_rec(idx).split_ratio,
						po_rates_id					=> v_rates_id,
						po_unit_rate				=> v_cost_rec.v_unit_rate,
						po_calculated_cost			=> v_cost_rec.v_calc_cost,
						po_error_message			=> lv_error_message,
						po_unittype					=> v_calc_units,
						po_rates_cnt_excl_shpdate	=> v_rates_cnt_excl_date,
						po_rates_cnt_excl_curr		=> v_rates_cnt_excl_curr
					);
					var_invoice_cont_rec.process_status        := 'Y';


				END IF;



				--Exchange rate tolerance check---
				IF f_DeriveRateId_cont_rec(idx).final_dest_ctry_Id = pkg_common_util.g_brazil_cntry_id AND f_DeriveRateId_cont_rec(idx).cost_type_id = 13 THEN
					--Exchange should be in configured limits
					IF f_DeriveRateId_cont_rec(idx).exchange_rate>=lv_exchange_rate_min AND f_DeriveRateId_cont_rec(idx).exchange_rate<=lv_exchange_rate_max THEN
						var_invoice_cont_rec.invoiced_exchange_net_amount 		  := ROUND(f_DeriveRateId_cont_rec(idx).invoiced_cost/f_DeriveRateId_cont_rec(idx).exchange_rate,2);
					END IF;
				ELSIF f_DeriveRateId_cont_rec(idx).final_dest_ctry_Id = pkg_common_util.g_china_cntry_id  THEN
					--Exchange should be in configured limits
					--IF f_DeriveRateId_cont_rec(idx).exchange_rate>=lv_exchange_rate_min_cn AND f_DeriveRateId_cont_rec(idx).exchange_rate<=lv_exchange_rate_max_cn THEN
					--	var_invoice_cont_rec.invoiced_exchange_net_amount 		  := ROUND(f_DeriveRateId_cont_rec(idx).invoiced_cost/f_DeriveRateId_cont_rec(idx).exchange_rate,2);
                        	var_invoice_cont_rec.invoiced_exchange_net_amount 		  := ROUND(f_DeriveRateId_cont_rec(idx).invoiced_cost,2);
					--END IF;
                   -- DBMS_OUTPUT.put_line('5978 f_DeriveRateId_cont_rec(idx).invoiced_cost: '||f_DeriveRateId_cont_rec(idx).invoiced_cost);
				END IF;


            EXCEPTION
				WHEN le_exception THEN
					--RFC-137 -202
					lv_error_message:= RateCondition_stmt (lv_new_shiptype || '#' || f_DeriveRateId_cont_rec(idx).cost_type_id);
                    DBMS_OUTPUT.PUT_LINE('7. v_err_msg : '||lv_error_message);
				WHEN le_exc_no_comasan THEN
                    ----DBMS_OUTPUT.PUT_LINE('7. v_err_msg : ');
					lv_error_message :='Shipment Data not found';
                WHEN OTHERS THEN
                ----DBMS_OUTPUT.PUT_LINE('7. Exception');
				/*  Status of Record is Set to Failure (N) */
				var_invoice_cont_rec.process_status        := 'N';

				--CR66+69 scenario 10 and 20
				IF f_DeriveRateId_cont_rec(idx).cost_type_id <> 20 AND v_rates_id IS NULL AND lv_inv_status_derived = FALSE THEN
					BEGIN
						IF v_us_lcl_of_all_in_logic_flag = TRUE AND f_DeriveRateId_cont_rec(idx).shiptype_id = 7 AND f_DeriveRateId_cont_rec(idx).cost_type_id = 14 THEN
							----DBMS_OUTPUT.put_line('---> '||8);
                            pr_prepare_statement
							(
								p_shiptype_id             => f_DeriveRateId_cont_rec(idx).shiptype_id,
								p_cost_type_id            => 13,
								p_carrier_id              => f_DeriveRateId_cont_rec(idx).carrier_id,
								p_shipment_date           => f_DeriveRateId_cont_rec(idx).shipment_date,
								p_origin_port_id          => f_DeriveRateId_cont_rec(idx).origin_port_id,
								p_dest_port_id            => f_DeriveRateId_cont_rec(idx).dest_port_id,
								p_final_dest_ctry_id      => f_DeriveRateId_cont_rec(idx).trans_final_dest_city,
								p_inv_id				  => f_DeriveRateId_cont_rec(idx).inv_id,
								p_service_level_id			  => f_DeriveRateId_cont_rec(idx).service_level_id
							);
							v_query_string := RateCondition_stmt (f_DeriveRateId_cont_rec(idx).shiptype_id || '#' || 13);
						ELSE
							v_query_string := RateCondition_stmt (f_DeriveRateId_cont_rec(idx).shiptype_id || '#' || f_DeriveRateId_cont_rec(idx).cost_type_id);
						END IF;

						v_query_string := REPLACE(v_query_string, 'AND to_date('''|| f_DeriveRateId_cont_rec(idx).shipment_date|| ''') BETWEEN start_date AND end_date', '');

						EXECUTE IMMEDIATE v_query_string INTO v_rates_id_wo_shpdate;
						IF v_rates_id_wo_shpdate IS NOT NULL THEN
							lv_error_message := gv_validity_period;
						END IF;
					EXCEPTION
						WHEN TOO_MANY_ROWS THEN	lv_error_message := gv_validity_period;
						WHEN OTHERS	THEN	lv_error_message := gv_lane_not_contracted;
					END;
				END IF;

            END;

			/* Load the contents of Record to Container line item object */
			var_invoice_cont_rec.inv_id                  := f_DeriveRateId_cont_rec(idx).inv_id;
			var_invoice_cont_rec.invoice_no              := f_DeriveRateId_cont_rec(idx).invoice_no;
			var_invoice_cont_rec.cont_lne_itm_id         := f_DeriveRateId_cont_rec(idx).cont_lne_itm_id;
			var_invoice_cont_rec.inv_cont_id             := f_DeriveRateId_cont_rec(idx).inv_cont_id   ;
			var_invoice_cont_rec.container_no            := f_DeriveRateId_cont_rec(idx).container_no;
			var_invoice_cont_rec.incoterm_id             := f_DeriveRateId_cont_rec(idx).incoterm_id;
			var_invoice_cont_rec.shiptype_id             := lv_new_shiptype;
			var_invoice_cont_rec.carrier_id              := f_DeriveRateId_cont_rec(idx).carrier_id;
			var_invoice_cont_rec.cost_type_id            := f_DeriveRateId_cont_rec(idx).cost_type_id;
			var_invoice_cont_rec.currency_id             := f_DeriveRateId_cont_rec(idx).currency_id;
			var_invoice_cont_rec.ship_mode_id            := f_DeriveRateId_cont_rec(idx).ship_mode_id;
			var_invoice_cont_rec.final_dest_ctry_id      := f_DeriveRateId_cont_rec(idx).final_dest_ctry_id;
			var_invoice_cont_rec.origin_ctry_id          := f_DeriveRateId_cont_rec(idx).origin_ctry_id;
			var_invoice_cont_rec.dest_port_id            := f_DeriveRateId_cont_rec(idx).dest_port_id;
			var_invoice_cont_rec.origin_port_id          := f_DeriveRateId_cont_rec(idx).origin_port_id;
			var_invoice_cont_rec.factory_id              := f_DeriveRateId_cont_rec(idx).factory_id;
			var_invoice_cont_rec.shipment_date           := f_DeriveRateId_cont_rec(idx).shipment_date;
			var_invoice_cont_rec.oncarriage_trans_mode   := f_DeriveRateId_cont_rec(idx).oncarriage_trans_mode;
			var_invoice_cont_rec.split_ratio             := f_DeriveRateId_cont_rec(idx).split_ratio;
			var_invoice_cont_rec.chargeable_days         := f_DeriveRateId_cont_rec(idx).chargeable_days;
			var_invoice_cont_rec.error_status            := f_DeriveRateId_cont_rec(idx).error_status;
			var_invoice_cont_rec.status                  := f_DeriveRateId_cont_rec(idx).status;
			var_invoice_cont_rec.active_status           := f_DeriveRateId_cont_rec(idx).active_status;
			var_invoice_cont_rec.container_type          := v_container_type;
			var_invoice_cont_rec.dest_region_id          := v_dest_region_id;
			var_invoice_cont_rec.mcc_hub_code            := v_mcc_hub_code;
			var_invoice_cont_rec.mcc_hub_id              := v_mcc_hub_id;
			var_invoice_cont_rec.rates_id                := v_rates_id;
			var_invoice_cont_rec.rate_qualifier          := v_calc_units;
			var_invoice_cont_rec.calculated_cost         := v_cost_rec.v_calc_cost;
			var_invoice_cont_rec.calculated_rate         := v_cost_rec.v_unit_rate;
			var_invoice_cont_rec.is_material_country    := f_DeriveRateId_cont_rec(idx).is_material_country;
			var_invoice_cont_rec.tax_level        	    := f_DeriveRateId_cont_rec(idx).tax_level;
			var_invoice_cont_rec.calculated_tax_per     := f_DeriveRateId_cont_rec(idx).calculated_tax_per;
			var_invoice_cont_rec.invoiced_cost     		:= f_DeriveRateId_cont_rec(idx).invoiced_cost;
			var_invoice_cont_rec.net_amount_include_tax := f_DeriveRateId_cont_rec(idx).net_amount_include_tax;
			var_invoice_cont_rec.dest_ctry_Id 		    := f_DeriveRateId_cont_rec(idx).dest_ctry_Id;
			var_invoice_cont_rec.exchange_rate 		    := f_DeriveRateId_cont_rec(idx).exchange_rate;
			var_invoice_cont_rec.volume					:= f_DeriveRateId_cont_rec(idx).volume;
			var_invoice_cont_rec.chargable_weight		:= f_DeriveRateId_cont_rec(idx).chargable_weight;
			var_invoice_cont_rec.actual_weight			:= f_DeriveRateId_cont_rec(idx).actual_weight;
			var_invoice_cont_rec.trans_final_dest_city	:= f_DeriveRateId_cont_rec(idx).trans_final_dest_city;
			var_invoice_cont_rec.ata_flag				:= f_DeriveRateId_cont_rec(idx).ata_flag;
			var_invoice_cont_rec.error_message			:= CASE WHEN error_message_no_shpt='Y' THEN''
																ELSE lv_error_message || CASE WHEN v_oncarriage_err_msg IS NOT NULL THEN ' ' ||v_oncarriage_err_msg END
																END;
            var_invoice_cont_rec.carrier_shpt				:= f_DeriveRateId_cont_rec(idx).carrier_shpt;
			var_invoice_cont_rec.shiptype_id_line       := CASE WHEN lv_new_shiptype = f_DeriveRateId_cont_rec(idx).shiptype_id THEN NULL ELSE lv_new_shiptype END;

			/* Make the object as Record type to     return as a Row object for Bulk Updates */
			PIPE ROW (var_invoice_cont_rec);
         /*   --RFC 228 WHT
            IF INSTR(','||lv_wht_applicable_dest_ctry||',',','||f_DeriveRateId_cont_rec (idx).final_dest_ctry_id||',')>0
            THEN
        update t_inb_inv_cont_line_item cl set wht_indicator=(select t.WHT_INDICATOR from t_tax_validation t where t.DESTINATION_COUNTRY=f_DeriveRateId_cont_rec(idx).final_dest_ctry_id
                                                 and INSTR(','||lv_wht_applicable_dest_ctry||',',','||f_DeriveRateId_cont_rec(idx).final_dest_ctry_id||',')>0
                                                and t.COST_TYPE_ID=cl.COST_TYPE_ID )
                                                where cl.inv_id=f_DeriveRateId_cont_rec(idx).inv_id and  cl.COST_TYPE_ID=f_DeriveRateId_cont_rec(idx).COST_TYPE_ID;
        commit;

  update t_inb_inv_cont_line_item set wht_base_amt=(case  wht_indicator when 'Y' then invoiced_cost
                                                              when 'N' then 0
                                                              else null end)
    where inv_id=f_DeriveRateId_cont_rec(idx).inv_id and COST_TYPE_ID=f_DeriveRateId_cont_rec(idx).COST_TYPE_ID;
    commit;
    END IF;*/
        END LOOP;

    END LOOP;
    CLOSE p_source_data_cont;
          /* Return the entire Pipeline data */
    RETURN;
END pipeline_rate_derive_cont;
--<<WAVE2 Requirement >>----
FUNCTION fn_mat_ctry_tax_validation
(
	pi_tax_level					IN	VARCHAR2,
	pi_destination_ctry				IN 	VARCHAR2,
	pi_cost_type_id					IN 	VARCHAR2,
	pi_tax_code						IN 	VARCHAR2,
	po_tax_percentage				OUT NUMBER
) RETURN VARCHAR2
IS
	lv_tax_percentage				NUMBER;
	lv_sql_query					VARCHAR2(2000);
	lv_count						NUMBER;
	lv_error_message				VARCHAR2(2000);
	lv_costtype_desc				VARCHAR2(150);
	lv_country_desc					VARCHAR2(20);
BEGIN

	BEGIN
		lv_country_desc:=country_rec(pi_destination_ctry); -- It will return country code
		lv_costtype_desc:=cost_type_rec_comb(pi_cost_type_id); -- it will return cost type code + description
	EXCEPTION
		WHEN OTHERS THEN
			NULL;
	END;

	IF pi_tax_level = 'I' THEN
		--Cost type and Country Combination
		BEGIN
			lv_sql_query:='SELECT tax_percentage  FROM t_tax_validation WHERE destination_country = :1 AND cost_type_id =:2 AND ROWNUM=1';

			EXECUTE IMMEDIATE lv_sql_query INTO lv_tax_percentage USING pi_destination_ctry,pi_cost_type_id;
		EXCEPTION
			WHEN OTHERS THEN
				lv_tax_percentage:=NULL;
				lv_error_message:='The Cost type <'||lv_costtype_desc||'> is not valid for the country <'||lv_country_desc||'>';
		END;
	END IF;


	IF pi_tax_level ='I' THEN
		--TAXCODE and Cost type Combination
		lv_tax_percentage:=NULL;
		BEGIN
			lv_sql_query:='SELECT tax_percentage  FROM t_tax_validation WHERE cost_type_id =:1 AND tax_code=:2 AND ROWNUM=1';

			EXECUTE IMMEDIATE lv_sql_query INTO lv_tax_percentage USING pi_cost_type_id,pi_tax_code;
		EXCEPTION
			WHEN OTHERS THEN
				lv_tax_percentage:=NULL;
				lv_error_message:=lv_error_message||'|'||'The Tax Code <'||pi_tax_code||'> is not valid for the cost type <'||lv_costtype_desc||'> for Country Code <'||lv_country_desc||'>';
		END;
	END IF;

	--TAXCODE with Country Combination
	IF pi_tax_level IN ( 'I','H') THEN
		lv_tax_percentage:=NULL;
		BEGIN
			lv_sql_query:='SELECT tax_percentage  FROM t_tax_validation WHERE destination_country = :1 AND tax_code=:3 AND ROWNUM=1';

			EXECUTE IMMEDIATE lv_sql_query INTO lv_tax_percentage USING pi_destination_ctry,pi_tax_code;
		EXCEPTION
			WHEN OTHERS THEN
				lv_tax_percentage:=NULL;
				lv_error_message:=lv_error_message||'|'||'The Tax Code <'||pi_tax_code||'> is not valid for Country Code <'||lv_country_desc||'>';
		END;
	END IF;

	IF pi_tax_level = 'I' THEN
		lv_tax_percentage:=NULL;
		--Cost type , Country and Tax code Combination
		BEGIN
			lv_sql_query:='SELECT tax_percentage FROM t_tax_validation WHERE destination_country = :1 AND cost_type_id =:2 AND tax_code=:3 AND ROWNUM=1';

			EXECUTE IMMEDIATE lv_sql_query INTO lv_tax_percentage USING pi_destination_ctry,pi_cost_type_id,pi_tax_code;
		EXCEPTION
			WHEN OTHERS THEN
				lv_error_message:=lv_error_message||'|'||'The Tax Percentage <'||lv_tax_percentage||'> is not valid for cost type <'||lv_costtype_desc||'>';
		END;
	END IF;
	po_tax_percentage:=LTRIM(RTRIM(lv_tax_percentage,'|'),'|');

	RETURN lv_error_message;

EXCEPTION
	WHEN OTHERS THEN
		po_tax_percentage:=NULL;
		RETURN CASE WHEN pi_tax_level='I' THEN 'The Tax Code <'||pi_tax_code||'> is not valid for the cost type <'||lv_costtype_desc||'> for Country Code <'||lv_country_desc||'>'
		ELSE 'The Tax Code <'||pi_tax_code||'> is not valid for Country Code <'||lv_country_desc||'>' END;
END fn_mat_ctry_tax_validation;


PROCEDURE sp_cost_calculation_air_truck
(
    pi_inv_id                       IN NUMBER,
    pi_lne_itm_id                   IN NUMBER,
	pi_cost_type_id					IN NUMBER,
	pi_ship_mode_id					IN NUMBER,
	pi_carrier_id					IN NUMBER,
	pi_shiptype_id					IN NUMBER,
	pi_trans_origin_port_id			IN NUMBER,
	pi_trans_dest_port_id			IN NUMBER,
	pi_trans_final_dest_port_id		IN NUMBER,
	pi_shipment_date				IN DATE,
	pi_qty							IN NUMBER,  --No of Pallets
	pi_actual_weight				IN NUMBER,
	pi_chargable_weight				IN NUMBER,
	pi_chargable_days				IN NUMBER,
	pi_ata_flag						IN VARCHAR2,
	pi_currency_id					IN NUMBER,
	pi_volume						IN NUMBER,
    pi_split_ratio                  IN NUMBER, --CR 118
	po_rates_id						OUT VARCHAR2,
	po_unit_rate					OUT NUMBER,
	po_calculated_cost				OUT NUMBER,
	po_error_message				OUT VARCHAR2,
	po_unittype						OUT VARCHAR2,
	po_rates_cnt_excl_shpdate		OUT NUMBER,
	po_rates_cnt_excl_curr			OUT NUMBER
)
IS
	lv_cost_calculation_query		VARCHAR2(2000);
	lv_unitype_check				VARCHAR2(200);
	lv_unittypes					VARCHAR2(40);
	v_final_dest_port				VARCHAR2(40);
    lv_truck_pkup_volume            NUMBER;
    lv_truck_mainleg_volume         NUMBER; --RFC 188


BEGIN
	BEGIN
		v_shiptype    := ship_type_rec (pi_shiptype_id);
	EXCEPTION
		WHEN OTHERS THEN
		NULL;
	END;

	BEGIN
		v_carrier     := carrier_rec(pi_carrier_id);
	EXCEPTION
		WHEN OTHERS THEN
		NULL;
	END;

	BEGIN
		v_costType    := cost_type_rec(pi_cost_type_id);
	EXCEPTION
		WHEN OTHERS THEN
		NULL;
	END;

	BEGIN
		v_orig_port   := location_id_rec ( pi_trans_origin_port_id);
	EXCEPTION
		WHEN OTHERS THEN
		NULL;
	END;

	BEGIN
		v_dest_port   := location_id_rec ( pi_trans_dest_port_id);
	EXCEPTION
		WHEN OTHERS THEN
		NULL;
	END;

	BEGIN
		v_final_dest_port   := location_id_rec ( pi_trans_final_dest_port_id);
	EXCEPTION
		WHEN OTHERS THEN
		NULL;
	END;
	BEGIN

		EXECUTE IMMEDIATE
		'SELECT CALC_UNITS FROM T_SHIPTYPE_COSTTYPE_MAPPING
		 WHERE COST_TYPE_CODE=:1 AND :2 BETWEEN SHPT_DATE_VALID_FROM AND SHPT_DATE_VALID_TO
		 AND ROWNUM=1'
		INTO lv_unittypes
		USING v_costType, pi_shipment_date;
	EXCEPTION
		WHEN OTHERS THEN
			NULL;
	END;

	BEGIN

	--Logic : direct unit rate for this combination
	--A06C001	Export Documentation 169
	--A03C001	Export Handling  166
    --A05C001	Customs Clearance 168
		IF pi_cost_type_id IN (169,166,168)	THEN
			po_error_message:=' CostType <'|| v_costType|| '>, '|| 'Carrier <'|| v_carrier|| '>,'||' POL <'|| v_orig_port|| '>, shipmentDate <'||pi_shipment_date||'>';
			EXECUTE IMMEDIATE 'SELECT unit_rate,unit_rate,rates.rates_id
							   FROM   t_inb_rates rates,
									  t_inb_rates_details det
							   WHERE  rates.rates_id = det.rates_id
									  AND rates.active_status =''Y''
									  AND rates.carrier_id    = :1
									  AND det.cost_type_id    = :2
									  AND to_date(:3) BETWEEN start_date AND end_date
									  AND det.unit_type 	   = :4
									  AND rates.port_loading_id =:5
									  AND det.currency_id       =:6' INTO po_unit_rate,po_calculated_cost,po_rates_id
									  USING pi_carrier_id,pi_cost_type_id,pi_shipment_date,lv_unittypes,pi_trans_origin_port_id,pi_currency_id;

		--Logic: Greatest among unit rate * actual weight and flag rate (nothing but mininum)
		--A02C001	Origin Terminal Handling 172
		--A07C001	Inland Trucking		170
		--A08C001	X-Ray				173
		--CR 126 Chargeable weight used for cost calculation
        --So the new Logic: Greatest among unit rate * chargeable weight and flag rate (nothing but mininum)
		ELSIF pi_cost_type_id IN (172,170,173) THEN
			po_error_message:=' CostType <'|| v_costType|| '>, '|| 'Carrier <'|| v_carrier|| '>,'||' POL <'|| v_orig_port|| '>, shipmentDate <'||pi_shipment_date||'>';
			EXECUTE IMMEDIATE 'SELECT unit_rate,GREATEST(nvl(det.flat_rate,0),unit_rate*:1),rates.rates_id
							   FROM   t_inb_rates rates,
									  t_inb_rates_details det
							   WHERE  rates.rates_id = det.rates_id
									  AND rates.active_status =''Y''
									  AND rates.carrier_id    = :2
									  AND det.cost_type_id    = :3
									  AND to_date(:4) BETWEEN start_date AND end_date
									  AND det.unit_type 	   = :5
									  AND rates.port_loading_id =:6
									  AND det.currency_id       =:7' INTO po_unit_rate,po_calculated_cost,po_rates_id
									  USING pi_chargable_weight,pi_carrier_id,pi_cost_type_id,pi_shipment_date,lv_unittypes,pi_trans_origin_port_id,pi_currency_id;

		--Logic:Greatest Among unit rate * actual weight * (charagable days -free days) and flag rate (i.e minimum)
		--A03C002	Origin Storage 171
		--CR 126 Chargeable weight used for cost calculation
        --So the new Logic: Greatest Among unit rate * chargeable weight * (charagable days -free days) and flag rate (i.e minimum)
		ELSIF pi_cost_type_id IN (171) THEN
			po_error_message:=' CostType <'|| v_costType|| '>, '|| 'Carrier <'|| v_carrier|| '>,'||' POL <'|| v_orig_port|| '>, shipmentDate <'||pi_shipment_date||'>';
			EXECUTE IMMEDIATE 'SELECT unit_rate,GREATEST(nvl(det.flat_rate,:9),unit_rate*:1*(:2-free_days)),rates.rates_id
							   FROM   t_inb_rates rates,
									  t_inb_rates_details det
							   WHERE  rates.rates_id = det.rates_id
									  AND rates.active_status =''Y''
									  AND rates.carrier_id    = :3
									  AND det.cost_type_id    = :4
									  AND to_date(:5) BETWEEN start_date AND end_date
									  AND det.unit_type 	   = :6
									  AND rates.port_loading_id =:7
									  AND det.currency_id       =:8' INTO po_unit_rate,po_calculated_cost,po_rates_id
									  USING 0,pi_chargable_weight,pi_chargable_days,pi_carrier_id,pi_cost_type_id,pi_shipment_date,lv_unittypes,pi_trans_origin_port_id,pi_currency_id;

		--Logic: ATA Flag = 1 AND type = 1 Then Consider Greatest value among unit rate * Chargeable weight AND flag rate (I.e Minimum)
		--	                             0 Chargeable weight should follow under range from and range to
		--A15C001	Air Freight 180
		--RFC 156 added Air Freight Premium
		ELSIF pi_cost_type_id IN (180,268) THEN
        	po_error_message:=' CostType <'|| v_costType|| '>, '|| 'Carrier <'|| v_carrier|| '>,'||' POL <'|| v_orig_port|| '>, shipmentDate <'||pi_shipment_date||'>';

			EXECUTE IMMEDIATE 'SELECT unit_rate,CASE WHEN rates.ata_type = 1 THEN  GREATEST(det.flat_rate*nvl(:13,1),unit_rate*nvl(:14,1)*:1)
													 WHEN rates.ata_type = 0 THEN unit_rate END,rates.rates_id
							   FROM   t_inb_rates rates,
									  t_inb_rates_details det
							   WHERE  rates.rates_id = det.rates_id
									  AND rates.active_status =''Y''
									  AND rates.ata_flag  = :2
									  AND rates.carrier_id    = :3
									  AND det.cost_type_id    = :4
									  AND to_date(:5) BETWEEN start_date AND end_date
									  AND det.unit_type 	   = :6
									  AND rates.port_loading_id =:7
									  AND det.currency_id       =:8
									  AND CASE WHEN rates.ata_type = 1 THEN det.unit_rate
											   WHEN rates.ata_type = 0 AND det.range_from <=:9 AND :10<=NVL(det.range_to,:11) THEN det.unit_rate END = det.unit_rate
									  AND rates.discharge_port_id  = :12
									  ' INTO po_unit_rate,po_calculated_cost,po_rates_id
									  USING pi_split_ratio,pi_split_ratio,pi_chargable_weight,pi_ata_flag,pi_carrier_id,pi_cost_type_id,pi_shipment_date,lv_unittypes,
											pi_trans_origin_port_id,pi_currency_id,pi_chargable_weight,pi_chargable_weight,pi_chargable_weight,pi_trans_dest_port_id
											;

		--Logic: Chargeable Weight * Unit rate
		--A16C001	Fuel Surcharge 181
		--A17C001	Security Surcharge 182
		ELSIF pi_cost_type_id IN (181,182) THEN
			po_error_message:=' CostType <'|| v_costType|| '>, '|| 'Carrier <'|| v_carrier|| '>,'||' POL <'|| v_orig_port|| '>, shipmentDate <'||pi_shipment_date||'>';
			EXECUTE IMMEDIATE 'SELECT unit_rate,unit_rate*:1,rates.rates_id
							   FROM   t_inb_rates rates,
									  t_inb_rates_details det
							   WHERE  rates.rates_id = det.rates_id
									  AND rates.active_status =''Y''
									  AND rates.ata_flag  = :2
									  AND rates.carrier_id    = :3
									  AND det.cost_type_id    = :4
									  AND to_date(:5) BETWEEN start_date AND end_date
									  AND det.unit_type 	   = :6
									  AND rates.port_loading_id =:7
									  AND det.currency_id       =:8
									  --AND rates.ata_type = 0
									  ' INTO po_unit_rate,po_calculated_cost,po_rates_id
									  USING pi_chargable_weight,pi_ata_flag,pi_carrier_id,pi_cost_type_id,pi_shipment_date,lv_unittypes,pi_trans_origin_port_id,pi_currency_id;

		--Logic: Greatest Among UNIT RATE * Actual weight and Flag rate (i.e Minimum)
		--A11C001	Airport Terminal Handling 176
		ELSIF pi_cost_type_id IN (176) THEN
			po_error_message:=' CostType <'|| v_costType|| '>, '|| 'Carrier <'|| v_carrier|| '>,'||' POD <'|| v_dest_port|| '>, shipmentDate <'||pi_shipment_date||'>,FinalDestCity <'|| v_final_dest_port|| '>';
			EXECUTE IMMEDIATE 'SELECT unit_rate,GREATEST(det.flat_rate,unit_rate*:1),rates.rates_id
							   FROM   t_inb_rates rates,
									  t_inb_rates_details det
							   WHERE  rates.rates_id = det.rates_id
									  AND rates.active_status =''Y''
									  AND rates.carrier_id    = :2
									  AND det.cost_type_id    = :3
									  AND to_date(:4) BETWEEN start_date AND end_date
									  AND det.unit_type 	   = :5
									  AND rates.discharge_port_id    =:6
									  AND det.currency_id       =:7' INTO po_unit_rate,po_calculated_cost,po_rates_id
									  USING pi_actual_weight,pi_carrier_id,pi_cost_type_id,pi_shipment_date,lv_unittypes,pi_trans_dest_port_id,pi_currency_id;

	   --Logic: Greatest Among UNIT RATE * Actual weight and Flag rate (i.e Minimum)
	   --A14C001	Warehouse delivery 179
	   ELSIF pi_cost_type_id IN (179) THEN
			po_error_message:=' CostType <'|| v_costType|| '>, '|| 'Carrier <'|| v_carrier|| '>,'||' POD <'|| v_dest_port|| '>, shipmentDate <'||pi_shipment_date||'>,FinalDestCity <'|| v_final_dest_port|| '>';
			EXECUTE IMMEDIATE 'SELECT unit_rate,GREATEST(det.flat_rate,unit_rate*:1),rates.rates_id
							   FROM   t_inb_rates rates,
									  t_inb_rates_details det
							   WHERE  rates.rates_id = det.rates_id
									  AND rates.active_status =''Y''
									  AND rates.carrier_id    = :2
									  AND det.cost_type_id    = :3
									  AND to_date(:4) BETWEEN start_date AND end_date
									  AND det.unit_type 	   = :5
									  AND rates.discharge_port_id    =:6
									  AND rates.final_dest_id =:7
									  AND det.currency_id       =:8' INTO po_unit_rate,po_calculated_cost,po_rates_id
									  USING pi_chargable_weight,pi_carrier_id,pi_cost_type_id,pi_shipment_date,lv_unittypes,pi_trans_dest_port_id,pi_trans_final_dest_port_id,pi_currency_id;

		--Logic: Direct unit rate for this combination
		--A09C001	Handling charge 174
		--A10C001	Import Customs Clearance 175
		ELSIF pi_cost_type_id IN (174,175) THEN
			po_error_message:=' CostType <'|| v_costType|| '>, '|| 'Carrier <'|| v_carrier|| '>,'||' POD <'|| v_dest_port|| '>, shipmentDate <'||pi_shipment_date||'>';
			EXECUTE IMMEDIATE 'SELECT unit_rate,unit_rate,rates.rates_id
							   FROM   t_inb_rates rates,
									  t_inb_rates_details det
							   WHERE  rates.rates_id = det.rates_id
									  AND rates.active_status =''Y''
									  AND rates.carrier_id    = :1
									  AND det.cost_type_id    = :2
									  AND to_date(:3) BETWEEN start_date AND end_date
									  AND det.unit_type 	   = :4
									  AND rates.discharge_port_id    =:5
									  AND det.currency_id       =:6' INTO po_unit_rate,po_calculated_cost,po_rates_id
									  USING pi_carrier_id,pi_cost_type_id,pi_shipment_date,lv_unittypes,pi_trans_dest_port_id,pi_currency_id;

		--Logic: Ceiling of (Actual weight /100) * unit rate * (Chargeable Days - Free days)
		--A13C001	Destination Storage 178
		ELSIF pi_cost_type_id IN (178) THEN
			po_error_message:=' CostType <'|| v_costType|| '>, '|| 'Carrier <'|| v_carrier|| '>,'||' POD <'|| v_dest_port|| '>, shipmentDate <'||pi_shipment_date||'>';
			EXECUTE IMMEDIATE 'SELECT unit_rate,ROUND(CEIL(:1/100))* unit_rate*(:2-free_days),rates.rates_id
							   FROM   t_inb_rates rates,
									  t_inb_rates_details det
							   WHERE  rates.rates_id = det.rates_id
									  AND rates.active_status =''Y''
									  AND rates.carrier_id    = :3
									  AND det.cost_type_id    = :4
									  AND to_date(:5) BETWEEN start_date AND end_date
									  AND det.unit_type 	   = :6
									  AND rates.discharge_port_id    =:7
									  AND det.currency_id       =:8' INTO po_unit_rate,po_calculated_cost,po_rates_id
									  USING pi_actual_weight,pi_chargable_days,pi_carrier_id,pi_cost_type_id,pi_shipment_date,lv_unittypes,pi_trans_dest_port_id,pi_currency_id;

		--Logic: Qty * unit rate
		--A12C001	Destination Palletization (177)
		ELSIF pi_cost_type_id IN (177) THEN
			po_error_message:=' CostType <'|| v_costType|| '>, '|| 'Carrier <'|| v_carrier|| '>,'||' POD <'|| v_dest_port|| '>, shipmentDate <'||pi_shipment_date||'>';
			EXECUTE IMMEDIATE 'SELECT unit_rate,:1*unit_rate,rates.rates_id
							   FROM   t_inb_rates rates,
									  t_inb_rates_details det
							   WHERE  rates.rates_id = det.rates_id
									  AND rates.active_status =''Y''
									  AND rates.carrier_id    = :2
									  AND det.cost_type_id    = :3
									  AND to_date(:4) BETWEEN start_date AND end_date
									  AND det.unit_type 	   = :5
									  AND rates.discharge_port_id    =:6
									  AND det.currency_id       =:7' INTO po_unit_rate,po_calculated_cost,po_rates_id
									  USING pi_qty,pi_carrier_id,pi_cost_type_id,pi_shipment_date,lv_unittypes,pi_trans_dest_port_id,pi_currency_id;
		--Logic: Volumn * Unit rate
		--Truck
		--T02C001	Pick-up rate 209
		--T02C002	Pick up handling charge 210
		--As per PRB0046434 Problem Ticket , Unit type has been changed to PerCBM
		--T03C001	3PL Management 212
		--T04C001	Special Handling DE 213
		--T04C002	Special Handling UK 214
		--T04C003	Special Handling FR 215
		--PRB0049067 Removed shiptype column from all truck related cost types
        --RFC 159 Minimum Volume logic for Truck-pickup invoices
		ELSIF pi_cost_type_id IN (209,210,212,213,214,215) THEN
             EXECUTE IMMEDIATE 'SELECT volume  FROM t_inb_inv_so_line_item
                                WHERE inv_id = :1 AND cost_type_id = :2 AND so_lne_itm_id = :3'
                                INTO lv_truck_pkup_volume
                                USING pi_inv_id, pi_cost_type_id, pi_lne_itm_id;

            IF lv_truck_pkup_volume = 0
              THEN po_error_message:='volume is 0';
            ELSE
			po_error_message:=' ShipType <'|| v_shiptype|| '>, CostType <'|| v_costType|| '>, '|| 'Carrier <'|| v_carrier|| '>,'||' POL <'|| v_orig_port|| '>, POD <'|| v_dest_port|| '>, shipmentDate <'||pi_shipment_date||'>';
			EXECUTE IMMEDIATE 'SELECT unit_rate,greatest(:1,1)*unit_rate,rates.rates_id
							   FROM   t_inb_rates rates,
									  t_inb_rates_details det
							   WHERE  rates.rates_id = det.rates_id
									  AND rates.active_status =''Y''
									  AND rates.carrier_id    = :2
									  AND det.cost_type_id    = :3
									  AND to_date(:4) BETWEEN start_date AND end_date
									  AND det.unit_type 	   = :5
									  AND rates.discharge_port_id    =:6
									  AND rates.port_loading_id =:7
									  AND det.currency_id       =:8' INTO po_unit_rate,po_calculated_cost,po_rates_id
									  USING pi_volume,pi_carrier_id,pi_cost_type_id,pi_shipment_date,lv_unittypes,pi_trans_dest_port_id,pi_trans_origin_port_id,pi_currency_id;
             END IF;

		--Logic: VOLUME * UNIT RATE * (Chargeable days - Free days)
		--T02C003	Pick up warehouse storage 211
		--PRB0049067 Removed shiptype column from all truck related cost types
        --RFC 159 Minimum Volume logic for Truck-pickup invoices
		ELSIF pi_cost_type_id IN (211) THEN
            EXECUTE IMMEDIATE 'SELECT volume  FROM t_inb_inv_so_line_item
                                WHERE inv_id = :1 AND cost_type_id = :2 AND so_lne_itm_id = :3'
                                INTO lv_truck_pkup_volume
                                USING pi_inv_id, pi_cost_type_id, pi_lne_itm_id;

            IF lv_truck_pkup_volume = 0
              THEN po_error_message:='volume is 0';
            ELSE
			EXECUTE IMMEDIATE 'SELECT unit_rate,greatest(:1,1)*unit_rate*(:2-det.free_days) ,rates.rates_id
							   FROM   t_inb_rates rates,
									  t_inb_rates_details det
							   WHERE  rates.rates_id = det.rates_id
									  AND rates.active_status =''Y''
									  AND rates.carrier_id    = :3
									  AND det.cost_type_id    = :4
									  AND to_date(:5) BETWEEN start_date AND end_date
									  AND det.unit_type 	   = :6
									  AND rates.discharge_port_id    =:7
									  AND rates.port_loading_id =:8
									  AND det.currency_id       =:9' INTO po_unit_rate,po_calculated_cost,po_rates_id
									  USING pi_volume,pi_chargable_days,pi_carrier_id,pi_cost_type_id,pi_shipment_date,lv_unittypes,pi_trans_dest_port_id,pi_trans_origin_port_id,pi_currency_id;
         END IF;
		--Logic: Direct unit rate for this combination
		--T06C001	Documentation fee carnet TIR 217
		--T06C002	Documentation fee cmr/dn 218
		--T06C003	Documentation fee T1 219
		--T11C001	Customs Clearance from Tunesia and Turkey - Import - cargo value EUR1500 225
		--T11C002	Customs Clearance from Tunesia and Turkey - Import - cargo value EUR1501 to 5000 226
		--T11C003	Customs Clearance from Tunesia and Turkey - Import - cargo value EUR5001 to25000 227
		--T11C004	Customs Clearance from Tunesia and Turkey - Import - cargo value EUR25001 to40000 228
		--T11C005	Customs Clearance from Tunesia and Turkey - Import - cargo value EUR40001 to100000 229
		--T11C006	Customs Clearance from Tunesia and Turkey - Import - cargo value EUR 100001 230
		--T11C007	Customs Clearance from Tunesia and Turkey - Export 231
		--CR 118 - Split ratio is multiplied by unit_rate
		--PRB0049067 Removed shiptype column from all truck related cost types
		--Split ratio is applicable to only few cost types
		ELSIF pi_cost_type_id IN (217,218,219,225,226,227,228,229,230,231) THEN
			po_error_message:=' ShipType <'|| v_shiptype|| '>, CostType <'|| v_costType|| '>, '|| 'Carrier <'|| v_carrier|| '>,'||' POL <'|| v_orig_port|| '>, POD <'|| v_dest_port|| '>, shipmentDate <'||pi_shipment_date||'>';
			EXECUTE IMMEDIATE 'SELECT unit_rate,:1*unit_rate,rates.rates_id
							   FROM   t_inb_rates rates,
									  t_inb_rates_details det
							   WHERE  rates.rates_id = det.rates_id
									  AND rates.active_status =''Y''
									  AND rates.carrier_id    = :2
									  AND det.cost_type_id    = :3
									  AND to_date(:4) BETWEEN start_date AND end_date
									  AND det.unit_type 	   = :5
									  AND rates.discharge_port_id    =:6
									  AND rates.port_loading_id =:7
									  AND det.currency_id       =:8
									  ' INTO po_unit_rate,po_calculated_cost,po_rates_id
									  USING CASE WHEN INSTR(',216,217,229,230,231,232,',','||pi_cost_type_id||',')>0 THEN pi_split_ratio ELSE 1 END,pi_carrier_id,pi_cost_type_id,pi_shipment_date,lv_unittypes,pi_trans_dest_port_id,pi_trans_origin_port_id,pi_currency_id;
	/*
		--T06C001	Documentation fee carnet TIR 217
		--T06C002	Documentation fee cmr/dn 218
		--T06C003	Documentation fee T1 219
		--T11C001	Customs Clearance from Tunesia and Turkey - Import - cargo value EUR1500 225
		--T11C002	Customs Clearance from Tunesia and Turkey - Import - cargo value EUR1501 to 5000 226
		--T11C003	Customs Clearance from Tunesia and Turkey - Import - cargo value EUR5001 to25000 227
		--T11C004	Customs Clearance from Tunesia and Turkey - Import - cargo value EUR25001 to40000 228
		--T11C005	Customs Clearance from Tunesia and Turkey - Import - cargo value EUR40001 to100000 229
		--T11C006	Customs Clearance from Tunesia and Turkey - Import - cargo value EUR 100001 230
		--T11C007	Customs Clearance from Tunesia and Turkey - Export 231
		ELSIF pi_cost_type_id IN (217,218,219,225,226,227,228,229,230,231) THEN
			po_error_message:=' CostType <'|| v_costType|| '>, '|| 'Carrier <'|| v_carrier|| '>,'||' FinalDestCity <'|| v_final_dest_port|| '>, POD <'|| v_dest_port|| '>, shipmentDate <'||pi_shipment_date||'>';
			EXECUTE IMMEDIATE 'SELECT unit_rate,unit_rate,rates_id
							   FROM   t_inb_rates rates,
									  t_inb_rates_details det
							   WHERE  rates.rates_id = det.rates_id
									  AND rates.active_status =''Y''
									  AND rates.carrier_id    = :1
									  AND det.cost_type_id    = :2
									  AND to_date(:3) BETWEEN start_date AND end_date
									  AND det.unit_type 	   = :4
									  AND rates.discharge_port_id    =:5
									  AND rates.final_dest_city_id =:6
									  AND det.currency_id       =:7' INTO po_unit_rate,po_calculated_cost,po_rates_id
									  USING pi_carrier_id,pi_cost_type_id,pi_shipment_date,lv_unittypes,pi_trans_dest_port_id,pi_trans_final_dest_port_id,pi_currency_id;
	*/
		--Logic: Direct unit rate based on range from and range to of volume
		--T07C001	LTL rate 220
		--CR 118 - Split ratio is multiplied by unit_rate
		--split ratio * volume * unit rate
		--PRB0049067 Removed shiptype column from all truck related cost types
		--Remove split ratio and it is applicable to few cost types
		--RFC 188 - Minimum volume definition for LTL rate
        --GLC-191 - Ceil of Volume
		ELSIF pi_cost_type_id IN (220) THEN
             EXECUTE IMMEDIATE 'SELECT volume  FROM t_inb_inv_bl_line_item
                                WHERE inv_id = :1 AND cost_type_id = :2 AND bl_lne_itm_id = :3'
                                INTO lv_truck_mainleg_volume
                                USING pi_inv_id, pi_cost_type_id, pi_lne_itm_id;

            IF lv_truck_mainleg_volume = 0
              THEN po_error_message:='volume is 0';
            ELSE
            po_error_message:=' ShipType <'|| v_shiptype|| '>, CostType <'|| v_costType|| '>, '|| 'Carrier <'|| v_carrier|| '>,'||' POL <'|| v_orig_port|| '>, POD <'|| v_dest_port|| '>, shipmentDate <'||pi_shipment_date||'>';
			EXECUTE IMMEDIATE 'SELECT unit_rate,unit_rate*GREATEST(:13,1),rates.rates_id
							   FROM   t_inb_rates rates,
									  t_inb_rates_details det
							   WHERE  rates.rates_id = det.rates_id
									  AND rates.active_status =''Y''
									  AND rates.carrier_id    = :2
									  AND det.cost_type_id    = :3
									  AND to_date(:4) BETWEEN start_date AND end_date
									  AND det.unit_type 	   = :5
									  AND rates.discharge_port_id    =:6
									  AND rates.port_loading_id =:7
									  AND det.currency_id       =:8
                                      AND ceil(:9)>=det.range_from AND ceil(:10)<=NVL(range_to,ceil(:11))
									  '
									  INTO po_unit_rate,po_calculated_cost,po_rates_id
									  USING pi_volume,pi_carrier_id,pi_cost_type_id,pi_shipment_date,lv_unittypes,pi_trans_dest_port_id,pi_trans_origin_port_id,pi_currency_id,pi_volume,pi_volume,pi_volume;

            END IF;
		--T08C001	FTL rate(Tilt trailer) 221
		--T08C002	FTL rate(Box trailer) 222
		--T09C001	Express FTL rate 223
		--CR 118 - Split ratio is multiplied by unit_rate
		--PRB0049067 Removed shiptype column from all truck related cost types
		--Remove split ratio and it is applicable to few cost types
		ELSIF pi_cost_type_id IN (221,222,223) THEN
			po_error_message:=' ShipType <'|| v_shiptype|| '>, CostType <'|| v_costType|| '>, '|| 'Carrier <'|| v_carrier|| '>,'||' POL <'|| v_orig_port|| '>, POD <'|| v_dest_port|| '>, shipmentDate <'||pi_shipment_date||'>';
			EXECUTE IMMEDIATE 'SELECT unit_rate,unit_rate,rates.rates_id
							   FROM   t_inb_rates rates,
									  t_inb_rates_details det
							   WHERE  rates.rates_id = det.rates_id
									  AND rates.active_status =''Y''
									  AND rates.carrier_id    = :2
									  AND det.cost_type_id    = :3
									  AND to_date(:4) BETWEEN start_date AND end_date
									  AND det.unit_type 	   = :5
									  AND rates.discharge_port_id    =:6
									  AND rates.port_loading_id =:7
									  AND det.currency_id       =:8									  								  '
									  INTO po_unit_rate,po_calculated_cost,po_rates_id
									  USING pi_carrier_id,pi_cost_type_id,pi_shipment_date,lv_unittypes,pi_trans_dest_port_id,pi_trans_origin_port_id,pi_currency_id;

        ELSIF
        pi_cost_type_id IN (253) THEN  --RFC 144
        po_error_message:=' CostType <'|| v_costType|| '>, '|| 'Carrier <'|| v_carrier|| '>,'||' POL <'|| v_orig_port|| '>, shipmentDate <'||pi_shipment_date||'>';
        EXECUTE IMMEDIATE 'SELECT unit_rate,unit_rate,rates.rates_id
		                   FROM   t_inb_rates rates,
							      t_inb_rates_details det
						   WHERE  rates.rates_id = det.rates_id
								  AND rates.active_status =''Y''
								  AND rates.carrier_id    = :1
								  AND det.cost_type_id    = :2
								  AND to_date(:3) BETWEEN start_date AND end_date
								  AND det.unit_type 	   = :4
								  AND rates.port_loading_id =:5
								  AND det.currency_id       =:6'
								  INTO po_unit_rate,po_calculated_cost,po_rates_id
								  USING pi_carrier_id,pi_cost_type_id,pi_shipment_date,lv_unittypes,pi_trans_origin_port_id,pi_currency_id;
        ELSIF
        pi_cost_type_id IN (300) THEN  --RFC 144
        po_error_message:=' CostType <'|| v_costType|| '>, '|| 'Carrier <'|| v_carrier|| '>,'||' POL <'|| v_orig_port|| '>, shipmentDate <'||pi_shipment_date||'>';
        ----DBMS_OUTPUT.put_line('vat at dest'||lv_unittypes);
        EXECUTE IMMEDIATE 'SELECT unit_rate,unit_rate,rates.rates_id
		                   FROM   t_inb_rates rates,
							      t_inb_rates_details det
						   WHERE  rates.rates_id = det.rates_id
								  AND rates.active_status =''Y''
								  AND rates.carrier_id    = :1
								  AND det.cost_type_id    = :2
								  AND to_date(:3) BETWEEN start_date AND end_date
								  AND det.unit_type 	   = :4
								  AND rates.discharge_port_id =:5
								  AND det.currency_id       =:6'
								  INTO po_unit_rate,po_calculated_cost,po_rates_id
								  USING pi_carrier_id,pi_cost_type_id,pi_shipment_date,lv_unittypes,pi_trans_dest_port_id,pi_currency_id;

		ELSE
			--po_error_message:=' CostType <'|| v_costType|| '>, '|| 'Carrier <'|| v_carrier|| '>, shipmentDate <'||pi_shipment_date||'>';
			--CR 137
			po_error_message:=gv_no_cal_logic;
		END IF;
		po_unittype:=lv_unittypes;
	EXCEPTION
		WHEN NO_DATA_FOUND THEN
			po_unittype:=lv_unittypes;
		WHEN OTHERS THEN
			po_error_message:=' CostType <'|| v_costType|| '>, '|| 'Carrier <'|| v_carrier|| '>, shipmentDate <'||pi_shipment_date||'>';
	END;

	IF po_error_message = gv_no_cal_logic THEN
		--CR 137
		po_rates_cnt_excl_shpdate:=NULL;
		po_rates_cnt_excl_curr	 :=NULL;
	ELSE
		/*CR66+69 changes starts*/
		IF po_rates_id IS NULL THEN
			IF pi_cost_type_id IN (169,166,168)	THEN
				--CR66+69 Scenario-10,20; Lane Not contracted and rates not found for validity period checks
					EXECUTE IMMEDIATE 'SELECT COUNT(1)
								   FROM   t_inb_rates rates,
										  t_inb_rates_details det
								   WHERE  rates.rates_id = det.rates_id
										  AND rates.active_status =''Y''
										  AND rates.carrier_id    = :1
										  AND det.cost_type_id    = :2
										  AND det.unit_type 	   = :3
										  AND rates.port_loading_id =:4'
					INTO po_rates_cnt_excl_shpdate
					USING pi_carrier_id,pi_cost_type_id,lv_unittypes,pi_trans_origin_port_id;

				--CR66+69 Scenario-16; wrong invoice currency from carrier
				EXECUTE IMMEDIATE 'SELECT COUNT(1)
							   FROM   t_inb_rates rates,
									  t_inb_rates_details det
							   WHERE  rates.rates_id = det.rates_id
									  AND rates.active_status =''Y''
									  AND rates.carrier_id    = :1
									  AND det.cost_type_id    = :2
									  AND to_date(:3) BETWEEN start_date AND end_date
									  AND det.unit_type 	   = :4
									  AND rates.port_loading_id =:5'
				INTO po_rates_cnt_excl_curr
				USING pi_carrier_id,pi_cost_type_id,pi_shipment_date,lv_unittypes,pi_trans_origin_port_id;

		ELSIF pi_cost_type_id IN (172,170,173) THEN
			--CR66+69 Scenario-10,20; Lane Not contracted and rates not found for validity period checks
				EXECUTE IMMEDIATE 'SELECT COUNT(1)
							   FROM   t_inb_rates rates,
									  t_inb_rates_details det
							   WHERE  rates.rates_id = det.rates_id
									  AND rates.active_status =''Y''
									  AND rates.carrier_id    = :1
									  AND det.cost_type_id    = :2
									  AND det.unit_type 	   = :3
									  AND rates.port_loading_id =:4'
				INTO po_rates_cnt_excl_shpdate
				USING pi_carrier_id,pi_cost_type_id,lv_unittypes,pi_trans_origin_port_id;

				--CR66+69 Scenario-16; wrong invoice currency from carrier
				EXECUTE IMMEDIATE 'SELECT COUNT(1)
							   FROM   t_inb_rates rates,
									  t_inb_rates_details det
							   WHERE  rates.rates_id = det.rates_id
									  AND rates.active_status =''Y''
									  AND rates.carrier_id    = :1
									  AND det.cost_type_id    = :2
									  AND to_date(:3) BETWEEN start_date AND end_date
									  AND det.unit_type 	   = :4
									  AND rates.port_loading_id =:5'
				INTO po_rates_cnt_excl_curr
				USING pi_carrier_id,pi_cost_type_id,pi_shipment_date,lv_unittypes,pi_trans_origin_port_id;


		ELSIF pi_cost_type_id IN (171) THEN
			--CR66+69 Scenario-10,20; Lane Not contracted and rates not found for validity period checks
				EXECUTE IMMEDIATE 'SELECT COUNT(1)
							   FROM   t_inb_rates rates,
									  t_inb_rates_details det
							   WHERE  rates.rates_id = det.rates_id
									  AND rates.active_status =''Y''
									  AND rates.carrier_id    = :1
									  AND det.cost_type_id    = :2
									  AND det.unit_type 	  = :3
									  AND rates.port_loading_id =:4'
				INTO po_rates_cnt_excl_shpdate
				USING pi_carrier_id,pi_cost_type_id,lv_unittypes,pi_trans_origin_port_id;

				--CR66+69 Scenario-16; wrong invoice currency from carrier
				EXECUTE IMMEDIATE 'SELECT COUNT(1)
							   FROM   t_inb_rates rates,
									  t_inb_rates_details det
							   WHERE  rates.rates_id = det.rates_id
									  AND rates.active_status =''Y''
									  AND rates.carrier_id    = :1
									  AND det.cost_type_id    = :2
									  AND to_date(:3) BETWEEN start_date AND end_date
									  AND det.unit_type 	   = :4
									  AND rates.port_loading_id =:5'
				INTO po_rates_cnt_excl_curr
				USING pi_carrier_id,pi_cost_type_id,pi_shipment_date,lv_unittypes,pi_trans_origin_port_id;
		--RFC 156 added Air Freight Premium
		ELSIF pi_cost_type_id IN (180,268) THEN
			--CR66+69 Scenario-10,20; Lane Not contracted and rates not found for validity period checks
				EXECUTE IMMEDIATE 'SELECT COUNT(1)
							   FROM   t_inb_rates rates,
									  t_inb_rates_details det
							   WHERE  rates.rates_id = det.rates_id
									  AND rates.active_status =''Y''
									  AND rates.ata_flag  = :1
									  AND rates.carrier_id    = :2
									  AND det.cost_type_id    = :3
									  AND det.unit_type 	   = :4
									  AND rates.port_loading_id =:5
									  AND CASE WHEN rates.ata_type = 1 THEN det.unit_rate
											   WHEN rates.ata_type = 0 AND det.range_from <=:6 AND :7<=NVL(det.range_to,:8) THEN det.unit_rate END = det.unit_rate
									  AND rates.discharge_port_id  = :9'
				INTO po_rates_cnt_excl_shpdate
				USING pi_ata_flag,pi_carrier_id,pi_cost_type_id,lv_unittypes,pi_trans_origin_port_id,
				pi_chargable_weight,pi_chargable_weight,pi_chargable_weight,pi_trans_dest_port_id;

				--CR66+69 Scenario-16; wrong invoice currency from carrier
				EXECUTE IMMEDIATE 'SELECT COUNT(1)
									FROM   t_inb_rates rates,
									  t_inb_rates_details det
									WHERE  rates.rates_id = det.rates_id
									  AND rates.active_status =''Y''
									  AND rates.ata_flag  = :1
									  AND rates.carrier_id    = :2
									  AND det.cost_type_id    = :3
									  AND to_date(:4) BETWEEN start_date AND end_date
									  AND det.unit_type 	   = :5
									  AND rates.port_loading_id =:6
									  AND CASE WHEN rates.ata_type = 1 THEN det.unit_rate
											   WHEN rates.ata_type = 0 AND det.range_from >=:7 AND :8<=NVL(det.range_to,:9) THEN det.unit_rate END = det.unit_rate
									  AND rates.discharge_port_id  = :10
									  '
				INTO po_rates_cnt_excl_curr
				USING 	pi_ata_flag,pi_carrier_id,pi_cost_type_id,pi_shipment_date,lv_unittypes,
						pi_trans_origin_port_id,pi_chargable_weight,pi_chargable_weight,pi_chargable_weight,pi_trans_dest_port_id;

		ELSIF pi_cost_type_id IN (181,182) THEN
			--CR66+69 Scenario-10,20; Lane Not contracted and rates not found for validity period checks
				EXECUTE IMMEDIATE 'SELECT count(1)
							   FROM   t_inb_rates rates,
									  t_inb_rates_details det
							   WHERE  rates.rates_id = det.rates_id
									  AND rates.active_status =''Y''
									  AND rates.ata_flag  = :1
									  AND rates.carrier_id    = :2
									  AND det.cost_type_id    = :3
									  AND det.unit_type 	   = :4
									  AND rates.port_loading_id =:5'
			  INTO po_rates_cnt_excl_shpdate
			  USING pi_ata_flag,pi_carrier_id,pi_cost_type_id,lv_unittypes,pi_trans_origin_port_id;

				--CR66+69 Scenario-16; wrong invoice currency from carrier
				EXECUTE IMMEDIATE 'SELECT COUNT(1)
							   FROM   t_inb_rates rates,
									  t_inb_rates_details det
							   WHERE  rates.rates_id = det.rates_id
									  AND rates.active_status =''Y''
									  AND rates.ata_flag  = :1
									  AND rates.carrier_id    = :2
									  AND det.cost_type_id    = :3
									  AND to_date(:4) BETWEEN start_date AND end_date
									  AND det.unit_type 	   = :5
									  AND rates.port_loading_id =:6'
			  INTO po_rates_cnt_excl_curr
			  USING pi_ata_flag,pi_carrier_id,pi_cost_type_id,pi_shipment_date,lv_unittypes,pi_trans_origin_port_id;

		ELSIF pi_cost_type_id IN (176) THEN
			--CR66+69 Scenario-10,20; Lane Not contracted and rates not found for validity period checks
				EXECUTE IMMEDIATE 'SELECT count(1)
							   FROM   t_inb_rates rates,
									  t_inb_rates_details det
							   WHERE  rates.rates_id = det.rates_id
									  AND rates.active_status =''Y''
									  AND rates.carrier_id    = :1
									  AND det.cost_type_id    = :2
									  AND det.unit_type 	   = :3
									  AND rates.discharge_port_id    =:4'
			  INTO po_rates_cnt_excl_shpdate
			  USING pi_carrier_id,pi_cost_type_id,lv_unittypes,pi_trans_dest_port_id;

				--CR66+69 Scenario-16; wrong invoice currency from carrier
				EXECUTE IMMEDIATE 'SELECT COUNT(1)
							   FROM   t_inb_rates rates,
									  t_inb_rates_details det
							   WHERE  rates.rates_id = det.rates_id
									  AND rates.active_status =''Y''
									  AND rates.carrier_id    = :1
									  AND det.cost_type_id    = :2
									  AND to_date(:3) BETWEEN start_date AND end_date
									  AND det.unit_type 	   = :4
									  AND rates.discharge_port_id    =:5'
			  INTO po_rates_cnt_excl_curr
			  USING pi_carrier_id,pi_cost_type_id,pi_shipment_date,lv_unittypes,pi_trans_dest_port_id;

		ELSIF pi_cost_type_id IN (179) THEN
			--CR66+69 Scenario-10,20; Lane Not contracted and rates not found for validity period checks
				EXECUTE IMMEDIATE 'SELECT COUNT(1)
							   FROM   t_inb_rates rates,
									  t_inb_rates_details det
							   WHERE  rates.rates_id = det.rates_id
									  AND rates.active_status =''Y''
									  AND rates.carrier_id    = :1
									  AND det.cost_type_id    = :2
									  AND det.unit_type 	   = :3
									  AND rates.discharge_port_id    =:4
									  AND rates.final_dest_id =:5'
			  INTO po_rates_cnt_excl_shpdate
			  USING pi_carrier_id,pi_cost_type_id,lv_unittypes,pi_trans_dest_port_id,pi_trans_final_dest_port_id;

			--CR66+69 Scenario-16; wrong invoice currency from carrier
				EXECUTE IMMEDIATE 'SELECT COUNT(1)
							   FROM   t_inb_rates rates,
									  t_inb_rates_details det
							   WHERE  rates.rates_id = det.rates_id
									  AND rates.active_status =''Y''
									  AND rates.carrier_id    = :1
									  AND det.cost_type_id    = :2
									  AND to_date(:3) BETWEEN start_date AND end_date
									  AND det.unit_type 	   = :4
									  AND rates.discharge_port_id    =:5
									  AND rates.final_dest_id =:6'
			  INTO po_rates_cnt_excl_curr
			  USING pi_carrier_id,pi_cost_type_id,pi_shipment_date,lv_unittypes,pi_trans_dest_port_id,pi_trans_final_dest_port_id;

		ELSIF pi_cost_type_id IN (174,175) THEN
			--CR66+69 Scenario-10,20; Lane Not contracted and rates not found for validity period checks
				EXECUTE IMMEDIATE 'SELECT COUNT(1)
							   FROM   t_inb_rates rates,
									  t_inb_rates_details det
							   WHERE  rates.rates_id = det.rates_id
									  AND rates.active_status =''Y''
									  AND rates.carrier_id    = :1
									  AND det.cost_type_id    = :2
									  AND det.unit_type 	   = :3
									  AND rates.discharge_port_id    =:4'
				  INTO po_rates_cnt_excl_shpdate
				  USING pi_carrier_id,pi_cost_type_id,lv_unittypes,pi_trans_dest_port_id;

				--CR66+69 Scenario-16; wrong invoice currency from carrier
					EXECUTE IMMEDIATE 'SELECT COUNT(1)
							   FROM   t_inb_rates rates,
									  t_inb_rates_details det
							   WHERE  rates.rates_id = det.rates_id
									  AND rates.active_status =''Y''
									  AND rates.carrier_id    = :1
									  AND det.cost_type_id    = :2
									  AND to_date(:3) BETWEEN start_date AND end_date
									  AND det.unit_type 	   = :4
									  AND rates.discharge_port_id    =:5'
				  INTO po_rates_cnt_excl_curr
				  USING pi_carrier_id,pi_cost_type_id,pi_shipment_date,lv_unittypes,pi_trans_dest_port_id;

		ELSIF pi_cost_type_id IN (178) THEN
			--CR66+69 Scenario-10,20; Lane Not contracted and rates not found for validity period checks
				EXECUTE IMMEDIATE 'SELECT COUNT(1)
							   FROM   t_inb_rates rates,
									  t_inb_rates_details det
							   WHERE  rates.rates_id = det.rates_id
									  AND rates.active_status =''Y''
									  AND rates.carrier_id    = :1
									  AND det.cost_type_id    = :2
									  AND det.unit_type 	   = :3
									  AND rates.discharge_port_id    =:4'
				  INTO po_rates_cnt_excl_shpdate
				  USING pi_carrier_id,pi_cost_type_id,lv_unittypes,pi_trans_dest_port_id;
			--CR66+69 Scenario-16; wrong invoice currency from carrier
				EXECUTE IMMEDIATE 'SELECT COUNT(1)
							   FROM   t_inb_rates rates,
									  t_inb_rates_details det
							   WHERE  rates.rates_id = det.rates_id
									  AND rates.active_status =''Y''
									  AND rates.carrier_id    = :1
									  AND det.cost_type_id    = :2
									  AND to_date(:3) BETWEEN start_date AND end_date
									  AND det.unit_type 	   = :4
									  AND rates.discharge_port_id    =:5'
				  INTO po_rates_cnt_excl_curr
				  USING pi_carrier_id,pi_cost_type_id,pi_shipment_date,lv_unittypes,pi_trans_dest_port_id;


		ELSIF pi_cost_type_id IN (177) THEN
			--CR66+69 Scenario-10,20; Lane Not contracted and rates not found for validity period checks
				EXECUTE IMMEDIATE 'SELECT COUNT(1)
							   FROM   t_inb_rates rates,
									  t_inb_rates_details det
							   WHERE  rates.rates_id = det.rates_id
									  AND rates.active_status =''Y''
									  AND rates.carrier_id    = :1
									  AND det.cost_type_id    = :2
									  AND det.unit_type 	   = :3
									  AND rates.discharge_port_id    =:4'
				  INTO po_rates_cnt_excl_shpdate
				  USING pi_carrier_id,pi_cost_type_id,lv_unittypes,pi_trans_dest_port_id;
			--CR66+69 Scenario-16; wrong invoice currency from carrier
				EXECUTE IMMEDIATE 'SELECT COUNT(1)
							   FROM   t_inb_rates rates,
									  t_inb_rates_details det
							   WHERE  rates.rates_id = det.rates_id
									  AND rates.active_status =''Y''
									  AND rates.carrier_id    = :1
									  AND det.cost_type_id    = :2
									  AND to_date(:3) BETWEEN start_date AND end_date
									  AND det.unit_type 	   = :4
									  AND rates.discharge_port_id    =:5'
				  INTO po_rates_cnt_excl_curr
				  USING pi_carrier_id,pi_cost_type_id,pi_shipment_date,lv_unittypes,pi_trans_dest_port_id;

		ELSIF pi_cost_type_id IN (209,210,212,213,214,215) THEN
			--CR66+69 Scenario-10,20; Lane Not contracted and rates not found for validity period checks
			--PRB0049067 Removed shiptype column from all truck related cost types
				EXECUTE IMMEDIATE 'SELECT COUNT(1)
							   FROM   t_inb_rates rates,
									  t_inb_rates_details det
							   WHERE  rates.rates_id = det.rates_id
									  AND rates.active_status =''Y''
									  AND rates.carrier_id    = :1
									  AND det.cost_type_id    = :2
									  AND det.unit_type 	   = :3
									  AND rates.discharge_port_id    =:4
									  AND rates.port_loading_id =:5
									  '
									  INTO po_rates_cnt_excl_shpdate
									  USING pi_carrier_id,pi_cost_type_id,lv_unittypes,pi_trans_dest_port_id,pi_trans_origin_port_id;

			--CR66+69 Scenario-16; wrong invoice currency from carrier
			--PRB0049067 Removed shiptype column from all truck related cost types
				EXECUTE IMMEDIATE 'SELECT COUNT(1)
							   FROM   t_inb_rates rates,
									  t_inb_rates_details det
							   WHERE  rates.rates_id = det.rates_id
									  AND rates.active_status =''Y''
									  AND rates.carrier_id    = :1
									  AND det.cost_type_id    = :2
									  AND to_date(:3) BETWEEN start_date AND end_date
									  AND det.unit_type 	   = :4
									  AND rates.discharge_port_id    =:5
									  AND rates.port_loading_id =:6
									  '
									  INTO po_rates_cnt_excl_curr
									  USING pi_carrier_id,pi_cost_type_id,pi_shipment_date,lv_unittypes,pi_trans_dest_port_id,pi_trans_origin_port_id;

		ELSIF pi_cost_type_id IN (211) THEN
			--CR66+69 Scenario-10,20; Lane Not contracted and rates not found for validity period checks
			--PRB0049067 Removed shiptype column from all truck related cost types
            --GLC-191 - arranged variables in USING clause , it was not correct
				EXECUTE IMMEDIATE 'SELECT COUNT(1)
							   FROM   t_inb_rates rates,
									  t_inb_rates_details det
							   WHERE  rates.rates_id = det.rates_id
									  AND rates.active_status =''Y''
									  AND rates.carrier_id    = :1
									  AND det.cost_type_id    = :2
									  AND det.unit_type 	   = :3
									  AND rates.discharge_port_id    =:4
									  AND rates.port_loading_id =:5
									  '
				  INTO po_rates_cnt_excl_shpdate
				  USING pi_carrier_id,pi_cost_type_id,lv_unittypes,pi_trans_dest_port_id,pi_trans_origin_port_id;
			--CR66+69 Scenario-16; wrong invoice currency from carrier
				EXECUTE IMMEDIATE 'SELECT COUNT(1)
							   FROM   t_inb_rates rates,
									  t_inb_rates_details det
							   WHERE  rates.rates_id = det.rates_id
									  AND rates.active_status =''Y''
									  AND rates.carrier_id    = :1
									  AND det.cost_type_id    = :2
									  AND to_date(:3) BETWEEN start_date AND end_date
									  AND det.unit_type 	   = :4
									  AND rates.discharge_port_id    =:5
									  AND rates.port_loading_id =:6
									  '
				  INTO po_rates_cnt_excl_curr
				  USING pi_carrier_id,pi_cost_type_id,pi_shipment_date,lv_unittypes,pi_trans_dest_port_id,pi_trans_origin_port_id;

		ELSIF pi_cost_type_id IN (217,218,219,225,226,227,228,229,230,231) THEN
			--CR66+69 Scenario-10,20; Lane Not contracted and rates not found for validity period checks
			--PRB0049067 Removed shiptype column from all truck related cost types
				EXECUTE IMMEDIATE 'SELECT COUNT(1)
							   FROM   t_inb_rates rates,
									  t_inb_rates_details det
							   WHERE  rates.rates_id = det.rates_id
									  AND rates.active_status =''Y''
									  AND rates.carrier_id    = :1
									  AND det.cost_type_id    = :2
									  AND det.unit_type 	   = :3
									  AND rates.discharge_port_id    =:4
									  AND rates.port_loading_id =:5
									  '
				  INTO po_rates_cnt_excl_shpdate
				  USING pi_carrier_id,pi_cost_type_id,lv_unittypes,pi_trans_dest_port_id,pi_trans_origin_port_id;

			--CR66+69 Scenario-16; wrong invoice currency from carrier
				EXECUTE IMMEDIATE 'SELECT COUNT(1)
							   FROM   t_inb_rates rates,
									  t_inb_rates_details det
							   WHERE  rates.rates_id = det.rates_id
									  AND rates.active_status =''Y''
									  AND rates.carrier_id    = :1
									  AND det.cost_type_id    = :2
									  AND to_date(:3) BETWEEN start_date AND end_date
									  AND det.unit_type 	   = :4
									  AND rates.discharge_port_id    =:5
									  AND rates.port_loading_id =:6'
									  INTO po_rates_cnt_excl_curr
									  USING pi_carrier_id,pi_cost_type_id,pi_shipment_date,lv_unittypes,pi_trans_dest_port_id,pi_trans_origin_port_id;

	    ELSIF pi_cost_type_id IN (220) THEN
			--CR66+69 Scenario-10,20; Lane Not contracted and rates not found for validity period checks
			--PRB0049067 Removed shiptype column from all truck related cost types
            --GLC-191 - Ceil of Volume
				EXECUTE IMMEDIATE 'SELECT COUNT(1)
							   FROM   t_inb_rates rates,
									  t_inb_rates_details det
							   WHERE  rates.rates_id = det.rates_id
									  AND rates.active_status =''Y''
									  AND rates.carrier_id    = :1
									  AND det.cost_type_id    = :2
									  AND det.unit_type 	   = :3
									  AND rates.discharge_port_id    =:4
									  AND rates.port_loading_id =:5
									  AND ceil(:6)>=det.range_from AND ceil(:7)<=NVL(range_to,ceil(:8))
									  '
				  INTO po_rates_cnt_excl_shpdate
				  USING pi_carrier_id,pi_cost_type_id,lv_unittypes,pi_trans_dest_port_id,pi_trans_origin_port_id,pi_volume,pi_volume,pi_volume;
			--CR66+69 Scenario-16; wrong invoice currency from carrier
				EXECUTE IMMEDIATE 'SELECT COUNT(1)
							   FROM   t_inb_rates rates,
									  t_inb_rates_details det
							   WHERE  rates.rates_id = det.rates_id
									  AND rates.active_status =''Y''
									  AND rates.carrier_id    = :1
									  AND det.cost_type_id    = :2
									  AND to_date(:3) BETWEEN start_date AND end_date
									  AND det.unit_type 	   = :4
									  AND rates.discharge_port_id    =:5
									  AND rates.port_loading_id =:6
									  AND :7>=det.range_from AND :8<=NVL(range_to,:9)
									  '
				  INTO po_rates_cnt_excl_curr
				  USING pi_carrier_id,pi_cost_type_id,pi_shipment_date,lv_unittypes,pi_trans_dest_port_id,pi_trans_origin_port_id,pi_volume,pi_volume,pi_volume;

		ELSIF pi_cost_type_id IN (221,222,223) THEN
			--CR66+69 Scenario-10,20; Lane Not contracted and rates not found for validity period checks
			--PRB0049067 Removed shiptype column from all truck related cost types
				EXECUTE IMMEDIATE 'SELECT COUNT(1)
							   FROM   t_inb_rates rates,
									  t_inb_rates_details det
							   WHERE  rates.rates_id = det.rates_id
									  AND rates.active_status =''Y''
									  AND rates.carrier_id    = :1
									  AND det.cost_type_id    = :2
									  AND det.unit_type 	   = :3
									  AND rates.discharge_port_id    =:4
									  AND rates.port_loading_id =:5
									  '
				  INTO po_rates_cnt_excl_shpdate
				  USING pi_carrier_id,pi_cost_type_id,lv_unittypes,pi_trans_dest_port_id,pi_trans_origin_port_id;

				--CR66+69 Scenario-16; wrong invoice currency from carrier
				EXECUTE IMMEDIATE 'SELECT COUNT(1)
							   FROM   t_inb_rates rates,
									  t_inb_rates_details det
							   WHERE  rates.rates_id = det.rates_id
									  AND rates.active_status =''Y''
									  AND rates.carrier_id    = :1
									  AND det.cost_type_id    = :2
									  AND to_date(:3) BETWEEN start_date AND end_date
									  AND det.unit_type 	   = :4
									  AND rates.discharge_port_id    =:5
									  AND rates.port_loading_id =:6
									  '
				  INTO po_rates_cnt_excl_curr
				  USING pi_carrier_id,pi_cost_type_id,pi_shipment_date,lv_unittypes,pi_trans_dest_port_id,pi_trans_origin_port_id;


             ELSIF pi_cost_type_id IN (253) THEN --RFC 144
             --CR66+69 Scenario-10,20; Lane Not contracted and rates not found for validity period checks
              EXECUTE IMMEDIATE 'SELECT COUNT(1)
		                   FROM   t_inb_rates rates,
							      t_inb_rates_details det
						   WHERE  rates.rates_id = det.rates_id
								  AND rates.active_status =''Y''
								  AND rates.carrier_id    = :1
								  AND det.cost_type_id    = :2
								  AND det.unit_type 	   = :3
								  AND rates.port_loading_id =:4
								  AND det.currency_id       =:5'
								  INTO po_rates_cnt_excl_shpdate
								  USING pi_carrier_id,pi_cost_type_id,lv_unittypes,pi_trans_origin_port_id,pi_currency_id;

                 --CR66+69 Scenario-16; wrong invoice currency from carrier
                 EXECUTE IMMEDIATE 'SELECT COUNT(1)
		                   FROM   t_inb_rates rates,
							      t_inb_rates_details det
						   WHERE  rates.rates_id = det.rates_id
								  AND rates.active_status =''Y''
								  AND rates.carrier_id    = :1
								  AND det.cost_type_id    = :2
								  AND to_date(:3) BETWEEN start_date AND end_date
								  AND det.unit_type 	   = :4
								  AND rates.port_loading_id =:5'
								  INTO po_rates_cnt_excl_curr
								  USING pi_carrier_id,pi_cost_type_id,pi_shipment_date,lv_unittypes,pi_trans_origin_port_id;

           END IF;

        ELSE
			NULL;
		END IF;
	END IF;
	/*CR66+69 changes ends*/


EXCEPTION
	WHEN NO_DATA_FOUND THEN
		--po_unittype:=lv_unittypes;
		NULL;
	WHEN OTHERS THEN
		--po_error_message:=' CostType <'|| v_costType|| '>, '|| 'Carrier <'|| v_carrier|| '>, shipmentDate <'||pi_shipment_date||'>';
		NULL;

END sp_cost_calculation_air_truck;

END pkg_inb_inv_Cost_Calculation;