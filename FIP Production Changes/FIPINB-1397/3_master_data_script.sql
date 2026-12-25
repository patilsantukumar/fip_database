SET DEFINE OFF;

BEGIN
    FOR i IN (SELECT mot,current_gl_acct,sm.ship_mode_id,st.sail_type_id,ct.cost_type_id,spt.shiptype_id,temp.new_gl_acct,temp.cost_type,
                     temp.po_or_gl,temp.cost_type_desc
                FROM t_inb_gl_accounts_s4_temp temp,
                     t_shipmode sm,
                     t_sailtype st,
                     t_costtype ct,
                     t_shiptype spt
                WHERE  temp.mot =  sm.ship_mode
                AND    temp.sail_type = st.sail_type_desc(+)
                AND    temp.cost_type = ct.cost_type_code
                AND    temp.ship_type= spt.shiptype_code(+)
                AND    spt.inb_outb_id(+) = 1) LOOP
    BEGIN
        IF i.mot= 'Ocean' THEN
            UPDATE t_gl_acct_master
               SET gl_acct_no_s4 = i.new_gl_acct
            WHERE  inb_outb_id = '1'
              AND  ship_mode_id = i.ship_mode_id
              --AND  sail_type_id = i.sail_type_id
              AND  shiptype_id = i.shiptype_id
              AND  gl_acct_no = i.current_gl_acct
			  AND  cost_type_id = i.cost_type_id;
              IF SQL%ROWCOUNT = 0 THEN
              
                INSERT INTO t_gl_acct_master(inb_outb_id,
                                                ship_mode_id,
                                                shiptype_id,
                                                cost_type_id,
                                                gl_acct_no,
                                                gl_acct_name,
                                                notes,
                                                creation_date,
                                                modification_date,
                                                last_modified_by,
                                                sail_type_id,
                                                gl_acct_no_s4)                 
                                         VALUES(1,
                                                i.ship_mode_id,
                                                NVL(i.shiptype_id,11),
                                                i.cost_type_id,
                                                i.current_gl_acct,
                                                i.cost_type_desc,
                                                'Added as part of RFC284',
                                                SYSDATE,
                                                SYSDATE,
                                                'SANTOSHK',
                                                i.sail_type_id,
                                                i.new_gl_acct);
              END IF;
       ELSIF i.mot IN ('Truck') THEN
            UPDATE t_gl_acct_master
               SET gl_acct_no_s4 = i.new_gl_acct
            WHERE  inb_outb_id = '1'
              AND  ship_mode_id = i.ship_mode_id
              AND  sail_type_id = i.sail_type_id
              AND  shiptype_id = i.shiptype_id
              AND  gl_acct_no = i.current_gl_acct
			  AND  cost_type_id = i.cost_type_id;  
              IF SQL%ROWCOUNT = 0 THEN
                 INSERT INTO t_gl_acct_master(inb_outb_id,
                                                ship_mode_id,
                                                shiptype_id,
                                                cost_type_id,
                                                gl_acct_no,
                                                gl_acct_name,
                                                notes,
                                                creation_date,
                                                modification_date,
                                                last_modified_by,
                                                sail_type_id,
                                                gl_acct_no_s4)                 
                                         VALUES(1,
                                                i.ship_mode_id,
                                                NVL(i.shiptype_id,11),
                                                i.cost_type_id,
                                                i.current_gl_acct,
                                                i.cost_type_desc,
                                                'Added as part of RFC284',
                                                SYSDATE,
                                                SYSDATE,
                                                'SANTOSHK',
                                                i.sail_type_id,
                                                i.new_gl_acct);
              END IF;              
       ELSIF i.mot IN ('Air') THEN
            UPDATE t_gl_acct_master
               SET gl_acct_no_s4 = i.new_gl_acct
            WHERE  inb_outb_id = '1'
              AND  ship_mode_id = i.ship_mode_id
              AND  sail_type_id = i.sail_type_id
              --AND  shiptype_id = i.shiptype_id
              AND  gl_acct_no = i.current_gl_acct
			  AND  cost_type_id = i.cost_type_id; 
              IF SQL%ROWCOUNT = 0 THEN
                 INSERT INTO t_gl_acct_master(inb_outb_id,
                                                ship_mode_id,
                                                shiptype_id,
                                                cost_type_id,
                                                gl_acct_no,
                                                gl_acct_name,
                                                notes,
                                                creation_date,
                                                modification_date,
                                                last_modified_by,
                                                sail_type_id,
                                                gl_acct_no_s4)                 
                                         VALUES(1,
                                                i.ship_mode_id,
                                                NVL(i.shiptype_id,11),
                                                i.cost_type_id,
                                                i.current_gl_acct,
                                                i.cost_type_desc,
                                                'Added as part of RFC284',
                                                SYSDATE,
                                                SYSDATE,
                                                'SANTOSHK',
                                                i.sail_type_id,
                                                i.new_gl_acct);
              END IF;              
       END IF;
       
       /*UPDATE t_costtype
          SET pogl_level_s4 = DECODE(i.po_or_gl,'Stock','PO','P&L','GL')
        WHERE cost_type_code = i.cost_type;     */  
       --DELETE FROM t_inb_costtype_s4_postinglevel;
       INSERT INTO t_inb_costtype_s4_postinglevel
                  (costtype_id,
                   shiptype_id,
                   sailtype_id,
                   s4_postinglevel)
           VALUES (i.cost_type_id,
                   i.shiptype_id,
                   i.sail_type_id,
                   DECODE(i.po_or_gl,'PO level','PO','GL level','GL'));         
     EXCEPTION
      WHEN OTHERS THEN
      DBMS_OUTPUT.PUT_LINE(i.ship_mode_id||' -- '||i.shiptype_id||' -- '||i.cost_type_id||' -- '||i.current_gl_acct||' -- '||
                                                    i.sail_type_id||' -- '||i.new_gl_acct);
        IF i.mot= 'Ocean' THEN
            UPDATE t_gl_acct_master
               SET gl_acct_no_s4 = i.new_gl_acct
            WHERE  inb_outb_id = '1'
              AND  ship_mode_id = i.ship_mode_id
              --AND  sail_type_id = i.sail_type_id
              AND  shiptype_id = i.shiptype_id
              --AND  gl_acct_no = i.current_gl_acct
			  AND  cost_type_id = i.cost_type_id;
              IF SQL%ROWCOUNT = 0 THEN
              
                INSERT INTO t_gl_acct_master(inb_outb_id,
                                                ship_mode_id,
                                                shiptype_id,
                                                cost_type_id,
                                                gl_acct_no,
                                                gl_acct_name,
                                                notes,
                                                creation_date,
                                                modification_date,
                                                last_modified_by,
                                                sail_type_id,
                                                gl_acct_no_s4)                 
                                         VALUES(1,
                                                i.ship_mode_id,
                                                NVL(i.shiptype_id,11),
                                                i.cost_type_id,
                                                i.current_gl_acct,
                                                i.cost_type_desc,
                                                'Added as part of RFC284',
                                                SYSDATE,
                                                SYSDATE,
                                                'SANTOSHK',
                                                i.sail_type_id,
                                                i.new_gl_acct);
              END IF;
       ELSIF i.mot IN ('Truck') THEN
            UPDATE t_gl_acct_master
               SET gl_acct_no_s4 = i.new_gl_acct
            WHERE  inb_outb_id = '1'
              AND  ship_mode_id = i.ship_mode_id
              AND  sail_type_id = i.sail_type_id
              AND  shiptype_id = i.shiptype_id
              --AND  gl_acct_no = i.current_gl_acct
			  AND  cost_type_id = i.cost_type_id;  
              IF SQL%ROWCOUNT = 0 THEN
                 INSERT INTO t_gl_acct_master(inb_outb_id,
                                                ship_mode_id,
                                                shiptype_id,
                                                cost_type_id,
                                                gl_acct_no,
                                                gl_acct_name,
                                                notes,
                                                creation_date,
                                                modification_date,
                                                last_modified_by,
                                                sail_type_id,
                                                gl_acct_no_s4)                 
                                         VALUES(1,
                                                i.ship_mode_id,
                                                NVL(i.shiptype_id,11),
                                                i.cost_type_id,
                                                i.current_gl_acct,
                                                i.cost_type_desc,
                                                'Added as part of RFC284',
                                                SYSDATE,
                                                SYSDATE,
                                                'SANTOSHK',
                                                i.sail_type_id,
                                                i.new_gl_acct);
              END IF;              
       ELSIF i.mot IN ('Air') THEN
            UPDATE t_gl_acct_master
               SET gl_acct_no_s4 = i.new_gl_acct
            WHERE  inb_outb_id = '1'
              AND  ship_mode_id = i.ship_mode_id
              AND  sail_type_id = i.sail_type_id
              --AND  shiptype_id = i.shiptype_id
              --AND  gl_acct_no = i.current_gl_acct
			  AND  cost_type_id = i.cost_type_id; 
              IF SQL%ROWCOUNT = 0 THEN
                 INSERT INTO t_gl_acct_master(inb_outb_id,
                                                ship_mode_id,
                                                shiptype_id,
                                                cost_type_id,
                                                gl_acct_no,
                                                gl_acct_name,
                                                notes,
                                                creation_date,
                                                modification_date,
                                                last_modified_by,
                                                sail_type_id,
                                                gl_acct_no_s4)                 
                                         VALUES(1,
                                                i.ship_mode_id,
                                                NVL(i.shiptype_id,11),
                                                i.cost_type_id,
                                                i.current_gl_acct,
                                                i.cost_type_desc,
                                                'Added as part of RFC284',
                                                SYSDATE,
                                                SYSDATE,
                                                'SANTOSHK',
                                                i.sail_type_id,
                                                i.new_gl_acct);
              END IF;              
       END IF;
	       INSERT INTO t_inb_costtype_s4_postinglevel
                  (costtype_id,
                   shiptype_id,
                   sailtype_id,
                   s4_postinglevel)
           VALUES (i.cost_type_id,
                   i.shiptype_id,
                   i.sail_type_id,
                   DECODE(i.po_or_gl,'PO level','PO','GL level','GL'));												
      END;
    END LOOP;
    COMMIT;
END;
/


