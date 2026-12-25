ALTER SESSION SET CURRENT_SCHEMA=FIA;

alter table t_inb_inv_cont_line_item
add service_type varchar2(20 char);

UPDATE T_INB_COSTTYPE_MANDATORY_FIELDS
set active_status='N'
where key_id=119;
commit;

Insert into T_INB_COSTTYPE_MANDATORY_FIELDS (KEY_ID,SHIP_MODE_ID,SHIPTYPE_ID,COST_TYPE_ID,FACTORY,ORIGIN_COUNTRY,DISCHARGE_COUNTRY,FINAL_DEST_COUNTRY,PORT_OF_LOADING,PORT_OF_DISCHARGE,FINAL_DESTINATION,ORIGIN_RAIL_RAMP,DEST_RAIL_RAMP,MCC_HUB,ONCARRIAGE_TRANS_MODE,MIN_COST,FREE_DAYS,SERVICE_TYPE,SERVICE_LEVEL,OF_LT_FAST,OF_LT_SLOW,OF_LCL_LT_P2P,OF_LCL_LT_P2D,OF_LT_OC_P2D_RAIL,OF_LT_OC_P2D_TRUCK,ALLOCATION,SHPT_DATE_VALID_FROM,SHPT_DATE_VALID_TO,ACTIVE_STATUS,RATES_QUERY_STMT,RATES_ERROR_STMT) values (142,1,7,2,'N','Y','N','N','Y','N','N','N','N','N','N','N','N','Y','Y','N','N','N','N','N','N','N',to_date('01-OCT-22 12.00.00','DD-MON-RR HH.MI.SS'),to_date('31-DEC-30 12.00.00','DD-MON-RR HH.MI.SS'),'Y','SELECT RATES_ID FROM T_INB_RATES WHERE ACTIVE_STATUS = ''Y'' AND shiptype_id = 7 AND cost_type_id = 2 AND carrier_id = :carrierId AND service_level_id = :serviceLevelId AND to_date(:shipmentDate) BETWEEN start_date AND end_date AND port_loading_id =  :portOfLoadingId ','ShipType <:shipTypeCode>, CostType <:costTypeCode>, Carrier <:carrierCode>, ServiceLevel <:serviceLevelCode>, ShipmentDate <:shipmentDate>, POL <:portOfLoading>');
commit;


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
		   AND rownum = 1;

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

	EXCEPTION
		WHEN OTHERS THEN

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

						----DBMS_OUTPUT.PUT_LINE('Cont pipeline: v_calc_units -- '||v_calc_units);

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
/


create or replace PACKAGE BODY PKG_LOAD_INBOUND_INVOICES
AS
	v_interface_name          	VARCHAR2 (100) := 'PKG_LOAD_INBOUND_INVOICES';
	v_modified_by             	VARCHAR2 (100) := 'INB_INVOICE_LOADING';
	v_process_id              	NUMBER;
	v_event_id                	NUMBER;
	v_no_of_rec_proces        	NUMBER;
	v_err_msg                 	VARCHAR2 (4000);
	v_idx                     	NUMBER;
	v_errno                   	NUMBER;
	v_ship_date_tolerance     	NUMBER;
	v_split_ratio_tolerance   	NUMBER;
	lt_idx						NUMBER:=0;

	lv_status					NUMBER;
	lr_fia_conf_rec				t_fia_config%ROWTYPE;
	lv_misc_cost_notes			VARCHAR2(100):='Added Misc Charges cost type for blank cost types received from carrier.';

	TYPE lt_new_misc_cost_types IS TABLE OF VARCHAR2(20) INDEX BY PLS_INTEGER;

	lt_new_misc_cost_type_id lt_new_misc_cost_types;
	lv_new_misc_cost_type_id	VARCHAR2(20);

	--Nested table for error codes
	TYPE lt_error_code IS TABLE OF NUMBER;
	lt_error_code_val	lt_error_code:=lt_error_code();

	--Configured demurrage cost type codes
	lv_costtypes_code_val  VARCHAR2(100);

	lv_updated_cnt				NUMBER;
	lv_br_check					VARCHAR2(200);

	TYPE gv_shipment_no IS TABLE OF VARCHAR2(100) INDEX BY VARCHAR2(100);
	gv_shipment_no_val			gv_shipment_no;

	--MCC Checking cost type codes
	lv_costtype_code_mcc  VARCHAR2(100);
	lv_duplicate_edi_codes	VARCHAR2(2000);

PROCEDURE pr_preprocess_invoices
IS
/*****************************************************************************************
NAME:       PR_PREPROCESS_INVOICES
PURPOSE:    This procedure is used to process the data available in staging tables before loading data into FIP main tables.
REVISIONS:
VER            DATE                   AUTHOR             DESCRIPTION
---------  ----------            ---------------     ------------------------------------
1.0        10/26/2015                 Suneeja         Created this Procedure.
2.0        04/25/2017                 Jwala           Updated so as to fit for FIP Phase-II Air/Truck
************************************************************************ ***************/
	-- fetch invoice level marked as pre-process start
	CURSOR fetchinvoices
	IS
	SELECT invoice_no, carrier_forwarder_code, inv_version
	FROM t_inb_inv_stg
	WHERE status = pkg_common_util.v_inb_inv_preprocess_start;

	TYPE fetchinvoices_tab IS TABLE OF fetchinvoices%ROWTYPE INDEX BY PLS_INTEGER;

	v_fetchinvoices_tab         fetchinvoices_tab;

	Type rec_fetchinvoices IS RECORD
	(
		invoice_no				varchar2(40),
		carrier_forwarder_code	varchar2(20),
		inv_version				number,
		message_id				VARCHAR2(50)
	);

	TYPE rec_fetchinvoices_tab IS TABLE OF rec_fetchinvoices;

	v_rec_fetchinvoices_tab	rec_fetchinvoices_tab;

    -- Populate other BL's from the shipment tables based on container no , Shipped date (for MBL case only)
	CURSOR fetchotherbls
	IS
	SELECT po.bl_no,
		   SUM(po.volume) volume,
		   SUM(po.weight) weight,
		invoice.carrier_forwarder_code,
		invoice.invoice_no,
		invoice.inv_version,
		invoice.carrier_id,
		invoice.master_bl_no,
		invoice.message_id
	FROM t_inb_po po,
		t_inb_shipment shipment,
		t_inb_inv_stg invoice
	WHERE
		invoice.ship_mode_id = pkg_common_util.v_ocean_shipmode_1  --Phase II Populate other BLs only Applicable to OCEAN Invoices
	    AND po.shpt_id = shipment.shpt_id
		AND po.active_status = shipment.active_status
		AND po.active_status = pkg_common_util.v_y_status
		AND po.container_no  IN
		(
			SELECT DISTINCT container_no FROM t_inb_po
			WHERE  bl_no = invoice.master_bl_no
				   AND  invoice.status = pkg_common_util.v_inb_inv_preprocess_start
				   AND  active_status = pkg_common_util.v_y_status
		)
		AND invoice.status = pkg_common_util.v_inb_inv_preprocess_start
		AND invoice.invoice_level = pkg_common_util.v_mbl_indicator
		AND invoice.cmp_bl_count = pkg_common_util.v_matched
	GROUP BY po.bl_no,invoice.carrier_forwarder_code,invoice.invoice_no,invoice.inv_version,
             invoice.carrier_id,invoice.master_bl_no,invoice.message_id;

    TYPE tbl_type_fetchotherbls IS TABLE OF fetchotherbls%ROWTYPE;

	v_fetchotherbls             tbl_type_fetchotherbls;

	-- Split cost to other BL's from the MBL (for MBL case only)
	CURSOR fetchmbldetails
	IS
	SELECT  invoice.invoice_no,
			invoice.carrier_id,
			invoice.bl_count,
			invoice.master_bl_no,
			lineitem.container_bl_no,
			lineitem.split_ratio,
			lineitem.rate,
			lineitem.rate_qualifier,
			lineitem.qty,
			lineitem.currency,
			lineitem.cost_type_code,
			lineitem.fip_cost_type_code,
			lineitem.cost_type_id,
			lineitem.currency_id,
			lineitem.invoiced_cost,
			lineitem.status,
			lineitem.inv_version,
			lineitem.rowid rowids,
			invoice.message_id
	 FROM   t_inb_inv_stg invoice,
			t_inb_inv_line_item_stg lineitem
	 WHERE  invoice.invoice_no = lineitem.invoice_no
			AND invoice.carrier_id = lineitem.carrier_id
			AND invoice.inv_version = lineitem.inv_version
			--AND invoice.master_bl_no = lineitem.container_bl_no
			AND invoice.invoice_level = pkg_common_util.v_mbl_indicator
			AND invoice.cmp_bl_count = pkg_common_util.v_matched
			AND invoice.status = lineitem.status
			AND lineitem.container_bl_identifier =pkg_common_util.v_bl_indicator
			AND invoice.status = pkg_common_util.v_inb_inv_preprocess_start
			AND invoice.message_id = lineitem.message_id
			AND invoice.ship_mode_id = pkg_common_util.v_ocean_shipmode_1 --Phase II --Split ratio is only applicable to Ocean
			;

	TYPE tbl_type_fetchmbldetails IS TABLE OF fetchmbldetails%ROWTYPE;

	v_fetchmbldetails           tbl_type_fetchmbldetails;


      -- fetch BL Number, Cost type already invoiced under some other invoice (Check BL Number , Cost Type invoiced already)
	  --//6.10.2 Auto approval of credit notes
	CURSOR checkblcostypeavailable
	IS
	SELECT
		bllineitem.invoice_no,
		bllineitem.carrier_id,
		bllineitem.inv_version,
		bllineitem.container_bl_no,
		bllineitem.cost_type_id,
		bllineitem.rowids,
		bllineitem.message_id
	FROM
	(
		SELECT 	invoice.invoice_no,
				invoice.carrier_id,
				invoice.inv_version,
				lineitemstg.container_bl_no,
				lineitemstg.cost_type_id,
				lineitemstg.rowid rowids,
				(
					SELECT 	SUM(NVL(split_ratio,0))
					FROM   	t_inb_inv_bl_line_item bllineitem,
							t_inb_invoice inv
					WHERE 	bllineitem.bl_no 					= lineitemstg.container_bl_no
							AND bllineitem.cost_type_id 			= lineitemstg.cost_type_id
							AND bllineitem.active_status 			= pkg_common_util.v_y_status
							AND bllineitem.inv_version 				= pkg_common_util.v_inb_inv_version_def
							AND inv.inv_id = bllineitem.inv_id
							AND inv.active_status = pkg_common_util.v_y_status
							AND inv.is_cancelled_cn IS NULL
				) split_ratio ,
				lineitemstg.split_ratio lineitemstg_split_ratio,
				invoice.message_id
		FROM 	t_inb_inv_line_item_stg lineitemstg,
				t_inb_inv_stg invoice
		WHERE   invoice.status = lineitemstg.status
				AND invoice.invoice_no = lineitemstg.invoice_no
				AND invoice.carrier_forwarder_code = lineitemstg.carrier_forwarder_code
				AND invoice.inv_version = lineitemstg.inv_version
				AND invoice.status 		= pkg_common_util.v_inb_inv_preprocess_start
				AND lineitemstg.container_bl_identifier = pkg_common_util.v_bl_indicator
				AND lineitemstg.message_id = invoice.message_id
	) bllineitem
	WHERE (lineitemstg_split_ratio + bllineitem.split_ratio) > (pkg_common_util.v_split_ratio_1 + v_split_ratio_tolerance);

    TYPE tbl_checkblcostypeavailable IS TABLE OF checkblcostypeavailable%ROWTYPE;

    v_checkblcostypeavailable   tbl_checkblcostypeavailable;

    -- fetch Container Number, Costtype already invoiced under some other invoice (Check Container Number , Cost Type invoiced already)
	--//6.10.2 Auto approval of credit notes
    CURSOR checkcontnocostype
    IS
	SELECT
			contlineitem.invoice_no,
			contlineitem.carrier_id,
			contlineitem.inv_version,
			contlineitem.container_bl_no,
			contlineitem.cost_type_id,
			contlineitem.rowids,
			contlineitem.message_id
	FROM
	(
		SELECT 	invoice.invoice_no,
				invoice.carrier_id,
				invoice.inv_version,
				lineitemstg.container_bl_no,
				lineitemstg.cost_type_id,
				lineitemstg.rowid rowids,
			(
				SELECT 	SUM(NVL(split_ratio,0))
				FROM   	t_inb_inv_cont_line_item contlineitem,
						t_inb_invoice inv
				WHERE 	contlineitem.container_no = lineitemstg.container_bl_no
						AND contlineitem.cost_type_id = lineitemstg.cost_type_id
						AND contlineitem.active_status = pkg_common_util.v_y_status
						AND contlineitem.inv_version = pkg_common_util.v_inb_inv_version_def
						AND inv.inv_id = contlineitem.inv_id
						AND inv.active_status = pkg_common_util.v_y_status
						AND inv.is_cancelled_cn IS NULL
						AND invoice.shipment_date BETWEEN inv.shipment_date - v_ship_date_tolerance AND inv.shipment_date + v_ship_date_tolerance
			) split_ratio ,
			lineitemstg.split_ratio lineitemstg_split_ratio,
			lineitemstg.message_id
	FROM 	t_inb_inv_line_item_stg lineitemstg,
			t_inb_inv_stg invoice
	WHERE   invoice.status = lineitemstg.status
			AND invoice.invoice_no = lineitemstg.invoice_no
			AND invoice.carrier_forwarder_code = lineitemstg.carrier_forwarder_code
			AND invoice.inv_version = lineitemstg.inv_version
			AND invoice.status = pkg_common_util.v_inb_inv_preprocess_start
			AND lineitemstg.container_bl_identifier =  pkg_common_util.v_container_indicator
			AND invoice.message_id = lineitemstg.message_id
	)	contlineitem
	WHERE (lineitemstg_split_ratio + contlineitem.split_ratio) > (pkg_common_util.v_split_ratio_1 + v_split_ratio_tolerance);

    TYPE tbl_checkcontnocostype IS TABLE OF checkcontnocostype%ROWTYPE;

    v_checkcontnocostype        tbl_checkcontnocostype;

	--Phase II
	--SO Disputed Check
	/*
	CURSOR checksocostypeavailable
	IS
	SELECT 	invoice.invoice_no,
			invoice.carrier_id,
			invoice.inv_version,
			lineitemstg.container_bl_no,
			lineitemstg.cost_type_id,
			lineitemstg.rowid rowids,
			invoice.message_id
	FROM 	t_inb_inv_line_item_stg lineitemstg,
			t_inb_inv_stg invoice
	WHERE   invoice.status = lineitemstg.status
			AND invoice.invoice_no = lineitemstg.invoice_no
			AND invoice.carrier_forwarder_code = lineitemstg.carrier_forwarder_code
			AND invoice.inv_version = lineitemstg.inv_version
			AND invoice.status 		= pkg_common_util.v_inb_inv_preprocess_start
			AND lineitemstg.container_bl_identifier = pkg_common_util.v_so_indicator
			AND lineitemstg.message_id = invoice.message_id
			AND EXISTS
			(
				SELECT  1
				FROM   	t_inb_inv_so_line_item solineitem,
						t_inb_invoice inv
				WHERE 	solineitem.so_no 					= lineitemstg.container_bl_no
						AND solineitem.cost_type_id 			= lineitemstg.cost_type_id
						AND solineitem.active_status 			= pkg_common_util.v_y_status
						AND solineitem.inv_version 				= pkg_common_util.v_inb_inv_version_def
						AND inv.inv_id = solineitem.inv_id
						AND inv.active_status = pkg_common_util.v_y_status
						AND inv.is_cancelled_cn IS NULL
			);

    TYPE tbl_checksocostypeavailable IS TABLE OF checksocostypeavailable%ROWTYPE;

    v_checksocostypeavailable   tbl_checksocostypeavailable;
	*/


      -- fetch line item errors
    CURSOR fetchlineitemerrors
    IS
	SELECT	invoice_no,
			carrier_forwarder_code,
			container_bl_no,
			inv_version,
			carrier_id,
			currency_id,
			cost_type_id,
			lineitem.message_id,
			lineitem.cost_type_code,
			lineitem.currency
	FROM 	t_inb_inv_line_item_stg lineitem
	WHERE   EXISTS
			   (SELECT 1 FROM t_inb_inv_stg inv
				WHERE  inv.invoice_no = lineitem.invoice_no
						AND inv.carrier_forwarder_code = lineitem.carrier_forwarder_code
						AND inv.inv_version = lineitem.inv_version
						AND inv.status = pkg_common_util.v_inb_inv_preprocess_start
						AND inv.message_id = lineitem.message_id
				)
			AND status = pkg_common_util.v_inb_inv_preprocess_start
			AND ( carrier_id IS NULL  OR currency_id IS NULL  OR cost_type_id IS NULL );
				--<<WAVE2 Requirement >>----

	--For Brazil country should have exchange rate as well as local currency net amount fields
    --New CR 6.26 Similar logic of Brazil and need to implement for China
	CURSOR cur_br_invoice_check
	IS
	SELECT
			invoice_no,
			carrier_forwarder_code,
			inv_version,
			exchange_rate,
			message_id,
			(
				SELECT 	COUNT(1)
				FROM 	t_inb_inv_line_item_stg line_stg
				WHERE 	line_stg.status = pkg_common_util.v_inb_inv_preprocess_start
						AND  line_stg.invoice_no = inv.invoice_no
						AND  line_stg.carrier_forwarder_code = inv.carrier_forwarder_code
						AND  line_stg.inv_version  = inv.inv_version
						AND  inv.message_id = inv.message_id
						AND  line_stg.cost_type_id IN (13,pkg_common_util.g_iof_costtype_id) -- Need to change these values
			) of_iof_costtypes_count,
			inv.final_dest_ctry_id
	FROM 	t_inb_inv_stg inv
	WHERE   status = pkg_common_util.v_inb_inv_preprocess_start
			AND inv.final_dest_ctry_id IN (pkg_common_util.g_brazil_cntry_id);--,pkg_common_util.g_china_cntry_id);


	lv_error_count			NUMBER;
	lv_error_idx			NUMBER;
	ltrec_invoice 			gtrec_invoice;


	CURSOR cur_invoice_data IS
	SELECT	rr.*,kk.rowid rowids
	FROM 	gt_temp_invoice_loading rr,
			t_inb_inv_line_item_stg kk
	WHERE 	rr.invoice_no = kk.invoice_no
			AND rr.inv_version = kk.inv_version
			AND rr.carrier_id = kk.carrier_id
			AND kk.status = pkg_common_util.v_inb_inv_preprocess_start
			AND rr.message_id =kk.message_id;

	TYPE tbl_cur_invoice_date IS TABLE OF cur_invoice_data%ROWTYPE;

	tbl_cur_invoice_details 	tbl_cur_invoice_date;

	--Shipment Table invoiced column updation
	--Checking the date range for container only, not for BL
	CURSOR cur_shipment_invoice IS
	SELECT DISTINCT rowids,SHIPMENT_ID
	FROM
	(
	SELECT shipment.rowid rowids,SHIPMENT.SHIPMENT_ID
	FROM
		t_inb_inv_stg ss,
		t_inb_inv_container_stg incont,
		t_inb_po tt,
		t_inb_shipment shipment
	WHERE	ss.invoice_no = incont.invoice_no
			AND ss.inv_version  = incont.inv_version
			AND SS.CARRIER_FORWARDER_CODE = incont.carrier_forwarder_code
			AND TT.CONTAINER_NO = incont.container_no
			--AND TT.SHIPMENT_ID = shipment.shipment_id
			AND tt.shpt_id  = shipment.shpt_id
			AND ss.shipment_date BETWEEN
			( CASE WHEN fn_costtypes_check_for_estpod(ss.invoice_no,null,ss.carrier_forwarder_code,'INVOICE_LODING',lv_costtypes_code_val)=0 THEN shipment.est_pod_date - v_ship_date_tolerance ELSE   shipment.shipped_date - v_ship_date_tolerance END )
			 AND ( CASE WHEN fn_costtypes_check_for_estpod(ss.invoice_no,null,ss.carrier_forwarder_code,'INVOICE_LODING',lv_costtypes_code_val)=0 THEN shipment.est_pod_date + v_ship_date_tolerance  ELSE  shipment.shipped_date + v_ship_date_tolerance END )
			AND ss.dest_ctry_id = shipment.pod_ctry_id
--			AND ss.shipment_date BETWEEN   shipment.shipped_date - v_ship_date_tolerance AND   shipment.shipped_date + v_ship_date_tolerance
			AND SS.container_no_check  = pkg_common_util.v_y_status
			AND ss.status = pkg_common_util.v_inb_inv_preprocess_start
			AND incont.status =  pkg_common_util.v_inb_inv_preprocess_start
			AND ss.inv_version = pkg_common_util.v_inb_inv_version_def
			AND ss.message_id = incont.message_id
	UNION
	SELECT shipment.rowid rowids,SHIPMENT.SHIPMENT_ID
	FROM
			t_inb_inv_stg ss,
			t_inb_inv_bl_stg incont,
			t_inb_po tt,
			t_inb_shipment shipment
	WHERE	ss.invoice_no = incont.invoice_no
			AND ss.inv_version  = incont.inv_version
			AND SS.CARRIER_FORWARDER_CODE = incont.carrier_forwarder_code
			AND TT.bl_no = incont.bl_no
			AND tt.shpt_id  = shipment.shpt_id
			--AND TT.SHIPMENT_ID = shipment.shipment_id
			--AND ss.shipment_date BETWEEN   shipment.shipped_date - v_ship_date_tolerance AND   shipment.shipped_date + v_ship_date_tolerance
			AND SS.bl_no_check  = pkg_common_util.v_y_status
			AND ss.status = pkg_common_util.v_inb_inv_preprocess_start
			AND incont.status =  pkg_common_util.v_inb_inv_preprocess_start
			AND ss.inv_version = pkg_common_util.v_inb_inv_version_def
			AND ss.message_id = incont.message_id
	)		;

	TYPE tbl_cur_shipment_invoice IS TABLE OF cur_shipment_invoice%ROWTYPE;

	tbl_cur_shipment_invoice1 	tbl_cur_shipment_invoice;

	--Duplicate Cost types handling if cost types missed
	CURSOR cur_duplicate_cost_types IS
	SELECT  rowids,
			CASE WHEN rownumber = 1 THEN sum_invoiced_cost END invoiced_cost,
			CASE WHEN rownumber = 1 THEN pkg_common_util.v_n_status ELSE pkg_common_util.v_y_status END duplicate_cost_type,
			invoice_no,
			carrier_forwarder_code,
			cost_type_id,
			invoiced_cost actual_invoice_cost,
			carrier_id,
			inv_version,
			message_id
	FROM
	(
		SELECT  ROWID rowids,
				invoice_no, carrier_forwarder_code, inv_version,
				container_bl_identifier, container_bl_no,
				cost_type_id, NVL(invoiced_cost,0) invoiced_cost,
				SUM(NVL(invoiced_cost,0)) over(PARTITION BY invoice_no, carrier_forwarder_code, inv_version,
				container_bl_identifier, container_bl_no,
				cost_type_id,message_id) sum_invoiced_cost,
				COUNT(1) over (PARTITION BY invoice_no, carrier_forwarder_code, inv_version,
								container_bl_identifier, container_bl_no,cost_type_id,message_id) total_recs,
				ROW_NUMBER() over(PARTITION BY invoice_no, carrier_forwarder_code, inv_version,
									container_bl_identifier, container_bl_no,
									cost_type_id ORDER BY invoice_no, carrier_forwarder_code, inv_version,
											container_bl_identifier, container_bl_no,cost_type_id,message_id) rownumber,
				carrier_id,
				message_id
		FROM    t_inb_inv_line_item_stg s
		WHERE   s.status = pkg_common_util.v_inb_inv_preprocess_start
	)
	WHERE 	total_recs>1;

	TYPE tbl_cur_duplicate_costs IS TABLE OF cur_duplicate_cost_types%ROWTYPE;

	tbl_cur_duplicate_costs1 	tbl_cur_duplicate_costs;

	lv_line_count				NUMBER;
	lv_status_count				NUMBER;

	--Invoiced cost difference between header and line items in staging table
	CURSOR cur_invoice_cost_diff
	IS
	SELECT  stg.invoice_no,stg.inv_version,stg.carrier_forwarder_code,stg.carrier_id,stg.invoiced_cost,line.line_cost,stg.currency,stg.message_id, stg.final_dest_ctry_id
	FROM 	t_inb_inv_stg stg,
			(
				SELECT  line.invoice_no,line.inv_version,line.carrier_forwarder_code,line.carrier_id,SUM(NVL(line.invoiced_cost,0)) line_cost,
						message_id
				FROM	t_inb_inv_line_item_stg line
				WHERE	status = pkg_common_util.v_inb_inv_preprocess_start
				GROUP BY line.invoice_no,line.inv_version,line.carrier_forwarder_code,line.carrier_id,
						 message_id
			) line
	WHERE	stg.status = pkg_common_util.v_inb_inv_preprocess_start
			AND stg.invoice_no = line.invoice_no(+)
			AND stg.inv_version = line.inv_version(+)
			AND stg.carrier_forwarder_code = line.carrier_forwarder_code(+)
			AND stg.carrier_id = line.carrier_id(+)
			AND stg.message_id = line.message_id(+)
			AND stg.invoiced_cost<>NVL(line.line_cost,0)
	UNION
	SELECT  stg.invoice_no,stg.inv_version,stg.carrier_forwarder_code,stg.carrier_id,NULL,NULL,stg.currency,stg.message_id, stg.final_dest_ctry_id
	FROM 	t_inb_inv_stg stg
	WHERE 	stg.status = pkg_common_util.v_inb_inv_preprocess_start
			AND stg.invoiced_cost IS NULL;


	--Invoice (container data+Line item) or (BL Data+Line item ) check in staging table
    CURSOR cur_inv_cont_bl_line_item_diff
    IS
    SELECT stg.invoice_no,stg.inv_version,stg.carrier_forwarder_code,stg.carrier_id,stg.invoiced_cost,stg.currency,stg.message_id, stg.final_dest_ctry_id
      FROM t_inb_inv_stg stg
     WHERE     NOT EXISTS
                      (SELECT 1
                         FROM (SELECT cont_stg.invoice_no,cont_stg.inv_version,cont_stg.carrier_forwarder_code,cont_stg.carrier_id,
                                      cont_stg.message_id FROM T_INB_INV_CONTAINER_STG cont_stg,
                                      t_inb_inv_line_item_stg line
                                WHERE     cont_stg.status = pkg_common_util.v_inb_inv_preprocess_start
                                      AND line.CONTAINER_BL_IDENTIFIER = 'CTN'
                                      AND cont_stg.invoice_no = line.invoice_no
                                      AND cont_stg.inv_version = line.inv_version
                                      AND cont_stg.carrier_forwarder_code = line.carrier_forwarder_code
                                      AND cont_stg.carrier_id = line.carrier_id
                                      AND cont_stg.message_id = line.message_id
                               UNION
                               SELECT bl_stg.invoice_no,bl_stg.inv_version,bl_stg.carrier_forwarder_code,bl_stg.carrier_id,
                                      bl_stg.message_id FROM T_INB_INV_BL_STG bl_stg,
                                      t_inb_inv_line_item_stg line
                                WHERE     bl_stg.status =
                                             pkg_common_util.v_inb_inv_preprocess_start
                                      AND line.CONTAINER_BL_IDENTIFIER = 'BOL'
                                      AND bl_stg.invoice_no = line.invoice_no
                                      AND bl_stg.inv_version = line.inv_version
                                      AND bl_stg.carrier_forwarder_code =
                                             line.carrier_forwarder_code
                                      AND bl_stg.carrier_id = line.carrier_id
                                      AND bl_stg.message_id = line.message_id
								UNION
                                SELECT bl_stg.invoice_no,bl_stg.inv_version,bl_stg.carrier_forwarder_code,bl_stg.carrier_id,
                                      bl_stg.message_id FROM t_inb_inv_so_stg bl_stg,
                                      t_inb_inv_line_item_stg line
                                WHERE     bl_stg.status =
                                             pkg_common_util.v_inb_inv_preprocess_start
                                      AND line.CONTAINER_BL_IDENTIFIER = 'SO'
                                      AND bl_stg.invoice_no = line.invoice_no
                                      AND bl_stg.inv_version = line.inv_version
                                      AND bl_stg.carrier_forwarder_code =
                                             line.carrier_forwarder_code
                                      AND bl_stg.carrier_id = line.carrier_id
                                      AND bl_stg.message_id = line.message_id
									  ) line
                        WHERE     stg.invoice_no = line.invoice_no
                              AND stg.inv_version = line.inv_version
                              AND stg.carrier_forwarder_code = line.carrier_forwarder_code
                              AND stg.carrier_id = line.carrier_id
                              AND stg.message_id = line.message_id)
                              AND stg.message_id IS NOT NULL
							  AND stg.status = pkg_common_util.v_inb_inv_preprocess_start;

	lv_config_error_codes			VARCHAR2(100);
	lv_bill_costtype_error			VARCHAR2(4000);
    v_status                        NUMBER;
    lv_nl_stopped_billto            VARCHAR2(4000);


	--Create dummy invalid location code during loading process as per CR 66 + 69
	CURSOR cur_not_existing_loc
	IS
	SELECT UPPER(s.origin_port_code) location_code
	FROM   t_inb_inv_stg s
	WHERE  s.status=pkg_common_util.v_inb_inv_stg_load_comp
	AND    length(s.origin_port_code)=5
	AND    s.origin_port_code IS NOT NULL
	AND    EXISTS
	(
			SELECT 1 FROM t_country cc WHERE cc.country_code=SUBSTR(UPPER(s.origin_port_code),1,2)
	)
	AND    NOT EXISTS (SELECT 1 FROM t_location_code ll where ll.location_code=UPPER(s.origin_port_code))
	UNION
	SELECT UPPER(s.dest_port_code)
	FROM   t_inb_inv_stg s
	WHERE  s.status=pkg_common_util.v_inb_inv_stg_load_comp
	AND    length(s.dest_port_code)=5
	AND    s.dest_port_code IS NOT NULL
	AND    EXISTS
	(
			SELECT 1 FROM t_country cc WHERE cc.country_code=SUBSTR(UPPER(s.dest_port_code),1,2)
	)
	AND    NOT EXISTS (SELECT 1 FROM t_location_code ll where ll.location_code=UPPER(s.dest_port_code))
	UNION
	SELECT UPPER(s.final_dest_city_code)
	FROM   t_inb_inv_stg s
	WHERE  s.status=pkg_common_util.v_inb_inv_stg_load_comp
	AND    length(s.final_dest_city_code)=5
	AND    s.final_dest_city_code IS NOT NULL
	AND    EXISTS
	(
			SELECT 1 FROM t_country cc WHERE cc.country_code=SUBSTR(UPPER(s.final_dest_city_code),1,2)
	)
	AND    NOT EXISTS (SELECT 1 FROM t_location_code ll where ll.location_code=UPPER(s.final_dest_city_code))
	UNION
	SELECT UPPER(s.origin_port_code)
	FROM   t_inb_inv_so_stg s
	WHERE  s.status=pkg_common_util.v_inb_inv_stg_load_comp
	AND    length(s.origin_port_code)=5
	AND    s.origin_port_code IS NOT NULL
	AND    EXISTS
	(
			SELECT 1 FROM t_country cc WHERE cc.country_code=SUBSTR(UPPER(s.origin_port_code),1,2)
	)
	AND    NOT EXISTS (SELECT 1 FROM t_location_code ll where ll.location_code=UPPER(s.origin_port_code))
	UNION
	SELECT UPPER(s.destination_port_code)
	FROM   t_inb_inv_so_stg s
	WHERE  s.status=pkg_common_util.v_inb_inv_stg_load_comp
	AND    length(s.destination_port_code)=5
	AND    s.destination_port_code IS NOT NULL
	AND    EXISTS
	(
			SELECT 1 FROM t_country cc WHERE cc.country_code=SUBSTR(UPPER(s.destination_port_code),1,2)
	)
	AND    NOT EXISTS (SELECT 1 FROM t_location_code ll where ll.location_code=UPPER(s.destination_port_code));

   CURSOR cur_tax_code_validation
   IS
   SELECT invoice_no,
           inv_version,
           Message_id,        
           Material_tax_code,
           CASE WHEN tax_level<>'H' THEN 'Tax code details missing in invoice'
                WHEN tax_level='H' AND Material_tax_code IS NULL AND material_tax_percentage IS NULL
                    THEN 'Tax code details missing in invoice'
                WHEN tax_level='H' AND Material_tax_code IS NULL AND material_tax_percentage IS NOT NULL
                    THEN 'Tax code details incorrect in invoice'
                WHEN tax_level='H' AND Material_tax_code IS NOT NULL AND material_tax_percentage IS NULL
                    THEN 'Tax code details incorrect in invoice' END err_msg
     FROM   t_inb_inv_stg
     WHERE status = pkg_common_util.v_inb_inv_preprocess_start
     AND tax_level<>'H' OR Material_tax_code IS NULL OR material_tax_percentage IS NULL; 


    CURSOR cur_not_existing_tax_code
	IS
    SELECT invoice.invoice_no,
           invoice.carrier_id,
           invoice.inv_version,
           invoice.Message_id,
           invoice.final_dest_ctry_id,
           lineitem.cost_type_id,
           invoice.Material_tax_code
     FROM  t_inb_inv_stg invoice
     JOIN  t_inb_inv_line_item_stg lineitem
      ON   invoice.invoice_no = lineitem.invoice_no
       AND invoice.carrier_id = lineitem.carrier_id
       AND invoice.inv_version = lineitem.inv_version
       AND invoice.message_id = lineitem.message_id
       AND invoice.status = pkg_common_util.v_inb_inv_preprocess_start
       AND lineitem.status = pkg_common_util.v_inb_inv_preprocess_start
     LEFT JOIN  t_tax_validation tax
      ON   tax.destination_country = invoice.final_dest_ctry_id
       AND tax.cost_type_id = lineitem.cost_type_id
     WHERE  1 = CASE WHEN invoice.final_dest_ctry_id = tax.destination_country AND tax.cost_type_id = lineitem.cost_type_id
                         AND NVL(invoice.Material_tax_code,' ') <> tax.tax_code THEN 1
                      ELSE 0 END;

	lv_loc_exists				NUMBER;

    lv_inv_linking PKG_LOAD_INBOUND_INVOICES.t_invoices;


BEGIN
      /* ------------------------------ Event Logging ------------------------------------- */
	pkg_common_util.v_procedure_name := 'PR_PREPROCESS_INVOICES';
	v_event_id 						 := sq_event_id.NEXTVAL;
	v_no_of_rec_proces 				 := 0;

	-- fetch configured shipped_date_tolerance
	lv_status:=pkg_common_util.fn_get_fia_config_det
			(
				pi_key_category		=> pkg_common_util.v_ship_date_tolerance,
				pi_key_name			=> pkg_common_util.v_ship_date_key,
				po_config_rec		=> lr_fia_conf_rec
			);
	v_ship_date_tolerance:=NVL(lr_fia_conf_rec.key_value,30);

	-- fetch configured split_ratio_tolerance
	lv_status:=pkg_common_util.fn_get_fia_config_det
			(
				pi_key_category		=> pkg_common_util.v_split_ratio_tolerance,
				pi_key_name			=> pkg_common_util.v_split_ratio_key,
				po_config_rec		=> lr_fia_conf_rec
			);
	v_split_ratio_tolerance:=lr_fia_conf_rec.key_value;

	--Configured error codes fetching
	lv_status:=pkg_common_util.fn_get_fia_config_det
			(
				pi_key_category		=> 'INVOICE_LOADING_ERROR',
				pi_key_name			=> 'LOADING_ERROR',
				po_config_rec		=> lr_fia_conf_rec
			);
	lv_config_error_codes:=lr_fia_conf_rec.key_value;

	--Configured demurage cost types codes fetching

	lv_status:=pkg_common_util.fn_get_fia_config_det
			(
				pi_key_category		=> 'DEMURRAGE_COSTTYPES',
				pi_key_name			=> 'DEMURRAGE_COSTTYPES',
				po_config_rec		=> lr_fia_conf_rec
			);
	lv_costtypes_code_val:=lr_fia_conf_rec.key_value;

	lv_status:=pkg_common_util.fn_get_fia_config_det
					(
					pi_key_category		=> 'MCC_COSTTYPES',
				    pi_key_name			=> 'MCC_COSTTYPES',
				    po_config_rec		=> lr_fia_conf_rec
				    );
	lv_costtype_code_mcc:=lr_fia_conf_rec.key_value;

	--Move the error codes into nested table array variable
	BEGIN

		lt_error_code_val.DELETE;

		SELECT results BULK COLLECT INTO lt_error_code_val
		FROM (
			SELECT regexp_substr(lv_config_error_codes,'[^,]+', 1, LEVEL) results from dual
			CONNECT BY regexp_substr(lv_config_error_codes, '[^,]+', 1, LEVEL) IS NOT NULL
		)  ;
	EXCEPTION
		WHEN OTHERS THEN
			NULL;
	END;

      -- log event into t_fia_event_log table with Started status
    pkg_common_util.pr_event_log
	(
         p_event_id          => v_event_id,
         p_process_id        => v_process_id,
         p_proc_name         => pkg_common_util.v_procedure_name,
         p_no_of_rec_proce   => v_no_of_rec_proces,
         p_status            => pkg_common_util.v_status_start,
         p_process_name      => v_interface_name
	);

	--Deleting Associative Array Before assigning new invoice version if invoice already exists
	gt_new_invoice_ver.DELETE;

	--This associative array is used to capture failed invoice during loading Process
	gt_nt_failed_invoice1.DELETE;

	gv_shipment_no_val.DELETE;

	--No of Records ready to process invoices which are in invoice staging load completed
	SELECT	COUNT (*)
			INTO v_no_of_rec_proces
	FROM	t_inb_inv_stg
	WHERE	status = pkg_common_util.v_inb_inv_stg_load_comp;

	--When ever we are using Pipelined function better to keep this for better performance
	EXECUTE IMMEDIATE 'ALTER SESSION ENABLE PARALLEL DML';

	---Before preparing associative array, data should be available
	FOR loc IN cur_not_existing_loc
	LOOP
		lv_loc_exists:=NULL;
		BEGIN
			EXECUTE IMMEDIATE 'SELECT COUNT(1) FROM t_location_code WHERE location_code = :1' INTO lv_loc_exists USING loc.location_code;

			IF lv_loc_exists=0 THEN

				INSERT INTO t_location_code(location_id,location_code,location_name,country_id,active_status,is_invalid_code)
				VALUES
				((SELECT MAX(location_id) FROM t_location_code)+1,loc.location_code,'Invalid location -'||loc.location_code,
				(SELECT country_id FROM t_country cc WHERE cc.country_code=SUBSTR(loc.location_code,1,2)),'Y','Y');
				COMMIT;

			END IF;


		EXCEPTION
			WHEN OTHERS THEN
				NULL;
		END;
	END LOOP;

	--Currency Associate Array
	BEGIN
		gt_currency_id.DELETE;
		FOR i IN (SELECT currency_id, currency FROM T_CURRENCY  )
		LOOP
			gt_currency_id(i.currency):=i.currency_id;
		END LOOP;
	EXCEPTION
		WHEN OTHERS THEN
			NULL;
	END;

	--Carrier Associate Array
	BEGIN
		gt_carrier_id.DELETE;
		FOR i IN (SELECT CARRIER_ID, CARRIER_CODE,MOT_ID  FROM T_carrier WHERE  ACTIVE_STATUS=pkg_common_util.v_y_status )
		LOOP
			gt_carrier_id(i.carrier_code||'#'||i.mot_id):=i.CARRIER_ID;
		END LOOP;
	EXCEPTION
		WHEN OTHERS THEN
			NULL;
	END;

	--Container Type Associate Array
	BEGIN
		gt_container_types_det.DELETE;
		FOR i IN (SELECT CONTAINER_ID, CONTAINER_CODE  FROM T_container )
		LOOP
			gt_container_types_det(i.CONTAINER_CODE):=i.CONTAINER_ID;
		END LOOP;
	EXCEPTION
		WHEN OTHERS THEN
			NULL;
	END;

	--Cost Types Associate Array
	BEGIN
		gt_costtype_id.DELETE;
		FOR i IN (SELECT COST_TYPE_ID, COST_TYPE_CODE  FROM T_costtype )
		LOOP
			gt_costtype_id(i.COST_TYPE_CODE):=i.COST_TYPE_ID;
		END LOOP;
	EXCEPTION
		WHEN OTHERS THEN
			NULL;
	END;

	--Incoterm Associative Array
	BEGIN
		gt_incoterm_id.DELETE;
		FOR i IN (SELECT INCOTERM_ID, INCOTERM_CODE  FROM T_incoterm )
		LOOP
			gt_incoterm_id(i.INCOTERM_CODE):=i.INCOTERM_ID;
		END LOOP;
	EXCEPTION
		WHEN OTHERS THEN
			NULL;
	END;

	--Location ID Associative Array

	BEGIN
		gt_location_id.DELETE;
		FOR i IN (	SELECT LOCATION_ID, LOCATION_CODE FROM t_location_code )
		LOOP
			gt_location_id(i.LOCATION_CODE):=i.LOCATION_ID;
		END LOOP;
	EXCEPTION
		WHEN OTHERS THEN
			NULL;
	END;

	--Factory Id Associative Array
	BEGIN
		gt_factory_id.DELETE;
		FOR i IN (	SELECT FACTORY_ID, FACTORY_CODE FROM t_factory )
		LOOP
			gt_factory_id(i.FACTORY_CODE):=i.FACTORY_ID;
		END LOOP;
	EXCEPTION
		WHEN OTHERS THEN
			NULL;
	END;

	--Shiptype Id Associative Array
	BEGIN
		gt_shiptype_id.DELETE;
		FOR i IN (	SELECT SHIPTYPE_ID, SHIPTYPE_CODE FROM T_SHIPTYPE )
		LOOP
			gt_shiptype_id(i.SHIPTYPE_CODE):=i.SHIPTYPE_ID;
		END LOOP;
	EXCEPTION
		WHEN OTHERS THEN
			NULL;
	END;

	--ShipMode Id Associative Array
	BEGIN
		gt_shipmode_id.DELETE;
		FOR i IN (	SELECT SHIP_MODE_ID, SHIP_MODE FROM t_shipmode )
		LOOP
			gt_shipmode_id(i.SHIP_MODE):=i.SHIP_MODE_ID;
		END LOOP;
	EXCEPTION
		WHEN OTHERS THEN
			NULL;
	END;

	--Country Id Associative ARRAY
	--<<WAVE2 Requirement >>----
	BEGIN
		gt_country_id.DELETE;
		FOR i IN (	SELECT COUNTRY_ID, COUNTRY_CODE--,is_material_country
		            FROM t_country )
		LOOP
			gt_country_id(i.COUNTRY_CODE):=i.COUNTRY_ID;

			--<<WAVE2 Requirement >>-------- This logic is removed
			/*
			IF i.is_material_country = pkg_common_util.v_y_status THEN
				gt_material_country_id(i.COUNTRY_CODE):=i.COUNTRY_ID;
			END IF;
			*/
		END LOOP;
	EXCEPTION
		WHEN OTHERS THEN
			NULL;
	END;

	--Misc cost types adding
	BEGIN
		lt_new_misc_cost_type_id.DELETE;
		FOR i IN (SELECT edi_cost_code,rownum row_num
				  FROM
				 (
					SELECT *
					FROM  T_COSTCODE_MAPPING s WHERE TO_NUMBER(EDI_COST_CODE)>=1101 AND TO_NUMBER(EDI_COST_CODE)<=1110
					ORDER BY 1
				  )
				 )
		LOOP
			lt_new_misc_cost_type_id(i.row_num):=i.edi_cost_code;
		END LOOP;

	EXCEPTION
		WHEN OTHERS THEN
			NULL;
	END;

	--Phase II
	--Sail type loading
	FOR i IN (SELECT sail_type_id,sail_type_desc,invoice_reference_name FROM t_sailtype)
	LOOP
		BEGIN
			gt_sailtype_id(UPPER(TRIM(i.invoice_reference_name))):=i.sail_type_id;
		EXCEPTION
			WHEN OTHERS THEN
				NULL;
		END;

	END LOOP;

--Service Level
   BEGIN
		gt_srvc_level_id.DELETE;
		FOR i IN (	select service_level, service_level_id from T_INB_SERVICE_LEVEL )
		LOOP
			gt_srvc_level_id(i.service_level):=i.service_level_id;
		END LOOP;
	EXCEPTION
		WHEN OTHERS THEN
			NULL;
	END;

--Service Type
    BEGIN
		gt_srvc_type_id.DELETE;
		FOR i IN (	select service_type, service_type_id from T_INB_SERVICE_TYPE   )
		LOOP
			gt_srvc_type_id(i.service_type):=i.service_type_id;
		END LOOP;
	EXCEPTION
		WHEN OTHERS THEN
			NULL;
	END;

      /* ----------------------------------------- Updating Status to Preprocessing Start  ------------------------------- */
      /* Update status to Pre-process start???????????????????????????????????????????????????????????????????????????????????? (150) for invoices having status as Stg load completed (140).*/
	BEGIN
	---If Duplicate invoices are existing in same process. if exists Mark duplicate invoices
		BEGIN

			UPDATE t_inb_inv_stg s set status = pkg_common_util.v_inb_inv_stg_duplicate_load
			WHERE rowid IN
			(
				SELECT rowids
				FROM
				(
					SELECT rowid rowids,invoice_no, carrier_forwarder_code, inv_version,message_id,
						   row_number() over (partition by invoice_no, carrier_forwarder_code, inv_version,message_id order by rowid) rr
					FROM   t_inb_inv_stg s
					WHERE  s.status =pkg_common_util.v_inb_inv_stg_load_comp
				)
				 WHERE rr>1
			);

			UPDATE t_inb_inv_container_stg SET status = pkg_common_util.v_inb_inv_stg_duplicate_load
			WHERE rowid IN
			(
				SELECT rowids FROM
				(
					SELECT rowid rowids,invoice_no, carrier_forwarder_code, inv_version,
					container_no, container_type,message_id,
					row_number() over (partition by invoice_no, carrier_forwarder_code, inv_version,container_no, container_type,message_id
					order by rowid) rr
					FROM   t_inb_inv_container_stg s
					WHERE s.status =pkg_common_util.v_inb_inv_stg_load_comp
				)
			WHERE rr>1
			);


			UPDATE t_inb_inv_bl_stg SET status = pkg_common_util.v_inb_inv_stg_duplicate_load
			WHERE rowid IN
			(
				SELECT rowids
				FROM
				(
					SELECT rowid rowids,invoice_no, carrier_forwarder_code, inv_version,BL_NO,message_id,
					row_number() over (partition by invoice_no, carrier_forwarder_code, inv_version,BL_NO,message_id order by rowid) rr
					FROM   t_inb_inv_bl_stg s
					WHERE s.status=pkg_common_util.v_inb_inv_stg_load_comp
				) WHERE rr>1
			);

			--Phase II
			--So Duplicate Check
			UPDATE t_inb_inv_so_stg SET status = pkg_common_util.v_inb_inv_stg_duplicate_load
			WHERE rowid IN
			(
				SELECT rowids
				FROM
				(
					SELECT rowid rowids,invoice_no, carrier_forwarder_code, inv_version,so_NO,message_id,
					row_number() over (partition by invoice_no, carrier_forwarder_code, inv_version,so_NO,message_id order by rowid) rr
					FROM   t_inb_inv_so_stg s
					WHERE s.status=pkg_common_util.v_inb_inv_stg_load_comp
				) WHERE rr>1
			);


			UPDATE t_inb_inv_line_item_stg
			SET	status = pkg_common_util.v_inb_inv_stg_duplicate_load,
				active_status = 'P' --Problem records having duplicate cost types
			WHERE rowid IN
			(
				SELECT rowids
				FROM
				(
				SELECT rowid rowids,invoice_no, carrier_forwarder_code, inv_version,CONTAINER_BL_IDENTIFIER, CONTAINER_BL_NO, COST_TYPE_CODE,message_id,
					   row_number() over (partition by invoice_no, carrier_forwarder_code, inv_version,CONTAINER_BL_IDENTIFIER, CONTAINER_BL_NO, COST_TYPE_CODE,message_id order by rowid) rr
				FROM   t_inb_inv_line_item_stg s
				WHERE s.status=pkg_common_util.v_inb_inv_stg_load_comp
				) WHERE rr>1
			);

			COMMIT;
		EXCEPTION
			WHEN OTHERS THEN
				NULL;
		END;

		--Sending Notification in case of duplicate cost type exists
		--Need to check below logic again
		FOR i IN (SELECT DISTINCT invoice_no,carrier_forwarder_code,message_id,inv_version
		          FROM  t_inb_inv_line_item_stg
				  WHERE status = pkg_common_util.v_inb_inv_stg_duplicate_load
						AND active_status ='P')
		LOOP
			BEGIN
				lv_duplicate_edi_codes:=NULL;
				BEGIN

					SELECT TO_CHAR(SUBSTR(LISTAGG(cost_type_code,',') WITHIN GROUP(ORDER BY NULL),1,2000)) INTO lv_duplicate_edi_codes
					FROM
					(
					SELECT DISTINCT cost_type_code
					FROM t_inb_inv_line_item_stg
				    WHERE status = pkg_common_util.v_inb_inv_stg_duplicate_load
						AND active_status ='P'
						AND invoice_no = i.invoice_no
						AND carrier_forwarder_code=i.carrier_forwarder_code
						AND NVL(message_id,'-') = NVL(i.message_id,'-')
						AND inv_version = i.inv_version
					);

				EXCEPTION
					WHEN OTHERS THEN
						NULL;
				END;

				--Stop Partial cost types at staging itself.
			  UPDATE 	t_inb_inv_stg
				 SET 	status = pkg_common_util.v_inb_inv_stg_duplicate_load,
						modification_date = SYSDATE,
						last_modified_by 			= pkg_common_util.v_procedure_name,
						Error_message				= 'Invoice has been rejected as the cost type <'||lv_duplicate_edi_codes||'> is repeated at same container or BL i.e L1 segment cost type <'||lv_duplicate_edi_codes||'> is repeated either at container/Bl level'
			   WHERE    invoice_no 					= i.invoice_no
						AND carrier_forwarder_code  = i.carrier_forwarder_code
						AND inv_version 			= i.inv_version
						AND NVL(message_id,'-')		= NVL(i.message_id,'-')
						AND status 					= pkg_common_util.v_inb_inv_stg_load_comp;

			  UPDATE 	t_inb_inv_container_stg
				 SET 	status = pkg_common_util.v_inb_inv_stg_duplicate_load,
						modification_date = SYSDATE,
						last_modified_by = pkg_common_util.v_procedure_name
			   WHERE    invoice_no 					= i.invoice_no
						AND carrier_forwarder_code  = i.carrier_forwarder_code
						AND inv_version 			= i.inv_version
						AND NVL(message_id,'-')		= NVL(i.message_id,'-')
						AND status 					= pkg_common_util.v_inb_inv_stg_load_comp;

			  UPDATE 	t_inb_inv_bl_stg
				 SET 	status = pkg_common_util.v_inb_inv_stg_duplicate_load,
						modification_date = SYSDATE,
						last_modified_by = pkg_common_util.v_procedure_name
			   WHERE    invoice_no 					= i.invoice_no
						AND carrier_forwarder_code  = i.carrier_forwarder_code
						AND inv_version 			= i.inv_version
						AND NVL(message_id,'-')		= NVL(i.message_id,'-')
						AND status 					= pkg_common_util.v_inb_inv_stg_load_comp;
			  --Phase II
			  --SO updation
			  UPDATE 	t_inb_inv_so_stg
				 SET 	status = pkg_common_util.v_inb_inv_stg_duplicate_load,
						modification_date = SYSDATE,
						last_modified_by = pkg_common_util.v_procedure_name
			   WHERE    invoice_no 					= i.invoice_no
						AND carrier_forwarder_code  = i.carrier_forwarder_code
						AND inv_version 			= i.inv_version
						AND NVL(message_id,'-')		= NVL(i.message_id,'-')
						AND status 					= pkg_common_util.v_inb_inv_stg_load_comp;

			  UPDATE 	t_inb_inv_line_item_stg
				 SET 	status = pkg_common_util.v_inb_inv_stg_duplicate_load,
						modification_date = SYSDATE,
						last_modified_by = pkg_common_util.v_procedure_name
			   WHERE    invoice_no 					= i.invoice_no
						AND carrier_forwarder_code  = i.carrier_forwarder_code
						AND inv_version 			= i.inv_version
						AND NVL(message_id,'-')		= NVL(i.message_id,'-')
						AND status 					= pkg_common_util.v_inb_inv_stg_load_comp;
				COMMIT;

				---141 Duplicate Cost types exists
				--//6.10.1 Send notification to Carriers
				IF pkg_common_util.v_inb_inv_stg_duplicate_load MEMBER OF lt_error_code_val THEN
					sp_notification_rec_insertion
					(
						pi_invoice_no				=> i.invoice_no,
						pi_carrier_id				=> fn_get_carrier_id_by_code(i.carrier_forwarder_code),
						pi_notification_category	=> pkg_common_util.v_inb_inv_loading_error_cat,
						pi_notification_reason		=> pkg_common_util.v_inb_duplicate_cost_exist,
						pi_market_user_id			=> fn_get_carrier_assigned_roleid(fn_get_carrier_id_by_code(i.carrier_forwarder_code)),
						pi_final_dest_ctry			=> fn_get_country_name_code(i.message_id, 'M')
					);
				END IF;
			EXCEPTION
				WHEN OTHERS THEN
					NULL;
			END;
		END LOOP;

		UPDATE t_inb_inv_line_item_stg
		SET	   --status = pkg_common_util.v_inb_inv_stg_duplicate_load,
			   active_status = NULL
		WHERE  active_status = 'P'
			   AND status = pkg_common_util.v_inb_inv_stg_duplicate_load;
		COMMIT;

		/*  First update bl_no_check and container_no_check as N and if invoice credit note indicator is 'ZZ' then
			convert the invoiced cost as negative
			eg;invoiced cost 100 for ZZ invoice then we will make it as -100*/
		--CR98
		--Multiple -1 * with net amout including tax fields if you receive credit note of VAT applicables countries....
		update /*+parallel(3)*/t_inb_inv_stg
        set
         srv_prvdr_city                  = case when final_dest_ctry_code='PH' and srv_prvdr_city='Paranaque City' then 'Paranaque' else srv_prvdr_city end
            WHERE	status = pkg_common_util.v_inb_inv_stg_load_comp
				;
		COMMIT;							  
		UPDATE /*+parallel(3)*/t_inb_inv_stg
		SET
				status 				= pkg_common_util.v_inb_inv_preprocess_start,
				bl_no_check 		= pkg_common_util.v_n_status, -- setting default to N
				container_no_check 	= pkg_common_util.v_n_status, -- setting default to N
--				sail_type_check			= pkg_common_util.v_n_status, -- setting default to N --Phase II --RFC136
				modification_date   = SYSDATE,
				last_modified_by 	= pkg_common_util.v_procedure_name,
				invoiced_cost		= CASE WHEN invoiced_cost IS NOT NULL
									  AND inv_credit_note_indicator	 in (pkg_common_util.v_credit_note_indicator,'CT')--RFC 157
									  THEN -1*ABS(invoiced_cost)  ELSE invoiced_cost  END,
				notes				= CASE WHEN notes IS NULL THEN 'Old Inv Version:'||inv_version END,
				invoice_status		= NULL,
				error_message		= NULL,
				truck_invoice_identifier = CASE WHEN truck_invoice_identifier='PA' THEN pkg_common_util.v_truck_pickup_mode ELSE truck_invoice_identifier END, --PRB0046307 As per Problem ticket, Carriers are sending PA but in our logic we are checking PR
				service_provider_code  = fn_get_service_provider_code(service_provider,final_dest_ctry_code,srv_prvdr_ctry,srv_prvdr_city,currency),
				net_amount_include_tax = CASE WHEN net_amount_include_tax IS NOT NULL
									  AND inv_credit_note_indicator	in (pkg_common_util.v_credit_note_indicator,'CT') --RFC 157
									  THEN -1*ABS(net_amount_include_tax)  ELSE net_amount_include_tax  END
		WHERE	status = pkg_common_util.v_inb_inv_stg_load_comp
				RETURNING invoice_no,carrier_forwarder_code,inv_version,message_id BULK COLLECT INTO v_rec_fetchinvoices_tab ;
		COMMIT;

		--Container Stg status updation
		UPDATE t_inb_inv_container_stg cont
		SET		status 				= pkg_common_util.v_inb_inv_preprocess_start,
				modification_date 	= SYSDATE,
				last_modified_by 	= pkg_common_util.v_procedure_name
		WHERE 	status 				= pkg_common_util.v_inb_inv_stg_load_comp;
		COMMIT;

		--Bl Stg status updation
		UPDATE t_inb_inv_bl_stg bl
		SET 	status 				= pkg_common_util.v_inb_inv_preprocess_start,
				modification_date 	= SYSDATE,
				last_modified_by 	= pkg_common_util.v_procedure_name
		WHERE 	status 				= pkg_common_util.v_inb_inv_stg_load_comp;
		COMMIT;

		--PhaseII
		--So Status Updating
		UPDATE t_inb_inv_so_stg bl
		SET 	status 				= pkg_common_util.v_inb_inv_preprocess_start,
				modification_date 	= SYSDATE,
				last_modified_by 	= pkg_common_util.v_procedure_name
		WHERE 	status 				= pkg_common_util.v_inb_inv_stg_load_comp;
		COMMIT;

		SELECT COUNT(1) INTO lv_line_count FROM t_inb_inv_line_item_stg
		WHERE  status = pkg_common_util.v_inb_inv_stg_load_comp;

		UPDATE  t_inb_inv_line_item_stg lineitem
		SET 	status 						= pkg_common_util.v_inb_inv_preprocess_start,
				container_no_costtype_check = pkg_common_util.v_n_status, -- setting default to N
				bl_no_costtype_check 		= pkg_common_util.v_n_status, -- setting default to N
				--Phase II
				so_no_costtype_check		= pkg_common_util.v_n_status, -- setting default to N
				modification_date 			= SYSDATE,
				last_modified_by 			= pkg_common_util.v_procedure_name
		WHERE   status = pkg_common_util.v_inb_inv_stg_load_comp AND ROWNUM<lv_line_count+1;
		COMMIT;

		--If the invoice has credit note indicator as ZZ means reference invoice and make the invoice cost as negative cost.
		FOR i IN (SELECT	invoice_no,carrier_forwarder_code,inv_version,message_id
				  FROM		t_inb_inv_stg
				  WHERE 	inv_credit_note_indicator in ( pkg_common_util.v_credit_note_indicator, 'CT') --RFC 157
				  AND 		status 	= pkg_common_util.v_inb_inv_preprocess_start)
		LOOP
			--Line Items Updation
			UPDATE  /*+parallel(4)*/ t_inb_inv_line_item_stg lineitem
			SET 	invoiced_cost	= -1*ABS(invoiced_cost),
					net_amount_include_tax = -1*ABS(net_amount_include_tax)
			WHERE 	status 						= pkg_common_util.v_inb_inv_preprocess_start
					AND invoice_no 				= i.invoice_no
					AND inv_version         	= i.inv_version
					AND carrier_forwarder_code 	= i.carrier_forwarder_code
					AND invoiced_cost IS NOT NULL
					AND message_id 				= i.message_id;
			COMMIT;

		END LOOP;
	EXCEPTION
		WHEN OTHERS THEN
			NULL;
	END ;

	--Invoice Level Duplication Checking, if exists then incrementing the inv version
	--Fetching Duplicate Invoices
	SELECT 	/*+parallel(4)*/
		invoice_no	, carrier_forwarder_code		, inv_version		, carrier_id		,	 ship_mode	, shiptype_code, origin_ctry_code		,
		dest_ctry_code, final_dest_ctry_code	, srv_prvdr_ctry, receiver_ctry, notify_ctry	, vat_sentence_code		, factory_code,
		currency	,	 dest_port_code, final_dest_city_code	, origin_port_code		,	 ship_mode_id	,
		ship_type_id	, origin_city_id	, dest_city_id	, final_dest_city_id, srv_prvdr_ctry_id, receiver_ctry_id,
		notify_ctry_id	, vat_sentence_id	, factory_id		, currency_id		, trans_origin_port_code		, trans_dest_port_code		,
		trans_final_dest_city_code	, origin_port_id	, dest_port_id	,	 trans_origin_port_id		, trans_dest_port_id, trans_final_dest_city_id,incoterm_id,
		error_flag,is_duplicate,category,new_inv_version,container_type	,container_type_id,is_container_avail,is_bl_avail,
		container_no,bl_no,ship_date,cmp_bl_count,	cost_type_code,cost_type_id,fip_cost_type_cost,
		bl_container_cost_type_chk,final_dest_ctry_id,mcc_hub_code,mcc_hub_id,oncarriage_trans_mode,
		srv_prvdr_city,srv_prvdr_city_id,new_cost_type_code,est_pod_date,
		message_id, --<<WAVE2 Requirement >>----
		tax_level , tax_code_qualifier ,material_tax_code,material_tax_percentage,exchange_rate	,local_currency	,
		net_amount_include_tax,net_amount_in_local_currency	,is_material_country,
		--Phase II
		sail_type_desc,sail_type_id,is_sailtype_avail,truck_invoice_identifier,--RFC136
		error_message,
		service_provider_code, --CR98
        invoice_date,--RFC147
        inv_credit_note_indicator, --RFC 157
        service_level, service_level_id,service_type, service_type_id,
        dest_railramp_port_code, dest_railramp_port_id --GLC260
	BULK COLLECT INTO ltrec_invoice
	FROM
	TABLE(fn_invoice_pipe(CURSOR(
	SELECT invoice_no, carrier_forwarder_code, inv_version,null carrier_id,
		   ship_mode,shiptype_code,origin_ctry_code,dest_ctry_code,
		   final_dest_ctry_code,srv_prvdr_ctry,receiver_ctry,notify_ctry,
		   vat_sentence_code,factory_code,currency,dest_port_code,final_dest_city_code,
		   origin_port_code,null ship_mode_id,null ship_type_id,null origin_city_id,null  dest_city_id,
		   null final_dest_city_id,null srv_prvdr_ctry_id,null receiver_ctry_id,null notify_ctry_id,
		   null vat_sentence_id,null factory_id,null currency_id,trans_origin_port_code,trans_dest_port_code,
		   trans_final_dest_city_code,origin_port_id,dest_port_id,trans_origin_port_id,trans_dest_port_id,
		   trans_final_dest_city_id, incoterm_id,
		   null error_flag,null is_duplicate,'DUPLICATE',NULL,
		   null,null,null,null,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL oncarriage_trans_mode,
		   srv_prvdr_city,srv_prvdr_city_id,NULL new_cost_type_code,NULL est_pod_date,
		   message_id, --<<WAVE2 Requirement >>----
   		   tax_level , tax_code_qualifier ,material_tax_code,material_tax_percentage,exchange_rate	,local_currency	,
		   net_amount_include_tax,NULL net_amount_in_local_currency	,NULL is_material_country,
		   sail_type_desc,sail_type_id,sail_type_check is_sailtype_avail,truck_invoice_identifier,--RFC136
		   null error_message,
		   service_provider_code,
           invoice_date,--RFC147
           inv_credit_note_indicator, --RFC 157
           service_level, service_level_id,service_type, service_type_id,
           dest_railramp_port_code, dest_railramp_port_id --GLC260
	FROM t_inb_inv_stg
	WHERE status = pkg_common_util.v_inb_inv_preprocess_start
		  ORDER BY invoice_no,inv_version,carrier_forwarder_code,message_id desc)))
	WHERE is_duplicate =pkg_common_util.v_y_status;

	-----------------------------------------------------------------------------------
	--	Updating duplicate invoices start
	-----------------------------------------------------------------------------------
	BEGIN
		-- mark invoice as Duplicate invoice and increment the invoice version for duplicate invoices
		FORALL i IN 1..ltrec_invoice.COUNT SAVE EXCEPTIONS
		UPDATE 	t_inb_inv_stg
		SET 	invoice_status 		= CASE WHEN inv_version<>ltrec_invoice (i).new_inv_version THEN pkg_common_util.v_inv_duplicate_status END,
				modification_date 	= SYSDATE,
				last_modified_by 	= pkg_common_util.v_procedure_name,
				inv_version 		= ltrec_invoice (i).new_inv_version,
				error_message		= ltrec_invoice (i).error_message
		WHERE   invoice_no 				= ltrec_invoice (i).invoice_no
				AND carrier_forwarder_code 	= ltrec_invoice (i).carrier_forwarder_code
				AND inv_version = ltrec_invoice (i).inv_version
				AND status = pkg_common_util.v_inb_inv_preprocess_start
				AND message_id = ltrec_invoice(i).message_id;
		COMMIT;

		FORALL i IN 1..ltrec_invoice.COUNT SAVE EXCEPTIONS
		UPDATE 	t_inb_inv_container_stg
		SET 	inv_version 		= ltrec_invoice (i).new_inv_version,
				modification_date 	= SYSDATE,
				last_modified_by 	= pkg_common_util.v_procedure_name
		WHERE   invoice_no 	= ltrec_invoice(i).invoice_no
				AND carrier_forwarder_code = ltrec_invoice(i).carrier_forwarder_code
				AND inv_version 		   = ltrec_invoice(i).inv_version
				AND status 				   = pkg_common_util.v_inb_inv_preprocess_start
				AND message_id 				= ltrec_invoice(i).message_id;
		COMMIT;

		FORALL i IN 1..ltrec_invoice.COUNT SAVE EXCEPTIONS
		UPDATE 	t_inb_inv_bl_stg
		SET 	inv_version 			= ltrec_invoice (i).new_inv_version,
				modification_date 		= SYSDATE,
				last_modified_by 		= pkg_common_util.v_procedure_name
		WHERE   invoice_no 		= ltrec_invoice(i).invoice_no
				AND carrier_forwarder_code = ltrec_invoice(i).carrier_forwarder_code
				AND inv_version 		   = ltrec_invoice(i).inv_version
				AND status 				   = pkg_common_util.v_inb_inv_preprocess_start
				AND message_id 				= ltrec_invoice(i).message_id;
		COMMIT;

		--Phase II
		--New Version Updation
		FORALL i IN 1..ltrec_invoice.COUNT SAVE EXCEPTIONS
		UPDATE 	t_inb_inv_so_stg
		SET 	inv_version 			= ltrec_invoice (i).new_inv_version,
				modification_date 		= SYSDATE,
				last_modified_by 		= pkg_common_util.v_procedure_name
		WHERE   invoice_no 		= ltrec_invoice(i).invoice_no
				AND carrier_forwarder_code = ltrec_invoice(i).carrier_forwarder_code
				AND inv_version 		   = ltrec_invoice(i).inv_version
				AND status 				   = pkg_common_util.v_inb_inv_preprocess_start
				AND message_id 				= ltrec_invoice(i).message_id;
		COMMIT;

		FORALL i IN 1..ltrec_invoice.COUNT SAVE EXCEPTIONS
		UPDATE 	t_inb_inv_line_item_stg
		SET 	inv_version 			= ltrec_invoice (i).new_inv_version,
				modification_date 		= SYSDATE,
				last_modified_by 		= pkg_common_util.v_procedure_name
		WHERE   invoice_no 					= ltrec_invoice(i).invoice_no
				AND carrier_forwarder_code  = ltrec_invoice(i).carrier_forwarder_code
				AND inv_version 			= ltrec_invoice(i).inv_version
				AND status 					= pkg_common_util.v_inb_inv_preprocess_start
				AND ROWNUM<lv_line_count+1
				AND message_id = ltrec_invoice(i).message_id;
		COMMIT;
 dbms_output.Put_line('Before LOG 11ER:' || v_err_msg);
	EXCEPTION
		WHEN OTHERS THEN
			lv_error_count := SQL%BULK_EXCEPTIONS.count;
		 FOR i IN 1..lv_error_count
		 LOOP
				lv_error_idx:=SQL%BULK_EXCEPTIONS(i).error_index;
				v_err_msg := SQLERRM;
				v_err_msg := v_err_msg|| SUBSTR (DBMS_UTILITY.format_error_backtrace, 1, 300);
                dbms_output.Put_line('LOG 11ER:' || v_err_msg);
			  -- mark preprocessing error
			  UPDATE 	t_inb_inv_stg
				 SET 	status = pkg_common_util.v_inb_inv_processing_err,
						modification_date = SYSDATE,
						last_modified_by 			= pkg_common_util.v_procedure_name
			   WHERE    invoice_no 					= ltrec_invoice(lv_error_idx).invoice_no
						AND carrier_forwarder_code  = ltrec_invoice(lv_error_idx).carrier_forwarder_code
						AND inv_version 			= ltrec_invoice(lv_error_idx).inv_version
						AND status 					= pkg_common_util.v_inb_inv_preprocess_start
						AND message_id 				= ltrec_invoice(lv_error_idx).message_id;

			  UPDATE 	t_inb_inv_container_stg
				 SET 	status = pkg_common_util.v_inb_inv_processing_err,
						modification_date = SYSDATE,
						last_modified_by = pkg_common_util.v_procedure_name
			   WHERE    invoice_no 					= ltrec_invoice(lv_error_idx).invoice_no
						AND carrier_forwarder_code 	= ltrec_invoice(lv_error_idx).carrier_forwarder_code
						AND inv_version 			= ltrec_invoice(lv_error_idx).inv_version
						AND status 					= pkg_common_util.v_inb_inv_preprocess_start
						AND message_id 				= ltrec_invoice(lv_error_idx).message_id;

			  UPDATE 	t_inb_inv_bl_stg
				 SET 	status = pkg_common_util.v_inb_inv_processing_err,
						modification_date = SYSDATE,
						last_modified_by = pkg_common_util.v_procedure_name
			   WHERE    invoice_no 					= ltrec_invoice(lv_error_idx).invoice_no
						AND carrier_forwarder_code 	= ltrec_invoice(lv_error_idx).carrier_forwarder_code
						AND inv_version 			= ltrec_invoice(lv_error_idx).inv_version
						AND status 					= pkg_common_util.v_inb_inv_preprocess_start
						AND message_id 				= ltrec_invoice(lv_error_idx).message_id;
			  --Phase II
			  --Error Updation
			  UPDATE 	t_inb_inv_so_stg
				 SET 	status = pkg_common_util.v_inb_inv_processing_err,
						modification_date = SYSDATE,
						last_modified_by = pkg_common_util.v_procedure_name
			   WHERE    invoice_no 					= ltrec_invoice(lv_error_idx).invoice_no
						AND carrier_forwarder_code 	= ltrec_invoice(lv_error_idx).carrier_forwarder_code
						AND inv_version 			= ltrec_invoice(lv_error_idx).inv_version
						AND status 					= pkg_common_util.v_inb_inv_preprocess_start
						AND message_id 				= ltrec_invoice(lv_error_idx).message_id;

			  UPDATE 	t_inb_inv_line_item_stg
				 SET 	status = pkg_common_util.v_inb_inv_processing_err,
						modification_date = SYSDATE,
						last_modified_by = pkg_common_util.v_procedure_name
			   WHERE     invoice_no 				= ltrec_invoice(lv_error_idx).invoice_no
						AND carrier_forwarder_code 	= ltrec_invoice(lv_error_idx).carrier_forwarder_code
						AND inv_version 			= ltrec_invoice(lv_error_idx).inv_version
						AND status 					= pkg_common_util.v_inb_inv_preprocess_start
						AND message_id 				= ltrec_invoice(lv_error_idx).message_id;

			  COMMIT;
			  -- log record into t_fia_error_log table for the failure records
			  pkg_common_util.pr_error_log
			  (
				 p_event_id        => v_event_id,
				 p_error_type      => pkg_common_util.v_technical_error,
				 p_error_process   => pkg_common_util.v_inb_err_process_inld,
				 p_invoice_no      => ltrec_invoice(lv_error_idx).invoice_no,
				 p_misc1           => ltrec_invoice(lv_error_idx).carrier_forwarder_code,
				 p_log_level       => pkg_common_util.v_error_5,
				 p_log_message     => 'Problem During Duplicate Records version Updation Process: Invoice No:'||ltrec_invoice(lv_error_idx).invoice_no
									  ||'Inv Version:'||ltrec_invoice(lv_error_idx).inv_version||' Message id:'||ltrec_invoice(lv_error_idx).message_id||' Error Message:'||v_err_msg,
				 p_created_by      => pkg_common_util.v_procedure_name
			  );
		END LOOP;
	END;
	-----------------------------------------------------------------------------------
	--	Updating duplicate invoices end
	-----------------------------------------------------------------------------------

	-----------------------------------------------------------------------------------
	--Missing Mapping Records start
	-----------------------------------------------------------------------------------
	EXECUTE IMMEDIATE 'TRUNCATE TABLE gt_temp_invoice_loading';

	INSERT INTO gt_temp_invoice_loading
	(
		invoice_no	, carrier_forwarder_code		, inv_version		, carrier_id		,	 ship_mode	, shiptype_code, origin_ctry_code		,
		dest_ctry_code, final_dest_ctry_code	, srv_prvdr_ctry, receiver_ctry, notify_ctry	, vat_sentence_code		, factory_code,
		currency	,	 dest_port_code, final_dest_city_code	, origin_port_code		,	 ship_mode_id	,
		ship_type_id	, origin_city_id	, dest_city_id	, final_dest_city_id, srv_prvdr_ctry_id, receiver_ctry_id,
		notify_ctry_id	, vat_sentence_id	, factory_id		, currency_id		, trans_origin_port_code		, trans_dest_port_code		,
		trans_final_dest_city_code	, origin_port_id	, dest_port_id	,	 trans_origin_port_id		, trans_dest_port_id, trans_final_dest_city_id,incoterm_id,
		error_flag,is_duplicate,category,new_inv_version,container_type	,container_type_id,is_container_avail,is_bl_avail,
		container_no,bl_no,ship_date,cmp_bl_count,	cost_type_code,cost_type_id,fip_cost_type_cost,
		bl_container_cost_type_chk,final_dest_ctry_id,mcc_hub_code,mcc_hub_id,oncarriage_trans_mode,
		srv_prvdr_city,srv_prvdr_city_id,new_cost_type_code,est_pod_date,message_id, --<<WAVE2 Requirement >>----
		tax_level , tax_code_qualifier ,material_tax_code,material_tax_percentage,exchange_rate	,local_currency	,
		net_amount_include_tax,net_amount_in_local_currency	,is_material_country,
		--Phase II
		sail_type_desc,sail_type_id,is_sailtype_avail	,truck_invoice_identifier,--RFC136
		error_message,service_provider_code,--CR98
        invoice_date, --RFC147
        inv_credit_note_indicator, --RFC 157
        service_level, service_level_id,service_type, service_type_id,
        dest_railramp_port_code, dest_railramp_port_id --GLC260
	)
	SELECT
		invoice_no	, carrier_forwarder_code		, inv_version		, carrier_id		,	 ship_mode	, shiptype_code, origin_ctry_code		,
		dest_ctry_code, final_dest_ctry_code	, srv_prvdr_ctry, receiver_ctry, notify_ctry	, vat_sentence_code		, factory_code,
		currency	,	 dest_port_code, final_dest_city_code	, origin_port_code		,	 ship_mode_id	,
		ship_type_id	, origin_city_id	, dest_city_id	, final_dest_city_id, srv_prvdr_ctry_id, receiver_ctry_id,
		notify_ctry_id	, vat_sentence_id	, factory_id		, currency_id		, trans_origin_port_code		, trans_dest_port_code		,
		trans_final_dest_city_code	, origin_port_id	, dest_port_id	,	 trans_origin_port_id		, trans_dest_port_id, trans_final_dest_city_id,incoterm_id,
		error_flag,is_duplicate,category,new_inv_version,container_type	,container_type_id,is_container_avail,is_bl_avail,
		container_no,bl_no,ship_date,cmp_bl_count,	cost_type_code,cost_type_id,fip_cost_type_cost,
		bl_container_cost_type_chk,final_dest_ctry_id,mcc_hub_code,mcc_hub_id,oncarriage_trans_mode,
		srv_prvdr_city,srv_prvdr_city_id,new_cost_type_code,est_pod_date,message_id, --<<WAVE2 Requirement >>----
		tax_level , tax_code_qualifier ,material_tax_code,material_tax_percentage,exchange_rate	,local_currency	,
		net_amount_include_tax,net_amount_in_local_currency	,is_material_country,
		--Phase II
		sail_type_desc,sail_type_id,is_sailtype_avail,truck_invoice_identifier,--RFC136
		--BULK COLLECT INTO ltrec_invoice
		error_message,
		service_provider_code, --CR98
        invoice_date, --RFC147
        inv_credit_note_indicator, --RFC 157
        service_level, service_level_id,service_type, service_type_id,
        dest_railramp_port_code, dest_railramp_port_id --GLC260
	FROM
	TABLE(fn_invoice_pipe(CURSOR(
	SELECT /*+parallel(4)*/ invoice_no, carrier_forwarder_code, inv_version,null carrier_id,
		   ship_mode,shiptype_code,origin_ctry_code,dest_ctry_code,
		   final_dest_ctry_code,srv_prvdr_ctry,receiver_ctry,notify_ctry,
		   vat_sentence_code,factory_code,currency,dest_port_code,final_dest_city_code,
		   origin_port_code,null ship_mode_id,null ship_type_id,null origin_city_id,null  dest_city_id,
		   null final_dest_city_id,null srv_prvdr_ctry_id,null receiver_ctry_id,null notify_ctry_id,
		   null vat_sentence_id,null factory_id,null currency_id,trans_origin_port_code,trans_dest_port_code,
		   trans_final_dest_city_code,origin_port_id,dest_port_id,trans_origin_port_id,trans_dest_port_id,
		   trans_final_dest_city_id, incoterm_id,
		   null error_flag,null is_duplicate,'MISSING_MAPPING',NULL,
		   NULL,NULL,NULL,NULL,NULL,NULL,shipment_date,NULL,NULL,NULL,NULL,
		   NULL,NULL,mcc_hub_code,mcc_hub_id,NULL oncarriage_trans_mode,
		   srv_prvdr_city,srv_prvdr_city_id,NULL new_cost_type_code,NULL est_pod_date,
		   message_id, --<<WAVE2 Requirement >>----
		   tax_level , tax_code_qualifier ,material_tax_code,material_tax_percentage,exchange_rate	,local_currency	,
		   net_amount_include_tax,NULL net_amount_in_local_currency	,NULL is_material_country,
		   --Phase II
		   sail_type_desc,sail_type_id,sail_type_check is_sailtype_avail,--RFC136
		   truck_invoice_identifier,
		   null error_message,
		   service_provider_code, --CR98
           invoice_date, --RFC147
           inv_credit_note_indicator, --RFC 157
		   service_level, service_level_id,service_type, service_type_id,
           dest_railramp_port_code, dest_railramp_port_id --GLC260
	FROM t_inb_inv_stg
	WHERE status = pkg_common_util.v_inb_inv_preprocess_start AND ROWNUM<v_no_of_rec_proces+1)));
	COMMIT; --WHERE error_flag ='Y';

	SELECT 	invoice_no	, carrier_forwarder_code		, inv_version		, carrier_id		,	 ship_mode	, shiptype_code, origin_ctry_code		,
			dest_ctry_code, final_dest_ctry_code	, srv_prvdr_ctry, receiver_ctry, notify_ctry	, vat_sentence_code		, factory_code,
			currency	,	 dest_port_code, final_dest_city_code	, origin_port_code		,	 ship_mode_id	,
			ship_type_id	, origin_city_id	, dest_city_id	, final_dest_city_id, srv_prvdr_ctry_id, receiver_ctry_id,
			notify_ctry_id	, vat_sentence_id	, factory_id		, currency_id		, trans_origin_port_code		, trans_dest_port_code		,
			trans_final_dest_city_code	, origin_port_id	, dest_port_id	,	 trans_origin_port_id		, trans_dest_port_id, trans_final_dest_city_id,incoterm_id,
			error_flag,is_duplicate,category,new_inv_version,container_type	,container_type_id,is_container_avail,is_bl_avail,
			container_no,bl_no,ship_date,cmp_bl_count,	cost_type_code,cost_type_id,fip_cost_type_cost,
			bl_container_cost_type_chk,final_dest_ctry_id,mcc_hub_code,mcc_hub_id,oncarriage_trans_mode,
			srv_prvdr_city,srv_prvdr_city_id,new_cost_type_code,est_pod_date,message_id, --<<WAVE2 Requirement >>----
			tax_level , tax_code_qualifier ,material_tax_code,material_tax_percentage,exchange_rate	,local_currency	,
			net_amount_include_tax,net_amount_in_local_currency	,is_material_country,
			--Phase II
			sail_type_desc,sail_type_id,is_sailtype_avail,truck_invoice_identifier,--RFC136
			error_message,service_provider_code, --CR98
            invoice_date, --RFC147
            inv_credit_note_indicator, --RFC 157
			service_level, service_level_id,service_type, service_type_id,
            dest_railramp_port_code, dest_railramp_port_id --GLC260
			BULK COLLECT INTO ltrec_invoice
	FROM 	gt_temp_invoice_loading
	WHERE 	error_flag=pkg_common_util.v_y_status;

	BEGIN
		FORALL i IN 1..ltrec_invoice.COUNT SAVE EXCEPTIONS

		UPDATE 	t_inb_inv_stg


			SET status = pkg_common_util.v_inb_inv_processing_err,
				modification_date = SYSDATE,
				last_modified_by = pkg_common_util.v_procedure_name,
				carrier_id 						= ltrec_invoice(i).carrier_id,
				ship_mode_id 					= ltrec_invoice(i).ship_mode_id,
				shiptype_id 					= ltrec_invoice(i).ship_type_id,
				origin_ctry_id 					= ltrec_invoice(i).origin_city_id,
				dest_ctry_id 	    			= ltrec_invoice(i).dest_city_id,
				final_dest_ctry_id  			= ltrec_invoice(i).final_dest_ctry_id,
				srv_prvdr_ctry_id   			= ltrec_invoice(i).srv_prvdr_ctry_id,
				receiver_ctry_id    			= ltrec_invoice(i).receiver_ctry_id,
				notify_ctry_id 	    			= ltrec_invoice(i).notify_ctry_id,
				vat_sentence_id     			= ltrec_invoice(i).vat_sentence_id,
				factory_id 		    			= ltrec_invoice(i).factory_id,
				currency_id 	    			= ltrec_invoice(i).currency_id,
				trans_origin_port_code  		= ltrec_invoice(i).trans_origin_port_code,
				trans_dest_port_code 			= ltrec_invoice(i).trans_dest_port_code,
				trans_final_dest_city_code 		= ltrec_invoice(i).trans_final_dest_city_code,
				origin_port_id 					= ltrec_invoice(i).origin_port_id,
				dest_port_id 					= ltrec_invoice(i).dest_port_id,
				final_dest_city_id 				= ltrec_invoice(i).final_dest_city_id,
				trans_origin_port_id			= ltrec_invoice(i).trans_origin_port_id,
				trans_dest_port_id				= ltrec_invoice(i).trans_dest_port_id,
				trans_final_dest_city_id		= ltrec_invoice(i).trans_final_dest_city_id,
				bl_no_check						= ltrec_invoice(i).is_bl_avail,
				container_no_check				= ltrec_invoice(i).is_container_avail,
				cmp_bl_count					= ltrec_invoice(i).cmp_bl_count,
				incoterm_id 					= ltrec_invoice(i).incoterm_id,
				mcc_hub_code					= ltrec_invoice(i).mcc_hub_code,
				mcc_hub_id						= ltrec_invoice(i).mcc_hub_id,
				srv_prvdr_city_id				= ltrec_invoice(i).srv_prvdr_city_id,
				est_pod_date					= ltrec_invoice(i).est_pod_date,--<<WAVE2 Requirement >>----
				is_material_country				= ltrec_invoice(i).is_material_country,
				--Phase II
				sail_type_id					= ltrec_invoice(i).sail_type_id,
				sail_type_check					= ltrec_invoice(i).is_sailtype_avail,--RFC136
				error_message					= SUBSTR(pkg_common_util.v_inb_missed_mandatory_fields||'<As per UI>-<As per EDI File>'||ltrec_invoice(i).error_message,1,4000),
                invoice_date                    = ltrec_invoice(i).invoice_date, --RFC147
                inv_credit_note_indicator       = ltrec_invoice(i).inv_credit_note_indicator, --RFC 157
                service_level                   = ltrec_invoice(i).service_level,
                service_level_id                = ltrec_invoice(i).service_level_id,
                service_type                    = ltrec_invoice(i).service_type,
                service_type_id                 = ltrec_invoice(i).service_type_id,
                dest_railramp_port_code         = ltrec_invoice(i).dest_railramp_port_code,
                dest_railramp_port_id           = ltrec_invoice(i).dest_railramp_port_id
		WHERE   invoice_no 					= ltrec_invoice(i).invoice_no
				AND carrier_forwarder_code	= ltrec_invoice(i).carrier_forwarder_code
				AND inv_version 			= ltrec_invoice(i).inv_version
				AND status 					= pkg_common_util.v_inb_inv_preprocess_start
				AND message_id 				= ltrec_invoice(i).message_id;
  dbms_output.Put_line('Before LOG 8899ER:');
		FORALL i IN 1..ltrec_invoice.COUNT SAVE EXCEPTIONS
		UPDATE 	t_inb_inv_container_stg
		SET 		status 			= pkg_common_util.v_inb_inv_processing_err,
				modification_date 	= SYSDATE,
				last_modified_by 	= pkg_common_util.v_procedure_name
		WHERE     invoice_no 				= ltrec_invoice(i).invoice_no
				AND carrier_forwarder_code 	= ltrec_invoice(i).carrier_forwarder_code
				AND inv_version 			= ltrec_invoice(i).inv_version
				AND status 					= pkg_common_util.v_inb_inv_preprocess_start
				AND message_id 				= ltrec_invoice(i).message_id;
		COMMIT;

		FORALL i IN 1..ltrec_invoice.COUNT SAVE EXCEPTIONS
		UPDATE 	t_inb_inv_bl_stg
		SET 	status 				= pkg_common_util.v_inb_inv_processing_err,
				modification_date 	= SYSDATE,
				last_modified_by 	= pkg_common_util.v_procedure_name
		WHERE   invoice_no 					= ltrec_invoice(i).invoice_no
				AND carrier_forwarder_code 	= ltrec_invoice(i).carrier_forwarder_code
				AND inv_version 			= ltrec_invoice(i).inv_version
				AND status 					= pkg_common_util.v_inb_inv_preprocess_start
				AND message_id 				= ltrec_invoice(i).message_id;
		COMMIT;

		--Phase II
		--Error Updation
		FORALL i IN 1..ltrec_invoice.COUNT SAVE EXCEPTIONS
		UPDATE 	t_inb_inv_so_stg
		SET 	status 				= pkg_common_util.v_inb_inv_processing_err,
				modification_date 	= SYSDATE,
				last_modified_by 	= pkg_common_util.v_procedure_name
		WHERE   invoice_no 					= ltrec_invoice(i).invoice_no
				AND carrier_forwarder_code 	= ltrec_invoice(i).carrier_forwarder_code
				AND inv_version 			= ltrec_invoice(i).inv_version
				AND status 					= pkg_common_util.v_inb_inv_preprocess_start
				AND message_id 				= ltrec_invoice(i).message_id;
		COMMIT;

		FORALL i IN 1..ltrec_invoice.COUNT SAVE EXCEPTIONS
		UPDATE 	t_inb_inv_line_item_stg
		SET 	status 				= pkg_common_util.v_inb_inv_processing_err,
				modification_date 	= SYSDATE,
				last_modified_by 	= pkg_common_util.v_procedure_name
		WHERE   invoice_no 					= ltrec_invoice(i).invoice_no
				AND carrier_forwarder_code 	= ltrec_invoice(i).carrier_forwarder_code
				AND inv_version 			= ltrec_invoice(i).inv_version
				AND status 					= pkg_common_util.v_inb_inv_preprocess_start
				AND message_id 				= ltrec_invoice(i).message_id;
		 COMMIT;

		--Logging No Mapping Records
		FORALL i IN 1..ltrec_invoice.COUNT SAVE EXCEPTIONS
		--INSERT /*+APPEND_VALUES*/ INTO t_fia_error_log
		INSERT  INTO t_fia_error_log
		(
			error_id, event_id,  invoice_no, misc1, active_status, ERROR_TYPE, error_process,
			log_level, log_message, creation_date, created_by
		)
		VALUES (
			sq_error_id.NEXTVAL, v_event_id,
			ltrec_invoice(i).invoice_no, ltrec_invoice(i).carrier_forwarder_code,
			pkg_common_util.v_y_status, pkg_common_util.v_technical_error, pkg_common_util.v_inb_err_process_inld,
			pkg_common_util.v_error_5, 'No Mapping information is found '||
			' carrier_id (M)	  ='|| ltrec_invoice(i).carrier_id||' ship_mode_id (M) ='|| ltrec_invoice(i).ship_mode_id||
			' shiptype_id (M)   ='|| ltrec_invoice(i).ship_type_id||' origin_ctry_id (M) ='|| ltrec_invoice(i).origin_city_id||
			' dest_ctry_id (M) 	='|| ltrec_invoice(i).dest_city_id||' final_dest_ctry_id (M) ='|| ltrec_invoice(i).final_dest_ctry_id||
			' srv_prvdr_ctry_id (M)  ='|| ltrec_invoice(i).srv_prvdr_ctry_id||' receiver_ctry_id (M)  ='|| ltrec_invoice(i).receiver_ctry_id||
			' notify_ctry_id (O)	   ='|| ltrec_invoice(i).notify_ctry_id||' vat_sentence_id (O)   ='|| ltrec_invoice(i).vat_sentence_id||
			' factory_id (O)		   ='|| ltrec_invoice(i).factory_id||' currency_id (M)	   ='|| ltrec_invoice(i).currency_id||
			' trans_origin_port_code (O) ='|| ltrec_invoice(i).trans_origin_port_code||' trans_dest_port_code (O) ='|| ltrec_invoice(i).trans_dest_port_code||
			' trans_final_dest_city_code (0) ='|| ltrec_invoice(i).trans_final_dest_city_code||' origin_port_id (M) ='|| ltrec_invoice(i).origin_port_id||
			' dest_port_id (M) ='|| ltrec_invoice(i).dest_port_id||' final_dest_city_id (M) ='|| ltrec_invoice(i).final_dest_city_id||
			' trans_origin_port_id (NA) ='|| ltrec_invoice(i).trans_origin_port_id||' trans_dest_port_id (NA) ='|| ltrec_invoice(i).trans_dest_port_id||
			' trans_final_dest_city_id (NA) ='|| ltrec_invoice(i).trans_final_dest_city_id||' incoterm_id (O) ='|| ltrec_invoice(i).incoterm_id||
			' mcc_hub_code (O) ='|| ltrec_invoice(i).mcc_hub_code||' mcc_hub_id (O) ='|| ltrec_invoice(i).mcc_hub_id||' Service Provider City id(O):'||ltrec_invoice(i).srv_prvdr_city_id||
			--<<WAVE2 Requirement >>----
			CASE WHEN NVL(ltrec_invoice(i).tax_level,'-') NOT IN ('I','H','N') THEN ' Invalid Tax level' END||
			CASE WHEN ltrec_invoice(i).is_duplicate IN ('H','I') THEN ' Tax code,VAT Percentage and Net amount should not empty' END||
			CASE WHEN ltrec_invoice(i).ship_mode_id IN (pkg_common_util.v_truck_shipmode_2,pkg_common_util.v_air_shipmode_3) AND ltrec_invoice(i).sail_type_id IS NULL THEN 'Sailtype is Mandatory for AIR/Truck' END||
			CASE WHEN ltrec_invoice(i).ship_mode_id IN (pkg_common_util.v_truck_shipmode_2) AND NVL(ltrec_invoice(i).truck_invoice_identifier,'-') NOT IN (pkg_common_util.v_truck_pickup_mode,pkg_common_util.v_truck_mainhaulage_mode) THEN 'Truck Mode should have Truck invoice identifier value' END,
			SYSDATE, pkg_common_util.v_procedure_name
		);
		COMMIT;

		--151 Notifications to Mandatory Columns missing Cases at invoice header
		--//6.10.1 Send notification to Carriers
		IF pkg_common_util.v_inb_inv_processing_err  MEMBER OF lt_error_code_val THEN

			FORALL i IN 1..ltrec_invoice.COUNT SAVE EXCEPTIONS
			INSERT INTO t_inb_notifications
			(
				msg_id,notification_category,invoice_no,carrier,
				notification_reason,created_date,email_flag,market_user_grp_id, final_dest_ctry
			)
			VALUES
			(
				SEQ_INB_NOTIFICATIONS.NEXTVAL,pkg_common_util.v_inb_inv_loading_error_cat,ltrec_invoice(i).invoice_no,fn_get_common_description(ltrec_invoice(i).carrier_id,'CARRIER'),
				SUBSTR(pkg_common_util.v_inb_missed_mandatory_fields||'<As per UI>-<As per EDI File>'||ltrec_invoice(i).error_message,1,240)
				,sysdate,'N',fn_get_carrier_assigned_roleid(ltrec_invoice(i).carrier_id),
                fn_get_country_name_code(ltrec_invoice(i).final_dest_ctry_id)
			);
		END IF;
		COMMIT;

	EXCEPTION
		WHEN OTHERS THEN
			NULL;
	END;
	-----------------------------------------------------------------------------------
	--Missing Mapping Records End
	-----------------------------------------------------------------------------------

	-----------------------------------------------------------------------------------
	--Updating Mapping records start and BL and Container Checking and BL Comp checking
	-----------------------------------------------------------------------------------
	--//6.7.1 Changes to the Shipment Feed from GTNexus
	SELECT 	invoice_no	, carrier_forwarder_code		, inv_version		, carrier_id		,	 ship_mode	, shiptype_code, origin_ctry_code		,
			dest_ctry_code, final_dest_ctry_code	, srv_prvdr_ctry, receiver_ctry, notify_ctry	, vat_sentence_code		, factory_code,
			currency	,	 dest_port_code, final_dest_city_code	, origin_port_code		,	 ship_mode_id	,
			ship_type_id	, origin_city_id	, dest_city_id	, final_dest_city_id, srv_prvdr_ctry_id, receiver_ctry_id,
			notify_ctry_id	, vat_sentence_id	, factory_id		, currency_id		, trans_origin_port_code		, trans_dest_port_code		,
			trans_final_dest_city_code	, origin_port_id	, dest_port_id	,	 trans_origin_port_id		, trans_dest_port_id, trans_final_dest_city_id,incoterm_id,
			error_flag,is_duplicate,category,new_inv_version,container_type	,container_type_id,is_container_avail,is_bl_avail,
			container_no,bl_no,ship_date,cmp_bl_count,	cost_type_code,cost_type_id,fip_cost_type_cost,
			bl_container_cost_type_chk,final_dest_ctry_id,mcc_hub_code,mcc_hub_id,oncarriage_trans_mode,
			srv_prvdr_city,srv_prvdr_city_id,new_cost_type_code,est_pod_date,message_id, --<<WAVE2 Requirement >>----
			tax_level , tax_code_qualifier ,material_tax_code,material_tax_percentage,exchange_rate	,local_currency	,
			net_amount_include_tax,net_amount_in_local_currency	,is_material_country,
			--Phase II
			sail_type_desc,sail_type_id,is_sailtype_avail,truck_invoice_identifier,--RFC136
			error_message,service_provider_code, --CR98
            invoice_date, --RFC147
            inv_credit_note_indicator, --RFC 157
			service_level, service_level_id,service_type, service_type_id,
            dest_railramp_port_code, dest_railramp_port_id --GLC260
			BULK COLLECT INTO ltrec_invoice
	FROM 	gt_temp_invoice_loading
	WHERE 	error_flag=pkg_common_util.v_n_status;

	BEGIN
		FORALL i IN 1..ltrec_invoice.COUNT SAVE EXCEPTIONS
		UPDATE 	t_inb_inv_stg invoice
		SET		carrier_id 						= ltrec_invoice(i).carrier_id,
				ship_mode_id 					= ltrec_invoice(i).ship_mode_id,
				shiptype_id 					= ltrec_invoice(i).ship_type_id,
				origin_ctry_id 					= ltrec_invoice(i).origin_city_id,
				dest_ctry_id 	    			= ltrec_invoice(i).dest_city_id,
				final_dest_ctry_id  			= ltrec_invoice(i).final_dest_ctry_id,
				srv_prvdr_ctry_id   			= ltrec_invoice(i).srv_prvdr_ctry_id,
				receiver_ctry_id    			= ltrec_invoice(i).receiver_ctry_id,
				notify_ctry_id 	    			= ltrec_invoice(i).notify_ctry_id,
				vat_sentence_id     			= ltrec_invoice(i).vat_sentence_id,
				factory_id 		    			= ltrec_invoice(i).factory_id,
				currency_id 	    			= ltrec_invoice(i).currency_id,
				trans_origin_port_code  		= ltrec_invoice(i).trans_origin_port_code,
				trans_dest_port_code 			= ltrec_invoice(i).trans_dest_port_code,
				trans_final_dest_city_code 		= ltrec_invoice(i).trans_final_dest_city_code,
				origin_port_id 					= ltrec_invoice(i).origin_port_id,
				dest_port_id 					= ltrec_invoice(i).dest_port_id,
				final_dest_city_id 				= ltrec_invoice(i).final_dest_city_id,
				modification_date 				= SYSDATE,
				trans_origin_port_id			= ltrec_invoice(i).trans_origin_port_id,
				trans_dest_port_id				= ltrec_invoice(i).trans_dest_port_id,
				trans_final_dest_city_id		= ltrec_invoice(i).trans_final_dest_city_id,
				bl_no_check						= ltrec_invoice(i).is_bl_avail, --If BL exists then mark it as Y
				container_no_check				= ltrec_invoice(i).is_container_avail,--If Container Exists then mark it as Y
				cmp_bl_count					= ltrec_invoice(i).cmp_bl_count,
				incoterm_id 					= ltrec_invoice(i).incoterm_id,
				last_modified_by 				= pkg_common_util.v_procedure_name,
				mcc_hub_code					= ltrec_invoice(i).mcc_hub_code,
				mcc_hub_id						= ltrec_invoice(i).mcc_hub_id,
				srv_prvdr_city_id				= ltrec_invoice(i).srv_prvdr_city_id,
				est_pod_date					= ltrec_invoice(i).est_pod_date,--<<WAVE2 Requirement >>----
				is_material_country				= ltrec_invoice(i).is_material_country,
				--Phase II
				sail_type_id					= ltrec_invoice(i).sail_type_id,
				sail_type_check					= ltrec_invoice(i).is_sailtype_avail,--RFC136
				error_message					= ltrec_invoice(i).error_message,
                invoice_date                    = ltrec_invoice(i).invoice_date, --RFC147
                inv_credit_note_indicator       = ltrec_invoice(i).inv_credit_note_indicator, --RFC 157
                service_level                   = ltrec_invoice(i).service_level,
                service_level_id                = ltrec_invoice(i).service_level_id,
                service_type                    = ltrec_invoice(i).service_type,
                service_type_id                 = ltrec_invoice(i).service_type_id,
                dest_railramp_port_code         = ltrec_invoice(i).dest_railramp_port_code,
                dest_railramp_port_id           = ltrec_invoice(i).dest_railramp_port_id
		WHERE   invoice_no 					= ltrec_invoice (i).invoice_no
				AND carrier_forwarder_code 	= ltrec_invoice (i).carrier_forwarder_code
				AND inv_version 			= ltrec_invoice (i).inv_version
				AND message_id 				= ltrec_invoice (i).message_id;
		COMMIT;

		--Bl Carrier Mapping
		FORALL i IN 1..ltrec_invoice.COUNT SAVE EXCEPTIONS
		UPDATE t_inb_inv_bl_stg
		SET    carrier_id 			= ltrec_invoice(i).carrier_id,
			   last_modified_by 	= pkg_common_util.v_procedure_name
		WHERE  invoice_no 			= ltrec_invoice (i).invoice_no
				AND carrier_forwarder_code  = ltrec_invoice (i).carrier_forwarder_code
				AND inv_version 			= ltrec_invoice (i).inv_version
				AND message_id 				= ltrec_invoice (i).message_id;
		COMMIT;

		--Phase II
		--Updating Carrier id
		FORALL i IN 1..ltrec_invoice.COUNT SAVE EXCEPTIONS
		UPDATE t_inb_inv_so_stg
		SET    carrier_id 			= ltrec_invoice(i).carrier_id,
			   last_modified_by 	= pkg_common_util.v_procedure_name
		WHERE  invoice_no 			= ltrec_invoice (i).invoice_no
				AND carrier_forwarder_code  = ltrec_invoice (i).carrier_forwarder_code
				AND inv_version 			= ltrec_invoice (i).inv_version
				AND message_id 				= ltrec_invoice (i).message_id;
		COMMIT;

		--Line Items Carrier and Currency id Mapping
		FORALL i IN 1..ltrec_invoice.COUNT SAVE EXCEPTIONS
		UPDATE t_inb_inv_line_item_stg
		SET    carrier_id  = ltrec_invoice(i).carrier_id,
			   currency_id = ltrec_invoice(i).currency_id,
			   last_modified_by 	= pkg_common_util.v_procedure_name
		WHERE invoice_no 			= ltrec_invoice (i).invoice_no
				AND carrier_forwarder_code  = ltrec_invoice (i).carrier_forwarder_code
				AND inv_version 			= ltrec_invoice (i).inv_version
				AND message_id 				= ltrec_invoice (i).message_id;
		COMMIT;

		--Container Level Carrier id Mapping
		FORALL i IN 1..ltrec_invoice.COUNT SAVE EXCEPTIONS
		UPDATE t_inb_inv_container_stg
		SET    carrier_id = ltrec_invoice(i).carrier_id,
			   last_modified_by 	= pkg_common_util.v_procedure_name
		WHERE invoice_no 			= ltrec_invoice (i).invoice_no
				AND carrier_forwarder_code  = ltrec_invoice (i).carrier_forwarder_code
				AND inv_version 			= ltrec_invoice (i).inv_version
				AND message_id 				= ltrec_invoice (i).message_id;
		COMMIT;
 dbms_output.Put_line('Before LOG 22ER:' || v_err_msg);
	EXCEPTION
		WHEN OTHERS THEN
			lv_error_count := SQL%BULK_EXCEPTIONS.count;
			FOR i IN 1..lv_error_count
			LOOP
				lv_error_idx:=SQL%BULK_EXCEPTIONS(i).error_index;
				v_err_msg := SQLERRM;
				v_err_msg := v_err_msg|| SUBSTR (DBMS_UTILITY.format_error_backtrace, 1, 300);
 dbms_output.Put_line('after LOG 22ER:' || v_err_msg);
				UPDATE t_inb_inv_stg
				SET status = pkg_common_util.v_inb_inv_processing_err,
					 modification_date = SYSDATE,
					 last_modified_by = pkg_common_util.v_procedure_name
				WHERE   invoice_no 					= ltrec_invoice(lv_error_idx).invoice_no
						AND carrier_forwarder_code 	= ltrec_invoice(lv_error_idx).carrier_forwarder_code
						AND inv_version 			= ltrec_invoice(lv_error_idx).inv_version
						AND status 					= pkg_common_util.v_inb_inv_preprocess_start
						AND message_id 				= ltrec_invoice (lv_error_idx).message_id;

				UPDATE t_inb_inv_container_stg
				SET status				= pkg_common_util.v_inb_inv_processing_err,
					modification_date 	= SYSDATE,
					last_modified_by 	= pkg_common_util.v_procedure_name
				WHERE 	invoice_no 					= ltrec_invoice (lv_error_idx).invoice_no
						AND carrier_forwarder_code  = ltrec_invoice (lv_error_idx).carrier_forwarder_code
						AND inv_version 			= ltrec_invoice (lv_error_idx).inv_version
						AND status 					= pkg_common_util.v_inb_inv_preprocess_start
						AND message_id 				= ltrec_invoice (lv_error_idx).message_id;
				COMMIT;

				UPDATE t_inb_inv_line_item_stg
				SET status 				= pkg_common_util.v_inb_inv_processing_err,
					modification_date 	= SYSDATE,
					last_modified_by 	= pkg_common_util.v_procedure_name
				WHERE     invoice_no 				= ltrec_invoice(lv_error_idx).invoice_no
						AND carrier_forwarder_code 	= ltrec_invoice(lv_error_idx).carrier_forwarder_code
						AND inv_version 			= ltrec_invoice(lv_error_idx).inv_version
						AND status 					= pkg_common_util.v_inb_inv_preprocess_start
						AND message_id 				= ltrec_invoice (lv_error_idx).message_id;
				COMMIT;

				UPDATE t_inb_inv_bl_stg
				SET status 				= pkg_common_util.v_inb_inv_processing_err,
					modification_date 	= SYSDATE,
					last_modified_by 	= pkg_common_util.v_procedure_name
				WHERE 	invoice_no 					= ltrec_invoice(lv_error_idx).invoice_no
						AND carrier_forwarder_code 	= ltrec_invoice(lv_error_idx).carrier_forwarder_code
						AND inv_version 			= ltrec_invoice(lv_error_idx).inv_version
						AND status 					= pkg_common_util.v_inb_inv_preprocess_start
						AND message_id 				= ltrec_invoice (lv_error_idx).message_id;
				COMMIT;
				--Phase II
				--Error Updating
				UPDATE t_inb_inv_so_stg
				SET status 				= pkg_common_util.v_inb_inv_processing_err,
					modification_date 	= SYSDATE,
					last_modified_by 	= pkg_common_util.v_procedure_name
				WHERE 	invoice_no 					= ltrec_invoice(lv_error_idx).invoice_no
						AND carrier_forwarder_code 	= ltrec_invoice(lv_error_idx).carrier_forwarder_code
						AND inv_version 			= ltrec_invoice(lv_error_idx).inv_version
						AND status 					= pkg_common_util.v_inb_inv_preprocess_start
						AND message_id 				= ltrec_invoice (lv_error_idx).message_id;
				COMMIT;

				pkg_common_util.pr_error_log
				(
					p_event_id        => v_event_id,
					p_error_type      => pkg_common_util.v_technical_error,
					p_error_process   => pkg_common_util.v_inb_err_process_inld,
					p_invoice_no      => ltrec_invoice(lv_error_idx).invoice_no,
					p_misc1           => ltrec_invoice(lv_error_idx).carrier_forwarder_code,
					p_log_level       => pkg_common_util.v_error_5,
					p_log_message     => 'Problem During Mapping Process For Tables Invoice No:'||ltrec_invoice(lv_error_idx).invoice_no||
										 'Carrier Forwarder Code:'||ltrec_invoice(lv_error_idx).carrier_forwarder_code||
										 ' Inv Version:'||ltrec_invoice(lv_error_idx).invoice_no||'Message id:'||ltrec_invoice (lv_error_idx).message_id||' Error Message:'||v_err_msg,
					p_created_by      => pkg_common_util.v_procedure_name
				);
			END LOOP;
	END;
	-----------------------------------------------------------------------------------
	--Updating Mapping records End
	-----------------------------------------------------------------------------------

	--If any record unexceptionally skipped above check make that invoice to 140 for next iteration.........
	--Inorder to handling unexception cases, below logic has been implemented
	--PRB0049872

	UPDATE t_inb_inv_stg
	SET    error_message ='Unhandled Exception Occurs',
		   status        = pkg_common_util.v_inb_inv_stg_load_comp
	WHERE  status = pkg_common_util.v_inb_inv_preprocess_start
		   AND carrier_id  IS NULL;
	COMMIT;

    /* ----------------------------------------- Container Level  ------------------------------- */
	-----------------------------------------------------------------------------------
	--Updating Mapping Container records start
	-----------------------------------------------------------------------------------
	SELECT
			invoice_no	, carrier_forwarder_code		, inv_version		, carrier_id		,	 ship_mode	, shiptype_code, origin_ctry_code		,
			dest_ctry_code, final_dest_ctry_code	, srv_prvdr_ctry, receiver_ctry, notify_ctry	, vat_sentence_code		, factory_code,
			currency	,	 dest_port_code, final_dest_city_code	, origin_port_code		,	 ship_mode_id	,
			ship_type_id	, origin_city_id	, dest_city_id	, final_dest_city_id, srv_prvdr_ctry_id, receiver_ctry_id,
			notify_ctry_id	, vat_sentence_id	, factory_id		, currency_id		, trans_origin_port_code		, trans_dest_port_code		,
			trans_final_dest_city_code	, origin_port_id	, dest_port_id	,	 trans_origin_port_id		, trans_dest_port_id, trans_final_dest_city_id,incoterm_id,
			error_flag,is_duplicate,category,new_inv_version,container_type	,container_type_id,is_container_avail,is_bl_avail,
			container_no,bl_no,ship_date,cmp_bl_count,	cost_type_code,cost_type_id,fip_cost_type_cost,
			bl_container_cost_type_chk,final_dest_ctry_id,mcc_hub_code,mcc_hub_id,oncarriage_trans_mode,
			srv_prvdr_city,srv_prvdr_city_id,new_cost_type_code,est_pod_date,message_id, --<<WAVE2 Requirement >>----
			tax_level , tax_code_qualifier ,material_tax_code,material_tax_percentage,exchange_rate	,local_currency	,
			net_amount_include_tax,net_amount_in_local_currency	,is_material_country,
			--Phase II
			sail_type_desc,sail_type_id,is_sailtype_avail,truck_invoice_identifier,--RFC136
			error_message,
			service_provider_code, --CR98
            invoice_date, --RFC147
            inv_credit_note_indicator, --RFC 157
			service_level, service_level_id,service_type, service_type_id,
            dest_railramp_port_code, dest_railramp_port_id --GLC260
			BULK COLLECT INTO ltrec_invoice
	FROM
	TABLE(fn_invoice_pipe(CURSOR(
	SELECT /*+parallel(4)*/  con.invoice_no, con.carrier_forwarder_code, con.inv_version,con.carrier_id carrier_id,
		   null ship_mode,inv.shiptype_code,null origin_ctry_code,null dest_ctry_code,
		   null final_dest_ctry_code,null srv_prvdr_ctry,null receiver_ctry,null notify_ctry,
		   null vat_sentence_code,null factory_code,null currency,null dest_port_code,null final_dest_city_code,
		   null origin_port_code,null ship_mode_id,inv.shiptype_id ship_type_id,null origin_city_id,null  dest_city_id,
		   null final_dest_city_id,null srv_prvdr_ctry_id,null receiver_ctry_id,null notify_ctry_id,
		   null vat_sentence_id,null factory_id,null currency_id,null trans_origin_port_code,null trans_dest_port_code,
		   null trans_final_dest_city_code,null origin_port_id,null dest_port_id,null trans_origin_port_id,null trans_dest_port_id,
		   null trans_final_dest_city_id, null incoterm_id,
		   null error_flag,null is_duplicate,'MISSING_CON_MAPPING',con.inv_version,
		   con.container_type,NULL,NULL,NULL,con.container_no,NULL,NULL,NULL,NULL,NULL,NULL,
		   NULL,NULL,NULL,NULL,NULL oncarriage_trans_mode,
		   NULL srv_prvdr_city,NULL srv_prvdr_city_id,NULL new_cost_type_code,NULL est_pod_date,
		   inv.message_id, --<<WAVE2 Requirement >>----
		   tax_level , tax_code_qualifier ,material_tax_code,material_tax_percentage,exchange_rate	,local_currency	,
		   net_amount_include_tax,NULL net_amount_in_local_currency	,NULL is_material_country,
		   --Phase II
		   sail_type_desc,sail_type_id,sail_type_check is_sailtype_avail,truck_invoice_identifier,--RFC136
		   NULL error_message,
		   service_provider_code ,--CR98
           invoice_date, --RFC147
           inv_credit_note_indicator, --RFC 157
		   service_level, service_level_id,service_type, service_type_id,
           dest_railramp_port_code, dest_railramp_port_id --GLC260
	FROM  t_inb_inv_container_stg con,
		  t_inb_inv_stg inv
	WHERE con.status = pkg_common_util.v_inb_inv_preprocess_start
		  AND inv.status = pkg_common_util.v_inb_inv_preprocess_start
		  AND inv.invoice_no = con.invoice_no
		  AND inv.carrier_forwarder_code = con.carrier_forwarder_code
		  AND inv.inv_version = con.inv_version
		  AND con.message_id = inv.message_id
		  )))
	WHERE error_flag =pkg_common_util.v_y_status;

	BEGIN
		FORALL i IN 1..ltrec_invoice.COUNT SAVE EXCEPTIONS
		UPDATE 	t_inb_inv_stg
		SET 	status 				= pkg_common_util.v_inb_inv_cont_proc_err,
				modification_date 	= SYSDATE,
				last_modified_by = pkg_common_util.v_procedure_name,
				error_message		= pkg_common_util.v_inb_missed_container_fields||'<As per FIP UI>-<As per EDI File>'||ltrec_invoice(i).error_message
		WHERE   invoice_no 				= ltrec_invoice(i).invoice_no
				AND carrier_forwarder_code = ltrec_invoice(i).carrier_forwarder_code
				AND inv_version 			= ltrec_invoice(i).inv_version
				AND status 				= pkg_common_util.v_inb_inv_preprocess_start
				AND message_id 			= ltrec_invoice(i).message_id;

		FORALL i IN 1..ltrec_invoice.COUNT SAVE EXCEPTIONS
		UPDATE t_inb_inv_container_stg
		SET status 				= pkg_common_util.v_inb_inv_cont_proc_err,
			modification_date 	= SYSDATE,
			last_modified_by 	= pkg_common_util.v_procedure_name
		WHERE     invoice_no 				= ltrec_invoice(i).invoice_no
				 AND carrier_forwarder_code = ltrec_invoice(i).carrier_forwarder_code
				 AND inv_version 			= ltrec_invoice(i).inv_version
				 AND status 				= pkg_common_util.v_inb_inv_preprocess_start
				 AND message_id 			= ltrec_invoice(i).message_id;
		COMMIT;

		FORALL i IN 1..ltrec_invoice.COUNT SAVE EXCEPTIONS
		  UPDATE t_inb_inv_bl_stg
			 SET status 			= pkg_common_util.v_inb_inv_cont_proc_err,
				 modification_date 	= SYSDATE,
				 last_modified_by 	= pkg_common_util.v_procedure_name
		   WHERE     invoice_no 	= ltrec_invoice(i).invoice_no
				 AND carrier_forwarder_code = ltrec_invoice(i).carrier_forwarder_code
				 AND inv_version 			= ltrec_invoice(i).inv_version
				 AND status 				= pkg_common_util.v_inb_inv_preprocess_start
				 AND message_id 			= ltrec_invoice(i).message_id;
		COMMIT;
		--Phase II
		--Error Status Updating
		FORALL i IN 1..ltrec_invoice.COUNT SAVE EXCEPTIONS
		  UPDATE t_inb_inv_so_stg
			 SET status 			= pkg_common_util.v_inb_inv_cont_proc_err,
				 modification_date 	= SYSDATE,
				 last_modified_by 	= pkg_common_util.v_procedure_name
		   WHERE     invoice_no 	= ltrec_invoice(i).invoice_no
				 AND carrier_forwarder_code = ltrec_invoice(i).carrier_forwarder_code
				 AND inv_version 			= ltrec_invoice(i).inv_version
				 AND status 				= pkg_common_util.v_inb_inv_preprocess_start
				 AND message_id 			= ltrec_invoice(i).message_id;
		COMMIT;

		FORALL i IN 1..ltrec_invoice.COUNT SAVE EXCEPTIONS
		  UPDATE t_inb_inv_line_item_stg
			 SET status 			= pkg_common_util.v_inb_inv_cont_proc_err,
				 modification_date 	= SYSDATE,
				 last_modified_by 	= pkg_common_util.v_procedure_name
		WHERE     invoice_no 				= ltrec_invoice(i).invoice_no
				 AND carrier_forwarder_code = ltrec_invoice(i).carrier_forwarder_code
				 AND inv_version 			= ltrec_invoice(i).inv_version
				 AND status 				= pkg_common_util.v_inb_inv_preprocess_start
				 AND message_id 			= ltrec_invoice(i).message_id;
		  COMMIT;

		FORALL i IN 1..ltrec_invoice.COUNT SAVE EXCEPTIONS
		INSERT INTO t_fia_error_log
		(
			error_id, event_id,  invoice_no, misc1, active_status, ERROR_TYPE, error_process,
			log_level, log_message, creation_date, created_by
		)
		VALUES
		(
			sq_error_id.NEXTVAL, v_event_id,
			ltrec_invoice(i).invoice_no, ltrec_invoice(i).carrier_forwarder_code,
			pkg_common_util.v_y_status, pkg_common_util.v_technical_error, pkg_common_util.v_inb_inv_cont_proc_err,
			pkg_common_util.v_error_5, 'No container Related mapping found for Container : '||ltrec_invoice(i).container_no
									   ||' Invoice No:'||ltrec_invoice(i).invoice_no||' Carrier Forwarder Code:'||ltrec_invoice(i).carrier_forwarder_code||' Message id:'||ltrec_invoice(i).message_id,
			SYSDATE, pkg_common_util.v_procedure_name
		);
		COMMIT;

		--152 Notifications to Mandatory Columns missing Cases at invoice header
		--//6.10.1 Send notification to Carriers
		IF pkg_common_util.v_inb_inv_cont_proc_err  MEMBER OF lt_error_code_val THEN
			FORALL i IN 1..ltrec_invoice.COUNT SAVE EXCEPTIONS
			INSERT INTO t_inb_notifications
			(
				msg_id,notification_category,invoice_no,carrier,
				notification_reason,created_date,email_flag,market_user_grp_id, final_dest_ctry
			)
			VALUES
			(
				SEQ_INB_NOTIFICATIONS.NEXTVAL,pkg_common_util.v_inb_inv_loading_error_cat,ltrec_invoice(i).invoice_no,fn_get_common_description(ltrec_invoice(i).carrier_id,'CARRIER'),
				pkg_common_util.v_inb_missed_container_fields||'<As per FIP UI>-<As per EDI File>'||ltrec_invoice(i).error_message
				,sysdate,'N',fn_get_carrier_assigned_roleid(ltrec_invoice(i).carrier_id),
                fn_get_country_name_code(ltrec_invoice(i).final_dest_ctry_id)
			);
		END IF;
		COMMIT;

	EXCEPTION
		WHEN OTHERS THEN
			NULL;
	END ;
	--Missing Container Mapping End

	--Finding Container Mapping id Start
	SELECT
			invoice_no	, carrier_forwarder_code		, inv_version		, carrier_id		,	 ship_mode	, shiptype_code, origin_ctry_code		,
			dest_ctry_code, final_dest_ctry_code	, srv_prvdr_ctry, receiver_ctry, notify_ctry	, vat_sentence_code		, factory_code,
			currency	,	 dest_port_code, final_dest_city_code	, origin_port_code		,	 ship_mode_id	,
			ship_type_id	, origin_city_id	, dest_city_id	, final_dest_city_id, srv_prvdr_ctry_id, receiver_ctry_id,
			notify_ctry_id	, vat_sentence_id	, factory_id		, currency_id		, trans_origin_port_code		, trans_dest_port_code		,
			trans_final_dest_city_code	, origin_port_id	, dest_port_id	,	 trans_origin_port_id		, trans_dest_port_id, trans_final_dest_city_id,incoterm_id,
			error_flag,is_duplicate,category,new_inv_version,container_type	,container_type_id,is_container_avail,is_bl_avail,
			container_no,bl_no,ship_date,cmp_bl_count,	cost_type_code,cost_type_id,fip_cost_type_cost,
			bl_container_cost_type_chk,final_dest_ctry_id,mcc_hub_code,mcc_hub_id,oncarriage_trans_mode,
			srv_prvdr_city,srv_prvdr_city_id,new_cost_type_code,est_pod_date,message_id, --<<WAVE2 Requirement >>----
			tax_level , tax_code_qualifier ,material_tax_code,material_tax_percentage,exchange_rate	,local_currency	,
			net_amount_include_tax,net_amount_in_local_currency	,is_material_country,
			--Phase II
			sail_type_desc,sail_type_id,is_sailtype_avail,truck_invoice_identifier,--RFC136
			error_message,
			service_provider_code ,--CR98
            invoice_date, --RFC147
            inv_credit_note_indicator, --RFC 157
			service_level, service_level_id,service_type, service_type_id,
            dest_railramp_port_code, dest_railramp_port_id --GLC260
			BULK COLLECT INTO ltrec_invoice
	FROM
	TABLE(fn_invoice_pipe(CURSOR(
	SELECT /*+parallel(4)*/ con.invoice_no, con.carrier_forwarder_code, con.inv_version,con.carrier_id  carrier_id,
		   null ship_mode,inv.shiptype_code,null origin_ctry_code,null dest_ctry_code,
		   null final_dest_ctry_code,null srv_prvdr_ctry,null receiver_ctry,null notify_ctry,
		   null vat_sentence_code,null factory_code,null currency,null dest_port_code,null final_dest_city_code,
		   null origin_port_code,null ship_mode_id,inv.shiptype_id ship_type_id,null origin_city_id,null  dest_city_id,
		   null final_dest_city_id,null srv_prvdr_ctry_id,null receiver_ctry_id,null notify_ctry_id,
		   null vat_sentence_id,null factory_id,null currency_id,null trans_origin_port_code,null trans_dest_port_code,
		   null trans_final_dest_city_code,null origin_port_id,null dest_port_id,null trans_origin_port_id,null trans_dest_port_id,
		   null trans_final_dest_city_id, null incoterm_id,
		   null error_flag,null is_duplicate,'MISSING_CON_MAPPING',con.inv_version,
		   con.container_type,NULL,NULL,NULL,con.container_no,NULL,NULL,NULL,NULL,NULL,NULL,
		   NULL,NULL,NULL,NULL,NULL oncarriage_trans_mode,
		   NULL srv_prvdr_city,NULL srv_prvdr_city_id,NULL new_cost_type_code,NULL est_pod_date,
		   inv.message_id, --<<WAVE2 Requirement >>----
		   tax_level , tax_code_qualifier ,material_tax_code,material_tax_percentage,exchange_rate	,local_currency	,
		   net_amount_include_tax,NULL net_amount_in_local_currency	,NULL is_material_country,
		   --Phase II
		   sail_type_desc,sail_type_id,sail_type_check is_sailtype_avail,truck_invoice_identifier	,--RFC136
		   NULL error_message,
		   service_provider_code ,--CR98
           invoice_date, --RFC147
           inv_credit_note_indicator, --RFC 157
		   service_level, service_level_id,service_type, service_type_id,
           dest_railramp_port_code, dest_railramp_port_id --GLC260
	FROM 	t_inb_inv_container_stg con,
			t_inb_inv_stg inv
	WHERE con.status = pkg_common_util.v_inb_inv_preprocess_start
		  AND inv.status = pkg_common_util.v_inb_inv_preprocess_start
		  AND inv.invoice_no = con.invoice_no
		  AND inv.carrier_forwarder_code = con.carrier_forwarder_code
		  AND inv.inv_version = con.inv_version
		  AND inv.message_id = con.message_id
		  )))
	WHERE error_flag =pkg_common_util.v_n_status;

    BEGIN
		FORALL i IN 1..ltrec_invoice.COUNT SAVE EXCEPTIONS
		UPDATE t_inb_inv_container_stg cont
		SET --carrier_id 			= ltrec_invoice(i).carrier_id,
			container_type_id 	= ltrec_invoice(i).container_type_id
		  WHERE invoice_no 					=  ltrec_invoice (i).invoice_no
				AND carrier_forwarder_code 	= ltrec_invoice (i).carrier_forwarder_code
				AND container_no 			= ltrec_invoice (i).container_no
				AND inv_version 			= ltrec_invoice (i).inv_version
				AND status 					= pkg_common_util.v_inb_inv_preprocess_start
				AND message_id 				= ltrec_invoice (i).message_id;
		COMMIT;

	EXCEPTION
		WHEN OTHERS THEN
			/* Handles the exception of multiple values returned from mapping tables */
			FOR ind IN 1 .. SQL%BULK_EXCEPTIONS.COUNT
			LOOP
				v_idx := SQL%BULK_EXCEPTIONS (ind).ERROR_INDEX;
				v_errno := SQL%BULK_EXCEPTIONS (ind).ERROR_CODE;
				v_err_msg := SQLERRM (-v_errno);

				-- UPDATE status in container staging table to preprocessing error at container level
				UPDATE	t_inb_inv_container_stg
				SET 	status 				= pkg_common_util.v_inb_inv_cont_proc_err,
						modification_date 	= SYSDATE,
						last_modified_by 	= 	pkg_common_util.v_procedure_name
				WHERE   invoice_no 					= ltrec_invoice (v_idx).invoice_no
						AND carrier_forwarder_code 	= ltrec_invoice (v_idx).carrier_forwarder_code
						AND container_no 			= ltrec_invoice (v_idx).container_no
						AND inv_version 			= ltrec_invoice (v_idx).inv_version
						AND status 					= pkg_common_util.v_inb_inv_preprocess_start
						AND message_id 				= ltrec_invoice (v_idx).message_id;

				-- UPDATE status in invoice staging table to preprocessing error at container level
				UPDATE 	t_inb_inv_stg
				SET 	status 				= pkg_common_util.v_inb_inv_cont_proc_err,
						modification_date 	= SYSDATE,
						last_modified_by 	= 		pkg_common_util.v_procedure_name
				WHERE   invoice_no 			   = ltrec_invoice (v_idx).invoice_no
						AND carrier_forwarder_code = ltrec_invoice (v_idx).carrier_forwarder_code
						AND inv_version            = ltrec_invoice (v_idx).inv_version
						AND status 				   = pkg_common_util.v_inb_inv_preprocess_start
						AND message_id 				= ltrec_invoice (v_idx).message_id;

				UPDATE 	t_inb_inv_line_item_stg
				SET 	status 				= pkg_common_util.v_inb_inv_cont_proc_err,
						modification_date 	= SYSDATE,
						last_modified_by 	= pkg_common_util.v_procedure_name
				WHERE   invoice_no 					= ltrec_invoice(v_idx).invoice_no
						AND carrier_forwarder_code 	= ltrec_invoice(v_idx).carrier_forwarder_code
						AND inv_version 			= ltrec_invoice(v_idx).inv_version
						AND status 					= pkg_common_util.v_inb_inv_preprocess_start
						AND message_id 				= ltrec_invoice (v_idx).message_id;

				UPDATE 	t_inb_inv_bl_stg
				SET 	status 				= pkg_common_util.v_inb_inv_cont_proc_err,
						modification_date 	= SYSDATE,
						last_modified_by 	= pkg_common_util.v_procedure_name
				WHERE 	invoice_no 					= ltrec_invoice(v_idx).invoice_no
						AND carrier_forwarder_code 	= ltrec_invoice(v_idx).carrier_forwarder_code
						AND inv_version 			= ltrec_invoice(v_idx).inv_version
						AND status 					= pkg_common_util.v_inb_inv_preprocess_start
						AND message_id 				= ltrec_invoice (v_idx).message_id;
				--Phase II
				UPDATE 	t_inb_inv_so_stg
				SET 	status 				= pkg_common_util.v_inb_inv_cont_proc_err,
						modification_date 	= SYSDATE,
						last_modified_by 	= pkg_common_util.v_procedure_name
				WHERE 	invoice_no 					= ltrec_invoice(v_idx).invoice_no
						AND carrier_forwarder_code 	= ltrec_invoice(v_idx).carrier_forwarder_code
						AND inv_version 			= ltrec_invoice(v_idx).inv_version
						AND status 					= pkg_common_util.v_inb_inv_preprocess_start
						AND message_id 				= ltrec_invoice (v_idx).message_id;

				--log record into t_fia_error_log table for the failure records
				pkg_common_util.pr_error_log
				(
					p_event_id        => v_event_id,
					p_invoice_no      => ltrec_invoice (v_idx).invoice_no,
					p_misc1           => ltrec_invoice (v_idx).carrier_forwarder_code,
					p_error_type      => pkg_common_util.v_technical_error,
					p_error_process   => pkg_common_util.v_inb_err_process_inld,
					p_log_level       => pkg_common_util.v_error_5,
					p_log_message     => 'Problem During Container Type Checking For this invoice No:'||ltrec_invoice(v_idx).invoice_no
										 ||' carrier_forwarder_code:'||ltrec_invoice(v_idx).carrier_forwarder_code||' Invoice Version:'||
										 ltrec_invoice(v_idx).inv_version||' Message id:'||ltrec_invoice (v_idx).message_id||' Error Message:'||v_err_msg,
					p_created_by      => pkg_common_util.v_procedure_name
				);
			END LOOP;
		END;
	--Finding Container Mapping id End

	--SO Check to find origin Port code and Destination Port code
-----------------------------------------------------------------------------------
	--Updating Mapping SO records start
	-----------------------------------------------------------------------------------
	SELECT
			invoice_no	, carrier_forwarder_code		, inv_version		, carrier_id		,	 ship_mode	, shiptype_code, origin_ctry_code		,
			dest_ctry_code, final_dest_ctry_code	, srv_prvdr_ctry, receiver_ctry, notify_ctry	, vat_sentence_code		, factory_code,
			currency	,	 dest_port_code, final_dest_city_code	, origin_port_code		,	 ship_mode_id	,
			ship_type_id	, origin_city_id	, dest_city_id	, final_dest_city_id, srv_prvdr_ctry_id, receiver_ctry_id,
			notify_ctry_id	, vat_sentence_id	, factory_id		, currency_id		, trans_origin_port_code		, trans_dest_port_code		,
			trans_final_dest_city_code	, origin_port_id	, dest_port_id	,	 trans_origin_port_id		, trans_dest_port_id, trans_final_dest_city_id,incoterm_id,
			error_flag,is_duplicate,category,new_inv_version,container_type	,container_type_id,is_container_avail,is_bl_avail,
			container_no,bl_no,ship_date,cmp_bl_count,	cost_type_code,cost_type_id,fip_cost_type_cost,
			bl_container_cost_type_chk,final_dest_ctry_id,mcc_hub_code,mcc_hub_id,oncarriage_trans_mode,
			srv_prvdr_city,srv_prvdr_city_id,new_cost_type_code,est_pod_date,message_id, --<<WAVE2 Requirement >>----
			tax_level , tax_code_qualifier ,material_tax_code,material_tax_percentage,exchange_rate	,local_currency	,
			net_amount_include_tax,net_amount_in_local_currency	,is_material_country,
			--Phase II
			sail_type_desc,sail_type_id,is_sailtype_avail,truck_invoice_identifier,--RFC136
			error_message,
			service_provider_code, --CR98
            invoice_date, --RFC147
            inv_credit_note_indicator, --RFC 157
			service_level, service_level_id,service_type, service_type_id,
            dest_railramp_port_code, dest_railramp_port_id --GLC260
			BULK COLLECT INTO ltrec_invoice
	FROM
	TABLE(fn_invoice_pipe(CURSOR(
	SELECT /*+parallel(4)*/  so.invoice_no, so.carrier_forwarder_code, so.inv_version,null carrier_id,
		   null ship_mode,inv.shiptype_code,so.origin_ctry_code origin_ctry_code,so.dest_ctry_code dest_ctry_code,
		   null final_dest_ctry_code,null srv_prvdr_ctry,null receiver_ctry,null notify_ctry,
		   null vat_sentence_code,null factory_code,null currency,so.destination_port_code dest_port_code,null final_dest_city_code,
		   so.origin_port_code origin_port_code,null ship_mode_id,inv.shiptype_id ship_type_id,null origin_city_id,null  dest_city_id,
		   null final_dest_city_id,null srv_prvdr_ctry_id,null receiver_ctry_id,null notify_ctry_id,
		   null vat_sentence_id,null factory_id,null currency_id,null trans_origin_port_code,null trans_dest_port_code,
		   null trans_final_dest_city_code,null origin_port_id,null dest_port_id,null trans_origin_port_id,null trans_dest_port_id,
		   null trans_final_dest_city_id, null incoterm_id,
		   null error_flag,null is_duplicate,'MISSING_SO_MAPPING',so.inv_version,
		   null container_type,NULL,NULL,NULL,so.so_no container_no,NULL,NULL,NULL,NULL,NULL,NULL,  ---Passing so_no into container field
		   NULL,NULL,NULL,NULL,NULL oncarriage_trans_mode,
		   NULL srv_prvdr_city,NULL srv_prvdr_city_id,NULL new_cost_type_code,NULL est_pod_date,
		   inv.message_id, --<<WAVE2 Requirement >>----
		   tax_level , tax_code_qualifier ,material_tax_code,material_tax_percentage,exchange_rate	,local_currency	,
		   net_amount_include_tax,NULL net_amount_in_local_currency	,NULL is_material_country,
		   --Phase II
		   sail_type_desc,sail_type_id,sail_type_check is_sailtype_avail,truck_invoice_identifier,--RFC136
		   NULL error_message,
		   service_provider_code, --CR98
           invoice_date, --RFC147
           inv_credit_note_indicator, --RFC 157
		   service_level, service_level_id,service_type, service_type_id,
           dest_railramp_port_code, dest_railramp_port_id --GLC260
	FROM  t_inb_inv_so_stg so,
		  t_inb_inv_stg inv
	WHERE so.status = pkg_common_util.v_inb_inv_preprocess_start
		  AND inv.status = pkg_common_util.v_inb_inv_preprocess_start
		  AND inv.invoice_no = so.invoice_no
		  AND inv.carrier_forwarder_code = so.carrier_forwarder_code
		  AND inv.inv_version = so.inv_version
		  AND so.message_id = inv.message_id
		  )))
	WHERE error_flag =pkg_common_util.v_y_status;

	BEGIN
		FORALL i IN 1..ltrec_invoice.COUNT SAVE EXCEPTIONS
		UPDATE 	t_inb_inv_stg
		SET 	status 				= pkg_common_util.v_inb_load_inv_so_err,
				modification_date 	= SYSDATE,
				last_modified_by = pkg_common_util.v_procedure_name,
				error_message		= pkg_common_util.v_inb_missed_mandatory_fields||'<As per FIP UI>-<As per EDI File>'||ltrec_invoice(i).error_message
		WHERE   invoice_no 				= ltrec_invoice(i).invoice_no
				AND carrier_forwarder_code = ltrec_invoice(i).carrier_forwarder_code
				AND inv_version 			= ltrec_invoice(i).inv_version
				AND status 				= pkg_common_util.v_inb_inv_preprocess_start
				AND message_id 			= ltrec_invoice(i).message_id;

		FORALL i IN 1..ltrec_invoice.COUNT SAVE EXCEPTIONS
		UPDATE t_inb_inv_container_stg
		SET status 				= pkg_common_util.v_inb_load_inv_so_err,
			modification_date 	= SYSDATE,
			last_modified_by 	= pkg_common_util.v_procedure_name
		WHERE     invoice_no 				= ltrec_invoice(i).invoice_no
				 AND carrier_forwarder_code = ltrec_invoice(i).carrier_forwarder_code
				 AND inv_version 			= ltrec_invoice(i).inv_version
				 AND status 				= pkg_common_util.v_inb_inv_preprocess_start
				 AND message_id 			= ltrec_invoice(i).message_id;
		COMMIT;

		FORALL i IN 1..ltrec_invoice.COUNT SAVE EXCEPTIONS
		  UPDATE t_inb_inv_bl_stg
			 SET status 			= pkg_common_util.v_inb_load_inv_so_err,
				 modification_date 	= SYSDATE,
				 last_modified_by 	= pkg_common_util.v_procedure_name
		   WHERE     invoice_no 	= ltrec_invoice(i).invoice_no
				 AND carrier_forwarder_code = ltrec_invoice(i).carrier_forwarder_code
				 AND inv_version 			= ltrec_invoice(i).inv_version
				 AND status 				= pkg_common_util.v_inb_inv_preprocess_start
				 AND message_id 			= ltrec_invoice(i).message_id;
		COMMIT;
		--Phase II
		--Error Status Updating
		FORALL i IN 1..ltrec_invoice.COUNT SAVE EXCEPTIONS
		  UPDATE t_inb_inv_so_stg
			 SET status 			= pkg_common_util.v_inb_load_inv_so_err,
				 modification_date 	= SYSDATE,
				 last_modified_by 	= pkg_common_util.v_procedure_name
		   WHERE     invoice_no 	= ltrec_invoice(i).invoice_no
				 AND carrier_forwarder_code = ltrec_invoice(i).carrier_forwarder_code
				 AND inv_version 			= ltrec_invoice(i).inv_version
				 AND status 				= pkg_common_util.v_inb_inv_preprocess_start
				 AND message_id 			= ltrec_invoice(i).message_id;
		COMMIT;

		FORALL i IN 1..ltrec_invoice.COUNT SAVE EXCEPTIONS
		  UPDATE t_inb_inv_line_item_stg
			 SET status 			= pkg_common_util.v_inb_load_inv_so_err,
				 modification_date 	= SYSDATE,
				 last_modified_by 	= pkg_common_util.v_procedure_name
		WHERE     invoice_no 				= ltrec_invoice(i).invoice_no
				 AND carrier_forwarder_code = ltrec_invoice(i).carrier_forwarder_code
				 AND inv_version 			= ltrec_invoice(i).inv_version
				 AND status 				= pkg_common_util.v_inb_inv_preprocess_start
				 AND message_id 			= ltrec_invoice(i).message_id;
		  COMMIT;

		FORALL i IN 1..ltrec_invoice.COUNT SAVE EXCEPTIONS
		INSERT INTO t_fia_error_log
		(
			error_id, event_id,  invoice_no, misc1, active_status, ERROR_TYPE, error_process,
			log_level, log_message, creation_date, created_by
		)
		VALUES
		(
			sq_error_id.NEXTVAL, v_event_id,
			ltrec_invoice(i).invoice_no, ltrec_invoice(i).carrier_forwarder_code,
			pkg_common_util.v_y_status, pkg_common_util.v_technical_error, pkg_common_util.v_inb_inv_cont_proc_err,
			pkg_common_util.v_error_5, 'No SO Related mapping found for SO : '||ltrec_invoice(i).container_no
									   ||' Invoice No:'||ltrec_invoice(i).invoice_no||' Carrier Forwarder Code:'||ltrec_invoice(i).carrier_forwarder_code||' Message id:'||ltrec_invoice(i).message_id,
			SYSDATE, pkg_common_util.v_procedure_name
		);
		COMMIT;

		--152 Notifications to Mandatory Columns missing Cases at invoice header
		--//6.10.1 Send notification to Carriers
		IF pkg_common_util.v_inb_inv_cont_proc_err  MEMBER OF lt_error_code_val THEN
			FORALL i IN 1..ltrec_invoice.COUNT SAVE EXCEPTIONS
			INSERT INTO t_inb_notifications
			(
				msg_id,notification_category,invoice_no,carrier,
				notification_reason,created_date,email_flag,market_user_grp_id, final_dest_ctry
			)
			VALUES
			(
				SEQ_INB_NOTIFICATIONS.NEXTVAL,pkg_common_util.v_inb_inv_loading_error_cat,ltrec_invoice(i).invoice_no,fn_get_common_description(ltrec_invoice(i).carrier_id,'CARRIER'),
				pkg_common_util.v_inb_missed_mandatory_fields||'<As per FIP UI>-<As per EDI File>'||ltrec_invoice(i).error_message
				,sysdate,'N',fn_get_carrier_assigned_roleid(ltrec_invoice(i).carrier_id),
                fn_get_country_name_code(ltrec_invoice(i).final_dest_ctry_id)
			);
		END IF;
		COMMIT;

	EXCEPTION
		WHEN OTHERS THEN
			NULL;
	END ;
	--Missing SO Mapping End

	--Finding SO Mapping id Start
		SELECT
			invoice_no	, carrier_forwarder_code		, inv_version		, carrier_id		,	 ship_mode	, shiptype_code, origin_ctry_code		,
			dest_ctry_code, final_dest_ctry_code	, srv_prvdr_ctry, receiver_ctry, notify_ctry	, vat_sentence_code		, factory_code,
			currency	,	 dest_port_code, final_dest_city_code	, origin_port_code		,	 ship_mode_id	,
			ship_type_id	, origin_city_id	, dest_city_id	, final_dest_city_id, srv_prvdr_ctry_id, receiver_ctry_id,
			notify_ctry_id	, vat_sentence_id	, factory_id		, currency_id		, trans_origin_port_code		, trans_dest_port_code		,
			trans_final_dest_city_code	, origin_port_id	, dest_port_id	,	 trans_origin_port_id		, trans_dest_port_id, trans_final_dest_city_id,incoterm_id,
			error_flag,is_duplicate,category,new_inv_version,container_type	,container_type_id,is_container_avail,is_bl_avail,
			container_no,bl_no,ship_date,cmp_bl_count,	cost_type_code,cost_type_id,fip_cost_type_cost,
			bl_container_cost_type_chk,final_dest_ctry_id,mcc_hub_code,mcc_hub_id,oncarriage_trans_mode,
			srv_prvdr_city,srv_prvdr_city_id,new_cost_type_code,est_pod_date,message_id, --<<WAVE2 Requirement >>----
			tax_level , tax_code_qualifier ,material_tax_code,material_tax_percentage,exchange_rate	,local_currency	,
			net_amount_include_tax,net_amount_in_local_currency	,is_material_country,
			--Phase II
			sail_type_desc,sail_type_id,is_sailtype_avail,truck_invoice_identifier,--RFC136
			error_message,
			service_provider_code, --CR98
            invoice_date, --RFC147
            inv_credit_note_indicator, --RFC 157
			service_level, service_level_id,service_type, service_type_id,
            dest_railramp_port_code, dest_railramp_port_id --GLC260
			BULK COLLECT INTO ltrec_invoice
	FROM
	TABLE(fn_invoice_pipe(CURSOR(
	SELECT /*+parallel(4)*/  so.invoice_no, so.carrier_forwarder_code, so.inv_version,null carrier_id,
		   null ship_mode,inv.shiptype_code,so.origin_ctry_code origin_ctry_code,so.dest_ctry_code dest_ctry_code,
		   null final_dest_ctry_code,null srv_prvdr_ctry,null receiver_ctry,null notify_ctry,
		   null vat_sentence_code,null factory_code,null currency,so.destination_port_code dest_port_code,null final_dest_city_code,
		   so.origin_port_code origin_port_code,null ship_mode_id,inv.shiptype_id ship_type_id,null origin_city_id,null  dest_city_id,
		   null final_dest_city_id,null srv_prvdr_ctry_id,null receiver_ctry_id,null notify_ctry_id,
		   null vat_sentence_id,null factory_id,null currency_id,null trans_origin_port_code,null trans_dest_port_code,
		   null trans_final_dest_city_code,null origin_port_id,null dest_port_id,null trans_origin_port_id,null trans_dest_port_id,
		   null trans_final_dest_city_id, null incoterm_id,
		   null error_flag,null is_duplicate,'MISSING_SO_MAPPING',so.inv_version,
		   null container_type,NULL,NULL,NULL,so.so_no container_no,NULL,NULL,NULL,NULL,NULL,NULL,  ---Passing so_no into container field
		   NULL,NULL,NULL,NULL,NULL oncarriage_trans_mode,
		   NULL srv_prvdr_city,NULL srv_prvdr_city_id,NULL new_cost_type_code,NULL est_pod_date,
		   inv.message_id, --<<WAVE2 Requirement >>----
		   tax_level , tax_code_qualifier ,material_tax_code,material_tax_percentage,exchange_rate	,local_currency	,
		   net_amount_include_tax,NULL net_amount_in_local_currency	,NULL is_material_country,
		   --Phase II
		   sail_type_desc,sail_type_id,sail_type_check is_sailtype_avail,truck_invoice_identifier,--RFC136
		   error_message,
		   service_provider_code, --CR98
           invoice_date, --RFC147
           inv_credit_note_indicator, --RFC 157
		   service_level, service_level_id,service_type, service_type_id,
           dest_railramp_port_code, dest_railramp_port_id --GLC260
	FROM  t_inb_inv_so_stg so,
		  t_inb_inv_stg inv
	WHERE so.status = pkg_common_util.v_inb_inv_preprocess_start
		  AND inv.status = pkg_common_util.v_inb_inv_preprocess_start
		  AND inv.invoice_no = so.invoice_no
		  AND inv.carrier_forwarder_code = so.carrier_forwarder_code
		  AND inv.inv_version = so.inv_version
		  AND so.message_id = inv.message_id
		  )))
	WHERE error_flag =pkg_common_util.v_n_status;

    BEGIN
		FORALL i IN 1..ltrec_invoice.COUNT SAVE EXCEPTIONS
		UPDATE t_inb_inv_so_stg cont
		SET    cont.origin_port_id	 = ltrec_invoice (i).origin_port_id,
			   cont.destination_port_id = ltrec_invoice (i).dest_port_id,
			   cont.origin_ctry_id = ltrec_invoice (i).origin_city_id,
			   cont.dest_ctry_id = ltrec_invoice (i).dest_city_id
		  WHERE invoice_no 					=  ltrec_invoice (i).invoice_no
				AND carrier_forwarder_code 	= ltrec_invoice (i).carrier_forwarder_code
				AND so_no 					= ltrec_invoice (i).container_no
				AND inv_version 			= ltrec_invoice (i).inv_version
				AND status 					= pkg_common_util.v_inb_inv_preprocess_start
				AND message_id 				= ltrec_invoice (i).message_id;
		COMMIT;

	EXCEPTION
		WHEN OTHERS THEN
			/* Handles the exception of multiple values returned from mapping tables */
			FOR ind IN 1 .. SQL%BULK_EXCEPTIONS.COUNT
			LOOP
				v_idx := SQL%BULK_EXCEPTIONS (ind).ERROR_INDEX;
				v_errno := SQL%BULK_EXCEPTIONS (ind).ERROR_CODE;
				v_err_msg := SQLERRM (-v_errno);

				-- UPDATE status in container staging table to preprocessing error at container level
				UPDATE	t_inb_inv_container_stg
				SET 	status 				= pkg_common_util.v_inb_load_inv_so_err,
						modification_date 	= SYSDATE,
						last_modified_by 	= 	pkg_common_util.v_procedure_name
				WHERE   invoice_no 					= ltrec_invoice (v_idx).invoice_no
						AND carrier_forwarder_code 	= ltrec_invoice (v_idx).carrier_forwarder_code
						--AND container_no 			= ltrec_invoice (v_idx).container_no
						AND inv_version 			= ltrec_invoice (v_idx).inv_version
						AND status 					= pkg_common_util.v_inb_inv_preprocess_start
						AND message_id 				= ltrec_invoice (v_idx).message_id;

				-- UPDATE status in invoice staging table to preprocessing error at container level
				UPDATE 	t_inb_inv_stg
				SET 	status 				= pkg_common_util.v_inb_load_inv_so_err,
						modification_date 	= SYSDATE,
						last_modified_by 	= 		pkg_common_util.v_procedure_name
				WHERE   invoice_no 			   = ltrec_invoice (v_idx).invoice_no
						AND carrier_forwarder_code = ltrec_invoice (v_idx).carrier_forwarder_code
						AND inv_version            = ltrec_invoice (v_idx).inv_version
						AND status 				   = pkg_common_util.v_inb_inv_preprocess_start
						AND message_id 				= ltrec_invoice (v_idx).message_id;

				UPDATE 	t_inb_inv_line_item_stg
				SET 	status 				= pkg_common_util.v_inb_load_inv_so_err,
						modification_date 	= SYSDATE,
						last_modified_by 	= pkg_common_util.v_procedure_name
				WHERE   invoice_no 					= ltrec_invoice(v_idx).invoice_no
						AND carrier_forwarder_code 	= ltrec_invoice(v_idx).carrier_forwarder_code
						AND inv_version 			= ltrec_invoice(v_idx).inv_version
						AND status 					= pkg_common_util.v_inb_inv_preprocess_start
						AND message_id 				= ltrec_invoice (v_idx).message_id;

				UPDATE 	t_inb_inv_bl_stg
				SET 	status 				= pkg_common_util.v_inb_load_inv_so_err,
						modification_date 	= SYSDATE,
						last_modified_by 	= pkg_common_util.v_procedure_name
				WHERE 	invoice_no 					= ltrec_invoice(v_idx).invoice_no
						AND carrier_forwarder_code 	= ltrec_invoice(v_idx).carrier_forwarder_code
						AND inv_version 			= ltrec_invoice(v_idx).inv_version
						AND status 					= pkg_common_util.v_inb_inv_preprocess_start
						AND message_id 				= ltrec_invoice (v_idx).message_id;
				--Phase II
				UPDATE 	t_inb_inv_so_stg
				SET 	status 				= pkg_common_util.v_inb_load_inv_so_err,
						modification_date 	= SYSDATE,
						last_modified_by 	= pkg_common_util.v_procedure_name
				WHERE 	invoice_no 					= ltrec_invoice(v_idx).invoice_no
						AND carrier_forwarder_code 	= ltrec_invoice(v_idx).carrier_forwarder_code
						AND so_no 					= ltrec_invoice (v_idx).container_no
						AND inv_version 			= ltrec_invoice(v_idx).inv_version
						AND status 					= pkg_common_util.v_inb_inv_preprocess_start
						AND message_id 				= ltrec_invoice (v_idx).message_id;

				--log record into t_fia_error_log table for the failure records
				pkg_common_util.pr_error_log
				(
					p_event_id        => v_event_id,
					p_invoice_no      => ltrec_invoice (v_idx).invoice_no,
					p_misc1           => ltrec_invoice (v_idx).carrier_forwarder_code,
					p_error_type      => pkg_common_util.v_technical_error,
					p_error_process   => pkg_common_util.v_inb_err_process_inld,
					p_log_level       => pkg_common_util.v_error_5,
					p_log_message     => 'Problem During SO Port-Destination Checking For this invoice No:'||ltrec_invoice(v_idx).invoice_no
										 ||' carrier_forwarder_code:'||ltrec_invoice(v_idx).carrier_forwarder_code||' Invoice Version:'||
										 ltrec_invoice(v_idx).inv_version||' Message id:'||ltrec_invoice (v_idx).message_id||' Error Message:'||v_err_msg,
					p_created_by      => pkg_common_util.v_procedure_name
				);
			END LOOP;
		END;
	--Finding SO Mapping id End




     /*---------------------------------Populate Other BLs----------------------------------------------*/
	 --No Change for Phase II Requirement
	--<<WAVE2 Requirement >>----
	BEGIN
		IF fetchotherbls%ISOPEN THEN
			CLOSE fetchotherbls;
		END IF;

		OPEN fetchotherbls;

		LOOP
			FETCH fetchotherbls BULK COLLECT INTO v_fetchotherbls LIMIT pkg_common_util.v_batch_size;

			EXIT WHEN v_fetchotherbls.COUNT = 0;

			BEGIN
				FOR idx IN 1 .. v_fetchotherbls.COUNT
				LOOP
					BEGIN
						IF (v_fetchotherbls (idx).bl_no <> v_fetchotherbls (idx).master_bl_no) 	THEN
							-- Insert into bl level
							INSERT INTO t_inb_inv_bl_stg
							(
								invoice_no,	  carrier_forwarder_code,  bl_no,  carrier_id,
								bl_shpmt_volume,bl_shpmt_weight,status,inv_version,
								creation_date,modification_date,last_modified_by,
								message_id
							)
							VALUES
							(
								v_fetchotherbls (idx).invoice_no,v_fetchotherbls (idx).carrier_forwarder_code,v_fetchotherbls (idx).bl_no,
								v_fetchotherbls (idx).carrier_id,v_fetchotherbls (idx).volume,v_fetchotherbls (idx).weight,pkg_common_util.v_inb_inv_preprocess_start,
								v_fetchotherbls (idx).inv_version,SYSDATE,SYSDATE,pkg_common_util.v_procedure_name,
								v_fetchotherbls (idx).message_id
							);

							-- Insert into line item level
							INSERT INTO T_INB_INV_LINE_ITEM_STG
							(invoice_no, carrier_forwarder_code, inv_version, container_bl_identifier,
							 container_bl_no, cost_type_code, oncarriage_trans_mode, oth_chrg_from_date,
							 oth_chrg_to_date, chargeable_days, split_ratio, rate, rate_qualifier,
							 qty, currency, fip_cost_type_code, currency_id, carrier_id,
							 cost_type_id, invoiced_cost, bl_no_costtype_check,
							 container_no_costtype_check, status, creation_date,
							 modification_date, last_modified_by, active_status,
							 message_id, 	--<<WAVE2 Requirement >>----
							 tax_code_qualifier, material_tax_code,material_tax_percentage,net_amount_in_local_currency,net_amount_include_tax
							 )
							SELECT
								 invoice_no, carrier_forwarder_code, inv_version, container_bl_identifier,
								 v_fetchotherbls (idx).bl_no, cost_type_code, oncarriage_trans_mode, oth_chrg_from_date,
								 oth_chrg_to_date, chargeable_days, split_ratio, rate, rate_qualifier,
								 qty, currency, fip_cost_type_code, currency_id, carrier_id,
								 cost_type_id, invoiced_cost, bl_no_costtype_check,
								 container_no_costtype_check, status, creation_date,
								 modification_date, last_modified_by, active_status,
								 message_id, 	--<<WAVE2 Requirement >>----
								 tax_code_qualifier, material_tax_code,material_tax_percentage,net_amount_in_local_currency,net_amount_include_tax
							 FROM  	t_inb_inv_line_item_stg
							 WHERE 	invoice_no = v_fetchotherbls (idx).invoice_no
									AND carrier_forwarder_code = v_fetchotherbls (idx).carrier_forwarder_code
									AND inv_version = v_fetchotherbls (idx).inv_version
									AND container_bl_no = v_fetchotherbls (idx).master_bl_no
									AND status = pkg_common_util.v_inb_inv_preprocess_start
									AND message_id = v_fetchotherbls (idx).message_id;
						END IF;

					COMMIT;
					EXCEPTION
						WHEN OTHERS THEN
								v_err_msg := SQLERRM;
							-- UPDATE status in invoice staging table to preprocessing error at invoice level
                            dbms_output.Put_line('Before LOG 33ER:' || v_err_msg);
							UPDATE t_inb_inv_stg
							SET status = pkg_common_util.v_inb_inv_processing_err,
								modification_date = SYSDATE,
								last_modified_by = pkg_common_util.v_procedure_name
							WHERE     invoice_no 	= v_fetchotherbls (idx).invoice_no
									AND carrier_id  = v_fetchotherbls (idx).carrier_id
									AND inv_version = v_fetchotherbls (idx).inv_version
									AND status = pkg_common_util.v_inb_inv_preprocess_start
									AND message_id = v_fetchotherbls (idx).message_id;

							--log record into t_fia_error_log table for the failure records
							pkg_common_util.pr_error_log
							(
								p_event_id        => v_event_id,
								p_invoice_no      => v_fetchotherbls (idx).invoice_no,
								p_carrier_id      => v_fetchotherbls (idx).carrier_id,
								p_error_type      => pkg_common_util.v_technical_error,
								p_error_process   => pkg_common_util.v_inb_err_process_inld,
								p_log_level       => pkg_common_util.v_error_5,
								p_log_message     => v_err_msg||dbms_utility.format_error_backtrace,
								p_created_by      => pkg_common_util.v_procedure_name
							);
							COMMIT;
					END;
				END LOOP;
			END;
		END LOOP;
	COMMIT;

	CLOSE fetchotherbls;
	END;

	--- Inserting MISC Charging Cost types when cost type having null and received from carrier
	FOR cost_type IN ( SELECT rowid rowids,stg.invoice_no,stg.carrier_forwarder_code,stg.inv_version,stg.message_id,
							  row_number() over (partition by stg.invoice_no,stg.carrier_forwarder_code,stg.inv_version,stg.message_id order by  stg.invoice_no,stg.carrier_forwarder_code,stg.inv_version,stg.message_id) ranking
					   FROM	  t_inb_inv_line_item_stg stg
					   WHERE  stg.status = pkg_common_util.v_inb_inv_preprocess_start
							  AND stg.cost_type_code is null
					  )
    LOOP
		lv_new_misc_cost_type_id:=NULL;
		BEGIN
			lv_new_misc_cost_type_id:= lt_new_misc_cost_type_id(cost_type.ranking);
		EXCEPTION
			WHEN OTHERS THEN
				lv_new_misc_cost_type_id:=NULL;
		END;

		IF cost_type.ranking = 1 AND lv_new_misc_cost_type_id IS NOT NULL THEN
			UPDATE t_inb_inv_stg SET notes = lv_misc_cost_notes
			WHERE  invoice_no = cost_type.invoice_no
					AND carrier_forwarder_code = cost_type.carrier_forwarder_code
					AND inv_version = cost_type.inv_version
					AND message_id = cost_type.message_id;
			COMMIT;
		END IF;

		UPDATE t_inb_inv_line_item_stg SET cost_type_code = lv_new_misc_cost_type_id
		WHERE  rowid = cost_type.rowids
				AND cost_type_code IS NULL;
		COMMIT;
	END LOOP;

	EXECUTE IMMEDIATE 'TRUNCATE TABLE gt_temp_invoice_loading';

	INSERT INTO gt_temp_invoice_loading
	(
		invoice_no	, carrier_forwarder_code		, inv_version		, carrier_id		,	 ship_mode	, shiptype_code, origin_ctry_code		,
		dest_ctry_code, final_dest_ctry_code	, srv_prvdr_ctry, receiver_ctry, notify_ctry	, vat_sentence_code		, factory_code,
		currency	,	 dest_port_code, final_dest_city_code	, origin_port_code		,	 ship_mode_id	,
		ship_type_id	, origin_city_id	, dest_city_id	, final_dest_city_id, srv_prvdr_ctry_id, receiver_ctry_id,
		notify_ctry_id	, vat_sentence_id	, factory_id		, currency_id		, trans_origin_port_code		, trans_dest_port_code		,
		trans_final_dest_city_code	, origin_port_id	, dest_port_id	,	 trans_origin_port_id		, trans_dest_port_id, trans_final_dest_city_id,incoterm_id,
		error_flag,is_duplicate,category,new_inv_version,container_type	,container_type_id,is_container_avail,is_bl_avail,
		container_no,bl_no,ship_date,cmp_bl_count,	cost_type_code,cost_type_id,fip_cost_type_cost,
		bl_container_cost_type_chk,final_dest_ctry_id,mcc_hub_code,mcc_hub_id,oncarriage_trans_mode,
		srv_prvdr_city,srv_prvdr_city_id,new_cost_type_code,est_pod_date,message_id, --<<WAVE2 Requirement >>----
		tax_level , tax_code_qualifier ,material_tax_code,material_tax_percentage,exchange_rate	,local_currency	,
		net_amount_include_tax,net_amount_in_local_currency	,is_material_country,
		--Phase II
		sail_type_desc,sail_type_id,is_sailtype_avail,truck_invoice_identifier,--RFC136
		error_message,service_provider_code, --CR98
        invoice_date, --RFC147
        inv_credit_note_indicator, --RFC 157
		service_level, service_level_id,service_type, service_type_id,
        dest_railramp_port_code, dest_railramp_port_id --GLC260
	)
	SELECT 	/*+parallel(5)*/
			invoice_no	, carrier_forwarder_code		, inv_version		, carrier_id		,	 ship_mode	, shiptype_code, origin_ctry_code		,
			dest_ctry_code, final_dest_ctry_code	, srv_prvdr_ctry, receiver_ctry, notify_ctry	, vat_sentence_code		, factory_code,
			currency	,	 dest_port_code, final_dest_city_code	, origin_port_code		,	 ship_mode_id	,
			ship_type_id	, origin_city_id	, dest_city_id	, final_dest_city_id, srv_prvdr_ctry_id, receiver_ctry_id,
			notify_ctry_id	, vat_sentence_id	, factory_id		, currency_id		, trans_origin_port_code		, trans_dest_port_code		,
			trans_final_dest_city_code	, origin_port_id	, dest_port_id	,	 trans_origin_port_id		, trans_dest_port_id, trans_final_dest_city_id,incoterm_id,
			error_flag,is_duplicate,category,new_inv_version,container_type	,container_type_id,is_container_avail,is_bl_avail,
			container_no,bl_no,ship_date,cmp_bl_count,	cost_type_code,cost_type_id,fip_cost_type_cost,
			bl_container_cost_type_chk,final_dest_ctry_id,mcc_hub_code,mcc_hub_id,oncarriage_trans_mode,
			srv_prvdr_city,srv_prvdr_city_id,new_cost_type_code,est_pod_date,message_id, --<<WAVE2 Requirement >>----
			tax_level , tax_code_qualifier ,material_tax_code,material_tax_percentage,exchange_rate	,local_currency	,
			net_amount_include_tax,net_amount_in_local_currency	,is_material_country,
			sail_type_desc,sail_type_id,is_sailtype_avail,truck_invoice_identifier,--RFC136
			error_message,
			service_provider_code, --CR98
            invoice_date, --RFC147
            inv_credit_note_indicator, --RFC 157
			service_level, service_level_id,service_type, service_type_id,
            dest_railramp_port_code, dest_railramp_port_id --GLC260
	--BULK COLLECT INTO ltrec_invoice
	FROM
	TABLE(fn_invoice_pipe(CURSOR(
	SELECT inv.invoice_no, inv.carrier_forwarder_code, inv.inv_version,inv.carrier_id carrier_id,
		   null ship_mode,null shiptype_code,null origin_ctry_code,null dest_ctry_code,
		   null final_dest_ctry_code,null srv_prvdr_ctry,null receiver_ctry,null notify_ctry,
		   null vat_sentence_code,null factory_code,null currency,inv.dest_port_code,inv.final_dest_city_code,
		   null origin_port_code,null ship_mode_id,null ship_type_id,null origin_city_id,null  dest_city_id,
		   null final_dest_city_id,null srv_prvdr_ctry_id,null receiver_ctry_id,null notify_ctry_id,
		   null vat_sentence_id,null factory_id,null currency_id,null trans_origin_port_code,null trans_dest_port_code,
		   null trans_final_dest_city_code,null origin_port_id,null dest_port_id,null trans_origin_port_id,null trans_dest_port_id,
		   inv.trans_final_dest_city_id, null incoterm_id,
		   null error_flag,null is_duplicate,'COST_TYPE_MAPPING',inv.inv_version,
		   null container_type,NULL,NULL,NULL,container_bl_identifier,NULL,inv.shipment_date,NULL,cost_type_code,NULL,null,
		   NULL,inv.final_dest_ctry_id,inv.mcc_hub_code,inv.mcc_hub_id,line.oncarriage_trans_mode,
		   NULL srv_prvdr_city,NULL srv_prvdr_city_id,NULL new_cost_type_code,NULL est_pod_date,
		   inv.message_id, --<<WAVE2 Requirement >>----
		   inv.tax_level , line.tax_code_qualifier ,line.material_tax_code,line.material_tax_percentage,inv.exchange_rate	,inv.local_currency	,
		   line.net_amount_include_tax,line.net_amount_in_local_currency	,NULL is_material_country,
		   --Phase II
		   sail_type_desc,sail_type_id,sail_type_check is_sailtype_avail,truck_invoice_identifier	,--RFC136
		   NULL error_message,
		   service_provider_code ,--CR98
           invoice_date, --RFC147
           inv_credit_note_indicator, --RFC 157
		   service_level, service_level_id,service_type, service_type_id,
           dest_railramp_port_code, dest_railramp_port_id --GLC260
	FROM   t_inb_inv_line_item_stg line,
		   t_inb_inv_stg inv
	WHERE  line.status = pkg_common_util.v_inb_inv_preprocess_start
		   and line.invoice_no = inv.invoice_no
		   AND line.carrier_forwarder_code = inv.carrier_forwarder_code
		   AND line.inv_version = inv.inv_version
		   AND inv.status =  pkg_common_util.v_inb_inv_preprocess_start
		   AND inv.message_id = line.message_id
		   )))
	WHERE TRIM(error_flag) =pkg_common_util.v_n_status;
    COMMIT;

	BEGIN
		IF cur_invoice_data%ISOPEN 	THEN
			CLOSE cur_invoice_data;
		END IF;

		OPEN cur_invoice_data;

		LOOP
			FETCH cur_invoice_data 	BULK COLLECT INTO tbl_cur_invoice_details LIMIT pkg_common_util.v_batch_size;

			EXIT WHEN tbl_cur_invoice_details.COUNT=0;

			BEGIN
				FORALL idx IN 1 .. tbl_cur_invoice_details.COUNT SAVE EXCEPTIONS
				UPDATE  t_inb_inv_line_item_stg
				SET 	cost_type_id	  = tbl_cur_invoice_details(idx).cost_type_id,
						fip_cost_type_code= tbl_cur_invoice_details(idx).fip_cost_type_cost,
						modification_date = SYSDATE,
						last_modified_by = pkg_common_util.v_procedure_name,
						cost_type_code   = tbl_cur_invoice_details (idx).new_cost_type_code,
						oncarriage_trans_mode = tbl_cur_invoice_details (idx).oncarriage_trans_mode
				WHERE   rowid = tbl_cur_invoice_details(idx).rowids
						AND invoice_no 		= 	tbl_cur_invoice_details (idx).invoice_no
						AND carrier_forwarder_code 	=  	tbl_cur_invoice_details (idx).carrier_forwarder_code
						AND inv_version =	tbl_cur_invoice_details (idx).inv_version
						AND cost_type_code = 	tbl_cur_invoice_details (idx).cost_type_code
						AND status 		=  pkg_common_util.v_inb_inv_preprocess_start
						AND message_id = tbl_cur_invoice_details(idx).message_id;
				COMMIT;
			EXCEPTION
				WHEN OTHERS THEN
				FOR ind IN 1 .. SQL%BULK_EXCEPTIONS.COUNT
				LOOP
					v_idx := SQL%BULK_EXCEPTIONS (ind).ERROR_INDEX;
					v_errno := SQL%BULK_EXCEPTIONS (ind).ERROR_CODE;
					v_err_msg := SQLERRM (-v_errno);
                            dbms_output.Put_line('Before LOG 44ER:' || v_err_msg);
					-- UPDATE status in invoice staging table to preprocessing error at invoice level
					UPDATE t_inb_inv_stg
					SET 	status 				= pkg_common_util.v_inb_inv_processing_err,
							modification_date 	= SYSDATE,
							last_modified_by 	= pkg_common_util.v_procedure_name
					WHERE   invoice_no 			= tbl_cur_invoice_details (v_idx).invoice_no
							AND carrier_forwarder_code 		= tbl_cur_invoice_details (v_idx).carrier_forwarder_code
							AND inv_version 	= tbl_cur_invoice_details (v_idx).inv_version
							AND status 		=  pkg_common_util.v_inb_inv_preprocess_start
							AND message_id = tbl_cur_invoice_details(v_idx).message_id;

					UPDATE t_inb_inv_line_item_stg
					SET 	status 				= pkg_common_util.v_inb_inv_processing_err,
							modification_date 	= SYSDATE,
							last_modified_by 	= pkg_common_util.v_procedure_name
					WHERE   invoice_no 			= tbl_cur_invoice_details (v_idx).invoice_no
							AND carrier_forwarder_code 		= tbl_cur_invoice_details (v_idx).carrier_forwarder_code
							--AND cost_type_id 	= ltrec_invoice (v_idx).cost_type_id
							AND inv_version 	= tbl_cur_invoice_details (v_idx).inv_version
							AND status 		=  pkg_common_util.v_inb_inv_preprocess_start
							AND message_id = tbl_cur_invoice_details(v_idx).message_id;

					UPDATE t_inb_inv_bl_stg
					SET 	status 				= pkg_common_util.v_inb_inv_processing_err,
							modification_date 	= SYSDATE,
							last_modified_by 	= pkg_common_util.v_procedure_name
					WHERE   invoice_no 			= tbl_cur_invoice_details (v_idx).invoice_no
							AND carrier_forwarder_code 		= tbl_cur_invoice_details (v_idx).carrier_forwarder_code
							AND inv_version 	= tbl_cur_invoice_details (v_idx).inv_version
							AND status 		=  pkg_common_util.v_inb_inv_preprocess_start
							AND message_id = tbl_cur_invoice_details(v_idx).message_id;
					--Phase II
					--Cost types Updation Error
					UPDATE t_inb_inv_so_stg
					SET 	status 				= pkg_common_util.v_inb_inv_processing_err,
							modification_date 	= SYSDATE,
							last_modified_by 	= pkg_common_util.v_procedure_name
					WHERE   invoice_no 			= tbl_cur_invoice_details (v_idx).invoice_no
							AND carrier_forwarder_code 		= tbl_cur_invoice_details (v_idx).carrier_forwarder_code
							AND inv_version 	= tbl_cur_invoice_details (v_idx).inv_version
							AND status 		=  pkg_common_util.v_inb_inv_preprocess_start
							AND message_id = tbl_cur_invoice_details(v_idx).message_id;

					UPDATE t_inb_inv_container_stg
					SET 	status 				= pkg_common_util.v_inb_inv_processing_err,
							modification_date 	= SYSDATE,
							last_modified_by 	= pkg_common_util.v_procedure_name
					WHERE   invoice_no 			= tbl_cur_invoice_details (v_idx).invoice_no
							AND carrier_forwarder_code 		= tbl_cur_invoice_details (v_idx).carrier_forwarder_code
							AND inv_version 	= tbl_cur_invoice_details (v_idx).inv_version
							AND status 		=  pkg_common_util.v_inb_inv_preprocess_start
							AND message_id  = tbl_cur_invoice_details(v_idx).message_id;

					--log record into t_fia_error_log table for the failure records
					pkg_common_util.pr_error_log
					(
						p_event_id        => v_event_id,
						p_invoice_no      => tbl_cur_invoice_details (v_idx).invoice_no,
						p_carrier_id      => tbl_cur_invoice_details (v_idx).carrier_id,
						p_error_type      => pkg_common_util.v_technical_error,
						p_error_process   => pkg_common_util.v_inb_err_process_inld,
						p_log_level       => pkg_common_util.v_error_5,
						p_log_message     => 'Problem During Cost type updation for invoice Line item Invoie No:'||
											 ltrec_invoice (v_idx).invoice_no||' Carrier Id:'||ltrec_invoice (v_idx).carrier_id||
											 'Inv Version :'||ltrec_invoice (v_idx).inv_version||' Message_id:'||ltrec_invoice (v_idx).message_id||' Error Message:'||v_err_msg											 ,
						p_created_by      => pkg_common_util.v_procedure_name
					);
				END LOOP;
				COMMIT;
			END;
		END LOOP;

		CLOSE cur_invoice_data;
	END;

	/*Updating error status for the entries failed to find id columns*/
	FOR fetchlineitemerrors_cur IN fetchlineitemerrors
	LOOP
		--UPDATE status in line item staging table to preprocessing error at line item level
		UPDATE 	t_inb_inv_line_item_stg
		SET		status = pkg_common_util.v_inb_inv_itemln_proc_err,
				modification_date = SYSDATE,
				last_modified_by = pkg_common_util.v_procedure_name
		WHERE   container_bl_no = fetchlineitemerrors_cur.container_bl_no
				AND invoice_no = fetchlineitemerrors_cur.invoice_no
				AND carrier_forwarder_code = fetchlineitemerrors_cur.carrier_forwarder_code
				AND inv_version = fetchlineitemerrors_cur.inv_version
				AND status = pkg_common_util.v_inb_inv_preprocess_start
				AND message_id = fetchlineitemerrors_cur.message_id;

         -- UPDATE status in Invoice staging table to preprocessing error at line item level
        UPDATE 	t_inb_inv_stg
        SET 	status = pkg_common_util.v_inb_inv_itemln_proc_err,
                modification_date = SYSDATE,
                last_modified_by = pkg_common_util.v_procedure_name,
				error_message=pkg_common_util.v_inb_missed_costtype_fields||'<As per FIP UI>-<As per EDI File>'||
												   CASE WHEN fetchlineitemerrors_cur.carrier_id   IS NULL THEN '<Carrier:'||fetchlineitemerrors_cur.carrier_forwarder_code||'> -<B311>' END||
												   CASE WHEN fetchlineitemerrors_cur.currency_id  IS NULL THEN '<Currency:'||fetchlineitemerrors_cur.currency||'> -<C301>' END||
												   CASE WHEN fetchlineitemerrors_cur.cost_type_id IS NULL THEN '<Cost type:'||fetchlineitemerrors_cur.cost_type_code||'> -<N7-L112 For container L0-L112 For BL>' END
        WHERE   invoice_no = fetchlineitemerrors_cur.invoice_no
                AND carrier_forwarder_code = fetchlineitemerrors_cur.carrier_forwarder_code
                AND inv_version = fetchlineitemerrors_cur.inv_version
				AND status = pkg_common_util.v_inb_inv_preprocess_start
				AND message_id = fetchlineitemerrors_cur.message_id;

		lv_updated_cnt:=SQL%ROWCOUNT;

		IF lv_updated_cnt>0 THEN
			--154 Cost type code is missed cases
			--//6.10.1 Send notification to Carriers
			IF pkg_common_util.v_inb_inv_itemln_proc_err  MEMBER OF lt_error_code_val THEN
				sp_notification_rec_insertion
				(
					pi_invoice_no				=> fetchlineitemerrors_cur.invoice_no,
					pi_carrier_id				=> fn_get_carrier_id_by_code(fetchlineitemerrors_cur.carrier_forwarder_code),
					pi_notification_category	=> pkg_common_util.v_inb_inv_loading_error_cat,
					pi_notification_reason		=> pkg_common_util.v_inb_missed_costtype_fields||'<As per FIP UI>-<As per EDI File>'||
												   CASE WHEN fetchlineitemerrors_cur.carrier_id   IS NULL THEN '<Carrier> -<B311>' END||
												   CASE WHEN fetchlineitemerrors_cur.currency_id  IS NULL THEN '<Currency> -<C301>' END||
												   CASE WHEN fetchlineitemerrors_cur.cost_type_id IS NULL THEN '<Cost type> -<N7-L112 For container L0-L112 For BL>' END,
					pi_market_user_id			=> fn_get_carrier_assigned_roleid(fn_get_carrier_id_by_code(fetchlineitemerrors_cur.carrier_forwarder_code)),
					pi_final_dest_ctry			=> fn_get_country_name_code(fetchlineitemerrors_cur.message_id,'M')
				);
			END IF;
		END IF;

		UPDATE	t_inb_inv_container_stg
		SET 	status = pkg_common_util.v_inb_inv_itemln_proc_err,
				modification_date = SYSDATE,
				last_modified_by = pkg_common_util.v_procedure_name
		WHERE   invoice_no = fetchlineitemerrors_cur.invoice_no
				AND carrier_forwarder_code = fetchlineitemerrors_cur.carrier_forwarder_code
				AND inv_version = fetchlineitemerrors_cur.inv_version
				AND status = pkg_common_util.v_inb_inv_preprocess_start
				AND message_id = fetchlineitemerrors_cur.message_id;

		UPDATE 	t_inb_inv_bl_stg
		SET 	status = pkg_common_util.v_inb_inv_itemln_proc_err,
				modification_date = SYSDATE,
				last_modified_by = pkg_common_util.v_procedure_name
		WHERE   invoice_no = fetchlineitemerrors_cur.invoice_no
				AND carrier_forwarder_code = fetchlineitemerrors_cur.carrier_forwarder_code
				AND inv_version = fetchlineitemerrors_cur.inv_version
				AND status = pkg_common_util.v_inb_inv_preprocess_start
				AND message_id = fetchlineitemerrors_cur.message_id				;
		--Phase II
		--Cost type code missing
		UPDATE 	t_inb_inv_so_stg
		SET 	status = pkg_common_util.v_inb_inv_itemln_proc_err,
				modification_date = SYSDATE,
				last_modified_by = pkg_common_util.v_procedure_name
		WHERE   invoice_no = fetchlineitemerrors_cur.invoice_no
				AND carrier_forwarder_code = fetchlineitemerrors_cur.carrier_forwarder_code
				AND inv_version = fetchlineitemerrors_cur.inv_version
				AND status = pkg_common_util.v_inb_inv_preprocess_start
				AND message_id = fetchlineitemerrors_cur.message_id				;

         --log record into t_fia_error_log table for the failure records
         pkg_common_util.pr_error_log (
            p_event_id        => v_event_id,
            p_invoice_no      => fetchlineitemerrors_cur.invoice_no,
            p_misc1           => fetchlineitemerrors_cur.carrier_forwarder_code,
            p_error_type      => pkg_common_util.v_technical_error,
            p_error_process   => pkg_common_util.v_inb_err_process_inld,
            p_log_level       => pkg_common_util.v_error_5,
            p_log_message     =>    'Mapping not found at Line Item Level for this container bl:'
                                 || fetchlineitemerrors_cur.container_bl_no||' Inv Version:'||fetchlineitemerrors_cur.inv_version||' Message id:'||fetchlineitemerrors_cur.message_id,
            p_created_by      => pkg_common_util.v_procedure_name);

		COMMIT;
     END LOOP;
    COMMIT;

	--<<WAVE2 Requirement >>----
	--BRAZIL Country invoice checking.....
	--For China , exchange value should not be empty
	--For Brazil, exchange value, cost types of 13 and New cost type IOF should present
	FOR fetchlineitemerrors_cur IN cur_br_invoice_check
	LOOP
		lv_br_check:=CASE WHEN /*(fetchlineitemerrors_cur.final_dest_ctry_id= pkg_common_util.g_china_cntry_id
		                       AND fetchlineitemerrors_cur.exchange_rate IS NULL ) OR*/
							   (fetchlineitemerrors_cur.final_dest_ctry_id= pkg_common_util.g_brazil_cntry_id
		                        AND (fetchlineitemerrors_cur.exchange_rate IS NULL OR fetchlineitemerrors_cur.of_iof_costtypes_count<>2 )) THEN 'NO' ELSE NULL END;
		IF lv_br_check IS NOT NULL THEN
			--UPDATE status in line item staging table to preprocessing error at line item level
			UPDATE 	t_inb_inv_line_item_stg
			SET		status = pkg_common_util.v_inb_inv_itemln_proc_err,
					modification_date = SYSDATE,
					last_modified_by = pkg_common_util.v_procedure_name
			WHERE   invoice_no = fetchlineitemerrors_cur.invoice_no
					AND carrier_forwarder_code = fetchlineitemerrors_cur.carrier_forwarder_code
					AND inv_version = fetchlineitemerrors_cur.inv_version
					AND status = pkg_common_util.v_inb_inv_preprocess_start
					AND message_id = fetchlineitemerrors_cur.message_id;

			-- UPDATE status in Invoice staging table to preprocessing error at line item level
			UPDATE 	t_inb_inv_stg
			SET 	status = pkg_common_util.v_inb_inv_itemln_proc_err,
					modification_date = SYSDATE,
					last_modified_by = pkg_common_util.v_procedure_name,
					 --To remove th exchange rate check for china 
					/*error_message	= CASE WHEN fetchlineitemerrors_cur.final_dest_ctry_id= pkg_common_util.g_china_cntry_id  THEN
					                                   '<China country should have exchange rate>--<C3-02>'
					                                   ELSE '<For Brazil Country should have exchange rate and Cost types OF and IOF Charges>--<C3-02 > <N7-L112 For container L0-L112 For BL> ' END*/
                    error_message	= CASE WHEN fetchlineitemerrors_cur.final_dest_ctry_id= pkg_common_util.g_brazil_cntry_id  THEN
					                                    '<For Brazil Country should have exchange rate and Cost types OF and IOF Charges>--<C3-02 > <N7-L112 For container L0-L112 For BL> ' END
			WHERE   invoice_no = fetchlineitemerrors_cur.invoice_no
					AND carrier_forwarder_code = fetchlineitemerrors_cur.carrier_forwarder_code
					AND inv_version = fetchlineitemerrors_cur.inv_version
					AND status = pkg_common_util.v_inb_inv_preprocess_start
					AND message_id = fetchlineitemerrors_cur.message_id;

			--154 Cost type code is missed cases
			--//6.10.1 Send notification to Carriers
			IF pkg_common_util.v_inb_inv_itemln_proc_err  MEMBER OF lt_error_code_val THEN
				sp_notification_rec_insertion
				(
					pi_invoice_no				=> fetchlineitemerrors_cur.invoice_no,
					pi_carrier_id				=> fn_get_carrier_id_by_code(fetchlineitemerrors_cur.carrier_forwarder_code),
					pi_notification_category	=> pkg_common_util.v_inb_inv_loading_error_cat,
					pi_notification_reason		=> CASE WHEN fetchlineitemerrors_cur.final_dest_ctry_id= pkg_common_util.g_china_cntry_id  THEN
					                                   'China country should have exchange rate'
					                                   ELSE 'For Brazil Country should have exchange rate and Cost types OF and IOF Charges' END ,
					pi_market_user_id			=> fn_get_carrier_assigned_roleid(fn_get_carrier_id_by_code(fetchlineitemerrors_cur.carrier_forwarder_code)),
					pi_final_dest_ctry			=> fn_get_country_name_code(fetchlineitemerrors_cur.final_dest_ctry_id)
				);
			END IF;

			UPDATE	t_inb_inv_container_stg
			SET 	status = pkg_common_util.v_inb_inv_itemln_proc_err,
					modification_date = SYSDATE,
					last_modified_by = pkg_common_util.v_procedure_name
			WHERE   invoice_no = fetchlineitemerrors_cur.invoice_no
					AND carrier_forwarder_code = fetchlineitemerrors_cur.carrier_forwarder_code
					AND inv_version = fetchlineitemerrors_cur.inv_version
					AND status = pkg_common_util.v_inb_inv_preprocess_start
					AND message_id = fetchlineitemerrors_cur.message_id;

			UPDATE 	t_inb_inv_bl_stg
			SET 	status = pkg_common_util.v_inb_inv_itemln_proc_err,
					modification_date = SYSDATE,
					last_modified_by = pkg_common_util.v_procedure_name
			WHERE   invoice_no = fetchlineitemerrors_cur.invoice_no
					AND carrier_forwarder_code = fetchlineitemerrors_cur.carrier_forwarder_code
					AND inv_version = fetchlineitemerrors_cur.inv_version
					AND status = pkg_common_util.v_inb_inv_preprocess_start
					AND message_id = fetchlineitemerrors_cur.message_id				;
			--Phase II
			--Wave 2 Requirement
			UPDATE 	t_inb_inv_so_stg
			SET 	status = pkg_common_util.v_inb_inv_itemln_proc_err,
					modification_date = SYSDATE,
					last_modified_by = pkg_common_util.v_procedure_name
			WHERE   invoice_no = fetchlineitemerrors_cur.invoice_no
					AND carrier_forwarder_code = fetchlineitemerrors_cur.carrier_forwarder_code
					AND inv_version = fetchlineitemerrors_cur.inv_version
					AND status = pkg_common_util.v_inb_inv_preprocess_start
					AND message_id = fetchlineitemerrors_cur.message_id				;

			 --log record into t_fia_error_log table for the failure records
			 pkg_common_util.pr_error_log (
				p_event_id        => v_event_id,
				p_invoice_no      => fetchlineitemerrors_cur.invoice_no,
				p_misc1           => fetchlineitemerrors_cur.carrier_forwarder_code,
				p_error_type      => pkg_common_util.v_technical_error,
				p_error_process   => pkg_common_util.v_inb_err_process_inld,
				p_log_level       => pkg_common_util.v_error_5,
				p_log_message     =>  CASE WHEN fetchlineitemerrors_cur.final_dest_ctry_id= pkg_common_util.g_china_cntry_id  THEN
					                                   'China country should have exchange rate'
					                                   ELSE 'For Brazil Country should have exchange rate and Cost types OF and IOF Charges' END,
				p_created_by      => pkg_common_util.v_procedure_name);

			COMMIT;
		ELSE
			UPDATE 	t_inb_inv_line_item_stg
			SET		invoiced_cost = net_amount_in_local_currency,
					modification_date = SYSDATE,
					last_modified_by = pkg_common_util.v_procedure_name
			WHERE   invoice_no = fetchlineitemerrors_cur.invoice_no
					AND carrier_forwarder_code = fetchlineitemerrors_cur.carrier_forwarder_code
					AND inv_version = fetchlineitemerrors_cur.inv_version
					AND status = pkg_common_util.v_inb_inv_preprocess_start
					AND message_id = fetchlineitemerrors_cur.message_id
					AND invoiced_cost IS NULL;
		END IF;

     END LOOP;


     /* ------------------------------ Mark BL Number and Cost Type Check flag ----------------------------------- */
	 --//6.10.2 Auto approval of credit notes
	 --Need to check
	/*Start PRB0047704 -- removed the logic of finding invoices for 'Disputed' scenario*/
	/*BEGIN
		IF checkblcostypeavailable%ISOPEN 	THEN
			CLOSE checkblcostypeavailable;
		END IF;

		OPEN checkblcostypeavailable;

		LOOP
			FETCH checkblcostypeavailable BULK COLLECT INTO v_checkblcostypeavailable LIMIT pkg_common_util.v_batch_size;

			EXIT WHEN v_checkblcostypeavailable.COUNT = 0;

			BEGIN
				FORALL idx IN 1 .. v_checkblcostypeavailable.COUNT
				UPDATE 	t_inb_inv_line_item_stg
				SET 	bl_no_costtype_check = pkg_common_util.v_y_status, -- mark as Y if BL number , Cost type is already invoiced and > split ratio tolerance
						modification_date = SYSDATE,
						last_modified_by = pkg_common_util.v_procedure_name
				WHERE   rowid = v_checkblcostypeavailable (idx).rowids
						AND invoice_no 		= 	v_checkblcostypeavailable (idx).invoice_no
						AND carrier_id 	=  	v_checkblcostypeavailable (idx).carrier_id
						AND inv_version =	v_checkblcostypeavailable (idx).inv_version
						AND container_bl_no = v_checkblcostypeavailable (idx).container_bl_no
						AND cost_type_id = 	v_checkblcostypeavailable (idx).cost_type_id
						AND status 		=  pkg_common_util.v_inb_inv_preprocess_start
						AND message_id 	= v_checkblcostypeavailable (idx).message_id
						AND fn_dispute_checking(v_checkblcostypeavailable (idx).container_bl_no,v_checkblcostypeavailable (idx).cost_type_id,'B')>0	;

				COMMIT;
				EXCEPTION
					WHEN OTHERS THEN
					FOR ind IN 1 .. SQL%BULK_EXCEPTIONS.COUNT
					LOOP
						v_idx := SQL%BULK_EXCEPTIONS (ind).ERROR_INDEX;
						v_errno := SQL%BULK_EXCEPTIONS (ind).ERROR_CODE;
						v_err_msg := SQLERRM (-v_errno);

						-- UPDATE status in invoice staging table to preprocessing error at invoice level
						UPDATE t_inb_inv_stg
						SET 	status 				= pkg_common_util.v_inb_inv_bl_proc_err,
								modification_date 	= SYSDATE,
								last_modified_by 	= pkg_common_util.v_procedure_name
						WHERE   invoice_no 			= v_checkblcostypeavailable (v_idx).invoice_no
								AND carrier_id 		= v_checkblcostypeavailable (v_idx).carrier_id
								AND inv_version 	= v_checkblcostypeavailable (v_idx).inv_version
								AND message_id 		= v_checkblcostypeavailable (v_idx).message_id;

						UPDATE t_inb_inv_bl_stg
						SET status 				= pkg_common_util.v_inb_inv_bl_proc_err,
							modification_date 	= SYSDATE,
							last_modified_by 	= pkg_common_util.v_procedure_name
						WHERE 	invoice_no 					= v_checkblcostypeavailable(v_idx).invoice_no
								AND carrier_id 				= v_checkblcostypeavailable(v_idx).carrier_id
								AND inv_version 			= v_checkblcostypeavailable(v_idx).inv_version
								AND status 					= pkg_common_util.v_inb_inv_preprocess_start
								AND message_id 		= v_checkblcostypeavailable (v_idx).message_id;

						UPDATE t_inb_inv_container_stg
						SET status 				= pkg_common_util.v_inb_inv_bl_proc_err,
							modification_date 	= SYSDATE,
							last_modified_by 	= 	pkg_common_util.v_procedure_name
						WHERE
							invoice_no 					= v_checkblcostypeavailable (v_idx).invoice_no
							AND carrier_id 				= v_checkblcostypeavailable(v_idx).carrier_id
							AND inv_version 			= v_checkblcostypeavailable (v_idx).inv_version
							AND status 					= pkg_common_util.v_inb_inv_preprocess_start
							AND message_id 		= v_checkblcostypeavailable (v_idx).message_id;

						UPDATE t_inb_inv_line_item_stg
						SET 	status 				= pkg_common_util.v_inb_inv_bl_proc_err,
								modification_date 	= SYSDATE,
								last_modified_by 	= pkg_common_util.v_procedure_name
						WHERE   invoice_no 			= v_checkblcostypeavailable (v_idx).invoice_no
								AND carrier_id 		= v_checkblcostypeavailable (v_idx).carrier_id
								AND container_bl_no = v_checkblcostypeavailable (v_idx).container_bl_no
								AND cost_type_id 	= v_checkblcostypeavailable (v_idx).cost_type_id
								AND inv_version 	= v_checkblcostypeavailable (v_idx).inv_version
								AND message_id 		= v_checkblcostypeavailable (v_idx).message_id;

						--log record into t_fia_error_log table for the failure records
						pkg_common_util.pr_error_log
						(
							p_event_id        => v_event_id,
							p_invoice_no      => v_checkblcostypeavailable (v_idx).invoice_no,
							p_carrier_id      => v_checkblcostypeavailable (v_idx).carrier_id,
							p_error_type      => pkg_common_util.v_technical_error,
							p_error_process   => pkg_common_util.v_inb_err_process_inld,
							p_log_level       => pkg_common_util.v_error_5,
							p_log_message     => 'Problem During Bl No Checking For Invoice Line Item Invoice No:'||
												   v_checkblcostypeavailable (v_idx).invoice_no||' Carrier id:'||v_checkblcostypeavailable (v_idx).carrier_id
												   ||' Inv Version:'||v_checkblcostypeavailable (v_idx).inv_version||' Message id:'||v_checkblcostypeavailable (v_idx).message_id||' Error Message:'||v_err_msg,
							p_created_by      => pkg_common_util.v_procedure_name
						);
					END LOOP;
			END;
		END LOOP;
	COMMIT;
	CLOSE checkblcostypeavailable;
	END;

	--Phase II
    --So Cost type Check
	BEGIN
		IF checksocostypeavailable%ISOPEN 	THEN
			CLOSE checksocostypeavailable;
		END IF;

		OPEN checksocostypeavailable;

		LOOP
			FETCH checksocostypeavailable BULK COLLECT INTO v_checksocostypeavailable LIMIT pkg_common_util.v_batch_size;

			EXIT WHEN v_checksocostypeavailable.COUNT = 0;

			BEGIN
				FORALL idx IN 1 .. v_checksocostypeavailable.COUNT
				UPDATE 	t_inb_inv_line_item_stg
				SET 	so_no_costtype_check = pkg_common_util.v_y_status, -- mark as Y if SO number , Cost type is already invoiced
						modification_date = SYSDATE,
						last_modified_by = pkg_common_util.v_procedure_name
				WHERE   rowid = v_checksocostypeavailable (idx).rowids
						AND invoice_no 		= 	v_checksocostypeavailable (idx).invoice_no
						AND carrier_id 	=  	v_checksocostypeavailable (idx).carrier_id
						AND inv_version =	v_checksocostypeavailable (idx).inv_version
						AND container_bl_no = v_checksocostypeavailable (idx).container_bl_no
						AND cost_type_id = 	v_checksocostypeavailable (idx).cost_type_id
						AND status 		=  pkg_common_util.v_inb_inv_preprocess_start
						AND message_id 	= v_checksocostypeavailable (idx).message_id;
						--Phase II
						--AND fn_dispute_checking(v_checkblcostypeavailable (idx).container_bl_no,v_checkblcostypeavailable (idx).cost_type_id,'B')>0	;

				COMMIT;
				EXCEPTION
					WHEN OTHERS THEN
					FOR ind IN 1 .. SQL%BULK_EXCEPTIONS.COUNT
					LOOP
						v_idx := SQL%BULK_EXCEPTIONS (ind).ERROR_INDEX;
						v_errno := SQL%BULK_EXCEPTIONS (ind).ERROR_CODE;
						v_err_msg := SQLERRM (-v_errno);

						-- UPDATE status in invoice staging table to preprocessing error at invoice level
						UPDATE t_inb_inv_stg
						SET 	status 				= pkg_common_util.v_inb_inv_bl_proc_err,
								modification_date 	= SYSDATE,
								last_modified_by 	= pkg_common_util.v_procedure_name
						WHERE   invoice_no 			= v_checksocostypeavailable (v_idx).invoice_no
								AND carrier_id 		= v_checksocostypeavailable (v_idx).carrier_id
								AND inv_version 	= v_checksocostypeavailable (v_idx).inv_version
								AND message_id 		= v_checksocostypeavailable (v_idx).message_id;

						UPDATE t_inb_inv_bl_stg
						SET status 				= pkg_common_util.v_inb_inv_bl_proc_err,
							modification_date 	= SYSDATE,
							last_modified_by 	= pkg_common_util.v_procedure_name
						WHERE 	invoice_no 					= v_checksocostypeavailable(v_idx).invoice_no
								AND carrier_id 				= v_checksocostypeavailable(v_idx).carrier_id
								AND inv_version 			= v_checksocostypeavailable(v_idx).inv_version
								AND status 					= pkg_common_util.v_inb_inv_preprocess_start
								AND message_id 		= v_checksocostypeavailable (v_idx).message_id;

						UPDATE t_inb_inv_so_stg
						SET status 				= pkg_common_util.v_inb_inv_bl_proc_err,
							modification_date 	= SYSDATE,
							last_modified_by 	= pkg_common_util.v_procedure_name
						WHERE 	invoice_no 					= v_checksocostypeavailable(v_idx).invoice_no
								AND carrier_id 				= v_checksocostypeavailable(v_idx).carrier_id
								AND inv_version 			= v_checksocostypeavailable(v_idx).inv_version
								AND status 					= pkg_common_util.v_inb_inv_preprocess_start
								AND message_id 		= v_checksocostypeavailable (v_idx).message_id;

						UPDATE t_inb_inv_container_stg
						SET status 				= pkg_common_util.v_inb_inv_bl_proc_err,
							modification_date 	= SYSDATE,
							last_modified_by 	= 	pkg_common_util.v_procedure_name
						WHERE
							invoice_no 					= v_checksocostypeavailable (v_idx).invoice_no
							AND carrier_id 				= v_checksocostypeavailable(v_idx).carrier_id
							AND inv_version 			= v_checksocostypeavailable (v_idx).inv_version
							AND status 					= pkg_common_util.v_inb_inv_preprocess_start
							AND message_id 		= v_checksocostypeavailable (v_idx).message_id;

						UPDATE t_inb_inv_line_item_stg
						SET 	status 				= pkg_common_util.v_inb_inv_bl_proc_err,
								modification_date 	= SYSDATE,
								last_modified_by 	= pkg_common_util.v_procedure_name
						WHERE   invoice_no 			= v_checksocostypeavailable (v_idx).invoice_no
								AND carrier_id 		= v_checksocostypeavailable (v_idx).carrier_id
								AND container_bl_no = v_checksocostypeavailable (v_idx).container_bl_no
								AND cost_type_id 	= v_checksocostypeavailable (v_idx).cost_type_id
								AND inv_version 	= v_checksocostypeavailable (v_idx).inv_version
								AND message_id 		= v_checksocostypeavailable (v_idx).message_id;

						--log record into t_fia_error_log table for the failure records
						pkg_common_util.pr_error_log
						(
							p_event_id        => v_event_id,
							p_invoice_no      => v_checkblcostypeavailable (v_idx).invoice_no,
							p_carrier_id      => v_checkblcostypeavailable (v_idx).carrier_id,
							p_error_type      => pkg_common_util.v_technical_error,
							p_error_process   => pkg_common_util.v_inb_err_process_inld,
							p_log_level       => pkg_common_util.v_error_5,
							p_log_message     => 'Problem During SO No Checking For Invoice Line Item Invoice No:'||
												   v_checkblcostypeavailable (v_idx).invoice_no||' Carrier id:'||v_checkblcostypeavailable (v_idx).carrier_id
												   ||' Inv Version:'||v_checkblcostypeavailable (v_idx).inv_version||' Message id:'||v_checkblcostypeavailable (v_idx).message_id||' Error Message:'||v_err_msg,
							p_created_by      => pkg_common_util.v_procedure_name
						);
					END LOOP;
			END;
		END LOOP;
	COMMIT;
	CLOSE checksocostypeavailable;
	END;*/
	/*End PRB0047704*/

	--Duplicate Cost types exist per container/bl and make it as one cost type per container/BL
	BEGIN
		IF cur_duplicate_cost_types%ISOPEN 	THEN
			CLOSE cur_duplicate_cost_types;
		END IF;

		OPEN cur_duplicate_cost_types;

		LOOP
			FETCH cur_duplicate_cost_types BULK COLLECT INTO tbl_cur_duplicate_costs1 LIMIT 40000;

			EXIT WHEN tbl_cur_duplicate_costs1.COUNT = 0;

			BEGIN
				FORALL idx IN 1 .. tbl_cur_duplicate_costs1.COUNT SAVE EXCEPTIONS
				-- update line item table with cost split
				UPDATE	t_inb_inv_line_item_stg
				SET		status 			= CASE WHEN tbl_cur_duplicate_costs1(idx).duplicate_cost_type=pkg_common_util.v_y_status THEN
										   pkg_common_util.v_inb_inv_stg_duplicate_load ELSE status	END,
						invoiced_cost 	= CASE WHEN  tbl_cur_duplicate_costs1(idx).duplicate_cost_type=pkg_common_util.v_n_status THEN
													 tbl_cur_duplicate_costs1(idx).invoiced_cost ELSE invoiced_cost END,
						modification_date = SYSDATE,
						last_modified_by = pkg_common_util.v_procedure_name
				WHERE   rowid = tbl_cur_duplicate_costs1 (idx).rowids
						AND status = pkg_common_util.v_inb_inv_preprocess_start;

			COMMIT;
			EXCEPTION
				WHEN OTHERS THEN
					FOR ind IN 1 .. SQL%BULK_EXCEPTIONS.COUNT
					LOOP
						v_idx := SQL%BULK_EXCEPTIONS (ind).ERROR_INDEX;
						v_errno := SQL%BULK_EXCEPTIONS (ind).ERROR_CODE;
						v_err_msg := SQLERRM (-v_errno);
                            dbms_output.Put_line('Before LOG 55ER:' || v_err_msg);
						-- UPDATE status in invoice staging table to preprocessing error at invoice level
						UPDATE 	t_inb_inv_stg
						SET 	status 				= pkg_common_util.v_inb_inv_processing_err,
								modification_date 	= SYSDATE,
								last_modified_by 	= pkg_common_util.v_procedure_name
						WHERE  	invoice_no 		= tbl_cur_duplicate_costs1 (v_idx).invoice_no
								AND carrier_id   = tbl_cur_duplicate_costs1 (v_idx).carrier_id
								AND inv_version  = tbl_cur_duplicate_costs1 (v_idx).inv_version
								AND message_id   = tbl_cur_duplicate_costs1 (v_idx).message_id;

						UPDATE	t_inb_inv_container_stg
						SET		status = pkg_common_util.v_inb_inv_processing_err,
								modification_date = SYSDATE,
								last_modified_by  = pkg_common_util.v_procedure_name
						WHERE  invoice_no     = tbl_cur_duplicate_costs1 (v_idx).invoice_no
							   AND carrier_id = tbl_cur_duplicate_costs1 (v_idx).carrier_id
							   AND inv_version = tbl_cur_duplicate_costs1 (v_idx).inv_version
							   AND message_id   = tbl_cur_duplicate_costs1 (v_idx).message_id;

						UPDATE	t_inb_inv_bl_stg
						SET		status = pkg_common_util.v_inb_inv_processing_err,
								modification_date = SYSDATE,
								last_modified_by  = pkg_common_util.v_procedure_name
						WHERE  	invoice_no     = tbl_cur_duplicate_costs1 (v_idx).invoice_no
								AND carrier_id = tbl_cur_duplicate_costs1 (v_idx).carrier_id
								AND inv_version = tbl_cur_duplicate_costs1 (v_idx).inv_version
								AND message_id   = tbl_cur_duplicate_costs1 (v_idx).message_id;

						--Phase II
						--Error Updation
						UPDATE	t_inb_inv_so_stg
						SET		status = pkg_common_util.v_inb_inv_processing_err,
								modification_date = SYSDATE,
								last_modified_by  = pkg_common_util.v_procedure_name
						WHERE  	invoice_no     = tbl_cur_duplicate_costs1 (v_idx).invoice_no
								AND carrier_id = tbl_cur_duplicate_costs1 (v_idx).carrier_id
								AND inv_version = tbl_cur_duplicate_costs1 (v_idx).inv_version
								AND message_id   = tbl_cur_duplicate_costs1 (v_idx).message_id;

						UPDATE	t_inb_inv_line_item_stg
						SET		status = pkg_common_util.v_inb_inv_processing_err,
								modification_date = SYSDATE,
								last_modified_by  = pkg_common_util.v_procedure_name
						WHERE  	invoice_no     = tbl_cur_duplicate_costs1 (v_idx).invoice_no
								AND carrier_id = tbl_cur_duplicate_costs1 (v_idx).carrier_id
								AND inv_version = tbl_cur_duplicate_costs1 (v_idx).inv_version
								AND message_id   = tbl_cur_duplicate_costs1 (v_idx).message_id;

						--log record into t_fia_error_log table for the failure records
						pkg_common_util.pr_error_log
						(
							p_event_id        => v_event_id,
							p_invoice_no      => tbl_cur_duplicate_costs1 (v_idx).invoice_no,
							p_carrier_id      => tbl_cur_duplicate_costs1 (v_idx).carrier_id,
							p_error_type      => pkg_common_util.v_technical_error,
							p_error_process   => pkg_common_util.v_inb_err_process_inld,
							p_log_level       => pkg_common_util.v_error_5,
							p_log_message     => 'Problem During Duplicate Cost typess for this invoice:'||tbl_cur_duplicate_costs1 (v_idx).invoice_no
												 ||' Carrier Id:'||tbl_cur_duplicate_costs1 (v_idx).carrier_id||' Inv Version:'||tbl_cur_duplicate_costs1 (v_idx).inv_version
												 ||' Message id:'||tbl_cur_duplicate_costs1 (v_idx).message_id||' Error Message:'||v_err_msg,
							p_created_by      => pkg_common_util.v_procedure_name
						);
					END LOOP;
				END;
		END LOOP;
	COMMIT;
		CLOSE cur_duplicate_cost_types;
	END;

    /*---------------------------------Populate MBL details and split cost for other BLs----------------------------------------------*/
	BEGIN
		IF fetchmbldetails%ISOPEN 	THEN
			CLOSE fetchmbldetails;
		END IF;

		OPEN fetchmbldetails;

		LOOP
			FETCH fetchmbldetails BULK COLLECT INTO v_fetchmbldetails LIMIT pkg_common_util.v_batch_size;

			EXIT WHEN v_fetchmbldetails.COUNT = 0;

			BEGIN
				FORALL idx IN 1 .. v_fetchmbldetails.COUNT SAVE EXCEPTIONS
				-- update line item table with cost split
				UPDATE	t_inb_inv_line_item_stg
				SET		split_ratio 	= v_fetchmbldetails (idx).split_ratio,
						rate 			= v_fetchmbldetails (idx).rate,
						rate_qualifier  = v_fetchmbldetails (idx).rate_qualifier,
						qty 			= v_fetchmbldetails (idx).qty/v_fetchmbldetails (idx).bl_count,
						invoiced_cost 	= v_fetchmbldetails (idx).invoiced_cost/ v_fetchmbldetails (idx).bl_count,
						modification_date = SYSDATE,
						last_modified_by = pkg_common_util.v_procedure_name
				WHERE   rowid = v_fetchmbldetails (idx).rowids
						AND invoice_no = v_fetchmbldetails (idx).invoice_no
						AND carrier_id = v_fetchmbldetails (idx).carrier_id
						AND inv_version = v_fetchmbldetails (idx).inv_version
						AND container_bl_identifier = pkg_common_util.v_bl_indicator
						AND message_id = v_fetchmbldetails (idx).message_id
						AND status = v_fetchmbldetails (idx).status;

			COMMIT;
			EXCEPTION
				WHEN OTHERS THEN
					FOR ind IN 1 .. SQL%BULK_EXCEPTIONS.COUNT
					LOOP
						v_idx := SQL%BULK_EXCEPTIONS (ind).ERROR_INDEX;
						v_errno := SQL%BULK_EXCEPTIONS (ind).ERROR_CODE;
						v_err_msg := SQLERRM (-v_errno);
                            dbms_output.Put_line('Before LOG 66ER:' || v_err_msg);
						-- UPDATE status in invoice staging table to preprocessing error at invoice level
						UPDATE 	t_inb_inv_stg
						SET 	status 				= pkg_common_util.v_inb_inv_processing_err,
								modification_date 	= SYSDATE,
								last_modified_by 	= pkg_common_util.v_procedure_name
						WHERE  invoice_no 		= v_fetchmbldetails (v_idx).invoice_no
							   AND carrier_id   = v_fetchmbldetails (v_idx).carrier_id
							   AND inv_version  = v_fetchmbldetails (v_idx).inv_version
							   AND message_id 	= v_fetchmbldetails (v_idx).message_id;

						UPDATE	t_inb_inv_container_stg
						SET		status = pkg_common_util.v_inb_inv_processing_err,
								modification_date = SYSDATE,
								last_modified_by  = pkg_common_util.v_procedure_name
						WHERE  	invoice_no     = v_fetchmbldetails (v_idx).invoice_no
								AND carrier_id = v_fetchmbldetails (v_idx).carrier_id
								AND inv_version = v_fetchmbldetails (v_idx).inv_version
								AND message_id 	= v_fetchmbldetails (v_idx).message_id;

						UPDATE	t_inb_inv_bl_stg
						SET		status = pkg_common_util.v_inb_inv_processing_err,
								modification_date = SYSDATE,
								last_modified_by  = pkg_common_util.v_procedure_name
						WHERE  	invoice_no     = v_fetchmbldetails (v_idx).invoice_no
								AND carrier_id = v_fetchmbldetails (v_idx).carrier_id
								AND inv_version = v_fetchmbldetails (v_idx).inv_version
								AND message_id 	= v_fetchmbldetails (v_idx).message_id;
						--Phase II
						UPDATE	t_inb_inv_so_stg
						SET		status = pkg_common_util.v_inb_inv_processing_err,
								modification_date = SYSDATE,
								last_modified_by  = pkg_common_util.v_procedure_name
						WHERE  	invoice_no     = v_fetchmbldetails (v_idx).invoice_no
								AND carrier_id = v_fetchmbldetails (v_idx).carrier_id
								AND inv_version = v_fetchmbldetails (v_idx).inv_version
								AND message_id 	= v_fetchmbldetails (v_idx).message_id;

						UPDATE	t_inb_inv_line_item_stg
						SET		status = pkg_common_util.v_inb_inv_processing_err,
								modification_date = SYSDATE,
								last_modified_by  = pkg_common_util.v_procedure_name
						WHERE  	invoice_no     = v_fetchmbldetails (v_idx).invoice_no
								AND carrier_id = v_fetchmbldetails (v_idx).carrier_id
								AND inv_version = v_fetchmbldetails (v_idx).inv_version
								AND message_id 	= v_fetchmbldetails (v_idx).message_id;

						--log record into t_fia_error_log table for the failure records
						pkg_common_util.pr_error_log
						(
							p_event_id        => v_event_id,
							p_invoice_no      => v_fetchmbldetails (v_idx).invoice_no,
							p_carrier_id      => v_fetchmbldetails (v_idx).carrier_id,
							p_error_type      => pkg_common_util.v_technical_error,
							p_error_process   => pkg_common_util.v_inb_err_process_inld,
							p_log_level       => pkg_common_util.v_error_5,
							p_log_message     => 'Problem During Split Ratio Process for this invoice:'||v_fetchmbldetails (v_idx).invoice_no
												 ||' Carrier Id:'||v_fetchmbldetails (v_idx).carrier_id||' Inv Version:'||v_fetchmbldetails (v_idx).inv_version
												 ||' Message id:'||v_fetchmbldetails (v_idx).message_id||' Error Message:'||v_err_msg,
							p_created_by      => pkg_common_util.v_procedure_name
						);
					END LOOP;
			END;
		END LOOP;
	COMMIT;
		CLOSE fetchmbldetails;
	END;

	--Need to check
	 FOR loop_invoice_def IN cur_inv_cont_bl_line_item_diff -- 158
    LOOP
        UPDATE     t_inb_inv_stg
        SET        status                 = pkg_common_util.v_inb_inv_cont_bl_lineitem_err,
                modification_date     = SYSDATE,
                last_modified_by     = pkg_common_util.v_procedure_name,
				error_message		 = 'Container/BL/cost type data not received in EDI i.e.  N7 segment is missed'
        WHERE      invoice_no         = loop_invoice_def.invoice_no
                AND carrier_id   = loop_invoice_def.carrier_id
                AND inv_version  = loop_invoice_def.inv_version
                AND status         = pkg_common_util.v_inb_inv_preprocess_start
                AND message_id  = loop_invoice_def.message_id;

        UPDATE    t_inb_inv_container_stg
        SET        status = pkg_common_util.v_inb_inv_cont_bl_lineitem_err,
                modification_date = SYSDATE,
                last_modified_by  = pkg_common_util.v_procedure_name
        WHERE   invoice_no         = loop_invoice_def.invoice_no
                AND carrier_id   = loop_invoice_def.carrier_id
                AND inv_version  = loop_invoice_def.inv_version
                AND status         = pkg_common_util.v_inb_inv_preprocess_start
                AND message_id  = loop_invoice_def.message_id;

        UPDATE    t_inb_inv_bl_stg
        SET        status = pkg_common_util.v_inb_inv_cont_bl_lineitem_err,
                modification_date = SYSDATE,
                last_modified_by  = pkg_common_util.v_procedure_name
        WHERE      invoice_no         = loop_invoice_def.invoice_no
                AND carrier_id   = loop_invoice_def.carrier_id
                AND inv_version  = loop_invoice_def.inv_version
                AND status         = pkg_common_util.v_inb_inv_preprocess_start
                AND message_id  = loop_invoice_def.message_id;
		--Phase II
		--Combination does not exist at line item
        UPDATE    t_inb_inv_so_stg
        SET        status = pkg_common_util.v_inb_inv_cont_bl_lineitem_err,
                modification_date = SYSDATE,
                last_modified_by  = pkg_common_util.v_procedure_name
        WHERE      invoice_no         = loop_invoice_def.invoice_no
                AND carrier_id   = loop_invoice_def.carrier_id
                AND inv_version  = loop_invoice_def.inv_version
                AND status         = pkg_common_util.v_inb_inv_preprocess_start
                AND message_id  = loop_invoice_def.message_id;


        UPDATE    t_inb_inv_line_item_stg
        SET        status = pkg_common_util.v_inb_inv_cont_bl_lineitem_err,
                modification_date = SYSDATE,
                last_modified_by  = pkg_common_util.v_procedure_name
        WHERE   invoice_no         = loop_invoice_def.invoice_no
                AND carrier_id   = loop_invoice_def.carrier_id
                AND inv_version  = loop_invoice_def.inv_version
                AND status         = pkg_common_util.v_inb_inv_preprocess_start
                AND message_id  = loop_invoice_def.message_id;
        COMMIT;
        --log record into t_fia_error_log table for the failure records
		--'Invoice does not have( container data+Line item) or (BL Data+Line item ) or (So Data + Line item) ',
        pkg_common_util.pr_error_log
        (
            p_event_id        => v_event_id,
            p_invoice_no      => loop_invoice_def.invoice_no,
            p_carrier_id      => loop_invoice_def.carrier_id,
            p_error_type      => pkg_common_util.v_technical_error,
            p_error_process   => pkg_common_util.v_inb_err_process_inld,
            p_log_level       => pkg_common_util.v_error_5,
            p_log_message     => sqlerrm||'Container/BL/cost type data not received in EDI i.e.  N7 segment is missed. Please correct it and resend.',
            p_created_by      => pkg_common_util.v_procedure_name
        );
        --158 error --//6.10.1 Send notification to Carriers
		--'Invoice does not have ( container data+Line item) or (BL Data+Line item ) or (So Data + Line item) '
        IF pkg_common_util.v_inb_inv_cont_bl_lineitem_err  MEMBER OF lt_error_code_val THEN
            sp_notification_rec_insertion
            (
                pi_invoice_no                => loop_invoice_def.invoice_no,
                pi_carrier_id                => loop_invoice_def.carrier_id,
                pi_notification_category    => pkg_common_util.v_inb_inv_loading_error_cat,
                pi_notification_reason      => 'Container/BL/cost type data not received in EDI i.e.  N7 segment is missed. Please correct it and resend.',
                pi_market_user_id            => fn_get_carrier_assigned_roleid(loop_invoice_def.carrier_id),
				pi_final_dest_ctry			=> fn_get_country_name_code(loop_invoice_def.final_dest_ctry_id)
            );
        END IF;
    END LOOP;



	--Need to Check
	----invoice cost difference checking
	FOR loop_invoice_def IN cur_invoice_cost_diff
	LOOP
		UPDATE 	t_inb_inv_stg
		SET		status 				= pkg_common_util.v_inb_inv_cost_diff_err,
				modification_date 	= SYSDATE,
				last_modified_by 	= pkg_common_util.v_procedure_name,
				error_message		= pkg_common_util.v_inb_cost_difference||'The cost at the invoice header level (EDI Segment ID) <'||loop_invoice_def.invoiced_cost||'-'||loop_invoice_def.currency||'> does not match the sum of costs at invoice line items (N7-L1 and L0-L1) i.e. <'||loop_invoice_def.line_cost||'-'||loop_invoice_def.currency||'>'
		WHERE  	invoice_no 		= loop_invoice_def.invoice_no
				AND carrier_id   = loop_invoice_def.carrier_id
				AND inv_version  = loop_invoice_def.inv_version
				AND status 		= pkg_common_util.v_inb_inv_preprocess_start
				AND message_id  = loop_invoice_def.message_id;

		UPDATE	t_inb_inv_container_stg
		SET		status = pkg_common_util.v_inb_inv_cost_diff_err,
				modification_date = SYSDATE,
				last_modified_by  = pkg_common_util.v_procedure_name
		WHERE   invoice_no 		= loop_invoice_def.invoice_no
				AND carrier_id   = loop_invoice_def.carrier_id
				AND inv_version  = loop_invoice_def.inv_version
				AND status 		= pkg_common_util.v_inb_inv_preprocess_start
				AND message_id  = loop_invoice_def.message_id;

		UPDATE	t_inb_inv_bl_stg
		SET		status = pkg_common_util.v_inb_inv_cost_diff_err,
				modification_date = SYSDATE,
				last_modified_by  = pkg_common_util.v_procedure_name
		WHERE  	invoice_no 		= loop_invoice_def.invoice_no
			    AND carrier_id   = loop_invoice_def.carrier_id
			    AND inv_version  = loop_invoice_def.inv_version
			    AND status 		= pkg_common_util.v_inb_inv_preprocess_start
				AND message_id  = loop_invoice_def.message_id;
		--Phase II
		UPDATE	t_inb_inv_so_stg
		SET		status = pkg_common_util.v_inb_inv_cost_diff_err,
				modification_date = SYSDATE,
				last_modified_by  = pkg_common_util.v_procedure_name
		WHERE  	invoice_no 		= loop_invoice_def.invoice_no
			    AND carrier_id   = loop_invoice_def.carrier_id
			    AND inv_version  = loop_invoice_def.inv_version
			    AND status 		= pkg_common_util.v_inb_inv_preprocess_start
				AND message_id  = loop_invoice_def.message_id;

		UPDATE	t_inb_inv_line_item_stg
		SET		status = pkg_common_util.v_inb_inv_cost_diff_err,
				modification_date = SYSDATE,
				last_modified_by  = pkg_common_util.v_procedure_name
		WHERE   invoice_no 		= loop_invoice_def.invoice_no
			    AND carrier_id   = loop_invoice_def.carrier_id
			    AND inv_version  = loop_invoice_def.inv_version
			    AND status 		= pkg_common_util.v_inb_inv_preprocess_start
				AND message_id  = loop_invoice_def.message_id;
		COMMIT;
		--log record into t_fia_error_log table for the failure records
		pkg_common_util.pr_error_log
		(
			p_event_id        => v_event_id,
			p_invoice_no      => loop_invoice_def.invoice_no,
			p_carrier_id      => loop_invoice_def.carrier_id,
			p_error_type      => pkg_common_util.v_technical_error,
			p_error_process   => pkg_common_util.v_inb_err_process_inld,
			p_log_level       => pkg_common_util.v_error_5,
			p_log_message     => 'Problem with invoiced cost difference for this invoice:'||loop_invoice_def.invoice_no
								 ||' Carrier Id:'||loop_invoice_def.carrier_id||' Inv Version:'||loop_invoice_def.inv_version||' Message id:'||loop_invoice_def.message_id,
			p_created_by      => pkg_common_util.v_procedure_name
		);
		--155 Invoiced cost difference at line and header
		--//6.10.1 Send notification to Carriers
		IF pkg_common_util.v_inb_inv_cost_diff_err  MEMBER OF lt_error_code_val THEN
			sp_notification_rec_insertion
			(
				pi_invoice_no				=> loop_invoice_def.invoice_no,
				pi_carrier_id				=> loop_invoice_def.carrier_id,
				pi_notification_category	=> pkg_common_util.v_inb_inv_loading_error_cat,
				pi_notification_reason		=> pkg_common_util.v_inb_cost_difference||'The cost at the invoice header level (EDI Segment ID) <'||loop_invoice_def.invoiced_cost||'-'||loop_invoice_def.currency||'> does not match the sum of costs at invoice line items (N7-L1 and L0-L1) i.e. <'||loop_invoice_def.line_cost||'-'||loop_invoice_def.currency||'>',
				pi_market_user_id			=> fn_get_carrier_assigned_roleid(loop_invoice_def.carrier_id),
				pi_final_dest_ctry			=> fn_get_country_name_code(loop_invoice_def.final_dest_ctry_id)
			);
		END IF;
	END LOOP;

	---Problem Ticket Split Ration more than one invoices --157
	FOR loop_invoice_def IN
	(
		SELECT invoice_no,carrier_id,inv_version,message_id, final_dest_ctry_id
		FROM   t_inb_inv_stg inv
		WHERE  status = pkg_common_util.v_inb_inv_preprocess_start
		AND EXISTS (SELECT 1 FROM t_inb_inv_line_item_stg line
					WHERE 	line.invoice_no = inv.invoice_no
							AND line.carrier_id = inv.carrier_id
							AND line.inv_version = inv.inv_version
							AND line.message_id  = inv.message_id
							AND line.status = pkg_common_util.v_inb_inv_preprocess_start
							AND line.split_ratio > 1
					)
	)
	LOOP
		UPDATE 	t_inb_inv_stg
		SET		status 				= pkg_common_util.v_inb_inv_split_ration_err,
				modification_date 	= SYSDATE,
				last_modified_by 	= pkg_common_util.v_procedure_name,
				error_message		= '<Split Ratio is more than one at line items level>--<L1-19>'
		WHERE  	invoice_no 		= loop_invoice_def.invoice_no
				AND carrier_id   = loop_invoice_def.carrier_id
				AND inv_version  = loop_invoice_def.inv_version
				AND status 		= pkg_common_util.v_inb_inv_preprocess_start
				AND message_id  = loop_invoice_def.message_id;

		UPDATE	t_inb_inv_container_stg
		SET		status = pkg_common_util.v_inb_inv_split_ration_err,
				modification_date = SYSDATE,
				last_modified_by  = pkg_common_util.v_procedure_name
		WHERE   invoice_no 		= loop_invoice_def.invoice_no
				AND carrier_id   = loop_invoice_def.carrier_id
				AND inv_version  = loop_invoice_def.inv_version
				AND status 		= pkg_common_util.v_inb_inv_preprocess_start
				AND message_id  = loop_invoice_def.message_id;

		UPDATE	t_inb_inv_bl_stg
		SET		status = pkg_common_util.v_inb_inv_split_ration_err,
				modification_date = SYSDATE,
				last_modified_by  = pkg_common_util.v_procedure_name
		WHERE  	invoice_no 		= loop_invoice_def.invoice_no
			    AND carrier_id   = loop_invoice_def.carrier_id
			    AND inv_version  = loop_invoice_def.inv_version
			    AND status 		= pkg_common_util.v_inb_inv_preprocess_start
				AND message_id  = loop_invoice_def.message_id;
		--Phase II
		--Split Ratio Check
		UPDATE	t_inb_inv_so_stg
		SET		status = pkg_common_util.v_inb_inv_split_ration_err,
				modification_date = SYSDATE,
				last_modified_by  = pkg_common_util.v_procedure_name
		WHERE  	invoice_no 		= loop_invoice_def.invoice_no
			    AND carrier_id   = loop_invoice_def.carrier_id
			    AND inv_version  = loop_invoice_def.inv_version
			    AND status 		= pkg_common_util.v_inb_inv_preprocess_start
				AND message_id  = loop_invoice_def.message_id;

		UPDATE	t_inb_inv_line_item_stg
		SET		status = pkg_common_util.v_inb_inv_split_ration_err,
				modification_date = SYSDATE,
				last_modified_by  = pkg_common_util.v_procedure_name
		WHERE   invoice_no 		= loop_invoice_def.invoice_no
			    AND carrier_id   = loop_invoice_def.carrier_id
			    AND inv_version  = loop_invoice_def.inv_version
			    AND status 		= pkg_common_util.v_inb_inv_preprocess_start
				AND message_id  = loop_invoice_def.message_id;
		COMMIT;
		--log record into t_fia_error_log table for the failure records
		pkg_common_util.pr_error_log
		(
			p_event_id        => v_event_id,
			p_invoice_no      => loop_invoice_def.invoice_no,
			p_carrier_id      => loop_invoice_def.carrier_id,
			p_error_type      => pkg_common_util.v_technical_error,
			p_error_process   => pkg_common_util.v_inb_err_process_inld,
			p_log_level       => pkg_common_util.v_error_5,
			p_log_message     => 'Problem with split ratio more than 1 for this invoice:'||loop_invoice_def.invoice_no
								 ||' Carrier Id:'||loop_invoice_def.carrier_id||' Inv Version:'||loop_invoice_def.inv_version||' Message id:'||loop_invoice_def.message_id,
			p_created_by      => pkg_common_util.v_procedure_name
		);
		--155 Invoiced cost difference at line and header
		--//6.10.1 Send notification to Carriers
		IF pkg_common_util.v_inb_inv_split_ration_err  MEMBER OF lt_error_code_val THEN
			sp_notification_rec_insertion
			(
				pi_invoice_no				=> loop_invoice_def.invoice_no,
				pi_carrier_id				=> loop_invoice_def.carrier_id,
				pi_notification_category	=> pkg_common_util.v_inb_inv_loading_error_cat,
				pi_notification_reason		=> 'Split Ratio is more than one at line items level',
				pi_market_user_id			=> fn_get_carrier_assigned_roleid(loop_invoice_def.carrier_id),
				pi_final_dest_ctry			=> fn_get_country_name_code(loop_invoice_def.final_dest_ctry_id)
			);
		END IF;
	END LOOP;





    /* ------------------------------ Mark Container Number and Cost Type Check flag ----------------------------------- */
	--//6.10.2 Auto approval of credit notes
	--Need to check
    /*Start PRB0047704 -- removed the logic of finding invoices for 'Disputed' scenario*/
	/*BEGIN
		IF checkcontnocostype%ISOPEN  THEN
			CLOSE checkcontnocostype;
		END IF;

        OPEN checkcontnocostype;

        LOOP
            FETCH checkcontnocostype BULK COLLECT INTO v_checkcontnocostype LIMIT pkg_common_util.v_batch_size;

            EXIT WHEN v_checkcontnocostype.COUNT = 0;

            BEGIN
				FORALL idx IN 1 .. v_checkcontnocostype.COUNT
                UPDATE 	t_inb_inv_line_item_stg
                SET 	container_no_costtype_check = pkg_common_util.v_y_status, -- mark as Y, if Container number , Cost type is already invoiced and > split ratio tolerance
                        modification_date = SYSDATE,
                        last_modified_by = pkg_common_util.v_procedure_name
                WHERE 	rowid = v_checkcontnocostype (idx).rowids
						 AND invoice_no =  v_checkcontnocostype (idx).invoice_no
                         AND carrier_id =  v_checkcontnocostype (idx).carrier_id
                         AND container_bl_no = v_checkcontnocostype (idx).container_bl_no
                         AND cost_type_id = v_checkcontnocostype (idx).cost_type_id
                         AND inv_version = v_checkcontnocostype (idx).inv_version
                         AND status = pkg_common_util.v_inb_inv_preprocess_start
						 AND message_id = v_checkcontnocostype (idx).message_id
						 AND fn_dispute_checking(v_checkcontnocostype (idx).container_bl_no,v_checkcontnocostype (idx).cost_type_id,'C')>0;
               COMMIT;
            EXCEPTION
				WHEN OTHERS THEN
						FOR ind IN 1 .. SQL%BULK_EXCEPTIONS.COUNT
						LOOP
							v_idx := SQL%BULK_EXCEPTIONS (ind).ERROR_INDEX;
							v_errno := SQL%BULK_EXCEPTIONS (ind).ERROR_CODE;
							v_err_msg := SQLERRM (-v_errno);

							-- UPDATE status in invoice staging table to preprocessing error at invoice level
							UPDATE 	t_inb_inv_stg
							SET 	status = pkg_common_util.v_inb_inv_processing_err,
									modification_date = SYSDATE,
									last_modified_by  = pkg_common_util.v_procedure_name
							WHERE   invoice_no    = v_checkcontnocostype (v_idx).invoice_no
									AND carrier_id    = v_checkcontnocostype (v_idx).carrier_id
									AND inv_version   = v_checkcontnocostype (v_idx).inv_version
									AND status        = pkg_common_util.v_inb_inv_preprocess_start
									AND message_id    = v_checkcontnocostype (v_idx).message_id;

							UPDATE t_inb_inv_container_stg
							SET 	status = pkg_common_util.v_inb_inv_processing_err,
									modification_date = SYSDATE,
									last_modified_by  = pkg_common_util.v_procedure_name
							WHERE   invoice_no    = v_checkcontnocostype (v_idx).invoice_no
									AND carrier_id    = v_checkcontnocostype (v_idx).carrier_id
									AND inv_version   = v_checkcontnocostype (v_idx).inv_version
									AND status        = pkg_common_util.v_inb_inv_preprocess_start
									AND message_id    = v_checkcontnocostype (v_idx).message_id;

							UPDATE 	t_inb_inv_bl_stg
							SET 	status 				= pkg_common_util.v_inb_inv_processing_err,
									modification_date 	= SYSDATE,
									last_modified_by    = pkg_common_util.v_procedure_name
							WHERE   invoice_no = v_checkcontnocostype (v_idx).invoice_no
									AND carrier_id = v_checkcontnocostype (v_idx).carrier_id
									AND inv_version = v_checkcontnocostype (v_idx).inv_version
									AND status = pkg_common_util.v_inb_inv_preprocess_start
									AND message_id    = v_checkcontnocostype (v_idx).message_id;
							--Phase II
							UPDATE 	t_inb_inv_so_stg
							SET 	status 				= pkg_common_util.v_inb_inv_processing_err,
									modification_date 	= SYSDATE,
									last_modified_by    = pkg_common_util.v_procedure_name
							WHERE   invoice_no = v_checkcontnocostype (v_idx).invoice_no
									AND carrier_id = v_checkcontnocostype (v_idx).carrier_id
									AND inv_version = v_checkcontnocostype (v_idx).inv_version
									AND status = pkg_common_util.v_inb_inv_preprocess_start
									AND message_id    = v_checkcontnocostype (v_idx).message_id;

							UPDATE 	t_inb_inv_line_item_stg
							SET 	status = pkg_common_util.v_inb_inv_processing_err,
									modification_date = SYSDATE,
									last_modified_by =    pkg_common_util.v_procedure_name
							WHERE     invoice_no =  v_checkcontnocostype (v_idx).invoice_no
									AND carrier_id =  v_checkcontnocostype (v_idx).carrier_id
									AND container_bl_no = v_checkcontnocostype (v_idx).container_bl_no
									AND cost_type_id = v_checkcontnocostype (v_idx).cost_type_id
									AND inv_version = v_checkcontnocostype (v_idx).inv_version
									AND status = pkg_common_util.v_inb_inv_preprocess_start
									AND message_id    = v_checkcontnocostype (v_idx).message_id;
							COMMIT;

							--log record into t_fia_error_log table for the failure records
							pkg_common_util.pr_error_log
							(
								p_event_id        => v_event_id,
								p_invoice_no      => v_checkcontnocostype (v_idx).invoice_no,
								p_carrier_id      => v_checkcontnocostype (v_idx).carrier_id,
								p_error_type      => pkg_common_util.v_technical_error,
								p_error_process   => pkg_common_util.v_inb_err_process_inld,
								p_log_level       => pkg_common_util.v_error_5,
								p_log_message     => 'Problem During Invoice Line items Container Cost type check Container Bl No:'||v_checkcontnocostype (v_idx).container_bl_no
													 ||' Message id:'||v_checkcontnocostype (v_idx).message_id||' Error Message:'||v_err_msg,
								p_created_by      => pkg_common_util.v_procedure_name
							);
						END LOOP;
            END;
        END LOOP;
         CLOSE checkcontnocostype;
    END;*/
	/*End PRB0047704*/

	--Invoiced column updation in shipment table if any of the bl or container exists
	--It is taking long to execute -- Need to check
    -- BEGIN
         -- IF cur_shipment_invoice%ISOPEN THEN
            -- CLOSE cur_shipment_invoice;
         -- END IF;

         -- OPEN cur_shipment_invoice;

         -- LOOP
            -- FETCH cur_shipment_invoice BULK COLLECT INTO tbl_cur_shipment_invoice1 LIMIT pkg_common_util.v_batch_size;

            -- EXIT WHEN tbl_cur_shipment_invoice1.COUNT = 0;

            -- BEGIN
				-- FORALL i IN 1 .. tbl_cur_shipment_invoice1.COUNT SAVE EXCEPTIONS
                -- UPDATE  t_inb_shipment
				-- SET 	  invoiced = 1
                -- WHERE  	rowid = tbl_cur_shipment_invoice1(i).rowids
						-- AND shipment_id = tbl_cur_shipment_invoice1(i).shipment_id;
               -- COMMIT;
            -- EXCEPTION
               -- WHEN OTHERS THEN
					-- NULL;
            -- END;
         -- END LOOP;

         -- CLOSE cur_shipment_invoice;
    -- END;
	--Invoiced column updation in shipment table if any of the bl or container exists
		IF gv_shipment_no_val.COUNT > 0 THEN
			FOR i IN gv_shipment_no_val.FIRST..gv_shipment_no_val.COUNT
			LOOP
	            UPDATE  t_inb_shipment
				SET 	invoiced = 1
                WHERE   shpt_id = gv_shipment_no_val(i) AND invoiced IS NULL;
				COMMIT;
			END LOOP;
		END IF;
	---Cost type Level checking
	--CR66+69: Moved the logic of checking cost type's charge level to pr_invoice_validation procedure of pkg_inb_inv_matching package
	/*FOR cost_level IN
	(
		SELECT invoice_no,carrier_id,inv_version,message_id,
			   TO_CHAR(LISTAGG(cont_bl_level_desc,',') WITHIN GROUP(ORDER BY invoice_no)) cont_bl_level_desc
		FROM
		(
			SELECT  invoice_no,carrier_id,inv_version,message_id,
					fn_check_costtype_level(fip_cost_type_code,container_bl_identifier) cont_bl_level_desc
			FROM 	t_inb_inv_line_item_stg
			WHERE   status = pkg_common_util.v_inb_inv_preprocess_start
		)
		WHERE cont_bl_level_desc IS NOT NULL
		GROUP BY invoice_no,carrier_id,inv_version,message_id
	)
	LOOP
		BEGIN

			UPDATE t_inb_inv_stg
			SET    status = pkg_common_util.v_inb_wrong_costtypes_tag_err,
				   error_message = pkg_common_util.v_inb_wrong_costtypes_tag||' '||cost_level.cont_bl_level_desc
			WHERE  invoice_no = cost_level.invoice_no
				   AND carrier_id = cost_level.carrier_id
				   AND inv_version = cost_level.inv_version
				   AND status  = pkg_common_util.v_inb_inv_preprocess_start
				   AND message_id = cost_level.message_id;

			UPDATE t_inb_inv_container_stg
			SET    status = pkg_common_util.v_inb_wrong_costtypes_tag_err
			WHERE  invoice_no = cost_level.invoice_no
				   AND carrier_id = cost_level.carrier_id
				   AND inv_version = cost_level.inv_version
				   AND status  = pkg_common_util.v_inb_inv_preprocess_start
				   AND message_id = cost_level.message_id;

			UPDATE t_inb_inv_bl_stg
			SET    status = pkg_common_util.v_inb_wrong_costtypes_tag_err
			WHERE  invoice_no = cost_level.invoice_no
				   AND carrier_id = cost_level.carrier_id
				   AND inv_version = cost_level.inv_version
				   AND status  = pkg_common_util.v_inb_inv_preprocess_start
				   AND message_id = cost_level.message_id;
			--Phase II
			UPDATE t_inb_inv_so_stg
			SET    status = pkg_common_util.v_inb_wrong_costtypes_tag_err
			WHERE  invoice_no = cost_level.invoice_no
				   AND carrier_id = cost_level.carrier_id
				   AND inv_version = cost_level.inv_version
				   AND status  = pkg_common_util.v_inb_inv_preprocess_start
				   AND message_id = cost_level.message_id;

			UPDATE t_inb_inv_line_item_stg
			SET    status = pkg_common_util.v_inb_wrong_costtypes_tag_err
			WHERE  invoice_no = cost_level.invoice_no
				   AND carrier_id = cost_level.carrier_id
				   AND inv_version = cost_level.inv_version
				   AND status  = pkg_common_util.v_inb_inv_preprocess_start
				   AND message_id = cost_level.message_id;
			COMMIT;

			pkg_common_util.pr_error_log
			(
				p_event_id        => v_event_id,
				p_invoice_no      => cost_level.invoice_no,
				p_carrier_id      => cost_level.carrier_id,
				p_error_type      => pkg_common_util.v_technical_error,
				p_error_process   => pkg_common_util.v_inb_err_process_inld,
				p_log_level       => pkg_common_util.v_error_5,
				p_log_message     => 'Problem with wrong cost type level assigned:'||cost_level.invoice_no
									 ||' Carrier Id:'||cost_level.carrier_id||' Inv Version:'||cost_level.inv_version
									 ||' Message id:'||cost_level.message_id ||' Failed cost types '||cost_level.cont_bl_level_desc,
				p_created_by      => pkg_common_util.v_procedure_name
			);

			--156 Invoiced cost difference at line and header
			--//6.10.1 Send notification to Carriers
			IF pkg_common_util.v_inb_wrong_costtypes_tag_err  MEMBER OF lt_error_code_val THEN
				sp_notification_rec_insertion
				(
					pi_invoice_no				=> cost_level.invoice_no,
					pi_carrier_id				=> cost_level.carrier_id,
					pi_notification_category	=> pkg_common_util.v_inb_inv_loading_error_cat,
					pi_notification_reason		=> SUBSTR(pkg_common_util.v_inb_wrong_costtypes_tag||' '||cost_level.cont_bl_level_desc,1,240),
					pi_market_user_id			=> fn_get_carrier_assigned_roleid(cost_level.carrier_id)
				);
			END IF;

		   COMMIT;

		EXCEPTION
			WHEN OTHERS THEN
				NULL;
		END;
	END LOOP;
	*/

	--Bill to cost type checking
	--Below logic is no more as per CR SET4  CR76
	/*
	FOR cost_bill IN
	(
		SELECT DISTINCT inv.invoice_no,inv.carrier_id,inv.inv_version,inv.rowid rowids
		FROM   t_inb_inv_stg inv,
		       t_inb_inv_line_item_stg stg
		WHERE  inv.status  = pkg_common_util.v_inb_inv_preprocess_start
			   AND inv.inv_version = pkg_common_util.v_inb_inv_version_def
			   AND  NOT EXISTS (SELECT 1 FROM
									   t_country_costtype_billto_map cost_map
						 WHERE stg.cost_type_id = cost_map.cost_type_id
							   AND cost_map.final_dest_ctry_id = inv.final_dest_ctry_id
							   --AND UPPER(TRIM(cost_map.bill_to)) = UPPER(TRIM(inv.receiver_name))
							   AND INSTR(UPPER(TRIM('|'||cost_map.bill_to||'|')), UPPER(TRIM('|'||inv.receiver_name||'|')))>0
						)
			AND stg.status = pkg_common_util.v_inb_inv_preprocess_start
				AND stg.invoice_no = inv.invoice_no
				AND stg.carrier_id = inv.carrier_id
				AND stg.inv_version = inv.inv_version
				AND stg.inv_version = pkg_common_util.v_inb_inv_version_def
	)
	LOOP
		BEGIN
			--If record doesn't exist then send the notification and load this invoice in FIP and mark the invoice status as Rejected.....
			UPDATE t_inb_inv_stg stg
			SET    invoice_status = pkg_common_util.v_reject_invoice,
				   notes  = notes||pkg_common_util.v_inb_bill_to_costmap_miss
			WHERE  stg.rowid = cost_bill.rowids;
			COMMIT;
			--Send Notification to Respective Carriers
			sp_notification_rec_insertion
			(
				pi_invoice_no				=> cost_bill.invoice_no,
				pi_carrier_id				=> cost_bill.carrier_id,
				pi_notification_category	=> pkg_common_util.v_inb_inv_loading_error_cat,
				pi_notification_reason		=> SUBSTR(pkg_common_util.v_inb_bill_to_costmap_miss,1,240),
				pi_market_user_id			=> fn_get_carrier_assigned_roleid(cost_bill.carrier_id)
			);
		EXCEPTION
			WHEN OTHERS THEN
				NULL;
		END;
	END LOOP;
	*/

	--Below logic is no more as per CR SET4  CR76
	--Bill to Cost type failed records:

    SELECT KEY_VALUE INTO lv_nl_stopped_billto
          FROM T_FIA_CONFIG
	      WHERE KEY_CATEGORY = 'BILL_TO' AND KEY_NAME = 'BILL_TO_STOPPED_NL';

	FOR inv IN (SELECT invoice_no,carrier_id,message_id,receiver_name,receiver_ctry,final_dest_ctry_id,inv_version FROM t_inb_inv_stg
	            WHERE  status = pkg_common_util.v_inb_inv_preprocess_start)
	LOOP
		lv_bill_costtype_error:=NULL;

		IF inv.receiver_ctry ='NL' AND INSTR('|'||UPPER(lv_nl_stopped_billto)||'|'  , '|'||UPPER(inv.receiver_name)||'|') > 0 THEN
			v_status := pkg_common_util.v_inb_inv_stopped_billto_NL;
			lv_bill_costtype_error := 'Combination of Bill-to party <'||inv.receiver_name||'>, and receiver country<'||inv.receiver_ctry||'>  is  not valid (or) not configured in FIP';
		ELSE
			lv_bill_costtype_error:=fn_bill_to_costtype_check
			(
				pi_invoice_no				=> inv.invoice_no,
				pi_carrier_id				=> inv.carrier_id,
				pi_message_id				=> inv.message_id,
				pi_receiver_name			=> inv.receiver_name,
				pi_final_dest_cntry_id		=> inv.final_dest_ctry_id,
				pi_inv_version				=> inv.inv_version
			);

			v_status := pkg_common_util.v_inb_inv_incorrect_billto;
        END IF;

		IF 	lv_bill_costtype_error IS NOT NULL THEN

			UPDATE t_inb_inv_stg
			SET    status = v_status,
				   error_message=lv_bill_costtype_error
			WHERE  invoice_no = inv.invoice_no
				   AND carrier_id = inv.carrier_id
				   AND inv_version = inv.inv_version
				   AND status  = pkg_common_util.v_inb_inv_preprocess_start
				   AND message_id = inv.message_id;

			UPDATE t_inb_inv_container_stg
			SET    status = v_status
			WHERE  invoice_no = inv.invoice_no
				   AND carrier_id = inv.carrier_id
				   AND inv_version = inv.inv_version
				   AND status  = pkg_common_util.v_inb_inv_preprocess_start
				   AND message_id = inv.message_id;

			UPDATE t_inb_inv_bl_stg
			SET    status = v_status
			WHERE  invoice_no = inv.invoice_no
				   AND carrier_id = inv.carrier_id
				   AND inv_version = inv.inv_version
				   AND status  = pkg_common_util.v_inb_inv_preprocess_start
				   AND message_id = inv.message_id;
			--Phase II
			UPDATE t_inb_inv_so_stg
			SET    status = v_status
			WHERE  invoice_no = inv.invoice_no
				   AND carrier_id = inv.carrier_id
				   AND inv_version = inv.inv_version
				   AND status  = pkg_common_util.v_inb_inv_preprocess_start
				   AND message_id = inv.message_id;

			UPDATE t_inb_inv_line_item_stg
			SET    status = v_status
			WHERE  invoice_no = inv.invoice_no
				   AND carrier_id = inv.carrier_id
				   AND inv_version = inv.inv_version
				   AND status  = pkg_common_util.v_inb_inv_preprocess_start
				   AND message_id = inv.message_id;
			COMMIT;

			pkg_common_util.pr_error_log
			(
				p_event_id        => v_event_id,
				p_invoice_no      => inv.invoice_no,
				p_carrier_id      => inv.carrier_id,
				p_error_type      => pkg_common_util.v_technical_error,
				p_error_process   => pkg_common_util.v_inb_err_process_inld,
				p_log_level       => pkg_common_util.v_error_5,
				p_log_message     => lv_bill_costtype_error,
				p_created_by      => pkg_common_util.v_procedure_name
			);

			--Sending Notification
			IF pkg_common_util.v_inb_inv_stopped_billto_NL  MEMBER OF lt_error_code_val THEN
				sp_notification_rec_insertion
				(
					pi_invoice_no				=> inv.invoice_no,
					pi_carrier_id				=> inv.carrier_id,
					pi_notification_category	=> pkg_common_util.v_inb_inv_loading_error_cat,
					pi_notification_reason		=> SUBSTR(lv_bill_costtype_error,1,240),
					pi_market_user_id			=> fn_get_carrier_assigned_roleid(inv.carrier_id),
					pi_final_dest_ctry			=> fn_get_country_name_code(inv.final_dest_ctry_id)
				);
			END IF;
		END IF;
	END LOOP;



	--Bill to Cost type and Destination check
	--If this logic returns all cost types having is material country value 'Y' then we will mark it as Material country....
	FOR cost_bill_material IN
	(
		SELECT invoice_no,carrier_id,inv_version,rowid rowids
		FROM   t_inb_inv_stg inv
		WHERE  status  = pkg_common_util.v_inb_inv_preprocess_start
		       AND inv_version = pkg_common_util.v_inb_inv_version_def
			   AND invoice_status IS NULL
			   AND EXISTS (SELECT 1 FROM t_inb_inv_line_item_stg stg,
									   t_country_costtype_billto_map cost_map
						 WHERE stg.status = pkg_common_util.v_inb_inv_preprocess_start
						       AND stg.invoice_no = inv.invoice_no
							   AND stg.carrier_id = inv.carrier_id
							   AND stg.inv_version = inv.inv_version
							   AND stg.inv_version = pkg_common_util.v_inb_inv_version_def
							   AND stg.cost_type_id = cost_map.cost_type_id
							   AND cost_map.final_dest_ctry_id = inv.final_dest_ctry_id
							   --AND UPPER(TRIM(cost_map.bill_to)) = UPPER(TRIM(inv.receiver_name))
							   AND INSTR(UPPER(TRIM('|'||cost_map.bill_to||'|')), UPPER(TRIM('|'||inv.receiver_name||'|')))>0
							   GROUP BY invoice_no,carrier_id,inv_version,message_id
							   HAVING COUNT(stg.invoice_no)=COUNT(CASE WHEN cost_map.is_material_country='Y' THEN 1 END)
						)
	)
	LOOP
		BEGIN
			--If record exist then update the is_material_country value as Y.....
			UPDATE t_inb_inv_stg stg
			SET    is_material_country = pkg_common_util.v_y_status
			WHERE  stg.rowid = cost_bill_material.rowids;
			COMMIT;
		EXCEPTION
			WHEN OTHERS THEN
				NULL;
		END;
	END LOOP;
/*
    --- Update error When taxcode and tax percentage is missing RFC-253
    FOR loop_invoice_taxcode IN cur_tax_code_validation
	LOOP
    BEGIN    
		UPDATE 	t_inb_inv_stg
		SET		status 				= pkg_common_util.v_inb_inv_Invaild_tax,
				modification_date 	= SYSDATE,
				last_modified_by 	= pkg_common_util.v_procedure_name,
				error_message		= loop_invoice_taxcode.err_msg
		WHERE  	invoice_no 		= loop_invoice_taxcode.invoice_no
				AND inv_version  = loop_invoice_taxcode.inv_version
				AND status 		= pkg_common_util.v_inb_inv_preprocess_start
				AND message_id  = loop_invoice_taxcode.message_id;

		UPDATE	t_inb_inv_container_stg
		SET		status = pkg_common_util.v_inb_inv_Invaild_tax,
				modification_date = SYSDATE,
				last_modified_by  = pkg_common_util.v_procedure_name
		WHERE   invoice_no 		= loop_invoice_taxcode.invoice_no
				AND inv_version  = loop_invoice_taxcode.inv_version
				AND status 		= pkg_common_util.v_inb_inv_preprocess_start
				AND message_id  = loop_invoice_taxcode.message_id;

		UPDATE	t_inb_inv_bl_stg
		SET		status = pkg_common_util.v_inb_inv_Invaild_tax,
				modification_date = SYSDATE,
				last_modified_by  = pkg_common_util.v_procedure_name
		WHERE  	invoice_no 		= loop_invoice_taxcode.invoice_no
			    AND inv_version  = loop_invoice_taxcode.inv_version
			    AND status 		= pkg_common_util.v_inb_inv_preprocess_start
				AND message_id  = loop_invoice_taxcode.message_id;

		UPDATE	t_inb_inv_so_stg
		SET		status = pkg_common_util.v_inb_inv_Invaild_tax,
				modification_date = SYSDATE,
				last_modified_by  = pkg_common_util.v_procedure_name
		WHERE  	invoice_no 		= loop_invoice_taxcode.invoice_no
			    AND inv_version  = loop_invoice_taxcode.inv_version
			    AND status 		= pkg_common_util.v_inb_inv_preprocess_start
				AND message_id  = loop_invoice_taxcode.message_id;

		UPDATE	t_inb_inv_line_item_stg
		SET		status = pkg_common_util.v_inb_inv_Invaild_tax,
				modification_date = SYSDATE,
				last_modified_by  = pkg_common_util.v_procedure_name
		WHERE   invoice_no 		= loop_invoice_taxcode.invoice_no
			    AND inv_version  = loop_invoice_taxcode.inv_version
			    AND status 		= pkg_common_util.v_inb_inv_preprocess_start
				AND message_id  = loop_invoice_taxcode.message_id;
		COMMIT;
        EXCEPTION
			WHEN OTHERS THEN
				NULL;
		END;
	END LOOP; */

    --- Update error when invalid taxcode or cost type in staging table 
    FOR loop_invoice_Invalid_taxcode IN cur_not_existing_tax_code
	LOOP
    BEGIN    
		UPDATE 	t_inb_inv_stg
		SET		status 				= pkg_common_util.v_inb_inv_Invaild_tax,
				modification_date 	= SYSDATE,
				last_modified_by 	= pkg_common_util.v_procedure_name,
				error_message		= 'Invalid tax code for destination country:' || loop_invoice_Invalid_taxcode.final_dest_ctry_id || ' Tax code: ' || loop_invoice_Invalid_taxcode.Material_tax_code
		WHERE  	invoice_no 		= loop_invoice_Invalid_taxcode.invoice_no
				AND inv_version  = loop_invoice_Invalid_taxcode.inv_version
				AND status 		= pkg_common_util.v_inb_inv_preprocess_start
				AND message_id  = loop_invoice_Invalid_taxcode.message_id;

		UPDATE	t_inb_inv_container_stg
		SET		status = pkg_common_util.v_inb_inv_Invaild_tax,
				modification_date = SYSDATE,
				last_modified_by  = pkg_common_util.v_procedure_name
		WHERE   invoice_no 		= loop_invoice_Invalid_taxcode.invoice_no
				AND inv_version  = loop_invoice_Invalid_taxcode.inv_version
				AND status 		= pkg_common_util.v_inb_inv_preprocess_start
				AND message_id  = loop_invoice_Invalid_taxcode.message_id;

		UPDATE	t_inb_inv_bl_stg
		SET		status = pkg_common_util.v_inb_inv_Invaild_tax,
				modification_date = SYSDATE,
				last_modified_by  = pkg_common_util.v_procedure_name
		WHERE  	invoice_no 		= loop_invoice_Invalid_taxcode.invoice_no
			    AND inv_version  = loop_invoice_Invalid_taxcode.inv_version
			    AND status 		= pkg_common_util.v_inb_inv_preprocess_start
				AND message_id  = loop_invoice_Invalid_taxcode.message_id;
		--Phase II
		--Split Ratio Check
		UPDATE	t_inb_inv_so_stg
		SET		status = pkg_common_util.v_inb_inv_Invaild_tax,
				modification_date = SYSDATE,
				last_modified_by  = pkg_common_util.v_procedure_name
		WHERE  	invoice_no 		= loop_invoice_Invalid_taxcode.invoice_no
			    AND inv_version  = loop_invoice_Invalid_taxcode.inv_version
			    AND status 		= pkg_common_util.v_inb_inv_preprocess_start
				AND message_id  = loop_invoice_Invalid_taxcode.message_id;

		UPDATE	t_inb_inv_line_item_stg
		SET		status = pkg_common_util.v_inb_inv_Invaild_tax,
				modification_date = SYSDATE,
				last_modified_by  = pkg_common_util.v_procedure_name
		WHERE   invoice_no 		= loop_invoice_Invalid_taxcode.invoice_no
			    AND inv_version  = loop_invoice_Invalid_taxcode.inv_version
			    AND status 		= pkg_common_util.v_inb_inv_preprocess_start
				AND message_id  = loop_invoice_Invalid_taxcode.message_id;
		COMMIT;
		--log record into t_fia_error_log table for the failure records
		pkg_common_util.pr_error_log
		(
			p_event_id        => v_event_id,
			p_invoice_no      => loop_invoice_Invalid_taxcode.invoice_no,
			p_carrier_id      => loop_invoice_Invalid_taxcode.carrier_id,
			p_error_type      => pkg_common_util.v_technical_error,
			p_error_process   => pkg_common_util.v_inb_err_process_inld,
			p_log_level       => pkg_common_util.v_error_5,
			p_log_message     => 'Invalid tax code mapping:'||loop_invoice_Invalid_taxcode.invoice_no
								 ||' Carrier Id:'||loop_invoice_Invalid_taxcode.carrier_id||' Inv Version:'||loop_invoice_Invalid_taxcode.inv_version||' Message id:'||loop_invoice_Invalid_taxcode.message_id,
			p_created_by      => pkg_common_util.v_procedure_name
		);

        EXCEPTION
			WHEN OTHERS THEN
				NULL;
		END;

	END LOOP;

	/* --------------------------- Status update for successful Preprocessing  -----------------------*/
	UPDATE	t_inb_inv_line_item_stg
	SET		status = pkg_common_util.v_inb_inv_preprocess_end,
			modification_date = SYSDATE,
			last_modified_by = pkg_common_util.v_procedure_name
	WHERE 	status = pkg_common_util.v_inb_inv_preprocess_start;

	UPDATE 	t_inb_inv_bl_stg
	SET 	status = pkg_common_util.v_inb_inv_preprocess_end,
			modification_date = SYSDATE,
			last_modified_by = pkg_common_util.v_procedure_name
	WHERE  	status = pkg_common_util.v_inb_inv_preprocess_start;

	UPDATE 	t_inb_inv_so_stg
	SET 	status = pkg_common_util.v_inb_inv_preprocess_end,
			modification_date = SYSDATE,
			last_modified_by = pkg_common_util.v_procedure_name
	WHERE  	status = pkg_common_util.v_inb_inv_preprocess_start;

	UPDATE 	t_inb_inv_container_stg
	SET 	status 		   = pkg_common_util.v_inb_inv_preprocess_end,
			modification_date = SYSDATE,
			last_modified_by  = pkg_common_util.v_procedure_name
	WHERE   status 		   = pkg_common_util.v_inb_inv_preprocess_start;

	UPDATE	t_inb_inv_stg
	SET 	status 		   = pkg_common_util.v_inb_inv_preprocess_end,
			modification_date = SYSDATE,
			last_modified_by  = pkg_common_util.v_procedure_name
	WHERE 	status = pkg_common_util.v_inb_inv_preprocess_start;
	COMMIT;



     -- log event into t_fia_event_log table with Completed status
    pkg_common_util.pr_event_log
	(
         p_event_id          => v_event_id,
         p_process_id        => v_process_id,
         p_proc_name         => pkg_common_util.v_procedure_name,
         p_no_of_rec_proce   => v_no_of_rec_proces,
         p_status            => pkg_common_util.v_status_end,
         p_process_name      => v_interface_name
	);
EXCEPTION
	WHEN OTHERS THEN
		v_err_msg := SQLERRM;
		--log record into t_fia_error_log table for the failure records
		 pkg_common_util.pr_error_log
		 (
			p_event_id        => v_event_id,
			p_error_type      => pkg_common_util.v_technical_error,
			p_error_process   => pkg_common_util.v_inb_err_process_inld,
			p_log_level       => pkg_common_util.v_error_5,
			p_log_message     => DBMS_UTILITY.FORMAT_ERROR_BACKTRACE||'-'||v_err_msg,--v_err_msg,
			p_created_by      => pkg_common_util.v_procedure_name
		);
END ;
------------------------------------------------------------------------------------------------
--Preprocessing Invoice Process is completed
------------------------------------------------------------------------------------------------

PROCEDURE pr_load_invoice_level
IS
/*****************************************************************************************
NAME:       PR_LOAD_INVOICE_LEVEL
PURPOSE:    This procedure is used to load invoice level data to invoice main table
REVISIONS:
VER            DATE                   AUTHOR             DESCRIPTION
---------  ----------            ---------------     ------------------------------------
1.0        10/28/2015                 Suneeja         Created this Procedure.
****************************************************************************************/
	--get invoices from invoice stg table
	CURSOR fetchstginvoices
	IS
	SELECT *
	FROM 	t_inb_inv_stg
	WHERE 	status = pkg_common_util.v_inb_inv_preprocess_end;

	TYPE type_table IS TABLE OF fetchstginvoices%ROWTYPE INDEX BY PLS_INTEGER;
	vtype_table   type_table;

BEGIN
	pkg_common_util.v_procedure_name := 'PR_LOAD_INVOICE_LEVEL';
	v_event_id 						 := sq_event_id.NEXTVAL;
	v_no_of_rec_proces 				 := 0;

	-- log event into t_fia_event_log table with Started status
	pkg_common_util.pr_event_log
	(
		p_event_id          => v_event_id,
		p_process_id        => v_process_id,
		p_proc_name         => pkg_common_util.v_procedure_name,
		p_no_of_rec_proce   => v_no_of_rec_proces,
		p_status            => pkg_common_util.v_status_start,
		p_process_name      => v_interface_name
	);

	--Bulk insert and commit data into final table for every 1000 records
	OPEN fetchstginvoices;

	LOOP
		FETCH fetchstginvoices BULK COLLECT INTO vtype_table LIMIT pkg_common_util.v_batch_size;

		EXIT WHEN vtype_table.COUNT = 0;

		BEGIN
			FORALL i IN 1 .. vtype_table.COUNT SAVE EXCEPTIONS
			--INSERT /*+APPEND_VALUES*/ INTO t_inb_invoice
			INSERT INTO t_inb_invoice
			(
				inv_id,invoice_no, carrier_id, inv_credit_note_indicator, reference_invoice_no, invoice_level, invoice_date,
				service_provider, srv_prvdr_add1, srv_prvdr_add2, srv_prvdr_add3--, srv_prvdr_city
				, srv_prvdr_state,
				srv_prvdr_zip, srv_prvdr_ctry_id, srv_prvdr_vat_reg_no, receiver_name, receiver_add1, receiver_add2,
				receiver_add3, receiver_city, receiver_state, receiver_ctry_id,
				receiver_zip, receiver_vat_reg_no, notify_party_name, notify_add1, notify_add2, notify_add3, notify_city, notify_state,
				notify_zip, notify_ctry_id, currency_id, invoiced_cost, master_bl_no, bl_count, origin_port_id, trans_origin_port_id, trans_dest_port_id, trans_final_dest_city_id,
				tax_id, scb_id, invoice_file_path, invoice_file_name, dest_port_id, final_dest_city_id, ship_mode_id, shiptype_id, vat_sentence_id,
				factory_id, incoterm_id, origin_ctry_id, dest_ctry_id, final_dest_ctry_id, market_user_grp_id, invoice_status, cmp_bl_count, weight_unit, volume_unit
				,notes
				, shipment_date, bl_no_check, container_no_check, status, inv_version, active_status, creation_date, modification_date, last_modified_by,
				mcc_hub_id,srv_prvdr_city_id,
				est_pod_date,message_id, --<<WAVE2 Requirement >>----
				tax_level , tax_code_qualifier ,material_tax_code,material_tax_percentage,exchange_rate	,local_currency	,
				net_amount_include_tax,is_material_country,
				--Phase II
				sail_type_id,truck_invoice_identifier,
				--CR98
				service_provider_code, sail_type_check, --RFC136
                invoice_year,--RFC147
				service_level_id,service_type_id,dest_railramp_port_id --GLC260
			)
			VALUES (
					seq_inb_inv_id.NEXTVAL, vtype_table (i).invoice_no, vtype_table (i).carrier_id,
                    CASE WHEN vtype_table (i).inv_credit_note_indicator='CT' THEN 'ZZ' ELSE vtype_table (i).inv_credit_note_indicator END, --RFC 157
                    vtype_table (i).reference_invoice_no, vtype_table (i).invoice_level, vtype_table (i).invoice_date, vtype_table (i).service_provider,
					vtype_table (i).srv_prvdr_add1, vtype_table (i).srv_prvdr_add2, vtype_table (i).srv_prvdr_add3--, vtype_table (i).srv_prvdr_city
					, vtype_table (i).srv_prvdr_state, vtype_table (i).srv_prvdr_zip, vtype_table (i).srv_prvdr_ctry_id, vtype_table (i).srv_prvdr_vat_reg_no, vtype_table (i).receiver_name,
					vtype_table (i).receiver_add1, vtype_table (i).receiver_add2, vtype_table (i).receiver_add3, vtype_table (i).receiver_city, vtype_table (i).receiver_state, vtype_table (i).receiver_ctry_id, vtype_table (i).receiver_zip, vtype_table (i).receiver_vat_reg_no,
					vtype_table (i).notify_party_name, vtype_table (i).notify_add1, vtype_table (i).notify_add2, vtype_table (i).notify_add3, vtype_table (i).notify_city, vtype_table (i).notify_state, vtype_table (i).notify_zip,
					vtype_table (i).notify_ctry_id, vtype_table (i).currency_id, vtype_table (i).invoiced_cost, vtype_table (i).master_bl_no, vtype_table (i).bl_count, vtype_table (i).origin_port_id, vtype_table (i).trans_origin_port_id, vtype_table (i).trans_dest_port_id,
					vtype_table (i).trans_final_dest_city_id, vtype_table (i).tax_id, vtype_table (i).scb_id, vtype_table (i).invoice_file_path, vtype_table (i).invoice_file_name, vtype_table (i).dest_port_id, vtype_table (i).final_dest_city_id, vtype_table (i).ship_mode_id,
					vtype_table (i).shiptype_id, vtype_table (i).vat_sentence_id, vtype_table (i).factory_id, vtype_table (i).incoterm_id, vtype_table (i).origin_ctry_id, vtype_table (i).dest_ctry_id, vtype_table (i).final_dest_ctry_id, vtype_table (i).market_user_grp_id,
					--PRB0046228 As per problem ticket
					CASE WHEN vtype_table (i).inv_version<>pkg_common_util.v_inb_inv_version_def THEN 2 ELSE vtype_table (i).invoice_status END, vtype_table (i).cmp_bl_count,
					vtype_table (i).weight_unit, vtype_table (i).volume_unit,
					CASE WHEN INSTR(vtype_table (i).notes,lv_misc_cost_notes)>0 THEN lv_misc_cost_notes ELSE NULL END||
					CASE WHEN vtype_table (i).invoice_status=6 THEN ' '||pkg_common_util.v_inb_bill_to_costmap_miss END
					, vtype_table (i).shipment_date, vtype_table (i).bl_no_check, vtype_table (i).container_no_check, pkg_common_util.v_inb_load_inv_comp, vtype_table (i).inv_version,
					pkg_common_util.v_y_status, SYSDATE, SYSDATE, v_modified_by, vtype_table (i).mcc_hub_id,
					vtype_table (i).srv_prvdr_city_id,vtype_table (i).est_pod_date,
					vtype_table (i).message_id, --<<WAVE2 Requirement >>----
					vtype_table (i).tax_level , vtype_table (i).tax_code_qualifier ,vtype_table (i).material_tax_code,vtype_table (i).material_tax_percentage,vtype_table (i).exchange_rate	,
					vtype_table (i).local_currency	,
					vtype_table (i).net_amount_include_tax,vtype_table (i).is_material_country,
					--Phase II
					vtype_table (i).sail_type_id,vtype_table (i).truck_invoice_identifier,
					--CR98
					vtype_table (i).service_provider_code, vtype_table (i).sail_type_check,--RFC136
                    extract( year from vtype_table (i).invoice_date), --RFC147
					vtype_table (i).service_level_id,
					vtype_table (i).service_type_id,
                    vtype_table (i).dest_railramp_port_id --GLC260
					);
			COMMIT;

				--count no.of records successfully inserted into table
				FOR i IN 1 .. vtype_table.COUNT
				LOOP
						v_no_of_rec_proces := v_no_of_rec_proces + SQL%BULK_ROWCOUNT (i);
				END LOOP;
		EXCEPTION
			WHEN OTHERS THEN
				FOR ind IN 1 .. SQL%BULK_EXCEPTIONS.COUNT
				LOOP
					v_idx := SQL%BULK_EXCEPTIONS (ind).ERROR_INDEX;
					v_errno := SQL%BULK_EXCEPTIONS (ind).ERROR_CODE;
					v_err_msg := SQLERRM (-v_errno);

					lt_idx:=gt_nt_failed_invoice1.COUNT;
					gt_nt_failed_invoice1.EXTEND;
					lt_idx:=lt_idx+1;

					gt_nt_failed_invoice1(lt_idx).invoice_no :=  vtype_table (v_idx).invoice_no;
					gt_nt_failed_invoice1(lt_idx).carrier_id := vtype_table (v_idx).carrier_id;
					gt_nt_failed_invoice1(lt_idx).inv_version:= vtype_table (v_idx).inv_version;
					gt_nt_failed_invoice1(lt_idx).message_id := vtype_table (v_idx).message_id;

					--log record into t_fia_error_log table for the failure records
					pkg_common_util.pr_error_log
					(
						p_event_id        => v_event_id,
						p_error_type      => pkg_common_util.v_technical_error,
						p_error_process   => pkg_common_util.v_inb_err_process_inld,
						p_invoice_no      => vtype_table (v_idx).invoice_no,
						p_carrier_id      => vtype_table (v_idx).carrier_id,
						p_log_level       => pkg_common_util.v_error_5,
						p_log_message     => v_err_msg||'-'||dbms_utility.format_error_backtrace,
						p_created_by      => pkg_common_util.v_procedure_name
					);
				END LOOP;
		END;
		COMMIT;

	    -- update status once invoices loaded into main tables.
		FORALL i IN 1 .. vtype_table.COUNT
		UPDATE	t_inb_inv_stg
		SET 	status = pkg_common_util.v_inb_load_inv_comp,
				modification_date = SYSDATE,
				last_modified_by = pkg_common_util.v_procedure_name,
				active_status = 'S' --- This column value is used to update the corresponding failed records in staging table
		WHERE   invoice_no = vtype_table (i).invoice_no
				AND carrier_id = vtype_table (i).carrier_id
				AND inv_version = vtype_table (i).inv_version
				AND status = pkg_common_util.v_inb_inv_preprocess_end
				AND message_id = vtype_table (i).message_id;
		COMMIT;
	END LOOP;

	CLOSE fetchstginvoices;

	-- log event into t_fia_event_log table with Completed status
	pkg_common_util.pr_event_log
	(
		p_event_id          => v_event_id,
		p_process_id        => v_process_id,
		p_proc_name         => pkg_common_util.v_procedure_name,
		p_no_of_rec_proce   => v_no_of_rec_proces,
		p_status            => pkg_common_util.v_status_end,
		p_process_name      => v_interface_name
	);
END;
-----------------------------------------------------
--
--
-----------------------------------------------------

PROCEDURE pr_load_container_level
IS
/*****************************************************************************************
  NAME:       PR_LOAD_CONTAINER_LEVEL
  PURPOSE:    This procedure is used to load container level data to invoice main table
  REVISIONS:
  VER            DATE                   AUTHOR             DESCRIPTION
  ---------  ----------            ---------------     ------------------------------------
  1.0        11/03/2015                 Suneeja         Created this Procedure.
************************************************************************ ***************/

	--get container level data from container stg table
	CURSOR fetchstgcontainers
	IS
	SELECT  invoice.inv_id,
			cont.carrier_id,
			cont.invoice_no,
			cont.container_no,
			cont.container_type_id,
			cont.cont_shpmt_volume,
			cont.cont_shpmt_weight,
			cont.inv_version,
			invoice.message_id,
            invoice.shiptype_id,
            invoice.master_bl_no
	FROM 	t_inb_inv_container_stg cont,
			t_inb_invoice invoice
	WHERE 	cont.invoice_no = invoice.invoice_no
			AND cont.carrier_id = invoice.carrier_id
			AND cont.inv_version = invoice.inv_version
			AND invoice.active_status = pkg_common_util.v_y_status
			AND invoice.status = pkg_common_util.v_inb_load_inv_comp
			AND cont.status = pkg_common_util.v_inb_inv_preprocess_end
			AND cont.message_id = invoice.message_id;

	TYPE type_table IS TABLE OF fetchstgcontainers%ROWTYPE 	 INDEX BY PLS_INTEGER;

	vtype_table   type_table;
	lv_count		NUMBER;
BEGIN
      pkg_common_util.v_procedure_name := 'PR_LOAD_CONTAINER_LEVEL';
      v_event_id := sq_event_id.NEXTVAL;
      v_no_of_rec_proces := 0;

      -- log event into t_fia_event_log table with Started status
      pkg_common_util.pr_event_log
	  (
         p_event_id          => v_event_id,
         p_process_id        => v_process_id,
         p_proc_name         => pkg_common_util.v_procedure_name,
         p_no_of_rec_proce   => v_no_of_rec_proces,
         p_status            => pkg_common_util.v_status_start,
         p_process_name      => v_interface_name
	   );

      --Bulk insert and commit data into final table for every 1000 records
      OPEN fetchstgcontainers;

      LOOP
         FETCH fetchstgcontainers  BULK COLLECT INTO vtype_table LIMIT pkg_common_util.v_batch_size;

         EXIT WHEN vtype_table.COUNT = 0;

        BEGIN
            FORALL i IN 1 .. vtype_table.COUNT SAVE EXCEPTIONS
            --INSERT /*+APPEND_VALUES*/ INTO t_inb_inv_container
			INSERT  INTO t_inb_inv_container
			   (
					inv_cont_id, inv_id, invoice_no, carrier_id, container_no, container_type_id,
					cont_shpmt_volume, cont_shpmt_weight, creation_date, modification_date, last_modified_by, status,
					inv_version, active_status,message_id
				)
				VALUES
				(
					seq_inb_inv_cont_id.NEXTVAL, vtype_table (i).inv_id, vtype_table (i).invoice_no, vtype_table (i).carrier_id,
					CASE WHEN vtype_table (i).shiptype_id=pkg_common_util.v_inb_shiptype_lcl THEN vtype_table (i).master_bl_no
                         ELSE vtype_table (i).container_no END ,--RFC 142
                    vtype_table (i).container_type_id, vtype_table (i).cont_shpmt_volume,
					vtype_table (i).cont_shpmt_weight, SYSDATE, SYSDATE, v_modified_by,
					pkg_common_util.v_inb_load_inv_cont_comp, vtype_table (i).inv_version, pkg_common_util.v_y_status,
					vtype_table (i).message_id
				);
            --count no.of records successfully inserted into table
            FOR i IN 1 .. vtype_table.COUNT
            LOOP
               v_no_of_rec_proces := v_no_of_rec_proces + SQL%BULK_ROWCOUNT (i);
            END LOOP;
        EXCEPTION
            WHEN OTHERS  THEN
               FOR ind IN 1 .. SQL%BULK_EXCEPTIONS.COUNT
               LOOP
					v_idx := SQL%BULK_EXCEPTIONS (ind).ERROR_INDEX;
					v_errno := SQL%BULK_EXCEPTIONS (ind).ERROR_CODE;
					v_err_msg := SQLERRM (-v_errno);

					lt_idx:=gt_nt_failed_invoice1.COUNT;
					gt_nt_failed_invoice1.EXTEND;
					lt_idx:=lt_idx+1;

					gt_nt_failed_invoice1(lt_idx).invoice_no :=  vtype_table (v_idx).invoice_no;
					gt_nt_failed_invoice1(lt_idx).carrier_id := vtype_table (v_idx).carrier_id;
					gt_nt_failed_invoice1(lt_idx).inv_version:= vtype_table (v_idx).inv_version;
					gt_nt_failed_invoice1(lt_idx).message_id:= vtype_table (v_idx).message_id;

                 --log record into t_fia_error_log table for the failure records
                  pkg_common_util.pr_error_log
				  (
                     p_event_id        => v_event_id,
                     p_error_type      => pkg_common_util.v_technical_error,
                     p_error_process   => pkg_common_util.v_inb_err_process_inld,
                     p_invoice_no      => vtype_table (v_idx).invoice_no,
                     p_carrier_id      => vtype_table (v_idx).carrier_id,
                     p_log_level       => pkg_common_util.v_error_5,
                     p_log_message     => v_err_msg||'-'||dbms_utility.format_error_backtrace,
                     p_created_by      => pkg_common_util.v_procedure_name
				   );
               END LOOP;
         END;

         COMMIT;
      END LOOP;

      CLOSE fetchstgcontainers;

      -- log event into t_fia_event_log table with Completed status
      pkg_common_util.pr_event_log (
         p_event_id          => v_event_id,
         p_process_id        => v_process_id,
         p_proc_name         => pkg_common_util.v_procedure_name,
         p_no_of_rec_proce   => v_no_of_rec_proces,
         p_status            => pkg_common_util.v_status_end,
         p_process_name      => v_interface_name);
END;
---------------------------------------------------------

PROCEDURE pr_load_bl_level
IS
/*****************************************************************************************
  NAME:       PR_LOAD_BL_LEVEL
  PURPOSE:    This procedure is used to load bl level data to invoice main table
  REVISIONS:
  VER            DATE                   AUTHOR             DESCRIPTION
  ---------  ----------            ---------------     ------------------------------------
  1.0        11/03/2015                 Suneeja         Created this Procedure.
************************************************************************ ***************/
	--get bl level data from bl stg table
	CURSOR fetchstgbls
	IS
	 SELECT invoice.inv_id,
			bl.invoice_no,
			bl.carrier_id,
			bl.bl_no,
			bl.bl_shpmt_volume,
			bl.bl_shpmt_weight,
			bl.inv_version,
			invoice.message_id
	FROM 	t_inb_inv_bl_stg bl,
			t_inb_invoice invoice
	WHERE   bl.invoice_no = invoice.invoice_no
			AND bl.carrier_id = invoice.carrier_id
			AND bl.inv_version = invoice.inv_version
			AND invoice.active_status = pkg_common_util.v_y_status
			AND invoice.status = pkg_common_util.v_inb_load_inv_comp
			AND bl.status = pkg_common_util.v_inb_inv_preprocess_end
			AND bl.message_id = invoice.message_id;

	TYPE type_table IS TABLE OF fetchstgbls%ROWTYPE INDEX BY PLS_INTEGER;
	vtype_table   type_table;

BEGIN
      pkg_common_util.v_procedure_name := 'PR_LOAD_BL_LEVEL';
      v_event_id := sq_event_id.NEXTVAL;
      v_no_of_rec_proces := 0;

      -- log event into t_fia_event_log table with Started status
      pkg_common_util.pr_event_log (
         p_event_id          => v_event_id,
         p_process_id        => v_process_id,
         p_proc_name         => pkg_common_util.v_procedure_name,
         p_no_of_rec_proce   => v_no_of_rec_proces,
         p_status            => pkg_common_util.v_status_start,
         p_process_name      => v_interface_name);

      --Bulk insert and commit data into final table for every 1000 records
      OPEN fetchstgbls;

      LOOP
         FETCH fetchstgbls BULK COLLECT INTO vtype_table LIMIT pkg_common_util.v_batch_size;

         EXIT WHEN vtype_table.COUNT = 0;

         BEGIN
            FORALL i IN 1 .. vtype_table.COUNT SAVE EXCEPTIONS
		   --INSERT /*+APPEND_VALUES*/ INTO t_inb_inv_bl
		   INSERT INTO t_inb_inv_bl
		   (
				inv_bl_id, inv_id, invoice_no, carrier_id, bl_no, bl_shpmt_volume, bl_shpmt_weight, creation_date,
				modification_date, last_modified_by, status, inv_version, active_status,message_id
				)
		   VALUES (
					seq_inb_inv_bl_id.NEXTVAL, vtype_table (i).inv_id, vtype_table (i).invoice_no, vtype_table (i).carrier_id,
					vtype_table (i).bl_no, vtype_table (i).bl_shpmt_volume, vtype_table (i).bl_shpmt_weight, SYSDATE, SYSDATE,
					v_modified_by, pkg_common_util.v_inb_load_inv_bl_comp, vtype_table (i).inv_version,
					pkg_common_util.v_y_status,
					vtype_table (i).message_id
				  );
            --count no.of records successfully inserted into table
            FOR i IN 1 .. vtype_table.COUNT
            LOOP
               v_no_of_rec_proces := v_no_of_rec_proces + SQL%BULK_ROWCOUNT (i);
            END LOOP;
        EXCEPTION
            WHEN OTHERS THEN
				FOR ind IN 1 .. SQL%BULK_EXCEPTIONS.COUNT
				LOOP
					  v_idx := SQL%BULK_EXCEPTIONS (ind).ERROR_INDEX;
					  v_errno := SQL%BULK_EXCEPTIONS (ind).ERROR_CODE;
					  v_err_msg := SQLERRM (-v_errno);

						lt_idx:=gt_nt_failed_invoice1.COUNT;
						gt_nt_failed_invoice1.EXTEND;
						lt_idx:=lt_idx+1;

						gt_nt_failed_invoice1(lt_idx).invoice_no :=  vtype_table (v_idx).invoice_no;
						gt_nt_failed_invoice1(lt_idx).carrier_id := vtype_table (v_idx).carrier_id;
						gt_nt_failed_invoice1(lt_idx).inv_version:= vtype_table (v_idx).inv_version;
						gt_nt_failed_invoice1(lt_idx).message_id := vtype_table (v_idx).message_id;

                  --log record into t_fia_error_log table for the failure records
					  pkg_common_util.pr_error_log (
						 p_event_id        => v_event_id,
						 p_error_type      => pkg_common_util.v_technical_error,
						 p_error_process   => pkg_common_util.v_inb_err_process_inld,
						 p_invoice_no      => vtype_table (v_idx).invoice_no,
						 p_carrier_id      => vtype_table (v_idx).carrier_id,
						 p_log_level       => pkg_common_util.v_error_5,
						 p_log_message     => v_err_msg||'-'||dbms_utility.format_error_backtrace,
						 p_created_by      => pkg_common_util.v_procedure_name);
               END LOOP;
        END;

        COMMIT;
    END LOOP;

    CLOSE fetchstgbls;

    -- log event into t_fia_event_log table with Completed status
    pkg_common_util.pr_event_log
	(
         p_event_id          => v_event_id,
         p_process_id        => v_process_id,
         p_proc_name         => pkg_common_util.v_procedure_name,
         p_no_of_rec_proce   => v_no_of_rec_proces,
         p_status            => pkg_common_util.v_status_end,
         p_process_name      => v_interface_name
	);
END;


PROCEDURE pr_load_so_level
IS
/*****************************************************************************************
  NAME:       pr_load_so_level
  PURPOSE:    This procedure is used to load bl level data to invoice main table
  REVISIONS:
  VER            DATE                   AUTHOR             DESCRIPTION
  ---------  ----------            ---------------     ------------------------------------
  1.0        04/25/2017                 Jwala         Created this Procedure.
************************************************************************ ***************/
	--get so level data from so stg table
	CURSOR fetchstgsos
	IS
	 SELECT invoice.inv_id,
			so.invoice_no,
			so.carrier_id,
			so.bl_no,
			so.origin_port_id,
			so.destination_port_id,
			so.origin_ctry_id,
			so.dest_ctry_id,
			so.inv_version,
			so.fcr_date,
			so.no_of_cartons,
			invoice.message_id,
			so.so_no
	FROM 	t_inb_inv_so_stg so,
			t_inb_invoice invoice
	WHERE   so.invoice_no = invoice.invoice_no
			AND so.carrier_id = invoice.carrier_id
			AND so.inv_version = invoice.inv_version
			AND invoice.active_status = pkg_common_util.v_y_status
			AND invoice.status = pkg_common_util.v_inb_load_inv_comp
			AND so.status = pkg_common_util.v_inb_inv_preprocess_end
			AND so.message_id = invoice.message_id;

	TYPE type_table IS TABLE OF fetchstgsos%ROWTYPE INDEX BY PLS_INTEGER;
	vtype_table   type_table;

BEGIN
      pkg_common_util.v_procedure_name := 'PR_LOAD_SO_LEVEL';
      v_event_id := sq_event_id.NEXTVAL;
      v_no_of_rec_proces := 0;

      -- log event into t_fia_event_log table with Started status
      pkg_common_util.pr_event_log (
         p_event_id          => v_event_id,
         p_process_id        => v_process_id,
         p_proc_name         => pkg_common_util.v_procedure_name,
         p_no_of_rec_proce   => v_no_of_rec_proces,
         p_status            => pkg_common_util.v_status_start,
         p_process_name      => v_interface_name);

      --Bulk insert and commit data into final table for every 1000 records
      OPEN fetchstgsos;

      LOOP
         FETCH fetchstgsos BULK COLLECT INTO vtype_table LIMIT pkg_common_util.v_batch_size;

         EXIT WHEN vtype_table.COUNT = 0;

         BEGIN
            FORALL i IN 1 .. vtype_table.COUNT SAVE EXCEPTIONS
		   --INSERT /*+APPEND_VALUES*/ INTO t_inb_inv_bl
		   INSERT INTO t_inb_inv_so
		   (
				inv_so_id, inv_id, invoice_no, carrier_id, bl_no, origin_port_id, destination_port_id, creation_date,
				modification_date, last_modified_by, status, inv_version, active_status,message_id,fcr_date,no_of_cartons,
				dest_ctry_id,origin_ctry_id,so_no
				)
		   VALUES (
					seq_inb_inv_so_id.NEXTVAL, vtype_table (i).inv_id, vtype_table (i).invoice_no, vtype_table (i).carrier_id,
					vtype_table (i).bl_no, vtype_table (i).origin_port_id, vtype_table (i).destination_port_id, SYSDATE, SYSDATE,
					v_modified_by, pkg_common_util.v_inb_load_inv_so_comp, vtype_table (i).inv_version,
					pkg_common_util.v_y_status,
					vtype_table (i).message_id,vtype_table (i).fcr_date, vtype_table (i).no_of_cartons,
					vtype_table (i).dest_ctry_id,vtype_table (i).origin_ctry_id,vtype_table (i).so_no
				  );
            --count no.of records successfully inserted into table
            FOR i IN 1 .. vtype_table.COUNT
            LOOP
               v_no_of_rec_proces := v_no_of_rec_proces + SQL%BULK_ROWCOUNT (i);
            END LOOP;
        EXCEPTION
            WHEN OTHERS THEN
				FOR ind IN 1 .. SQL%BULK_EXCEPTIONS.COUNT
				LOOP
					  v_idx := SQL%BULK_EXCEPTIONS (ind).ERROR_INDEX;
					  v_errno := SQL%BULK_EXCEPTIONS (ind).ERROR_CODE;
					  v_err_msg := SQLERRM (-v_errno);

						lt_idx:=gt_nt_failed_invoice1.COUNT;
						gt_nt_failed_invoice1.EXTEND;
						lt_idx:=lt_idx+1;

						gt_nt_failed_invoice1(lt_idx).invoice_no :=  vtype_table (v_idx).invoice_no;
						gt_nt_failed_invoice1(lt_idx).carrier_id := vtype_table (v_idx).carrier_id;
						gt_nt_failed_invoice1(lt_idx).inv_version:= vtype_table (v_idx).inv_version;
						gt_nt_failed_invoice1(lt_idx).message_id := vtype_table (v_idx).message_id;

                  --log record into t_fia_error_log table for the failure records
					  pkg_common_util.pr_error_log (
						 p_event_id        => v_event_id,
						 p_error_type      => pkg_common_util.v_technical_error,
						 p_error_process   => pkg_common_util.v_inb_err_process_inld,
						 p_invoice_no      => vtype_table (v_idx).invoice_no,
						 p_carrier_id      => vtype_table (v_idx).carrier_id,
						 p_log_level       => pkg_common_util.v_error_5,
						 p_log_message     => v_err_msg||'-'||dbms_utility.format_error_backtrace,
						 p_created_by      => pkg_common_util.v_procedure_name);
               END LOOP;
        END;

        COMMIT;
    END LOOP;

    CLOSE fetchstgsos;

    -- log event into t_fia_event_log table with Completed status
    pkg_common_util.pr_event_log
	(
         p_event_id          => v_event_id,
         p_process_id        => v_process_id,
         p_proc_name         => pkg_common_util.v_procedure_name,
         p_no_of_rec_proce   => v_no_of_rec_proces,
         p_status            => pkg_common_util.v_status_end,
         p_process_name      => v_interface_name
	);
END;


---------------------------------
PROCEDURE pr_load_lineitem_level
IS
lv_shipment_days			NUMBER;
lr_fia_conf_rec				t_fia_config%ROWTYPE;
  /*****************************************************************************************
	  NAME:       PR_LOAD_LINEITEM_LEVEL
	  PURPOSE:    This procedure is used to load line item level data to invoice main table
	  REVISIONS:
	  VER            DATE                   AUTHOR             DESCRIPTION
	  ---------  ----------            ---------------     ------------------------------------
	  1.0        11/03/2015                 Suneeja         Created this Procedure.
   ***************************************************************************************/

	--get container line items from line item stg table
	CURSOR fetchstgcontlineitems
	IS
	SELECT  invoice.inv_id,
            invoice.shiptype_id,
            invoice.master_bl_no,
			cont.inv_cont_id,
			lineitem.invoice_no,
			lineitem.carrier_id,
			lineitem.container_bl_identifier,
			lineitem.container_bl_no,
			lineitem.cost_type_id,
			lineitem.oncarriage_trans_mode,
			lineitem.oth_chrg_from_date,
			lineitem.oth_chrg_to_date,
			lineitem.chargeable_days,
			nvl(lineitem.split_ratio,1)split_ratio,
			lineitem.rate,
			lineitem.rate_qualifier,
			lineitem.qty,
			lineitem.currency_id,
			lineitem.container_no_costtype_check,
			lineitem.invoiced_cost,
			lineitem.status,
			lineitem.inv_version,
			lineitem.active_status,
			lineitem.creation_date,
			lineitem.modification_date,
			lineitem.last_modified_by,
			cont.message_id, --<<WAVE2 Requirement >>----
			lineitem.tax_code_qualifier ,
			lineitem.material_tax_code,
			lineitem.material_tax_percentage,
			lineitem.net_amount_include_tax,
			lineitem.net_amount_in_local_currency,
			lineitem.cost_type_code
	FROM 	t_inb_inv_line_item_stg lineitem,
			t_inb_invoice invoice,
			t_inb_inv_container cont
	WHERE     invoice.invoice_no = lineitem.invoice_no
			AND invoice.carrier_id = lineitem.carrier_id
			AND invoice.inv_version = lineitem.inv_version
			AND invoice.active_status = pkg_common_util.v_y_status
			AND invoice.status = pkg_common_util.v_inb_load_inv_comp
			AND invoice.inv_id = cont.inv_id
			AND cont.container_no = CASE WHEN invoice.shiptype_id=pkg_common_util.v_inb_shiptype_lcl THEN invoice.master_bl_no
                                    ELSE lineitem.container_bl_no END --RFC 142
			AND lineitem.status = pkg_common_util.v_inb_inv_preprocess_end
			AND lineitem.container_bl_identifier = pkg_common_util.v_container_indicator
			AND cont.message_id = invoice.message_id
			AND cont.message_id = lineitem.message_id;

	TYPE type_fetchstgcontlineitems IS TABLE OF fetchstgcontlineitems%ROWTYPE 	INDEX BY PLS_INTEGER;

	vtype_fetchstgcontlineitems   type_fetchstgcontlineitems;

	--get bl line item from line item stg table
	CURSOR fetchblstglineitems
	IS
	SELECT	invoice.inv_id,
			bl.inv_bl_id,
			lineitem.invoice_no,
			lineitem.carrier_id,
			lineitem.container_bl_identifier,
			lineitem.container_bl_no,
			lineitem.cost_type_id,
			lineitem.oncarriage_trans_mode,
			lineitem.oth_chrg_from_date,
			lineitem.oth_chrg_to_date,
			lineitem.chargeable_days,
			nvl(lineitem.split_ratio,1)split_ratio,
			lineitem.rate,
			lineitem.rate_qualifier,
			lineitem.qty,
			lineitem.currency_id,
			lineitem.bl_no_costtype_check,
			lineitem.invoiced_cost,
			lineitem.status,
			lineitem.inv_version,
			lineitem.active_status,
			lineitem.creation_date,
			lineitem.modification_date,
			lineitem.last_modified_by,
			bl.message_id,--<<WAVE2 Requirement >>----
			lineitem.tax_code_qualifier ,
			lineitem.material_tax_code,
			lineitem.material_tax_percentage,
			lineitem.net_amount_include_tax,
			lineitem.net_amount_in_local_currency,
			--Phase II
			lineitem.ata_flag		,
			lineitem.actual_weight	,
			lineitem.actual_weight_qualifier	,
			lineitem.chargeable_weight	,
			lineitem.chargeable_weight_qualifier ,
			lineitem.volume						,
			lineitem.volume_qualifier,
			lineitem.cost_type_code
	FROM	t_inb_inv_line_item_stg lineitem,
			t_inb_invoice invoice,
			t_inb_inv_bl bl
	WHERE     invoice.invoice_no = lineitem.invoice_no
			AND invoice.carrier_id = lineitem.carrier_id
			AND invoice.inv_version = lineitem.inv_version
			AND invoice.active_status = pkg_common_util.v_y_status
			AND invoice.status = pkg_common_util.v_inb_load_inv_comp
			AND invoice.inv_id = bl.inv_id
			AND bl.bl_no = lineitem.container_bl_no
			AND lineitem.status = pkg_common_util.v_inb_inv_preprocess_end
			AND lineitem.container_bl_identifier = pkg_common_util.v_bl_indicator
			AND invoice.message_id = bl.message_id
			AND bl.message_id = lineitem.message_id;

	TYPE type_fetchblstglineitems IS TABLE OF fetchblstglineitems%ROWTYPE INDEX BY PLS_INTEGER;

	vtype_fetchblstglineitems     type_fetchblstglineitems;

	--get SO line item from line item stg table --Phase II
	CURSOR fetchsostglineitems
	IS
	SELECT	invoice.inv_id,
			so.inv_so_id,
			lineitem.invoice_no,
			lineitem.carrier_id,
			lineitem.container_bl_identifier,
			lineitem.container_bl_no,
			lineitem.cost_type_id,
			lineitem.oncarriage_trans_mode,
			lineitem.oth_chrg_from_date,
			lineitem.oth_chrg_to_date,
			lineitem.chargeable_days,
			lineitem.split_ratio,
			lineitem.rate,
			lineitem.rate_qualifier,
			lineitem.qty,
			lineitem.currency_id,
			lineitem.so_no_costtype_check,
			lineitem.invoiced_cost,
			lineitem.status,
			lineitem.inv_version,
			lineitem.active_status,
			lineitem.creation_date,
			lineitem.modification_date,
			lineitem.last_modified_by,
			so.message_id,--<<WAVE2 Requirement >>----
			lineitem.tax_code_qualifier ,
			lineitem.material_tax_code,
			lineitem.material_tax_percentage,
			lineitem.net_amount_include_tax,
			lineitem.net_amount_in_local_currency,
			--Phase II
			lineitem.ata_flag		,
			lineitem.actual_weight	,
			lineitem.actual_weight_qualifier	,
			lineitem.chargeable_weight	,
			lineitem.chargeable_weight_qualifier ,
			lineitem.volume						,
			lineitem.volume_qualifier,
			lineitem.cost_type_code
	FROM	t_inb_inv_line_item_stg lineitem,
			t_inb_invoice invoice,
			t_inb_inv_so so
	WHERE     invoice.invoice_no = lineitem.invoice_no
			AND invoice.carrier_id = lineitem.carrier_id
			AND invoice.inv_version = lineitem.inv_version
			AND invoice.active_status = pkg_common_util.v_y_status
			AND invoice.status = pkg_common_util.v_inb_load_inv_comp
			AND invoice.inv_id = so.inv_id
			AND so.so_no = lineitem.container_bl_no
			AND lineitem.status = pkg_common_util.v_inb_inv_preprocess_end
			AND lineitem.container_bl_identifier = pkg_common_util.v_so_indicator
			AND invoice.message_id = so.message_id
			AND so.message_id = lineitem.message_id;

	TYPE type_fetchsostglineitems IS TABLE OF fetchsostglineitems%ROWTYPE INDEX BY PLS_INTEGER;

	vtype_fetchsostglineitems     type_fetchsostglineitems;

BEGIN
	pkg_common_util.v_procedure_name := 'PR_LOAD_LINEITEM_LEVEL';
	v_event_id := sq_event_id.NEXTVAL;
	v_no_of_rec_proces := 0;
 lv_shipment_days:=NVL(lr_fia_conf_rec.key_value,30);
      -- log event into t_fia_event_log table with Started status
	pkg_common_util.pr_event_log
	(
		 p_event_id          => v_event_id,
		 p_process_id        => v_process_id,
		 p_proc_name         => pkg_common_util.v_procedure_name,
		 p_no_of_rec_proce   => v_no_of_rec_proces,
		 p_status            => pkg_common_util.v_status_start,
		 p_process_name      => v_interface_name
	);

    --Bulk insert and commit data into final table for every 1000 records
    OPEN fetchstgcontlineitems;

    LOOP
         FETCH fetchstgcontlineitems BULK COLLECT INTO vtype_fetchstgcontlineitems LIMIT 40000;

         EXIT WHEN vtype_fetchstgcontlineitems.COUNT = 0;

         BEGIN
		  dbms_output.put_line('CHECK 112 : '||lv_costtypes_code_val||' Shipment days: '||lv_shipment_days);
            FORALL i IN 1 .. vtype_fetchstgcontlineitems.COUNT SAVE EXCEPTIONS
               --INSERT /*+APPEND_VALUES*/ INTO t_inb_inv_cont_line_item
			    INSERT INTO t_inb_inv_cont_line_item
				(
					cont_lne_itm_id, inv_id, inv_cont_id, invoice_no, carrier_id, container_no, cost_type_id, oncarriage_trans_mode,
					oth_chrg_from_date, oth_chrg_to_date, chargeable_days, split_ratio, rate, rate_qualifier, qty, currency_id,
					container_no_costtype_check, invoiced_cost, creation_date, modification_date, last_modified_by,
					status, inv_version, active_status,message_id,--<<WAVE2 Requirement >>----
					tax_code_qualifier,material_tax_code,material_tax_percentage,net_amount_include_tax,net_amount_in_local_currency,
					cost_type_code
				)
				VALUES (
						seq_inb_inv_cont_lne_itm_id.NEXTVAL, vtype_fetchstgcontlineitems (i).inv_id,
						vtype_fetchstgcontlineitems (i).inv_cont_id, vtype_fetchstgcontlineitems (i).invoice_no,
						vtype_fetchstgcontlineitems (i).carrier_id,
                        CASE WHEN vtype_fetchstgcontlineitems (i).shiptype_id=pkg_common_util.v_inb_shiptype_lcl THEN vtype_fetchstgcontlineitems (i).master_bl_no
                             ELSE vtype_fetchstgcontlineitems (i).container_bl_no END, --RFC 142
						vtype_fetchstgcontlineitems (i).cost_type_id,
						--CR 131 --Moved out from Release
						--CASE WHEN vtype_fetchstgcontlineitems (i).oncarriage_trans_mode='Rail/Truck' THEN 'Rail'
							-- WHEN vtype_fetchstgcontlineitems (i).oncarriage_trans_mode='Barge/Truck' THEN 'Barge' ELSE
							-- vtype_fetchstgcontlineitems (i).oncarriage_trans_mode END
							 vtype_fetchstgcontlineitems (i).oncarriage_trans_mode,
						vtype_fetchstgcontlineitems (i).oth_chrg_from_date, vtype_fetchstgcontlineitems (i).oth_chrg_to_date,
						vtype_fetchstgcontlineitems (i).chargeable_days, vtype_fetchstgcontlineitems (i).split_ratio,
						vtype_fetchstgcontlineitems (i).rate, vtype_fetchstgcontlineitems (i).rate_qualifier,
						vtype_fetchstgcontlineitems (i).qty, vtype_fetchstgcontlineitems (i).currency_id,
						vtype_fetchstgcontlineitems (i).container_no_costtype_check, vtype_fetchstgcontlineitems (i).invoiced_cost,
						SYSDATE, SYSDATE, v_modified_by, pkg_common_util.v_inb_load_inv_itemln_comp,
						vtype_fetchstgcontlineitems (i).inv_version, pkg_common_util.v_y_status,
						vtype_fetchstgcontlineitems (i).message_id,--<<WAVE2 Requirement >>----
						vtype_fetchstgcontlineitems (i).tax_code_qualifier,
						vtype_fetchstgcontlineitems (i).material_tax_code,
						vtype_fetchstgcontlineitems (i).material_tax_percentage,
						vtype_fetchstgcontlineitems (i).net_amount_include_tax,
						vtype_fetchstgcontlineitems (i).net_amount_in_local_currency,
						vtype_fetchstgcontlineitems (i).cost_type_code
						);

            --count no.of records successfully inserted into table
            FOR i IN 1 .. vtype_fetchstgcontlineitems.COUNT
            LOOP
               v_no_of_rec_proces := v_no_of_rec_proces + SQL%BULK_ROWCOUNT (i);
            END LOOP;
        EXCEPTION
            WHEN OTHERS THEN
               FOR ind IN 1 .. SQL%BULK_EXCEPTIONS.COUNT
               LOOP
					v_idx := SQL%BULK_EXCEPTIONS (ind).ERROR_INDEX;
					v_errno := SQL%BULK_EXCEPTIONS (ind).ERROR_CODE;
					v_err_msg := SQLERRM (-v_errno);

					lt_idx:=gt_nt_failed_invoice1.COUNT;
					gt_nt_failed_invoice1.EXTEND;
					lt_idx:=lt_idx+1;

					gt_nt_failed_invoice1(lt_idx).invoice_no :=  vtype_fetchstgcontlineitems (v_idx).invoice_no;
					gt_nt_failed_invoice1(lt_idx).carrier_id := vtype_fetchstgcontlineitems (v_idx).carrier_id;
					gt_nt_failed_invoice1(lt_idx).inv_version:= vtype_fetchstgcontlineitems (v_idx).inv_version;
					gt_nt_failed_invoice1(lt_idx).message_id := vtype_fetchstgcontlineitems (v_idx).message_id;

				  --log record into t_fia_error_log table for the failure records
				  pkg_common_util.pr_error_log (
					 p_event_id        => v_event_id,
					 p_error_type      => pkg_common_util.v_technical_error,
					 p_error_process   => pkg_common_util.v_inb_err_process_inld,
					 p_invoice_no      => vtype_fetchstgcontlineitems (v_idx).invoice_no,
					 p_carrier_id      => vtype_fetchstgcontlineitems (v_idx).carrier_id,
					 p_log_level       => pkg_common_util.v_error_5,
					 p_log_message     => v_err_msg||'-'||dbms_utility.format_error_backtrace,--||vtype_fetchstgcontlineitems (v_idx).container_bl_no||'-'||vtype_fetchstgcontlineitems (v_idx).cost_type_id,
					 p_created_by      => pkg_common_util.v_procedure_name);
               END LOOP;
        END;
		
		FORALL i IN 1 .. vtype_fetchstgcontlineitems.COUNT
 update t_inb_inv_cont_line_item
set service_type=(select service_type from 
(select * from t_inb_container tic where tic.container_no in 
(select container_no from t_inb_inv_cont_line_item tiic where tiic.inv_id=vtype_fetchstgcontlineitems(i).inv_id
and tiic.active_status=pkg_common_util.v_y_status
and tiic.cost_type_id=2)
and shipment_id in
(select shipment_id from t_inb_shipment tis
where tis.pod_ctry_id in (select inv.dest_ctry_id from t_inb_invoice inv where inv.inv_id=vtype_fetchstgcontlineitems(i).inv_id
and inv.inv_version=pkg_common_util.v_inb_inv_version_def
and inv.shipment_date between tis.shipped_date-lv_shipment_days 
and tis.shipped_date+lv_shipment_days)
and tis.active_status=pkg_common_util.v_y_status)
order by tic.shpt_id desc)
where rownum<=1)
where inv_id=vtype_fetchstgcontlineitems(i).inv_id;
    COMMIT;
    END LOOP;
    CLOSE fetchstgcontlineitems;


	OPEN fetchblstglineitems;
	LOOP
		FETCH fetchblstglineitems 	BULK COLLECT INTO vtype_fetchblstglineitems 	LIMIT 40000;

		EXIT WHEN vtype_fetchblstglineitems.COUNT = 0;

		BEGIN
			FORALL i IN 1 .. vtype_fetchblstglineitems.COUNT SAVE EXCEPTIONS
			--INSERT /*+APPEND_VALUES*/ INTO t_inb_inv_bl_line_item
			INSERT INTO t_inb_inv_bl_line_item
			(
			    bl_lne_itm_id,
				inv_id, inv_bl_id, invoice_no, carrier_id, bl_no, cost_type_id, oncarriage_trans_mode, oth_chrg_from_date,
				oth_chrg_to_date, chargeable_days, split_ratio, rate, rate_qualifier, qty, currency_id, bl_no_costtype_check,
				invoiced_cost, creation_date, modification_date, last_modified_by, status, inv_version, active_status,
				message_id,--<<WAVE2 Requirement >>----
				tax_code_qualifier,material_tax_code,material_tax_percentage,net_amount_include_tax,net_amount_in_local_currency,
				--Phase II
				ata_flag, actual_weight, actual_weight_qualifier, chargeable_weight, chargeable_weight_qualifier, volume, volume_qualifier,
				cost_type_code
			)
			VALUES (
					seq_inb_inv_bl_lne_itm_id.NEXTVAL, vtype_fetchblstglineitems (i).inv_id,
					vtype_fetchblstglineitems (i).inv_bl_id, vtype_fetchblstglineitems (i).invoice_no,
					vtype_fetchblstglineitems (i).carrier_id, vtype_fetchblstglineitems (i).container_bl_no,
					vtype_fetchblstglineitems (i).cost_type_id, vtype_fetchblstglineitems (i).oncarriage_trans_mode,
					vtype_fetchblstglineitems (i).oth_chrg_from_date, vtype_fetchblstglineitems (i).oth_chrg_to_date,
					vtype_fetchblstglineitems (i).chargeable_days, vtype_fetchblstglineitems (i).split_ratio,
					vtype_fetchblstglineitems (i).rate, vtype_fetchblstglineitems (i).rate_qualifier,
					vtype_fetchblstglineitems (i).qty, vtype_fetchblstglineitems (i).currency_id,
					vtype_fetchblstglineitems (i).bl_no_costtype_check, vtype_fetchblstglineitems (i).invoiced_cost,
					SYSDATE, SYSDATE, v_modified_by, pkg_common_util.v_inb_load_inv_itemln_comp,
					vtype_fetchblstglineitems (i).inv_version, pkg_common_util.v_y_status,
					vtype_fetchblstglineitems (i).message_id, --<<WAVE2 Requirement >>----
					vtype_fetchblstglineitems (i).tax_code_qualifier,
					vtype_fetchblstglineitems (i).material_tax_code,
					vtype_fetchblstglineitems (i).material_tax_percentage,
					vtype_fetchblstglineitems (i).net_amount_include_tax,
					vtype_fetchblstglineitems (i).net_amount_in_local_currency,
					--Phase II
					vtype_fetchblstglineitems (i).ata_flag,
					vtype_fetchblstglineitems (i).actual_weight,
					vtype_fetchblstglineitems (i).actual_weight_qualifier,
					vtype_fetchblstglineitems (i).chargeable_weight,
					vtype_fetchblstglineitems (i).chargeable_weight_qualifier,
					vtype_fetchblstglineitems (i).volume,
					vtype_fetchblstglineitems (i).volume_qualifier,
					vtype_fetchblstglineitems (i).cost_type_code
					);
			COMMIT;
			--count no.of records successfully inserted into table
			FOR i IN 1 .. vtype_fetchblstglineitems.COUNT
			LOOP
				v_no_of_rec_proces := v_no_of_rec_proces + SQL%BULK_ROWCOUNT (i);
			END LOOP;
		EXCEPTION
			WHEN OTHERS THEN
				FOR ind IN 1 .. SQL%BULK_EXCEPTIONS.COUNT
				LOOP
					v_idx := SQL%BULK_EXCEPTIONS (ind).ERROR_INDEX;
					v_errno := SQL%BULK_EXCEPTIONS (ind).ERROR_CODE;
					v_err_msg := SQLERRM (-v_errno);

					lt_idx:=gt_nt_failed_invoice1.COUNT;
					gt_nt_failed_invoice1.EXTEND;
					lt_idx:=lt_idx+1;

					gt_nt_failed_invoice1(lt_idx).invoice_no :=  vtype_fetchblstglineitems (v_idx).invoice_no;
					gt_nt_failed_invoice1(lt_idx).carrier_id := vtype_fetchblstglineitems (v_idx).carrier_id;
					gt_nt_failed_invoice1(lt_idx).inv_version:= vtype_fetchblstglineitems (v_idx).inv_version;
					gt_nt_failed_invoice1(lt_idx).message_id := vtype_fetchblstglineitems (v_idx).message_id;

					--log record into t_fia_error_log table for the failure records
					pkg_common_util.pr_error_log
					(
						p_event_id        => v_event_id,
						p_error_type      => pkg_common_util.v_technical_error,
						p_error_process   => pkg_common_util.v_inb_err_process_inld,
						p_invoice_no      => vtype_fetchblstglineitems (v_idx).invoice_no,
						p_carrier_id      => vtype_fetchblstglineitems (v_idx).carrier_id,
						p_log_level       => pkg_common_util.v_error_5,
						p_log_message     => v_err_msg||'-'||dbms_utility.format_error_backtrace,
						p_created_by      => pkg_common_util.v_procedure_name
					);
				END LOOP;
		END;

		COMMIT;
	END LOOP;

	CLOSE fetchblstglineitems;

	--Phase II
	OPEN fetchsostglineitems;
	LOOP
		FETCH fetchsostglineitems 	BULK COLLECT INTO vtype_fetchsostglineitems 	LIMIT 40000;

		EXIT WHEN vtype_fetchsostglineitems.COUNT = 0;

		BEGIN
			FORALL i IN 1 .. vtype_fetchsostglineitems.COUNT SAVE EXCEPTIONS
			--INSERT /*+APPEND_VALUES*/ INTO t_inb_inv_bl_line_item
			INSERT INTO t_inb_inv_so_line_item
			(
			    so_lne_itm_id,
				inv_id, inv_so_id, invoice_no, carrier_id, so_no, cost_type_id, --oncarriage_trans_mode, oth_chrg_from_date,oth_chrg_to_date,
				chargeable_days,
				split_ratio, rate, rate_qualifier,qty,  currency_id, so_no_costtype_check,
				invoiced_cost, creation_date, modification_date, last_modified_by, status, inv_version, active_status,
				message_id,--<<WAVE2 Requirement >>----
				tax_code_qualifier,material_tax_code,material_tax_percentage,net_amount_include_tax,net_amount_in_local_currency,
				--Phase II
				ata_flag, actual_weight, actual_weight_qualifier, chargeable_weight, chargeable_weight_qualifier, volume, volume_qualifier,
				cost_type_code
			)
			VALUES (
					seq_inb_so_lne_itm_id.NEXTVAL, vtype_fetchsostglineitems (i).inv_id,
					vtype_fetchsostglineitems (i).inv_so_id, vtype_fetchsostglineitems (i).invoice_no,
					vtype_fetchsostglineitems (i).carrier_id, vtype_fetchsostglineitems (i).container_bl_no,
					vtype_fetchsostglineitems (i).cost_type_id,-- vtype_fetchsostglineitems (i).oncarriage_trans_mode,
					--vtype_fetchsostglineitems (i).oth_chrg_from_date, vtype_fetchsostglineitems (i).oth_chrg_to_date,
					vtype_fetchsostglineitems (i).chargeable_days,
					vtype_fetchsostglineitems (i).split_ratio,
					vtype_fetchsostglineitems (i).rate, vtype_fetchsostglineitems (i).rate_qualifier,
					vtype_fetchsostglineitems (i).qty, vtype_fetchsostglineitems (i).currency_id,
					vtype_fetchsostglineitems (i).so_no_costtype_check, vtype_fetchsostglineitems (i).invoiced_cost,
					SYSDATE, SYSDATE, v_modified_by, pkg_common_util.v_inb_load_inv_itemln_comp,
					vtype_fetchsostglineitems (i).inv_version, pkg_common_util.v_y_status,
					vtype_fetchsostglineitems (i).message_id, --<<WAVE2 Requirement >>----
					vtype_fetchsostglineitems (i).tax_code_qualifier,
					vtype_fetchsostglineitems (i).material_tax_code,
					vtype_fetchsostglineitems (i).material_tax_percentage,
					vtype_fetchsostglineitems (i).net_amount_include_tax,
					vtype_fetchsostglineitems (i).net_amount_in_local_currency,
					--Phase II
					vtype_fetchsostglineitems (i).ata_flag,
					vtype_fetchsostglineitems (i).actual_weight,
					vtype_fetchsostglineitems (i).actual_weight_qualifier,
					vtype_fetchsostglineitems (i).chargeable_weight,
					vtype_fetchsostglineitems (i).chargeable_weight_qualifier,
					vtype_fetchsostglineitems (i).volume,
					vtype_fetchsostglineitems (i).volume_qualifier,
					vtype_fetchsostglineitems (i).cost_type_code
					);
			COMMIT;
			--count no.of records successfully inserted into table
			FOR i IN 1 .. vtype_fetchsostglineitems.COUNT
			LOOP
				v_no_of_rec_proces := v_no_of_rec_proces + SQL%BULK_ROWCOUNT (i);
			END LOOP;
		EXCEPTION
			WHEN OTHERS THEN
				FOR ind IN 1 .. SQL%BULK_EXCEPTIONS.COUNT
				LOOP
					v_idx := SQL%BULK_EXCEPTIONS (ind).ERROR_INDEX;
					v_errno := SQL%BULK_EXCEPTIONS (ind).ERROR_CODE;
					v_err_msg := SQLERRM (-v_errno);

					lt_idx:=gt_nt_failed_invoice1.COUNT;
					gt_nt_failed_invoice1.EXTEND;
					lt_idx:=lt_idx+1;

					gt_nt_failed_invoice1(lt_idx).invoice_no :=  vtype_fetchsostglineitems (v_idx).invoice_no;
					gt_nt_failed_invoice1(lt_idx).carrier_id := vtype_fetchsostglineitems (v_idx).carrier_id;
					gt_nt_failed_invoice1(lt_idx).inv_version:= vtype_fetchsostglineitems (v_idx).inv_version;
					gt_nt_failed_invoice1(lt_idx).message_id := vtype_fetchsostglineitems (v_idx).message_id;

					--log record into t_fia_error_log table for the failure records
					pkg_common_util.pr_error_log
					(
						p_event_id        => v_event_id,
						p_error_type      => pkg_common_util.v_technical_error,
						p_error_process   => pkg_common_util.v_inb_err_process_inld,
						p_invoice_no      => vtype_fetchsostglineitems (v_idx).invoice_no,
						p_carrier_id      => vtype_fetchsostglineitems (v_idx).carrier_id,
						p_log_level       => pkg_common_util.v_error_5,
						p_log_message     => v_err_msg||'-'||dbms_utility.format_error_backtrace,
						p_created_by      => pkg_common_util.v_procedure_name
					);
				END LOOP;
		END;

		COMMIT;
	END LOOP;

	CLOSE fetchsostglineitems;

	-- log event into t_fia_event_log table with Completed status
	pkg_common_util.pr_event_log
	(
		p_event_id          => v_event_id,
		p_process_id        => v_process_id,
		p_proc_name         => pkg_common_util.v_procedure_name,
		p_no_of_rec_proce   => v_no_of_rec_proces,
		p_status            => pkg_common_util.v_status_end,
		p_process_name      => v_interface_name
	);
END;

--- Delete inserted records from respective tables if any problem occures during invoice loading from staging to main
PROCEDURE sp_delete_failed_invoice
IS
BEGIN
	pkg_common_util.v_procedure_name := 'SP_DELETE_FAILED_INVOICE';
	-- v_event_id := sq_event_id.NEXTVAL;
	v_no_of_rec_proces := 0;

	BEGIN
		FORALL i IN 1..gt_nt_failed_invoice1.COUNT SAVE EXCEPTIONS
		DELETE t_inb_inv_cont_line_item
		WHERE invoice_no  = gt_nt_failed_invoice1(i).invoice_no
			  AND carrier_id = gt_nt_failed_invoice1(i).carrier_id
			  AND inv_version = gt_nt_failed_invoice1(i).inv_version
			  AND status = pkg_common_util.v_inb_load_inv_itemln_comp
			  AND message_id = gt_nt_failed_invoice1(i).message_id;
		COMMIT;

		FORALL i IN 1..gt_nt_failed_invoice1.COUNT SAVE EXCEPTIONS
		DELETE t_inb_inv_bl_line_item
		WHERE invoice_no  = gt_nt_failed_invoice1(i).invoice_no
			  AND carrier_id = gt_nt_failed_invoice1(i).carrier_id
			  AND inv_version = gt_nt_failed_invoice1(i).inv_version
			  AND status = pkg_common_util.v_inb_load_inv_itemln_comp
			  AND message_id = gt_nt_failed_invoice1(i).message_id;
		COMMIT;
		--Phase II
		FORALL i IN 1..gt_nt_failed_invoice1.COUNT SAVE EXCEPTIONS
		DELETE t_inb_inv_so_line_item
		WHERE invoice_no  = gt_nt_failed_invoice1(i).invoice_no
			  AND carrier_id = gt_nt_failed_invoice1(i).carrier_id
			  AND inv_version = gt_nt_failed_invoice1(i).inv_version
			  AND status = pkg_common_util.v_inb_load_inv_bl_comp
			  AND message_id = gt_nt_failed_invoice1(i).message_id;
		COMMIT;

		FORALL i IN 1..gt_nt_failed_invoice1.COUNT SAVE EXCEPTIONS
		DELETE t_inb_inv_so
		WHERE invoice_no  = gt_nt_failed_invoice1(i).invoice_no
			  AND carrier_id = gt_nt_failed_invoice1(i).carrier_id
			  AND inv_version = gt_nt_failed_invoice1(i).inv_version
			  AND status = pkg_common_util.v_inb_load_inv_so_comp
			  AND message_id = gt_nt_failed_invoice1(i).message_id;
		COMMIT;

		FORALL i IN 1..gt_nt_failed_invoice1.COUNT SAVE EXCEPTIONS
		DELETE t_inb_inv_bl
		WHERE invoice_no  = gt_nt_failed_invoice1(i).invoice_no
			  AND carrier_id = gt_nt_failed_invoice1(i).carrier_id
			  AND inv_version = gt_nt_failed_invoice1(i).inv_version
			  AND status = pkg_common_util.v_inb_load_inv_bl_comp
			  AND message_id = gt_nt_failed_invoice1(i).message_id;
		COMMIT;

		FORALL i IN 1..gt_nt_failed_invoice1.COUNT SAVE EXCEPTIONS
		DELETE t_inb_inv_container
		WHERE invoice_no  = gt_nt_failed_invoice1(i).invoice_no
			  AND carrier_id = gt_nt_failed_invoice1(i).carrier_id
			  AND inv_version = gt_nt_failed_invoice1(i).inv_version
			  AND status = pkg_common_util.v_inb_load_inv_cont_comp
			  AND message_id = gt_nt_failed_invoice1(i).message_id;
		COMMIT;

		FORALL i IN 1..gt_nt_failed_invoice1.COUNT SAVE EXCEPTIONS
		DELETE t_inb_invoice
		WHERE invoice_no  = gt_nt_failed_invoice1(i).invoice_no
			  AND carrier_id = gt_nt_failed_invoice1(i).carrier_id
			  AND inv_version = gt_nt_failed_invoice1(i).inv_version
			  AND status = pkg_common_util.v_inb_load_inv_comp
			  AND message_id = gt_nt_failed_invoice1(i).message_id
			  ;
		COMMIT;

		--E loading Error, Notification
		FORALL i IN 1..gt_nt_failed_invoice1.COUNT SAVE EXCEPTIONS
		UPDATE t_inb_inv_stg
		SET	   status = pkg_common_util.v_inb_load_inv_err,
			   last_modified_by = pkg_common_util.v_procedure_name,
			   active_status = 'E'
		WHERE 	invoice_no  = gt_nt_failed_invoice1(i).invoice_no
			  AND carrier_id = gt_nt_failed_invoice1(i).carrier_id
			  AND inv_version = gt_nt_failed_invoice1(i).inv_version
			  AND status = pkg_common_util.v_inb_load_inv_comp
			  AND message_id = gt_nt_failed_invoice1(i).message_id;
		COMMIT;

		FORALL i IN 1..gt_nt_failed_invoice1.COUNT SAVE EXCEPTIONS
		UPDATE t_inb_inv_bl_stg
		SET	   status = pkg_common_util.v_inb_load_inv_err,
				last_modified_by = pkg_common_util.v_procedure_name
		WHERE 	invoice_no  = gt_nt_failed_invoice1(i).invoice_no
			  AND carrier_id = gt_nt_failed_invoice1(i).carrier_id
			  AND inv_version = gt_nt_failed_invoice1(i).inv_version
			  AND status = pkg_common_util.v_inb_inv_preprocess_end
			  AND message_id = gt_nt_failed_invoice1(i).message_id;
		COMMIT;

		FORALL i IN 1..gt_nt_failed_invoice1.COUNT SAVE EXCEPTIONS
		UPDATE t_inb_inv_container_stg
		SET	   status = pkg_common_util.v_inb_load_inv_err,
				last_modified_by = pkg_common_util.v_procedure_name
		WHERE 	invoice_no  = gt_nt_failed_invoice1(i).invoice_no
			  AND carrier_id = gt_nt_failed_invoice1(i).carrier_id
			  AND inv_version = gt_nt_failed_invoice1(i).inv_version
			  AND status = pkg_common_util.v_inb_inv_preprocess_end
			  AND message_id = gt_nt_failed_invoice1(i).message_id;
		COMMIT;

		--Phase II
		FORALL i IN 1..gt_nt_failed_invoice1.COUNT SAVE EXCEPTIONS
		UPDATE t_inb_inv_so_stg
		SET	   status = pkg_common_util.v_inb_load_inv_err,
				last_modified_by = pkg_common_util.v_procedure_name
		WHERE 	invoice_no  = gt_nt_failed_invoice1(i).invoice_no
			  AND carrier_id = gt_nt_failed_invoice1(i).carrier_id
			  AND inv_version = gt_nt_failed_invoice1(i).inv_version
			  AND status = pkg_common_util.v_inb_inv_preprocess_end
			  AND message_id = gt_nt_failed_invoice1(i).message_id;
		COMMIT;

		FORALL i IN 1..gt_nt_failed_invoice1.COUNT SAVE EXCEPTIONS
		UPDATE t_inb_inv_line_item_stg
		SET	   status = pkg_common_util.v_inb_load_inv_err,
			   last_modified_by = pkg_common_util.v_procedure_name
		WHERE 	invoice_no  = gt_nt_failed_invoice1(i).invoice_no
			  AND carrier_id = gt_nt_failed_invoice1(i).carrier_id
			  AND inv_version = gt_nt_failed_invoice1(i).inv_version
			  AND status = pkg_common_util.v_inb_inv_preprocess_end
			  AND message_id = gt_nt_failed_invoice1(i).message_id;
		COMMIT;

		---171
		--If Problem occurs during invoice loading from staging to main table, need to send notification
		IF pkg_common_util.v_inb_load_inv_err  MEMBER OF lt_error_code_val THEN
			FOR load_error IN (SELECT s.rowid rowids,invoice_no,carrier_id,final_dest_ctry_id FROM t_inb_inv_stg s WHERE active_status = 'E' AND status = pkg_common_util.v_inb_load_inv_err
							   )
			LOOP
				BEGIN
					sp_notification_rec_insertion
					(
						pi_invoice_no				=> load_error.invoice_no,
						pi_carrier_id				=> load_error.carrier_id,
						pi_notification_category	=> pkg_common_util.v_inb_inv_loading_error_cat,
						pi_notification_reason		=> pkg_common_util.v_inb_loading_problem,
						pi_market_user_id			=> fn_get_carrier_assigned_roleid(load_error.carrier_id),
						pi_final_dest_ctry			=> fn_get_country_name_code(load_error.final_dest_ctry_id)
					);
				EXCEPTION
					WHEN OTHERS THEN
						NULL;
				END;
			END LOOP;
		END IF;

	EXCEPTION
		WHEN OTHERS THEN
		  pkg_common_util.pr_error_log
		  (
			 p_event_id        => v_event_id,
			 p_error_type      => pkg_common_util.v_technical_error,
			 p_error_process   => pkg_common_util.v_inb_err_process_inld,
			 p_log_level       => pkg_common_util.v_error_5,
			 p_log_message     => v_err_msg||'-'||dbms_utility.format_error_backtrace,
			 p_created_by      => pkg_common_util.v_procedure_name
			 );
	END ;
EXCEPTION
	WHEN OTHERS THEN
		  pkg_common_util.pr_error_log
		  (
			 p_event_id        => v_event_id,
			 p_error_type      => pkg_common_util.v_technical_error,
			 p_error_process   => pkg_common_util.v_inb_err_process_inld,
			 p_log_level       => pkg_common_util.v_error_5,
			 p_log_message     => SUBSTR(SQLERRM,1,200),
			 p_created_by      => pkg_common_util.v_procedure_name
			 );
END sp_delete_failed_invoice;


PROCEDURE pr_accept_latest_invoice
IS
	v_inv_ids		PKG_LOAD_INBOUND_INVOICES.t_invoices;
	v_temp_inv_ver	NUMBER := 999;
BEGIN

	pkg_common_util.v_procedure_name := 'PR_ACCEPT_LATEST_INVOICE';


	/*RFC-175: This query does the following:
	  1) Filters invoices which are just loaded to main table
	  2) Filters those invoices with inv_version = 1 in CN Auto Requested or Disputed Internal status
	  3) Returns inv_id of the invoice with inv_version = 1
	  4) Returns message id and inv_version of the invoice with highest message id (means latest invoice of the set)
	 */
    FOR idx IN (select
				(SELECT INV_ID FROM T_INB_INVOICE where invoice_no = tab1.invoice_no
				 and service_provider_code = tab1.service_provider_code and inv_version = pkg_common_util.v_inb_inv_version_def) INV_ID_PRIM_INV,
				(SELECT MESSAGE_ID FROM T_INB_INVOICE where invoice_no = tab1.invoice_no
				 and service_provider_code = tab1.service_provider_code and inv_version = pkg_common_util.v_inb_inv_version_def) MSG_ID_PRIM_INV,
				inv_id as INV_ID_LATEST_INV,
				invoice_no,
				service_provider_code,
				inv_version as INV_VER_LATEST_INV,
				message_id as MSG_ID_LATEST_INV
				from (SELECT inv_id, invoice_no, service_provider_code, inv_version, message_id,
					  row_number() over (partition by invoice_no, service_provider_code order by message_id desc) as msgRowNum
					  FROM T_INB_INVOICE inv
					  where EXISTS (select 1 from t_inb_invoice inv2
									where inv.invoice_no = inv2.invoice_no and inv.carrier_id = inv2.carrier_id
									and inv.service_provider_code = inv2.service_provider_code
									and inv2.inv_version = 1 and inv.active_status  = 'Y' and inv2.invoice_status IN (12,14)
									)
					  and inv.status = pkg_common_util.v_inb_load_inv_comp
					  ) tab1
				where msgRowNum = 1
				) LOOP

		BEGIN
            --Update Invoice  Table -- already primary invoice to temporary version just to avoid unique constraint issue
			UPDATE T_INB_INVOICE 			SET INV_VERSION = v_temp_inv_ver where INV_ID = idx.INV_ID_PRIM_INV;
			UPDATE T_INB_INV_CONTAINER 		SET INV_VERSION = v_temp_inv_ver where INV_ID = idx.INV_ID_PRIM_INV;
			UPDATE T_INB_INV_CONT_LINE_ITEM SET INV_VERSION = v_temp_inv_ver where INV_ID = idx.INV_ID_PRIM_INV;
			UPDATE T_INB_INV_BL 		    SET INV_VERSION = v_temp_inv_ver where INV_ID = idx.INV_ID_PRIM_INV;
			UPDATE T_INB_INV_BL_LINE_ITEM   SET INV_VERSION = v_temp_inv_ver where INV_ID = idx.INV_ID_PRIM_INV;
			UPDATE T_INB_INV_SO 			SET INV_VERSION = v_temp_inv_ver where INV_ID = idx.INV_ID_PRIM_INV;
			UPDATE T_INB_INV_SO_LINE_ITEM 	SET INV_VERSION = v_temp_inv_ver where INV_ID = idx.INV_ID_PRIM_INV;
			UPDATE T_INB_INV_STG 		    SET INV_VERSION = v_temp_inv_ver where INVOICE_NO = idx.invoice_no AND MESSAGE_ID = idx.MSG_ID_PRIM_INV;
			UPDATE T_INB_INV_CONTAINER_STG  SET INV_VERSION = v_temp_inv_ver where INVOICE_NO = idx.invoice_no AND MESSAGE_ID = idx.MSG_ID_PRIM_INV;
			UPDATE T_INB_INV_BL_STG         SET INV_VERSION = v_temp_inv_ver where INVOICE_NO = idx.invoice_no AND MESSAGE_ID = idx.MSG_ID_PRIM_INV;
			UPDATE T_INB_INV_SO_STG         SET INV_VERSION = v_temp_inv_ver where INVOICE_NO = idx.invoice_no AND MESSAGE_ID = idx.MSG_ID_PRIM_INV;
			UPDATE T_INB_INV_LINE_ITEM_STG  SET INV_VERSION = v_temp_inv_ver where INVOICE_NO = idx.invoice_no AND MESSAGE_ID = idx.MSG_ID_PRIM_INV;


			--Update Invoice Table -- latest invoice as primary invoice by making inv_version = 1
			UPDATE T_INB_INVOICE
			SET INV_VERSION = pkg_common_util.v_inb_inv_version_def,
			NOTES = NOTES || ' Older version of this invoice was marked as duplicate',
            INVOICE_STATUS = NULL,
			MODIFICATION_DATE = SYSDATE,
			LAST_MODIFIED_BY = pkg_common_util.v_procedure_name
			WHERE INV_ID = idx.INV_ID_LATEST_INV;

			UPDATE T_INB_INV_CONTAINER SET INV_VERSION = pkg_common_util.v_inb_inv_version_def where INV_ID = idx.INV_ID_LATEST_INV;
			UPDATE T_INB_INV_CONT_LINE_ITEM SET INV_VERSION = pkg_common_util.v_inb_inv_version_def where INV_ID = idx.INV_ID_LATEST_INV;

			UPDATE T_INB_INV_BL SET INV_VERSION = pkg_common_util.v_inb_inv_version_def where INV_ID = idx.INV_ID_LATEST_INV;
			UPDATE T_INB_INV_BL_LINE_ITEM SET INV_VERSION = pkg_common_util.v_inb_inv_version_def where INV_ID = idx.INV_ID_LATEST_INV;

			UPDATE T_INB_INV_SO SET INV_VERSION = pkg_common_util.v_inb_inv_version_def where INV_ID = idx.INV_ID_LATEST_INV;
			UPDATE T_INB_INV_SO_LINE_ITEM SET INV_VERSION = pkg_common_util.v_inb_inv_version_def where INV_ID = idx.INV_ID_LATEST_INV;

			--Update Invoice Staging Table -- latest invoice as primary invoice by making inv_version = 1
			UPDATE T_INB_INV_STG
			SET INV_VERSION = pkg_common_util.v_inb_inv_version_def,
			NOTES = NOTES || ' Older version of this invoice was marked as duplicate',
			MODIFICATION_DATE = SYSDATE,
			LAST_MODIFIED_BY = pkg_common_util.v_procedure_name
			where INVOICE_NO = idx.invoice_no AND MESSAGE_ID = idx.MSG_ID_LATEST_INV;

			UPDATE T_INB_INV_CONTAINER_STG
			SET INV_VERSION = pkg_common_util.v_inb_inv_version_def where INVOICE_NO = idx.invoice_no AND MESSAGE_ID = idx.MSG_ID_LATEST_INV;
			UPDATE T_INB_INV_BL_STG
			SET INV_VERSION = pkg_common_util.v_inb_inv_version_def where INVOICE_NO = idx.invoice_no AND MESSAGE_ID = idx.MSG_ID_LATEST_INV;
			UPDATE T_INB_INV_SO_STG
			SET INV_VERSION = pkg_common_util.v_inb_inv_version_def where INVOICE_NO = idx.invoice_no AND MESSAGE_ID = idx.MSG_ID_LATEST_INV;
			UPDATE T_INB_INV_LINE_ITEM_STG
			SET INV_VERSION = pkg_common_util.v_inb_inv_version_def where INVOICE_NO = idx.invoice_no AND MESSAGE_ID = idx.MSG_ID_LATEST_INV;



			--Update Invoice Table -- already primary invoice to the higher invoice version and marking it duplicate
			UPDATE T_INB_INVOICE
			SET INV_VERSION = idx.INV_VER_LATEST_INV,
			INVOICE_STATUS = pkg_common_util.v_inv_duplicate_status,
			NOTES = NOTES || ' New version of this invoice is received, and hence this is marked as Duplicate',
			MODIFICATION_DATE = SYSDATE,
			LAST_MODIFIED_BY = pkg_common_util.v_procedure_name
			where INV_ID = idx.INV_ID_PRIM_INV;

			UPDATE T_INB_INV_CONTAINER 		SET INV_VERSION = idx.INV_VER_LATEST_INV where INV_ID = idx.INV_ID_PRIM_INV;
			UPDATE T_INB_INV_CONT_LINE_ITEM SET INV_VERSION = idx.INV_VER_LATEST_INV where INV_ID = idx.INV_ID_PRIM_INV;

			UPDATE T_INB_INV_BL 		    SET INV_VERSION = idx.INV_VER_LATEST_INV where INV_ID = idx.INV_ID_PRIM_INV;
			UPDATE T_INB_INV_BL_LINE_ITEM   SET INV_VERSION = idx.INV_VER_LATEST_INV where INV_ID = idx.INV_ID_PRIM_INV;

			UPDATE T_INB_INV_SO 			SET INV_VERSION = idx.INV_VER_LATEST_INV where INV_ID = idx.INV_ID_PRIM_INV;
			UPDATE T_INB_INV_SO_LINE_ITEM 	SET INV_VERSION = idx.INV_VER_LATEST_INV where INV_ID = idx.INV_ID_PRIM_INV;

			--Update Invoice Staging Table -- already primary invoice to the higher invoice version
			UPDATE T_INB_INV_STG
			SET INV_VERSION = idx.INV_VER_LATEST_INV,
			NOTES = NOTES || ' New version of this invoice is received, and hence this is marked as Duplicate',
			MODIFICATION_DATE = SYSDATE,
			LAST_MODIFIED_BY = pkg_common_util.v_procedure_name
			where INVOICE_NO = idx.invoice_no AND MESSAGE_ID = idx.MSG_ID_PRIM_INV;

			UPDATE T_INB_INV_CONTAINER_STG SET INV_VERSION = idx.INV_VER_LATEST_INV where INVOICE_NO = idx.invoice_no AND MESSAGE_ID = idx.MSG_ID_PRIM_INV;
			UPDATE T_INB_INV_BL_STG        SET INV_VERSION = idx.INV_VER_LATEST_INV where INVOICE_NO = idx.invoice_no AND MESSAGE_ID = idx.MSG_ID_PRIM_INV;
			UPDATE T_INB_INV_SO_STG        SET INV_VERSION = idx.INV_VER_LATEST_INV where INVOICE_NO = idx.invoice_no AND MESSAGE_ID = idx.MSG_ID_PRIM_INV;
			UPDATE T_INB_INV_LINE_ITEM_STG SET INV_VERSION = idx.INV_VER_LATEST_INV where INVOICE_NO = idx.invoice_no AND MESSAGE_ID = idx.MSG_ID_PRIM_INV;

			COMMIT;

            --PRB0056441 - Deleting PO details for the older inv_id
            DELETE FROM T_INB_INV_PO_LINE_ITEM WHERE INV_ID = idx.INV_ID_PRIM_INV;
            DELETE FROM T_INB_INV_PO WHERE INV_ID = idx.INV_ID_PRIM_INV;
            COMMIT;

			PR_RELINK_INVOICES(
					idx.INV_ID_PRIM_INV,
					'Inactivated the link for inv_id: '||idx.INV_ID_PRIM_INV||' as another version of invoice was accepted as primary invoice',
					FALSE);


		EXCEPTION WHEN OTHERS THEN
			ROLLBACK;
            pkg_common_util.pr_error_log
			  (
				 p_event_id        => v_event_id,
				 p_error_type      => pkg_common_util.v_technical_error,
				 p_error_process   => pkg_common_util.v_inb_err_process_inld,
				 p_invoice_no      => idx.invoice_no,
				 p_log_level       => pkg_common_util.v_error_5,
				 p_log_message     => SUBSTR(SQLERRM,1,200) ||'-'||dbms_utility.format_error_backtrace,
				 p_created_by      => pkg_common_util.v_procedure_name
				 );
		END;
	END LOOP;
EXCEPTION WHEN OTHERS THEN
    pkg_common_util.pr_error_log
		  (
			 p_event_id        => v_event_id,
			 p_error_type      => pkg_common_util.v_technical_error,
			 p_error_process   => pkg_common_util.v_inb_err_process_inld,
			 p_log_level       => pkg_common_util.v_error_5,
			 p_log_message     => SUBSTR(SQLERRM,1,200) ||'-'||dbms_utility.format_error_backtrace,
			 p_created_by      => pkg_common_util.v_procedure_name
			 );

END pr_accept_latest_invoice;


--CR61.1 starts
PROCEDURE pr_establish_invoice_linking
(
	pr_invoices		IN	PKG_LOAD_INBOUND_INVOICES.t_invoices
)
IS
	TYPE r_link_invoice IS RECORD
	(invoice_no		VARCHAR2(30),
	 shipment_date	DATE,
     container_no	VARCHAR2(30),
	 bl_no  		VARCHAR2(30),
     cost_type_id	NUMBER,
	 carrier_id		NUMBER,
	 shiptype_id	NUMBER,        --RFC 160
	 cost_type_code VARCHAR2(10)   --RFC 160
	 );

    TYPE t_link_invoice IS TABLE OF r_link_invoice;
    v_link_invoice_rec  t_link_invoice;


	v_invoices				t_invoices;
	invoices_array          t_invoices;
    invoices_all_array      t_invoices;

    v_linked_inv_row_cnt    NUMBER;

	--CR 118
    v_main_leg_costtype     VARCHAR2(100);
	v_link_seq_id			NUMBER;

BEGIN
    pkg_common_util.v_procedure_name := 'PR_ESTABLISH_INVOICE_LINKING';
	v_event_id 						 := sq_event_id.NEXTVAL;
	v_no_of_rec_proces 				 := 0;


	-- log event into t_fia_event_log table with Started status
	pkg_common_util.pr_event_log
	(
		p_event_id          => v_event_id,
		p_process_id        => v_process_id,
		p_proc_name         => pkg_common_util.v_procedure_name,
		p_no_of_rec_proce   => v_no_of_rec_proces,
		p_status            => pkg_common_util.v_status_start,
		p_process_name      => v_interface_name
	);

    --PRB0055562 ( Setting the values for v_ship_date_tolerance and v_split_ratio_tolerance from T_FIA_CONFIG as these are not set by pr_preprocess_invoices  when this procedure is called by pr_relink_invoices)
    IF v_ship_date_tolerance IS NULL THEN
    lv_status:=pkg_common_util.fn_get_fia_config_det
			(
				pi_key_category		=> pkg_common_util.v_ship_date_tolerance,
				pi_key_name			=> pkg_common_util.v_ship_date_key,
				po_config_rec		=> lr_fia_conf_rec
			);
	v_ship_date_tolerance:=NVL(lr_fia_conf_rec.key_value,30);
    END IF;

    IF v_split_ratio_tolerance IS NULL THEN
   lv_status:=pkg_common_util.fn_get_fia_config_det
			(
				pi_key_category		=> pkg_common_util.v_split_ratio_tolerance,
				pi_key_name			=> pkg_common_util.v_split_ratio_key,
				po_config_rec		=> lr_fia_conf_rec
			);
	v_split_ratio_tolerance:=lr_fia_conf_rec.key_value;
    END IF;

	IF pr_invoices IS NOT NULL THEN
        v_invoices := pr_invoices;
	ELSE
        SELECT INV_ID BULK COLLECT INTO v_invoices
		FROM T_INB_INVOICE inv WHERE STATUS = pkg_common_util.v_inb_load_inv_comp AND
		active_status = pkg_common_util.v_y_status and inv_version = pkg_common_util.v_inb_inv_version_def
		AND inv_credit_note_indicator = '00';
    END IF;

	FOR i IN 1 .. v_invoices.COUNT LOOP
		invoices_all_array := NULL;
		--CONTAINET LINE ITEM starts
		--RFC 160 adding shiptype id and cost type code (EDI Code)
		EXECUTE IMMEDIATE
		'SELECT inv.invoice_no, inv.shipment_date, cont.container_no, NULL, cont.cost_type_id, inv.carrier_id,inv.shiptype_id,cont.cost_type_code FROM T_INB_INVOICE inv, T_INB_INV_CONT_LINE_ITEM cont
		 where inv.inv_id = cont.inv_id and inv.inv_version =1 and cont.inv_version=1 and inv.active_status=''Y'' and cont.active_status = ''Y''
		 and inv.inv_id = :1'
		BULK COLLECT INTO v_link_invoice_rec
		USING v_invoices(i);

		FOR idx in 1 .. v_link_invoice_rec.COUNT LOOP
			IF fn_is_linking_eligible(v_link_invoice_rec(idx).cost_type_id, v_link_invoice_rec(idx).shiptype_id, v_link_invoice_rec(idx).carrier_id, v_link_invoice_rec(idx).shipment_date) = TRUE THEN

				select inv.inv_id BULK COLLECT INTO invoices_array FROM t_inb_invoice inv, t_inb_inv_cont_line_item cont
				where inv.inv_id = cont.inv_id
				and inv.active_status = pkg_common_util.v_y_status and CONT.ACTIVE_STATUS = pkg_common_util.v_y_status
				and inv.inv_version = pkg_common_util.v_inb_inv_version_def and CONT.INV_VERSION = pkg_common_util.v_inb_inv_version_def
				and inv.IS_CANCELLED_CN IS NULL	and inv.inv_credit_note_indicator = pkg_common_util.v_inv_indicator
                and NVL(inv.INVOICE_STATUS,-1) <> pkg_common_util.v_reject_invoice
				and cont.container_no= v_link_invoice_rec(idx).container_no
				and cont.cost_type_id = v_link_invoice_rec(idx).cost_type_id
				and inv.invoice_no <> v_link_invoice_rec(idx).invoice_no
				and CASE WHEN v_link_invoice_rec(idx).shiptype_id = 6 AND v_link_invoice_rec(idx).cost_type_id=20 THEN v_link_invoice_rec(idx).cost_type_code ELSE '1' END=
					CASE WHEN v_link_invoice_rec(idx).shiptype_id = 6 AND v_link_invoice_rec(idx).cost_type_id=20 THEN cont.cost_type_code ELSE '1' END
				--and inv.carrier_id = v_link_invoice_rec(idx).carrier_id
				and (select NVL(sum(cont1.split_ratio),0) from t_inb_invoice inv1, t_inb_inv_cont_line_item cont1
					where inv1.inv_id = cont1.inv_id
					 and cont1.container_no = cont.container_no and cont1.cost_type_id = cont.cost_type_id
					 and cont1.active_status = pkg_common_util.v_y_status and INV1.ACTIVE_STATUS = pkg_common_util.v_y_status
					 and CONT1.INV_VERSION = pkg_common_util.v_inb_inv_version_def and inv1.inv_version =pkg_common_util.v_inb_inv_version_def
					 and INV1.IS_CANCELLED_CN IS NULL
                     and NVL(INV1.INVOICE_STATUS,1) <> pkg_common_util.v_reject_invoice
					 and CASE WHEN v_link_invoice_rec(idx).shiptype_id = 6 AND v_link_invoice_rec(idx).cost_type_id=20 THEN v_link_invoice_rec(idx).cost_type_code ELSE '1' END=
						 CASE WHEN v_link_invoice_rec(idx).shiptype_id = 6 AND v_link_invoice_rec(idx).cost_type_id=20 THEN cont1.cost_type_code ELSE '1' END
					 --and inv1.invoice_no <> v_link_invoice_rec(idx).invoice_no
					 and v_link_invoice_rec(idx).shipment_date BETWEEN inv1.SHIPMENT_DATE - v_ship_date_tolerance and inv1.SHIPMENT_DATE + v_ship_date_tolerance)
					 > (pkg_common_util.v_split_ratio_1 + v_split_ratio_tolerance)
				and v_link_invoice_rec(idx).shipment_date BETWEEN inv.SHIPMENT_DATE - v_ship_date_tolerance and inv.SHIPMENT_DATE + v_ship_date_tolerance
				;

				IF invoices_all_array IS NULL THEN
					invoices_all_array := invoices_array;
				ELSE
					invoices_all_array := invoices_all_array MULTISET UNION invoices_array;
				END IF;

			END IF;
		END LOOP;
        --CONTAINER LINE ITEM ends
		----------------------------------------------------------------------------------------------------------------------------
		--BL LINE ITEM starts
		EXECUTE IMMEDIATE
		'SELECT inv.invoice_no, inv.shipment_date, NULL, bl.bl_no, bl.cost_type_id, inv.carrier_id,inv.shiptype_id,bl.cost_type_code FROM T_INB_INVOICE inv, T_INB_INV_BL_LINE_ITEM bl
		 where inv.inv_id = bl.inv_id and inv.inv_version =1 and bl.inv_version=1 and inv.active_status=''Y'' and bl.active_status = ''Y''
		 and inv.inv_id = :1'
		BULK COLLECT INTO v_link_invoice_rec
		USING v_invoices(i);

        --CR 118 ( Main Leg cost type check added ) PRB0049621 Accept only few EDI Codes under Main-leg
		v_main_leg_costtype:='216,217,229,230,231,232';
		FOR idx in 1 .. v_link_invoice_rec.COUNT LOOP
			IF fn_is_linking_eligible(v_link_invoice_rec(idx).cost_type_id, v_link_invoice_rec(idx).shiptype_id, v_link_invoice_rec(idx).carrier_id,v_link_invoice_rec(idx).shipment_date) = TRUE THEN
				select inv.inv_id BULK COLLECT INTO invoices_array FROM t_inb_invoice inv, t_inb_inv_bl_line_item bl
				where inv.inv_id = bl.inv_id
				and inv.active_status = pkg_common_util.v_y_status and bl.ACTIVE_STATUS = pkg_common_util.v_y_status
				and inv.inv_version = pkg_common_util.v_inb_inv_version_def and bl.INV_VERSION = pkg_common_util.v_inb_inv_version_def
				and inv.IS_CANCELLED_CN IS NULL	and inv.inv_credit_note_indicator = pkg_common_util.v_inv_indicator
                and NVL(inv.INVOICE_STATUS,-1)  <> pkg_common_util.v_reject_invoice
				and CASE WHEN instr(','||v_main_leg_costtype||',' , ','||bl.cost_type_id||',')>0
					THEN substr(bl.bl_no,0,length(bl.bl_no) -2)
					ELSE bl.bl_no END
					=
					CASE WHEN instr(','||v_main_leg_costtype||',' , ','||cost_type_id||',')>0
					THEN substr(v_link_invoice_rec(idx).bl_no,0,length(v_link_invoice_rec(idx).bl_no) -2)
					ELSE v_link_invoice_rec(idx).bl_no END
				and bl.cost_type_id = v_link_invoice_rec(idx).cost_type_id
				and inv.invoice_no <> v_link_invoice_rec(idx).invoice_no
				--and inv.carrier_id = v_link_invoice_rec(idx).carrier_id
				and (select NVL(sum(bl1.split_ratio),0) from t_inb_invoice inv1, t_inb_inv_bl_line_item bl1
					where inv1.inv_id = bl1.inv_id
					 and CASE WHEN instr(','||v_main_leg_costtype||',' , ','||bl1.cost_type_id||',')>0
						 THEN substr(bl1.bl_no,0,length(bl1.bl_no) -2)
						 ELSE bl1.bl_no END
						 =
						 CASE WHEN instr(','||v_main_leg_costtype||',' , ','||cost_type_id||',')>0
						 THEN substr(v_link_invoice_rec(idx).bl_no,0,length(v_link_invoice_rec(idx).bl_no) -2)
						 ELSE v_link_invoice_rec(idx).bl_no END
					 and bl1.cost_type_id = bl.cost_type_id
					 and bl1.active_status = pkg_common_util.v_y_status and INV1.ACTIVE_STATUS = pkg_common_util.v_y_status
					 and bl1.INV_VERSION = pkg_common_util.v_inb_inv_version_def and inv1.inv_version = pkg_common_util.v_inb_inv_version_def
					 and INV1.IS_CANCELLED_CN IS NULL
                     and NVL(INV1.INVOICE_STATUS,-1) <> pkg_common_util.v_reject_invoice
					 --and inv1.invoice_no <> v_link_invoice_rec(idx).invoice_no
					 )
					 > (pkg_common_util.v_split_ratio_1 + v_split_ratio_tolerance);

				IF invoices_all_array IS NULL THEN
					invoices_all_array := invoices_array;
				ELSE
					invoices_all_array := invoices_all_array MULTISET UNION invoices_array;
				END IF;

			END IF;
		END LOOP;
        --BL LINE ITEM ends
		----------------------------------------------------------------------------------------------------------------------------

		IF invoices_all_array IS NOT NULL THEN
            v_link_seq_id := SQ_INV_LINK_SEQ.NEXTVAL;
			FOR idx2 in 1 ..invoices_all_array.COUNT LOOP
				SELECT COUNT(1) INTO v_linked_inv_row_cnt FROM T_INB_INVOICE_LINKING WHERE
				(SOURCE_INV_ID = v_invoices(i) AND LINKED_INV_ID = invoices_all_array(idx2) AND ACTIVE_STATUS = 'Y')
				OR
				(SOURCE_INV_ID = invoices_all_array(idx2) AND LINKED_INV_ID = v_invoices(i) AND ACTIVE_STATUS = 'Y');

				IF v_linked_inv_row_cnt =0 THEN
                    Insert into T_INB_INVOICE_LINKING (SOURCE_INV_ID,LINKED_INV_ID,LINKED_SEQ_NO,CREATION_DATE,ACTIVE_STATUS)
					values (v_invoices(i),invoices_all_array(idx2),v_link_seq_id,sysdate,'Y');

				END IF;
			END LOOP;
		END IF;
	END LOOP;
	COMMIT;

	v_no_of_rec_proces := v_invoices.COUNT;

		-- log event into t_fia_event_log table with Completed status
	pkg_common_util.pr_event_log
	(
		p_event_id          => v_event_id,
		p_process_id        => v_process_id,
		p_proc_name         => pkg_common_util.v_procedure_name,
		p_no_of_rec_proce   => v_no_of_rec_proces,
		p_status            => pkg_common_util.v_status_end,
		p_process_name      => v_interface_name
	);
EXCEPTION
	WHEN OTHERS THEN
		 pkg_common_util.pr_error_log
		  (
			 p_event_id        => v_event_id,
			 p_error_type      => pkg_common_util.v_technical_error,
			 p_error_process   => pkg_common_util.v_inb_err_process_inld,
			 p_log_level       => pkg_common_util.v_error_5,
			 p_log_message     => SUBSTR(SQLERRM,1,200)||'-'||dbms_utility.format_error_backtrace,
			 p_created_by      => pkg_common_util.v_procedure_name
			);
END pr_establish_invoice_linking;

--CR61.1 ends


PROCEDURE pr_relink_invoices
(
	pi_inv_id			NUMBER,
	pi_notes			VARCHAR2,
	pi_revalidate_flag  BOOLEAN
)
IS
	lt_link_inv_ids	 t_invoices;
BEGIN
	pkg_common_util.v_procedure_name := 'PR_RELINK_INVOICES';

	SELECT INVID BULK COLLECT INTO lt_link_inv_ids
	FROM
	(SELECT SOURCE_INV_ID as invid
	FROM T_INB_INVOICE_LINKING
	WHERE ACTIVE_STATUS='Y'
		AND (LINKED_SEQ_NO IS NOT NULL AND LINKED_SEQ_NO IN (SELECT LINKED_SEQ_NO FROM T_INB_INVOICE_LINKING inv
										WHERE ACTIVE_STATUS = 'Y' AND (SOURCE_INV_ID = pi_inv_id OR LINKED_INV_ID=pi_inv_id))
		OR SOURCE_INV_ID = pi_inv_id OR LINKED_INV_ID=pi_inv_id)
	UNION
	SELECT LINKED_INV_ID as invid
	FROM T_INB_INVOICE_LINKING
	WHERE ACTIVE_STATUS='Y'
		AND (LINKED_SEQ_NO IS NOT NULL AND LINKED_SEQ_NO IN (SELECT LINKED_SEQ_NO FROM T_INB_INVOICE_LINKING inv
										WHERE ACTIVE_STATUS = 'Y' AND (SOURCE_INV_ID = pi_inv_id OR LINKED_INV_ID=pi_inv_id))
		OR SOURCE_INV_ID = pi_inv_id OR LINKED_INV_ID=pi_inv_id)
	)
	MINUS
	(SELECT pi_inv_id as invid FROM DUAL);


	UPDATE T_INB_INVOICE_LINKING
	SET ACTIVE_STATUS='N', MODIFICATION_DATE=SYSDATE, NOTES= pi_notes
	WHERE ACTIVE_STATUS='Y'
	AND (LINKED_SEQ_NO IS NOT NULL AND LINKED_SEQ_NO IN (SELECT LINKED_SEQ_NO FROM T_INB_INVOICE_LINKING inv
									WHERE ACTIVE_STATUS = 'Y' AND (SOURCE_INV_ID = pi_inv_id OR LINKED_INV_ID=pi_inv_id))
	OR SOURCE_INV_ID = pi_inv_id OR LINKED_INV_ID=pi_inv_id);

	COMMIT;

	PR_ESTABLISH_INVOICE_LINKING(lt_link_inv_ids);

	IF pi_revalidate_flag = TRUE THEN
		FOR idx IN 1..lt_link_inv_ids.COUNT LOOP
			UPDATE T_INB_INVOICE set revalidation_flag='Y', --status = pkg_common_util.g_cost_split_sts,
			error_message = 'Corrected the invoice linking. Invoice will be revalidated in next revalidation job'
			where inv_id = lt_link_inv_ids(idx) and nvl(invoice_status, -1) IN (5,12,14)
			and status >=  pkg_common_util.v_inb_inv_matching_completed;
		END LOOP;
		COMMIT;
	END IF;

EXCEPTION WHEN OTHERS THEN
		 pkg_common_util.pr_error_log
		  (
			 p_event_id        => v_event_id,
			 p_error_type      => pkg_common_util.v_technical_error,
			 p_error_process   => pkg_common_util.v_inb_err_process_inld,
			 p_log_level       => pkg_common_util.v_error_5,
			 p_log_message     => SUBSTR(SQLERRM,1,200)||'-'||dbms_utility.format_error_backtrace,
			 p_created_by      => pkg_common_util.v_procedure_name
			);
END	pr_relink_invoices;

-------------------------------------------------------------------------------
PROCEDURE pr_load_main
IS
	v_count             NUMBER;
	v_batch_proc_name   VARCHAR2 (30);
	v_batch_event_id    NUMBER;
	v_enable_flag       VARCHAR2 (2);
	v_status_flag       VARCHAR2 (2);
	/*****************************************************************************************
	NAME:       PR_LOAD_MAIN
	PURPOSE:    This procedure is used to trigger sub-procs to load from invoice stg to main tables
					  This is the main procedure to be invoked first in this package.
	REVISIONS:
	VER            DATE                   AUTHOR             DESCRIPTION
	---------  ----------            ---------------     ------------------------------------
	  1.0        10/26/2015                 Suneeja         Created this Procedure.
	  2.0        31/08/2016					Naresh			Est_pod_date column is added in invoice main and staging
	  2.1        31/08/2016                 Naresh			New function (fn_costtypes_check_for_estpod) is created to check demurrage cost types exist or not
	  2.2		 31/08/2016					Naresh			New Procedure (sp_notification_rec_insertion) is created to build notification object
	  2.3		 31/08/2016					Naresh			New Function (fn_get_carrier_assigned_roleid) is created to fetch the role id of carriers
	  2.4        31/08/2016					Naresh			New Function (fn_check_costtype_level) is created to find the cost type level
	  2.5        31/08/2016					Naresh			New Function (fn_get_carrier_id_by_code) is created to find the carrier id based on carrier code
	  2.6        31/08/2016					Naresh			New Function (sp_upd_failed_pre_rec_succ_inv) is created to update the erroneous invoices status
														    when corrected invoice loaded in FIP successfully
	  2.7        31/08/2016					Naresh			New Function (fn_dispute_checking) is created to check disputed cost types
	************************************************************************ ***************/
BEGIN
    v_batch_proc_name := 'PR_LOAD_MAIN';
	v_batch_event_id := sq_event_id.NEXTVAL;
	v_process_id := sq_job_id.NEXTVAL;

	-- Get the status
	v_status_flag := pkg_common_util.fn_check_job (pkg_common_util.v_inb_inv_load_job_id);

	-- Get the enable flag
	v_enable_flag := pkg_common_util.fn_enable_flag (pkg_common_util.v_inb_inv_load_job_id);

	IF v_enable_flag = pkg_common_util.v_y_status THEN
		IF v_status_flag = pkg_common_util.v_n_status THEN
			--This will mark the job status to Y before start
			pkg_common_util.pr_update_start_t_job
			(
				pkg_common_util.v_inb_inv_load_job_id,
				pkg_common_util.v_y_status
			);

			-- Get the count from invoice stg table for which load to stg is completed
			SELECT COUNT (*)
			INTO v_count
			FROM t_inb_inv_stg
			WHERE status = pkg_common_util.v_inb_inv_stg_load_comp;

			-- If count is 0, no records exists to load from stg to main tables
			IF v_count = 0 THEN
                -- if no invoice available to process, log the event in t_fia_event_log table
				pkg_common_util.pr_event_log
				(
					p_event_id          => v_batch_event_id,
					p_process_id        => v_process_id,
					p_proc_name         => v_batch_proc_name,
					p_no_of_rec_proce   => 0,
					p_status            => pkg_common_util.v_no_records_to_process,
					p_process_name      => v_interface_name
				);
			ELSE
                -- log event into t_fia_event_log table with Started status
				pkg_common_util.pr_event_log
				(
					p_event_id          => v_batch_event_id,
					p_process_id        => v_process_id,
					p_proc_name         => v_batch_proc_name,
					p_no_of_rec_proce   => 0,
					p_status            => pkg_common_util.v_status_start,
					p_process_name      => v_interface_name
				);

                -- preprocess invoices
				pr_preprocess_invoices;

				--load invoice level from stg to main tables
				 pr_load_invoice_level;

				-- load container level from stg to main tables
				pr_load_container_level;

				-- load bl level from stg to main tables
				pr_load_bl_level;

				-- load bl level from stg to main tables
				pr_load_so_level;

				-- load line item level from stg to main tables
				pr_load_lineitem_level;

				--Updating the existing failed invoices when corrected invoice loaded into fip
				sp_upd_failed_pre_rec_succ_inv;

				--Delete Failed Records:
				sp_delete_failed_invoice;

				-- RFC-175 Accept Latest invoice if the current primary invoice is in CN Auto Req / Disp.Internal
				pr_accept_latest_invoice;

				--Iterate through each invoice loaded and establish linking with the existing invoices if matching invoice is found
                pr_establish_invoice_linking(null);

				--Invalid EDICODES Received from Carriers
				BEGIN
					UPDATE t_inb_invoice inv
					SET notes=(
						SELECT notes||';INVALID EDICODES:'||edi_codes||';'
						FROM
						(
							SELECT inv_id,LISTAGG(cost_type_code,',') WITHIN GROUP(ORDER BY NULL) edi_codes
							FROM
							(
								SELECT DISTINCT s.inv_id,line.cost_type_code
								FROM   t_inb_invoice s,
									   t_inb_inv_line_item_stg line
								WHERE  s.status = pkg_common_util.v_inb_load_inv_comp
									   AND s.invoice_no = line.invoice_no
									   AND s.carrier_id = line.carrier_id
									   AND s.inv_version = line.inv_version
									   AND s.inv_version = pkg_common_util.v_inb_inv_version_def
									   AND s.message_id = line.message_id
									   AND line.cost_type_id IN (pkg_common_util.v_cnt_default_cost_type_id,pkg_common_util.v_bl_default_cost_type_id)
							) GROUP BY inv_id
						) inside
						WHERE inside.inv_id=inv.inv_id
					) WHERE
					inv.status = pkg_common_util.v_inb_load_inv_comp
					AND
					EXISTS
					(
						SELECT notes||edi_codes
						FROM
						(
							SELECT inv_id,LISTAGG(cost_type_code,',') WITHIN GROUP(ORDER BY NULL) edi_codes
							FROM
							(
								SELECT DISTINCT s.inv_id,line.cost_type_code
								FROM   t_inb_invoice s,
									   t_inb_inv_line_item_stg line
								WHERE  s.status = pkg_common_util.v_inb_load_inv_comp
									   AND s.invoice_no = line.invoice_no
									   AND s.carrier_id = line.carrier_id
									   AND s.inv_version = line.inv_version
									   AND s.inv_version = pkg_common_util.v_inb_inv_version_def
									   AND s.message_id = line.message_id
									   AND line.cost_type_id IN (pkg_common_util.v_cnt_default_cost_type_id,pkg_common_util.v_bl_default_cost_type_id)
							) GROUP BY inv_id
						) inside
						WHERE inside.inv_id=inv.inv_id
					);
				EXCEPTION
					WHEN OTHERS THEN
						NULL;
				END;

				-- update status to 210 in invoice main tables
				UPDATE t_inb_invoice
				SET status = pkg_common_util.v_inb_inv_load_to_final_comp,
				modification_date = SYSDATE,
				last_modified_by = v_modified_by
				WHERE status = pkg_common_util.v_inb_load_inv_comp;

				UPDATE t_inb_inv_stg
				SET status = pkg_common_util.v_inb_inv_load_to_final_comp,
				modification_date = SYSDATE,
				last_modified_by = v_modified_by
				WHERE status = pkg_common_util.v_inb_load_inv_comp;

				COMMIT;

			END IF;

			--This will mark the job status to N, once the loading is completed
			pkg_common_util.pr_update_t_job
			(
				pkg_common_util.v_inb_inv_load_job_id,
				pkg_common_util.v_n_status
			);
		ELSE
		--This will log in the event log that the job is already running
			pkg_common_util.pr_event_log
			(
				p_event_id          => v_batch_event_id,
				p_process_id        => v_process_id,
				p_proc_name         => v_batch_proc_name,
				p_no_of_rec_proce   => 0,
				p_status            => pkg_common_util.v_status_running,
				p_process_name      => v_interface_name
			);
		END IF;
	ELSE
	-- if job enable flag is N this will log in the t_fia_event_log table that the job is disabled
		pkg_common_util.pr_event_log
		(
			p_event_id          => v_batch_event_id,
			p_process_id        => v_process_id,
			p_proc_name         => v_batch_proc_name,
			p_no_of_rec_proce   => 0,
			p_status            => pkg_common_util.v_status_job_disabled,
			p_process_name      => v_interface_name
		);
	END IF;

	IF v_count > 0 THEN
	--Check if any errors are there in the error log table and send email notification for both success and failure
	pkg_common_util.pr_email_message
	(
		p_jobname          => pkg_common_util.v_inb_mail_job_name_inld,
		p_error_process    => pkg_common_util.v_inb_err_process_inld,
		p_process_id       => v_process_id,
		p_interface_name   => v_interface_name
	);

--Check if any errors are there in the error log table and create clear ticket for failure

	pkg_common_util.pr_email_message_cl_tk
	(
		p_jobname          => pkg_common_util.v_inb_mail_job_name_inld,
		p_error_process    => pkg_common_util.v_inb_err_process_inld,
		p_process_id       => v_process_id,
		p_interface_name   => v_interface_name
	);

	END IF;

	-- log event into t_fia_event_log table with Completed status
	pkg_common_util.pr_event_log
	(
		p_event_id          => v_batch_event_id,
		p_process_id        => v_process_id,
		p_proc_name         => v_batch_proc_name,
		p_no_of_rec_proce   => 0,
		p_status            => pkg_common_util.v_status_end,
		p_process_name      => v_interface_name
	);
EXCEPTION
WHEN OTHERS THEN
	v_err_msg := SQLERRM;
	-- log record into t_fia_error_log table for the failure records
	pkg_common_util.pr_error_log
	(
		p_event_id        => v_batch_event_id,
		p_error_type      => pkg_common_util.v_technical_error,
		p_error_process   => pkg_common_util.v_inb_err_process_inld,
		p_log_level       => pkg_common_util.v_error_5,
		p_log_message     => DBMS_UTILITY.FORMAT_ERROR_BACKTRACE,--v_err_msg,
		p_created_by      => v_interface_name
	);

	-- update current status back to N, when there is an exception during the loading
	pkg_common_util.pr_update_t_job
	(
		pkg_common_util.v_inb_inv_load_job_id,
		pkg_common_util.v_n_status
	);
END;

-------------------------------------------------------------------------------
--FUNCTion
--
-------------------------------------------------------------------------------
FUNCTION fn_invoice_pipe
(
	pi_invoice_data					IN 	gref_invoice_cur
) RETURN gt_invoice_loading PIPELINED
IS
	lt_invoice_object go_invoice_loading:=go_invoice_loading(NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,
															 NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,
															 NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,
															 NULL,NULL,NULL,NULL,NULL,NULL, --<<WAVE2 Requirement >>----
															 NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,
															 --Phase II
															 NULL,NULL,NULL,NULL,
															 NULL,
															 --CR98
															 NULL, NULL, NULL,
                                                             NULL, NULL, NULL, NULL, NULL, NULL

															 );

	lt_invoice_ltt	  gtrec_invoice;

	lv_carrier_id					NUMBER;
	lv_ship_mode_id					NUMBER;
	lv_shiptype_id					NUMBER;
	lv_origin_ctry_id				NUMBER;
	lv_dest_ctry_id					NUMBER;
	lv_final_dest_ctry_id			NUMBER;
	lv_srv_prvdr_ctry_id			NUMBER;
	lv_receiver_ctry_id				NUMBER;
	lv_notify_ctry_id				NUMBER;
	lv_vat_sentence_id				NUMBER;
	lv_factory_id					NUMBER;
	lv_currency_id					NUMBER;
	lv_trans_origin_port_code 		VARCHAR2(40);
	lv_trans_dest_port_code			VARCHAR2(40);
	lv_trans_final_dest_city_code 	VARCHAR2(40);
	lv_origin_port_id			  	NUMBER;
	lv_dest_port_id				 	NUMBER;
	lv_final_dest_city_id		 	NUMBER;
	lv_trans_origin_port_id 		NUMBER;
	lv_trans_dest_port_id       	NUMBER;
	lv_trans_final_dest_city_id 	NUMBER;
	lv_incoterm_id              	NUMBER;
	lv_error_msg					VARCHAR2(2000);
	is_duplicate					VARCHAR2(2);
	lv_count						NUMBER;
	lv_new_version					NUMBER;
	lv_container_id					NUMBER;
	lv_bl_check						VARCHAR2(2);
	lv_cont_check					VARCHAR2(2);
	lv_cmp_bl						NUMBER;
	lv_fip_cost_type_code			VARCHAR2(50);
	lv_cost_type_id					NUMBER;
	lr_invoice_rec					t_inb_inv_stg%ROWTYPE;
	lv_default_cost_type_id			NUMBER;
	lv_mcc_hub_code					VARCHAR2(20);
	lv_mcc_hub_id					NUMBER;
	lv_start_date					date;
	lv_end_date						date;
	lv_oncarriage_mode				VARCHAR2(40);
	lv_on_costtype_code				VARCHAR2(40);
	lv_service_provider_city_id		NUMBER;
	lv_service_provider_city_code	VARCHAR2(20);
	lv_no_bls						NUMBER;
	lv_est_pod_date					DATE;
	lv_est_pod_date_check			NUMBER;
	lv_material_check				NUMBER;  --<<WAVE2 Requirement >>----
	lv_is_material_ctry				VARCHAR2(1);
	lv_shipment_no					VARCHAR2(100);
	--PhaseII
	lv_sailtype_id					NUMBER;
	lv_sql_query					VARCHAR2(2000);
	lv_num_count                    NUMBER;
	lv_error_message				VARCHAR2(4000);
	lv_service_provider_code		VARCHAR2(50);
    lv_sailtype_check               VARCHAR2(2); --RFC136
    lv_invoice_date                 DATE; --RFC147
    lv_invoice_year                 NUMBER;
	lv_service_level                VARCHAR2(50); --GLC260
	lv_service_level_id             NUMBER; --GLC260
	lv_service_type                 VARCHAR2(50); --GLC260
	lv_service_type_id              NUMBER; --GLC260
    lv_dest_railramp_port_code      VARCHAR2(50); --GLC260
	lv_dest_railramp_port_id        NUMBER;--GLC260

BEGIN
   /*
	Field Name				 Mandatory
	-----------------------------------------------------------
	carrier_id     				-- yes
	ship_mode_id   				-- yes
	shiptype_id      			-- yes
	origin_ctry_id   			-- yes -- (Check the impact if miss) -- Using Some of Cost types in FCL for cost calculation
	dest_ctry_id       			-- yes -- (Check the impact if miss) -- SAP/Invoice Loading/Legal Verifications/Cost Calculation
	final_dest_ctry_id  		-- yes -- (Check the impact if miss) -- Invoice Loading/Cost Calculations/Legal Verifications
	srv_prvdr_ctry_id     		-- yes
	receiver_ctry_id     		-- yes
	notify_ctry_id        		-- NO  -- (Check the impact if miss) -- Using only in Invoice Loading process only
	vat_sentence_id        		-- NO
	factory_id 					-- NO
	incoterm_id          		-- NO
	currency_id           		-- YES
	origin_port_id 				-- YES -- (Check the impact if miss)  -- Using Some of Cost types in MCC/FCL/LCC for cost calculation
	dest_port_id            	-- YES -- (Check the impact if miss)  -- Using Some of Cost types in FCL/LCC for cost calculation
	final_dest_city_id      	-- YES -- (Check the impact if miss)  -- Using Invoice Loading/SAP/Legal Verification Process
	trans_origin_port_id    	-- N/A
	trans_dest_port_id      	-- N/A
	trans_final_dest_city_id 	-- N/A
   */

	LOOP

	FETCH pi_invoice_data BULK COLLECT INTO lt_invoice_ltt LIMIT 200;

	EXIT WHEN lt_invoice_ltt.COUNT=0;

	FOR i IN 1..lt_invoice_ltt.COUNT
	LOOP

		BEGIN

			is_duplicate:=pkg_common_util.v_n_status;
			lv_carrier_id:=NULL;
			lv_ship_mode_id:=NULL;
			lv_shiptype_id:=NULL;
			lv_origin_ctry_id:=NULL;
			lv_dest_ctry_id:=NULL;
			lv_final_dest_city_id:=NULL;
			lv_srv_prvdr_ctry_id:=NULL;
			lv_receiver_ctry_id:=NULL;
			lv_notify_ctry_id:=NULL;
			lv_vat_sentence_id:=NULL;
			lv_factory_id:=NULL;
			lv_currency_id:=NULL;
			lv_trans_origin_port_code:=NULL;
			lv_trans_dest_port_code:=NULL;
			lv_trans_final_dest_city_code:=NULL;
			lv_dest_port_id:=NULL;
			lv_origin_port_id:=NULL;
			lv_incoterm_id:=NULL;
			lv_new_version:=NULL;
			lv_container_id:=NULL;
			lv_cont_check:=NULL;
			lv_bl_check:=NULL;
			lv_cmp_bl:=NULL;
			lv_fip_cost_type_code:=NULL;
			lv_cost_type_id:=NULL;
			lv_final_dest_ctry_id:=NULL;
			lv_trans_origin_port_id   :=NULL;
			lv_trans_dest_port_id     :=NULL;
			lv_trans_final_dest_city_id:=NULL;
			lv_mcc_hub_code	:=NULL;
			lv_mcc_hub_id	:=NULL;
			lv_error_msg:=NULL;
			lv_default_cost_type_id:=NULL;
			lv_on_costtype_code		:=NULL;
			lv_oncarriage_mode		:=NULL;
			lv_service_provider_city_id:=NULL;
			lv_service_provider_city_code:=NULL;
			lv_est_pod_date	:= NULL;
			lv_est_pod_date_check :=NULL;
			lv_material_check	:=NULL;
			lv_is_material_ctry :=NULL;
			lv_shipment_no		:=NULL;
			--Phase II
			lv_sailtype_id		:=NULL;
			lv_error_message	:=NULL;
			lv_service_provider_code:=NULL;--CR98
            lv_sailtype_check:=NULL; --RFC136
            lv_invoice_date :=NULL;
            lv_invoice_year :=NULL;--RFC147
			lv_service_level :=NULL; --GLC260
	        lv_service_level_id :=NULL; --GLC260
	        lv_service_type :=NULL; --GLC260
	        lv_service_type_id :=NULL; --GLC260
            lv_dest_railramp_port_code :=NULL; --GLC260
	        lv_dest_railramp_port_id :=NULL; --GLC260

			--Duplicate Invoice Checking
			IF 	lt_invoice_ltt(i).category ='DUPLICATE' THEN
				--Ship mode id fetching
				BEGIN
					lv_ship_mode_id:=gt_shipmode_id(lt_invoice_ltt(i).ship_mode);
				EXCEPTION
					WHEN OTHERS THEN
						lv_error_msg:=lv_error_msg||' Ship mode is missed';
				END ;

				BEGIN
					--Getting Carrier Id
					lv_carrier_id := gt_carrier_id(lt_invoice_ltt(i).carrier_forwarder_code||'#'||lv_ship_mode_id);
				EXCEPTION
					WHEN OTHERS THEN
						lv_error_msg:=lv_error_msg||'Carrier id is missed:';
				END;

                lv_invoice_year := extract( year from lt_invoice_ltt(i).invoice_date);
				--CR98
				SELECT COUNT(1) INTO lv_count
				FROM t_inb_invoice invoice
				WHERE     invoice.invoice_no = lt_invoice_ltt(i).invoice_no
				AND invoice.carrier_id = lv_carrier_id
				AND inv_version = pkg_common_util.v_inb_inv_version_def
				AND invoice.active_status = pkg_common_util.v_y_status
				AND service_provider_code = lt_invoice_ltt(i).service_provider_code
                AND invoice_year = lv_invoice_year;--RFC147

				IF lv_count!=0 THEN
					is_duplicate:=pkg_common_util.v_y_status;

					BEGIN
						gt_new_invoice_ver(lt_invoice_ltt(i).invoice_no||'##'||lv_carrier_id||'##'||lt_invoice_ltt(i).service_provider_code||'##'||lv_invoice_year):=gt_new_invoice_ver(lt_invoice_ltt(i).invoice_no||'##'||lv_carrier_id||'##'||lt_invoice_ltt(i).service_provider_code||'##'||lv_invoice_year)+1;
					EXCEPTION
						WHEN OTHERS THEN
					--If invoice already exists then getting maximum inv version
							SELECT MAX(inv_version) INTO lv_count
							FROM t_inb_invoice invoice
							WHERE     invoice.invoice_no = lt_invoice_ltt(i).invoice_no
							AND invoice.carrier_id = lv_carrier_id
							AND invoice.active_status = pkg_common_util.v_y_status
							AND service_provider_code = lt_invoice_ltt(i).service_provider_code
                            AND invoice_year = extract( year from lt_invoice_ltt(i).invoice_date); --RFC147

							gt_new_invoice_ver(lt_invoice_ltt(i).invoice_no||'##'||lv_carrier_id||'##'||lt_invoice_ltt(i).service_provider_code||'##'||lv_invoice_year):=lv_count+1;
					END;



				ELSE
					BEGIN
						--If we get same invoice at same time in staging and record is not exist in FIP Main then we have to update the invoice version
						gt_new_invoice_ver(lt_invoice_ltt(i).invoice_no||'##'||lv_carrier_id||'##'||lt_invoice_ltt(i).service_provider_code||'##'||lv_invoice_year):=gt_new_invoice_ver(lt_invoice_ltt(i).invoice_no||'##'||lv_carrier_id||'##'||lt_invoice_ltt(i).service_provider_code||'##'||lv_invoice_year)+1;
						is_duplicate:=pkg_common_util.v_y_status;
					EXCEPTION
						WHEN OTHERS THEN
					--If invoice already exists then getting maximum inv version
							gt_new_invoice_ver(lt_invoice_ltt(i).invoice_no||'##'||lv_carrier_id||'##'||lt_invoice_ltt(i).service_provider_code||'##'||lv_invoice_year):=lt_invoice_ltt(i).inv_version;
					END;
				END IF;

				lv_new_version:=gt_new_invoice_ver(lt_invoice_ltt(i).invoice_no||'##'||lv_carrier_id||'##'||lt_invoice_ltt(i).service_provider_code||'##'||lv_invoice_year);

			ELSIF lt_invoice_ltt(i).category = 'MISSING_MAPPING' THEN
				lv_start_date:=sysdate;
				lv_error_msg:=NULL;

				--Ship mode id fetching
				BEGIN
					lv_ship_mode_id:=gt_shipmode_id(lt_invoice_ltt(i).ship_mode);
				EXCEPTION
					WHEN OTHERS THEN
						lv_error_message:=lv_error_message||'<ship mode:'||lt_invoice_ltt(i).ship_mode||'>-<V109>';
						lv_error_msg:=lv_error_msg||' Ship mode is missed';
				END ;

				--Carrier id fetching
				BEGIN
					lv_carrier_id := gt_carrier_id(lt_invoice_ltt(i).carrier_forwarder_code||'#'||lv_ship_mode_id);
				EXCEPTION
					WHEN OTHERS THEN
						lv_error_message:=lv_error_message||'<carrier:'||lt_invoice_ltt(i).carrier_forwarder_code||'>-<B311>';
						lv_error_msg:=lv_error_msg||'Carrier id is missed:';
				END;

				--Ship type id fetching
				--Need to Check for Truck and Air
				--Need to check
				BEGIN
					IF lt_invoice_ltt(i).shiptype_code = pkg_common_util.v_inb_mcc_shiptype_code THEN
						lv_shiptype_id := lv_mcc_shiptype_id;
					ELSE
						--Check shiptype for only ocean and Truck
						IF lv_ship_mode_id IN (pkg_common_util.v_ocean_shipmode_1,pkg_common_util.v_truck_shipmode_2) THEN
							lv_shiptype_id:=gt_shiptype_id(lt_invoice_ltt(i).shiptype_code);
						END IF;
					END IF;

				EXCEPTION
					WHEN OTHERS THEN
						lv_error_message:=lv_error_message||'<ship type:'||lt_invoice_ltt(i).shiptype_code||'>-<N092 N091 As ZZ>';
						lv_error_msg:=lv_error_msg||' Ship type id is missed';
				END ;

                --RFC 157
                --Credit Note indicator check
                BEGIN
                  IF lt_invoice_ltt(i).inv_credit_note_indicator NOT IN ('00','ZZ','CT')
                    THEN
                      IF lv_ship_mode_id = pkg_common_util.v_ocean_shipmode_1
                        THEN
                          lv_error_message:=lv_error_message||'<Invoice / Credit Note Indicator '||lt_invoice_ltt(i).inv_credit_note_indicator||' is invalid (B2A01)>';
						  lv_error_msg:=lv_error_msg||'Invoice / Credit Note Indicator is invalid';
                      ELSIF
                          lv_ship_mode_id in (pkg_common_util.v_truck_shipmode_2,pkg_common_util.v_air_shipmode_3)
                          THEN
                            lv_error_message:=lv_error_message||'<Invoice / Credit Note Indicator '||lt_invoice_ltt(i).inv_credit_note_indicator||' is invalid (B308)>';
						    lv_error_msg:=lv_error_msg||'Invoice / Credit Note Indicator is invalid';
                      END IF;
                     END IF;
                     EXCEPTION WHEN OTHERS
                     THEN
                            lv_error_message:=lv_error_message||'<Invoice / Credit Note Indicator '||lt_invoice_ltt(i).inv_credit_note_indicator||' is invalid (B308)>';
						    lv_error_msg:=lv_error_msg||'Invoice / Credit Note Indicator is invalid';
                   END;

				-- Origin Country Id fetching
				--Truck and Pick up mode should not have origin country and it should be at so level
				BEGIN
					IF lv_ship_mode_id = pkg_common_util.v_truck_shipmode_2 AND lt_invoice_ltt(i).truck_invoice_identifier = pkg_common_util.v_truck_pickup_mode THEN
						lv_origin_ctry_id:=NULL;
					ELSE
						lv_origin_ctry_id:=gt_country_id(TRIM(UPPER(lt_invoice_ltt(i).origin_ctry_code)));
					END IF;

				EXCEPTION
					WHEN OTHERS THEN
						lv_error_message:=lv_error_message||'<origin country:'||lt_invoice_ltt(i).origin_ctry_code||'>-<R405 with R401=L>';
						lv_error_msg:=lv_error_msg||' Origin Country id is missed';
				END ;


				--Destination Country id fetching
				BEGIN
				--Truck and Pick up mode should not have origin country and it should be at so level
					IF lv_ship_mode_id = pkg_common_util.v_truck_shipmode_2 AND lt_invoice_ltt(i).truck_invoice_identifier = pkg_common_util.v_truck_pickup_mode THEN
						lv_dest_ctry_id:=NULL;
					ELSE
						lv_dest_ctry_id:=gt_country_id(UPPER(TRIM(lt_invoice_ltt(i).dest_ctry_code)));
					END IF;
				EXCEPTION
					WHEN OTHERS THEN
						lv_error_message:=lv_error_message||'<destination country:'||lt_invoice_ltt(i).dest_ctry_code||'>-<R405 with R401=D>';
						lv_error_msg:=lv_error_msg||' Destination Country id is missed';
				END ;

				--Final Destination country id fetching
				BEGIN

					lv_final_dest_ctry_id:=gt_country_id(UPPER(TRIM(lt_invoice_ltt(i).final_dest_ctry_code)));

				EXCEPTION
					WHEN OTHERS THEN
						lv_error_message:=lv_error_message||'<Final Destination country:'||lt_invoice_ltt(i).final_dest_ctry_code||'>-<R405 with R401=E>';
						lv_error_msg:=lv_error_msg||' Final Destination Country id is missed';
				END ;

				--Service Provider country id fetching
				BEGIN

					lv_srv_prvdr_ctry_id:=gt_country_id(UPPER(TRIM(lt_invoice_ltt(i).srv_prvdr_ctry)));

				EXCEPTION
					WHEN OTHERS THEN
						lv_error_message:=lv_error_message||'<Service Provider Country:'||lt_invoice_ltt(i).srv_prvdr_ctry||'>-<N301 &'||' N302 with N101 as CA>';
						lv_error_msg:=lv_error_msg||' Service Provider Country id is missed';
				END ;


				--Receiver Country Id fetching
				BEGIN

					lv_receiver_ctry_id:=gt_country_id(UPPER(TRIM(lt_invoice_ltt(i).receiver_ctry)));

				EXCEPTION
					WHEN OTHERS THEN
						lv_error_message:=lv_error_message||'<Receiver Country:'||lt_invoice_ltt(i).receiver_ctry||'>-<N301 &'||' N302 with N101 as CN>';
						lv_error_msg:=lv_error_msg||' Receiver Country id is missed';
				END ;

				--Notification Country id
				BEGIN
					lv_notify_ctry_id:=gt_country_id(UPPER(TRIM(lt_invoice_ltt(i).notify_ctry)));

				EXCEPTION
					WHEN OTHERS THEN
					--	lv_error_msg:=lv_error_msg||' Notification Country id is missed';
					NULL;
				END ;


				--Vat Sentence id fetching
				BEGIN
					SELECT vat_sentence_id INTO lv_vat_sentence_id
					FROM t_vat_sentence_code_map
					WHERE vat_sentence_code = lt_invoice_ltt(i).vat_sentence_code;
				EXCEPTION
					WHEN OTHERS THEN
						--lv_error_msg:=lv_error_msg||' Vat Sentence id is missed';
						NULL;
				END ;

				--Factory id fetching
				BEGIN
					lv_factory_id:=gt_factory_id(lt_invoice_ltt(i).factory_code);
				EXCEPTION
					WHEN OTHERS THEN
						BEGIN
							SELECT	po.factory_id, po.incoterm_id
							INTO lv_factory_id,lv_incoterm_id
							FROM	t_inb_po po
							WHERE   po.active_status = pkg_common_util.v_y_status
							AND EXISTS
							(
								SELECT 1
								FROM	t_inb_inv_bl_stg bl
								WHERE     bl.bl_no 						= po.bl_no
										AND bl.invoice_no 				= lt_invoice_ltt(i).invoice_no
										AND bl.carrier_forwarder_code 	= lt_invoice_ltt(i).carrier_forwarder_code
										AND bl.inv_version 				= lt_invoice_ltt(i).inv_version
										AND bl.status 					= pkg_common_util.v_inb_inv_preprocess_start
										AND bl.message_id 				= lt_invoice_ltt(i).message_id
							) AND ROWNUM = 1 AND po.factory_id IS NOT NULL;
						EXCEPTION
							WHEN OTHERS THEN
								--	lv_error_msg:=lv_error_msg||' Factory id is missed';
								NULL;
						END;
				END ;
				--Currency id fetching
				BEGIN
					lv_currency_id:= gt_currency_id(lt_invoice_ltt(i).currency);
				EXCEPTION
					WHEN OTHERS THEN
						lv_error_message:=lv_error_message||'<Currency:'||lt_invoice_ltt(i).currency||'>-<C301>';
						lv_error_msg:=lv_error_msg||' Currency id is missed';
				END ;

				--Trans origin port code fetching
                --CR 107 - Checking MOT and bypassing the mapping for AF and Truck.
				-- Trans codes are applicable only for invoices shipped on or before 31st March 2018
				BEGIN
				  IF lv_ship_mode_id=pkg_common_util.v_ocean_shipmode_1 AND lt_invoice_ltt(i).ship_date <= '31-MAR-2018' THEN
					-- EXECUTE IMMEDIATE 'SELECT fip_city_code
					-- FROM t_location_code_map
					-- WHERE     source = :1
					-- AND source_city_code = :2
					-- AND carrier_forwarder_code = :3' INTO lv_trans_origin_port_code USING pkg_common_util.v_source_inv,UPPER(TRIM(lt_invoice_ltt(i).origin_port_code)),lt_invoice_ltt(i).carrier_forwarder_code ;

					SELECT fip_city_code INTO lv_trans_origin_port_code
					FROM t_location_code_map
					WHERE     source = pkg_common_util.v_source_inv
					AND source_city_code = UPPER(TRIM(lt_invoice_ltt(i).origin_port_code))
					AND carrier_forwarder_code = lt_invoice_ltt(i).carrier_forwarder_code
					AND active_status ='Y'
					AND mot_id = lv_ship_mode_id;

                   ELSE
                  lv_trans_origin_port_code:=UPPER(TRIM(lt_invoice_ltt(i).origin_port_code));

                 END IF;

				EXCEPTION
					WHEN OTHERS THEN
						lv_trans_origin_port_code:=UPPER(TRIM(lt_invoice_ltt(i).origin_port_code));
				END ;

				--Trans Destination Port code fetching
                --CR 107 - Checking MOT and bypassing the mapping for AF and Truck.
				-- Trans codes are applicable only for invoices shipped on or before 31st March 2018
				BEGIN
                 IF lv_ship_mode_id=pkg_common_util.v_ocean_shipmode_1 AND lt_invoice_ltt(i).ship_date <= '31-MAR-2018' THEN
					-- EXECUTE IMMEDIATE 'SELECT fip_city_code
					-- FROM t_location_code_map
					-- WHERE     source = :1
					-- AND source_city_code = :2
					-- AND carrier_forwarder_code = :3' INTO lv_trans_dest_port_code USING pkg_common_util.v_source_inv,pkg_common_util.v_source_inv,UPPER(TRIM(lt_invoice_ltt(i).carrier_forwarder_code));

					SELECT fip_city_code INTO lv_trans_dest_port_code
					FROM t_location_code_map
					WHERE     source = pkg_common_util.v_source_inv
					AND source_city_code = UPPER(TRIM(lt_invoice_ltt(i).dest_port_code))
					AND carrier_forwarder_code = UPPER(TRIM(lt_invoice_ltt(i).carrier_forwarder_code))
					AND active_status ='Y'
					AND mot_id = lv_ship_mode_id;

                 ELSE
                     lv_trans_dest_port_code:=lt_invoice_ltt(i).dest_port_code;

                END IF;

				EXCEPTION
					WHEN OTHERS THEN
						lv_trans_dest_port_code:=lt_invoice_ltt(i).dest_port_code;
				END ;

				--Final Destination Port code fetching
				--CR 107 - Checking MOT and bypassing the mapping for AF and Truck.
				-- Trans codes are applicable only for invoices shipped on or before 31st March 2018
				BEGIN
                 IF lv_ship_mode_id=pkg_common_util.v_ocean_shipmode_1 AND lt_invoice_ltt(i).ship_date <= '31-MAR-2018' THEN
					--Problem Ticket has been raised for below change PRB0045107
					-- EXECUTE IMMEDIATE 'SELECT fip_city_code
					-- FROM t_location_code_map
					-- WHERE     source = :1
					-- AND source_city_code = :2
					-- AND carrier_forwarder_code = :3' INTO lv_trans_final_dest_city_code USING pkg_common_util.v_source_inv,UPPER(TRIM(lt_invoice_ltt(i).final_dest_city_code)),UPPER(TRIM(lt_invoice_ltt(i).carrier_forwarder_code));

					SELECT fip_city_code INTO lv_trans_final_dest_city_code
					FROM t_location_code_map
					WHERE     source = pkg_common_util.v_source_inv
					AND source_city_code = UPPER(TRIM(lt_invoice_ltt(i).final_dest_city_code))
					AND carrier_forwarder_code = UPPER(TRIM(lt_invoice_ltt(i).carrier_forwarder_code))
					AND active_status ='Y'
					AND mot_id = lv_ship_mode_id;

                 ELSE
                  lv_trans_final_dest_city_code:=UPPER(TRIM(lt_invoice_ltt(i).final_dest_city_code));

                END IF;
				EXCEPTION
					WHEN OTHERS THEN
						lv_trans_final_dest_city_code:=UPPER(TRIM(lt_invoice_ltt(i).final_dest_city_code));
				END ;

				--Trans Origin port id is fetching trans_origin_port_id
				BEGIN
					lv_trans_origin_port_id:= gt_location_id(UPPER(TRIM(lv_trans_origin_port_code)));
				EXCEPTION
					WHEN OTHERS THEN
						NULL;
				END ;

				--Trans Destination port id is fetching trans_dest_port_id
				BEGIN
					lv_trans_dest_port_id:= gt_location_id(UPPER(TRIM(lv_trans_dest_port_code)));
				EXCEPTION
					WHEN OTHERS THEN
						NULL;
				END ;

				--Trans  final Destination city id is fetching trans_final_dest_city_id
				BEGIN
					lv_trans_final_dest_city_id:= gt_location_id(UPPER(TRIM(lv_trans_final_dest_city_code)));
				EXCEPTION
					WHEN OTHERS THEN
						NULL;
				END ;

				--Origin port id is fetching
				--Shipmode is Truck and Truck identifier is PICK then we will not get data for Origin Port and Destination
				--We will recieve these details at SO line item level.
				BEGIN
					IF lv_ship_mode_id = pkg_common_util.v_truck_shipmode_2 AND lt_invoice_ltt(i).truck_invoice_identifier = pkg_common_util.v_truck_pickup_mode THEN
						lv_origin_port_id:=NULL;
					ELSE
						lv_origin_port_id:= gt_location_id(UPPER(TRIM(lt_invoice_ltt(i).origin_port_code)));
					END IF;
				EXCEPTION
					WHEN OTHERS THEN
						lv_error_message:=lv_error_message||'<Origin Port:'||lt_invoice_ltt(i).origin_port_code||'>-<R403 with R401=L>';
						lv_error_msg:=lv_error_msg||' Origin port id is missed';
				END ;

				--Destination port id is fetching
				--Shipmode is Truck and Truck identifier is PICK then we will not get data for Origin Port and Destination
				--We will recieve these details at SO line item level.
				BEGIN
					IF lv_ship_mode_id = pkg_common_util.v_truck_shipmode_2 AND lt_invoice_ltt(i).truck_invoice_identifier = pkg_common_util.v_truck_pickup_mode THEN
						lv_dest_port_id:=NULL;
					ELSE
						lv_dest_port_id:= gt_location_id(UPPER(TRIM(lt_invoice_ltt(i).dest_port_code)));
					END IF;
				EXCEPTION
					WHEN OTHERS THEN
						lv_error_message:=lv_error_message||'<Destination Port:'||lt_invoice_ltt(i).dest_port_code||'>-<R403 with R401=D>';
						lv_error_msg:=lv_error_msg||' Destination port id is missed';
				END ;

				--Destination final port id is fetching
				BEGIN
					lv_final_dest_city_id:= gt_location_id(UPPER(TRIM(lt_invoice_ltt(i).final_dest_city_code)));
				EXCEPTION
					WHEN OTHERS THEN
						lv_error_message:=lv_error_message||'<Final Destination Port:'||lt_invoice_ltt(i).final_dest_city_code||'>-<R403 with R401=E>';
						lv_error_msg:=lv_error_msg||' Destination final port id is missed';
				END ;

                -- GLC 260 Starts
                --Destination RailRamp port id is fetching
				BEGIN
					lv_dest_railramp_port_id:= gt_location_id(UPPER(TRIM(lt_invoice_ltt(i).dest_railramp_port_code)));
				EXCEPTION
                    WHEN OTHERS THEN
					NULL;
				END ;

                --Service Level is fetching
				BEGIN
					lv_service_level_id:= gt_srvc_level_id(TRIM(lt_invoice_ltt(i).service_level));
				EXCEPTION
					WHEN OTHERS THEN
                    NULL;
				END ;

                --Service Level is fetching
				BEGIN
					lv_service_type_id:= gt_srvc_type_id(UPPER(TRIM(lt_invoice_ltt(i).service_type)));
				EXCEPTION
					WHEN OTHERS THEN
                    NULL;
				END ;
                -- GLC 260 Ends

				--Service Provider City id is fetching
				BEGIN
					SELECT ll.location_code INTO lv_service_provider_city_code
					FROM t_location_code ll
					WHERE UPPER(TRIM(ll.location_name)) = UPPER(TRIM(lt_invoice_ltt(i).srv_prvdr_city))
					      AND country_id = lv_srv_prvdr_ctry_id
                          AND IS_INVALID_CODE =  pkg_common_util.v_n_status
                          AND ACTIVE_STATUS =  pkg_common_util.v_y_status
						  AND ROWNUM=1;

					lv_service_provider_city_id:= gt_location_id(lv_service_provider_city_code);
				EXCEPTION
					WHEN OTHERS THEN
						NULL;
				END ;

				--Incoterm id is fetching
				BEGIN
					IF lv_incoterm_id IS NULL THEN
						SELECT /*+result_cache*/ incoterm_id INTO lv_incoterm_id
						FROM  t_factory
						WHERE factory_id = lv_factory_id;
					END IF;
					--lv_incoterm_id:=gt_incoterm_id(lv_factory_id);
					--If incoterm id is missed from factory table then assign default incoterm id
					IF lv_incoterm_id IS NULL THEN
							SELECT /*+result_cache*/incoterm_id INTO lv_incoterm_id
							FROM t_incoterm
							WHERE incoterm_code = pkg_common_util.v_inb_incoterm_code_fob;
					END IF;

				EXCEPTION
					WHEN OTHERS THEN
						BEGIN
							SELECT /*+result_cache*/incoterm_id INTO lv_incoterm_id
							FROM t_incoterm
							WHERE incoterm_code = pkg_common_util.v_inb_incoterm_code_fob;
						EXCEPTION
							WHEN OTHERS THEN
								--lv_error_msg:=lv_error_msg||' Incoterm id is missed';
								NULL;
						END;
				END ;

				--Shiptype id 8 And Shiptype code is MCC Handling from Util then assign MCC Hub Code from Destination Port code
				--Shiptype id 8 AND shiptype code IS MCC  then assign MCC Hub code from Origin Port code
				/*CR58 Change Start Here*/
				--Configured mcc cost type code checking


				BEGIN
				SELECT COUNT(line.cost_type_code) INTO lv_num_count
				FROM T_inb_inv_line_item_stg line
				WHERE   line.invoice_no=lt_invoice_ltt(i).invoice_no
				  AND   line.carrier_forwarder_code=lt_invoice_ltt(i).carrier_forwarder_code
				  AND   line.inv_version=lt_invoice_ltt(i).inv_version
				  AND INSTR(UPPER(TRIM(','||lv_costtype_code_mcc||',')), UPPER(TRIM(','||line.cost_type_code||',')))>0
				  AND   line.status=pkg_common_util.v_inb_inv_preprocess_start ;
				  EXCEPTION
					  WHEN OTHERS THEN
						NULL;
				 END;

				IF lt_invoice_ltt(i).shiptype_code = pkg_common_util.v_inb_shiptype_code_mcc AND
				   lv_shiptype_id = lv_mcc_shiptype_id and lv_num_count >0
				THEN
					lv_mcc_hub_code	:= lt_invoice_ltt(i).dest_port_code;
					lv_mcc_hub_id  	:= lv_dest_port_id;
				ELSIF lv_shiptype_id = lv_mcc_shiptype_id THEN
					lv_mcc_hub_code	:= lt_invoice_ltt(i).origin_port_code;
					lv_mcc_hub_id  	:= lv_origin_port_id;
				END IF;

				--<<WAVE2 Requirement >>----
				--Material countries exist
				--This logic is removed
				/*
				IF	gt_material_country_id.COUNT >0 THEN
					BEGIN
						--Check final destination country exist in material countries list
						lv_material_check:=gt_material_country_id(UPPER(TRIM(lt_invoice_ltt(i).final_dest_ctry_code)));
					EXCEPTION
						WHEN OTHERS THEN
							lv_material_check:=NULL;
					END ;
					--If given destination country is under material countries list
					IF lv_material_check IS NOT NULL THEN
						lv_is_material_ctry:='Y';
					END IF;
				END IF;
				*/

				IF NVL(lt_invoice_ltt(i).tax_level,'-') NOT IN ('H','I','N') THEN
					lv_error_msg:=lv_error_msg||' Invalid Tax Level:';
					lv_error_message:=lv_error_message||'<Invalid Tax level:'||lt_invoice_ltt(i).tax_level||'>--<If N9-02 has value then it should be H,If L7-03 has value then it should be I, Otherwise N>';
				ELSE
					IF lt_invoice_ltt(i).tax_level = 'H' THEN
						IF lt_invoice_ltt(i).material_tax_code IS NULL OR lt_invoice_ltt(i).net_amount_include_tax IS NULL OR lt_invoice_ltt(i).material_tax_percentage IS NULL
						THEN
							lv_error_message:=lv_error_message||'<TAX code:'||lt_invoice_ltt(i).material_tax_code||' ,Net Amount:'||lt_invoice_ltt(i).net_amount_include_tax||' and VAT Percentage:'||lt_invoice_ltt(i).material_tax_percentage||' Should not be empty>--<Tax code:N9-02, Net Amount:L3-07, VAT Per:N9-03>';
							lv_error_msg:=lv_error_msg||' TAX CODE ,Net Amount and VAT Percentage Should not be empty';
							is_duplicate:='H';
                            dbms_output.put_line('LOG INNER'||lv_error_msg);
						END IF;
					ELSIF lt_invoice_ltt(i).tax_level = 'I' THEN
						SELECT COUNT(1) INTO lv_material_check
						FROM t_inb_inv_line_item_stg s
						WHERE s.status = pkg_common_util.v_inb_inv_preprocess_start
							  AND s.invoice_no = lt_invoice_ltt(i).invoice_no
							  AND s.carrier_forwarder_code = lt_invoice_ltt(i).carrier_forwarder_code
							  AND s.inv_version = lt_invoice_ltt(i).inv_version
							  AND NVL(s.message_id,'-')  = NVL(lt_invoice_ltt(i).message_id,'-')
							  AND (s.material_tax_code IS NULL OR s.net_amount_include_tax IS NULL);

						IF  lv_material_check > 0 OR lt_invoice_ltt(i).net_amount_include_tax IS NULL THEN
							lv_error_msg:=lv_error_msg||' TAX CODE and Net Amount Should not be empty';
							lv_error_message:=lv_error_message||'<TAX code and Net Amount Should not be empty>--<Tax code:L7-03, Net Amount:L1-06>';
							is_duplicate:='I';
						END IF;

					END IF;

				END IF;

				--Sail type checking for AIR/Truck
				IF lv_ship_mode_id IN (pkg_common_util.v_truck_shipmode_2,pkg_common_util.v_air_shipmode_3) THEN
					BEGIN
						lv_sailtype_id:=gt_sailtype_id(UPPER(TRIM(lt_invoice_ltt(i).sail_type_desc)));
					EXCEPTION
						WHEN OTHERS THEN
							lv_error_message:=lv_error_message||'<Sail Type:'||lt_invoice_ltt(i).sail_type_desc||' is Mandatory for AIR/Truck>';
							lv_error_msg:=lv_error_msg||'Sail Type is Mandatory for AIR/Truck';
					END ;
				END IF;

				IF  lv_ship_mode_id = pkg_common_util.v_truck_shipmode_2 AND
					NVL(lt_invoice_ltt(i).truck_invoice_identifier,'-') NOT IN (pkg_common_util.v_truck_pickup_mode,pkg_common_util.v_truck_mainhaulage_mode) THEN
					lv_error_message:=lv_error_message||'<Truck Mode should have Truck invoice identifier:'||lt_invoice_ltt(i).truck_invoice_identifier||' value>';
					lv_error_msg:=lv_error_msg||'Truck Mode should have Truck invoice identifier value';
				END IF;

 				IF lv_error_msg IS NULL THEN
 					lv_bl_check		:=pkg_common_util.v_y_status;
					lv_cont_check	:=pkg_common_util.v_y_status;


					BEGIN
							SELECT * INTO lr_invoice_rec
							FROM 	t_inb_inv_stg invoice
							WHERE   invoice.invoice_no = lt_invoice_ltt(i).invoice_no
									AND invoice.carrier_forwarder_code = lt_invoice_ltt(i).carrier_forwarder_code
									AND invoice.inv_version = lt_invoice_ltt(i).inv_version
									AND message_id = lt_invoice_ltt(i).message_id;
					EXCEPTION
						WHEN OTHERS THEN
							lr_invoice_rec:=NULL;
					END;
--                    lv_sailtype_check:=pkg_common_util.v_y_status;--RFC136

					--//6.7.1 Changes to the Shipment Feed from GTNexus
					IF fn_costtypes_check_for_estpod(lt_invoice_ltt(i).invoice_no,null,lt_invoice_ltt(i).carrier_forwarder_code,'INVOICE_LODING',lv_costtypes_code_val) = 0 THEN
						lv_est_pod_date_check:=0;
					ELSE
						lv_est_pod_date_check:=1;
					END IF;



					---Why we are using Max (est_pod_date) becasue for particular container may have multiple shipments during configured period
					---So we are considering latest est_pod_date

					--//6.7.1 Changes to the Shipment Feed from GTNexus
					--For eliminating duplicate container ,use dest country id while checking Shipment Data
					SELECT  COUNT(1),MAX(est_pod_date),MAX(shipment.shpt_id) INTO lv_count,lv_est_pod_date,lv_shipment_no
					FROM	t_inb_inv_container_stg cont,
							t_inb_po consolcont,
							t_inb_shipment shipment
					WHERE
						 cont.status = pkg_common_util.v_inb_inv_preprocess_start
						AND cont.invoice_no = lt_invoice_ltt(i).invoice_no
						AND cont.carrier_forwarder_code = lt_invoice_ltt(i).carrier_forwarder_code
						AND cont.inv_version = lt_invoice_ltt(i).inv_version
						AND consolcont.container_no = cont.container_no
						AND consolcont.shpt_id = shipment.shpt_id
						AND lt_invoice_ltt(i).ship_date BETWEEN
							( CASE WHEN lv_est_pod_date_check=0 THEN shipment.est_pod_date - v_ship_date_tolerance ELSE   shipment.shipped_date - v_ship_date_tolerance END )
						AND ( CASE WHEN lv_est_pod_date_check=0 THEN shipment.est_pod_date + v_ship_date_tolerance  ELSE  shipment.shipped_date + v_ship_date_tolerance END )
						AND lv_dest_ctry_id = shipment.pod_ctry_id
						AND consolcont.active_status = pkg_common_util.v_y_status
						AND shipment.active_status = pkg_common_util.v_y_status
						AND rownum =1
						AND cont.message_id = lt_invoice_ltt(i).message_id ;

					IF lv_count = 0 THEN
						lv_cont_check	:=pkg_common_util.v_n_status;
					END IF;

					IF lv_shipment_no IS NOT NULL THEN
						gv_shipment_no_val(lv_shipment_no):=lv_shipment_no;
					END IF;

					lv_shipment_no:=NULL;

					--START CR136
                    SELECT count((SELECT 	ss.sail_type_desc
                                        FROM 	t_sailtype ss
                                        WHERE 	ss.sail_type_id = NVL(shipment.sail_type_id,1)
                                                AND ROWNUM =1
                                                AND INSTR(ss.invoice_reference_name||'#',NVL((SELECT pp.sail_type_desc||'#' FROM t_sailtype pp WHERE pp.invoice_reference_name=lt_invoice_ltt(i).sail_type_desc),ss.invoice_reference_name||'#'))>0)),
                                                NVL(lv_est_pod_date,MAX(shipment.est_pod_date)),MAX(shipment.shpt_id) INTO lv_count,lv_est_pod_date,lv_shipment_no
                    FROM
                    (
                        SELECT consolbl.sail_type_id sail_type_id,
                                est_pod_date,shipment.shpt_id
                        FROM
                                t_inb_inv_bl_stg bl,
                                t_inb_po consolbl,
                                t_inb_shipment shipment
                        WHERE
                                bl.invoice_no = lt_invoice_ltt(i).invoice_no
                                AND bl.carrier_forwarder_code = lt_invoice_ltt(i).carrier_forwarder_code
                                AND bl.inv_version = lt_invoice_ltt(i).inv_version
                                AND bl.status = pkg_common_util.v_inb_inv_preprocess_start
                                AND consolbl.bl_no = bl.bl_no
                                AND consolbl.active_status =    pkg_common_util.v_y_status
                                AND shipment.shpt_id = consolbl.shpt_id
                                AND shipment.active_status =  pkg_common_util.v_y_status
                                AND rownum=1
                                AND message_id = lt_invoice_ltt(i).message_id
                        UNION ALL
                        --For SO Data need to check with BL NO of SOs
						--PRB0049949 For changing so table related BL_NO with Invoice Master BL No to find the COMASN data
                        SELECT  consolbl.sail_type_id sail_type_id,
                                est_pod_date,shipment.shpt_id
                        FROM
                                t_inb_inv_so_stg bl,
                                t_inb_po consolbl,
                                t_inb_shipment shipment
                        WHERE
                                bl.invoice_no = lt_invoice_ltt(i).invoice_no
                                AND bl.carrier_forwarder_code = lt_invoice_ltt(i).carrier_forwarder_code
                                AND bl.inv_version = lt_invoice_ltt(i).inv_version
                                AND bl.status = pkg_common_util.v_inb_inv_preprocess_start
                                AND consolbl.bl_no = lr_invoice_rec.master_bl_no --Master BL No is used here
                                AND consolbl.active_status =    pkg_common_util.v_y_status
                                AND shipment.shpt_id = consolbl.shpt_id
                                AND shipment.active_status =  pkg_common_util.v_y_status
                                AND rownum=1
                                AND message_id = lt_invoice_ltt(i).message_id
                    ) shipment;

					IF lv_shipment_no IS NULL THEN
                        lv_bl_check		:=pkg_common_util.v_n_status;
                    ELSIF lv_shipment_no IS NOT NULL AND lv_count > 0 AND lv_ship_mode_id <> pkg_common_util.v_ocean_shipmode_1 THEN
                        lv_sailtype_check   :=pkg_common_util.v_y_status;
                    ELSIF lv_shipment_no IS NOT NULL AND lv_count =0 THEN
                        lv_est_pod_date := NULL;
                        lv_shipment_no := NULL;
                        lv_bl_check	:=pkg_common_util.v_n_status;
						lv_sailtype_check :=pkg_common_util.v_n_status;
					END IF;
					-- END RFC136

					IF lv_shipment_no IS NOT NULL THEN
						gv_shipment_no_val(lv_shipment_no):=lv_shipment_no;
					END IF;

					--Checking Bl count with other bls from po in case of MBL
					IF lr_invoice_rec.invoice_level =  pkg_common_util.v_mbl_indicator THEN
						lv_no_bls:=0;
						SELECT COUNT(1) INTO lv_no_bls
						FROM   t_inb_inv_bl_stg bl
						WHERE  bl.invoice_no = lt_invoice_ltt(i).invoice_no
							   AND bl.carrier_forwarder_code = lt_invoice_ltt(i).carrier_forwarder_code
							   AND bl.inv_version = lt_invoice_ltt(i).inv_version
							   AND bl.bl_no = lr_invoice_rec.master_bl_no
							   AND bl.status =  pkg_common_util.v_inb_inv_preprocess_start
							   AND bl.message_id = lt_invoice_ltt(i).message_id;

						IF lv_no_bls > 0 THEN

							BEGIN
								SELECT CASE WHEN lr_invoice_rec.bl_count=original_count THEN 1 ELSE 0 END INTO lv_cmp_bl
								FROM (
								SELECT
									  COUNT(distinct po.bl_no) original_count
								 FROM t_inb_po po,
									  t_inb_shipment shipment
								WHERE
									  po.container_no IN
														(SELECT DISTINCT container_no FROM t_inb_po WHERE bl_no=lr_invoice_rec.master_bl_no
														 AND active_status = pkg_common_util.v_y_status )
									  AND po.shpt_id = shipment.shpt_id
									  AND po.active_status = shipment.active_status
									  AND po.active_status = pkg_common_util.v_y_status
									  AND lr_invoice_rec.status =  pkg_common_util.v_inb_inv_preprocess_start
									  AND lr_invoice_rec.invoice_level =  pkg_common_util.v_mbl_indicator);

							EXCEPTION
								WHEN OTHERS THEN
									NULL;
							END;
						END IF;
					END IF;
				END IF;

			ELSIF lt_invoice_ltt(i).category ='MISSING_CON_MAPPING'	THEN
				lv_error_msg:=NULL;
				 BEGIN
					 lv_carrier_id := lt_invoice_ltt(i).carrier_id;
				 EXCEPTION
					WHEN OTHERS THEN
						lv_error_message:=lv_error_message||'<Carrier:'||lt_invoice_ltt(i).carrier_forwarder_code||'>-<B311>';
						lv_error_msg:='Carrier id is missed:';
				END;

				--No Container Type for LCL,MCC Shiptype and tagged default container
				/* IF lt_invoice_ltt(i).ship_type_id = lv_lcl_shiptype_id THEN
						lv_container_id:=273;

				ELSIF lt_invoice_ltt(i).ship_type_id = lv_mcc_shiptype_id AND lt_invoice_ltt(i).shiptype_code != pkg_common_util.v_inb_mcc_shiptype_code THEN
						lv_container_id:=273;
				ELSE
					BEGIN
						lv_container_id:=gt_container_types_det(lt_invoice_ltt(i).container_type);

						--MCC Handling shiptype should not have default container type,if it has raise any error
						IF lt_invoice_ltt(i).ship_type_id = lv_mcc_shiptype_id
						   AND lt_invoice_ltt(i).shiptype_code = pkg_common_util.v_inb_mcc_shiptype_code
						   AND lv_container_id = 273
						THEN
							lv_error_msg:=lv_error_msg||'Default Container id is assigned for MCC Handling';
							lv_error_message:=lv_error_message||'<Container Type:'||lt_invoice_ltt(i).container_type||'>-<N722>';
						END IF;

					EXCEPTION
						WHEN OTHERS THEN
							lv_error_message:=lv_error_message||'<Container Type:'||lt_invoice_ltt(i).container_type||'>-<N722>';
							lv_error_msg:=lv_error_msg||' Container id missed';
					END;
				END IF; */

				--START PRB0051461 Logic for MCC similar to FCL
				IF lt_invoice_ltt(i).ship_type_id = lv_lcl_shiptype_id THEN
						lv_container_id:=273;
				ELSE
					BEGIN
						--START PRB0054690
						IF lt_invoice_ltt(i).shiptype_code = pkg_common_util.v_inb_shiptype_code_mcc THEN
							lv_container_id:=gt_container_types_det(NVL(lt_invoice_ltt(i).container_type,'0000'));
						ELSE
							lv_container_id:=gt_container_types_det(lt_invoice_ltt(i).container_type);
						END IF;
						--END PRB0054690


						--MCC Handling shiptype should not have default container type,if it has raise any error
						IF lt_invoice_ltt(i).shiptype_code = pkg_common_util.v_inb_mcc_shiptype_code AND lv_container_id = 273 THEN
							lv_error_msg:=lv_error_msg||'Default Container id is assigned for MCC Handling';
							lv_error_message:=lv_error_message||'<Container Type:'||lt_invoice_ltt(i).container_type||'>-<N722>';
						END IF;

					EXCEPTION
						WHEN OTHERS THEN
							lv_error_message:=lv_error_message||'<Container Type:'||lt_invoice_ltt(i).container_type||'>-<N722>';
							lv_error_msg:=lv_error_msg||' Container id missed';
					END;
				END IF;
				--END PRB0051461 Logic for MCC similar to FCL

			ELSIF lt_invoice_ltt(i).category ='COST_TYPE_MAPPING' THEN

				--Container line item and Carrier :MAEU and Cost type code 1016 checking only
				--CR 005 (Change Request No In SOW)
				IF lt_invoice_ltt(i).container_no = pkg_common_util.v_container_indicator
				   AND pkg_common_util.v_pre_process_carrier = lt_invoice_ltt(i).carrier_forwarder_code
				   AND pkg_common_util.V_pre_process_cost_code = lt_invoice_ltt(i).cost_type_code
				THEN
					BEGIN
                        SELECT  cost_type_code, trans_mode INTO lv_on_costtype_code,lv_oncarriage_mode
						FROM    t_inb_oncarriage_trans_map
						WHERE   carrier_code			= lt_invoice_ltt(i).carrier_forwarder_code
						        AND final_dest_city_code 	= lt_invoice_ltt(i).final_dest_city_code
								AND pod_city_code			= lt_invoice_ltt(i).dest_port_code;
					EXCEPTION
						WHEN OTHERS THEN
							lv_on_costtype_code:=NULL;
							lv_oncarriage_mode:=NULL;
					END ;
				END IF;

				--Actually this field for CONTAINER_BL_IDENTIFIER and container no column is used for this instead of creating new field
				IF lt_invoice_ltt(i).container_no = pkg_common_util.v_container_indicator THEN
					lv_default_cost_type_id:=pkg_common_util.v_cnt_default_cost_type_id;
				ELSE
					lv_default_cost_type_id:=pkg_common_util.v_bl_default_cost_type_id;
				END IF;

				BEGIN
					SELECT	fip_cost_type_code INTO lv_fip_cost_type_code
					FROM	t_costcode_mapping
					WHERE 	edi_cost_code = NVL(lv_on_costtype_code,NVL(lt_invoice_ltt(i).cost_type_code,lv_default_cost_type_id));

				EXCEPTION
					WHEN OTHERS THEN
					BEGIN
						SELECT	fip_cost_type_code INTO lv_fip_cost_type_code
						FROM	t_costcode_mapping
						WHERE 	edi_cost_code = lv_default_cost_type_id;
					EXCEPTION
						WHEN OTHERS THEN
							NULL;
					END;
				END ;

                --RFC-202 Ocean Freight all-in is removed for US invoices with shipment date on or after '01-JUL-2020'
				IF lt_invoice_ltt(i).final_dest_ctry_id = pkg_common_util.v_country_id_us
				   AND lv_fip_cost_type_code = pkg_common_util.v_cost_type_ocean_frt
                   AND lt_invoice_ltt(i).ship_date < pkg_common_util.v_start_date_new_ocean_tender
                   THEN
				    BEGIN
						SELECT	key_value INTO lv_fip_cost_type_code
						FROM	t_fia_config
						WHERE   key_category = pkg_common_util.v_cost_type_us
								AND key_name = lv_fip_cost_type_code;
					EXCEPTION
						WHEN OTHERS THEN
							lv_fip_cost_type_code:=NULL;
					END;
				END IF;

				--Cost type id fetching through cost type code
				BEGIN
						lv_cost_type_id:=gt_costtype_id(NVL(lv_fip_cost_type_code,lv_default_cost_type_id));
				EXCEPTION
					WHEN OTHERS THEN
						lv_cost_type_id:=NULL;
						lv_error_msg:=' Cost type id is missed';
				END;

			ELSIF lt_invoice_ltt(i).category ='MISSING_SO_MAPPING' THEN
					lv_error_msg:=NULL;
				--Origin port id is fetching
				BEGIN
					lv_origin_port_id:= gt_location_id(UPPER(TRIM(lt_invoice_ltt(i).origin_port_code)));
				EXCEPTION
					WHEN OTHERS THEN
						lv_error_message:=lv_error_message||'<Origin Port:'||lt_invoice_ltt(i).origin_port_code||'>-<N722>';
						lv_error_msg:=lv_error_msg||' Origin port id is missed';
				END ;

				--Destination port id is fetching
				BEGIN
					lv_dest_port_id:= gt_location_id(UPPER(TRIM(lt_invoice_ltt(i).dest_port_code)));
				EXCEPTION
					WHEN OTHERS THEN
						lv_error_message:=lv_error_message||'<Destination Port:'||lt_invoice_ltt(i).dest_port_code||'>-<N722>';
						lv_error_msg:=lv_error_msg||' Destination port id is missed';
				END ;

				-- Origin Country Id fetching
				BEGIN
					lv_origin_ctry_id:=gt_country_id(TRIM(UPPER(lt_invoice_ltt(i).origin_ctry_code)));
				EXCEPTION
					WHEN OTHERS THEN
						lv_error_message:=lv_error_message||'<Origin Country:'||lt_invoice_ltt(i).origin_ctry_code||'>-<N722>';
						lv_error_msg:=lv_error_msg||' Origin Country id is missed';
				END ;

				--Destination Country id fetching
				BEGIN
				--Truck and Pick up mode should not have origin country and it should be at so level
					lv_dest_ctry_id:=gt_country_id(UPPER(TRIM(lt_invoice_ltt(i).dest_ctry_code)));
				EXCEPTION
					WHEN OTHERS THEN
						lv_error_message:=lv_error_message||'<Destination Country:'||lt_invoice_ltt(i).dest_ctry_code||'>-<N722>';
						lv_error_msg:=lv_error_msg||' Destination Country id is missed';
				END ;
			END IF;

		EXCEPTION
			WHEN OTHERS THEN
				NULL;
		END;

			lt_invoice_object.invoice_no         			 :=	 lt_invoice_ltt(i).invoice_no;
			lt_invoice_object.carrier_forwarder_code         :=  lt_invoice_ltt(i).carrier_forwarder_code;
			lt_invoice_object.inv_version         			 :=  lt_invoice_ltt(i).inv_version;
			lt_invoice_object.carrier_id         			 :=  NVL(lv_carrier_id,lt_invoice_ltt(i).carrier_id);
			lt_invoice_object.ship_mode_id         			 :=  lv_ship_mode_id;
			lt_invoice_object.ship_type_id         			 :=  lv_shiptype_id;
			lt_invoice_object.origin_city_id         		 :=  lv_origin_ctry_id;
			lt_invoice_object.dest_city_id         			 :=  lv_dest_ctry_id;
			lt_invoice_object.final_dest_city_id         	 :=	 lv_final_dest_city_id;
			lt_invoice_object.srv_prvdr_ctry_id         	 :=	 lv_srv_prvdr_ctry_id;
			lt_invoice_object.receiver_ctry_id         		 :=  lv_receiver_ctry_id;
			lt_invoice_object.notify_ctry_id         		 :=  lv_notify_ctry_id;
			lt_invoice_object.vat_sentence_id         		 :=  lv_vat_sentence_id;
			lt_invoice_object.factory_id         			 :=  lv_factory_id;
			lt_invoice_object.currency_id         			 :=  lv_currency_id;
			lt_invoice_object.trans_origin_port_code         :=  lv_trans_origin_port_code;
			lt_invoice_object.trans_dest_port_code           :=  lv_trans_dest_port_code;
			lt_invoice_object.trans_final_dest_city_code     :=  lv_trans_final_dest_city_code;
			lt_invoice_object.origin_port_id                 :=  lv_origin_port_id;
			lt_invoice_object.dest_port_id                   :=  lv_dest_port_id;
			lt_invoice_object.trans_origin_port_id           :=  lv_trans_origin_port_id;
			lt_invoice_object.trans_dest_port_id             :=  lv_trans_dest_port_id;
			lt_invoice_object.trans_final_dest_city_id       :=  lv_trans_final_dest_city_id;
			lt_invoice_object.incoterm_id         			 :=  lv_incoterm_id;
			lt_invoice_object.error_flag					 :=  CASE WHEN lv_error_msg IS NULL THEN pkg_common_util.v_n_status ELSE pkg_common_util.v_y_status END;
			lt_invoice_object.is_duplicate					 :=  is_duplicate; -- This field is used to check mandatory values at Tax level logic
			lt_invoice_object.new_inv_version				 := NVL(lv_new_version,lt_invoice_ltt(i).new_inv_version);
			lt_invoice_object.container_type_id				 := lv_container_id;
			lt_invoice_object.is_container_avail			 := lv_cont_check;
			lt_invoice_object.is_bl_avail					 := lv_bl_check;
			lt_invoice_object.cmp_bl_count					 := lv_cmp_bl;
			lt_invoice_object.cost_type_code				 := lt_invoice_ltt(i).cost_type_code;
			lt_invoice_object.fip_cost_type_cost			 := lv_fip_cost_type_code;
			lt_invoice_object.cost_type_id					 := lv_cost_type_id;
			lt_invoice_object.container_no					 := lt_invoice_ltt(i).container_no;
			lt_invoice_object.final_dest_ctry_id			 := lv_final_dest_ctry_id;
			lt_invoice_object.mcc_hub_code					 := lv_mcc_hub_code;
			lt_invoice_object.mcc_hub_id			 		 := lv_mcc_hub_id;
			lt_invoice_object.oncarriage_trans_mode			 := NVL(lv_oncarriage_mode,lt_invoice_ltt(i).oncarriage_trans_mode);
			lt_invoice_object.srv_prvdr_city				 := lt_invoice_ltt(i).srv_prvdr_city;
			lt_invoice_object.srv_prvdr_city_id				 := lv_service_provider_city_id;
			lt_invoice_object.new_cost_type_code			 := NVL(lv_on_costtype_code,lt_invoice_ltt(i).cost_type_code);
			lt_invoice_object.est_pod_date					 := lv_est_pod_date;
			lt_invoice_object.message_id					 := lt_invoice_ltt(i).message_id;

			--<<WAVE2 Requirement >>----
			lt_invoice_object.tax_level						:= lt_invoice_ltt(i).tax_level;
			lt_invoice_object.tax_code_qualifier			:= lt_invoice_ltt(i).tax_code_qualifier;
			lt_invoice_object.material_tax_code				:= lt_invoice_ltt(i).material_tax_code;
			lt_invoice_object.material_tax_percentage		:= lt_invoice_ltt(i).material_tax_percentage;
			lt_invoice_object.exchange_rate					:= lt_invoice_ltt(i).exchange_rate;
			lt_invoice_object.local_currency				:= lt_invoice_ltt(i).local_currency;
			lt_invoice_object.net_amount_include_tax		:= lt_invoice_ltt(i).net_amount_include_tax;
			lt_invoice_object.net_amount_in_local_currency	:= lt_invoice_ltt(i).net_amount_in_local_currency;
			lt_invoice_object.is_material_country			:= NVL(lv_is_material_ctry,'N');
			--Phase II
			lt_invoice_object.sail_type_desc				:= lt_invoice_ltt(i).sail_type_desc;
			lt_invoice_object.sail_type_id					:= lv_sailtype_id;
			lt_invoice_object.is_sailtype_avail				:= lv_sailtype_check; --RFC136
			lt_invoice_object.truck_invoice_identifier		:= lt_invoice_ltt(i).truck_invoice_identifier;

			lt_invoice_object.error_message					:= lv_error_message;

			lt_invoice_object.service_provider_code			:= NVL(lv_service_provider_code,lt_invoice_ltt(i).service_provider_code);
            lt_invoice_object.invoice_date                  :=lt_invoice_ltt(i).invoice_date; --RFC147
            lt_invoice_object.inv_credit_note_indicator     :=lt_invoice_ltt(i).inv_credit_note_indicator; --RFC 157
			lt_invoice_object.service_level                 :=lt_invoice_ltt(i).service_level; --GLC260
			lt_invoice_object.service_level_id              :=CASE WHEN lv_ship_mode_id=1  THEN nvl(lv_service_level_id,1) ELSE lv_service_level_id END; --GLC260
			lt_invoice_object.service_type                  :=lt_invoice_ltt(i).service_type; --GLC260
			lt_invoice_object.service_type_id               :=lv_service_type_id; --GLC260
			lt_invoice_object.dest_railramp_port_code       :=lt_invoice_ltt(i).dest_railramp_port_code; --GLC260
			lt_invoice_object.dest_railramp_port_id         :=lv_dest_railramp_port_id; --GLC260


			PIPE ROW(lt_invoice_object);

	END LOOP;

	END LOOP;

	CLOSE  pi_invoice_data;

	RETURN;
EXCEPTION
	WHEN OTHERS THEN
		NULL;
END fn_invoice_pipe;

 /*-------------------------------------------------------------------------------------------------
         NAME:          SP_NOTIFICATION_REC_INSERTION
         PURPOSE:      Frame the notification object
         REVISIONS:
         VER            DATE                     AUTHOR                       DESCRIPTION
         ---------  ----------                  ---------------       ------------------------------------
         1.0        8/18/2016                    Naresh               Procedure is created.
      -------------------------------------------------------------------------------------------------*/
PROCEDURE sp_notification_rec_insertion
(
	pi_invoice_no				IN 	VARCHAR2,
	pi_carrier_id				IN	NUMBER,
	pi_notification_category	IN  VARCHAR2,
	pi_notification_reason		IN	VARCHAR2,
	pi_market_user_id			IN 	NUMBER,
	pi_escalation_grp_id        IN NUMBER DEFAULT NULL,
    pi_reminder_count           IN NUMBER DEFAULT NULL,
	pi_final_dest_ctry          IN VARCHAR2
)
IS
	lv_notification_rec			t_inb_notifications%ROWTYPE;
BEGIN

	lv_notification_rec.msg_id					:= SEQ_INB_NOTIFICATIONS.NEXTVAL;
	lv_notification_rec.notification_category	:= pi_notification_category;
	lv_notification_rec.invoice_no				:= pi_invoice_no;
	lv_notification_rec.carrier					:= fn_get_common_description(pi_carrier_id,'CARRIER');
	lv_notification_rec.notification_reason		:= pi_notification_reason;
	lv_notification_rec.created_date			:= SYSDATE;
	lv_notification_rec.email_flag				:= pkg_common_util.v_n_status;
	lv_notification_rec.market_user_grp_id		:= pi_market_user_id;
	lv_notification_rec.escalation_grp_Id       := pi_escalation_grp_id;
	lv_notification_rec.reminder_count          := pi_reminder_count;
	lv_notification_rec.final_dest_ctry         := pi_final_dest_ctry;

	INSERT INTO t_inb_notifications VALUES lv_notification_rec;

	COMMIT;

EXCEPTION
	WHEN OTHERS THEN
		NULL;
END sp_notification_rec_insertion;
 /*-------------------------------------------------------------------------------------------------
         NAME:          FN_COSTTYPES_CHECK_FOR_ESTPOD
         PURPOSE:       If Demurrage related cost types exists then it will return 0 otherwise 1
         REVISIONS:
         VER            DATE                     AUTHOR                       DESCRIPTION
         ---------  ----------                  ---------------       ------------------------------------
         1.0        8/18/2016                    Naresh               Function is created.
      -------------------------------------------------------------------------------------------------*/
FUNCTION fn_costtypes_check_for_estpod
(
	pi_invoice_no				IN 	VARCHAR2,
	pi_inv_id					IN 	NUMBER,
	pi_carrier_id				IN 	VARCHAR2,
	pi_check_at					IN 	VARCHAR2, -- INVOICE_LODING,COST_SPLIT
	pi_costtypes_list			IN 	VARCHAR2
) RETURN NUMBER
IS
	lv_count					NUMBER;
BEGIN
	IF pi_check_at = 'INVOICE_LODING' THEN
		SELECT COUNT(1) INTO lv_count
		FROM   t_inb_inv_line_item_stg stg
		WHERE  stg.status = pkg_common_util.v_inb_inv_preprocess_start
				AND stg.invoice_no = pi_invoice_no
				AND stg.carrier_forwarder_code = pi_carrier_id
				AND stg.inv_version = pkg_common_util.v_inb_inv_version_def
				AND stg.cost_type_code IN (
													SELECT edi_cost_code
													FROM   t_costcode_mapping s
													WHERE  s.edi_cost_code IN
													(
														SELECT ''||(column_value)||''  FROM xmltable(('"'    || REPLACE(pi_costtypes_list, ',', '","')      || '"'))
													)
										   );
	ELSIF pi_check_at = 'COST_SPLIT' THEN

		SELECT COUNT(s.no_recs) INTO lv_count
		FROM
		(
			SELECT 1 no_recs FROM   t_inb_inv_cont_line_item
			WHERE  inv_version = pkg_common_util.v_inb_inv_version_def
					AND inv_id = pi_inv_id
					AND cost_type_id IN (SELECT cost_type_id
										 FROM   t_costtype
										 WHERE	cost_Type_code IN
												(
													SELECT fip_cost_type_code
													FROM   t_costcode_mapping s
													WHERE  s.edi_cost_code IN
													(
														SELECT ''||(column_value)||''  FROM xmltable(('"'    || REPLACE(pi_costtypes_list, ',', '","')      || '"'))
													)
												)
										)
					AND active_status = pkg_common_util.v_y_status
			UNION ALL
			SELECT 1 FROM   t_inb_inv_cont_line_item
			WHERE  inv_version = pkg_common_util.v_inb_inv_version_def
					AND inv_id = pi_inv_id
					AND cost_type_id IN (SELECT cost_type_id
										 FROM   t_costtype
										 WHERE	cost_Type_code IN
												(
													SELECT fip_cost_type_code
													FROM   t_costcode_mapping s
													WHERE  s.edi_cost_code IN
													(
														SELECT ''||(column_value)||''  FROM xmltable(('"'    || REPLACE(pi_costtypes_list, ',', '","')      || '"'))
													)
												)
										)
					AND active_status = pkg_common_util.v_y_status
		) S;

	ELSE
		RETURN 1;
	END IF;
dbms_output.put_line('CHECK FUNCTION --'||lv_count);
	IF lv_count > 0 THEN
		RETURN 0;
	ELSE
		RETURN 1;
	END IF;

EXCEPTION
	WHEN OTHERS THEN

		RETURN 1;
END fn_costtypes_check_for_estpod;

 /*-------------------------------------------------------------------------------------------------
         NAME:          FN_GET_CARRIER_ASSIGNED_ROLEID
         PURPOSE:       Assigned role id for Carrier
         REVISIONS:
         VER            DATE                     AUTHOR                       DESCRIPTION
         ---------  ----------                  ---------------       ------------------------------------
         1.0        8/18/2016                    Naresh               Function is created.
      -------------------------------------------------------------------------------------------------*/
FUNCTION fn_get_carrier_assigned_roleid
(
	pi_carrier_id				IN 	NUMBER
) RETURN NUMBER
IS
	lv_role_id					NUMBER;
BEGIN

	SELECT role_id INTO lv_role_id
	FROM   t_groups
	WHERE  role_code IN (
		SELECT carrier_code
		FROM   t_carrier
		WHERE  carrier_id = pi_carrier_id
	);

	RETURN lv_role_id;

EXCEPTION
	WHEN OTHERS THEN
		RETURN NULL;
END fn_get_carrier_assigned_roleid;

 /*-------------------------------------------------------------------------------------------------
         NAME:          FN_GET_CARRIER_ID_BY_CODE
         PURPOSE:       Getting Carrier id by Carrier Code
         REVISIONS:
         VER            DATE                     AUTHOR                       DESCRIPTION
         ---------  ----------                  ---------------       ------------------------------------
         1.0        8/18/2016                    Naresh               Function is created.
      -------------------------------------------------------------------------------------------------*/
FUNCTION fn_get_carrier_id_by_code
(
	pi_carrier_code				IN 	VARCHAR2
) RETURN NUMBER
IS
	lv_carrier_id				NUMBER;
BEGIN
	SELECT carrier_id INTO lv_carrier_id
	FROM  t_carrier
	WHERE carrier_code = pi_carrier_code
	AND   active_status = pkg_common_util.v_y_status
	AND   ROWNUM = 1;

	RETURN lv_carrier_id;
EXCEPTION
	WHEN OTHERS THEN
		RETURN NULL;
END fn_get_carrier_id_by_code;

 /*-------------------------------------------------------------------------------------------------
         NAME:          SP_UPD_FAILED_PRE_REC_SUCC_INV
         PURPOSE:       Updating the status of all related failed invoices of success invoice.
						(i.e if success invoice has any failed invoices exist in staging then
						 update the status of all failed invoices--Indirectly we are getting corrected invoice)
         REVISIONS:
         VER            DATE                     AUTHOR                       DESCRIPTION
         ---------  ----------                  ---------------       ------------------------------------
         1.0        8/22/2016                    Naresh               Procedure is created.
      -------------------------------------------------------------------------------------------------*/
PROCEDURE sp_upd_failed_pre_rec_succ_inv
IS
BEGIN

	FOR upd IN (SELECT rowid rowids,invoice_no,carrier_forwarder_code FROM t_inb_inv_stg
				WHERE active_status='S' AND status = pkg_common_util.v_inb_load_inv_comp)
	LOOP
		BEGIN

			--Update the failed records except 210 and 170 status records
			UPDATE t_inb_inv_stg s
			SET	   s.status = 1000 + s.status
			WHERE  s.invoice_no = upd.invoice_no
				   AND s.carrier_forwarder_code = upd.carrier_forwarder_code
				   AND s.status NOT IN (pkg_common_util.v_inb_load_inv_comp,pkg_common_util.v_inb_inv_load_to_final_comp)
				   AND LENGTH(s.status)<>4;

			--Update the failed records except 160 status records
			UPDATE t_inb_inv_container_stg s
			SET	   s.status = 1000 + s.status
			WHERE  s.invoice_no = upd.invoice_no
				   AND s.carrier_forwarder_code = upd.carrier_forwarder_code
				   AND s.status NOT IN (pkg_common_util.v_inb_inv_preprocess_end)
				   AND LENGTH(s.status)<>4;

			--Update the failed records except 160 status records
			UPDATE t_inb_inv_bl_stg s
			SET	   s.status = 1000 + s.status
			WHERE  s.invoice_no = upd.invoice_no
				   AND s.carrier_forwarder_code = upd.carrier_forwarder_code
				   AND s.status NOT IN (pkg_common_util.v_inb_inv_preprocess_end)
				   AND LENGTH(s.status)<>4;

			--Update the failed records except 160 status records
			UPDATE t_inb_inv_line_item_stg s
			SET	   s.status = 1000 + s.status
			WHERE  s.invoice_no = upd.invoice_no
				   AND s.carrier_forwarder_code = upd.carrier_forwarder_code
				   AND s.status NOT IN (pkg_common_util.v_inb_inv_preprocess_end)
				   AND LENGTH(s.status)<>4;

			UPDATE t_inb_inv_stg SET active_status =NULL WHERE rowid = upd.rowids;

			COMMIT;

		EXCEPTION
			WHEN OTHERS THEN
				ROLLBACK;
		END;

	END LOOP;

EXCEPTION
	WHEN OTHERS THEN
		NULL;
END sp_upd_failed_pre_rec_succ_inv;

 /*-------------------------------------------------------------------------------------------------
         NAME:          FN_DISPUTE_CHECKING
         PURPOSE:       If the existing ( container and cost type ) or (Bl and Cost types) sum of invoiced
		                cost is zero then no need to mark the incoming invoices as dispute
         REVISIONS:
         VER            DATE                     AUTHOR                       DESCRIPTION
         ---------  ----------                  ---------------       ------------------------------------
         1.0        8/22/2016                    Naresh               Procedure is created.
      -------------------------------------------------------------------------------------------------*/
--//6.10.2 Auto approval of credit notes
FUNCTION fn_dispute_checking
(
	pi_container_or_bl			IN 	VARCHAR2,
	pi_cost_type_id				IN 	NUMBER,
	pi_type						IN 	VARCHAR2 -- C For Container , B For BL
) RETURN NUMBER
IS
	lv_dispute_cnt				NUMBER;
BEGIN
	IF pi_type = 'C' THEN

		SELECT SUM(NVL(s.invoiced_cost,0)) INTO lv_dispute_cnt
		FROM   t_inb_inv_cont_line_item s
		WHERE  container_no = pi_container_or_bl
			   AND cost_type_id = pi_cost_type_id
			   AND inv_version = pkg_common_util.v_inb_inv_version_def
			   AND active_status  = pkg_common_util.v_y_status;

	ELSIF pi_type  = 'B' THEN

		SELECT SUM(NVL(s.invoiced_cost,0)) INTO lv_dispute_cnt
		FROM   t_inb_inv_bl_line_item s
		WHERE  bl_no = pi_container_or_bl
			   AND cost_type_id = pi_cost_type_id
			   AND inv_version = pkg_common_util.v_inb_inv_version_def
			    AND active_status  = pkg_common_util.v_y_status;
	ELSE
		RETURN 0;
	END IF;

	--Sum of invoiced cost of all related (container and cost type) or (bl and cost type) not equal to zero
	IF lv_dispute_cnt <> 0 THEN
		RETURN 1;
	ELSE
		RETURN 0;
	END IF;

EXCEPTION
	WHEN OTHERS THEN
		RETURN 0;
END fn_dispute_checking;

/*-------------------------------------------------------------------------------------------------
	 NAME:          FN_CHECK_COSTTYPE_LEVEL
	 PURPOSE:       Check cost type level during invoice loading
	 REVISIONS:
	 VER            DATE                     AUTHOR                       DESCRIPTION
	 ---------  ----------                  ---------------       ------------------------------------
	 1.0        8/29/2016                    Naresh               Procedure is created.
  -------------------------------------------------------------------------------------------------*/
FUNCTION fn_check_costtype_level
(
	pi_costtype_code			IN 	VARCHAR2,
	pi_level					IN 	VARCHAR2 --CTN Container ,BOL BL Level, SO So level
) RETURN VARCHAR2
IS
	lv_count					NUMBER;
	lv_level					VARCHAR2(3);
	lv_costtypes				VARCHAR2(100);
BEGIN
	lv_level:=NULL;
	lv_costtypes:=NULL;

	SELECT DISTINCT cont_bl_level INTO lv_level
	FROM   t_shiptype_costtype_mapping
	WHERE  cost_type_code = pi_costtype_code;

	--Value exist and matches with master data
	IF lv_level IS NOT NULL AND (pi_level = lv_level) THEN
		RETURN NULL;
	--Value is null or not matched with existing master data
	ELSE
		BEGIN
			SELECT COST_TYPE_DESC INTO lv_costtypes
			FROM t_costtype
			WHERE cost_type_code = pi_costtype_code AND ROWNUM=1;
		EXCEPTION
			WHEN OTHERS THEN
				NULL;
		END;
		RETURN '<'||lv_costtypes||'>'||CASE WHEN lv_level = pkg_common_util.v_container_indicator THEN ' Should be at container Level '
				 WHEN lv_level =pkg_common_util.v_bl_indicator THEN ' Should be at BL Level '
				 WHEN lv_level =pkg_common_util.v_so_indicator THEN ' Should be at SO Level '
				 ELSE ' Level is not configured ' END;
	END IF;

EXCEPTION
	--No data found means configuration is not there for this combination
	WHEN NO_DATA_FOUND THEN
		RETURN NULL;
	WHEN OTHERS THEN
		RETURN NULL;
END fn_check_costtype_level;

FUNCTION fn_bill_to_costtype_check
(
	pi_invoice_no						IN VARCHAR2,
	pi_carrier_id						IN VARCHAR2,
	pi_message_id						IN VARCHAR2,
	pi_receiver_name					IN VARCHAR2,
	pi_final_dest_cntry_id				IN NUMBER,
	pi_inv_version						IN NUMBER
) RETURN VARCHAR2
IS
	lv_count							NUMBER;
	lv_country_code						VARCHAR2(10);
	lv_bill_missed_costtype				VARCHAR2(3000);
BEGIN

	SELECT /*+ result_cache */ country_code INTO lv_country_code
	FROM t_country WHERE country_id=pi_final_dest_cntry_id;

	BEGIN
        --Only Bill to Check
		EXECUTE IMMEDIATE 'SELECT COUNT(1) FROM t_country_costtype_billto_map
		                   WHERE INSTR(UPPER(TRIM(''|''||bill_to||''|'')), UPPER(TRIM(''|''||:1||''|'')))>0' INTO lv_count USING pi_receiver_name;
        IF lv_count=0 THEN
        	RETURN 'Bill-to party name <'||pi_receiver_name||'> is incorrect';
        END IF;

		--Country Cost type check
		BEGIN

			EXECUTE IMMEDIATE 'SELECT SUBSTR(TO_CHAR(LISTAGG(cost_type_desc||''-''||cost_type_code,'';'') WITHIN GROUP(ORDER BY NULL)),1,3000)
			FROM
			(
				SELECT cc.cost_type_desc,line.cost_type_code,bill.cost_type_id
				FROM
					(
					SELECT DISTINCT cost_type_id
					FROM   t_country_costtype_billto_map bill
					WHERE  final_dest_ctry_id=:2
					) bill,
					(
						SELECT DISTINCT cost_type_id,cost_type_code
						FROM   t_inb_inv_line_item_stg
						WHERE invoice_no=:3
						AND carrier_id=:4
						AND inv_version=:5
						AND status =:6
						AND NVL(message_id,''-'')=:7
						AND cost_type_id NOT IN (-1,-2)
					) line,
					t_costtype cc
				WHERE line.cost_type_id=bill.cost_type_id(+)
					  AND line.cost_type_id=cc.cost_type_id
			) WHERE cost_type_id IS NULL'  INTO lv_bill_missed_costtype USING   pi_final_dest_cntry_id,pi_invoice_no,pi_carrier_id,
			pi_inv_version,pkg_common_util.v_inb_inv_preprocess_start,NVL(pi_message_id,'-');

			IF lv_bill_missed_costtype IS NOT NULL THEN
				RETURN 'Cost type code <'||lv_bill_missed_costtype||'> is not valid for country<'||lv_country_code||'>';
			END IF;

		EXCEPTION
			WHEN OTHERS THEN
				NULL;
		END;


		--It will return only not existing combination
		EXECUTE IMMEDIATE 'SELECT SUBSTR(TO_CHAR(LISTAGG(cost_type_desc||''-''||cost_type_code,'';'') WITHIN GROUP(ORDER BY NULL)),1,3000)
		FROM
		(
			SELECT cc.cost_type_desc,line.cost_type_code,bill.cost_type_id
			FROM
				(
				SELECT cost_type_id
				FROM   t_country_costtype_billto_map bill
				WHERE  INSTR(UPPER(TRIM(''|''||bill_to||''|'')), UPPER(TRIM(''|''||:1||''|'')))>0
						AND final_dest_ctry_id=:2
				) bill,
				(
					SELECT DISTINCT cost_type_id,cost_type_code
					FROM   t_inb_inv_line_item_stg
					WHERE invoice_no=:3
					AND carrier_id=:4
					AND inv_version=:5
					AND status =:6
					AND NVL(message_id,''-'')=:7
					AND cost_type_id NOT IN (-1,-2)
				) line,
				t_costtype cc
			WHERE line.cost_type_id=bill.cost_type_id(+)
				  AND line.cost_type_id=cc.cost_type_id
		) WHERE cost_type_id IS NULL'  INTO lv_bill_missed_costtype USING  pi_receiver_name, pi_final_dest_cntry_id,pi_invoice_no,pi_carrier_id,
		pi_inv_version,pkg_common_util.v_inb_inv_preprocess_start,NVL(pi_message_id,'-');
dbms_output.put_line('Bill to flag'||lv_bill_missed_costtype);
		IF lv_bill_missed_costtype IS NOT NULL THEN
			RETURN 'Combination of Bill-to party <'||pi_receiver_name||'>, country<'||lv_country_code||'>  and cost type<'||lv_bill_missed_costtype||'> is  not valid (or) not configured in FIP';
		END IF;

		RETURN NULL;
	EXCEPTION
		WHEN NO_DATA_FOUND THEN
			RETURN NULL;
		WHEN OTHERS THEN
			RETURN NULL;
	END;
EXCEPTION
	WHEN OTHERS THEN
		RETURN NULL;
END fn_bill_to_costtype_check;

	--To find Service Provider code during invoice loading......
	FUNCTION fn_get_service_provider_code
	(
		pi_service_provider					IN t_inb_inv_stg.service_provider%TYPE,
		pi_final_dest_ctry_code				IN t_inb_inv_stg.final_dest_ctry_code%TYPE,
		pi_srv_prvdr_ctry					IN t_inb_inv_stg.srv_prvdr_ctry%TYPE,
		pi_srv_prvdr_city					IN t_inb_inv_stg.srv_prvdr_city%TYPE,
		pi_currency							IN t_inb_inv_stg.currency%TYPE
	) RETURN VARCHAR2
	IS
		lv_service_provider_code			t_inb_inv_stg.service_provider_code%TYPE;
		lv_final_dest_ctry_id				t_inb_inv_stg.final_dest_ctry_id%TYPE;
		lv_srv_prvdr_ctry_id				t_inb_inv_stg.srv_prvdr_ctry_id%TYPE;
		lv_service_provider_city_id			t_inb_inv_stg.srv_prvdr_city_id%TYPE;
		lv_currency_id						t_inb_inv_stg.currency_id%TYPE;
	BEGIN
		--Fetching Final Dest Country and Service Provider Country
		BEGIN
			SELECT /*+RESULT_CACHE*/ country_id INTO lv_final_dest_ctry_id
			FROM  t_country
			WHERE country_code = pi_final_dest_ctry_code;

			SELECT /*+RESULT_CACHE*/ country_id INTO lv_srv_prvdr_ctry_id
			FROM  t_country
			WHERE country_code = pi_srv_prvdr_ctry;

		EXCEPTION
			WHEN OTHERS THEN
				NULL;
		END;

		--Service Provider City
		BEGIN

			EXECUTE IMMEDIATE 'SELECT location_id FROM t_location_code
			                   WHERE UPPER(TRIM(location_name)) = UPPER(TRIM(:1))
							         AND country_id = :2
									 AND ROWNUM=1' INTO lv_service_provider_city_id USING pi_srv_prvdr_city,lv_srv_prvdr_ctry_id;

		EXCEPTION
			WHEN OTHERS THEN
				NULL;
		END;

		--Currency Fetching
		BEGIN
			SELECT /*+RESULT_CACHE*/ currency_id INTO lv_currency_id
			FROM   t_currency
			WHERE  currency	 = 	pi_currency;
		EXCEPTION
			WHEN OTHERS THEN
				NULL;
		END;

		--Fetch Vendor Number from T_VENDOR table and if does not exist then assign default vendor code
		lv_service_provider_code:=NVL(pkg_inb_inv_legal_verification.fn_derive_vendor_no
									(
										p_vendor_name                 => pi_service_provider,
										p_final_dest_ctry_id          => lv_final_dest_ctry_id,
										p_service_provider_city_id    => lv_service_provider_city_id,
										p_currency_id                 => lv_currency_id
									),gv_def_vendor_no);

		RETURN lv_service_provider_code;
	EXCEPTION
		WHEN OTHERS THEN
			RETURN gv_def_vendor_no;
	END;


FUNCTION fn_is_linking_eligible
(
	p_cost_type_id       INTEGER,
	p_shiptype_id		 INTEGER,
	p_carrier_id         INTEGER,
	p_shipment_date		 DATE
)
RETURN BOOLEAN
IS
	v_costtype_calc_unit	VARCHAR2(60);
BEGIN
    IF p_cost_type_id in (245,253) THEN
		RETURN FALSE;
	ELSIF p_carrier_id = 25 AND p_shiptype_id = 6 THEN
		BEGIN
			SELECT CALC_UNITS INTO v_costtype_calc_unit
			FROM T_SHIPTYPE_COSTTYPE_MAPPING WHERE
			SHIPTYPE_CODE = 'FCL'
			AND COST_TYPE_CODE IN (SELECT COST_TYPE_CODE FROM T_COSTTYPE WHERE COST_TYPE_ID = p_cost_type_id)
			AND P_SHIPMENT_DATE BETWEEN SHPT_DATE_VALID_FROM AND SHPT_DATE_VALID_TO
			AND ROWNUM = 1;
		EXCEPTION WHEN OTHERS THEN
			v_costtype_calc_unit := NULL;
		END;
		IF INSTR(','||gv_calcunits_excl_link||','  , ','||v_costtype_calc_unit||',') > 0 THEN
			RETURN FALSE;
		ELSE
			RETURN TRUE;
        END IF;
	ELSE
		RETURN TRUE;
    END IF;
EXCEPTION WHEN OTHERS THEN
		RETURN FALSE;
END fn_is_linking_eligible;

FUNCTION fn_get_country_name_code
(
	pi_country_id				IN 	NUMBER,
	pi_flag						IN VARCHAR2 DEFAULT NULL
) RETURN VARCHAR2
IS
	lv_cntry_code					VARCHAR2(1000);
BEGIN
    -- If flag is null then pi_country_id is final_dest_ctry_id else pi_country_id is message_id
	IF pi_flag IS NULL THEN

		SELECT NVL(c.country_name||' ('||c.country_code||')','Final Destination Country Not Received') INTO lv_cntry_code
		FROM   t_country c
		WHERE  c.country_id = pi_country_id and c.active_status = 'Y';

	ELSE
		SELECT NVL(c.country_name||' ('||c.country_code||')','Final Destination Country Not Received') INTO lv_cntry_code
		FROM   t_country c
		WHERE  c.country_code = (SELECT final_dest_ctry_code FROM T_INB_INV_STG WHERE MESSAGE_ID = pi_country_id AND ROWNUM=1)
				and c.active_status = 'Y';

	END IF;

	RETURN lv_cntry_code;

EXCEPTION
	WHEN OTHERS THEN
		RETURN NULL;
END fn_get_country_name_code;

END PKG_LOAD_INBOUND_INVOICES;
/