create or replace PACKAGE BODY PKG_LOAD_CUSTOMERS
IS
   /*-----------------------------------------------------------------------------
      NAME:       PKG_LOAD_CUSTOMERS
      PURPOSE:

      REVISIONS:
      Ver        Date        Author           Description
      ---------  ----------  ---------------  ------------------------------------
      1.0        11/19/2015      suneeja_ankana       1. Created this package.
   ----------------------------------------------------------------------------------*/
   v_interface_name     VARCHAR2 (30) := 'PKG_LOAD_CUSTOMERS';
   v_modified_by        VARCHAR2 (100) := 'CUSTOMER_LOADING';
   v_process_id         NUMBER;
   v_event_id           NUMBER;
   v_no_of_rec_proces   NUMBER;
   v_err_msg            VARCHAR2 (4000);
   v_idx                NUMBER;
   v_errno              NUMBER;

   PROCEDURE pr_preprocess_customers
   IS
      /*-------------------------------------------------------------------------------------
          NAME:       PR_PREPROCESS_CUSTOMERS
          PURPOSE:   This procedure is used to process the data available in staging tables before loading data into FIP main tables.
          REVISIONS:
          VER            DATE                   AUTHOR             DESCRIPTION
          ---------  ----------            ---------------     ------------------------------------
          1.0        11/20/2015                 Suneeja         Created this Procedure.
       ---------------------------------------------------------------------------------------*/
      -- fetch customers marked as pre-process start
      CURSOR fetchcustomers
      IS
         SELECT customer_code
           FROM t_customer_stg
          WHERE status = pkg_common_util.v_customer_preprocess_start;

      TYPE fetchcustomers_tab IS TABLE OF fetchcustomers%ROWTYPE
         INDEX BY PLS_INTEGER;

      v_fetchcustomers_tab   fetchcustomers_tab;
   BEGIN
      /* ------------------------------ Event Logging ------------------------------------- */
      pkg_common_util.v_procedure_name := 'PR_PREPROCESS_CUSTOMERS';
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

      SELECT COUNT (*)
        INTO v_no_of_rec_proces
        FROM t_customer_stg
       WHERE status = pkg_common_util.v_customer_stg_load_comp;

      /* ----------------------------------------- Updating Status to Preprocessing Start  ------------------------------- */

      UPDATE t_customer_stg
         SET status = pkg_common_util.v_customer_preprocess_start,
             modification_date = SYSDATE,
             last_modified_by = pkg_common_util.v_procedure_name
       WHERE status = pkg_common_util.v_customer_stg_load_comp;

      /*------------------Fetch customer data from stg table --------------------------*/

      BEGIN
         OPEN fetchcustomers;

         LOOP
            FETCH fetchcustomers
               BULK COLLECT INTO v_fetchcustomers_tab
               LIMIT pkg_common_util.v_batch_size;

            EXIT WHEN v_fetchcustomers_tab.COUNT = 0;

            DBMS_OUTPUT.PUT_LINE('v_fetchcustomers_tab count: '||v_fetchcustomers_tab.count);
            BEGIN
               FORALL idx IN 1 .. v_fetchcustomers_tab.COUNT SAVE EXCEPTIONS
                  -- Update ID columns
                  UPDATE t_customer_stg customer
                     SET country_id =
                            (SELECT country_id
                               FROM t_country
                              WHERE country_code = customer.country_code),
                         region_id =
                            (SELECT region_id
                               FROM t_region
                              WHERE region_code = customer.region_code),
                         modification_date = SYSDATE,
                         last_modified_by = pkg_common_util.v_procedure_name,
                         status = DECODE(customer_name,NULL,pkg_common_util.v_customer_preprocess_err,status), --FIPINB-1597
                         error_message = DECODE(customer_name,NULL,'Mandatory customer name is null',error_message) --FIPINB-1597                         
                   WHERE customer_code =
                            v_fetchcustomers_tab (idx).customer_code;
            EXCEPTION
               WHEN OTHERS
               THEN
                    DBMS_OUTPUT.PUT_LINE('IN Exception - 1');
                  /* Handles the exception of multiple values returned from mapping tables */
                  FOR ind IN 1 .. SQL%BULK_EXCEPTIONS.COUNT
                  LOOP
                     v_idx := SQL%BULK_EXCEPTIONS (ind).ERROR_INDEX;
                     v_errno := SQL%BULK_EXCEPTIONS (ind).ERROR_CODE;
                     v_err_msg := SQLERRM (-v_errno);

                     -- UPDATE status in staging table to preprocessing error
                     UPDATE t_customer_stg
                        SET status = pkg_common_util.v_customer_preprocess_err,
                            modification_date = SYSDATE,
                            last_modified_by =
                               pkg_common_util.v_procedure_name
                      WHERE customer_code =
                               v_fetchcustomers_tab (ind).customer_code;

                     --log record into t_fia_error_log table for the failure records
                     pkg_common_util.pr_error_log (
                        p_event_id        => v_event_id,
                        p_error_type      => pkg_common_util.v_technical_error,
                        p_entity_pkey     => v_fetchcustomers_tab (ind).customer_code,
                        p_error_process   => pkg_common_util.v_err_process_customer,
                        p_log_level       => pkg_common_util.v_error_5,
                        p_log_message     => v_err_msg,
                        p_created_by      => v_interface_name);
                  END LOOP;
            END;

            COMMIT;
         END LOOP;

         CLOSE fetchcustomers;

         COMMIT;
      END;

      /* --------------------------- Status update for successful Preprocessing  -----------------------*/
      UPDATE t_customer_stg
         SET status = pkg_common_util.v_customer_preprocess_end,
             modification_date = SYSDATE,
             last_modified_by = pkg_common_util.v_procedure_name
       WHERE status = pkg_common_util.v_customer_preprocess_start;

      COMMIT;

      -- log event into t_fia_event_log table with Completed status
      pkg_common_util.pr_event_log (
         p_event_id          => v_event_id,
         p_process_id        => v_process_id,
         p_proc_name         => pkg_common_util.v_procedure_name,
         p_no_of_rec_proce   => v_no_of_rec_proces,
         p_status            => pkg_common_util.v_status_end,
         p_process_name      => v_interface_name);
   EXCEPTION
      WHEN OTHERS
      THEN
        DBMS_OUTPUT.PUT_LINE('IN Exception - 2');
         --log record into t_fia_error_log table for the failure records
         pkg_common_util.pr_error_log (
            p_event_id        => v_event_id,
            p_error_type      => pkg_common_util.v_technical_error,
            p_error_process   => pkg_common_util.v_err_process_customer,
            p_log_level       => pkg_common_util.v_error_5,
            p_log_message     => v_err_msg,
            p_created_by      => pkg_common_util.v_procedure_name);
   END;

   PROCEDURE pr_load_customers
   IS
      /*-----------------------------------------------------------------------------------------
          NAME:       PR_LOAD_CUSTOMERS
          PURPOSE:   This procedure is used to load the data from staging tables into FIP main tables.
          REVISIONS:
          VER            DATE                   AUTHOR             DESCRIPTION
          ---------  ----------            ---------------     ------------------------------------
          1.0        11/30/2015                 Suneeja         Created this Procedure.
       ---------------------------------------------------------------------------------------------*/
      -- fetch customers marked as pre-process start
      CURSOR fetchcustomers
      IS
         SELECT *
           FROM t_customer_stg
          WHERE status = pkg_common_util.v_customer_preprocess_end;

      TYPE fetchcustomers_tab IS TABLE OF fetchcustomers%ROWTYPE
         INDEX BY PLS_INTEGER;

      v_fetchcustomers_tab   fetchcustomers_tab;
   BEGIN
      /* ------------------------------ Event Logging ------------------------------------- */
      pkg_common_util.v_procedure_name := 'PR_LOAD_CUSTOMERS';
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

      /*------------------Customer Table --------------------------*/

      BEGIN
         OPEN fetchcustomers;

         LOOP
            FETCH fetchcustomers
               BULK COLLECT INTO v_fetchcustomers_tab
               LIMIT pkg_common_util.v_batch_size;

            EXIT WHEN v_fetchcustomers_tab.COUNT = 0;
            DBMS_OUTPUT.PUT_LINE('In LOAD v_fetchcustomers_tab.COUNT ||'||v_fetchcustomers_tab.COUNT);

            BEGIN
               FORALL idx IN 1 .. v_fetchcustomers_tab.COUNT SAVE EXCEPTIONS
                  -- Check if the customer number is present, and update it in that case.
                  -- (update only the fields coming from the interface â i.e. ION, and outbound related fields need to be ignored for update).
                  MERGE INTO t_customer customer
                       USING DUAL
                          ON (    customer.customer_code =
                                     v_fetchcustomers_tab (idx).customer_code
                              AND active_status = pkg_common_util.v_y_status)
                  WHEN MATCHED
                  THEN
                     UPDATE SET
                        customer_name =
                           v_fetchcustomers_tab (idx).customer_name,
                        address_line1 =
                           v_fetchcustomers_tab (idx).address_line1,
                        address_line2 =
                           v_fetchcustomers_tab (idx).address_line2,
                        address_line3 =
                           v_fetchcustomers_tab (idx).address_line3,
                        city = v_fetchcustomers_tab (idx).city,
                        zip = v_fetchcustomers_tab (idx).zip,
                        country_id = v_fetchcustomers_tab (idx).country_id,
                        region_id = v_fetchcustomers_tab (idx).region_id,
                        email_id = v_fetchcustomers_tab (idx).email_id,
                        contact_no = v_fetchcustomers_tab (idx).contact_no,
                        sap_plant = v_fetchcustomers_tab (idx).sap_plant,
                        --source = pkg_common_util.v_customer_source_gps,
                        source = NVL(v_fetchcustomers_tab (idx).source,pkg_common_util.v_customer_source_gps),--FIPINB-1561 changes
                        modification_date = SYSDATE,
                        last_modified_by = v_modified_by,
                        status = pkg_common_util.v_customer_load_comp
                  WHEN NOT MATCHED
                  THEN
                     -- Insert into customer table if customer_code is not already present
                     INSERT     (customer_id,
                                 customer_code,
                                 customer_name,
                                 address_line1,
                                 city,
                                 zip,
                                 country_id,
                                 region_id,
                                 email_id,
                                 contact_no,
                                 sap_plant,
                                 active_status,
                                 creation_date,
                                 modification_date,
                                 last_modified_by,
                                 address_line2,
                                 address_line3,
                                 source,
                                 status)
                         VALUES (customerid.NEXTVAL,
                                 v_fetchcustomers_tab (idx).customer_code,
                                 v_fetchcustomers_tab (idx).customer_name,
                                 v_fetchcustomers_tab (idx).address_line1,
                                 v_fetchcustomers_tab (idx).city,
                                 v_fetchcustomers_tab (idx).zip,
                                 v_fetchcustomers_tab (idx).country_id,
                                 v_fetchcustomers_tab (idx).region_id,
                                 v_fetchcustomers_tab (idx).email_id,
                                 v_fetchcustomers_tab (idx).contact_no,
                                 v_fetchcustomers_tab (idx).sap_plant,
                                 pkg_common_util.v_y_status,
                                 SYSDATE,
                                 SYSDATE,
                                 v_modified_by,
                                 v_fetchcustomers_tab (idx).address_line2,
                                 v_fetchcustomers_tab (idx).address_line3,
                                 NVL(v_fetchcustomers_tab (idx).source,pkg_common_util.v_customer_source_gps),--v_fetchcustomers_tab (idx).source,
                                 pkg_common_util.v_customer_load_comp);
               FOR i IN 1 .. v_fetchcustomers_tab.COUNT
               LOOP
                  v_no_of_rec_proces :=
                     v_no_of_rec_proces + SQL%BULK_ROWCOUNT (i);
               END LOOP;
            EXCEPTION
               WHEN OTHERS
               THEN
                    DBMS_OUTPUT.PUT_LINE('In Exception - 3 ||'||SQLERRM);
                  /* Handles the exception of multiple values returned from mapping tables */
                  FOR ind IN 1 .. SQL%BULK_EXCEPTIONS.COUNT
                  LOOP
                     v_idx := SQL%BULK_EXCEPTIONS (ind).ERROR_INDEX;
                     v_errno := SQL%BULK_EXCEPTIONS (ind).ERROR_CODE;
                     v_err_msg := SQLERRM (-v_errno);

                     -- UPDATE status in staging table to loading error
                     UPDATE t_customer_stg
                        SET status = pkg_common_util.v_customer_load_err,
                            modification_date = SYSDATE,
                            last_modified_by =
                               pkg_common_util.v_procedure_name
                      WHERE customer_code =
                               --v_fetchcustomers_tab (ind).customer_code;
                               v_fetchcustomers_tab (v_idx).customer_code;--FIPINB-1597 index needs to refer error index

                     --log record into t_fia_error_log table for the failure records
                     pkg_common_util.pr_error_log (
                        p_event_id        => v_event_id,
                        p_error_type      => pkg_common_util.v_technical_error,
                        p_entity_pkey     => v_fetchcustomers_tab (ind).customer_code,
                        p_error_process   => pkg_common_util.v_err_process_customer,
                        p_log_level       => pkg_common_util.v_error_5,
                        p_log_message     => v_err_msg,
                        p_created_by      => v_interface_name);
                  END LOOP;
            END;

            COMMIT;
         END LOOP;

         CLOSE fetchcustomers;
      END;

      COMMIT;

      /* --------------------------- Status update for successful load into main tables  -----------------------*/
      UPDATE t_customer_stg
         SET status = pkg_common_util.v_customer_load_comp,
             modification_date = SYSDATE,
             last_modified_by = pkg_common_util.v_procedure_name
       WHERE status = pkg_common_util.v_customer_preprocess_end;

      COMMIT;

      -- log event into t_fia_event_log table with Completed status
      pkg_common_util.pr_event_log (
         p_event_id          => v_event_id,
         p_process_id        => v_process_id,
         p_proc_name         => pkg_common_util.v_procedure_name,
         p_no_of_rec_proce   => v_no_of_rec_proces,
         p_status            => pkg_common_util.v_status_end,
         p_process_name      => v_interface_name);
   EXCEPTION
      WHEN OTHERS
      THEN
         --log record into t_fia_error_log table for the failure records
         pkg_common_util.pr_error_log (
            p_event_id        => v_event_id,
            p_error_type      => pkg_common_util.v_technical_error,
            p_error_process   => pkg_common_util.v_err_process_customer,
            p_log_level       => pkg_common_util.v_error_5,
            p_log_message     => v_err_msg,
            p_created_by      => pkg_common_util.v_procedure_name);
   END;

   PROCEDURE pr_load_controller
   IS
      v_count             NUMBER;
      v_batch_proc_name   VARCHAR2 (30);
      v_batch_event_id    NUMBER;
      v_enable_flag       VARCHAR2 (2);
      v_status_flag       VARCHAR2 (2);
   /*-----------------------------------------------------------------------------***********
    NAME:       PR_LOAD_CONTROLLER
    PURPOSE:    This procedure is used to trigger sub-procs to load from customer stg to main tables
                      This is the main procedure to be invoked first in this package.
   REVISIONS:
   Ver        Date        Author           Description
   ---------  ----------  ---------------  ------------------------------------
   1.0        11/19/2015      suneeja_ankana       1. Created this package.
**************----------------------------------------------------------------------------------*/
   BEGIN
      v_batch_proc_name := 'PR_LOAD_CONTROLLER';
      v_batch_event_id := sq_event_id.NEXTVAL;
      v_process_id := sq_job_id.NEXTVAL;

      -- Get the status
      v_status_flag :=
         pkg_common_util.fn_check_job (
            pkg_common_util.v_customer_load_job_id);

      -- Get the enable flag
      v_enable_flag :=
         pkg_common_util.fn_enable_flag (
            pkg_common_util.v_customer_load_job_id);

      IF v_enable_flag = pkg_common_util.v_y_status
      THEN
         IF v_status_flag = pkg_common_util.v_n_status
         THEN
            --This will mark the job status to Y before start
            pkg_common_util.pr_update_start_t_job (
               pkg_common_util.v_customer_load_job_id,
               pkg_common_util.v_y_status);

            -- Get the count from customer stg table for which load to stg is completed
            SELECT COUNT (*)
              INTO v_count
              FROM t_customer_stg
             WHERE status = pkg_common_util.v_customer_stg_load_comp;
            DBMS_OUTPUT.PUT_LINE('v_count : '||v_count);
            -- If count is 0, no records exists to load from stg to main tables
            IF v_count = 0
            THEN
               -- if no invoice available to process, log the event in t_fia_event_log table
               pkg_common_util.pr_event_log (
                  p_event_id          => v_batch_event_id,
                  p_process_id        => v_process_id,
                  p_proc_name         => v_batch_proc_name,
                  p_no_of_rec_proce   => 0,
                  p_status            => pkg_common_util.v_no_records_to_process,
                  p_process_name      => v_interface_name);
            ELSE
               -- log event into t_fia_event_log table with Started status
               pkg_common_util.pr_event_log (
                  p_event_id          => v_batch_event_id,
                  p_process_id        => v_process_id,
                  p_proc_name         => v_batch_proc_name,
                  p_no_of_rec_proce   => 0,
                  p_status            => pkg_common_util.v_status_start,
                  p_process_name      => v_interface_name);

               -- preprocess customer
               pr_preprocess_customers;

               -- load from customer stg table to main tables
               pr_load_customers;
            END IF;

            --This will mark the job status to N, once the loading is completed
            pkg_common_util.pr_update_t_job (
               pkg_common_util.v_customer_load_job_id,
               pkg_common_util.v_n_status);
         ELSE
            --This will log in the event log that the job is already running
            pkg_common_util.pr_event_log (
               p_event_id          => v_batch_event_id,
               p_process_id        => v_process_id,
               p_proc_name         => v_batch_proc_name,
               p_no_of_rec_proce   => 0,
               p_status            => pkg_common_util.v_status_running,
               p_process_name      => v_interface_name);
         END IF;
      ELSE
         -- if job enable flag is N this will log in the t_fia_event_log table that the job is disabled
         pkg_common_util.pr_event_log (
            p_event_id          => v_batch_event_id,
            p_process_id        => v_process_id,
            p_proc_name         => v_batch_proc_name,
            p_no_of_rec_proce   => 0,
            p_status            => pkg_common_util.v_status_job_disabled,
            p_process_name      => v_interface_name);
      END IF;

      IF v_count > 0
      THEN
         --Check if any errors are there in the error log table and send email notification for both success and failure
         pkg_common_util.pr_email_message (
            p_jobname          => pkg_common_util.v_inb_mail_job_name_cust,
            p_error_process    => pkg_common_util.v_err_process_customer,
            p_process_id       => v_process_id,
            p_interface_name   => v_interface_name);

         --Check if any errors are there in the error log table and create clear ticket for failure
         pkg_common_util.pr_email_message_cl_tk (
            p_jobname          => pkg_common_util.v_inb_mail_job_name_cust,
            p_error_process    => pkg_common_util.v_err_process_customer,
            p_process_id       => v_process_id,
            p_interface_name   => v_interface_name);
      END IF;

      -- log event into t_fia_event_log table with Completed status
      pkg_common_util.pr_event_log (
         p_event_id          => v_batch_event_id,
         p_process_id        => v_process_id,
         p_proc_name         => v_batch_proc_name,
         p_no_of_rec_proce   => 0,
         p_status            => pkg_common_util.v_status_end,
         p_process_name      => v_interface_name);
   EXCEPTION
      WHEN OTHERS
      THEN
         v_err_msg := SQLERRM;
         -- log record into t_fia_error_log table for the failure records
         pkg_common_util.pr_error_log (
            p_event_id        => v_batch_event_id,
            p_error_type      => pkg_common_util.v_technical_error,
            p_error_process   => pkg_common_util.v_err_process_customer,
            p_log_level       => pkg_common_util.v_error_5,
            p_log_message     => v_err_msg,
            p_created_by      => v_interface_name);

         -- update current status back to N, when there is an exception during the loading
         pkg_common_util.pr_update_t_job (
            pkg_common_util.v_customer_load_job_id,
            pkg_common_util.v_n_status);
   END;
END PKG_LOAD_CUSTOMERS;