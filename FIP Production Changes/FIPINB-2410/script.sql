DECLARE
l_count NUMBER := 0;
BEGIN
   FOR i IN (SELECT * FROM 
            (SELECT country.country_id final_dest_ctry_id,cost_type.cost_type_id,bill_to.bill_to,bill_to.is_material_country 
            FROM 
            (select * from t_country_costtype_billto_map where final_dest_ctry_id in (77,98,107,114,226)) bill_to,
            (select tc.cost_type_id from t_costcode_mapping tm, t_costtype tc 
            where tm.fip_cost_type_code = tc.cost_type_code 
              and  tm.edi_cost_code in 
            (4001,4003,4004,4005,4007,4008,4009,4010,4011,4012,4013,4014,4015,4019,4020,4021,4030,4034,4035,4045,4046,4047,4049,4050)) cost_type,
            (select * from t_country where country_id in (77,98,226) --,107,114
			) country
            where bill_to.final_dest_ctry_id(+) = country.country_id
            and bill_to.cost_type_id(+) = cost_type.cost_type_id) bill_to
            WHERE ( (bill_to.final_dest_ctry_id IN (77,107,98,114) and NVL(bill_to.bill_to,'*') not like '%ADIDAS INTERNATIONAL TRADING AG%')
            --or (bill_to.final_dest_ctry_id IN (98) and NVL(bill_to.bill_to,'*') not like '%PT. ADIDAS INDONESIA%')
            --or (bill_to.final_dest_ctry_id IN (114) and NVL(bill_to.bill_to,'*') not like '%ADIDAS KOREA LLC%')
            or (bill_to.final_dest_ctry_id IN (226) and NVL(bill_to.bill_to,'*') not like '%ADIDAS EMERGING MARKETS FZE%'))) LOOP
            
            l_count := 0;
            IF i.final_dest_ctry_id IN (98,114) THEN
               SELECT COUNT(1) INTO l_count FROM t_country_costtype_billto_map 
                WHERE final_dest_ctry_id = i.final_dest_ctry_id
                  AND cost_type_id = i.cost_type_id
                  AND bill_to LIKE '%ADIDAS INTERNATIONAL TRADING AG%';
            END IF;
            
            IF i.bill_to IS NOT NULL THEN
              IF l_count >= 1 THEN
                 UPDATE t_country_costtype_billto_map
                    SET bill_to = bill_to||DECODE(final_dest_ctry_id,98,'|PT. ADIDAS INDONESIA|',114,'|ADIDAS KOREA LLC|',226,'|ADIDAS EMERGING MARKETS FZE|')
                 WHERE cost_type_id = i.cost_type_id
                   AND final_dest_ctry_id = i.final_dest_ctry_id
                   AND rownum >= 1;
              ELSE
                 UPDATE t_country_costtype_billto_map
                    SET bill_to = bill_to||DECODE(final_dest_ctry_id,98,'|ADIDAS INTERNATIONAL TRADING AG|PT. ADIDAS INDONESIA|',
                                                                    114,'|ADIDAS INTERNATIONAL TRADING AG|ADIDAS KOREA LLC|',
                                                                    226,'|ADIDAS EMERGING MARKETS FZE|',
                                                                    77,'|ADIDAS INTERNATIONAL TRADING AG|',
                                                                    107,'|ADIDAS INTERNATIONAL TRADING AG|')
                 WHERE cost_type_id = i.cost_type_id
                   AND final_dest_ctry_id = i.final_dest_ctry_id;                 
              END IF;
            ELSE
                INSERT INTO t_country_costtype_billto_map(final_dest_ctry_id,cost_type_id,bill_to,is_material_country)
                VALUES(i.final_dest_ctry_id,i.cost_type_id,
                       DECODE(i.final_dest_ctry_id,98,'|ADIDAS INTERNATIONAL TRADING AG|PT. ADIDAS INDONESIA|',
                                                114,'|ADIDAS INTERNATIONAL TRADING AG|ADIDAS KOREA LLC|',
                                                226,'|ADIDAS EMERGING MARKETS FZE|',
                                                 77,'|ADIDAS INTERNATIONAL TRADING AG|',
                                                107,'|ADIDAS INTERNATIONAL TRADING AG|'),
                       'N');
            END IF;
              
   END LOOP;            
END;
/