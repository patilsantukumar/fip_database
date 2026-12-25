ALTER SESSION SET CURRENT_SCHEMA=FIA;

update T_INB_COSTTYPE_MANDATORY_FIELDS set active_status = 'N' where cost_type_id = 12;

update T_SHIPTYPE_COSTTYPE_MAPPING set is_exp_or_no_cal_costtype = 'Y' where cost_type_code = 'S03C012';

Commit;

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
                        CASE WHEN cont_item.cost_type_id in (2,31) THEN (select  distinct shpt.carrier_id from t_inb_inv_po inv_po, t_inb_po po, t_inb_shipment shpt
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


create or replace PACKAGE BODY pkg_inb_inv_matching
IS
/*-----------------------------------------------------------------------------
	NAME:       fn_tolerance_check
	PURPOSE:    In this function is used to check the tolerance of invoice cost
				and calculated cost
	REVISIONS:
	VER            DATE                   AUTHOR             DESCRIPTION
------------------------------------------------------------------------------
	1.0        10/DEC/2015               Naresh           Created this Package.
-----------------------------------------------------------------------------*/
FUNCTION fn_tolerance_check
(
	pi_actual_inv_cost					IN	NUMBER,
	pi_calculated_inv_cost				IN	NUMBER,
	pi_shiptype_id						IN	NUMBER,
	pi_carrier_id						IN	NUMBER,
	pi_currency_id						IN 	NUMBER,
	po_tolerance_val					OUT VARCHAR2
) RETURN NUMBER
IS
		lv_proc_name			VARCHAR2(100):=gv_proc_name||'.FN_TOLERANCE_CHECK';
		lv_err_msg				VARCHAR2(2000);
		lv_neg_val				NUMBER;
		lv_pos_val				NUMBER;
		lv_value				NUMBER;
		lv_sql_query			VARCHAR2(2000);
BEGIN
		--Tolerance Calculation for absolute and Percentage values against invoice cost and calculated cost
		/*
					Percentage					Absolute Value				Result
					Neg		  Positive          Neg		  Positive        Neg	Positive
					5%         6%                60        100
			1000    50	       60                60        100             50      60

					5%          6%				 30         100
			1000    50          60				 30         100            30 		50

			This Function will return
			0  -- Value with in the tolerance
			1  -- Out of Tolarence

		*/
		-- SELECT  ROUND(LEAST(ABS(0.01*negative_tolerance*pi_calculated_inv_cost),
				-- ABS(negative_tolerance_abs)),2),
				-- ROUND(LEAST(ABS(0.01*positive_tolerance*pi_calculated_inv_cost),
				-- ABS(positive_tolerance_abs)),2)
				-- INTO
				-- lv_neg_val,
				-- lv_pos_val
		-- FROM    t_tolerance s
		-- WHERE   s.shiptype_id		= pi_shiptype_id
				-- AND s.carrier_id	= pi_carrier_id
				-- AND s.active_status = pkg_common_util.v_y_status
				-- AND s.warehouse_id IS NULL
				-- AND s.inb_outb_id = pkg_common_util.g_inb_outb_id
				-- AND s.currency_id = pi_currency_id
				-- ;
				--pi_calculated_inv_cost pi_shiptype_id

		--<<WAVE2 Requirement >>----
		lv_sql_query:='SELECT  ROUND(LEAST(ABS(0.01*negative_tolerance*:1),
				ABS(negative_tolerance_abs)),2),
				ROUND(LEAST(ABS(0.01*positive_tolerance*:2),
				ABS(positive_tolerance_abs)),2)
		FROM    t_tolerance s
		WHERE   s.shiptype_id		= :3
				AND s.carrier_id	= :4
				AND s.active_status = :5
				AND s.warehouse_id IS NULL
				AND s.inb_outb_id = :6
				AND s.currency_id = :7';

		EXECUTE IMMEDIATE 	lv_sql_query INTO lv_neg_val,lv_pos_val USING pi_calculated_inv_cost,pi_calculated_inv_cost,pi_shiptype_id,pi_carrier_id,pkg_common_util.v_y_status,pkg_common_util.g_inb_outb_id,pi_currency_id;


		--Considering which field has min value among percentage and absolute values
		--It will return the value like -50/+60 USD , -50/+50 IND etc
		/* IF pi_actual_inv_cost - lv_neg_val <= pi_calculated_inv_cost AND
		   pi_actual_inv_cost + lv_pos_val >= pi_calculated_inv_cost */

		--Now we are comparing deviation of invoice cost and calculated cost
		/*
			Invoiced cost   Calculated cost  Deviation  +value   -value  Condition
			1000			1400				-400	  5		  1066     5 >= -400 AND -400>=-1066 ---True
			1400			1000				 400      5       1066     5 >=  400 AND  400>=-1066 ---False
			1400			EMPTY																	 ---False
		*/
		IF 	 lv_pos_val >= (pi_actual_inv_cost - pi_calculated_inv_cost)
			 AND  (pi_actual_inv_cost - pi_calculated_inv_cost) >= -lv_neg_val
		THEN
			po_tolerance_val:='-'||lv_neg_val||'/+'||lv_pos_val;
			RETURN 0;
		ELSE
			po_tolerance_val:='-'||lv_neg_val||'/+'||lv_pos_val;
			RETURN 1;
		END IF;

		RETURN 0;
EXCEPTION
	WHEN OTHERS THEN
		po_tolerance_val:=NULL;
		RETURN 1;
END FN_TOLERANCE_CHECK;

/*-----------------------------------------------------------------------------
	NAME:       fn_currency_symbol
	PURPOSE:    This function is used to return currency symbol or description
				based on parameter type
				S--Symbol
				D--Description
	REVISIONS:
	VER            DATE                   AUTHOR             DESCRIPTION
------------------------------------------------------------------------------
	1.0        10/DEC/2015               Naresh           Created this Package.
-----------------------------------------------------------------------------*/
FUNCTION fn_currency_symbol
(
	pi_currency_id				IN	NUMBER,
	pi_type						IN	VARCHAR2 DEFAULT 'S' --SYMBOL D--Description
) RETURN VARCHAR2
IS
		lv_currency_val		VARCHAR2(10);
BEGIN
	--This function will return value based on type . If pi_type is S then currency
	--Symbol will return otherwise currency description will return
	SELECT	DECODE(pi_type,'S',currency,currency_description) INTO lv_currency_val
	FROM	t_currency
	WHERE	currency_id = pi_currency_id;

	RETURN lv_currency_val;

EXCEPTION
		WHEN OTHERS THEN
			RETURN NULL;
END fn_currency_symbol;

/*-----------------------------------------------------------------------------
	NAME:       fn_cost_types_matching_chk
	PURPOSE:    This function is used to return 0 or 1 or 2
				0 Means all cost types have auto approval status
				1 Means some of cost types have manual approval status
				2 Problem inside the function (Ultimately we are treated as manual approval
	REVISIONS:
	VER            DATE                   AUTHOR             DESCRIPTION
------------------------------------------------------------------------------
	1.0        10/DEC/2015               Naresh           Created this Package.
-----------------------------------------------------------------------------*/
FUNCTION fn_cost_types_matching_chk
(
		pi_shiptype_id					IN	t_inb_invoice.shiptype_id%TYPE,
		pi_invoice_no					IN	t_inb_invoice.invoice_no%TYPE,
		pi_carrier_id					IN	t_inb_invoice.carrier_id%TYPE,
		pi_approval_costtype_check		IN  VARCHAR2 DEFAULT 'N',
		pi_inv_id						IN  t_inb_invoice.inv_id%TYPE --CR98
) RETURN NUMBER
IS
		lv_count						NUMBER;
		lv_approval_count				NUMBER;
BEGIN
		/*
			Below Query will return no of cost types having auto approval status.

			Here we are checking all cost types of particular invoice of container line / BL line tables

			--For particular ship type id we have 10 records (Both container and BL)
			  Among them only 5 records have auto approval status.
			  From Line items we have 4 cost types and checking against (cost match subquery). If 4 records have
			  auto approval then we will consider all cost types related to particular invoice is eligible. If any one
			  of the cost type has manual then it should not eligible for auto approval.

			--If cost type is created but forgot to add in t_inb_cost_matching_approval table then also
			  cost type check is failed because we dont know whether we should consider that cost type id as
			  auto approval status or manual status

			--RFC-202   (22-June-2020)
			  Approval type is now maintained in T_SHIPTYPE_COSTTYPE_MAPPING table instead of T_INB_COST_MATCHING_APPROVAL table.
			  This is to maintain different approval types for different tender periods.

		*/

		IF pi_approval_costtype_check ='N' THEN
			--CR
			SELECT COUNT(1) no_of_lines_items,
				   COUNT(CASE WHEN cost_match.approval='Auto' THEN 1 END) no_lines_auto_approval
				   INTO
				   lv_count,
				   lv_approval_count
			FROM
			(
				SELECT DISTINCT s.cost_type_id, (select cost_type_code from t_costtype c where cost_type_id = s.cost_type_id) cost_type_code,'CTN' verification_data
				FROM t_inb_inv_cont_line_item s
				WHERE s.invoice_no  = pi_invoice_no
					AND s.carrier_id = pi_carrier_id
					AND s.inv_version = pkg_common_util.v_inb_inv_version_def
					AND s.active_status = gv_y_flag
					AND s.inv_id = pi_inv_id
				UNION ALL
				SELECT DISTINCT ss.cost_type_id, (select cost_type_code from t_costtype c where cost_type_id = ss.cost_type_id) cost_type_code,'BOL'
				FROM t_inb_inv_bl_line_item ss
				WHERE ss.invoice_no     = pi_invoice_no
					  AND ss.carrier_id = pi_carrier_id
					  AND ss.inv_version = pkg_common_util.v_inb_inv_version_def
					  AND ss.active_status = gv_y_flag
					  AND ss.inv_id = pi_inv_id
				UNION ALL
				SELECT DISTINCT ss.cost_type_id, (select cost_type_code from t_costtype c where cost_type_id = ss.cost_type_id) cost_type_code,'SO'
				FROM t_inb_inv_so_line_item ss
				WHERE ss.invoice_no     = pi_invoice_no
					  AND ss.carrier_id = pi_carrier_id
					  AND ss.inv_version = pkg_common_util.v_inb_inv_version_def
					  AND ss.active_status = gv_y_flag
					  AND ss.inv_id = pi_inv_id
			) inv_lines,
			(
				SELECT scm.cont_bl_level,scm.cost_type_code,scm.approval
				FROM  t_shiptype_costtype_mapping scm
				WHERE active_status = pkg_common_util.v_y_status
				AND scm.shiptype_code = (SELECT SHIPTYPE_CODE FROM T_SHIPTYPE WHERE SHIPTYPE_ID = pi_shiptype_id)
				AND (SELECT NVL(SHIPMENT_DATE,pkg_common_util.v_start_date_new_ocean_tender) FROM T_INB_INVOICE WHERE INV_ID = pi_inv_id)
					 BETWEEN scm.shpt_date_valid_from and scm.shpt_date_valid_to
			) cost_match
			WHERE inv_lines.cost_type_code = cost_match.cost_type_code(+)
				  AND inv_lines.verification_data = cost_match.cont_bl_level(+);

		ELSIF pi_approval_costtype_check = 'Y' THEN
			SELECT COUNT(1) no_of_lines_items,
				   COUNT(CASE WHEN cost_match.approval='Auto' THEN 1 END) no_lines_auto_approval
				   INTO
				   lv_count,
				   lv_approval_count
			FROM
			(
				SELECT DISTINCT s.cost_type_id, (select cost_type_code from t_costtype c where cost_type_id = s.cost_type_id) cost_type_code,'CTN' verification_data
				FROM t_inb_inv_cont_line_item s
				WHERE s.invoice_no  = pi_invoice_no
					AND s.carrier_id = pi_carrier_id
					AND s.inv_version = pkg_common_util.v_inb_inv_version_def
					AND s.active_status = gv_y_flag
					AND s.inv_id = pi_inv_id
				UNION ALL
				SELECT DISTINCT ss.cost_type_id, (select cost_type_code from t_costtype c where cost_type_id = ss.cost_type_id) cost_type_code,'BOL'
				FROM t_inb_inv_bl_line_item ss
				WHERE ss.invoice_no     = pi_invoice_no
					  AND ss.carrier_id = pi_carrier_id
					  AND ss.inv_version = pkg_common_util.v_inb_inv_version_def
					  AND ss.active_status = gv_y_flag
					  AND ss.inv_id = pi_inv_id
				UNION ALL
				SELECT DISTINCT ss.cost_type_id, (select cost_type_code from t_costtype c where cost_type_id = ss.cost_type_id) cost_type_code,'SO'
				FROM t_inb_inv_so_line_item ss
				WHERE ss.invoice_no     = pi_invoice_no
					  AND ss.carrier_id = pi_carrier_id
					  AND ss.inv_version = pkg_common_util.v_inb_inv_version_def
					  AND ss.active_status = gv_y_flag
					  AND ss.inv_id = pi_inv_id
			) inv_lines,
			(
				SELECT scm.cont_bl_level,scm.cost_type_code,scm.approval
				FROM  t_shiptype_costtype_mapping scm
				WHERE active_status = pkg_common_util.v_y_status
				AND scm.shiptype_code = (SELECT SHIPTYPE_CODE FROM T_SHIPTYPE WHERE SHIPTYPE_ID = pi_shiptype_id)
				AND (SELECT NVL(SHIPMENT_DATE,pkg_common_util.v_start_date_new_ocean_tender) FROM T_INB_INVOICE WHERE INV_ID = pi_inv_id)
					 BETWEEN scm.shpt_date_valid_from and scm.shpt_date_valid_to
			) cost_match
			WHERE inv_lines.cost_type_code = cost_match.cost_type_code(+)
				  AND inv_lines.verification_data = cost_match.cont_bl_level(+)
				  AND NOT EXISTS (
				  SELECT cost_type_id,cost_type_desc
				  FROM   t_costtype cc
				  WHERE  cc.is_over_cal_and_validation='Y'
						 AND cc.cost_type_id = inv_lines.cost_type_id);
		ELSIF pi_approval_costtype_check = 'C' THEN
			SELECT COUNT(1) INTO lv_count
			FROM
			(
				SELECT 1
				FROM t_inb_inv_cont_line_item s
				WHERE s.invoice_no  = pi_invoice_no
					AND s.carrier_id = pi_carrier_id
					AND s.inv_version = pkg_common_util.v_inb_inv_version_def
					AND s.active_status = gv_y_flag
					AND s.inv_id = pi_inv_id
					AND s.calculated_cost IS NULL
				UNION ALL
				SELECT 1
				FROM t_inb_inv_bl_line_item ss
				WHERE ss.invoice_no     = pi_invoice_no
					  AND ss.carrier_id = pi_carrier_id
					  AND ss.inv_version = pkg_common_util.v_inb_inv_version_def
					  AND ss.active_status = gv_y_flag
					  AND ss.inv_id = pi_inv_id
					  AND ss.calculated_cost IS NULL
				UNION ALL
				SELECT 1
				FROM t_inb_inv_so_line_item ss
				WHERE ss.invoice_no     = pi_invoice_no
					  AND ss.carrier_id = pi_carrier_id
					  AND ss.inv_version = pkg_common_util.v_inb_inv_version_def
					  AND ss.active_status = gv_y_flag
					  AND ss.inv_id = pi_inv_id
					  AND ss.calculated_cost IS NULL
			);

		END IF;

		--Auto Approvals
		IF pi_approval_costtype_check IN ('Y','N') THEN
			IF lv_count = lv_approval_count THEN
				RETURN 0;
			ELSE
			-- Manual Approvals
				RETURN 1;
			END IF;
		ELSIF pi_approval_costtype_check='C' THEN
			--No cost without calculated cost null
			IF lv_count = 0 THEN
				RETURN 0;
			ELSE
			-- Manual Approvals
				RETURN 1;
			END IF;
		END IF;

EXCEPTION
		WHEN OTHERS THEN
			RETURN 2;
END fn_cost_types_matching_chk;

/*-----------------------------------------------------------------------------
	NAME:       sp_inb_inv_matching_main
	PURPOSE:    In this procedure we are doing invoice cost matching process.
				During Cost Matching process we are using some of parameters
				and there respective values
				  eg: lv_torelance_status T (With in the Tolerance)
				                          N (No Tolerance checking)
										  Y (Out of Tolerance)
                      lv_approval_status  A (Auto Approval for all cost types)
                                          M (Some of Cost types are Manual Mode)
	REVISIONS:
	VER            DATE                   AUTHOR             DESCRIPTION
------------------------------------------------------------------------------
	1.0        10/DEC/2015               Naresh           Created this Package.
-----------------------------------------------------------------------------*/
PROCEDURE sp_inb_inv_matching_main
(
	pi_job_id							IN 	NUMBER
)
IS
	lv_proc_name				VARCHAR2(100):='SP_INB_INV_MATCHING_MAIN';
	lv_no_of_rec_proces     	NUMBER:= 0;
	lv_event_id             	NUMBER:= sq_event_id.NEXTVAL;
	lv_last_modified_by 		VARCHAR2(100):= gv_proc_name;
	lv_process_id 				NUMBER:= pi_job_id ;
	lv_err_msg					VARCHAR2(2000);
	lv_count					NUMBER;
	lt_bulk_matching_rec  		lntt_inv_match_rec;
	--Status Updation Purpose
	lt_bulk_matching_rec1  		lntt_inv_match_rec;
	--Notification Purpose
	lt_bulk_matching_rec2		lntt_inv_match_rec;

	--Saving Bulk Collect Exceptions
	le_dml_errors 				EXCEPTION;
    PRAGMA exception_init(le_dml_errors, -24381);
	lv_error_count				NUMBER;

	TYPE lr_failed_invoice IS RECORD
	(
		lr_invoice_no			varchar2(40),
		lr_carrier_id			number,
		lr_inv_id				number
	);

	TYPE lt_failed_invoice IS TABLE OF lr_failed_invoice;

	lntt_failed_invoice lt_failed_invoice:=lt_failed_invoice();
	lv_failed_count		NUMBER:=0;
	lv_error_idx		NUMBER;

	--CR61.1 start
	v_linked_invs_processed	boolean := FALSE;
	lnkd_inv_nos 			type_array_varchar;
	lnkd_inv_nos_approved	type_array_varchar;
	lnkd_inv_nos_assg_disp	type_array_varchar;
	v_linked_inv_status 	NUMBER;
	v_rec_count				NUMBER := 0;
	v_link_inv_count		NUMBER := 0;
	v_linked_inv_query_string	VARCHAR2(1000);
	v_lnkd_inv_notes_string	VARCHAR2(1000) := '';
	--CR61.1 end

BEGIN
	pkg_common_util.pr_event_log
	(
		p_event_id           => lv_event_id,
		p_process_id         => lv_process_id,
		p_proc_name          => lv_proc_name,
		p_no_of_rec_proce    => lv_no_of_rec_proces,
		p_status             => pkg_common_util.v_status_start,
		p_process_name       => gv_proc_name,
		p_last_modified_by   => lv_last_modified_by
	);

	EXECUTE IMMEDIATE 'TRUNCATE TABLE t_global_inv_cost_match_temp';

	EXECUTE IMMEDIATE 'ALTER SESSION ENABLE PARALLEL DML';
     dbms_output.put_line('Job_id :');
     dbms_output.put_line('Job_id :'||pi_job_id);
	--Getting the data from TABLE Function using pipelined concept
	BEGIN
		INSERT INTO t_global_inv_cost_match_temp
		(
		lr_invoice_no, lr_carrier_id, lr_currency_id, lr_invoiced_cost, lr_master_bl_no,
				lr_shiptype_id, lr_incoterm_id, lr_shipment_date, lr_invoice_status, lr_calculated_cost,
				lr_error_status, lr_notification_msg, lr_notification_category,
				lr_market_user_grp_id,lr_inv_id, lr_rowid,
				lr_error_message,lr_notes,lr_validation_notes
		)
		SELECT /*+parallel(5)*/	lr_invoice_no, lr_carrier_id, lr_currency_id, lr_invoiced_cost, lr_master_bl_no,
				lr_shiptype_id, lr_incoterm_id, lr_shipment_date, lr_invoice_status, lr_calculated_cost,
				lr_error_status, lr_notification_msg, lr_notification_category,
				lr_market_user_grp_id, lr_inv_id, lr_rowid,
				lr_error_message,lr_notes,lr_validation_notes
		FROM TABLE
			 (
			   pkg_inb_inv_matching.fn_inb_pipelined
			   (
				 CURSOR
				 (SELECT  invoice_no,carrier_id,currency_id,invoiced_cost,
						master_bl_no,NVL(shiptype_id,pkg_common_util.v_not_applicable_shiptype),incoterm_id,
						shipment_date,invoice_status,calculated_cost,error_status,
						NULL,NULL,market_user_grp_id, inv_id,rowid,
						NULL error_message,
						NULL notes,
						NULL validation_notes
				FROM    t_inb_invoice
				WHERE   status  = pkg_common_util.v_inb_inv_cost_calc_completed
						AND active_status = pkg_common_util.v_y_status
						AND inv_credit_note_indicator =pkg_common_util.v_inv_indicator
						AND inv_version = pkg_common_util.v_inb_inv_version_def
						AND job_id = pi_job_id
						--PRB0053005 Excluding the invoices which are not having PDF from revalidation
						AND invoice_file_name IS NOT NULL AND invoice_file_path IS NOT NULL
				)
			   )
			);

	EXCEPTION
		WHEN OTHERS THEN
			ROLLBACK;
			lv_err_msg:=SQLCODE||' '||SUBSTR(SQLERRM,1,1500);
			pkg_common_util.pr_error_log
			(
				p_event_id        => lv_event_id,
				p_error_type      => pkg_common_util.v_technical_error,
				p_error_process   => pkg_common_util.v_err_process_cstsp,
				p_log_level       => pkg_common_util.v_error_5,
				p_log_message     => lv_err_msg,
				p_created_by      => gv_proc_name||'.'||lv_proc_name
			);
	END ;
	COMMIT;

	--Move the data from Global Temporary Table into Table type collection object (For Invoice Status Updation Purpose)
	SELECT 	lr_invoice_no, lr_carrier_id, lr_currency_id, lr_invoiced_cost, lr_master_bl_no,
			lr_shiptype_id, lr_incoterm_id, lr_shipment_date, lr_invoice_status, lr_calculated_cost,
			lr_error_status, lr_notification_msg, lr_notification_category,lr_market_user_grp_id,
			lr_inv_id,lr_rowid,lr_error_message,lr_notes,lr_validation_notes
	BULK COLLECT INTO lt_bulk_matching_rec
	FROM t_global_inv_cost_match_temp;
	--Invoice Status Status Update
	/*
		We are updating the status based on previous status (i.e. Cost Calculation State) to Invoice Matching Completed Status
		Notes Column: We are update this column based on message 'Auto-approved as deviation is within tolerance limit '
					  otherwise keep it as it is.
		Status      : It is marked as Invoice Matching completed
		Error Message: We are appending this messages only(Assigned for manual approval due to deviation in total cost/One or more fees are not eligible for auto approval)
        match_status : 1000 --Invoice is not Matched
		               1001 --Invoice Matched
					   1002 --Invoice is Matched with Tolerance
	*/
	--CR98
	BEGIN
		FORALL i IN 1..lt_bulk_matching_rec.COUNT SAVE EXCEPTIONS
		UPDATE t_inb_invoice
		SET	   invoice_status = lt_bulk_matching_rec(i).lr_invoice_status,
			   --notes          = lt_bulk_matching_rec(i).lr_notes||notes,
			   status         = pkg_common_util.v_inb_inv_matching_completed,
			   error_message  = RTRIM(LTRIM(error_message||'|'||lt_bulk_matching_rec(i).lr_error_message,'|'),'|'),
			   match_status	  = CASE WHEN 	lt_bulk_matching_rec(i).lr_invoiced_cost=lt_bulk_matching_rec(i).lr_calculated_cost THEN 1001
									 WHEN   lt_bulk_matching_rec(i).lr_invoiced_cost!=lt_bulk_matching_rec(i).lr_calculated_cost
											AND INSTR(lt_bulk_matching_rec(i).lr_notification_msg,gv_notification_tolerance)>0 THEN 1002 ELSE 1000 END,
			   last_modified_by =gv_proc_name,
			   modification_date = SYSDATE,
			   validation_notes  = RTRIM(LTRIM(validation_notes||'|'||lt_bulk_matching_rec(i).lr_notes||'|'||lt_bulk_matching_rec(i).lr_validation_notes,'|'),'|')
		WHERE  rowid = lt_bulk_matching_rec(i).lr_rowid
		       AND inv_id = lt_bulk_matching_rec(i).lr_inv_id;
		/*
		FORALL i IN 1..lt_bulk_matching_rec.COUNT SAVE EXCEPTIONS
		UPDATE t_inb_invoice
		SET	   invoice_status = lt_bulk_matching_rec(i).lr_invoice_status,
			   notes          = CASE WHEN INSTR(lt_bulk_matching_rec(i).lr_notification_msg,gv_notification_tolerance)>0 THEN lt_bulk_matching_rec(i).lr_notification_msg
									 WHEN INSTR(lt_bulk_matching_rec(i).lr_notification_msg,gv_override_costtypes_match)>0 THEN lt_bulk_matching_rec(i).lr_notification_msg
									 WHEN INSTR(lt_bulk_matching_rec(i).lr_notification_msg,'Rate not found for OnCarriage with both final destination and MOT') >0 THEN lt_bulk_matching_rec(i).lr_notification_msg
									 WHEN INSTR(lt_bulk_matching_rec(i).lr_notification_msg,'Already invoiced with approved invoices') >0 THEN lt_bulk_matching_rec(i).lr_notification_msg
									 ELSE notes END,
			   status         = pkg_common_util.v_inb_inv_matching_completed,
			   error_message  = CASE WHEN lt_bulk_matching_rec(i).lr_notification_msg IN (gv_notification_cost_type_diff)
			                              OR INSTR(lt_bulk_matching_rec(i).lr_notification_msg,gv_max_invoice_override)>0
										  THEN RTRIM(LTRIM(error_message||'|'||lt_bulk_matching_rec(i).lr_notification_msg,'|'),'|') ELSE error_message END,
			   match_status	  = CASE WHEN 	lt_bulk_matching_rec(i).lr_invoiced_cost=lt_bulk_matching_rec(i).lr_calculated_cost THEN 1001
									 WHEN   lt_bulk_matching_rec(i).lr_invoiced_cost!=lt_bulk_matching_rec(i).lr_calculated_cost
											AND INSTR(lt_bulk_matching_rec(i).lr_notification_msg,gv_notification_tolerance)>0 THEN 1002 ELSE 1000 END,
			   last_modified_by =gv_proc_name,
			   modification_date = SYSDATE,
			   validation_notes  = CASE WHEN lt_bulk_matching_rec(i).lr_notification_msg = gv_notification_assign_manual THEN RTRIM(LTRIM(validation_notes||'|'||gv_notification_assign_manual,'|'),'|') ELSE validation_notes END
		WHERE  rowid = lt_bulk_matching_rec(i).lr_rowid
		       AND inv_id = lt_bulk_matching_rec(i).lr_inv_id;
		*/
			  -- invoice_no     = lt_bulk_matching_rec(i).lr_invoice_no
			  -- AND carrier_id  = lt_bulk_matching_rec(i).lr_carrier_id
			  -- AND status      = pkg_common_util.v_inb_inv_cost_calc_completed
			  -- AND active_status = pkg_common_util.v_y_status
			  -- AND job_id = pi_job_id;
		COMMIT;
    EXCEPTION
		WHEN le_dml_errors THEN
			 lv_error_count := SQL%BULK_EXCEPTIONS.COUNT;
			 lv_failed_count:=lntt_failed_invoice.COUNT;

			 FOR i IN 1..lv_error_count
			 LOOP
					lv_failed_count:=lv_failed_count+1;
					lntt_failed_invoice.EXTEND;
					lv_error_idx:=SQL%BULK_EXCEPTIONS(i).error_index;
					lntt_failed_invoice(lv_failed_count).lr_invoice_no := lt_bulk_matching_rec(lv_error_idx).lr_invoice_no;
					lntt_failed_invoice(lv_failed_count).lr_carrier_id := lt_bulk_matching_rec(lv_error_idx).lr_carrier_id;
					lntt_failed_invoice(lv_failed_count).lr_inv_id 	   := lt_bulk_matching_rec(lv_error_idx).lr_inv_id;

					lv_err_msg:='Problem During Match Verification Invoice No:'||lntt_failed_invoice(lv_failed_count).lr_invoice_no||
					            ' Carrier Id:'||lntt_failed_invoice(lv_failed_count).lr_carrier_id ||
								' Inv Id:'||lntt_failed_invoice(lv_failed_count).lr_inv_id ||
								' Error Message: ' || SQLERRM(-SQL%BULK_EXCEPTIONS(i).error_code);
					 pkg_common_util.pr_error_log
					(
						p_event_id        => lv_event_id,
						p_error_type      => pkg_common_util.v_technical_error,
						p_error_process   => pkg_common_util.v_inb_inv_verf_error_process,
						p_log_level       => pkg_common_util.v_error_5,
						p_log_message     => lv_err_msg,
						p_created_by      => gv_proc_name||'.'||lv_proc_name
					);
			 END LOOP;
    END;

	--CR61.1 Start
	BEGIN
	FOR i IN 1..lt_bulk_matching_rec.COUNT LOOP
		SELECT COUNT(*) INTO v_link_inv_count
		FROM T_INB_INVOICE_LINKING
		WHERE ACTIVE_STATUS = pkg_common_util.v_y_status
		AND (SOURCE_INV_ID = lt_bulk_matching_rec(i).lr_inv_id OR LINKED_INV_ID = lt_bulk_matching_rec(i).lr_inv_id) ;

		IF v_link_inv_count > 0 THEN
			v_link_inv_status_rec	:= lntt_link_inv_status_rec();
            v_rec_count				:= 0; --GLC-215
			v_linked_invs_processed := FALSE;
			v_lnkd_inv_notes_string	:= '';
			--CR98
			v_linked_inv_query_string := 'SELECT INVOICE_NO,CARRIER_ID,INV_ID FROM T_INB_INVOICE inv
			WHERE inv.INVOICE_STATUS IN (:1,:2,:3,:4)
			AND inv.ACTIVE_STATUS = ''Y''
			AND inv.INV_VERSION = 1
			AND inv.INV_CREDIT_NOTE_INDICATOR = ''00''
			AND inv.IS_CANCELLED_CN IS NULL
			AND inv.INV_ID IN (SELECT SOURCE_INV_ID FROM T_INB_INVOICE_LINKING l WHERE l.LINKED_INV_ID = :5 AND ACTIVE_STATUS = ''Y''
								UNION
							   SELECT LINKED_INV_ID FROM T_INB_INVOICE_LINKING l WHERE l.SOURCE_INV_ID = :6 AND ACTIVE_STATUS = ''Y''
							   )';

			EXECUTE IMMEDIATE v_linked_inv_query_string
			BULK COLLECT INTO lnkd_inv_nos_approved
			USING pkg_common_util.v_auto_approved_status, pkg_common_util.v_invoice_approved, -1, -1,
					lt_bulk_matching_rec(i).lr_inv_id, lt_bulk_matching_rec(i).lr_inv_id;

			--DBMS_OUTPUT.PUT_LINE('Scenario-1: No. of linked invoices with Approved/Auto-approved status: '||lnkd_inv_nos_approved.COUNT);

			IF lnkd_inv_nos_approved.COUNT > 0 THEN
				EXECUTE IMMEDIATE v_linked_inv_query_string
				BULK COLLECT INTO lnkd_inv_nos_assg_disp
				USING pkg_common_util.v_assigned_status, pkg_common_util.v_disputed_carrier, pkg_common_util.v_disputed_internal, -1,
						lt_bulk_matching_rec(i).lr_inv_id, lt_bulk_matching_rec(i).lr_inv_id;

				DBMS_OUTPUT.PUT_LINE('Scenario-1: No. of linked invoices with Assigned/Disputed status: '||lnkd_inv_nos_assg_disp.COUNT);

				FOR idx in 1 .. lnkd_inv_nos_approved.COUNT LOOP
					v_lnkd_inv_notes_string := v_lnkd_inv_notes_string || ' ' || lnkd_inv_nos_approved(idx).lr_invoice_no || ',';
				END LOOP;
				v_lnkd_inv_notes_string := RTRIM(v_lnkd_inv_notes_string, ',');
				v_lnkd_inv_notes_string := 'Already invoiced with approved invoices ' || v_lnkd_inv_notes_string;

				IF lnkd_inv_nos_assg_disp.COUNT > 0 THEN
					FOR idx in 1 .. lnkd_inv_nos_assg_disp.COUNT LOOP
						v_link_inv_status_rec.EXTEND;
						v_rec_count := v_rec_count + 1;
						v_link_inv_status_rec(v_rec_count).lr_invoice_no	 :=	lnkd_inv_nos_assg_disp(idx).lr_invoice_no;
						v_link_inv_status_rec(v_rec_count).lr_invoice_status :=	pkg_common_util.v_cn_auto_requested_status;
						v_link_inv_status_rec(v_rec_count).lr_invoice_notes	 :=	v_lnkd_inv_notes_string;
						v_link_inv_status_rec(v_rec_count).lr_inv_id	 	 :=	lnkd_inv_nos_assg_disp(idx).lr_inv_id;

						pkg_load_inbound_invoices.sp_notification_rec_insertion
						(
							pi_invoice_no				=> lnkd_inv_nos_assg_disp(idx).lr_invoice_no,
							pi_carrier_id				=> lt_bulk_matching_rec(i).lr_carrier_id,
							pi_notification_category	=> pkg_common_util.v_inb_inv_cn_auto_requested,
							pi_notification_reason		=> v_lnkd_inv_notes_string,
							pi_market_user_id			=> pkg_load_inbound_invoices.fn_get_carrier_assigned_roleid(lt_bulk_matching_rec(i).lr_carrier_id)
						);
					END LOOP;
				END IF;
                DBMS_OUTPUT.PUT_LINE('v_cn_auto_requested_status-1');
				v_link_inv_status_rec.EXTEND;
				v_rec_count := v_rec_count + 1;
				v_link_inv_status_rec(v_rec_count).lr_invoice_no	 :=	lt_bulk_matching_rec(i).lr_invoice_no;
				v_link_inv_status_rec(v_rec_count).lr_invoice_status :=	pkg_common_util.v_cn_auto_requested_status;
				v_link_inv_status_rec(v_rec_count).lr_invoice_notes	 :=	v_lnkd_inv_notes_string;
				v_link_inv_status_rec(v_rec_count).lr_inv_id	 	 :=	lt_bulk_matching_rec(i).lr_inv_id;
				v_linked_invs_processed	:= TRUE;

				pkg_load_inbound_invoices.sp_notification_rec_insertion
				(
					pi_invoice_no				=> lt_bulk_matching_rec(i).lr_invoice_no,
					pi_carrier_id				=> lt_bulk_matching_rec(i).lr_carrier_id,
					pi_notification_category	=> pkg_common_util.v_inb_inv_cn_auto_requested,
					pi_notification_reason		=> v_lnkd_inv_notes_string,
					pi_market_user_id			=> pkg_load_inbound_invoices.fn_get_carrier_assigned_roleid(lt_bulk_matching_rec(i).lr_carrier_id)
				);
			END IF;

			IF v_linked_invs_processed = FALSE THEN
				EXECUTE IMMEDIATE v_linked_inv_query_string
				BULK COLLECT INTO lnkd_inv_nos
				USING pkg_common_util.v_cn_requested_status, pkg_common_util.v_cn_auto_requested_status, -1, -1,
						lt_bulk_matching_rec(i).lr_inv_id, lt_bulk_matching_rec(i).lr_inv_id;

				DBMS_OUTPUT.PUT_LINE('Scenario-2:: No. of linked invoices with CN (Auto) Requested status is: '||lnkd_inv_nos.COUNT);

				IF lnkd_inv_nos.COUNT > 0 THEN

					FOR idx in 1 .. lnkd_inv_nos.COUNT LOOP
						v_lnkd_inv_notes_string := v_lnkd_inv_notes_string || ' ' || lnkd_inv_nos(idx).lr_invoice_no || ',';
					END LOOP;
					v_lnkd_inv_notes_string := RTRIM(v_lnkd_inv_notes_string, ',');
					v_lnkd_inv_notes_string := ' Existing invoices ' || v_lnkd_inv_notes_string || ' in CN Requested status';

					v_link_inv_status_rec.EXTEND;
					v_rec_count := v_rec_count + 1;
					v_link_inv_status_rec(v_rec_count).lr_invoice_no	 :=	lt_bulk_matching_rec(i).lr_invoice_no;
					v_link_inv_status_rec(v_rec_count).lr_invoice_status :=	pkg_common_util.v_assigned_status;
					--v_link_inv_status_rec(v_rec_count).lr_invoice_notes	 :=	lv_final_status || '|' || v_lnkd_inv_notes_string;
					v_link_inv_status_rec(v_rec_count).lr_invoice_notes	 :=	v_lnkd_inv_notes_string;   /*PRB0048750*/
					v_link_inv_status_rec(v_rec_count).lr_market_user_grp_id :=	5;
					v_link_inv_status_rec(v_rec_count).lr_inv_id 		 :=	lt_bulk_matching_rec(i).lr_inv_id;
					v_linked_invs_processed := TRUE;

				END IF;
			END IF;

			IF v_linked_invs_processed = FALSE THEN
				IF lt_bulk_matching_rec(i).lr_invoice_status = pkg_common_util.v_auto_approved_status THEN   --Processed and Correct
					DBMS_OUTPUT.PUT_LINE('Scenario-3a:: This invoice '||lt_bulk_matching_rec(i).lr_invoice_no ||' is processed and correct');
					EXECUTE IMMEDIATE v_linked_inv_query_string
					BULK COLLECT INTO lnkd_inv_nos_assg_disp
					USING pkg_common_util.v_assigned_status, pkg_common_util.v_disputed_carrier, pkg_common_util.v_disputed_internal, -1,
						lt_bulk_matching_rec(i).lr_inv_id, lt_bulk_matching_rec(i).lr_inv_id;
					DBMS_OUTPUT.PUT_LINE('Scenario-3a:: No. of linked invoices in Assigned/Disputed status are: '||lnkd_inv_nos_assg_disp.COUNT);
					FOR idx IN 1 .. lnkd_inv_nos_assg_disp.COUNT LOOP
						v_link_inv_status_rec.EXTEND;
						v_rec_count := v_rec_count + 1;
						v_link_inv_status_rec(v_rec_count).lr_invoice_no	 :=	lnkd_inv_nos_assg_disp(idx).lr_invoice_no;
						v_link_inv_status_rec(v_rec_count).lr_invoice_status :=	pkg_common_util.v_cn_auto_requested_status;
						v_link_inv_status_rec(v_rec_count).lr_invoice_notes	 :=	' Already invoiced with linked approved invoice: '|| lt_bulk_matching_rec(i).lr_invoice_no ;
						v_link_inv_status_rec(v_rec_count).lr_inv_id	 	 :=	lnkd_inv_nos_assg_disp(idx).lr_inv_id;

						pkg_load_inbound_invoices.sp_notification_rec_insertion
						(
							pi_invoice_no				=> lnkd_inv_nos_assg_disp(idx).lr_invoice_no,
							pi_carrier_id				=> lt_bulk_matching_rec(i).lr_carrier_id,
							pi_notification_category	=> pkg_common_util.v_inb_inv_cn_auto_requested,
							pi_notification_reason		=> 'Already invoiced with approved invoice: '|| lt_bulk_matching_rec(i).lr_invoice_no,
							pi_market_user_id			=> pkg_load_inbound_invoices.fn_get_carrier_assigned_roleid(lt_bulk_matching_rec(i).lr_carrier_id)
						);
					END LOOP;

					EXECUTE IMMEDIATE v_linked_inv_query_string
					BULK COLLECT INTO lnkd_inv_nos
					USING pkg_common_util.v_reject_invoice, -1, -1, -1,
						lt_bulk_matching_rec(i).lr_inv_id, lt_bulk_matching_rec(i).lr_inv_id;

					DBMS_OUTPUT.PUT_LINE('Scenario-3:: No. of linked invoices in Reject status are: '||lnkd_inv_nos.COUNT);

					FOR idx IN 1 .. lnkd_inv_nos.COUNT LOOP
						v_link_inv_status_rec.EXTEND;
						v_rec_count := v_rec_count + 1;
						v_link_inv_status_rec(v_rec_count).lr_invoice_no	 :=	lnkd_inv_nos(idx).lr_invoice_no;
						v_link_inv_status_rec(v_rec_count).lr_invoice_status :=	pkg_common_util.v_reject_invoice;
						v_link_inv_status_rec(v_rec_count).lr_invoice_notes	 :=	' Already invoiced with: '|| lt_bulk_matching_rec(i).lr_invoice_no ;
						v_link_inv_status_rec(v_rec_count).lr_inv_id	 	 :=	lnkd_inv_nos(idx).lr_inv_id;
					END LOOP;

				ELSE	--Processed and Incorrect
					--DBMS_OUTPUT.PUT_LINE('Scenario-3b:: Processed and incorrect');
					EXECUTE IMMEDIATE v_linked_inv_query_string
					BULK COLLECT INTO lnkd_inv_nos
					USING pkg_common_util.v_assigned_status, pkg_common_util.v_disputed_internal, pkg_common_util.v_disputed_carrier,
					pkg_common_util.v_reject_invoice, lt_bulk_matching_rec(i).lr_inv_id, lt_bulk_matching_rec(i).lr_inv_id;
					--DBMS_OUTPUT.PUT_LINE('Scenario-3b:: No. of linked invoices in Assigned/Disputed/Reject are : '||lnkd_inv_nos.COUNT);
					IF lnkd_inv_nos.COUNT >0 THEN
						FOR idx in 1 .. lnkd_inv_nos.COUNT LOOP
							v_lnkd_inv_notes_string := v_lnkd_inv_notes_string || ' ' || lnkd_inv_nos(idx).lr_invoice_no || ',';
						END LOOP;
						v_lnkd_inv_notes_string := RTRIM(v_lnkd_inv_notes_string, ',');
						v_lnkd_inv_notes_string := 'Already invoiced with existing invoice(s): ' || v_lnkd_inv_notes_string;

						v_link_inv_status_rec.EXTEND;
						v_rec_count := v_rec_count + 1;
						v_link_inv_status_rec(v_rec_count).lr_invoice_no	 :=	lt_bulk_matching_rec(i).lr_invoice_no;
						v_link_inv_status_rec(v_rec_count).lr_invoice_status :=	pkg_common_util.v_assigned_status;
						--v_link_inv_status_rec(v_rec_count).lr_invoice_notes	 :=	lv_final_status || '|' || v_lnkd_inv_notes_string;
						v_link_inv_status_rec(v_rec_count).lr_invoice_notes	 :=	v_lnkd_inv_notes_string;
						v_link_inv_status_rec(v_rec_count).lr_inv_id	     :=	lt_bulk_matching_rec(i).lr_inv_id;
					END IF;
				END IF;
			END IF;

			FORALL idx IN 1..v_link_inv_status_rec.COUNT SAVE EXCEPTIONS
			UPDATE T_INB_INVOICE
			SET INVOICE_STATUS = v_link_inv_status_rec(idx).lr_invoice_status,
						 VALIDATION_NOTES = VALIDATION_NOTES || ' | '|| RTRIM(LTRIM(v_link_inv_status_rec(idx).lr_invoice_notes,'|'),'|'),
			MARKET_USER_GRP_ID = CASE WHEN v_link_inv_status_rec(idx).lr_market_user_grp_id IS NULL THEN MARKET_USER_GRP_ID ELSE v_link_inv_status_rec(idx).lr_market_user_grp_id END
			WHERE inv_id = v_link_inv_status_rec(idx).lr_inv_id
			AND INVOICE_NO = v_link_inv_status_rec(idx).lr_invoice_no
			AND ACTIVE_STATUS = pkg_common_util.v_y_status
			AND INV_VERSION = pkg_common_util.v_inb_inv_version_def;
			COMMIT;
		END IF;

	END LOOP;

	EXCEPTION
			WHEN le_dml_errors THEN
			 lv_error_count := SQL%BULK_EXCEPTIONS.COUNT;
			 lv_failed_count:=lntt_failed_invoice.COUNT;

			 FOR i IN 1..lv_error_count
			 LOOP
					lv_failed_count:=lv_failed_count+1;
					lntt_failed_invoice.EXTEND;
					lv_error_idx:=SQL%BULK_EXCEPTIONS(i).error_index;
					lntt_failed_invoice(lv_failed_count).lr_invoice_no := lt_bulk_matching_rec(lv_error_idx).lr_invoice_no;
					lntt_failed_invoice(lv_failed_count).lr_carrier_id := lt_bulk_matching_rec(lv_error_idx).lr_carrier_id;
					lntt_failed_invoice(lv_failed_count).lr_inv_id 	   := lt_bulk_matching_rec(lv_error_idx).lr_inv_id;

					lv_err_msg:='Problem During updating status of linked invoices, Invoice No:'||lntt_failed_invoice(lv_failed_count).lr_invoice_no||
								' Carrier Id:'||lntt_failed_invoice(lv_failed_count).lr_carrier_id ||
								' Inv Id:'||lntt_failed_invoice(lv_failed_count).lr_inv_id ||
								' Error Message: ' || SQLERRM(-SQL%BULK_EXCEPTIONS(i).error_code);
					 pkg_common_util.pr_error_log
					(
						p_event_id        => lv_event_id,
						p_error_type      => pkg_common_util.v_technical_error,
						p_error_process   => pkg_common_util.v_inb_inv_verf_error_process,
						p_log_level       => pkg_common_util.v_error_5,
						p_log_message     => lv_err_msg,
						p_created_by      => gv_proc_name||'.'||lv_proc_name
					);
				 END LOOP;
	END;
	--CR61.1 End

   /*  CR 61.1   Commented the logic of marking invoices as Disputed
   UPDATE t_inb_invoice inv
         SET error_status = pkg_common_util.v_y_status,
             error_message =
                   LTRIM(error_message
                || '|'
                || 'Container or BL are already invoiced','|'),
             invoice_status = pkg_common_util.v_invoice_disputed
       WHERE     status = pkg_common_util.v_inb_inv_matching_completed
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
                                AND container_no_costtype_check = pkg_common_util.v_y_status)
                  OR EXISTS
                        (SELECT *
                           FROM t_inb_inv_so_line_item cont_item
                          WHERE     cont_item.inv_id = inv.inv_id
                                AND so_no_costtype_check = pkg_common_util.v_y_status)
								)
			AND job_id = pi_job_id
			AND inv_credit_note_indicator = pkg_common_util.v_inv_indicator;
	COMMIT;
	*/

	--No of records is successfully processed records minus failed records
	--lv_no_of_rec_proces:=lt_bulk_matching_rec.COUNT-lntt_failed_invoice.COUNT;
	lv_no_of_rec_proces:=lt_bulk_matching_rec.COUNT;

	--Deleting the failed invoices from global temporary tables
	FORALL i IN 1..lntt_failed_invoice.COUNT
	DELETE t_global_inv_cost_match_temp
	WHERE lr_invoice_no = lntt_failed_invoice(i).lr_invoice_no
	      AND lr_carrier_id = lntt_failed_invoice(i).lr_carrier_id
		  AND lr_inv_id = lntt_failed_invoice(i).lr_inv_id;
	COMMIT;

	--Notification Messages Insertion Process
	SELECT 	lr_invoice_no, lr_carrier_id, lr_currency_id, lr_invoiced_cost, lr_master_bl_no,
			lr_shiptype_id, lr_incoterm_id, lr_shipment_date, lr_invoice_status, lr_calculated_cost,
			lr_error_status, lr_notification_msg, lr_notification_category,lr_market_user_grp_id,
			lr_inv_id,lr_rowid,lr_error_message,lr_notes,lr_validation_notes
	BULK COLLECT INTO lt_bulk_matching_rec1
	FROM  t_global_inv_cost_match_temp
	WHERE lr_invoice_status!=pkg_common_util.v_auto_approved_status;

	--Fss Notification Threshold Messages insertion Process --
	--In this process we used calculated cost field as threshold value for FSS Notifications purpose
	SELECT lr_invoice_no, lr_carrier_id, lr_currency_id, lr_invoiced_cost,
	       lr_master_bl_no, lr_shiptype_id, lr_incoterm_id, lr_shipment_date,
		   lr_invoice_status, tfnt.threshold, lr_error_status,
		   pkg_common_util.v_inb_inv_fss_threshold, gv_fss_notification_msg,lr_market_user_grp_id,
		   lr_inv_id,lr_rowid,lr_error_message,lr_notes,lr_validation_notes
	BULK COLLECT INTO lt_bulk_matching_rec2
	FROM  t_global_inv_cost_match_temp tgt,
	      t_fss_notification_threshold tfnt
	WHERE tfnt.currency_id = tgt.lr_currency_id
		AND  tgt.lr_invoiced_cost >= threshold
		AND  tgt.lr_invoice_status=pkg_common_util.v_auto_approved_status;

	--Merging Two Nesting tables into one nested table having notification messages information
    lt_bulk_matching_rec1:=lt_bulk_matching_rec1 MULTISET UNION ALL lt_bulk_matching_rec2;

	lntt_failed_invoice:=NULL;

	--Notification Insertion
	BEGIN
		FORALL i IN 1..lt_bulk_matching_rec1.COUNT SAVE EXCEPTIONS
		INSERT INTO t_inb_notifications(
			msg_id, notification_category, invoice_no, carrier,
			created_date, notification_reason, email_flag,invoiced_cost, fss_threshold,market_user_grp_id)
			VALUES(seq_inb_notifications.NEXTVAL,lt_bulk_matching_rec1(i).lr_notification_category,
			   lt_bulk_matching_rec1(i).lr_invoice_no,fn_get_common_description(lt_bulk_matching_rec1(i).lr_carrier_id,'CARRIER'),
			   sysdate,lt_bulk_matching_rec1(i).lr_notification_msg,pkg_common_util.v_n_status,
			   CASE WHEN lt_bulk_matching_rec1(i).lr_notification_category=pkg_common_util.v_inb_inv_fss_threshold THEN
			   lt_bulk_matching_rec1(i).lr_invoice_no END,
			   CASE WHEN lt_bulk_matching_rec1(i).lr_notification_category=pkg_common_util.v_inb_inv_fss_threshold THEN
			   lt_bulk_matching_rec1(i).lr_calculated_cost END,	lt_bulk_matching_rec1(i).lr_market_user_grp_id
			   );
		COMMIT;

    EXCEPTION
		WHEN le_dml_errors THEN
			 lv_error_count := SQL%BULK_EXCEPTIONS.count;
			 lv_failed_count:=lntt_failed_invoice.COUNT;

			 FOR i IN 1..lv_error_count
			 LOOP
					lv_failed_count:=lv_failed_count+1;
					lntt_failed_invoice.EXTEND;
					lv_error_idx:=SQL%BULK_EXCEPTIONS(i).error_index;

					lntt_failed_invoice(lv_failed_count).lr_invoice_no := lt_bulk_matching_rec1(lv_error_idx).lr_invoice_no;
					lntt_failed_invoice(lv_failed_count).lr_carrier_id := lt_bulk_matching_rec1(lv_error_idx).lr_carrier_id;
					lntt_failed_invoice(lv_failed_count).lr_inv_id 	   := lt_bulk_matching_rec1(lv_error_idx).lr_inv_id;

					lv_err_msg:='Problem During Notification Message Invoice No:'||lntt_failed_invoice(lv_failed_count).lr_invoice_no||
					            ' Carrier Id:'||lntt_failed_invoice(lv_failed_count).lr_carrier_id||
								' Inv Id:'||lntt_failed_invoice(lv_failed_count).lr_inv_id||
								' Notification Category:'||lt_bulk_matching_rec(lv_error_idx).lr_notification_category||
								' Notification Reason:'||lt_bulk_matching_rec(lv_error_idx).lr_notification_msg||
								' Error Message: ' || SQLERRM(-SQL%BULK_EXCEPTIONS(i).error_code);

					pkg_common_util.pr_error_log
					(
						p_event_id        => lv_event_id,
						p_error_type      => pkg_common_util.v_technical_error,
						p_error_process   => pkg_common_util.v_inb_inv_verf_error_process,
						p_log_level       => pkg_common_util.v_error_5,
						p_log_message     => lv_err_msg,
						p_created_by      => gv_proc_name||'.'||lv_proc_name
					);
			 END LOOP;
    END;

	--Notification to disputed invoices to market users
	--//6.10.1 Send notification to Carriers
	/*BEGIN
		FOR disp IN (SELECT invoice_no,carrier_id,market_user_grp_id
					 FROM   t_inb_invoice
					 WHERE  job_id = pi_job_id
							AND invoice_status = pkg_common_util.v_invoice_disputed
					)
		LOOP
			BEGIN

				pkg_load_inbound_invoices.sp_notification_rec_insertion
				(
					pi_invoice_no				=> disp.invoice_no,
					pi_carrier_id				=> disp.carrier_id,
					pi_notification_category	=> pkg_common_util.v_inb_inv_dispute_notify_cat,
					pi_notification_reason		=> pkg_common_util.v_inb_inv_dispute_notify_msg,
					pi_market_user_id			=> disp.market_user_grp_id
				);

			EXCEPTION
				WHEN OTHERS THEN
					NULL;
			END;

		END LOOP;

	EXCEPTION
		WHEN OTHERS THEN
			NULL;
	END;*/

	--PO Missing data uploaded records of credit note invoices having been process is_cn_cancelled request check
	--and update the status from 248,220,245 to 320
	--<<WAVE2 Requirement >>----
	UPDATE t_inb_invoice s
	SET s.status = pkg_common_util.v_inb_inv_matching_completed,
		s.job_id = pi_job_id
	WHERE  s.inv_credit_note_indicator = 'ZZ'
			AND s.status IN ( pkg_common_util.g_po_missing_uploaded,pkg_common_util.g_ion_upd_sts)
			--PRB0053005 Excluding the invoices which are not having PDF from revalidation
			AND invoice_file_name IS NOT NULL AND invoice_file_path IS NOT NULL;
	COMMIT;
    --dbms_output.put_line('Added : 2 '||pi_job_id);
	--Moved this calling from cost split to invoice matching --(Problem ticket also raised for this)
	pkg_cost_split_across_po.sp_credit_note_check(pi_job_id);

	pkg_common_util.pr_event_log
	(
		p_event_id           => lv_event_id,
		p_process_id         => lv_process_id,
		p_proc_name          => lv_proc_name,
		p_no_of_rec_proce    => lv_no_of_rec_proces,
		p_status             => pkg_common_util.v_status_end,
		p_process_name       => gv_proc_name,
		p_last_modified_by   => lv_last_modified_by
	);

EXCEPTION
	WHEN OTHERS THEN
		pkg_common_util.pr_error_log
		(
			p_event_id        => lv_event_id,
			p_error_type      => pkg_common_util.v_technical_error,
			p_error_process   => pkg_common_util.v_inb_inv_verf_error_process,
			p_log_level       => pkg_common_util.v_error_5,
			p_log_message     => 'Error Message:'||substr(sqlerrm,1,1000),
			p_created_by      => gv_proc_name||'.'||lv_proc_name
		);
END sp_inb_inv_matching_main;

/*-----------------------------------------------------------------------------
	NAME:       fn_inb_pipelined
	PURPOSE:    This function is used to return one row at a time. Improves the
				Performance of Query.
					  lv_torelance_status T (With in the Tolerance)
				                          N (No Tolerance checking)
										  Y (Out of Tolerance)
                      lv_approval_status  A (Auto Approval for all cost types)
                                          M (Some of Cost types are Manual Mode)

	REVISIONS:
	VER            DATE                   AUTHOR             DESCRIPTION
------------------------------------------------------------------------------
	1.0        10/DEC/2015               Naresh           Created this Package.
-----------------------------------------------------------------------------*/
FUNCTION fn_inb_pipelined
(
	pr_invoice_det					IN	pkg_inb_inv_matching.gfc_inv_match_rec
) RETURN gntt_inv_match_rec PIPELINED
IS
	lo_inv_match_rec go_inv_match_rec:=go_inv_match_rec(NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,
														NULL,NULL,NULL);

	lt_inv_match_rec_type   pkg_inb_inv_matching.lntt_inv_match_rec;
	lv_approval_status		VARCHAR2(2);     --For Cost Approval Status
	lv_final_status			VARCHAR2(1000);   --Final Note
	lv_torelance_status		VARCHAR2(2);     -- Tolerance Status
	lv_verification_status	VARCHAR2(2);     -- Verification Status
	lv_invoice_status		VARCHAR2(2);
	lv_fss_threshold_val	NUMBER;
	lv_tolerance_val		VARCHAR2(100);
	lv_status				NUMBER;
	lv_override_approval	NUMBER;
        lv_autoapproval_exp     NUMBER; --RFC 80
	lv_override_message		VARCHAR2(1000);
	lv_error_message 		VARCHAR2(1000);
	lv_notes 				VARCHAR2(1000);
	lv_validation_notes 	VARCHAR2(1000);


	TYPE cont_line_itm_rec IS RECORD
	(
		lr_cont_line_itm    t_inb_inv_cont_line_item.cont_lne_itm_id%TYPE,
		lr_container_no		t_inb_inv_cont_line_item.container_no%TYPE
	);

	TYPE lntt_cont_line_itm_rec IS TABLE OF cont_line_itm_rec;
	lv_cont_line_itm_rec	lntt_cont_line_itm_rec;

	lv_no_cost_check		NUMBER;

BEGIN
    
	LOOP
		FETCH pr_invoice_det BULK COLLECT INTO lt_inv_match_rec_type LIMIT gv_limit;

        dbms_output.put_line('Inside fn_inb_pipelined | Count : '|| lt_inv_match_rec_type.count);
		FOR i IN 1..lt_inv_match_rec_type.COUNT
		LOOP
			BEGIN
				lv_invoice_status:=NULL;
				lv_tolerance_val:= NULL;
				lv_approval_status   :='A';
				lv_torelance_status  :='T';
				lv_verification_status:=NVL(lt_inv_match_rec_type(i).lr_error_status,gv_n_flag);
				lv_final_status := NULL;

				lv_override_approval:=NULL;

				lv_error_message 		:=NULL;
				lv_notes 				:=NULL;
				lv_validation_notes 	:=NULL;
				lv_no_cost_check		:=NULL;

                lv_autoapproval_exp :=NULL; --RFC 80
                lv_autoapproval_exp :=fn_autoapproval_exp(pi_inv_id			=> lt_inv_match_rec_type(i).lr_inv_id);   --RFC 80

				lv_override_approval:=fn_get_override_approval
									(
										pi_inv_id			=> lt_inv_match_rec_type(i).lr_inv_id,
										pi_invoiced_cost	=> lt_inv_match_rec_type(i).lr_invoiced_cost,
										pi_currency_id		=> lt_inv_match_rec_type(i).lr_currency_id,
										pi_carrier_id		=> lt_inv_match_rec_type(i).lr_carrier_id,
										pi_shiptype_id		=> lt_inv_match_rec_type(i).lr_shiptype_id,
										pi_invoice_no		=> lt_inv_match_rec_type(i).lr_invoice_no,
										po_notes_message	=> lv_override_message
									);

				dbms_output.put_line(lv_override_approval||' inside '||lv_override_message);
				--Reaching CR6.25 Auto approval of know cost types
				IF lv_override_approval = 0 THEN
					lv_invoice_status:= pkg_common_util.v_auto_approved_status;
					--lv_final_status  := lv_override_message;
					lv_notes  := lv_override_message;

				--Reaching CR6.25 Auto approval of know cost types but failed at configured over limit based on currency with amount
				ELSIF lv_override_approval = 1 AND lv_override_message IS NOT NULL THEN
					lv_invoice_status	:= pkg_common_util.v_assigned_status;
					--lv_final_status  	:= lv_override_message;
					lv_error_message	:= lv_override_message;
				ELSE
					--If Invoice cost matches with calculated cost then no need of doing tolerance checking
					IF lt_inv_match_rec_type(i).lr_invoiced_cost !=lt_inv_match_rec_type(i).lr_calculated_cost THEN
						--Tolerance Checking
						/*
							If the calculated cost and invoice cost is not matched then we will check tolerance check.

							1) If the below function returns 0 then tolerance is within the given limits.
							2) If the below function returns 1 then tolerance is out of bound. In this case we mark
							   lv_torelance_status as 'Y'

						*/

						/*RFC-151 Tolerance check is not required at header level for MAEU FCL invoices*/
						IF(lt_inv_match_rec_type(i).lr_carrier_id = 25 AND lt_inv_match_rec_type(i).lr_shiptype_id = 6) THEN
							lv_torelance_status:='N';
						ELSE
							lv_status := fn_tolerance_check
									(
										pi_actual_inv_cost		=> lt_inv_match_rec_type(i).lr_invoiced_cost,
										pi_calculated_inv_cost	=> lt_inv_match_rec_type(i).lr_calculated_cost,
										pi_shiptype_id			=> lt_inv_match_rec_type(i).lr_shiptype_id,
										pi_carrier_id			=> lt_inv_match_rec_type(i).lr_carrier_id,
										pi_currency_id			=> lt_inv_match_rec_type(i).lr_currency_id,
										po_tolerance_val		=> lv_tolerance_val
									);

							IF lv_status!=0 THEN
								--- Not Met Tolerance Criteria
								lv_torelance_status:='Y';
							END IF;


							--Getting Tolerance value with currency symbol
							lv_tolerance_val:=lv_tolerance_val||' '||fn_currency_symbol(lt_inv_match_rec_type(i).lr_currency_id);
						END IF;

					ELSE
						--Tolerance Check is not required
						lv_torelance_status:='N';
					END IF;

					--dbms_output.put_line('hiddddd:'||lv_tolerance_val||'-'||lv_torelance_status);

					--Costypes checking for approvals
					/*
						If the below function returns 0 then we will mark as approval status i.e 'A' auto approval
						If the below function returns 1 or 2 then we will mark as Manual Approval i.e M
					*/
					lv_status:=fn_cost_types_matching_chk
							   (
									pi_shiptype_id		=> lt_inv_match_rec_type(i).lr_shiptype_id,
									pi_invoice_no		=> lt_inv_match_rec_type(i).lr_invoice_no,
									pi_carrier_id		=> lt_inv_match_rec_type(i).lr_carrier_id,
									pi_approval_costtype_check => 'N',
									pi_inv_id		    => lt_inv_match_rec_type(i).lr_inv_id
							   );

					IF lv_status!=0 THEN
						--Manual Approval
						lv_approval_status:='M';
					END IF;
                    dbms_output.put_line('->lv_status:'||lv_status||'-'||lv_approval_status);
					--No rate found cases
					lv_status:=fn_cost_types_matching_chk
							   (
									pi_shiptype_id		=> lt_inv_match_rec_type(i).lr_shiptype_id,
									pi_invoice_no		=> lt_inv_match_rec_type(i).lr_invoice_no,
									pi_carrier_id		=> lt_inv_match_rec_type(i).lr_carrier_id,
									pi_approval_costtype_check => 'C',
									pi_inv_id		    => lt_inv_match_rec_type(i).lr_inv_id
							   );

					IF lv_status!=0 THEN
						--No rate cost types existed
						lv_no_cost_check:=1;
					END IF;
					/*
					Cost type Eligible for auto approval?	Verification Errors?	Total invoice cost within Tolerance?	Status
								No								NA						NA									Assigned
								Yes								Yes						NA									Assigned
								Yes								No						Yes								 Auto-approved
								Yes								No						No									Assigned
					*/
                     dbms_output.put_line('->lv_status:'||lv_status||'-'||lv_no_cost_check);
					IF lv_approval_status = gv_m_flag  THEN
                        IF  lv_autoapproval_exp=0 AND lv_verification_status =gv_n_flag THEN --RFC 80
                          lv_invoice_status:= pkg_common_util.v_auto_approved_status;
                        ELSE
						lv_invoice_status:= pkg_common_util.v_assigned_status;
						--lv_final_status  := gv_notification_cost_type_diff;
						lv_error_message  := gv_notification_cost_type_diff;

                        END IF;

					ELSIF lv_approval_status = gv_a_flag AND (lt_inv_match_rec_type(i).lr_calculated_cost IS NULL OR lv_no_cost_check=1) THEN
						lv_invoice_status:= pkg_common_util.v_assigned_status;
						--lv_final_status  := gv_notification_cost_type_diff;
						lv_error_message  := gv_rates_missed;

					ELSIF lt_inv_match_rec_type(i).lr_error_status = gv_y_flag AND lv_approval_status = gv_a_flag THEN
						lv_invoice_status:= pkg_common_util.v_assigned_status;
						--lv_final_status	 := gv_notification_no_match;
						lv_error_message	 := gv_notification_no_match;

					ELSIF lv_approval_status = gv_a_flag AND lt_inv_match_rec_type(i).lr_error_status = gv_n_flag AND lv_torelance_status = gv_n_flag THEN
						lv_invoice_status:= pkg_common_util.v_auto_approved_status;
						--lv_final_status  := gv_notification_approved;
						lv_notes  			:= NULL;--gv_notification_approved;

					ELSIF lv_approval_status = gv_a_flag AND lt_inv_match_rec_type(i).lr_error_status = gv_n_flag AND lv_torelance_status = gv_t_flag THEN
						lv_invoice_status:= pkg_common_util.v_auto_approved_status;
						--lv_final_status  := gv_notification_tolerance||lv_tolerance_val;
						lv_notes  		 := gv_notification_tolerance||lv_tolerance_val;

					ELSIF lv_approval_status = gv_m_flag AND lt_inv_match_rec_type(i).lr_error_status = gv_n_flag AND lv_torelance_status = gv_n_flag THEN
						lv_invoice_status:= pkg_common_util.v_assigned_status;
						--lv_final_status  := gv_notification_cost_type_diff;
						lv_error_message  := gv_notification_cost_type_diff;

					ELSIF lv_approval_status = gv_a_flag AND lt_inv_match_rec_type(i).lr_error_status = gv_n_flag AND lv_torelance_status = gv_y_flag THEN
						--CR 125
						--lv_invoice_status:= pkg_common_util.v_assigned_status;
                        --DBMS_OUTPUT.PUT_LINE('Deviation Case Confirmed');
						lv_invoice_status:= pkg_common_util.v_cn_auto_requested_status;
						--lv_final_status	 := gv_notification_assign_manual;
						lv_validation_notes	 := gv_notification_assign_manual;

					ELSIF lt_inv_match_rec_type(i).lr_error_status = gv_y_flag AND lv_torelance_status IN (gv_n_flag,gv_t_flag) THEN
						lv_invoice_status:= pkg_common_util.v_assigned_status;
						--lv_final_status	 := gv_notification_no_match;
						lv_error_message	 := gv_notification_no_match;
					END IF;
				END IF;

				--CR 103 starts
				--CR98
				SELECT CONT_LNE_ITM_ID,CONTAINER_NO BULK COLLECT INTO lv_cont_line_itm_rec FROM T_INB_INV_CONT_LINE_ITEM
				WHERE inv_id = lt_inv_match_rec_type(i).lr_inv_id
				AND INVOICE_NO = lt_inv_match_rec_type(i).lr_invoice_no AND COST_TYPE_ID = 20
				AND ERROR_MESSAGE = 'Rate not found for OnCarriage with both final destination and transport mode';

				IF(lv_cont_line_itm_rec.COUNT > 0) THEN
					/*
					IF(INSTR(lv_final_status,gv_notification_tolerance)>0 OR INSTR(lv_final_status,gv_override_costtypes_match)>0) THEN
						lv_final_status	 := lv_final_status || '. Rate not found for OnCarriage with both final destination and MOT for container number(s) ';
					ELSE
						lv_final_status := 'Rate not found for OnCarriage with both final destination and MOT for container number(s) ';
					END IF;
					*/
					lv_notes	 := lv_notes || '. Rate not found for OnCarriage with both final destination and MOT for container number(s) ';

					FOR idx IN 1 .. lv_cont_line_itm_rec.COUNT LOOP
					UPDATE T_INB_INV_CONT_LINE_ITEM SET ERROR_STATUS = 'N', ERROR_MESSAGE = '' WHERE CONT_LNE_ITM_ID = lv_cont_line_itm_rec(idx).lr_cont_line_itm;
					--lv_final_status	 := lv_final_status || lv_cont_line_itm_rec(idx).lr_container_no || ', ';
					lv_notes	 := lv_notes || lv_cont_line_itm_rec(idx).lr_container_no || ', ';
					END LOOP;
					--lv_final_status	 := lv_final_status || ' but found valid entries with invoiced rate for each container.';
					lv_notes	 := lv_notes || ' but found valid entries with invoiced rate for each container.';
				END IF;
				--CR 103 ends


			EXCEPTION
				WHEN OTHERS THEN
					NULL;
			END ;

			lo_inv_match_rec.lr_invoice_no	 	:= lt_inv_match_rec_type(i).lr_invoice_no;
			lo_inv_match_rec.lr_carrier_id		:= lt_inv_match_rec_type(i).lr_carrier_id;
			lo_inv_match_rec.lr_currency_id		:= lt_inv_match_rec_type(i).lr_currency_id;
			lo_inv_match_rec.lr_invoiced_cost	:= lt_inv_match_rec_type(i).lr_invoiced_cost;
			lo_inv_match_rec.lr_master_bl_no	:= lt_inv_match_rec_type(i).lr_master_bl_no;
			lo_inv_match_rec.lr_shiptype_id		:= lt_inv_match_rec_type(i).lr_shiptype_id;
			lo_inv_match_rec.lr_incoterm_id		:= lt_inv_match_rec_type(i).lr_incoterm_id;
			lo_inv_match_rec.lr_shipment_date	:= lt_inv_match_rec_type(i).lr_shipment_date;
			lo_inv_match_rec.lr_invoice_status	:= lv_invoice_status;
			lo_inv_match_rec.lr_calculated_cost	:= lt_inv_match_rec_type(i).lr_calculated_cost;
			--lo_inv_match_rec.lr_error_status	:= CASE WHEN pkg_common_util.v_auto_approved_status=lv_invoice_status THEN 'N' ELSE 'Y' END;
			--lo_inv_match_rec.lr_notification_msg:= lv_final_status;
			lo_inv_match_rec.lr_notification_msg:= SUBSTR(lv_error_message||' '||lv_notes||' '||lv_validation_notes,1,1000);
			lo_inv_match_rec.lr_notification_category:=CASE WHEN lv_invoice_status!=pkg_common_util.v_auto_approved_status THEN pkg_common_util.v_inb_inv_matching_failed END;
			lo_inv_match_rec.lr_market_user_grp_id:=lt_inv_match_rec_type(i).lr_market_user_grp_id;
			lo_inv_match_rec.lr_inv_id           :=lt_inv_match_rec_type(i).lr_inv_id;
			lo_inv_match_rec.lr_rowid            :=lt_inv_match_rec_type(i).lr_rowid;

			lo_inv_match_rec.lr_error_message    :=REPLACE(lv_error_message,gv_notification_no_match,'');
			lo_inv_match_rec.lr_notes            :=lv_notes;
			lo_inv_match_rec.lr_validation_notes :=lv_validation_notes;
			PIPE ROW(lo_inv_match_rec);

		END LOOP;

		EXIT WHEN pr_invoice_det%NOTFOUND;

	END LOOP;

    CLOSE pr_invoice_det;

    RETURN ;

EXCEPTION
	WHEN OTHERS THEN
		dbms_output.put_line('Erorr:'||sqlerrm);
		NULL;
END fn_inb_pipelined;

FUNCTION fn_get_override_approval
(
	pi_inv_id						IN NUMBER,
	pi_invoiced_cost				IN NUMBER,
	pi_currency_id					IN NUMBER,
	pi_carrier_id					IN NUMBER,
	pi_shiptype_id					IN NUMBER,
	pi_invoice_no					IN VARCHAR2,
	po_notes_message				OUT VARCHAR2
) RETURN NUMBER
IS
	lv_override_approval				NUMBER;
	lv_max_invoice_over_cost			NUMBER;
	lv_cost_approval_cnt				NUMBER;
	lv_over_cal_message					VARCHAR2(1000);
	lv_invoice_cost						NUMBER;
	lv_calculated_cost					NUMBER;
	lv_cost_over_matching_cnt			NUMBER;
	lv_status							NUMBER;
	lv_tolerance_val					VARCHAR2(1000);
BEGIN
	--Max invoice cost
	SELECT  max_invoice_value_for_override INTO lv_max_invoice_over_cost
	FROM	t_currency
	WHERE 	currency_id = pi_currency_id;

	--Invoice line items distinct cost types count and if all cost types are over calculation approval then no need to do any validations
	SELECT CASE WHEN COUNT(line_cost.cost_type_id)=COUNT(CASE WHEN line_cost.cost_type_id=cost_over_approv.cost_type_id THEN 1 END) THEN 0 ELSE 1 END,
		   TO_CHAR(LISTAGG(cost_type_desc,',') WITHIN GROUP(ORDER BY cost_type_desc)),
		   SUM(CASE WHEN line_cost.cost_type_id=cost_over_approv.cost_type_id THEN 0 ELSE invoiced_cost END) invoiced_cost,
		   SUM(CASE WHEN line_cost.cost_type_id=cost_over_approv.cost_type_id THEN 0 ELSE NVL(calculated_cost,0) END) calculated_cost,
		   COUNT(CASE WHEN line_cost.cost_type_id=cost_over_approv.cost_type_id THEN 1 END) matching_cost_over_approval
	INTO lv_cost_approval_cnt,lv_over_cal_message,lv_invoice_cost,lv_calculated_cost,lv_cost_over_matching_cnt
	FROM
	(
		SELECT cost_type_id,invoiced_cost,calculated_cost FROM t_inb_inv_bl_line_item WHERE inv_id=pi_inv_id
		UNION ALL
		SELECT cost_type_id,invoiced_cost,calculated_cost FROM t_inb_inv_cont_line_item WHERE inv_id=pi_inv_id
		UNION ALL
		SELECT cost_type_id,invoiced_cost,calculated_cost FROM t_inb_inv_so_line_item WHERE inv_id=pi_inv_id
	) line_cost,
	(
		SELECT cost_type_id,cost_type_desc
		FROM   t_costtype
		WHERE  is_over_cal_and_validation='Y'
	) cost_over_approv
	WHERE line_cost.cost_type_id=cost_over_approv.cost_type_id(+);

	IF lv_cost_over_matching_cnt = 0 THEN
		--No matching approval cost types exist
		RETURN 1;
	END IF;

	--dbms_output.put_line(lv_cost_approval_cnt||' '||lv_max_invoice_over_cost||' '||pi_invoiced_cost);
	--No need to do invoice matching and cost type approval and directly assign if its satisfy
	IF lv_max_invoice_over_cost IS NOT NULL AND lv_cost_approval_cnt=0 THEN
		IF pi_invoiced_cost >= lv_max_invoice_over_cost THEN
			po_notes_message:='<'||lv_over_cal_message||'> is configured for Override Approval but the invoice amount <'||pi_invoiced_cost||'> exceeds the Override Threshold <'||lv_max_invoice_over_cost||'>';
			RETURN 1;
		END IF;
	END IF;

	IF lv_cost_approval_cnt = 0 THEN
		po_notes_message:='Cost Type <'||lv_over_cal_message||'> is configured to override verification and approval process';
		RETURN 0;
	ELSE
		--Check remaining non approval cost type check...
		lv_status:=fn_cost_types_matching_chk
				   (
						pi_shiptype_id		=> pi_shiptype_id,
						pi_invoice_no		=> pi_invoice_no,
						pi_carrier_id		=> pi_carrier_id,
						pi_approval_costtype_check => 'Y',
						pi_inv_id			=> pi_inv_id
				   );

		IF 	lv_status = 1 THEN
			RETURN 1;
		END IF;

		lv_status := fn_tolerance_check
					(
						pi_actual_inv_cost		=> lv_invoice_cost,
						pi_calculated_inv_cost	=> lv_calculated_cost,
						pi_shiptype_id			=> pi_shiptype_id,
						pi_carrier_id			=> pi_carrier_id,
						pi_currency_id			=> pi_currency_id,
						po_tolerance_val		=> lv_tolerance_val
					);

		IF 	lv_status = 1 THEN
			RETURN 1;
		END IF;

		IF lv_max_invoice_over_cost IS NOT NULL THEN
			IF pi_invoiced_cost >= lv_max_invoice_over_cost THEN
				po_notes_message:='<'||lv_over_cal_message||'> is configured for Override Approval but the invoice amount <'||pi_invoiced_cost||'> exceeds the Override Threshold <'||lv_max_invoice_over_cost||'>';
				RETURN 1;
			END IF;
		END IF;

		po_notes_message:='Cost Type <'||lv_over_cal_message||'> is configured to override verification and approval process';
		RETURN 0;

	END IF;

	RETURN 1;

EXCEPTION
	WHEN OTHERS THEN
		dbms_output.put_line('Error:'||sqlerrm);
		RETURN 1;
END fn_get_override_approval;


FUNCTION fn_autoapproval_exp
(
  pi_inv_id  IN  t_inb_invoice.inv_id%TYPE
) RETURN NUMBER
IS
   v_count_exp NUMBER;
   v_dest_ctry_prsnt NUMBER;
BEGIN

SELECT COUNT(*) INTO v_dest_ctry_prsnt
FROM t_inb_invoice t_inv, t_inb_cost_destctry t_master
WHERE t_inv.inv_id = pi_inv_id
AND INSTR(','||t_master.country||',' , ','||(select country_code from t_country where country_id=t_inv.dest_ctry_id)|| ',')>0;

IF v_dest_ctry_prsnt >0
THEN
     SELECT  COUNT(*) INTO v_count_exp
FROM t_inb_invoice t_inv,
( SELECT  bl_line.cost_type_id cost_type_id FROM t_inb_inv_bl_line_item bl_line
            WHERE error_message LIKE '%No calculation Logic exists%'
            AND bl_line.inv_version=1
            AND  bl_line.INV_id =pi_inv_id
            UNION
            SELECT  cont_line.cost_type_id cost_type_id FROM t_inb_inv_cont_line_item cont_line
            WHERE error_message LIKE '%No calculation Logic exists%'
            AND cont_line.inv_version=1
            AND cont_line.INV_id =pi_inv_id
            UNION
            SELECT so_line.cost_type_id cost_type_id FROM t_inb_inv_so_line_item so_line
            WHERE error_message LIKE '%No calculation Logic exists%'
            AND so_line.inv_version=1
            AND so_line.INV_id =pi_inv_id
            ) line
WHERE t_inv.inv_version=1
AND t_inv.active_status='Y'
AND t_inv.INV_id =pi_inv_id
AND  NOT EXISTS (
	 (SELECT 1 FROM t_inb_cost_destctry t_master
	 WHERE INSTR(','||t_master.country||',' , ','||(select country_code from t_country where country_id=t_inv.dest_ctry_id)|| ',')>0
	 AND line.cost_type_id=t_master.cost_type_id)
);

  IF v_count_exp > 0
  THEN  RETURN 1;

  ELSE
  RETURN 0;

  END IF;

ELSE RETURN 1;

END IF;
  EXCEPTION
                                WHEN OTHERS THEN
                                dbms_output.put_line('Error:'||sqlerrm);
                                                RETURN 1;

END fn_autoapproval_exp;


/* CR66+69 starts*/
PROCEDURE pr_invoice_validation
(
	p_job_id							IN 	NUMBER
)
IS
	TYPE InvoiceStatusRecType IS RECORD
	(
		lr_inv_id				t_inb_invoice.inv_id%TYPE,
		lr_invoice_no			t_inb_invoice.invoice_no%TYPE,
		lr_invoice_status		t_inb_invoice.invoice_status%TYPE,
		lr_invoice_notes		t_inb_invoice.notes%TYPE,
		lr_error_status			t_inb_invoice.error_status%TYPE,
		lr_error_message		t_inb_invoice.error_message%TYPE,
		lr_market_user_grp_id	t_inb_invoice.market_user_grp_id%TYPE,
		lr_cn_indicator			t_inb_invoice.inv_credit_note_indicator%TYPE

	);

	TYPE InvoiceStatusRecType_tab IS TABLE OF InvoiceStatusRecType;
	InvoiceStatusRec	InvoiceStatusRecType_tab;

	TYPE InvoiceCostType_Rec IS RECORD
	(
		lr_inv_id				t_inb_invoice.inv_id%TYPE,
		lr_invoice_no			t_inb_invoice.invoice_no%TYPE,
		lr_cost_type_id			t_inb_inv_cont_line_item.cost_type_id%TYPE,
		lr_cost_type_code		t_costtype.cost_type_code%TYPE,
		lr_ship_type_id			t_inb_invoice.shiptype_id%TYPE,
		lr_ship_type_code		t_shiptype.shiptype_code%TYPE,
		lr_ship_mode_id			t_inb_invoice.ship_mode_id%TYPE,
		lr_carrier_id			t_inb_invoice.carrier_id%TYPE,
		lr_currency_id			t_inb_inv_cont_line_item.currency_id%TYPE,
		lr_rates_id				t_inb_inv_cont_line_item.rates_id%TYPE,
		lr_notes				t_inb_invoice.notes%TYPE,
		lr_inv_so_id			t_inb_inv_so.inv_so_id%TYPE   /* PRB0047687 */
	);

	TYPE InvoiceCostTypeRec_tab IS TABLE OF InvoiceCostType_Rec;
	InvoiceCostTypeRec	InvoiceCostTypeRec_tab;


	TYPE InvoiceNotification_Rec IS RECORD
	(
		lr_invoice_no			t_inb_invoice.invoice_no%TYPE,
		lr_carrier_id			t_inb_invoice.carrier_id%TYPE,
		lr_invoice_status		t_inb_invoice.invoice_status%TYPE,
		lr_notes				t_inb_invoice.validation_notes%TYPE,
		lr_error_message		t_inb_invoice.error_message%TYPE,
		lr_market_user_grp_id	t_inb_invoice.market_user_grp_id%TYPE
	);

	TYPE InvoiceNotification_tab IS TABLE OF InvoiceNotification_Rec;
	InvoiceNotificationRec	InvoiceNotification_tab;

	--CR98
	--TYPE InvoiceList_tab IS TABLE OF VARCHAR2(100);
	TYPE InvoiceList_tab_rec IS RECORD
	(
		lr_invoice_no			t_inb_invoice.invoice_no%TYPE,
		lr_carrier_id			t_inb_invoice.carrier_id%TYPE,
		lr_inv_id				t_inb_invoice.inv_id%TYPE
	);

	TYPE InvoiceList_tab IS TABLE OF InvoiceList_tab_rec;
	InvoiceList			InvoiceList_tab;

	v_rec_count				NUMBER := 0;
	v_inv_rec_count			NUMBER := 0;
	v_count					NUMBER;
	v_edi_code				VARCHAR2(200);
	v_incoterm_err_msg 		VARCHAR2(80) := 'is not valid for the incoterm';
	v_lane_not_contracted_msg	VARCHAR2(80) := 'Lane/MOT';
	v_service_type_err_msg  VARCHAR2(100):='B/L fee at Destination';																
	v_validity_period_msg		VARCHAR2(80) := 'validity period';
	v_oncarr_inv_not_found		VARCHAR2(50) := 'OnCarriage invoice not found';
	v_currency_mismatch_msg	VARCHAR2(80) := 'invoice currency';
	v_already_inv_msg		VARCHAR2(80) := 'Already invoiced with invoices:';
	v_index					NUMBER;
	v_edi_invalid_string	VARCHAR2(40) := ';INVALID EDICODES:';
	v_edi_invalid_code		VARCHAR2(1000);
	v_pol_port_code			VARCHAR2(50);
	v_pod_port_code			VARCHAR2(50);
	v_mcc_port_code			VARCHAR2(50);
	v_fd_port_code			VARCHAR2(50);
	v_lane_ports_string		VARCHAR2(150);
	v_currency_code			VARCHAR2(50);
	v_invoice_found			BOOLEAN := FALSE;
	v_invoice_status		NUMBER;
	v_tolerance_value		VARCHAR2(300);
	v_tolerance_status		NUMBER;
	v_status_for_validation	NUMBER := pkg_common_util.v_inb_inv_cost_calc_completed;
	v_dest_country			VARCHAR2(10);

	lv_event_id             	NUMBER:= sq_event_id.NEXTVAL;
	lv_process_id 				NUMBER:= p_job_id ;
	lv_proc_name				VARCHAR2(100):='PR_INVOICE_VALIDATION';
	lv_last_modified_by 		VARCHAR2(100):= gv_proc_name;

	lv_is_exp_cost				NUMBER;
	lv_costtype_dspt_intrnl     VARCHAR2(200);--RFC 150
	v_det_err_msg              VARCHAR2(2000); --Cal cost NULL check
    inv_container_type         VARCHAR2(50);
    rate_container_type         VARCHAR2(50);
    v_inv_msg_error		        VARCHAR2(80);
    v_invoice_status_temp            NUMBER;

BEGIN

	pkg_common_util.pr_event_log
	(
		p_event_id           => lv_event_id,
		p_process_id         => lv_process_id,
		p_proc_name          => lv_proc_name,
		p_no_of_rec_proce    => 0,
		p_status             => pkg_common_util.v_status_start,
		p_process_name       => gv_proc_name,
		p_last_modified_by   => lv_last_modified_by
	);

	InvoiceStatusRec	:= InvoiceStatusRecType_tab();
	InvoiceList			:= InvoiceList_tab();

    dbms_output.put_line('IN pr_invoice_validation');
    --RFC 150
	--Finding configured cost types which should be updated to Disputed Internal in case rate is not found for them due to validity period
    SELECT key_value INTO lv_costtype_dspt_intrnl
    FROM t_fia_config WHERE key_category='COSTTYPES_FOR_DISPUTED_INTERNAL';

	--Moving This validation notes null to Cost calculation Package..... for handling CR115 Error messages
	/*

	UPDATE T_INB_INVOICE
	SET VALIDATION_NOTES = NULL
	WHERE ACTIVE_STATUS = pkg_common_util.v_y_status AND INV_VERSION = pkg_common_util.v_inb_inv_version_def AND JOB_ID = p_job_id;

	COMMIT;
	*/

	-----------------------------------------------------------------------------------------------------------
	/* 1) Scenario-21 starts */
	/* If reference invoice for CN is not available in FIP, assign the invoice to FIP Inbound group */

	BEGIN
    dbms_output.put_line('Started');
		EXECUTE IMMEDIATE 'SELECT cn.INV_ID, cn.INVOICE_NO, NULL, NULL, NULL , NULL, NULL, NULL, NULL, NULL, NULL, NULL
							FROM T_INB_INVOICE cn
							WHERE ACTIVE_STATUS = :1 AND INV_VERSION = :2 AND INV_CREDIT_NOTE_INDICATOR = :3
							AND JOB_ID = :4
							AND NOT EXISTS (SELECT 1 FROM T_INB_INVOICE inv where inv.INVOICE_NO = cn.REFERENCE_INVOICE_NO
											and inv.active_status = :5 and inv.inv_version = :6
											and inv.INV_CREDIT_NOTE_INDICATOR = :7)
							AND INVOICE_FILE_PATH IS NOT NULL
							AND INVOICE_FILE_NAME IS NOT NULL'
		BULK COLLECT INTO InvoiceCostTypeRec
		USING pkg_common_util.v_y_status, pkg_common_util.v_inb_inv_version_def, pkg_common_util.v_credit_note_indicator,
			  p_job_id, pkg_common_util.v_y_status, pkg_common_util.v_inb_inv_version_def, pkg_common_util.v_inv_indicator;

		FOR idx in 1 .. InvoiceCostTypeRec.COUNT LOOP
			InvoiceStatusRec.EXTEND;
			v_rec_count := v_rec_count + 1;
			InvoiceStatusRec(v_rec_count).lr_inv_id	 		:=	InvoiceCostTypeRec(idx).lr_inv_id;
			InvoiceStatusRec(v_rec_count).lr_invoice_no	 	:=	InvoiceCostTypeRec(idx).lr_invoice_no;
			InvoiceStatusRec(v_rec_count).lr_invoice_status :=	pkg_common_util.v_disputed_internal;
			InvoiceStatusRec(v_rec_count).lr_error_status :=	pkg_common_util.v_y_status;
			InvoiceStatusRec(v_rec_count).lr_error_message	:=	'Reference Invoice mentioned in Credit Note is not available in FIP';
			InvoiceStatusRec(v_rec_count).lr_market_user_grp_id	 :=	108;
			InvoiceStatusRec(v_rec_count).lr_cn_indicator	 :=	pkg_common_util.v_y_status;
		END LOOP;
	EXCEPTION WHEN OTHERS THEN
		DBMS_OUTPUT.PUT_LINE('Exception in scenario-21'||dbms_utility.format_error_backtrace);
		NULL;
	END;
	/* 1) Scenario-21 ends */
	-----------------------------------------------------------------------------------------------------------
	/* 3) Scenarios-12----  ON HOLD*/
	-----------------------------------------------------------------------------------------------------------
	/* Scenario-6 starts */
	/* cost type invalid*/
	BEGIN
		EXECUTE IMMEDIATE 'SELECT inv.INV_ID, inv.INVOICE_NO, NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,inv.NOTES, NULL
							FROM T_INB_INVOICE inv WHERE
							inv.INV_CREDIT_NOTE_INDICATOR = :1 and inv.JOB_ID =:2 and inv.ACTIVE_STATUS = :3
							AND NOTES LIKE  ''%;INVALID EDICODES:%''
							AND inv.STATUS = :4
							AND inv.INVOICE_FILE_PATH IS NOT NULL
							AND inv.INVOICE_FILE_NAME IS NOT NULL'
		BULK COLLECT INTO InvoiceCostTypeRec
		USING 	pkg_common_util.v_inv_indicator, p_job_id, pkg_common_util.v_y_status, v_status_for_validation;

		FOR idx in 1 .. InvoiceCostTypeRec.COUNT LOOP
			v_index 			:= INSTR (InvoiceCostTypeRec(idx).lr_notes, v_edi_invalid_string);
			v_edi_invalid_code 	:= SUBSTR(InvoiceCostTypeRec(idx).lr_notes, v_index + length(v_edi_invalid_string));
			v_edi_invalid_code 	:= SUBSTR(v_edi_invalid_code, 1, INSTR(v_edi_invalid_code, ';') - 1 );

			InvoiceStatusRec.EXTEND;
			v_rec_count := v_rec_count + 1;
			InvoiceStatusRec(v_rec_count).lr_inv_id	 		:=	InvoiceCostTypeRec(idx).lr_inv_id;
			InvoiceStatusRec(v_rec_count).lr_invoice_no	 	:=	InvoiceCostTypeRec(idx).lr_invoice_no;
			InvoiceStatusRec(v_rec_count).lr_invoice_status :=	pkg_common_util.v_cn_auto_requested_status;
			InvoiceStatusRec(v_rec_count).lr_invoice_notes	:=	v_edi_invalid_code || ' - cost type not contracted';
		END LOOP;
	EXCEPTION WHEN OTHERS THEN
		DBMS_OUTPUT.PUT_LINE('Exception in scenario-6' ||SQLERRM);
		NULL;
	END;
	/* Scenario-6 ends */


	-----------------------------------------------------------------------------------------------------------
	/*Scenario-11 starts*/
	/*POL UNLOCODE invalid  */
	BEGIN
		EXECUTE IMMEDIATE 'SELECT inv.INV_ID, inv.INVOICE_NO,NULL, NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL, NULL
							FROM T_INB_INVOICE inv WHERE
							inv.INV_CREDIT_NOTE_INDICATOR = :1 and JOB_ID = :2
							AND inv.ACTIVE_STATUS = :3
							AND EXISTS (SELECT 1 FROM T_LOCATION_CODE l where l.LOCATION_ID = INV.ORIGIN_PORT_ID and l.IS_INVALID_CODE = :4)
							AND inv.STATUS = :5
							AND inv.INVOICE_FILE_PATH IS NOT NULL
							AND inv.INVOICE_FILE_NAME IS NOT NULL'
		BULK COLLECT INTO InvoiceCostTypeRec
		USING pkg_common_util.v_inv_indicator, p_job_id, pkg_common_util.v_y_status, pkg_common_util.v_y_status, v_status_for_validation;

		FOR idx in 1 .. InvoiceCostTypeRec.COUNT LOOP
			BEGIN
				SELECT l.LOCATION_CODE INTO v_pol_port_code
				FROM T_LOCATION_CODE l, T_INB_INVOICE inv
				WHERE l.LOCATION_ID = inv.ORIGIN_PORT_ID
				AND inv.INV_ID = InvoiceCostTypeRec(idx).lr_inv_id;
			EXCEPTION WHEN OTHERS THEN
				NULL;
			END;

			InvoiceStatusRec.EXTEND;
			v_rec_count := v_rec_count + 1;
			InvoiceStatusRec(v_rec_count).lr_inv_id	 		:=	InvoiceCostTypeRec(idx).lr_inv_id;
			InvoiceStatusRec(v_rec_count).lr_invoice_no	 	:=	InvoiceCostTypeRec(idx).lr_invoice_no;
			InvoiceStatusRec(v_rec_count).lr_invoice_status :=	pkg_common_util.v_cn_auto_requested_status;
			InvoiceStatusRec(v_rec_count).lr_invoice_notes	:=	v_pol_port_code || ' - POL UNLOCODE invalid';
		END LOOP;
	EXCEPTION WHEN OTHERS THEN
		DBMS_OUTPUT.PUT_LINE('Exception in scenario-11');
		NULL;
	END;
	/*Scenario-11 ends*/

	-----------------------------------------------------------------------------------------------------------
	/*Scenario-12 starts*/
	/*MCC hub UNLOCODE invalid*/
	BEGIN
		EXECUTE IMMEDIATE 'SELECT inv.INV_ID, inv.INVOICE_NO,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL, NULL
							FROM T_INB_INVOICE inv WHERE
							inv.INV_CREDIT_NOTE_INDICATOR = :1 and JOB_ID = :2
							AND inv.ACTIVE_STATUS = :3
							AND EXISTS (SELECT 1 FROM T_LOCATION_CODE l where l.LOCATION_ID = INV.MCC_HUB_ID and l.IS_INVALID_CODE = :4)
							AND inv.STATUS = :5
							AND inv.INVOICE_FILE_PATH IS NOT NULL
							AND inv.INVOICE_FILE_NAME IS NOT NULL'
		BULK COLLECT INTO InvoiceCostTypeRec
		USING pkg_common_util.v_inv_indicator, p_job_id, pkg_common_util.v_y_status, pkg_common_util.v_y_status, v_status_for_validation;

		FOR idx in 1 .. InvoiceCostTypeRec.COUNT LOOP
			BEGIN
				SELECT l.LOCATION_CODE INTO v_mcc_port_code
				FROM T_LOCATION_CODE l, T_INB_INVOICE inv
				WHERE l.LOCATION_ID = inv.MCC_HUB_ID
				AND inv.INV_ID = InvoiceCostTypeRec(idx).lr_inv_id;
			EXCEPTION WHEN OTHERS THEN
				NULL;
			END;
			InvoiceStatusRec.EXTEND;
			v_rec_count := v_rec_count + 1;
			InvoiceStatusRec(v_rec_count).lr_inv_id	 		:=	InvoiceCostTypeRec(idx).lr_inv_id;
			InvoiceStatusRec(v_rec_count).lr_invoice_no	 	:=	InvoiceCostTypeRec(idx).lr_invoice_no;
			InvoiceStatusRec(v_rec_count).lr_invoice_status :=	pkg_common_util.v_cn_auto_requested_status;
			InvoiceStatusRec(v_rec_count).lr_invoice_notes	:=	v_mcc_port_code || ' -  MCC Hub UNLOCODE invalid';
		END LOOP;
	EXCEPTION WHEN OTHERS THEN
		DBMS_OUTPUT.PUT_LINE('Exception in scenario-12');
		NULL;
	END;
	/*Scenario-12 ends*/

	-----------------------------------------------------------------------------------------------------------

	/*Scenario-13 starts*/
	/*POD UNLOCODE invalid  */
	BEGIN
		EXECUTE IMMEDIATE 'SELECT inv.INV_ID, inv.INVOICE_NO,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL, NULL, NULL
							FROM T_INB_INVOICE inv WHERE
							inv.INV_CREDIT_NOTE_INDICATOR = :1 and JOB_ID = :2
							AND inv.ACTIVE_STATUS = :3
							AND EXISTS (SELECT 1 FROM T_LOCATION_CODE l where l.LOCATION_ID = inv.DEST_PORT_ID and l.IS_INVALID_CODE = :4)
							AND inv.STATUS = :5
							AND inv.INVOICE_FILE_PATH IS NOT NULL
							AND inv.INVOICE_FILE_NAME IS NOT NULL'
		BULK COLLECT INTO InvoiceCostTypeRec
		USING pkg_common_util.v_inv_indicator, p_job_id, pkg_common_util.v_y_status, pkg_common_util.v_y_status, v_status_for_validation;

		FOR idx in 1 .. InvoiceCostTypeRec.COUNT LOOP
			BEGIN
				SELECT l.LOCATION_CODE INTO v_pod_port_code
				FROM T_LOCATION_CODE l, T_INB_INVOICE inv
				WHERE l.LOCATION_ID = inv.DEST_PORT_ID
				AND inv.INV_ID = InvoiceCostTypeRec(idx).lr_inv_id;
			EXCEPTION WHEN OTHERS THEN
				NULL;
			END;

			InvoiceStatusRec.EXTEND;
			v_rec_count := v_rec_count + 1;
			InvoiceStatusRec(v_rec_count).lr_inv_id	 		:=	InvoiceCostTypeRec(idx).lr_inv_id;
			InvoiceStatusRec(v_rec_count).lr_invoice_no	 	:=	InvoiceCostTypeRec(idx).lr_invoice_no;
			InvoiceStatusRec(v_rec_count).lr_invoice_status :=	pkg_common_util.v_cn_auto_requested_status;
			InvoiceStatusRec(v_rec_count).lr_invoice_notes	:=	v_pod_port_code || ' - POD UNLOCODE invalid';
		END LOOP;
	EXCEPTION WHEN OTHERS THEN
		DBMS_OUTPUT.PUT_LINE('Exception in scenario-13');
		NULL;
	END;
	/*Scenario-13 ends*/
	-----------------------------------------------------------------------------------------------------------
	/*Scenario-14 starts*/
	/*final destination UNLOCODE invalid*/
	BEGIN
		EXECUTE IMMEDIATE 'SELECT inv.INV_ID, inv.INVOICE_NO,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL, NULL
							FROM T_INB_INVOICE inv WHERE
							inv.INV_CREDIT_NOTE_INDICATOR = :1 and JOB_ID = :2
							AND inv.ACTIVE_STATUS = :3
							AND EXISTS (SELECT 1 FROM T_LOCATION_CODE l where l.LOCATION_ID = inv.FINAL_DEST_CITY_ID and l.IS_INVALID_CODE = :4)
							AND inv.STATUS = :5
							AND inv.INVOICE_FILE_PATH IS NOT NULL
							AND inv.INVOICE_FILE_NAME IS NOT NULL'
		BULK COLLECT INTO InvoiceCostTypeRec
		USING pkg_common_util.v_inv_indicator, p_job_id, pkg_common_util.v_y_status, pkg_common_util.v_y_status, v_status_for_validation;

		FOR idx in 1 .. InvoiceCostTypeRec.COUNT LOOP
			BEGIN
				SELECT l.LOCATION_CODE INTO v_fd_port_code
				FROM T_LOCATION_CODE l, T_INB_INVOICE inv
				WHERE l.LOCATION_ID = inv.FINAL_DEST_CITY_ID
				AND inv.INV_ID = InvoiceCostTypeRec(idx).lr_inv_id;
			EXCEPTION WHEN OTHERS THEN
				NULL;
			END;

			InvoiceStatusRec.EXTEND;
			v_rec_count := v_rec_count + 1;
			InvoiceStatusRec(v_rec_count).lr_inv_id	 		:=	InvoiceCostTypeRec(idx).lr_inv_id;
			InvoiceStatusRec(v_rec_count).lr_invoice_no	 	:=	InvoiceCostTypeRec(idx).lr_invoice_no;
			InvoiceStatusRec(v_rec_count).lr_invoice_status :=	pkg_common_util.v_cn_auto_requested_status;
			InvoiceStatusRec(v_rec_count).lr_invoice_notes	:=	v_fd_port_code || ' - Final destination UNLOCODE invalid';
		END LOOP;
	EXCEPTION WHEN OTHERS THEN
		DBMS_OUTPUT.PUT_LINE('Exception in scenario-14');
		NULL;
	END;

	--RFC 252 B/L fee destination check with service type CFS/CY
    BEGIN
    FOR idx IN (
    SELECT inv.INV_ID, inv.INVOICE_NO, bl.COST_TYPE_ID, inv.SHIPTYPE_ID, inv.SHIP_MODE_ID, inv.SHIPMENT_DATE, NULL AS INV_SO_ID, NULL AS CONTAINER_NO, bl.BL_NO, NULL AS SO_NO
								from T_INB_INVOICE inv, T_INB_INV_BL_LINE_ITEM bl
								where inv.INV_ID = bl.INV_ID and inv.ACTIVE_STATUS = pkg_common_util.v_y_status and bl.ACTIVE_STATUS = pkg_common_util.v_y_status
								and inv.INV_VERSION = pkg_common_util.v_inb_inv_version_def and bl.INV_VERSION = pkg_common_util.v_inb_inv_version_def
								and inv.JOB_ID = p_job_id
								and bl.ERROR_MESSAGE IS NOT NULL and bl.ERROR_MESSAGE LIKE  '%'||v_service_type_err_msg||'%'
								AND inv.INV_CREDIT_NOTE_INDICATOR = pkg_common_util.v_inv_indicator
								AND inv.STATUS = v_status_for_validation
								AND inv.INVOICE_FILE_PATH IS NOT NULL
								AND inv.INVOICE_FILE_NAME IS NOT NULL 
    )LOOP
            InvoiceStatusRec.EXTEND;
			v_rec_count := v_rec_count + 1;
			InvoiceStatusRec(v_rec_count).lr_inv_id	 		:=	idx.INV_ID;
			InvoiceStatusRec(v_rec_count).lr_invoice_no	 	:=	idx.INVOICE_NO;
			InvoiceStatusRec(v_rec_count).lr_invoice_status :=	pkg_common_util.v_cn_auto_requested_status;
			InvoiceStatusRec(v_rec_count).lr_invoice_notes	:=	'Service type not available for cost type 1144 - B/L fee at Destination';

    END LOOP;
	END;	
	/*Scenario-14 ends*/
	-----------------------------------------------------------------------------------------------------------
	/*Scenario-10 starts*/
	/*combination of POL / POD / MCC hub / final destination UNLOCODE not set up in FIP*/
	--CR 137
    --PRB0054816 --Include Container/BL/SO number in validation notes
	BEGIN
				FOR idx IN (    SELECT inv.INV_ID, inv.INVOICE_NO, cont.COST_TYPE_ID,inv.SHIPTYPE_ID, inv.SHIP_MODE_ID, inv.SHIPMENT_DATE, NULL AS INV_SO_ID, cont.CONTAINER_NO, NULL AS BL_NO, NULL AS SO_NO
								from T_INB_INVOICE inv, T_INB_INV_CONT_LINE_ITEM cont
								where inv.INV_ID = cont.INV_ID and inv.ACTIVE_STATUS = pkg_common_util.v_y_status and cont.ACTIVE_STATUS = pkg_common_util.v_y_status
								and inv.INV_VERSION = pkg_common_util.v_inb_inv_version_def and cont.INV_VERSION = pkg_common_util.v_inb_inv_version_def
								and inv.JOB_ID = p_job_id
								and cont.ERROR_MESSAGE IS NOT NULL and cont.ERROR_MESSAGE LIKE  '%'||v_lane_not_contracted_msg||'%'
								AND inv.INV_CREDIT_NOTE_INDICATOR = pkg_common_util.v_inv_indicator
								AND inv.STATUS = v_status_for_validation
								AND inv.INVOICE_FILE_PATH IS NOT NULL
								AND inv.INVOICE_FILE_NAME IS NOT NULL
								UNION ALL
								SELECT inv.INV_ID, inv.INVOICE_NO, bl.COST_TYPE_ID, inv.SHIPTYPE_ID, inv.SHIP_MODE_ID, inv.SHIPMENT_DATE, NULL AS INV_SO_ID, NULL AS CONTAINER_NO, bl.BL_NO, NULL AS SO_NO
								from T_INB_INVOICE inv, T_INB_INV_BL_LINE_ITEM bl
								where inv.INV_ID = bl.INV_ID and inv.ACTIVE_STATUS = pkg_common_util.v_y_status and bl.ACTIVE_STATUS = pkg_common_util.v_y_status
								and inv.INV_VERSION = pkg_common_util.v_inb_inv_version_def and bl.INV_VERSION = pkg_common_util.v_inb_inv_version_def
								and inv.JOB_ID = p_job_id
								and bl.ERROR_MESSAGE IS NOT NULL and bl.ERROR_MESSAGE LIKE  '%'||v_lane_not_contracted_msg||'%'
								AND inv.INV_CREDIT_NOTE_INDICATOR = pkg_common_util.v_inv_indicator
								AND inv.STATUS = v_status_for_validation
								AND inv.INVOICE_FILE_PATH IS NOT NULL
								AND inv.INVOICE_FILE_NAME IS NOT NULL
								UNION ALL
								SELECT inv.INV_ID, inv.INVOICE_NO, so.COST_TYPE_ID, inv.SHIPTYPE_ID, inv.SHIP_MODE_ID, inv.SHIPMENT_DATE, so.INV_SO_ID, NULL AS CONTAINER_NO, NULL AS BL_NO, so.SO_NO
								from T_INB_INVOICE inv, T_INB_INV_SO_LINE_ITEM so
								where inv.INV_ID = so.INV_ID and inv.ACTIVE_STATUS = pkg_common_util.v_y_status and so.ACTIVE_STATUS = pkg_common_util.v_y_status
								and inv.INV_VERSION = pkg_common_util.v_inb_inv_version_def and so.INV_VERSION = pkg_common_util.v_inb_inv_version_def
								and inv.JOB_ID = p_job_id
								and so.ERROR_MESSAGE IS NOT NULL and so.ERROR_MESSAGE LIKE  '%'||v_lane_not_contracted_msg||'%'
								AND inv.INV_CREDIT_NOTE_INDICATOR = pkg_common_util.v_inv_indicator
								AND inv.STATUS = v_status_for_validation
								AND inv.INVOICE_FILE_PATH IS NOT NULL
								AND inv.INVOICE_FILE_NAME IS NOT NULL
							) LOOP
			v_dest_country := NULL;
			v_pol_port_code := NULL;
			v_pod_port_code := NULL;
			v_fd_port_code := NULL;
			lv_is_exp_cost := NULL;
			--Country
			IF idx.COST_TYPE_ID IN (18,19,21,22,23) AND idx.SHIPMENT_DATE < pkg_common_util.v_start_date_new_ocean_tender THEN
				BEGIN
					SELECT country_code INTO v_dest_country
					FROM  t_country cc,t_inb_invoice inv
					WHERE inv.inv_id =idx.INV_ID
						  AND inv.dest_ctry_id = cc.country_id;
				EXCEPTION
					WHEN OTHERS THEN
						NULL;
				END;
			END IF;

			BEGIN
				SELECT l.LOCATION_CODE INTO v_pol_port_code
				FROM T_LOCATION_CODE l, T_INB_INVOICE inv
				WHERE l.LOCATION_ID = inv.ORIGIN_PORT_ID
				AND inv.INV_ID = idx.INV_ID;
			EXCEPTION WHEN OTHERS THEN
				NULL;
			END;

			BEGIN
				SELECT l.LOCATION_CODE INTO v_pod_port_code
				FROM T_LOCATION_CODE l, T_INB_INVOICE inv
				WHERE l.LOCATION_ID = inv.DEST_PORT_ID
				AND inv.INV_ID = idx.INV_ID;
			EXCEPTION WHEN OTHERS THEN
				NULL;
			END;

			BEGIN
				SELECT l.LOCATION_CODE INTO v_fd_port_code
				FROM T_LOCATION_CODE l, T_INB_INVOICE inv
				WHERE l.LOCATION_ID = inv.FINAL_DEST_CITY_ID
				AND inv.INV_ID = idx.INV_ID;
			EXCEPTION WHEN OTHERS THEN
				NULL;
			END;

			--PRB0047687 fix start
			IF idx.SHIP_MODE_ID = pkg_common_util.v_truck_shipmode_2 AND v_pol_port_code IS NULL AND v_pod_port_code IS NULL THEN
				BEGIN
					SELECT (SELECT LOCATION_CODE FROM T_LOCATION_CODE l WHERE l.LOCATION_ID = so.origin_port_id),
					(SELECT LOCATION_CODE FROM T_LOCATION_CODE l WHERE l.LOCATION_ID = so.destination_port_id)
					INTO v_pol_port_code, v_pod_port_code
					FROM T_INB_INV_SO so
					WHERE so.ACTIVE_STATUS = pkg_common_util.v_y_status AND so.INV_VERSION = pkg_common_util.v_inb_inv_version_def
					AND so.INV_SO_ID = idx.INV_SO_ID;
				EXCEPTION WHEN OTHERS THEN
					NULL;
			END;
			END IF;
			--PRB0047687 fix end
             dbms_output.put_line('--> idx.SHIPTYPE_ID '||'-'||idx.SHIPTYPE_ID); 
                      dbms_output.put_line('--> idx.COST_TYPE_ID '||'-'||idx.COST_TYPE_ID); 
                      dbms_output.put_line('--> idx.shipment_date '||'-'||idx.shipment_date);
			--Populating calculation logic exists exceptional charges error message as well and not assigned to CN Auto requested
			BEGIN
				SELECT 1 INTO lv_is_exp_cost
				FROM t_costtype cc,T_SHIPTYPE_COSTTYPE_MAPPING cshp,t_shiptype ship
				WHERE cc.cost_type_code=cshp.cost_type_code
					  AND cshp.shiptype_code=ship.shiptype_code
					  AND cshp.is_exp_or_no_cal_costtype='Y'
					  AND ship.shiptype_id = NVL(idx.SHIPTYPE_ID,11)
					  AND cc.cost_type_id   = idx.COST_TYPE_ID
					  AND idx.shipment_date BETWEEN cshp.shpt_date_valid_from and cshp.shpt_date_valid_to
					  AND ROWNUM=1 ;
                      
                     

			EXCEPTION
				WHEN OTHERS THEN
					NULL;
			END;

			v_lane_ports_string := '(' || v_pol_port_code || '-' || v_pod_port_code || '-' || v_fd_port_code
									|| CASE WHEN v_dest_country IS NOT NULL THEN '-'||v_dest_country END|| ')';


			v_edi_code := fn_get_edi_cost_code
							(
								p_cost_type_id		=> idx.COST_TYPE_ID,
								p_shiptype_id		=> NVL(idx.SHIPTYPE_ID,0)
							);

            
			InvoiceStatusRec.EXTEND;
			v_rec_count := v_rec_count + 1;
			InvoiceStatusRec(v_rec_count).lr_inv_id	 		:=	idx.INV_ID;
			InvoiceStatusRec(v_rec_count).lr_invoice_no	 	:=	idx.INVOICE_NO;
			InvoiceStatusRec(v_rec_count).lr_invoice_status :=	CASE WHEN idx.COST_TYPE_ID = 12 THEN pkg_common_util.v_assigned_status
                                                                     WHEN lv_is_exp_cost=1 THEN -1 ELSE pkg_common_util.v_cn_auto_requested_status END;
			InvoiceStatusRec(v_rec_count).lr_invoice_notes	:=	CASE WHEN idx.COST_TYPE_ID = 20 AND idx.SHIPTYPE_ID = 6
																		THEN v_edi_code || ' - MOT not contracted ' || v_lane_ports_string || CASE WHEN idx.CONTAINER_NO IS NOT NULL THEN ' for Container: ' || idx.CONTAINER_NO
																																				   WHEN idx.BL_NO IS NOT NULL THEN ' for BL: ' || idx.BL_NO
																																				   WHEN idx.SO_NO IS NOT NULL THEN ' for SO: ' || idx.SO_NO
																																			  END
																	 ELSE v_edi_code || ' - lane not contracted ' || v_lane_ports_string || CASE WHEN idx.CONTAINER_NO IS NOT NULL THEN ' for Container: ' || idx.CONTAINER_NO
																																				   WHEN idx.BL_NO IS NOT NULL THEN ' for BL: ' || idx.BL_NO
																																				   WHEN idx.SO_NO IS NOT NULL THEN ' for SO: ' || idx.SO_NO
																																			  END
																END;
                                                                
            --RFC 258
            IF idx.COST_TYPE_ID = 12 THEN
                gv_origin_storage_check := 0;
                InvoiceStatusRec(v_rec_count).lr_error_message	:= 'One or more cost type is not applicable for Auto approval' ;
            END IF;
            
            dbms_output.put_line('--> lv_is_exp_cost '||'-'||lv_is_exp_cost); 
            dbms_output.put_line('--> InvoiceStatusRec(v_rec_count).lr_invoice_status '||' - '||InvoiceStatusRec(v_rec_count).lr_invoice_status);  
			dbms_output.put_line('After : '||InvoiceStatusRec(v_rec_count).lr_invoice_notes||'-'||lv_is_exp_cost);
		END LOOP;
	EXCEPTION WHEN OTHERS THEN
		DBMS_OUTPUT.PUT_LINE('Exception in scenario-10');
		NULL;
	END;
	/*Scenario-10 ends*/
	-----------------------------------------------------------------------------------------------------------

	/* Scenario-9 starts */
	/* when invoice contains cost type Inland Trucking, factory code must be the valid one */
	BEGIN
		EXECUTE IMMEDIATE 'SELECT inv.INV_ID, inv.INVOICE_NO, cont.COST_TYPE_ID, NULL, inv.SHIPTYPE_ID, NULL, NULL, NULL, NULL, NULL, NULL, NULL
							FROM T_INB_INVOICE inv, T_INB_INV_CONT_LINE_ITEM cont
							WHERE inv.INV_ID = cont.INV_ID AND inv.ACTIVE_STATUS = :1 AND inv.INV_VERSION = :2
							AND cont.ACTIVE_STATUS = :3 AND cont.INV_VERSION = :4
							AND cont.COST_TYPE_ID = :5
							AND inv.JOB_ID = :6
							AND inv.INV_CREDIT_NOTE_INDICATOR = :7
							AND NOT EXISTS (SELECT 1 FROM T_FACTORY fac WHERE fac.FACTORY_ID = inv.FACTORY_ID )
							AND inv.STATUS = :8
							AND inv.INVOICE_FILE_PATH IS NOT NULL
							AND inv.INVOICE_FILE_NAME IS NOT NULL							'
		BULK COLLECT INTO InvoiceCostTypeRec
		USING pkg_common_util.v_y_status, pkg_common_util.v_inb_inv_version_def, pkg_common_util.v_y_status,
			  pkg_common_util.v_inb_inv_version_def, 1, p_job_id, pkg_common_util.v_inv_indicator, v_status_for_validation			  ;

		FOR idx in 1 .. InvoiceCostTypeRec.COUNT LOOP
			v_edi_code := fn_get_edi_cost_code
				(
					p_cost_type_id		=> InvoiceCostTypeRec(idx).lr_cost_type_id,
					p_shiptype_id			=> NVL(InvoiceCostTypeRec(idx).lr_ship_type_id,0)
				);
			InvoiceStatusRec.EXTEND;
			v_rec_count := v_rec_count + 1;
			InvoiceStatusRec(v_rec_count).lr_inv_id	 		:=	InvoiceCostTypeRec(idx).lr_inv_id;
			InvoiceStatusRec(v_rec_count).lr_invoice_no	 	:=	InvoiceCostTypeRec(idx).lr_invoice_no;
			InvoiceStatusRec(v_rec_count).lr_invoice_status :=	pkg_common_util.v_disputed_internal;
			InvoiceStatusRec(v_rec_count).lr_error_status :=	pkg_common_util.v_y_status;
			InvoiceStatusRec(v_rec_count).lr_error_message :=	v_edi_code || ' - factory code not recognized';
			InvoiceStatusRec(v_rec_count).lr_market_user_grp_id	 :=	108;
		END LOOP;
	EXCEPTION WHEN OTHERS THEN
		DBMS_OUTPUT.PUT_LINE('Exception in scenario-9');
		NULL;
	END;
	/* Scenario-9 ends */
	-----------------------------------------------------------------------------------------------------------
	/* Scenario-2 starts */
	/* cost type invoiced by incorrect invoicing party  */
	BEGIN
		EXECUTE IMMEDIATE 'SELECT INV.INV_ID, INV.INVOICE_NO, CONT.COST_TYPE_ID, NULL, INV.SHIPTYPE_ID, null, NULL,inv.CARRIER_ID , NULL, NULL, NULL, NULL
							FROM T_INB_INVOICE INV, T_INB_INV_CONT_LINE_ITEM CONT
							WHERE INV.INV_ID = CONT.INV_ID
							AND INV.ACTIVE_STATUS = :1 AND INV.INV_VERSION = :2 AND CONT.ACTIVE_STATUS = :3 AND CONT.INV_VERSION = :4
							AND INV.SHIP_MODE_ID = :5
							AND INV.JOB_ID = :6
							AND INV.INV_CREDIT_NOTE_INDICATOR = :7
							AND inv.STATUS = :8
							AND inv.INVOICE_FILE_PATH IS NOT NULL
							AND inv.INVOICE_FILE_NAME IS NOT NULL
							UNION
							SELECT INV.INV_ID, INV.INVOICE_NO, BL.COST_TYPE_ID, NULL, INV.SHIPTYPE_ID, null, NULL, inv.CARRIER_ID, NULL, NULL, NULL, NULL
							FROM T_INB_INVOICE INV, T_INB_INV_BL_LINE_ITEM BL
							WHERE INV.INV_ID = BL.INV_ID
							AND INV.ACTIVE_STATUS = :9 AND INV.INV_VERSION = :10 AND BL.ACTIVE_STATUS = :11 AND BL.INV_VERSION = :12
							AND INV.SHIP_MODE_ID = :13
							AND INV.JOB_ID = :14 AND INV.INV_CREDIT_NOTE_INDICATOR = :15
							AND inv.STATUS = :16
							AND inv.INVOICE_FILE_PATH IS NOT NULL
							AND inv.INVOICE_FILE_NAME IS NOT NULL'
		BULK COLLECT INTO InvoiceCostTypeRec
		USING 	pkg_common_util.v_y_status, pkg_common_util.v_inb_inv_version_def, pkg_common_util.v_y_status,
				pkg_common_util.v_inb_inv_version_def, pkg_common_util.v_ocean_shipmode_1, p_job_id, pkg_common_util.v_inv_indicator, v_status_for_validation,
				pkg_common_util.v_y_status, pkg_common_util.v_inb_inv_version_def, pkg_common_util.v_y_status,
				pkg_common_util.v_inb_inv_version_def, pkg_common_util.v_ocean_shipmode_1, p_job_id, pkg_common_util.v_inv_indicator, v_status_for_validation;

		FOR idx in 1 .. InvoiceCostTypeRec.COUNT LOOP
			SELECT COUNT(1) INTO v_count
			FROM T_CARRIER_COSTTYPE_MAP
			WHERE COST_TYPE_ID = InvoiceCostTypeRec(idx).lr_cost_type_id AND ACTIVE_STATUS = pkg_common_util.v_y_status;

			IF v_count > 0 THEN
				SELECT COUNT(1) INTO v_count
				FROM T_CARRIER_COSTTYPE_MAP
				WHERE COST_TYPE_ID = InvoiceCostTypeRec(idx).lr_cost_type_id
				AND CARRIER_ID = InvoiceCostTypeRec(idx).lr_carrier_id AND ACTIVE_STATUS = pkg_common_util.v_y_status;


				IF v_count = 0 THEN

					v_edi_code := fn_get_edi_cost_code
								(
									p_cost_type_id		=> InvoiceCostTypeRec(idx).lr_cost_type_id,
									p_shiptype_id			=> NVL(InvoiceCostTypeRec(idx).lr_ship_type_id,0)
								);

					InvoiceStatusRec.EXTEND;
					v_rec_count := v_rec_count + 1;
					InvoiceStatusRec(v_rec_count).lr_inv_id	 		:=	InvoiceCostTypeRec(idx).lr_inv_id;
					InvoiceStatusRec(v_rec_count).lr_invoice_no	 	:=	InvoiceCostTypeRec(idx).lr_invoice_no;
					InvoiceStatusRec(v_rec_count).lr_invoice_status :=	pkg_common_util.v_cn_auto_requested_status;
					InvoiceStatusRec(v_rec_count).lr_invoice_notes	:=	v_edi_code || ' - Contract conflict 3PL/carrier';
				END IF;
			END IF;
		END LOOP;
	EXCEPTION WHEN OTHERS THEN
		DBMS_OUTPUT.PUT_LINE('Exception in scenario-2'||dbms_utility.format_error_backtrace||sqlerrm);
		NULL;
	END;
	/* Scenario-2 ends */


	-----------------------------------------------------------------------------------------------------------


	/*Scenario-5 starts */
	/* cost type not applicable for incoterm */
	BEGIN
		EXECUTE IMMEDIATE 'SELECT inv.INV_ID, inv.INVOICE_NO, cont.COST_TYPE_ID, NULL, inv.SHIPTYPE_ID, NULL, NULL, NULL, NULL, NULL, NULL, NULL
							FROM T_INB_INVOICE inv, T_INB_INV_CONT_LINE_ITEM cont
							WHERE inv.INV_ID = cont.INV_ID AND inv.ACTIVE_STATUS = :1 AND cont.ACTIVE_STATUS= :2
							AND inv.INV_VERSION = :3 AND cont.INV_VERSION = :4
							AND cont.error_message like :5
							AND inv.JOB_ID = :6 AND inv.INV_CREDIT_NOTE_INDICATOR = :7
							AND inv.INVOICE_FILE_PATH IS NOT NULL
							AND inv.INVOICE_FILE_NAME IS NOT NULL
							UNION ALL
							SELECT inv.INV_ID, inv.INVOICE_NO, cont.COST_TYPE_ID, NULL, inv.SHIPTYPE_ID, NULL, NULL, NULL, NULL, NULL, NULL, NULL
							FROM T_INB_INVOICE inv, T_INB_INV_BL_LINE_ITEM cont
							WHERE inv.INV_ID = cont.INV_ID AND inv.ACTIVE_STATUS = :8 AND cont.ACTIVE_STATUS= :9
							AND inv.INV_VERSION = :10 AND cont.INV_VERSION = :11
							AND cont.error_message like :12
							AND inv.JOB_ID = :13 AND inv.INV_CREDIT_NOTE_INDICATOR = :14
							AND inv.INVOICE_FILE_PATH IS NOT NULL
							AND inv.INVOICE_FILE_NAME IS NOT NULL
							UNION ALL
							SELECT inv.INV_ID, inv.INVOICE_NO, cont.COST_TYPE_ID, NULL, inv.SHIPTYPE_ID, NULL, NULL, NULL, NULL, NULL, NULL, NULL
							FROM T_INB_INVOICE inv, T_INB_INV_SO_LINE_ITEM cont
							WHERE inv.INV_ID = cont.INV_ID AND inv.ACTIVE_STATUS = :15 AND cont.ACTIVE_STATUS= :16
							AND inv.INV_VERSION = :17 AND cont.INV_VERSION = :18
							AND cont.error_message like :19
							AND inv.JOB_ID = :20 AND inv.INV_CREDIT_NOTE_INDICATOR = :21
							AND inv.INVOICE_FILE_PATH IS NOT NULL
							AND inv.INVOICE_FILE_NAME IS NOT NULL'
		BULK COLLECT INTO InvoiceCostTypeRec
		USING 	pkg_common_util.v_y_status, pkg_common_util.v_y_status, pkg_common_util.v_inb_inv_version_def, pkg_common_util.v_inb_inv_version_def,
				'%'||v_incoterm_err_msg||'%', p_job_id, pkg_common_util.v_inv_indicator,
				pkg_common_util.v_y_status, pkg_common_util.v_y_status, pkg_common_util.v_inb_inv_version_def, pkg_common_util.v_inb_inv_version_def,
				'%'||v_incoterm_err_msg||'%', p_job_id, pkg_common_util.v_inv_indicator,
				pkg_common_util.v_y_status, pkg_common_util.v_y_status, pkg_common_util.v_inb_inv_version_def, pkg_common_util.v_inb_inv_version_def,
				'%'||v_incoterm_err_msg||'%', p_job_id, pkg_common_util.v_inv_indicator;

		FOR idx in 1 .. InvoiceCostTypeRec.COUNT LOOP

			v_edi_code := fn_get_edi_cost_code
							(
								p_cost_type_id		=> InvoiceCostTypeRec(idx).lr_cost_type_id,
								p_shiptype_id			=> NVL(InvoiceCostTypeRec(idx).lr_ship_type_id,0)
							);

			InvoiceStatusRec.EXTEND;
			v_rec_count := v_rec_count + 1;
			InvoiceStatusRec(v_rec_count).lr_inv_id	 		:=	InvoiceCostTypeRec(idx).lr_inv_id;
			InvoiceStatusRec(v_rec_count).lr_invoice_no	 	:=	InvoiceCostTypeRec(idx).lr_invoice_no;
			InvoiceStatusRec(v_rec_count).lr_invoice_status :=	pkg_common_util.v_cn_auto_requested_status;
			InvoiceStatusRec(v_rec_count).lr_invoice_notes	:=	v_edi_code || ' - cost type not applicable for incoterm';
		END LOOP;
	EXCEPTION WHEN OTHERS THEN
		DBMS_OUTPUT.PUT_LINE('Exception in scenario-5');
		NULL;
	END;
	/*Scenario-5 ends */
	-----------------------------------------------------------------------------------------------------------


	/* 2) Scenario-3 starts */
	/* cost type not applicable for service type  */
	BEGIN
    dbms_output.put_line('Checking shiptype');
		EXECUTE IMMEDIATE 'SELECT inv.INV_ID, inv.INVOICE_NO, cont.COST_TYPE_ID, cst.COST_TYPE_CODE, nvl(cont.SHIPTYPE_ID,inv.SHIPTYPE_ID), shp.SHIPTYPE_CODE, NULL, NULL, NULL, NULL, NULL, NULL
							FROM T_INB_INVOICE inv, T_INB_INV_CONT_LINE_ITEM cont, T_COSTTYPE cst, T_SHIPTYPE shp
							WHERE inv.INV_ID = cont.INV_ID
                            AND cont.COST_TYPE_ID = cst.COST_TYPE_ID
                            AND shp.SHIPTYPE_ID = nvl(CONT.SHIPTYPE_ID,INV.SHIPTYPE_ID)
							AND inv.active_status = :1 AND inv.inv_version = :2  AND inv.INV_CREDIT_NOTE_INDICATOR = :3
							AND NOT EXISTS (SELECT 1 FROM T_SHIPTYPE_COSTTYPE_MAPPING scm
                                            WHERE SCM.SHIPTYPE_CODE = shp.SHIPTYPE_CODE
                                            AND shp.shiptype_id = nvl(cont.shiptype_id, inv.shiptype_id)
											AND SCM.COST_TYPE_CODE = cst.cost_type_code and scm.active_status = :4
											AND inv.shipment_date BETWEEN scm.shpt_date_valid_from and scm.shpt_date_valid_to)
							AND inv.JOB_ID = :5
							AND inv.STATUS = :6
							AND inv.INVOICE_FILE_PATH IS NOT NULL
							AND inv.INVOICE_FILE_NAME IS NOT NULL
							UNION
							SELECT inv.INV_ID, inv.INVOICE_NO, bl.COST_TYPE_ID, cst.COST_TYPE_CODE, nvl(bl.SHIPTYPE_ID,inv.SHIPTYPE_ID), shp.SHIPTYPE_CODE, NULL, NULL, NULL, NULL, NULL, NULL
							FROM T_INB_INVOICE inv, T_INB_INV_BL_LINE_ITEM bl, T_COSTTYPE cst, T_SHIPTYPE shp
							where inv.INV_ID = bl.INV_ID
                            AND bl.COST_TYPE_ID = cst.COST_TYPE_ID
                            AND shp.SHIPTYPE_ID = nvl(bl.SHIPTYPE_ID,INV.SHIPTYPE_ID)
							AND inv.active_status = :7 AND inv.inv_version = :8  AND inv.INV_CREDIT_NOTE_INDICATOR = :9
							AND NOT EXISTS (SELECT 1 FROM T_SHIPTYPE_COSTTYPE_MAPPING scm
                                            WHERE SCM.SHIPTYPE_CODE = shp.SHIPTYPE_CODE
                                            AND shp.shiptype_id = nvl(bl.shiptype_id, inv.shiptype_id)
											AND SCM.COST_TYPE_CODE = cst.cost_type_code and scm.active_status = :10
											AND inv.shipment_date BETWEEN scm.shpt_date_valid_from and scm.shpt_date_valid_to)
							AND inv.JOB_ID = :11
							AND inv.STATUS = :12
							AND inv.INVOICE_FILE_PATH IS NOT NULL
							AND inv.INVOICE_FILE_NAME IS NOT NULL
							UNION
							SELECT inv.INV_ID, inv.INVOICE_NO, so.COST_TYPE_ID, cst.COST_TYPE_CODE, inv.SHIPTYPE_ID, shp.SHIPTYPE_CODE, NULL, NULL, NULL, NULL, NULL, NULL
							FROM T_INB_INVOICE inv, T_INB_INV_SO_LINE_ITEM so, T_COSTTYPE cst, T_SHIPTYPE shp, T_INB_INV_SO soh
							WHERE inv.INV_ID = so.INV_ID
                            AND inv.inv_id = soh.inv_id
                            AND so.COST_TYPE_ID = cst.COST_TYPE_ID
                            AND shp.SHIPTYPE_ID = nvl(so.SHIPTYPE_ID,INV.SHIPTYPE_ID)
							AND inv.active_status = :13 AND inv.inv_version = :14  AND inv.INV_CREDIT_NOTE_INDICATOR = :15
							AND NOT EXISTS (SELECT 1 FROM T_SHIPTYPE_COSTTYPE_MAPPING scm
                                            WHERE SCM.SHIPTYPE_CODE = shp.SHIPTYPE_CODE
                                            AND shp.shiptype_id = nvl(so.shiptype_id, inv.shiptype_id)
											AND SCM.COST_TYPE_CODE = cst.cost_type_code and scm.active_status = :16
											AND soh.fcr_date BETWEEN scm.shpt_date_valid_from and scm.shpt_date_valid_to)
							AND inv.JOB_ID = :17
							AND inv.STATUS = :18
							AND inv.INVOICE_FILE_PATH IS NOT NULL
							AND inv.INVOICE_FILE_NAME IS NOT NULL'
		BULK COLLECT INTO  InvoiceCostTypeRec
		USING	pkg_common_util.v_y_status, pkg_common_util.v_inb_inv_version_def, pkg_common_util.v_inv_indicator, pkg_common_util.v_y_status, p_job_id, v_status_for_validation,
				pkg_common_util.v_y_status, pkg_common_util.v_inb_inv_version_def, pkg_common_util.v_inv_indicator, pkg_common_util.v_y_status, p_job_id, v_status_for_validation,
				pkg_common_util.v_y_status, pkg_common_util.v_inb_inv_version_def, pkg_common_util.v_inv_indicator, pkg_common_util.v_y_status, p_job_id, v_status_for_validation;

		FOR idx in 1 .. InvoiceCostTypeRec.COUNT LOOP
				v_edi_code := fn_get_edi_cost_code
								(
									p_cost_type_id		=> InvoiceCostTypeRec(idx).lr_cost_type_id,
									p_shiptype_id			=> NVL(InvoiceCostTypeRec(idx).lr_ship_type_id,0)
								);

			InvoiceStatusRec.EXTEND;
			v_rec_count := v_rec_count + 1;
			InvoiceStatusRec(v_rec_count).lr_inv_id	 		:=	InvoiceCostTypeRec(idx).lr_inv_id;
			InvoiceStatusRec(v_rec_count).lr_invoice_no	 	:=	InvoiceCostTypeRec(idx).lr_invoice_no;
			InvoiceStatusRec(v_rec_count).lr_invoice_status :=	pkg_common_util.v_cn_auto_requested_status;
			InvoiceStatusRec(v_rec_count).lr_invoice_notes	:=	v_edi_code || ' - cost type not applicable for load/service type ' || InvoiceCostTypeRec(idx).lr_ship_type_code;
		END LOOP;
	EXCEPTION WHEN OTHERS THEN
		DBMS_OUTPUT.PUT_LINE('Exception in scenario-3'||dbms_utility.format_error_backtrace||sqlerrm);
		NULL;
	END;
	/* 2) Scenario-3 ends */
	-----------------------------------------------------------------------------------------------------------

	/* Scenario-4-Ocean starts */
	/* cost type invoiced on wrong charge level (BL vs cont.) */
	BEGIN
		EXECUTE IMMEDIATE 'SELECT INV.INV_ID, INV.INVOICE_NO, CONT.COST_TYPE_ID, CST.COST_TYPE_CODE, nvl(CONT.SHIPTYPE_ID,inv.SHIPTYPE_ID), NULL, NULL, NULL, NULL, NULL, NULL, NULL
							FROM T_INB_INVOICE INV, T_INB_INV_CONT_LINE_ITEM CONT, T_COSTTYPE CST, T_SHIPTYPE_COSTTYPE_MAPPING SCM, T_SHIPTYPE SH
							WHERE INV.INV_ID = CONT.INV_ID AND CONT.COST_TYPE_ID = CST.COST_TYPE_ID AND CST.COST_TYPE_CODE = SCM.COST_TYPE_CODE
							--AND NVL(CONT.SHIPTYPE_ID,INV.SHIPTYPE_ID) = SH.SHIPTYPE_ID AND SH.SHIPTYPE_CODE = SCM.SHIPTYPE_CODE
                            AND INV.SHIPTYPE_ID = SH.SHIPTYPE_ID AND SH.SHIPTYPE_CODE = SCM.SHIPTYPE_CODE
							AND SCM.CONT_BL_LEVEL <> :1
							AND INV.ACTIVE_STATUS = :2 AND CONT.ACTIVE_STATUS = :3 AND INV.INV_VERSION = :4 AND CONT.INV_VERSION = :5
							AND INV.JOB_ID = :6	AND inv.INV_CREDIT_NOTE_INDICATOR = :7
							AND INV.SHIP_MODE_ID = :8
							AND INV.STATUS = :9
							AND INV.SHIPMENT_DATE BETWEEN SCM.SHPT_DATE_VALID_FROM AND SCM.SHPT_DATE_VALID_TO
							AND inv.INVOICE_FILE_PATH IS NOT NULL
							AND inv.INVOICE_FILE_NAME IS NOT NULL
							UNION ALL
							SELECT INV.INV_ID, INV.INVOICE_NO, BL.COST_TYPE_ID, CST.COST_TYPE_CODE, nvl(BL.SHIPTYPE_ID,inv.SHIPTYPE_ID), NULL, NULL, NULL , NULL, NULL, NULL, NULL
							FROM T_INB_INVOICE INV, T_INB_INV_BL_LINE_ITEM BL, T_COSTTYPE CST, T_SHIPTYPE_COSTTYPE_MAPPING SCM, T_SHIPTYPE SH
							WHERE INV.INV_ID = BL.INV_ID AND BL.COST_TYPE_ID = CST.COST_TYPE_ID AND CST.COST_TYPE_CODE = SCM.COST_TYPE_CODE
							AND NVL(BL.SHIPTYPE_ID,INV.SHIPTYPE_ID) = SH.SHIPTYPE_ID AND SH.SHIPTYPE_CODE = SCM.SHIPTYPE_CODE
							AND SCM.CONT_BL_LEVEL <> :10
							AND INV.ACTIVE_STATUS = :11 AND BL.ACTIVE_STATUS = :12 AND INV.INV_VERSION = :13 AND BL.INV_VERSION = :14
							AND INV.JOB_ID = :15 AND inv.INV_CREDIT_NOTE_INDICATOR = :16
							AND INV.SHIP_MODE_ID = :17
							AND INV.STATUS = :18
							AND INV.SHIPMENT_DATE BETWEEN SCM.SHPT_DATE_VALID_FROM AND SCM.SHPT_DATE_VALID_TO
							AND inv.INVOICE_FILE_PATH IS NOT NULL
							AND inv.INVOICE_FILE_NAME IS NOT NULL'
		BULK COLLECT INTO InvoiceCostTypeRec
		USING 	pkg_common_util.v_container_indicator, pkg_common_util.v_y_status, pkg_common_util.v_y_status,
				pkg_common_util.v_inb_inv_version_def, pkg_common_util.v_inb_inv_version_def, p_job_id,
				pkg_common_util.v_inv_indicator, pkg_common_util.v_ocean_shipmode_1,v_status_for_validation,
				pkg_common_util.v_bl_indicator, pkg_common_util.v_y_status, pkg_common_util.v_y_status,
				pkg_common_util.v_inb_inv_version_def, pkg_common_util.v_inb_inv_version_def, p_job_id,
				pkg_common_util.v_inv_indicator, pkg_common_util.v_ocean_shipmode_1,v_status_for_validation;

		FOR idx in 1 .. InvoiceCostTypeRec.COUNT LOOP
			v_edi_code := fn_get_edi_cost_code
							(
								p_cost_type_id		=> InvoiceCostTypeRec(idx).lr_cost_type_id,
								p_shiptype_id			=> NVL(InvoiceCostTypeRec(idx).lr_ship_type_id,0)
							);

			InvoiceStatusRec.EXTEND;
			v_rec_count := v_rec_count + 1;
			InvoiceStatusRec(v_rec_count).lr_inv_id	 		:=	InvoiceCostTypeRec(idx).lr_inv_id;
			InvoiceStatusRec(v_rec_count).lr_invoice_no	 	:=	InvoiceCostTypeRec(idx).lr_invoice_no;
			InvoiceStatusRec(v_rec_count).lr_invoice_status :=	pkg_common_util.v_cn_auto_requested_status;
			InvoiceStatusRec(v_rec_count).lr_invoice_notes	:=	v_edi_code || ' - cost type invoiced on wrong charge level';
		END LOOP;
	EXCEPTION WHEN OTHERS THEN
		DBMS_OUTPUT.PUT_LINE('Exception in scenario-4-Ocean');
		NULL;
	END;
	/* Scenario-4-Ocean ends */
	-----------------------------------------------------------------------------------------------------------

	/* Scenario-4-Air/Truck starts */
	/* cost type invoiced on wrong charge level (BL vs cont.) */
	BEGIN
		EXECUTE IMMEDIATE 'SELECT INV.INV_ID, INV.INVOICE_NO, BL.COST_TYPE_ID, CST.COST_TYPE_CODE, NULL, NULL, NULL, NULL , NULL, NULL, NULL, NULL
							FROM T_INB_INVOICE INV, T_INB_INV_BL_LINE_ITEM BL, T_COSTTYPE CST, T_SHIPTYPE_COSTTYPE_MAPPING SCM
							WHERE INV.INV_ID = BL.INV_ID AND BL.COST_TYPE_ID = CST.COST_TYPE_ID AND CST.COST_TYPE_CODE = SCM.COST_TYPE_CODE
							AND SCM.CONT_BL_LEVEL <> :1
							AND INV.ACTIVE_STATUS = :2 AND BL.ACTIVE_STATUS = :3 AND INV.INV_VERSION = :4 AND BL.INV_VERSION = :5
							AND INV.JOB_ID = :6 AND inv.INV_CREDIT_NOTE_INDICATOR = :7
							AND INV.SHIP_MODE_ID IN (:8,:9)
							AND inv.STATUS = :10
							AND INV.SHIPMENT_DATE BETWEEN SCM.SHPT_DATE_VALID_FROM AND SCM.SHPT_DATE_VALID_TO
							AND inv.INVOICE_FILE_PATH IS NOT NULL
							AND inv.INVOICE_FILE_NAME IS NOT NULL
							UNION ALL
							SELECT INV.INV_ID, INV.INVOICE_NO, SO.COST_TYPE_ID, CST.COST_TYPE_CODE, NULL, NULL, NULL, NULL , NULL, NULL, NULL, NULL
							FROM T_INB_INVOICE INV, T_INB_INV_SO_LINE_ITEM SO, T_COSTTYPE CST, T_SHIPTYPE_COSTTYPE_MAPPING SCM
							WHERE INV.INV_ID = SO.INV_ID AND SO.COST_TYPE_ID = CST.COST_TYPE_ID AND CST.COST_TYPE_CODE = SCM.COST_TYPE_CODE
							AND SCM.CONT_BL_LEVEL <> :11
							AND INV.ACTIVE_STATUS = :12 AND SO.ACTIVE_STATUS = :13 AND INV.INV_VERSION = :14 AND SO.INV_VERSION = :15
							AND INV.JOB_ID = :16 AND inv.INV_CREDIT_NOTE_INDICATOR = :17
							AND INV.SHIP_MODE_ID IN (:18,:19)
							AND inv.STATUS = :20
							AND INV.SHIPMENT_DATE BETWEEN SCM.SHPT_DATE_VALID_FROM AND SCM.SHPT_DATE_VALID_TO
							AND inv.INVOICE_FILE_PATH IS NOT NULL
							AND inv.INVOICE_FILE_NAME IS NOT NULL'
		BULK COLLECT INTO InvoiceCostTypeRec
		USING 	pkg_common_util.v_bl_indicator, pkg_common_util.v_y_status, pkg_common_util.v_y_status,
				pkg_common_util.v_inb_inv_version_def, pkg_common_util.v_inb_inv_version_def, p_job_id,
				pkg_common_util.v_inv_indicator, pkg_common_util.v_truck_shipmode_2, pkg_common_util.v_air_shipmode_3, v_status_for_validation,
				pkg_common_util.v_so_indicator, pkg_common_util.v_y_status, pkg_common_util.v_y_status,
				pkg_common_util.v_inb_inv_version_def, pkg_common_util.v_inb_inv_version_def, p_job_id,
				pkg_common_util.v_inv_indicator, pkg_common_util.v_truck_shipmode_2, pkg_common_util.v_air_shipmode_3, v_status_for_validation;

		FOR idx in 1 .. InvoiceCostTypeRec.COUNT LOOP
			v_edi_code := fn_get_edi_cost_code
							(
								p_cost_type_id		=> InvoiceCostTypeRec(idx).lr_cost_type_id,
								p_shiptype_id			=> NVL(InvoiceCostTypeRec(idx).lr_ship_type_id, 0)
							);

			InvoiceStatusRec.EXTEND;
			v_rec_count := v_rec_count + 1;
			InvoiceStatusRec(v_rec_count).lr_inv_id	 		:=	InvoiceCostTypeRec(idx).lr_inv_id;
			InvoiceStatusRec(v_rec_count).lr_invoice_no	 	:=	InvoiceCostTypeRec(idx).lr_invoice_no;
			InvoiceStatusRec(v_rec_count).lr_invoice_status :=	pkg_common_util.v_cn_auto_requested_status;
			InvoiceStatusRec(v_rec_count).lr_invoice_notes	:=	v_edi_code || ' - cost type invoiced on wrong charge level';
		END LOOP;
	EXCEPTION WHEN OTHERS THEN
		DBMS_OUTPUT.PUT_LINE('Exception in scenario-4-Air/Truck');
		NULL;
	END;
	/* Scenario-4-Air/Truck ends */
	-----------------------------------------------------------------------------------------------------------

	/*  Scenario-19 starts*/
	/*  invoiced rate not found in FIP b/c rate field empty */
	BEGIN
		EXECUTE IMMEDIATE 'SELECT INV.INV_ID, INV.INVOICE_NO, cont.COST_TYPE_ID, NULL, inv.SHIPTYPE_ID, NULL, NULL, NULL, NULL, CONT.RATES_ID, NULL, NULL
							FROM T_INB_INVOICE INV, T_INB_INV_CONT_LINE_ITEM CONT
							WHERE INV.INV_ID = CONT.INV_ID
							AND INV.ACTIVE_STATUS = :1 AND INV.INV_VERSION = :2 AND CONT.ACTIVE_STATUS = :3 AND CONT.INV_VERSION = :4
							AND CONT.CALCULATED_COST IS NULL AND CONT.RATES_ID IS NOT NULL
							AND INV.JOB_ID = :5 AND inv.INV_CREDIT_NOTE_INDICATOR = :6
							AND INV.STATUS = :7
							AND inv.INVOICE_FILE_PATH IS NOT NULL
							AND inv.INVOICE_FILE_NAME IS NOT NULL
							UNION
							SELECT INV.INV_ID, INV.INVOICE_NO, BL.COST_TYPE_ID, NULL, inv.SHIPTYPE_ID, NULL, NULL, NULL, NULL, BL.RATES_ID, NULL, NULL
							FROM T_INB_INVOICE INV, T_INB_INV_BL_LINE_ITEM BL
							WHERE INV.INV_ID = BL.INV_ID
							AND INV.ACTIVE_STATUS = :8 AND INV.INV_VERSION = :9 AND BL.ACTIVE_STATUS = :10 AND BL.INV_VERSION = :11
							AND BL.CALCULATED_COST IS NULL AND BL.RATES_ID IS NOT NULL
							AND INV.JOB_ID = :12 AND inv.INV_CREDIT_NOTE_INDICATOR = :13
							AND INV.STATUS = :14
							AND inv.INVOICE_FILE_PATH IS NOT NULL
							AND inv.INVOICE_FILE_NAME IS NOT NULL
							UNION
							SELECT INV.INV_ID, INV.INVOICE_NO, SO.COST_TYPE_ID, NULL, inv.SHIPTYPE_ID, NULL, NULL, NULL, NULL, SO.RATES_ID, NULL, NULL
							FROM T_INB_INVOICE INV, T_INB_INV_SO_LINE_ITEM SO
							WHERE INV.INV_ID = SO.INV_ID
							AND INV.ACTIVE_STATUS = :15 AND INV.INV_VERSION = :16 AND SO.ACTIVE_STATUS = :17 AND SO.INV_VERSION = :18
							AND SO.CALCULATED_COST IS NULL AND SO.RATES_ID IS NOT NULL
							AND INV.JOB_ID = :19 AND inv.INV_CREDIT_NOTE_INDICATOR = :20
							AND INV.STATUS = :21
							AND inv.INVOICE_FILE_PATH IS NOT NULL
							AND inv.INVOICE_FILE_NAME IS NOT NULL'
		BULK COLLECT INTO InvoiceCostTypeRec
		USING pkg_common_util.v_y_status, pkg_common_util.v_inb_inv_version_def, pkg_common_util.v_y_status, pkg_common_util.v_inb_inv_version_def, p_job_id, pkg_common_util.v_inv_indicator, v_status_for_validation,
			  pkg_common_util.v_y_status, pkg_common_util.v_inb_inv_version_def, pkg_common_util.v_y_status, pkg_common_util.v_inb_inv_version_def, p_job_id, pkg_common_util.v_inv_indicator, v_status_for_validation,
			  pkg_common_util.v_y_status, pkg_common_util.v_inb_inv_version_def, pkg_common_util.v_y_status, pkg_common_util.v_inb_inv_version_def, p_job_id, pkg_common_util.v_inv_indicator, v_status_for_validation;

		FOR idx in 1 .. InvoiceCostTypeRec.COUNT LOOP
			SELECT COUNT(1) INTO v_count
			FROM T_INB_RATES_DETAILS rd
			WHERE RATES_ID = InvoiceCostTypeRec(idx).lr_rates_id AND UNIT_RATE IS NULL;

			IF v_count > 0 THEN

				v_edi_code := fn_get_edi_cost_code
								(
									p_cost_type_id		=> InvoiceCostTypeRec(idx).lr_cost_type_id,
									p_shiptype_id			=> NVL(InvoiceCostTypeRec(idx).lr_ship_type_id,0)
								);

				InvoiceStatusRec.EXTEND;
				v_rec_count := v_rec_count + 1;
				InvoiceStatusRec(v_rec_count).lr_inv_id	 		:=	InvoiceCostTypeRec(idx).lr_inv_id;
				InvoiceStatusRec(v_rec_count).lr_invoice_no	 	:=	InvoiceCostTypeRec(idx).lr_invoice_no;
				InvoiceStatusRec(v_rec_count).lr_invoice_status :=	pkg_common_util.v_disputed_internal;
				InvoiceStatusRec(v_rec_count).lr_error_status 	:=	pkg_common_util.v_y_status;
				InvoiceStatusRec(v_rec_count).lr_error_message 	:=	v_edi_code || ' - rate field empty';
				InvoiceStatusRec(v_rec_count).lr_market_user_grp_id :=	108;
			END IF;

		END LOOP;
	EXCEPTION WHEN OTHERS THEN
		DBMS_OUTPUT.PUT_LINE('Exception in scenario-19  ' || SQLERRM);
		NULL;
	END;
	/*  Scenario-19 ends*/
	-----------------------------------------------------------------------------------------------------------
	/*Scenario-20 starts*/
	/*invoiced rate not found for validity period in FIP*/
	--CR 137
    --PRB0054816 --Include Container/BL/SO number in validation notes
	BEGIN
		FOR idx in (SELECT inv.INV_ID, inv.INVOICE_NO, cont.COST_TYPE_ID,inv.SHIPTYPE_ID, inv.shipment_date, cont.CONTAINER_NO, NULL AS BL_NO, NULL AS SO_NO
							from T_INB_INVOICE inv, T_INB_INV_CONT_LINE_ITEM cont
							where inv.INV_ID = cont.INV_ID and inv.ACTIVE_STATUS = pkg_common_util.v_y_status and cont.ACTIVE_STATUS = pkg_common_util.v_y_status
							and inv.INV_VERSION = pkg_common_util.v_inb_inv_version_def and cont.INV_VERSION = pkg_common_util.v_inb_inv_version_def
							and inv.JOB_ID = p_job_id
							and cont.ERROR_MESSAGE LIKE '%'||v_validity_period_msg||'%'
							and cont.ERROR_MESSAGE IS NOT NULL
							AND inv.INV_CREDIT_NOTE_INDICATOR = pkg_common_util.v_inv_indicator
							AND inv.STATUS = v_status_for_validation
							AND inv.INVOICE_FILE_PATH IS NOT NULL
							AND inv.INVOICE_FILE_NAME IS NOT NULL
							UNION ALL
							SELECT inv.INV_ID, inv.INVOICE_NO, cont.COST_TYPE_ID, inv.SHIPTYPE_ID, inv.shipment_date, NULL AS CONTAINER_NO,cont.BL_NO, NULL AS SO_NO
							from T_INB_INVOICE inv, T_INB_INV_BL_LINE_ITEM cont
							where inv.INV_ID = cont.INV_ID and inv.ACTIVE_STATUS = pkg_common_util.v_y_status and cont.ACTIVE_STATUS = pkg_common_util.v_y_status
							and inv.INV_VERSION = pkg_common_util.v_inb_inv_version_def and cont.INV_VERSION = pkg_common_util.v_inb_inv_version_def
							and inv.JOB_ID = p_job_id
							and cont.ERROR_MESSAGE LIKE '%'||v_validity_period_msg||'%'
							and cont.ERROR_MESSAGE IS NOT NULL
							AND inv.INV_CREDIT_NOTE_INDICATOR = pkg_common_util.v_inv_indicator
							AND inv.STATUS = v_status_for_validation
							AND inv.INVOICE_FILE_PATH IS NOT NULL
							AND inv.INVOICE_FILE_NAME IS NOT NULL
							UNION ALL
							SELECT inv.INV_ID, inv.INVOICE_NO, cont.COST_TYPE_ID, inv.SHIPTYPE_ID, inv.shipment_date, NULL AS CONTAINER_NO, NULL AS BL_NO, cont.SO_NO
							from T_INB_INVOICE inv, T_INB_INV_SO_LINE_ITEM cont
							where inv.INV_ID = cont.INV_ID and inv.ACTIVE_STATUS = pkg_common_util.v_y_status and cont.ACTIVE_STATUS = pkg_common_util.v_y_status
							and inv.INV_VERSION = pkg_common_util.v_inb_inv_version_def and cont.INV_VERSION = pkg_common_util.v_inb_inv_version_def
							and inv.JOB_ID = p_job_id
							and cont.ERROR_MESSAGE LIKE '%'||v_validity_period_msg||'%'
							and cont.ERROR_MESSAGE IS NOT NULL
							AND inv.INV_CREDIT_NOTE_INDICATOR = pkg_common_util.v_inv_indicator
							AND inv.STATUS = v_status_for_validation
							AND inv.INVOICE_FILE_PATH IS NOT NULL
							AND inv.INVOICE_FILE_NAME IS NOT NULL
			)LOOP
			lv_is_exp_cost:=NULL;
			v_edi_code := fn_get_edi_cost_code
						(
							p_cost_type_id		=> idx.COST_TYPE_ID,
							p_shiptype_id		=> NVL(idx.SHIPTYPE_ID,0)
						);


			BEGIN
				SELECT 1 INTO lv_is_exp_cost
				FROM t_costtype cc,T_SHIPTYPE_COSTTYPE_MAPPING cshp,t_shiptype ship
				WHERE cc.cost_type_code=cshp.cost_type_code
					  AND cshp.shiptype_code=ship.shiptype_code
					  AND cshp.is_exp_or_no_cal_costtype='Y'
					  AND ship.shiptype_id = NVL(idx.SHIPTYPE_ID,11)
					  AND cc.cost_type_id   = idx.COST_TYPE_ID
					  AND idx.shipment_date BETWEEN cshp.shpt_date_valid_from and cshp.shpt_date_valid_to
					  AND ROWNUM=1 ;

			EXCEPTION
				WHEN OTHERS THEN
					NULL;
			END;

            IF INSTR(','||lv_costtype_dspt_intrnl||',' , ','||v_edi_code|| ',')>0
            THEN
			InvoiceStatusRec.EXTEND;
			v_rec_count := v_rec_count + 1;
			InvoiceStatusRec(v_rec_count).lr_inv_id	 		:=	idx.INV_ID;
			InvoiceStatusRec(v_rec_count).lr_invoice_no	 	:=	idx.invoice_no;
			InvoiceStatusRec(v_rec_count).lr_invoice_status :=	CASE WHEN  lv_is_exp_cost=1 THEN -2
                                                                     ELSE pkg_common_util.v_disputed_internal END; --RFC 150
			InvoiceStatusRec(v_rec_count).lr_error_status 	:=	pkg_common_util.v_y_status;
			InvoiceStatusRec(v_rec_count).lr_error_message 	:=	v_edi_code || ' - rate not found for validity period for ' ||
																CASE WHEN idx.CONTAINER_NO IS NOT NULL THEN 'Container: ' || idx.CONTAINER_NO
																	 WHEN idx.BL_NO IS NOT NULL THEN 'BL: ' || idx.BL_NO
																	 WHEN idx.SO_NO IS NOT NULL THEN 'SO: ' || idx.SO_NO
																	 END;
			InvoiceStatusRec(v_rec_count).lr_market_user_grp_id	 :=	108;

            ELSE
            InvoiceStatusRec.EXTEND;
			v_rec_count := v_rec_count + 1;
			InvoiceStatusRec(v_rec_count).lr_inv_id	 		:=	idx.INV_ID;
			InvoiceStatusRec(v_rec_count).lr_invoice_no	 	:=	idx.invoice_no;
			InvoiceStatusRec(v_rec_count).lr_invoice_status :=	pkg_common_util.v_cn_auto_requested_status;
			InvoiceStatusRec(v_rec_count).lr_invoice_notes	:=	v_edi_code || ' - rate not found for validity period for ' ||
																CASE WHEN idx.CONTAINER_NO IS NOT NULL THEN 'Container: ' || idx.CONTAINER_NO
																	 WHEN idx.BL_NO IS NOT NULL THEN 'BL: ' || idx.BL_NO
																	 WHEN idx.SO_NO IS NOT NULL THEN 'SO: ' || idx.SO_NO
																	 END;

            END IF;

		END LOOP;
	EXCEPTION WHEN OTHERS THEN
     dbms_output.put_line('Error :'||dbms_utility.format_error_backtrace||sqlerrm);
	END;
	/*Scenario-20 ends*/
	-----------------------------------------------------------------------------------------------------------
	/* Scenario-16-Ocean starts */
	/* wrong invoice currency from carrier */
	BEGIN
		EXECUTE IMMEDIATE 'SELECT DISTINCT INV.INV_ID, INV.INVOICE_NO, NULL, NULL, NULL, NULL, NULL, NULL, INV.CURRENCY_ID, NULL , NULL, NULL
							FROM T_INB_INVOICE INV, T_INB_INV_CONT_LINE_ITEM CONT
							WHERE INV.INV_ID = CONT.INV_ID
							AND INV.ACTIVE_STATUS = :1 AND INV.INV_VERSION = :2 AND CONT.ACTIVE_STATUS = :3 AND CONT.INV_VERSION = :4
							AND CONT.CALCULATED_COST IS NULL AND CONT.RATES_ID IS NOT NULL
							AND INV.SHIP_MODE_ID = :5 AND INV.INV_CREDIT_NOTE_INDICATOR = :6
							AND INV.JOB_ID = :7
							AND EXISTS (SELECT 1 FROM T_INB_RATES_DETAILS rd WHERE rd.RATES_ID = cont.RATES_ID and rd.CURRENCY_ID <> INV.CURRENCY_ID )
							AND inv.STATUS = :8
							AND inv.INVOICE_FILE_PATH IS NOT NULL
							AND inv.INVOICE_FILE_NAME IS NOT NULL
							UNION
							SELECT DISTINCT INV.INV_ID, INV.INVOICE_NO, NULL, NULL, NULL, NULL, NULL, NULL, INV.CURRENCY_ID, NULL , NULL, NULL
							FROM T_INB_INVOICE INV, T_INB_INV_BL_LINE_ITEM BL
							WHERE INV.INV_ID = BL.INV_ID
							AND INV.ACTIVE_STATUS = :9 AND INV.INV_VERSION = :10 AND BL.ACTIVE_STATUS = :11 AND BL.INV_VERSION = :12
							AND BL.CALCULATED_COST IS NULL AND BL.RATES_ID IS NOT NULL
							AND INV.SHIP_MODE_ID = :13 AND INV.INV_CREDIT_NOTE_INDICATOR = :14
							AND INV.JOB_ID = :15
							AND EXISTS (SELECT 1 FROM T_INB_RATES_DETAILS rd WHERE rd.RATES_ID = BL.RATES_ID and rd.CURRENCY_ID <> INV.CURRENCY_ID )
							AND inv.STATUS = :16
							AND inv.INVOICE_FILE_PATH IS NOT NULL
							AND inv.INVOICE_FILE_NAME IS NOT NULL'
		BULK COLLECT INTO InvoiceCostTypeRec
		USING 	pkg_common_util.v_y_status, pkg_common_util.v_inb_inv_version_def, pkg_common_util.v_y_status, pkg_common_util.v_inb_inv_version_def,
		pkg_common_util.v_ocean_shipmode_1, pkg_common_util.v_inv_indicator, p_job_id, v_status_for_validation,
				pkg_common_util.v_y_status, pkg_common_util.v_inb_inv_version_def, pkg_common_util.v_y_status, pkg_common_util.v_inb_inv_version_def,
		pkg_common_util.v_ocean_shipmode_1, pkg_common_util.v_inv_indicator, p_job_id, v_status_for_validation;

		FOR idx in 1 .. InvoiceCostTypeRec.COUNT LOOP
				SELECT CURRENCY INTO v_currency_code
				FROM T_CURRENCY c WHERE CURRENCY_ID = InvoiceCostTypeRec(idx).lr_currency_id;

				InvoiceStatusRec.EXTEND;
				v_rec_count := v_rec_count + 1;
				InvoiceStatusRec(v_rec_count).lr_inv_id	 		:=	InvoiceCostTypeRec(idx).lr_inv_id;
				InvoiceStatusRec(v_rec_count).lr_invoice_no	 	:=	InvoiceCostTypeRec(idx).lr_invoice_no;
				InvoiceStatusRec(v_rec_count).lr_invoice_status :=	pkg_common_util.v_cn_auto_requested_status;
				InvoiceStatusRec(v_rec_count).lr_invoice_notes	:=	v_currency_code || ' - currency invalid';

		END LOOP;
	EXCEPTION WHEN OTHERS THEN
		DBMS_OUTPUT.PUT_LINE('Exception in scenario-16-Ocean');
		NULL;
	END;

	/* Scenario-16-Ocean ends */
	-----------------------------------------------------------------------------------------------------------

	/*Scenario-16-Air/Truck starts */
	/* wrong invoice currency from carrier */

	BEGIN
		EXECUTE IMMEDIATE 'SELECT DISTINCT INV.INV_ID, INV.INVOICE_NO, NULL, NULL, NULL, NULL, NULL, NULL, INV.CURRENCY_ID, NULL , NULL, NULL
							FROM T_INB_INVOICE INV, T_INB_INV_BL_LINE_ITEM BL
							WHERE INV.INV_ID = BL.INV_ID
							AND INV.ACTIVE_STATUS = :1 AND INV.INV_VERSION = :2 AND BL.ACTIVE_STATUS = :3 AND BL.INV_VERSION = :4
							AND BL.CALCULATED_COST IS NULL AND BL.RATES_ID IS NULL
							AND BL.ERROR_MESSAGE LIKE :5
							AND INV.SHIP_MODE_ID IN (:6,:7) AND INV.INV_CREDIT_NOTE_INDICATOR = :8
							AND INV.JOB_ID = :9
							AND INV.STATUS = :10
							AND inv.INVOICE_FILE_PATH IS NOT NULL
							AND inv.INVOICE_FILE_NAME IS NOT NULL
							UNION ALL
							SELECT DISTINCT INV.INV_ID, INV.INVOICE_NO, NULL, NULL, NULL, NULL, NULL, NULL, INV.CURRENCY_ID, NULL , NULL, NULL
							FROM T_INB_INVOICE INV, T_INB_INV_SO_LINE_ITEM SO
							WHERE INV.INV_ID = SO.INV_ID
							AND INV.ACTIVE_STATUS = :11 AND INV.INV_VERSION = :12 AND SO.ACTIVE_STATUS = :13 AND SO.INV_VERSION = :14
							AND SO.CALCULATED_COST IS NULL AND SO.RATES_ID IS NULL
							AND SO.ERROR_MESSAGE LIKE :15
							AND INV.SHIP_MODE_ID IN (:16,:17) AND INV.INV_CREDIT_NOTE_INDICATOR = :18
							AND INV.JOB_ID = :19
							AND INV.STATUS = :20
							AND inv.INVOICE_FILE_PATH IS NOT NULL
							AND inv.INVOICE_FILE_NAME IS NOT NULL'
		BULK COLLECT INTO InvoiceCostTypeRec
		USING 	pkg_common_util.v_y_status, pkg_common_util.v_inb_inv_version_def, pkg_common_util.v_y_status, pkg_common_util.v_inb_inv_version_def,
				'%'||v_currency_mismatch_msg||'%', pkg_common_util.v_truck_shipmode_2, pkg_common_util.v_air_shipmode_3,
				pkg_common_util.v_inv_indicator, p_job_id, v_status_for_validation,
				pkg_common_util.v_y_status, pkg_common_util.v_inb_inv_version_def, pkg_common_util.v_y_status, pkg_common_util.v_inb_inv_version_def,
				'%'||v_currency_mismatch_msg||'%', pkg_common_util.v_truck_shipmode_2, pkg_common_util.v_air_shipmode_3,
				pkg_common_util.v_inv_indicator, p_job_id, v_status_for_validation;

		FOR idx in 1 .. InvoiceCostTypeRec.COUNT LOOP
				SELECT CURRENCY INTO v_currency_code
				FROM T_CURRENCY c WHERE CURRENCY_ID = InvoiceCostTypeRec(idx).lr_currency_id;

				InvoiceStatusRec.EXTEND;
				v_rec_count := v_rec_count + 1;
				InvoiceStatusRec(v_rec_count).lr_inv_id	 		:=	InvoiceCostTypeRec(idx).lr_inv_id;
				InvoiceStatusRec(v_rec_count).lr_invoice_no	 	:=	InvoiceCostTypeRec(idx).lr_invoice_no;
				InvoiceStatusRec(v_rec_count).lr_invoice_status :=	pkg_common_util.v_cn_auto_requested_status;
				InvoiceStatusRec(v_rec_count).lr_invoice_notes	:=	v_currency_code || ' - currency invalid';
		END LOOP;
	EXCEPTION WHEN OTHERS THEN
		DBMS_OUTPUT.PUT_LINE('Exception in scenario-16-Air/Truck');
		NULL;
	END;

	/*Scenario-16-Air/Truck ends*/
	-----------------------------------------------------------------------------------------------------------

	/* Scenario-18 starts*/
	/* invoiced rate not matching with FIP master data */
	BEGIN
		FOR idx IN (
			SELECT inv.inv_id, inv.invoice_no, inv.shiptype_id, inv.currency_id, inv.carrier_id, lines.invoiced_cost, lines.calculated_cost, lines.cost_type_id
			FROM   t_inb_invoice inv,
			(
				SELECT inv_id,invoiced_cost,calculated_cost,cost_type_id
				FROM  t_inb_inv_cont_line_item
				WHERE inv_version= pkg_common_util.v_inb_inv_version_def AND calculated_cost IS NOT NULL
					  AND invoiced_cost <> calculated_cost
					  AND active_status=pkg_common_util.v_y_status
					  AND job_id=p_job_id
				UNION ALL
				SELECT inv_id,invoiced_cost,calculated_cost,cost_type_id
				FROM  t_inb_inv_BL_line_item
				WHERE inv_version= pkg_common_util.v_inb_inv_version_def AND calculated_cost IS NOT NULL
					  AND invoiced_cost <> calculated_cost
					  AND active_status=pkg_common_util.v_y_status
					  AND job_id=p_job_id
				UNION ALL
				SELECT inv_id,invoiced_cost,calculated_cost,cost_type_id
				FROM  t_inb_inv_so_line_item
				WHERE inv_version= pkg_common_util.v_inb_inv_version_def AND calculated_cost IS NOT NULL
					  AND invoiced_cost <> calculated_cost
					  AND active_status=pkg_common_util.v_y_status
					AND job_id=p_job_id
			) lines
			WHERE inv.inv_id=lines.inv_id
				   AND inv.inv_credit_note_indicator= pkg_common_util.v_inv_indicator
				   AND inv.job_id=p_job_id
				   AND inv.active_status=pkg_common_util.v_y_status
				   AND inv.inv_version= pkg_common_util.v_inb_inv_version_def
				   AND inv.status = v_status_for_validation
				   AND inv.invoice_file_path IS NOT NULL
				   AND inv.invoice_file_name IS NOT NULL
				   AND EXISTS (
							SELECT 1
							FROM t_costtype cc,T_SHIPTYPE_COSTTYPE_MAPPING cshp,t_shiptype ship
							WHERE cc.cost_type_code=cshp.cost_type_code
								  AND cshp.shiptype_code=ship.shiptype_code
								  AND cshp.is_exp_or_no_cal_costtype IS NULL
								  AND lines.cost_type_id = cc.cost_type_id
								  AND NVL(inv.shiptype_id,11) = ship.shiptype_id
								  AND inv.shipment_date BETWEEN cshp.shpt_date_valid_from and cshp.shpt_date_valid_to
						)
					AND NOT (inv.carrier_id = 25 and inv.shiptype_id = 6)  --RFC-151 MAEU, FCL - Line item level deviation check already happened in cost calculation
		)
		LOOP
			BEGIN
				v_tolerance_value := NULL;
				v_tolerance_status := NULL;
				v_edi_code := NULL;

				v_tolerance_status := fn_tolerance_check
										(
											pi_actual_inv_cost		=> idx.invoiced_cost,
											pi_calculated_inv_cost	=> idx.calculated_cost,
											pi_shiptype_id			=> NVL(idx.shiptype_id, pkg_common_util.v_not_applicable_shiptype),
											pi_carrier_id			=> idx.carrier_id,
											pi_currency_id			=> idx.currency_id,
											po_tolerance_val		=> v_tolerance_value
										);

				IF v_tolerance_status != 0 THEN
					v_edi_code := fn_get_edi_cost_code
									(
										p_cost_type_id		=> idx.cost_type_id,
										p_shiptype_id		=> NVL(idx.shiptype_id,0)
									);

					InvoiceStatusRec.EXTEND;
					v_rec_count := v_rec_count + 1;
					InvoiceStatusRec(v_rec_count).lr_inv_id	 		:=	idx.inv_id;
					InvoiceStatusRec(v_rec_count).lr_invoice_no	 	:=	idx.invoice_no;
					InvoiceStatusRec(v_rec_count).lr_invoice_status :=	pkg_common_util.v_cn_auto_requested_status;
					InvoiceStatusRec(v_rec_count).lr_invoice_notes	:=	v_edi_code || ' - rate not matching contract';
				END IF;
			EXCEPTION WHEN OTHERS THEN
				NULL;
			END;
		END LOOP;
	EXCEPTION WHEN OTHERS THEN
		DBMS_OUTPUT.PUT_LINE('Exception in scenario-18');
		NULL;
	END;
	/*Scenario-18 ends*/
	-----------------------------------------------------------------------------------------------------------

	---CR115
	BEGIN
		For idx IN (
					SELECT inv_id,invoice_no FROM t_inb_invoice inv
					WHERE active_status = pkg_common_util.v_y_status
						  AND inv_version = pkg_common_util.v_inb_inv_version_def
						  AND job_id = p_job_id
						  AND status = v_status_for_validation
						  AND inv.inv_credit_note_indicator= pkg_common_util.v_inv_indicator
						  AND (validation_notes LIKE '%Invalid VAT Taxcode%' OR validation_notes LIKE '%VAT Code <%' OR validation_notes LIKE '%VAT percentage mismatch:%'
							   OR validation_notes LIKE '%Calculate VAT Percentage%'
							   OR validation_notes LIKE '%Deviation in Total Cost%'
							   OR validation_notes LIKE '%Deviation in net Amount with Tax%')
					)
		LOOP
			BEGIN
				InvoiceStatusRec.EXTEND;
				v_rec_count := v_rec_count + 1;
				InvoiceStatusRec(v_rec_count).lr_inv_id	 		:=	idx.inv_id;
				InvoiceStatusRec(v_rec_count).lr_invoice_no	 	:=	idx.invoice_no;
				InvoiceStatusRec(v_rec_count).lr_invoice_status :=	pkg_common_util.v_cn_auto_requested_status;
				InvoiceStatusRec(v_rec_count).lr_invoice_notes	:=	NULL;
			EXCEPTION
				WHEN OTHERS THEN
					NULL;
			END;
		END LOOP;
	EXCEPTION
		WHEN OTHERS THEN
			pkg_common_util.pr_error_log
			(
				p_event_id        => lv_event_id,
				p_error_type      => pkg_common_util.v_technical_error,
				p_error_process   => pkg_common_util.v_inb_inv_verf_error_process,
				p_log_level       => pkg_common_util.v_error_5,
				p_log_message     => 'Error Message at CR115 block:'||substr(sqlerrm,1,1000),
				p_created_by      => gv_proc_name||'.'||lv_proc_name
			);
	END;
	-----------------------------------------------------------------------------------------------------------

	--PRB0047802
	--Rate exists but calculation was not happended invoices are marked as Disputed internal.....
    --Status CN Auto requested and Lane not contracted error message update when rate is not found for the container type
	BEGIN
		For idx IN (
					SELECT inv.inv_id,inv.invoice_no, inv.shiptype_id, line_item.rates_id, line_item.bl_no, line_item.container_no, line_item.so_no, line_item.rate_qualifier, line_item.cost_type_id
					FROM t_inb_invoice inv,
                    (select inv_id,invoice_no,rates_id, bl_no, null container_no,null so_no,rate_qualifier, cost_type_id from t_inb_inv_bl_line_item bl
                      where  bl.rates_id IS NOT NULL AND bl.calculated_cost IS NULL
                      union
                      select inv_id,invoice_no,rates_id,null, container_no, null,rate_qualifier, cost_type_id from t_inb_inv_cont_line_item cont
                      where  cont.rates_id IS NOT NULL AND cont.calculated_cost IS null
                      union
                      select inv_id,invoice_no,rates_id, null, null, so_no,rate_qualifier, cost_type_id from t_inb_inv_so_line_item so
                      where  so.rates_id IS NOT NULL AND so.calculated_cost IS NULL) line_item
					WHERE inv.inv_id = line_item.inv_id
                          AND inv.active_status = pkg_common_util.v_y_status
						  AND inv.inv_version = pkg_common_util.v_inb_inv_version_def
						  AND job_id = p_job_id
						  AND inv.status = v_status_for_validation
						  AND inv.inv_credit_note_indicator= pkg_common_util.v_inv_indicator
					)
		LOOP
			BEGIN
            
            /*    For j IN (
                        SELECT inv.inv_id,inv.invoice_no, inv.shiptype_id, line_item.rates_id, line_item.bl_no, line_item.container_no, line_item.so_no, line_item.rate_qualifier, line_item.cost_type_id
                        FROM t_inb_invoice inv,
                        (select inv_id,invoice_no,rates_id, bl_no, null container_no,null so_no,rate_qualifier, cost_type_id from t_inb_inv_bl_line_item bl
                          union
                          select inv_id,invoice_no,rates_id,null, container_no, null,rate_qualifier, cost_type_id from t_inb_inv_cont_line_item cont
                          union
                          select inv_id,invoice_no,rates_id, null, null, so_no,rate_qualifier, cost_type_id from t_inb_inv_so_line_item so) line_item
                        WHERE inv.inv_id = line_item.inv_id
                              AND inv.active_status = pkg_common_util.v_y_status
                              AND inv.inv_version = pkg_common_util.v_inb_inv_version_def
                              AND job_id = p_job_id
                              AND inv.status = v_status_for_validation
                              AND inv.inv_credit_note_indicator= pkg_common_util.v_inv_indicator
                        )
                LOOP
                    
                        DBMS_OUTPUT.PUT_LINE('INV ID : '||j.inv_id||', cost_type_id : '||j.cost_type_id);
            
                END LOOP;   */
            
            
             v_pol_port_code :=NULL;
             v_pod_port_code :=NULL;
             v_fd_port_code :=NULL;

             v_edi_code := fn_get_edi_cost_code(
								p_cost_type_id		=> idx.COST_TYPE_ID,
								p_shiptype_id		=> NVL(idx.SHIPTYPE_ID,0)
						  );
            BEGIN
				SELECT l.LOCATION_CODE INTO v_pol_port_code
				FROM T_LOCATION_CODE l, T_INB_INVOICE inv
				WHERE l.LOCATION_ID = inv.ORIGIN_PORT_ID
				AND inv.INV_ID = idx.INV_ID;
			EXCEPTION WHEN OTHERS THEN
				NULL;
			END;

			BEGIN
				SELECT l.LOCATION_CODE INTO v_pod_port_code
				FROM T_LOCATION_CODE l, T_INB_INVOICE inv
				WHERE l.LOCATION_ID = inv.DEST_PORT_ID
				AND inv.INV_ID = idx.INV_ID;
			EXCEPTION WHEN OTHERS THEN
				NULL;
			END;

			BEGIN
				SELECT l.LOCATION_CODE INTO v_fd_port_code
				FROM T_LOCATION_CODE l, T_INB_INVOICE inv
				WHERE l.LOCATION_ID = inv.FINAL_DEST_CITY_ID
				AND inv.INV_ID = idx.INV_ID;
			EXCEPTION WHEN OTHERS THEN
				NULL;
			END;

            v_lane_ports_string := '(' || v_pol_port_code || '-' || v_pod_port_code || '-' || v_fd_port_code
									|| CASE WHEN v_dest_country IS NOT NULL THEN '-'||v_dest_country END|| ')';

            IF NVL(idx.rate_qualifier,-1) ='PerContainer'
            THEN
               inv_container_type :=NULL;
               rate_container_type :=NULL;

               SELECT 	DISTINCT conttype_for_rate_calc INTO 	inv_container_type
						FROM 	t_inb_inv_container inv_cont,
								t_container cont
						WHERE    inv_cont.container_no=idx.container_no
								AND inv_cont.container_type_id = cont.container_id
								AND inv_cont.inv_id = idx.inv_id;

               SELECT  LISTAGG(container_type, ',') WITHIN GROUP (ORDER BY container_type)  INTO rate_container_type
                       FROM t_inb_rates_details
                       WHERE rates_id=idx.rates_id;

               IF  INSTR(','||rate_container_type||',',','||inv_container_type||',') =0
                 THEN
                    InvoiceStatusRec.EXTEND;
                    v_rec_count := v_rec_count + 1;
                    InvoiceStatusRec(v_rec_count).lr_inv_id	 		:=	idx.inv_id;
                    InvoiceStatusRec(v_rec_count).lr_invoice_no	 	:=	idx.invoice_no;
                    InvoiceStatusRec(v_rec_count).lr_invoice_status :=	pkg_common_util.v_cn_auto_requested_status;
                    InvoiceStatusRec(v_rec_count).lr_error_status   :=	pkg_common_util.v_y_status;
                    InvoiceStatusRec(v_rec_count).lr_invoice_notes	:= v_edi_code || ' - lane not contracted for container '||inv_container_type||' ' || v_lane_ports_string;
              END IF;

             ELSE

                IF idx.shiptype_id in (6,7,8)
                  THEN  v_det_err_msg := PKG_CHECK_NO_CC.pr_ocean(idx.inv_id, idx.shiptype_id);
                ELSIF idx.shiptype_id in (9,10,11)
                  THEN  v_det_err_msg := PKG_CHECK_NO_CC.pr_air_truck(idx.inv_id, idx.shiptype_id);
                END IF;
                
                DBMS_OUTPUT.PUT_LINE('idx.rates_id : '||idx.rates_id||', idx.container_no : '||idx.container_no||', idx.cost_type_id : '||idx.cost_type_id);
                DBMS_OUTPUT.PUT_LINE('lANE nOT Contracted Case');
				InvoiceStatusRec.EXTEND;
				v_rec_count := v_rec_count + 1;
				InvoiceStatusRec(v_rec_count).lr_inv_id	 		:=	idx.inv_id;
				InvoiceStatusRec(v_rec_count).lr_invoice_no	 	:=	idx.invoice_no;
				InvoiceStatusRec(v_rec_count).lr_invoice_status :=  case when idx.cost_type_id = 299 AND gv_origin_storage_check = 0 THEN pkg_common_util.v_assigned_status
                                                                        ELSE pkg_common_util.v_disputed_internal END;
				InvoiceStatusRec(v_rec_count).lr_error_status   :=	pkg_common_util.v_y_status;
				InvoiceStatusRec(v_rec_count).lr_error_message	:=	gv_rates_exists_cal_missed||v_det_err_msg;
            END IF;

			EXCEPTION
				WHEN OTHERS THEN
					NULL;
			END;
		END LOOP;
	EXCEPTION
		WHEN OTHERS THEN
			pkg_common_util.pr_error_log
			(
				p_event_id        => lv_event_id,
				p_error_type      => pkg_common_util.v_technical_error,
				p_error_process   => pkg_common_util.v_inb_inv_verf_error_process,
				p_log_level       => pkg_common_util.v_error_5,
				p_log_message     => 'Error Message at Rates exist but calculation not happended block:'||substr(sqlerrm,1,1000),
				p_created_by      => gv_proc_name||'.'||lv_proc_name
			);
	END;

	-----------------------------------------------------------------------------------------------------------
	/* RFC-151 for Maersk Line - FCL invoices: Make invoices CN Auto Requested if high deviation present for line items per RFC-151 logic*/
    --PRB0054816 --Include Container/BL/SO number in validation notes
	BEGIN
		FOR idx IN (	SELECT inv.INV_ID, inv.INVOICE_NO, cont.COST_TYPE_ID,inv.SHIPTYPE_ID, cont.ERROR_MESSAGE
						from T_INB_INVOICE inv, T_INB_INV_CONT_LINE_ITEM cont
						where inv.INV_ID = cont.INV_ID
						and inv.ACTIVE_STATUS = pkg_common_util.v_y_status and cont.ACTIVE_STATUS = pkg_common_util.v_y_status
						and inv.INV_VERSION = pkg_common_util.v_inb_inv_version_def and cont.INV_VERSION = pkg_common_util.v_inb_inv_version_def
						and inv.JOB_ID = p_job_id
						and cont.ERROR_MESSAGE IS NOT NULL and cont.ERROR_MESSAGE LIKE '%'||v_already_inv_msg||'%'
						AND inv.INV_CREDIT_NOTE_INDICATOR = pkg_common_util.v_inv_indicator
						AND inv.STATUS = v_status_for_validation
						AND inv.INVOICE_FILE_PATH IS NOT NULL
						AND inv.INVOICE_FILE_NAME IS NOT NULL
						UNION ALL
						SELECT inv.INV_ID, inv.INVOICE_NO, bl.COST_TYPE_ID,inv.SHIPTYPE_ID, bl.ERROR_MESSAGE
						from T_INB_INVOICE inv, T_INB_INV_BL_LINE_ITEM bl
						where inv.INV_ID = bl.INV_ID
						and inv.ACTIVE_STATUS = pkg_common_util.v_y_status and bl.ACTIVE_STATUS = pkg_common_util.v_y_status
						and inv.INV_VERSION = pkg_common_util.v_inb_inv_version_def and bl.INV_VERSION = pkg_common_util.v_inb_inv_version_def
						and inv.JOB_ID = p_job_id
						and bl.ERROR_MESSAGE IS NOT NULL and bl.ERROR_MESSAGE LIKE '%'||v_already_inv_msg||'%'
						AND inv.INV_CREDIT_NOTE_INDICATOR = pkg_common_util.v_inv_indicator
						AND inv.STATUS = v_status_for_validation
						AND inv.INVOICE_FILE_PATH IS NOT NULL
						AND inv.INVOICE_FILE_NAME IS NOT NULL
				   ) LOOP

			v_edi_code := fn_get_edi_cost_code(
								p_cost_type_id		=> idx.COST_TYPE_ID,
								p_shiptype_id		=> NVL(idx.SHIPTYPE_ID,0)
						  );

			InvoiceStatusRec.EXTEND;
			v_rec_count := v_rec_count + 1;
			InvoiceStatusRec(v_rec_count).lr_inv_id	 		:=	idx.INV_ID;
			InvoiceStatusRec(v_rec_count).lr_invoice_no	 	:=	idx.INVOICE_NO;
			InvoiceStatusRec(v_rec_count).lr_invoice_status :=	pkg_common_util.v_cn_auto_requested_status;
            v_inv_msg_error := idx.ERROR_MESSAGE;
            v_inv_msg_error := REPLACE(v_inv_msg_error,'Already invoiced with invoices: ','');
            IF v_inv_msg_error IS NULL THEN
                InvoiceStatusRec(v_rec_count).lr_invoice_notes	:= v_edi_code || '- rate not matching contract.';
            ELSE
                InvoiceStatusRec(v_rec_count).lr_invoice_notes	:=	v_edi_code || idx.ERROR_MESSAGE;
            END IF;

		END LOOP;
	EXCEPTION WHEN OTHERS THEN
		DBMS_OUTPUT.PUT_LINE('Exception in RFC-151 scenario (Maersk Line - FCL)');
		NULL;
	END;

	/* RFC-151 for Maersk Line - FCL invoices*/
	-----------------------------------------------------------------------------------------------------------

	/* RFC-202.1 Scenario-1 : Assign to FIP Inbound group when OnCarriage invoice of the same shipment is not received yet*/
	BEGIN
	FOR idx IN (SELECT inv.INV_ID, inv.INVOICE_NO, inv.SHIPTYPE_ID, cont.COST_TYPE_ID, cont.CONTAINER_NO
				from T_INB_INVOICE inv, T_INB_INV_CONT_LINE_ITEM cont
				where inv.INV_ID = cont.INV_ID and inv.ACTIVE_STATUS = pkg_common_util.v_y_status and cont.ACTIVE_STATUS = pkg_common_util.v_y_status
				and inv.INV_VERSION = pkg_common_util.v_inb_inv_version_def and cont.INV_VERSION = pkg_common_util.v_inb_inv_version_def
				and inv.JOB_ID = p_job_id
				and cont.ERROR_MESSAGE IS NOT NULL and cont.ERROR_MESSAGE LIKE  '%'||v_oncarr_inv_not_found||'%'
				AND inv.INV_CREDIT_NOTE_INDICATOR = pkg_common_util.v_inv_indicator
				AND inv.STATUS = v_status_for_validation
				AND inv.INVOICE_FILE_PATH IS NOT NULL AND inv.INVOICE_FILE_NAME IS NOT NULL

				) LOOP

		v_edi_code := fn_get_edi_cost_code(
								p_cost_type_id		=> idx.COST_TYPE_ID,
								p_shiptype_id		=> NVL(idx.SHIPTYPE_ID,0)
						  );

		InvoiceStatusRec.EXTEND;
		v_rec_count := v_rec_count + 1;
		InvoiceStatusRec(v_rec_count).lr_inv_id	 		:=	idx.INV_ID;
		InvoiceStatusRec(v_rec_count).lr_invoice_no	 	:=	idx.INVOICE_NO;
		InvoiceStatusRec(v_rec_count).lr_invoice_status :=	pkg_common_util.v_assigned_status;
		InvoiceStatusRec(v_rec_count).lr_invoice_notes	:=	'Awaiting OnCarriage invoice of the shipment for cost calculation';
		InvoiceStatusRec(v_rec_count).lr_market_user_grp_id :=	5;

		END LOOP;
	EXCEPTION WHEN OTHERS THEN
		DBMS_OUTPUT.PUT_LINE('Exception in RFC-202.1 scenario - Assign to FIP Inbound when OnCarriage invoice is not found');
		NULL;
	END;
	/* RFC-202.1 Scenario-1 ends */

	-----------------------------------------------------------------------------------------------------------

	FOR idx in 1 .. InvoiceStatusRec.COUNT LOOP
		BEGIN
            SELECT INVOICE_STATUS into v_invoice_status_temp FROM T_INB_INVOICE where INV_ID = 	InvoiceStatusRec(idx).lr_inv_id;
            
            DBMS_OUTPUT.PUT_LINE('v_invoice_status_temp : '||v_invoice_status_temp);
            DBMS_OUTPUT.PUT_LINE('InvoiceStatusRec(idx).lr_invoice_status : '||InvoiceStatusRec(idx).lr_invoice_status);
        
			UPDATE T_INB_INVOICE
			SET INVOICE_STATUS = CASE WHEN INVOICE_STATUS = pkg_common_util.v_cn_auto_requested_status THEN INVOICE_STATUS
									  WHEN InvoiceStatusRec(idx).lr_invoice_status NOT IN (-1,-2) THEN InvoiceStatusRec(idx).lr_invoice_status
									  ELSE INVOICE_STATUS END,
				VALIDATION_NOTES =	LTRIM(VALIDATION_NOTES || ' | ' || InvoiceStatusRec(idx).lr_invoice_notes, ' | '),
                ERROR_MESSAGE = LTRIM(ERROR_MESSAGE || ' | ' || InvoiceStatusRec(idx).lr_error_message, ' | '),
				ERROR_STATUS ='Y',
				MODIFICATION_DATE = SYSDATE,
				LAST_MODIFIED_BY = lv_proc_name,
				MARKET_USER_GRP_ID = CASE WHEN InvoiceStatusRec(idx).lr_market_user_grp_id IS NOT NULL THEN InvoiceStatusRec(idx).lr_market_user_grp_id ELSE MARKET_USER_GRP_ID END,
				JOB_ID = CASE WHEN InvoiceStatusRec(idx).lr_invoice_status NOT IN (-1,-2) THEN 999 ELSE job_id END,
				STATUS = CASE WHEN InvoiceStatusRec(idx).lr_invoice_status NOT IN (-1,-2) THEN pkg_common_util.v_inb_inv_matching_completed ELSE status END
			WHERE INV_ID = 	InvoiceStatusRec(idx).lr_inv_id
			AND INVOICE_NO = InvoiceStatusRec(idx).lr_invoice_no
			AND ACTIVE_STATUS = pkg_common_util.v_y_status
			AND invoice_file_name IS NOT NULL AND invoice_file_path IS NOT NULL;
		EXCEPTION WHEN OTHERS THEN
			NULL;
		END;

	END LOOP;




	UPDATE T_INB_INVOICE
	SET MARKET_USER_GRP_ID = 108
	WHERE INVOICE_STATUS = pkg_common_util.v_disputed_internal
	AND JOB_ID = 999
	AND MARKET_USER_GRP_ID <> 108
	AND INV_VERSION = pkg_common_util.v_inb_inv_version_def
	AND ACTIVE_STATUS = pkg_common_util.v_y_status;


	COMMIT;



	FOR idx in 1 .. InvoiceStatusRec.COUNT LOOP
		BEGIN
			v_invoice_found := FALSE;

			--CR98
			FOR idx2 in 1 .. InvoiceList.COUNT LOOP
				IF InvoiceStatusRec(idx).lr_inv_id = InvoiceList(idx2).lr_inv_id THEN
					v_invoice_found := TRUE;
					EXIT;
				END IF;
			END LOOP;

			IF v_invoice_found = FALSE THEN
				InvoiceList.EXTEND;
				v_inv_rec_count := v_inv_rec_count + 1;
				InvoiceList(v_inv_rec_count).lr_invoice_no := InvoiceStatusRec(idx).lr_invoice_no;
				InvoiceList(v_inv_rec_count).lr_inv_id := InvoiceStatusRec(idx).lr_inv_id;
			END IF;

		EXCEPTION WHEN OTHERS THEN
			NULL;
		END;
	END LOOP;


	FOR idx in 1 .. InvoiceList.COUNT LOOP
		BEGIN
			EXECUTE IMMEDIATE 'SELECT INVOICE_NO, CARRIER_ID, INVOICE_STATUS, NOTES ||'' | ''|| VALIDATION_NOTES, ERROR_MESSAGE, MARKET_USER_GRP_ID
								FROM T_INB_INVOICE
								WHERE INVOICE_NO = :1 AND ACTIVE_STATUS = :2 AND INV_VERSION = :3 AND INV_ID=:4'
			BULK COLLECT INTO InvoiceNotificationRec
			USING InvoiceList(idx).lr_invoice_no, pkg_common_util.v_y_status, pkg_common_util.v_inb_inv_version_def,InvoiceList(idx).lr_inv_id;

			IF InvoiceNotificationRec(1).lr_invoice_status IN (pkg_common_util.v_cn_auto_requested_status,pkg_common_util.v_disputed_internal) THEN

				pkg_load_inbound_invoices.sp_notification_rec_insertion
				(
					pi_invoice_no				=> InvoiceNotificationRec(1).lr_invoice_no,
					pi_carrier_id				=> InvoiceNotificationRec(1).lr_carrier_id,
					pi_notification_category	=> CASE WHEN InvoiceNotificationRec(1).lr_invoice_status = pkg_common_util.v_cn_auto_requested_status
															THEN pkg_common_util.v_inb_inv_cn_auto_requested
														WHEN InvoiceNotificationRec(1).lr_invoice_status = pkg_common_util.v_disputed_internal
															THEN pkg_common_util.v_inb_inv_dispute_internal END,
					pi_notification_reason		=> CASE WHEN InvoiceNotificationRec(1).lr_invoice_status = pkg_common_util.v_cn_auto_requested_status
															THEN InvoiceNotificationRec(1).lr_notes
														WHEN InvoiceNotificationRec(1).lr_invoice_status = pkg_common_util.v_disputed_internal
															THEN InvoiceNotificationRec(1).lr_error_message END,
					pi_market_user_id			=> CASE WHEN InvoiceNotificationRec(1).lr_invoice_status = pkg_common_util.v_cn_auto_requested_status
															THEN pkg_load_inbound_invoices.fn_get_carrier_assigned_roleid(InvoiceNotificationRec(1).lr_carrier_id)
														ELSE InvoiceNotificationRec(1).lr_market_user_grp_id END
				);
			END IF;
		EXCEPTION WHEN OTHERS THEN
			NULL;
		END;
	END LOOP;

	pkg_common_util.pr_event_log
	(
		p_event_id           => lv_event_id,
		p_process_id         => lv_process_id,
		p_proc_name          => lv_proc_name,
		p_no_of_rec_proce    => InvoiceList.COUNT,
		p_status             => pkg_common_util.v_status_end,
		p_process_name       => gv_proc_name,
		p_last_modified_by   => lv_last_modified_by
	);


EXCEPTION WHEN OTHERS THEN
	DBMS_OUTPUT.PUT_LINE('Exception while invoice validation   '||SQLERRM);

	pkg_common_util.pr_error_log
	(
		p_event_id        => lv_event_id,
		p_error_type      => pkg_common_util.v_technical_error,
		p_error_process   => pkg_common_util.v_inb_inv_verf_error_process,
		p_log_level       => pkg_common_util.v_error_5,
		p_log_message     => 'Error Message:'||substr(sqlerrm,1,1000),
		p_created_by      => gv_proc_name||'.'||lv_proc_name
	);
	NULL;


END pr_invoice_validation;


FUNCTION fn_get_edi_cost_code
(
	p_cost_type_id		IN	NUMBER,
	p_shiptype_id		IN	NUMBER
)RETURN VARCHAR2
IS
lv_edi_code		VARCHAR2(50);
BEGIN
	IF p_cost_type_id = 14 THEN
		lv_edi_code := '1013';
	ELSIF p_cost_type_id = 20 AND p_shiptype_id = 6 THEN
		lv_edi_code := '1016,1017,1018,1019';
	ELSIF p_cost_type_id = 20 AND p_shiptype_id = 7 THEN
		lv_edi_code := '1025';
	ELSE
		SELECT NVL(cm.EDI_COST_CODE,CST.COST_TYPE_DESC) INTO lv_edi_code
		FROM T_COSTTYPE cst, T_COSTCODE_MAPPING cm
		WHERE cst.COST_TYPE_CODE = cm.FIP_COST_TYPE_CODE(+) AND cst.cost_type_id = p_cost_type_id
		AND ROWNUM=1;
	END IF;

	RETURN lv_edi_code;

EXCEPTION WHEN OTHERS THEN
	lv_edi_code := '';
END fn_get_edi_cost_code;
/* CR66+69 ends*/


END pkg_inb_inv_matching;
/