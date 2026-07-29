-----内蒙古肥牛
SELECT replace(substr(verifi_time,1,10),'-','') AS verifi_time
      ,check_code
FROM edw_prd.dwd_mbr_new_coupon_record_df
WHERE ds = 20231018
  AND is_hx = 'Y'
  --AND replace(substr(start_time,1,10),'-','') = 20230915
  AND activity_id = '4032325'
  AND benefit_name = '内蒙古特选肥牛(半)免费兑换券'
; 



SELECT ds,store_name,count(1)
FROM edw_prd.dwd_trd_pos_bill_di AS a
WHERE ds >= 20230901
  AND EXISTS(SELECT 1
            FROM edw_prd.dwd_mbr_new_coupon_record_df AS b
            WHERE b.ds = 20231018
            AND b.is_hx = 'Y'
            --AND replace(substr(start_time,1,10),'-','') = 20230915
            AND b.activity_id = '4032325'
            AND a.ds = replace(substr(verifi_time,1,10),'-','')
            AND a.pos_id = b.check_code
            AND b.benefit_name = '内蒙古特选肥牛(半)免费兑换券')
GROUP BY ds,store_name
;

-----海捕大片海螺肉（半）免费兑换券
SELECT *
FROM edw_prd.dwd_mbr_new_coupon_record_df
WHERE ds = 20231018
  AND is_hx = 'Y'
  AND replace(substr(verifi_time,1,10),'-','') = 20230917
  --AND replace(substr(start_time,1,10),'-','') = 20230915
  --AND activity_id = '4032325'
  AND benefit_name LIKE '%海捕大片海螺肉（半）免费兑换券%'
; 



SELECT ds,store_name,count(1)
FROM edw_prd.dwd_trd_pos_bill_di AS a
WHERE ds >= 20230901
  AND EXISTS(SELECT 1
            FROM edw_prd.dwd_mbr_new_coupon_record_df AS b
            WHERE b.ds = 20231018
            AND b.is_hx = 'Y'
            --AND replace(substr(start_time,1,10),'-','') = 20230915
            AND b.activity_id = '4031004'
            AND a.ds = replace(substr(verifi_time,1,10),'-','')
            AND a.pos_id = b.check_code
            AND b.benefit_name = '海捕大片海螺肉（半）免费兑换券')
GROUP BY ds,store_name
;

SELECT *
FROM udi.ods_marketing_coupon_activity_df
WHERE ds = 20230915
  AND dr = '0'
;

----活动拆解

SELECT activity_id --活动id
      ,effective_start_time --开始时间
      ,effective_end_time   --结束时间
FROM edw_prd.dwd_mbr_new_coupon_record_df AS a
WHERE ds = 20231018
  AND is_hx = 'Y'
  AND template_type = '8' --兑换券|菜品券
  AND replace(substr(verifi_time,1,10),'-','') = 20230917
  --AND replace(substr(start_time,1,10),'-','') = 20230915
  --AND activity_id = '4032325'
  AND benefit_name LIKE '%海捕大片海螺肉（半）免费兑换券%'
; 




SELECT *
FROM cmdm.dim_pub_store_basic 
WHERE ds = 20231018
;


门店，菜品短编码，活动时间，核销账单，核销菜品数，就餐会员id



WITH tb AS (SELECT   parsed_value AS store_no
                    ,get_json_object(items, '$[0].item_code') as dish_unicode
                    ,NVL(parent_id,id) AS template_id
            FROM udi.ods_marketing_coupon_template_df
            LATERAL VIEW explode(split(regexp_replace(shop_ids, '["\\[\\]]', ''), ',')) t as parsed_value
            WHERE ds = 20231018
            --AND name LIKE '%小郡肝%'
            AND parsed_value <> 'null'
)
,st AS (
    SELECT a.store_code
             ,tb.store_no
             ,tb.dish_unicode
             ,tb.template_id --活动关联id
        FROM cmdm.dim_pub_store_basic AS a
        JOIN tb 
          ON a.store_no = tb.store_no
        WHERE a.ds = MAX_PT('cmdm.dim_pub_store_basic')
          AND store_name LIKE '%北京%'
          AND tb.dish_unicode IS NOT NULL
          AND tb.template_id IS NOT NULL
)
SELECT activity_id --活动id
      ,channel
      ,activity_type
      ,coupon_type
      ,REPLACE(SUBSTR(effective_start_time,1,10),'-','') AS effective_start_time --开始时间
      ,REPLACE(SUBSTR(effective_end_time,1,10),'-','') AS effective_end_time   --结束时间
      ,template_id
      ,benefit_name
      ,COUNT(1) AS hj
      ,SUM(CASE WHEN is_hx = 'Y' THEN 1 ELSE 0 END) AS is_hx
FROM edw_prd.dwd_mbr_new_coupon_record_df AS a
WHERE ds = 20231018
  --AND is_hx = 'Y'
  --AND template_remark = '兑换券|菜品券' --兑换券|菜品券
  --AND replace(substr(verifi_time,1,10),'-','') = 20230917
  --AND replace(substr(start_time,1,10),'-','') = 20230915
  --AND activity_id = '4032325'
  AND EXISTS(SELECT 1 FROM st WHERE st.template_id = a.template_id)
  AND benefit_name NOT LIKE '%双人%'
  AND benefit_name NOT LIKE '%四人%'
GROUP BY activity_id --活动id
      ,channel
      ,activity_type
      ,coupon_type
      ,REPLACE(SUBSTR(effective_start_time,1,10),'-','') --开始时间
      ,REPLACE(SUBSTR(effective_end_time,1,10),'-','')   --结束时间
      ,template_id
      ,benefit_name HAVING COUNT(1) >= 5000
ORDER BY CAST(COUNT(1) AS BIGINT ) DESC
      
;

4020859
4032990
248396778725376
4018338

9003
9002
9091
9090

6480357316726784
4020330






---北京地区主动发券时间
WITH tb AS (SELECT   parsed_value AS store_no
                    ,get_json_object(items, '$[0].item_code') as dish_unicode
                    ,NVL(parent_id,id) AS template_id
            FROM udi.ods_marketing_coupon_template_df
            LATERAL VIEW explode(split(regexp_replace(shop_ids, '["\\[\\]]', ''), ',')) t as parsed_value
            WHERE ds = 20231018
            --AND name LIKE '%小郡肝%'
            AND parsed_value <> 'null'
)
,st AS (
    SELECT a.store_code
             ,tb.store_no
             ,tb.dish_unicode
             ,tb.template_id --活动关联id
        FROM cmdm.dim_pub_store_basic AS a
        JOIN tb 
          ON a.store_no = tb.store_no
        WHERE a.ds = MAX_PT('cmdm.dim_pub_store_basic')
          AND store_name LIKE '%北京%'
          AND tb.dish_unicode IS NOT NULL
          AND tb.template_id IS NOT NULL

)
SELECT activity_id AS "活动id"
      ,MAX(remark) AS "活动名称"
      ,channel
      ,activity_type
      ,COUNT(1) AS "发券数量"
      ,COUNT(DISTINCT mbr_id) AS "会员数量"
      ,SUM(CASE WHEN is_hx = 'Y' THEN 1 ELSE 0 END) AS "核销数量"
      ,SUM(CASE WHEN is_hx = 'Y' THEN 1 ELSE 0 END)/COUNT(1) AS "占比"
FROM edw_prd.dwd_mbr_new_coupon_record_df AS a
WHERE ds = 20231018
  --AND is_hx = 'Y'
  --AND template_remark = '兑换券|菜品券' --兑换券|菜品券
  --AND replace(substr(verifi_time,1,10),'-','') = 20230917
  --AND replace(substr(start_time,1,10),'-','') = 20230915
  --AND activity_id = '4032325'
  AND EXISTS(SELECT 1 FROM st WHERE st.template_id = a.template_id)
  AND activity_id IN ('4015201','9003','9002','9091','9091','4018554','4020330') 
GROUP BY activity_id --活动id
      ,channel
      ,activity_type
;





---北京地区买券发券时间
WITH tb AS (SELECT   parsed_value AS store_no
                    ,get_json_object(items, '$[0].item_code') as dish_unicode
                    ,NVL(parent_id,id) AS template_id
            FROM udi.ods_marketing_coupon_template_df
            LATERAL VIEW explode(split(regexp_replace(shop_ids, '["\\[\\]]', ''), ',')) t as parsed_value
            WHERE ds = 20231018
            --AND name LIKE '%小郡肝%'
            AND parsed_value <> 'null'
)
,st AS (
    SELECT a.store_code
             ,tb.store_no
             ,tb.dish_unicode
             ,tb.template_id --活动关联id
        FROM cmdm.dim_pub_store_basic AS a
        JOIN tb 
          ON a.store_no = tb.store_no
        WHERE a.ds = MAX_PT('cmdm.dim_pub_store_basic')
          AND store_name LIKE '%北京%'
          AND tb.dish_unicode IS NOT NULL
          AND tb.template_id IS NOT NULL

)
SELECT activity_id AS "活动id"
      ,MAX(remark) AS "活动名称"
      ,channel
      ,activity_type
      ,activity_type
      ,COUNT(1) AS "发券数量"
      ,COUNT(DISTINCT mbr_id) AS "会员数量"
      ,SUM(CASE WHEN is_hx = 'Y' THEN 1 ELSE 0 END) AS "核销数量"
      ,SUM(CASE WHEN is_hx = 'Y' THEN 1 ELSE 0 END)/COUNT(1) AS "占比"
FROM edw_prd.dwd_mbr_new_coupon_record_df AS a
WHERE ds = 20231018
  --AND is_hx = 'Y'
  --AND template_remark = '兑换券|菜品券' --兑换券|菜品券
  --AND replace(substr(verifi_time,1,10),'-','') = 20230917
  --AND replace(substr(start_time,1,10),'-','') = 20230915
  --AND activity_id = '4032325'
  AND EXISTS(SELECT 1 FROM st WHERE st.template_id = a.template_id)
  AND activity_id IN ('4032990','4024664','4020485','4031004','4017850','4015769','4018338','5667747489075200')
GROUP BY activity_id --活动id
      ,channel
      ,activity_type
;


---发券前后菜品点击率

WITH tb AS (SELECT   parsed_value AS store_no
                    ,get_json_object(items, '$[0].item_code') as dish_unicode
                    ,NVL(parent_id,id) AS template_id
            FROM udi.ods_marketing_coupon_template_df
            LATERAL VIEW explode(split(regexp_replace(shop_ids, '["\\[\\]]', ''), ',')) t as parsed_value
            WHERE ds = 20231018
            --AND name LIKE '%小郡肝%'
            AND parsed_value <> 'null'
)
,st AS (
    SELECT a.store_code
             ,tb.store_no
             ,tb.dish_unicode
             ,tb.template_id --活动关联id
        FROM cmdm.dim_pub_store_basic AS a
        JOIN tb 
          ON a.store_no = tb.store_no
        WHERE a.ds = MAX_PT('cmdm.dim_pub_store_basic')
          AND store_name LIKE '%北京%'
          AND tb.dish_unicode IS NOT NULL
          AND tb.template_id IS NOT NULL
)
SELECT st.store_code
      --,dish_unicode
      --,REPLACE(SUBSTR(effective_start_time,1,10),'-','') AS effective_start_time --开始时间
      --,REPLACE(SUBSTR(effective_end_time,1,10),'-','') AS effective_end_time   --结束时间
FROM edw_prd.dwd_mbr_new_coupon_record_df AS a
LEFT JOIN st 
       ON st.template_id = a.template_id
WHERE ds = 20231018
  --AND is_hx = 'Y'
  --AND template_remark = '兑换券|菜品券' --兑换券|菜品券
  --AND replace(substr(verifi_time,1,10),'-','') = 20230917
  --AND replace(substr(start_time,1,10),'-','') = 20230915
  --AND activity_id = '4032325'
  AND activity_id IN ('4015201','4018554') 
GROUP BY st.store_code
      --,dish_unicode
      --,REPLACE(SUBSTR(effective_start_time,1,10),'-','') --开始时间
      --,REPLACE(SUBSTR(effective_end_time,1,10),'-','')   --结束时间
;

----dish_unicode 1002299 开始时间 20230510 20230718

----主动发券
WITH tb AS (SELECT a.ds
      ,SUM(a.sale_quantity) AS qty
FROM alg_prd.ods_forecast_dish_sale_pocket_basedata_di AS a
WHERE a.ds >= '20230401'
  AND a.ds < '20230901'
  AND a.dish_unicode = '1002299'
  AND store_code IN ('100644','100656','100668','100692','100704'
             ,'100971','100983','100995','101007','101019','101031'
             ,'101055','101139','101177','101189','101201','102244'
             ,'102836','103014','105224','105309','105329','105406'
             ,'105512','105607','105856','106147','106465','106534'
             ,'106664','106767','106785','107515','107858','107987'
             ,'108056','108128','108309','108630','108679','108786'
             ,'109151','109429','109623','109785','109805','110409'
             ,'110766','110955','112232','112298','112539','112638'
             ,'113096','113268','113559','113668','113956','113966'
             ,'114891','115126','115816','116072','116597','117049'
             ,'117679','117846','118215','118235','119302','119319'
             ,'119486','119561','120163','120441','120601','121222'
             ,'121958','122463','122650','124140')
GROUP BY a.ds)
,tq AS (SELECT a.ds
               ,SUM(a.real_qty) AS tb_qty
         FROM alg_prd.ods_forecast_sale_table_basedata_di AS a
         WHERE a.ds >= '20230401'
           AND a.ds < '20230901'
            AND store_code IN ('100644','100656','100668','100692','100704'
                        ,'100971','100983','100995','101007','101019','101031'
                        ,'101055','101139','101177','101189','101201','102244'
                        ,'102836','103014','105224','105309','105329','105406'
                        ,'105512','105607','105856','106147','106465','106534'
                        ,'106664','106767','106785','107515','107858','107987'
                        ,'108056','108128','108309','108630','108679','108786'
                        ,'109151','109429','109623','109785','109805','110409'
                        ,'110766','110955','112232','112298','112539','112638'
                        ,'113096','113268','113559','113668','113956','113966'
                        ,'114891','115126','115816','116072','116597','117049'
                        ,'117679','117846','118215','118235','119302','119319'
                        ,'119486','119561','120163','120441','120601','121222'
                        ,'121958','122463','122650','124140')
         GROUP BY a.ds
)
SELECT tq.ds
      ,tq.tb_qty
      ,tb.qty
      ,tb.qty/tq.tb_qty
  FROM tq
  JOIN tb
    ON tq.ds = tb.ds
ORDER BY tq.ds 
;


---被动发券
----dish_unicode 30270 30600 43249 86617 开始时间 20230804 20230828

---发券前后菜品点击率

WITH tb AS (SELECT   parsed_value AS store_no
                    ,get_json_object(items, '$[0].item_code') as dish_unicode
                    ,NVL(parent_id,id) AS template_id
            FROM udi.ods_marketing_coupon_template_df
            LATERAL VIEW explode(split(regexp_replace(shop_ids, '["\\[\\]]', ''), ',')) t as parsed_value
            WHERE ds = 20231018
            --AND name LIKE '%小郡肝%'
            AND parsed_value <> 'null'
)
,st AS (
    SELECT a.store_code
             ,tb.store_no
             ,tb.dish_unicode
             ,tb.template_id --活动关联id
        FROM cmdm.dim_pub_store_basic AS a
        JOIN tb 
          ON a.store_no = tb.store_no
        WHERE a.ds = MAX_PT('cmdm.dim_pub_store_basic')
          AND store_name LIKE '%北京%'
          AND tb.dish_unicode IS NOT NULL
          AND tb.template_id IS NOT NULL
)
SELECT st.store_code
      --,dish_unicode
      --,REPLACE(SUBSTR(effective_start_time,1,10),'-','') AS effective_start_time --开始时间
      --,REPLACE(SUBSTR(effective_end_time,1,10),'-','') AS effective_end_time   --结束时间
FROM edw_prd.dwd_mbr_new_coupon_record_df AS a
LEFT JOIN st 
       ON st.template_id = a.template_id
WHERE ds = 20231018
  --AND is_hx = 'Y'
  --AND template_remark = '兑换券|菜品券' --兑换券|菜品券
  --AND replace(substr(verifi_time,1,10),'-','') = 20230917
  --AND replace(substr(start_time,1,10),'-','') = 20230915
  --AND activity_id = '4032325'
  AND activity_id IN ('4024664') 
GROUP BY st.store_code
      --,dish_unicode
      --,REPLACE(SUBSTR(effective_start_time,1,10),'-','') --开始时间
      --,REPLACE(SUBSTR(effective_end_time,1,10),'-','')   --结束时间
;


WITH tb AS (SELECT a.ds
      ,SUM(a.sale_quantity) AS qty
FROM alg_prd.ods_forecast_dish_sale_pocket_basedata_di AS a
WHERE a.ds >= '20230701'
  AND a.ds < '20231001'
  --AND a.dish_unicode IN ('30270','30600','43249','86617')
  AND a.dish_unicode IN ('86617')
  AND store_code IN ('100644','100668','100704','100971','100983','100995'
                            ,'101007','101019','101031','101055','101139','101189'
                            ,'101201','102244','103014','105224','105329','105512'
                            ,'106147','106465','106664','106767','106785','107515'
                            ,'107858','107987','108056','108128','108309','108679'
                            ,'108786','109151','109429','109623','109785','109805'
                            ,'110409','110955','112232','112298','112539','112638'
                            ,'113096','113668','113956','113966','114891','116072'
                            ,'116597','117049','117679','117846','118235','119319'
                            ,'119486','119561','120163','120441','120601','121222'
                            ,'122463','122650','124140')
GROUP BY a.ds)
,tq AS (SELECT a.ds
               ,SUM(a.real_qty) AS tb_qty
         FROM alg_prd.ods_forecast_sale_table_basedata_di AS a
         WHERE  a.ds >= '20230701'
            AND a.ds < '20231001'
            AND store_code IN ('100644','100668','100704','100971','100983','100995'
                            ,'101007','101019','101031','101055','101139','101189'
                            ,'101201','102244','103014','105224','105329','105512'
                            ,'106147','106465','106664','106767','106785','107515'
                            ,'107858','107987','108056','108128','108309','108679'
                            ,'108786','109151','109429','109623','109785','109805'
                            ,'110409','110955','112232','112298','112539','112638'
                            ,'113096','113668','113956','113966','114891','116072'
                            ,'116597','117049','117679','117846','118235','119319'
                            ,'119486','119561','120163','120441','120601','121222'
                            ,'122463','122650','124140')
         GROUP BY a.ds
)
SELECT tq.ds
      ,tq.tb_qty
      ,tb.qty
      ,tb.qty/tq.tb_qty
  FROM tq
  JOIN tb
    ON tq.ds = tb.ds
ORDER BY tq.ds 
;

----五六月份小龙虾活动调研
SELECT mbr_level_code,COUNT(1),SUM(CASE WHEN is_hx = 'Y' THEN 1 ELSE 0 END) AS hx
FROM edw_prd.dwd_mbr_new_coupon_record_df AS a
LEFT JOIN cmdm.dim_mbr_basic AS b
       ON a.mbr_id = b.mbr_id
      AND b.ds = 20230510
WHERE a.ds = 20231018
  AND activity_id = '4015201'
GROUP BY mbr_level_code
;
SELECT mbr_level_code,COUNT(1),SUM(CASE WHEN is_hx = 'Y' THEN 1 ELSE 0 END) AS hx
FROM edw_prd.dwd_mbr_new_coupon_record_df AS a
LEFT JOIN cmdm.dim_mbr_basic AS b
       ON a.mbr_id = b.mbr_id
      AND b.ds = 20230610
WHERE a.ds = 20231018
  AND activity_id = '4018554'
GROUP BY mbr_level_code
;

----4024664	8月抖音直播代金券+菜品 调研
