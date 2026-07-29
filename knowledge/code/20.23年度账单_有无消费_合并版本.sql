-- 中间表
-- 全量会员排名
DROP TABLE alg_prd_dev.wl_mbr_rank_tmp_1128
;

CREATE TABLE alg_prd_dev.wl_mbr_rank_tmp_1128 AS
SELECT  'A' id
        ,mbr_id
        ,mbr_mobile
        ,mbr_level_name
        ,app_pnp_name
        ,reg_time
        ,ROW_NUMBER() OVER (ORDER BY reg_time ASC ) AS reg_rank
        ,DATEDIFF(TO_DATE('20231231','yyyymmdd'),reg_time) AS diff_days
FROM    (
            SELECT  mbr_id
                    ,mbr_mobile
                    ,mbr_level_name
                    ,app_pnp_name
                    ,NVL(reg_time,create_time) AS reg_time
            FROM    cmdm.dim_mbr_basic
            WHERE   ds = MAX_PT('cmdm.dim_mbr_basic')
            AND     mbr_status_code NOT IN ('1','2')
        ) t
;



-- 会员归属门店表
DROP TABLE uat.dws_mbr_belong_df_tmp_1231;
CREATE TABLE uat.dws_mbr_belong_df_tmp_1231 AS
SELECT mbr_belong.mbr_id                   -- 会员ID
     ,TO_DATE('${bizdate}','yyyymmdd')   -- 业务日期
     ,mbr_belong.store_code              -- 归属门店code
     ,dpsb.city_name                     -- 归属门店所在城市
     ,dpsb.province_name                 -- 归属门店所在省份
     ,mbr_belong.consume_cou             -- 归属门店的消费次数
     ,mbr_belong.last_bill_time          -- 在归属门店最近一次消费时间
     ,dpsb.store_name                    -- 归属门店名称
FROM   (SELECT  mbr_id
             ,store_code
             ,consume_cou
             ,last_bill_time
        FROM(   SELECT  mbr_id
                     ,store_code
                     ,consume_cou
                     ,last_bill_time
                     ,ROW_NUMBER() OVER(PARTITION BY mbr_id ORDER BY consume_cou DESC ,last_bill_time DESC ) AS rn
                FROM    (SELECT  mbr_id
                              ,store_code
                              ,COUNT(*) consume_cou
                              ,MAX(bill_time) last_bill_time
                         FROM    edw_prd.dwd_trd_pos_bill_di
                         WHERE   store_type = '大陆'
                           AND     mbr_id IS NOT NULL
                           AND     ds <= '${bizdate}'
                           AND     ds > TO_CHAR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'), -180, 'dd'),'yyyymmdd')
                         GROUP BY mbr_id,store_code
                        ) b
            ) a
        WHERE   a.rn = 1

        UNION ALL

        SELECT  mbr_id
             ,store_code
             ,consume_cou
             ,last_bill_time
        FROM    (SELECT mbr_id
                      ,store_code
                      ,consume_cou
                      ,last_bill_time
                      ,ROW_NUMBER() OVER(PARTITION BY mbr_id ORDER BY consume_cou DESC ,last_bill_time DESC ) AS rn
                 FROM    (SELECT mbr_id
                               ,store_code
                               ,COUNT(*) consume_cou
                               ,MAX(bill_time) last_bill_time
                          FROM    edw_prd.dwd_trd_pos_bill_di
                          WHERE   mbr_id IS NOT NULL
                            AND     store_type = '大陆'
                            AND     pay_status = '2'
                            AND     mbr_id NOT IN
                                    (SELECT DISTINCT  mbr_id
                                     FROM    edw_prd.dwd_trd_pos_bill_di
                                     WHERE   mbr_id IS NOT NULL
                                       AND     store_type = '大陆'
                                       AND     ds <= '${bizdate}'
                                       AND     ds > TO_CHAR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'), -180, 'dd'),'yyyymmdd'))
                            AND     ds <= TO_CHAR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'), -180, 'dd'),'yyyymmdd')
                          GROUP BY mbr_id,store_code
                         ) b
                )a
        WHERE   a.rn = 1) mbr_belong
           LEFT JOIN    (SELECT
                             city_name
                              ,province_name
                              ,store_code
                              ,store_name
                         FROM  cmdm.dim_pub_store_basic_lite
                         WHERE ds = MAX_PT('cmdm.dim_pub_store_basic_lite') ) dpsb
                        on   mbr_belong.store_code = dpsb.store_code;

-- 公共字段 会员生日消费人数&情人节_520_七夕均消费会员数&海底捞有门店的省份数
DROP TABLE IF EXISTS alg_prd_dev.wl_1231_public_field
;

CREATE TABLE alg_prd_dev.wl_1231_public_field AS
WITH t_pos AS 
(
    SELECT  *
    FROM    edw_prd.dwd_trd_pos_bill_di
    WHERE   ds BETWEEN 20221231 AND 20240101
    -- AND     TO_CHAR(bill_time,'yyyy') = '2023'
    AND     TO_CHAR(bill_time,'yyyymmdd') BETWEEN 20230101 AND 20231207
    AND     mbr_id IS NOT NULL
    AND     mbr_id != ''
    AND     store_type = '大陆'
    AND     pay_status = 2
    AND     sales_mode = 1
)
,t_order AS 
(
    SELECT  pos_id --剔除退赠免
            ,dish_code
            ,REPLACE(REPLACE(dish_full_name,'(个)',''),'（个）','') AS dish_full_name
            ,quantity
    FROM    edw_prd.dwd_trd_order_di
    WHERE   ds BETWEEN 20221231 AND 20240101
    AND     (is_combo_detail IS NULL OR is_combo_detail = 'N') --剔除套餐明细数据
    AND     NVL(dish_abnormal_status,'') NOT IN ('retreat')
    AND     dish_type IN (1,3)
    AND     !(
                dish_name LIKE '%小料%'
                OR      dish_name LIKE '%看台%'
    )
)
--在海底捞过生日
SELECT  'A' AS id
        ,COUNT(DISTINCT mbr_id) 会员生日消费人数
        ,2125 情人节_520_七夕均消费会员数
        ,29 海底捞有门店的省份数
FROM    (
            SELECT  t1.mbr_id
            FROM    t_pos t1
            LEFT JOIN   (
                            SELECT  mbr_id
                                    ,birthday_solar
                            FROM    cmdm.dim_mbr_basic
                            WHERE   ds = MAX_PT('cmdm.dim_mbr_basic')
                        ) t2
            ON      t1.mbr_id = t2.mbr_id
            WHERE   TO_CHAR(bill_time,'mmdd') = TO_CHAR(t2.birthday_solar,'mmdd')
            UNION ALL
            SELECT  t_pos.mbr_id
            FROM    t_pos
            INNER JOIN  (
                            SELECT  *
                            FROM    t_order
                            WHERE   dish_full_name = '长寿面'
                        ) t2
            ON      t_pos.pos_id = t2.pos_id
        ) t
;


--  计算菜品,新品尝鲜过的top5 等指标
DROP TABLE IF EXISTS alg_prd_dev.wl_1123_most_tb ;

CREATE TABLE alg_prd_dev.wl_1123_most_tb AS 
WITH t_pos AS 
(
    SELECT  *
    FROM    edw_prd.dwd_trd_pos_bill_di
    WHERE   ds BETWEEN 20221231 AND 20240101
    -- AND     TO_CHAR(bill_time,'yyyy') = '2023'
    AND     TO_CHAR(bill_time,'yyyymmdd') BETWEEN 20230101 AND 20231207
    AND     mbr_id IS NOT NULL
    AND     mbr_id != ''
    AND     store_type = '大陆'
    AND     pay_status = 2
    AND     sales_mode = 1
)
,t_order AS 
(
    SELECT  pos_id --剔除退赠免
            ,dish_code
            ,REPLACE(REPLACE(dish_full_name,'(个)',''),'（个）','') AS dish_full_name
            ,quantity
    FROM    edw_prd.dwd_trd_order_di
    WHERE   ds BETWEEN 20221231 AND 20240101
    AND     NVL(dish_abnormal_status,'') NOT IN ('retreat')
    AND     dish_type IN (1,3)
    AND     !(
                dish_name LIKE '%小料%'
                OR      dish_name LIKE '%看台%'
    )
)
SELECT  t3.mbr_id
        ,t3.most_store_name
        ,t4.most_dish_name
        ,t4.most_dish_num -- 四季度
        ,MAX(IF(t5.quarter_type = 'Q1',t5.most_dish_name,NULL)) AS Q1_most_dish_name
        ,MAX(IF(t5.quarter_type = 'Q2',t5.most_dish_name,NULL)) AS Q2_most_dish_name
        ,MAX(IF(t5.quarter_type = 'Q3',t5.most_dish_name,NULL)) AS Q3_most_dish_name
        ,MAX(IF(t5.quarter_type = 'Q4',t5.most_dish_name,NULL)) AS Q4_most_dish_name
        ,t6.new_dish_top5
FROM    (
            SELECT  'A' id
                    ,mbr_id
                    ,store_name AS most_store_name
            FROM    (
                        SELECT  mbr_id
                                ,store_name
                                ,ROW_NUMBER() OVER (PARTITION BY mbr_id ORDER BY cnt DESC,sum_bill_money DESC ) AS rn1
                        FROM    (
                                    SELECT  mbr_id
                                            ,store_name
                                            ,COUNT(DISTINCT pos_id) AS cnt
                                            ,SUM(actual_bill_money) AS sum_bill_money
                                    FROM    t_pos
                                    GROUP BY mbr_id
                                             ,store_name
                                ) t
                    ) t
            WHERE   rn1 = 1
        ) t3
LEFT OUTER JOIN (
                    --会员点击最多菜品名称	会员点击最多菜品名称数量
                    SELECT  mbr_id
                            ,dish_name AS most_dish_name
                            ,dish_num AS most_dish_num
                    FROM    (
                                SELECT  mbr_id
                                        ,dish_full_name dish_name
                                        ,dish_num
                                        ,ROW_NUMBER() OVER (PARTITION BY mbr_id ORDER BY dish_num DESC ) AS rn1
                                FROM    (
                                            SELECT  t_pos.mbr_id
                                                    ,t_order.dish_full_name
                                                    ,SUM(quantity) AS dish_num
                                            FROM    t_pos
                                            INNER JOIN t_order
                                            ON      t_pos.pos_id = t_order.pos_id
                                            GROUP BY t_pos.mbr_id
                                                     ,t_order.dish_full_name
                                        ) t
                            ) t
                    WHERE   rn1 = 1
                ) t4
ON      t3.mbr_id = t4.mbr_id
LEFT OUTER JOIN (
                    --四个季度:会员点击最多菜品名称	会员点击最多菜品名称数量
                    SELECT  mbr_id
                            ,quarter_type
                            ,dish_name AS most_dish_name
                            ,dish_num AS most_dish_num
                    FROM    (
                                SELECT  mbr_id
                                        ,quarter_type
                                        ,dish_full_name dish_name
                                        ,dish_num
                                        ,ROW_NUMBER() OVER (PARTITION BY mbr_id,quarter_type ORDER BY dish_num DESC ) AS rn1
                                FROM    (
                                            SELECT  t_pos.mbr_id
                                                    ,quarter_type
                                                    ,t_order.dish_full_name
                                                    ,SUM(quantity) AS dish_num
                                            FROM    (
                                                        SELECT  *
                                                                ,CASE   WHEN TO_CHAR(bill_time,'yyyymm') BETWEEN '202301' AND '202303' THEN 'Q1'
                                                                        WHEN TO_CHAR(bill_time,'yyyymm') BETWEEN '202304' AND '202306' THEN 'Q2'
                                                                        WHEN TO_CHAR(bill_time,'yyyymm') BETWEEN '202307' AND '202309' THEN 'Q3'
                                                                        WHEN TO_CHAR(bill_time,'yyyymm') BETWEEN '202310' AND '202312' THEN 'Q4'
                                                                END AS quarter_type
                                                        FROM    t_pos
                                                    ) t_pos
                                            LEFT JOIN t_order
                                            ON      t_pos.pos_id = t_order.pos_id
                                            GROUP BY t_pos.mbr_id
                                                     ,quarter_type
                                                     ,t_order.dish_full_name
                                        ) t
                            ) t
                    WHERE   rn1 = 1
                ) t5
ON      t3.mbr_id = t5.mbr_id
LEFT OUTER JOIN (
                    --新品尝鲜过的top5
                    SELECT  mbr_id
                            ,CONCAT_WS(',',COLLECT_SET(dish_name)) AS new_dish_top5
                    FROM    (
                                SELECT  mbr_id
                                        ,dish_name
                                        ,dish_num
                                        ,ROW_NUMBER() OVER (PARTITION BY mbr_id ORDER BY dish_num DESC ) rk1
                                FROM    (
                                            SELECT  t_pos.mbr_id
                                                    ,t_order.dish_full_name dish_name
                                                    ,SUM(quantity) AS dish_num
                                            FROM    t_pos
                                            INNER JOIN t_order
                                            ON      t_pos.pos_id = t_order.pos_id
                                            INNER JOIN  (
                                                            SELECT  DISTINCT dish_code
                                                            FROM    UAT.new_dish_2023_tmp
                                                        ) dish_tmp
                                            ON      t_order.dish_code = dish_tmp.dish_code
                                            GROUP BY t_pos.mbr_id
                                                     ,t_order.dish_full_name
                                        ) t
                            ) t
                    WHERE   rk1 <= 5
                    GROUP BY mbr_id
                ) t6
ON      t3.mbr_id = t6.mbr_id
GROUP BY t3.mbr_id
         ,t3.most_store_name
         ,t4.most_dish_name
         ,t4.most_dish_num
         ,t6.new_dish_top5
;


-- 计算全国, 省份, 城市排名 等指标
DROP TABLE IF EXISTS alg_prd_dev.wl_rk_20231123_tmp;
CREATE TABLE alg_prd_dev.wl_rk_20231123_tmp  AS 
WITH t_pos AS 
(
    SELECT  *
    FROM    edw_prd.dwd_trd_pos_bill_di
    WHERE   ds BETWEEN 20221231 AND 20240101
    -- AND     TO_CHAR(bill_time,'yyyy') = '2023'
    AND     TO_CHAR(bill_time,'yyyymmdd') BETWEEN 20230101 AND 20231207
    AND     mbr_id IS NOT NULL
    AND     mbr_id != ''
    AND     store_type = '大陆'
    AND     pay_status = 2
    AND     sales_mode = 1
    AND     actual_bill_money >= 0
)
,mbr_num_total AS 
(
    SELECT  'A' AS id
            ,COUNT(DISTINCT mbr_id) mbr_num_total
    FROM    cmdm.dim_mbr_basic
    WHERE   ds = MAX_PT('cmdm.dim_mbr_basic')
    AND     mbr_status_code not IN  ('1','2')
)
,tmp_rk AS 
(
    SELECT  t1.mbr_id
            ,country_name
            ,province_name
            ,city_name
            ,SUM(actual_bill_money) AS sum_bill_money
            ,COUNT(DISTINCT pos_id) AS pos_num
    FROM    t_pos t1
    INNER JOIN alg_prd_dev.wl_mbr_rank_tmp_1128 dim_mbr
    ON t1.mbr_id = dim_mbr.mbr_id
    LEFT JOIN   (
                    SELECT  mbr_id mbr_id_1
                            ,'中国' country_name
                            , province_name
                            , city_name
                    FROM    uat.dws_mbr_belong_df_tmp_1231
                    --WHERE   ds = MAX_PT('edw_prd.dws_mbr_belong_df')
                ) t2
    ON      t1.mbr_id = t2.mbr_id_1
    GROUP BY t1.mbr_id
            ,country_name
            ,province_name
            ,city_name
) -- 全国
SELECT  '全国' AS rk_type
        ,mbr_id
        ,country_name
        ,country_name_rk
        ,sum_bill_money
        ,pos_num
        ,mbr_num_total
        ,CONCAT(regexp_extract((1 - ( country_name_rk / mbr_num_total ))*100,'([0-9]*.[0-9])',1),'%') rk_rate
FROM    (
            SELECT  mbr_id
                    ,country_name
                    ,ROW_NUMBER() OVER (PARTITION BY country_name ORDER BY sum_bill_money DESC ,pos_num DESC ) country_name_rk
                    ,sum_bill_money
                    ,pos_num
                    ,'A' AS id
            FROM    (
                        SELECT  mbr_id
                                ,country_name
                                ,SUM(sum_bill_money) AS sum_bill_money
                                ,SUM(pos_num) AS pos_num
                        FROM    tmp_rk
                        GROUP BY mbr_id
                                 ,country_name
                    ) t
        ) t1
LEFT OUTER JOIN mbr_num_total t2
ON      t1.id = t2.id
UNION ALL    -- 省份
SELECT  '省份' AS rk_type
        ,mbr_id
        ,province_name
        ,province_name_rk
        ,sum_bill_money
        ,pos_num
        ,mbr_num_total
        ,CONCAT(regexp_extract((1 - ( province_name_rk / mbr_num_total ))*100,'([0-9]*.[0-9])',1),'%') rk_rate
FROM    (
            SELECT  mbr_id
                    ,province_name
                    ,ROW_NUMBER() OVER (PARTITION BY province_name ORDER BY sum_bill_money DESC ,pos_num DESC ) province_name_rk
                    ,sum_bill_money
                    ,pos_num
                    ,'A' AS id
            FROM    (
                        SELECT  mbr_id
                                ,province_name
                                ,SUM(sum_bill_money) AS sum_bill_money
                                ,SUM(pos_num) AS pos_num
                        FROM    tmp_rk
                        GROUP BY mbr_id
                                 ,province_name
                    ) t
        ) t1
LEFT OUTER JOIN mbr_num_total t2
ON      t1.id = t2.id    -- 全国
UNION ALL
SELECT  '城市' AS rk_type
        ,mbr_id
        ,city_name
        ,city_name_rk
        ,sum_bill_money
        ,pos_num
        ,mbr_num_total
        ,CONCAT(regexp_extract((1 - ( city_name_rk / mbr_num_total ))*100,'([0-9]*.[0-9])',1),'%') rk_rate
FROM    (
            SELECT  mbr_id
                    ,city_name
                    ,ROW_NUMBER() OVER (PARTITION BY city_name ORDER BY sum_bill_money DESC ,pos_num DESC ) city_name_rk
                    ,sum_bill_money
                    ,pos_num
                    ,'A' AS id
            FROM    (
                        SELECT  mbr_id
                                ,city_name
                                ,SUM(sum_bill_money) AS sum_bill_money
                                ,SUM(pos_num) AS pos_num
                        FROM    tmp_rk
                        GROUP BY mbr_id
                                 ,city_name
                    ) t
        ) t1
LEFT OUTER JOIN mbr_num_total t2
ON      t1.id = t2.id
;


-- 结果表: 23年度账单_有无消费_合并结果表
DROP TABLE IF EXISTS alg_prd_dev.2023_annual_1231_all ;
CREATE TABLE alg_prd_dev.2023_annual_1231_all AS 
WITH pos_tb AS 
(
    SELECT  *
    FROM    edw_prd.dwd_trd_pos_bill_di
    WHERE   ds BETWEEN 20221231 AND 20240101
    -- AND     TO_CHAR(bill_time,'yyyy') = '2023'
    AND     TO_CHAR(bill_time,'yyyymmdd') BETWEEN 20230101 AND 20231207
    AND     mbr_id IS NOT NULL
    AND     mbr_id != ''
    AND     store_type = '大陆'
    AND     pay_status = 2
    AND     sales_mode = 1
    AND     actual_bill_money >= 0
) 
-- 会员id	注册时间	第多少位会员	陪伴天数	
-- 消费次数（仅堂食）	消费金额（实收）	全国排名	省份排名	城市排名	全国打败比例	累计实付金额	平均就餐人数	消费省份数	
-- 海底捞有门店的省份数	有门店省份占比	消费城市数	消费门店数	
-- 最多消费门店名	最高一次消费金额	最晚消费时间	最晚消费时间段	
-- 消费时间段内的消费次数	情人节、520、七夕均消费会员数	会员生日消费人数	--是否生日消费	
-- 第一季度最爱菜品	第二季度最爱菜品	第三季度最爱菜品	第四季度最爱菜品	全年最爱菜品	全年最爱菜品的消费次数	新品尝鲜过的top5	
-- 新年签	平均账单金额
SELECT  dim_mbr.mbr_id 会员ID
        ,dim_mbr.reg_time 注册时间
        ,dim_mbr.reg_rank 第多少位会员
        ,dim_mbr.diff_days 陪伴天数
        ,NVL(pos.pos_num,0) 2023年消费次数_仅堂食
        ,ROUND(NVL(pos.sum_bill_money,0),2) 消费金额_实收
        ,NVL(country_name_rk.country_name_rk,0) 全国排名
        ,province_name_rk.province_name 省份
        ,province_name_rk.province_name_rk 省份排名
        ,city_name_rk.city_name 城市
        ,city_name_rk.city_name_rk 城市排名
        ,country_name_rk.rk_rate 全国打败比例
        ,NVL(total_receipt_amt,0) 累计实付金额
        ,ROUND(pos.avg_person,0) 平均就餐人数
        ,pos.bill_province_num 消费省份数
        ,public_field.海底捞有门店的省份数
        ,CONCAT(REGEXP_EXTRACT((pos.bill_province_num / hdl_province_num) * 100,'([0-9]*.[0-9])',1),'%') 有门店省份占比
        ,pos.bill_city_num 消费城市数
        ,pos.bill_store_num 消费门店数
        ,most_tb.most_store_name 最多消费门店名
        ,ROUND(pos.max_bill_money,2) 最高一次消费金额
        ,last_comsume_time.latest_bill_time 最晚消费时间
        ,last_comsume_time.bill_time_range 最晚消费时间段
        ,last_comsume_time.bill_time_num 消费时间段内的消费次数
        ,public_field.情人节_520_七夕均消费会员数
        ,public_field.会员生日消费人数
        ,most_tb.Q1_most_dish_name 第一季度最爱菜品
        ,most_tb.Q2_most_dish_name 第二季度最爱菜品
        ,most_tb.Q3_most_dish_name 第三季度最爱菜品
        ,most_tb.Q4_most_dish_name 第四季度最爱菜品
        ,most_tb.most_dish_name 全年最爱菜品
        ,most_tb.most_dish_num 全年最爱菜品的消费次数
        ,most_tb.new_dish_top5 新品尝鲜过的top5
        ,CAST((NVL(SUBSTR(pos.mbr_id,-1),0) % 5) + 1 AS INT) 新年签
        ,ROUND(NVL(pos.sum_bill_money / pos.pos_num,0),2) 平均账单金额
FROM    alg_prd_dev.wl_mbr_rank_tmp_1128 dim_mbr
LEFT JOIN   (
                SELECT  'A' AS id
                        ,t1.mbr_id
                        ,COUNT(DISTINCT pos_id) AS pos_num
                        ,SUM(actual_bill_money) AS sum_bill_money
                        ,MAX(actual_bill_money) AS max_bill_money
                        ,SUM(t4.quantity) / COUNT(DISTINCT pos_id) AS avg_person
                        ,COUNT(DISTINCT t2.province_name) AS bill_province_num
                        ,COUNT(DISTINCT t2.city_name) AS bill_city_num
                        ,COUNT(DISTINCT t2.store_code) AS bill_store_num
                        ,CONCAT_WS(',',COLLECT_SET(t2.city_name)) AS city_name_array
                FROM    pos_tb t1
                LEFT JOIN   (
                                SELECT  mbr_id
                                        ,birthday_solar
                                FROM    cmdm.dim_mbr_basic
                                WHERE   ds = MAX_PT('cmdm.dim_mbr_basic')
                            ) t2
                ON      t1.mbr_id = t2.mbr_id
                LEFT JOIN   (
                                SELECT  store_code
                                        ,city_name
                                        ,province_name
                                FROM    cmdm.dim_pub_store_basic
                                WHERE   ds = MAX_PT('cmdm.dim_pub_store_basic')
                            ) t2
                ON      t1.store_code = t2.store_code
                LEFT JOIN   (
                                SELECT  pos_id pos_id_1
                                        ,SUM(quantity) quantity
                                FROM    edw_prd.dwd_trd_order_di
                                WHERE   ds >= '20221231'
                                AND     (
                                            is_combo_detail IS NULL
                                            OR      is_combo_detail = 'N'
                                ) --剔除套餐明细数据
                                AND     dish_type IN ('1','3')
                                AND     NVL(dish_abnormal_status,'') NOT IN ('retreat')
                                AND     dish_name LIKE '%小料%'
                                GROUP BY pos_id
                            ) t4
                ON      t1.pos_id = t4.pos_id_1
                GROUP BY t1.mbr_id
            ) pos
ON      dim_mbr.mbr_id = pos.mbr_id
LEFT JOIN alg_prd_dev.wl_1123_most_tb most_tb
ON      pos.mbr_id = most_tb.mbr_id
LEFT JOIN alg_prd_dev.wl_1231_public_field public_field
ON      dim_mbr.id = public_field.id
LEFT JOIN   (
                SELECT  mbr_id
                        ,country_name_rk
                        ,rk_rate
                FROM    alg_prd_dev.wl_rk_20231123_tmp
                WHERE   rk_type = '全国'
            ) country_name_rk
ON      pos.mbr_id = country_name_rk.mbr_id
LEFT JOIN   (
                SELECT  mbr_id
                        ,province_name
                        ,province_name_rk
                FROM    (
                            SELECT  mbr_id
                                    ,country_name province_name
                                    ,country_name_rk province_name_rk
                                    ,rk_rate
                                    ,ROW_NUMBER() OVER (PARTITION BY mbr_id ORDER BY country_name_rk ASC,sum_bill_money DESC,pos_num DESC ) rk1
                            FROM    alg_prd_dev.wl_rk_20231123_tmp
                            WHERE   rk_type = '省份'
                        ) t
                WHERE   rk1 = 1
            ) province_name_rk
ON      pos.mbr_id = province_name_rk.mbr_id
LEFT JOIN   (
                SELECT  mbr_id
                        ,city_name
                        ,city_name_rk
                FROM    (
                            SELECT  mbr_id
                                    ,country_name city_name
                                    ,country_name_rk city_name_rk
                                    ,rk_rate
                                    ,ROW_NUMBER() OVER (PARTITION BY mbr_id ORDER BY country_name_rk ASC,sum_bill_money DESC,pos_num DESC ) rk1
                            FROM    alg_prd_dev.wl_rk_20231123_tmp
                            WHERE   rk_type = '城市'
                        ) t
                WHERE   rk1 = 1
            ) city_name_rk
ON      pos.mbr_id = city_name_rk.mbr_id
LEFT JOIN   (
                SELECT  customer_key AS mbr_id
                        ,SUM(receipt_amt) AS total_receipt_amt
                FROM    udi.ods_trade_order_main_di
                WHERE   ds = MAX_PT('udi.ods_trade_order_main_di')
                GROUP BY customer_key
            ) total_receipt_amt
ON      pos.mbr_id = total_receipt_amt.mbr_id
LEFT JOIN   (
                -- 海底捞有门店的省份数
                SELECT  'A' id
                        ,COUNT(DISTINCT province_name) hdl_province_num
                FROM    cmdm.dim_pub_store_basic
                WHERE   ds = MAX_PT('cmdm.dim_pub_store_basic')
                AND     store_status_name = '营业'
                AND     country_name = '中国'
            ) hdl_province_num
ON      pos.id = hdl_province_num.id
LEFT JOIN   (
                SELECT  t1.mbr_id
                        ,t1.bill_time_range
                        ,t1.latest_bill_time
                        ,t2.bill_time_num
                FROM    (
                            SELECT  mbr_id
                                    ,CASE   WHEN TO_CHAR(DATEADD(bill_time,16,'hh'),'hhmi') BETWEEN '1330' AND '2359'
                                                OR TO_CHAR(DATEADD(bill_time,16,'hh'),'hhmi') = '0000' THEN '晚21:30-次日8:00'
                                            WHEN TO_CHAR(DATEADD(bill_time,16,'hh'),'hhmi') BETWEEN '0900' AND '1330' THEN '晚17:00-晚21:30'
                                            ELSE NULL
                                    END AS bill_time_range
                                    ,bill_time AS latest_bill_time
                            FROM    (
                                        SELECT  mbr_id
                                                ,bill_time
                                                ,ROW_NUMBER() OVER (PARTITION BY mbr_id ORDER BY TO_CHAR(DATEADD(bill_time,16,'hh'),'hhmiss') DESC ) AS rn1
                                        FROM    pos_tb
                                    ) t
                            WHERE   rn1 = 1
                        ) t1
                LEFT JOIN   (
                                SELECT  mbr_id
                                        ,CASE   WHEN TO_CHAR(DATEADD(bill_time,16,'hh'),'hhmi') BETWEEN '1330' AND '2359'
                                                    OR TO_CHAR(DATEADD(bill_time,16,'hh'),'hhmi') = '0000' THEN '晚21:30-次日8:00' -- WHEN TO_CHAR(DATEADD(bill_time,16,'hh'),'hhmi') BETWEEN '0900' AND '1330' THEN '晚17:00-晚21:30'
                                                ELSE NULL
                                        END AS bill_time_range
                                        ,COUNT(DISTINCT pos_id) bill_time_num
                                FROM    pos_tb
                                GROUP BY mbr_id
                                         ,CASE   WHEN TO_CHAR(DATEADD(bill_time,16,'hh'),'hhmi') BETWEEN '1330' AND '2359'
                                                     OR TO_CHAR(DATEADD(bill_time,16,'hh'),'hhmi') = '0000' THEN '晚21:30-次日8:00' -- WHEN TO_CHAR(DATEADD(bill_time,16,'hh'),'hhmi') BETWEEN '0900' AND '1330' THEN '晚17:00-晚21:30'
                                                 ELSE NULL
                                         END
                            ) t2
                ON      t1.mbr_id = t2.mbr_id
                AND     t1.bill_time_range = t2.bill_time_range
            ) last_comsume_time
ON      pos.mbr_id = last_comsume_time.mbr_id
;
