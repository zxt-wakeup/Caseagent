--2月整体核销人数

SELECT  COUNT(DISTINCT mbr_id) hx_mbrs
FROM    uds.ads_mbr_coupon_record_di
WHERE   ds >= '${start}'
AND     ds <= '${end}'
AND     is_hx = '已核销'
AND     template_id IN ('h477570303193788416','h477575230766501888','h477575230808444928','h487312607934357504','h487312608005660672','h487312608055992320','h487316300068311040','h487316300122836992','h487316300177362944','h487337501061394432','h487339842654720000','h487339842709245952','h487339842755383296','h487337501011062784','h487337500960731136','h487347504883281920','h487341511402500096','h487341511448637440','h487347504837144576','h487341511490580480','h487347504929419264','h487978228163162112','h487347504975556608','h490250582352392192','h490250582411112448')
;
--整体拉新人数--

SELECT  COUNT(    -- ,coupon_name
            DISTINCT IF(
                ds >= '${start}' AND ds <= '${end}' AND template_id IN (
                    'h477570303193788416','h477575230766501888','h477575230808444928','h487312607934357504','h487312608005660672','h487312608055992320','h487316300068311040','h487316300122836992','h487316300177362944','h487337501061394432','h487339842654720000','h487339842709245952','h487339842755383296','h487337501011062784','h487337500960731136','h487347504883281920','h487341511402500096','h487341511448637440','h487347504837144576','h487341511490580480','h487347504929419264','h487978228163162112','h487347504975556608','h490250582352392192','h490250582411112448'
                )
                ,mbr_id
                ,NULL
            )
        ) new_mbrs
FROM    (
            SELECT  pos_id
                    ,mbr_id
                    ,ds
            FROM    (
                        SELECT  pos_id
                                ,mbr_id
                                ,ds
                                ,ROW_NUMBER() OVER (PARTITION BY mbr_id ORDER BY bill_time ) AS rn
                        FROM    edw_prd.dwd_trd_pos_bill_di
                        WHERE   ds > 0
                        AND     mbr_id IS NOT NULL
                        AND     TRIM(mbr_id) != ''
                        AND     LENGTH(TRIM(mbr_id)) <= 31
                        AND     bill_origin_money > 0
                        AND     store_type = '大陆'
                        AND     pay_status = '2'
                    ) 
            WHERE   rn = 1
        ) pos
LEFT JOIN (
              SELECT  check_code
                      ,template_id
                      ,coupon_name
              FROM    edw_prd.dwd_mbr_coupon_record_df
              WHERE   ds = '${bizdate}'
              AND     TO_CHAR(verifi_time,'yyyymmdd') >= '${start}'
              AND     TO_CHAR(verifi_time,'yyyymmdd') <= '${end}'
          ) coupon
ON      pos.pos_id = coupon.check_code
;
--整体促活人数

SELECT  90 AS jiange
        ,COUNT(DISTINCT mbr_id)
FROM    (
            SELECT  template_id
                    ,mbr_id
                    ,MIN(jg) jg
            FROM    (
                        SELECT  template_id
                                ,t.mbr_id
                                ,jg
                        FROM    (
                                    SELECT  a.mbr_id
                                            ,template_id
                                            ,DATEDIFF(TO_DATE(b.ds,'yyyymmdd'),TO_DATE(a.ds,'yyyymmdd'),'dd') jg
                                    FROM    (
                                                SELECT  mbr_id
                                                        ,ds
                                                        ,pos_id    --最近的消费时间
                                                FROM    edw_prd.dwd_trd_pos_bill_di
                                                WHERE   ds > 0
                                                AND     mbr_id IS NOT NULL
                                                AND     TRIM(mbr_id) != ''
                                                AND     LENGTH(TRIM(mbr_id)) <= 31
                                                AND     bill_origin_money > 0
                                                AND     store_type = '大陆'
                                                AND     pay_status = '2'
                                                AND     sales_mode IN (1)    -- where rn = 1
                                            ) a
                                    JOIN    (
                                                SELECT  template_id
                                                        ,mbr_id
                                                        ,ds
                                                        ,pos_id
                                                FROM    (
                                                            SELECT  template_id
                                                                    ,mbr_id
                                                                    ,coupon_name
                                                                    ,pos_id
                                                                    ,ROW_NUMBER() OVER (PARTITION BY mbr_id ORDER BY ds ) AS rn
                                                                    ,ds
                                                            FROM    uds.ads_mbr_coupon_record_di
                                                            WHERE   ds >= '${start}'
                                                            AND     ds <= '${end}'    -- AND  template_id IN ('h418722704101376000','h421675205243109376','h421675205264080896')    
                                                            AND     template_id IN ('h477570303193788416','h477575230766501888','h477575230808444928','h487312607934357504','h487312608005660672','h487312608055992320','h487316300068311040','h487316300122836992','h487316300177362944','h487337501061394432','h487339842654720000','h487339842709245952','h487339842755383296','h487337501011062784','h487337500960731136','h487347504883281920','h487341511402500096','h487341511448637440','h487347504837144576','h487341511490580480','h487347504929419264','h487978228163162112','h487347504975556608','h490250582352392192','h490250582411112448')
                                                            AND     is_hx = '已核销'
                                                        ) 
                                                WHERE   rn = 1
                                            ) b
                                    ON      a.mbr_id = b.mbr_id
                                    WHERE   a.ds < b.ds
                                ) t
                    ) f
            GROUP BY mbr_id
                     ,template_id
            HAVING  MIN(jg) > 90    -- and mbr_id  in ('0100000054582541')
        ) h
UNION ALL
SELECT  180 AS jiange
        ,COUNT(DISTINCT mbr_id)
FROM    (
            SELECT  template_id
                    ,mbr_id
                    ,MIN(jg) jg
            FROM    (
                        SELECT  template_id
                                ,t.mbr_id
                                ,jg
                        FROM    (
                                    SELECT  a.mbr_id
                                            ,template_id
                                            ,DATEDIFF(TO_DATE(b.ds,'yyyymmdd'),TO_DATE(a.ds,'yyyymmdd'),'dd') jg
                                    FROM    (
                                                SELECT  mbr_id
                                                        ,ds
                                                        ,pos_id    --最近的消费时间
                                                FROM    edw_prd.dwd_trd_pos_bill_di
                                                WHERE   ds > 0
                                                AND     mbr_id IS NOT NULL
                                                AND     TRIM(mbr_id) != ''
                                                AND     LENGTH(TRIM(mbr_id)) <= 31
                                                AND     bill_origin_money > 0
                                                AND     store_type = '大陆'
                                                AND     pay_status = '2'
                                                AND     sales_mode IN (1)    -- where rn = 1
                                            ) a
                                    JOIN    (
                                                SELECT  template_id
                                                        ,mbr_id
                                                        ,ds
                                                        ,pos_id
                                                FROM    (
                                                            SELECT  template_id
                                                                    ,mbr_id
                                                                    ,coupon_name
                                                                    ,pos_id
                                                                    ,ROW_NUMBER() OVER (PARTITION BY mbr_id ORDER BY ds ) AS rn
                                                                    ,ds
                                                            FROM    uds.ads_mbr_coupon_record_di
                                                            WHERE   ds >= '${start}'
                                                            AND     ds <= '${end}'    -- AND  template_id IN ('h418722704101376000','h421675205243109376','h421675205264080896')    
                                                            AND     template_id IN ('h477570303193788416','h477575230766501888','h477575230808444928','h487312607934357504','h487312608005660672','h487312608055992320','h487316300068311040','h487316300122836992','h487316300177362944','h487337501061394432','h487339842654720000','h487339842709245952','h487339842755383296','h487337501011062784','h487337500960731136','h487347504883281920','h487341511402500096','h487341511448637440','h487347504837144576','h487341511490580480','h487347504929419264','h487978228163162112','h487347504975556608','h490250582352392192','h490250582411112448')
                                                            AND     is_hx = '已核销'
                                                        ) 
                                                WHERE   rn = 1
                                            ) b
                                    ON      a.mbr_id = b.mbr_id
                                    WHERE   a.ds < b.ds
                                ) t
                    ) f
            GROUP BY mbr_id
                     ,template_id
            HAVING  MIN(jg) > 180    -- and mbr_id  in ('0100000054582541')
        ) h
;
