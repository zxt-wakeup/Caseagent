--@exclude_input=udi.ods_supc_gyl_t_hi_order_item_hh_df
--@exclude_input=udi.ods_supc_gyl_t_hi_order_hh_df
--@exclude_input=argo_2.dwd_jxc_material_grading_wi_df
--@exclude_input=udi.ods_chain_mara_df
--@exclude_input=argo_2.dwd_algo_material_recommend_check_df
--@exclude_input=udi.ods_chain_scm_inventory_count_details_df
--@exclude_input=cmdm.dim_pub_store_basic
--odps sql 
--********************************************************************--
--create time:2025-10-17 16:21:11
--********************************************************************--

-- CREATE TABLE IF NOT EXISTS argo_2.dwd_algo_material_strategy_optimize_df(
-- 	store_code STRING COMMENT '门店编码',
-- 	 pos_store_id STRING COMMENT 'pos的门店id',
-- 	 store_name STRING COMMENT '门店名称',
-- 	 material_code STRING COMMENT '物料编码',
-- 	 material_name STRING COMMENT '物料名称',
-- 	 parent_category_id STRING COMMENT '物料类别',
-- 	 parent_category_name STRING COMMENT '物料类别名称',
-- 	 biz_date STRING COMMENT '业务日期',
-- 	 material_qty FLOAT COMMENT '预测销量',
-- 	 is_rate_30 DOUBLE COMMENT '历史一个月采纳率',
-- 	 is_low_rate INT COMMENT '是否低采纳率0.3',
-- 	 avg_sale DOUBLE COMMENT '近7日均销',
-- 	 inventory DOUBLE COMMENT '海豹库存',
-- 	 order_date_real_order DOUBLE COMMENT '订货日实际下单数',
-- 	 is_trust_1 INT COMMENT '库存大于3倍参考日均销并定1倍参考日均销',
-- 	 inventory_date STRING COMMENT '最近盘点日期',
-- 	 days_difference INT COMMENT '距上次盘点天数',
-- 	 safe_day STRING COMMENT '保质期',
-- 	 is_safe_difference INT COMMENT '短保质期未盘点',
-- 	 is_inventory_trust INT COMMENT '库存是否可信',
-- 	 is_short_article INT COMMENT '是否超短保品',
-- 	 order_count STRING COMMENT '历史一个月高频下单数量',
-- 	 order_details STRING COMMENT '历史一个月下单明细数量',
-- 	 is_low_sales INT COMMENT '是否低销品',
-- 	 unit_no STRING COMMENT '门店近期开货单位编码',
-- 	 unit_name STRING COMMENT '门店近期开货单位名称'
-- ) 
-- COMMENT '门店物料开货优化基础信息表'
-- PARTITIONED BY
-- (
--   ds string comment '日期'
-- );


WITH ma_lat AS (
    SELECT st.store_code
        ,st.store_name
        ,a.pos_store_id
        ,a.material_code
        ,a.material_name
        ,b.parent_category_id
        ,b.parent_category_name
        ,biz_date
        ,forecast_qty AS material_qty
    FROM (
        select *
        from argo_2.ads_forecast_dish_sale_data_df
        where ds = '${bizdate}'
            and biz_date = TO_CHAR(DATEADD(TO_DATE(ds,'yyyymmdd'),2,'dd'),'yyyymmdd')
    ) AS a 
    JOIN (
        select *
        from argo_2.ads_algo_gyl_base_organization_day_df
        where ds = MAX_PT('argo_2.ads_algo_gyl_base_organization_day_df') 
    )AS st
    ON a.pos_store_id = st.pos_store_id
    LEFT JOIN (
        SELECT material_code
            ,parent_category_id
            ,MAX(parent_category_name) AS parent_category_name
        FROM argo_2.dwd_jxc_material_grading_df
        WHERE ds = MAX_PT('argo_2.dwd_jxc_material_grading_df')
        GROUP BY material_code
            ,parent_category_id
    ) AS b
    ON a.material_code = b.material_code
),
kh AS (
    SELECT shop_id as pos_store_id
        ,material_code
        ,SUM(IF(order_date_recommend_byyy = order_date_real_order,1,0))/COUNT(1) AS cnl
    FROM argo_2.dwd_jxc_order_sale_stock_all_index_df AS a
    WHERE ds >= '${bizdate_30}'
    GROUP BY shop_id
        ,material_code
)
select * from pos_store_id = '4999FD4A04C64452000163E32A492018'
and material_code = '3001445';

,
kh1 AS (
    SELECT shop_id as pos_store_id
        ,material_code
        ,max(avg_sale) avg_sale --近7日均销
        ,max(inventory) inventory --海豹库存 customer_code
        ,max(customer_code) customer_code
        ,max(order_date_real_order) order_date_real_order --订货日实际下单数
    FROM argo_2.dwd_jxc_order_sale_stock_all_index_df
    WHERE ds = MAX_PT('argo_2.dwd_jxc_order_sale_stock_all_index_df') 
    group by shop_id
        ,material_code
),
--盘点数据
inventory_count AS (
    SELECT 
        shop_id,material_code,
        MAX(REPLACE(SUBSTR(inventory_date,1,10),'-','')) AS inventory_date,
        DATEDIFF(
            TO_DATE(REPLACE(SUBSTR('${bizdate}',1,10),'-',''), 'yyyyMMdd'), 
            TO_DATE(MAX(REPLACE(SUBSTR(inventory_date,1,10),'-','')), 'yyyyMMdd')
        ) AS days_difference --距上次盘点天数
    FROM udi.ods_chain_scm_inventory_count_details_df
    WHERE ds = '${bizdate_1}' 
    GROUP BY shop_id,material_code
),
cytj_out2 AS (
    SELECT 
        a.shop_id as pos_store_id
        ,a.store_code     --门店编码
        ,a.material_code  --物料编码
        ,a.real_order     --实际下单数
        ,WEEKDAY(TO_DATE(TO_CHAR(DATEADD(TO_DATE(SUBSTR(b.ds,1,8),'yyyymmdd'),2,'dd'),'yyyymmdd'),'yyyymmdd')) AS week_day  --用货日 
        ,b.recent_order_forbid_date_cnt     --备货天数
        ,WEEKDAY(TO_DATE(TO_CHAR(DATEADD(TO_DATE(SUBSTR(b.ds,1,8),'yyyymmdd'),CAST(b.recent_order_forbid_date_cnt + 2 AS BIGINT ),'dd'),'yyyymmdd'),'yyyymmdd')) AS week_day_new  --备货用货日 
        ,b.ds
    FROM (
        select *
        from argo_2.dwd_jxc_order_sale_stock_all_index_df 
        where ds >= '${bizdate_30}'
            AND real_order > 0
    ) AS a
    JOIN (
        select *
        from argo_2.dwd_algo_material_recommend_check_df
        where SUBSTR(ds,1,8) >= '${bizdate_30}'
            AND ds LIKE '%15'
            AND recent_order_forbid_date_cnt > 0
            AND recent_order_forbid_date_cnt <= 7 --只看备货天数<=7天的
    ) AS b
    ON a.shop_id = b.shop_id
        AND a.material_code = b.material_code 
        and SUBSTR(b.ds,1,8) = TO_CHAR(DATEADD(TO_DATE(a.ds,'yyyymmdd'),1,'dd'),'yyyymmdd')
),
cytj_out1 AS (
    SELECT pos_store_id
        ,store_code     --门店编码
        ,material_code  --物料编码
        ,real_order     --实际下单数
        ,week_day  --用货日 
        ,recent_order_forbid_date_cnt     --备货天数
        ,CASE 
                WHEN week_day = 0 AND recent_order_forbid_date_cnt <= 4  THEN '"'|| recent_order_forbid_date_cnt || ',' || 0  ||'"' --周一 0123 456
                WHEN week_day = 0 AND recent_order_forbid_date_cnt  > 4  THEN '"'||4 || ',' || recent_order_forbid_date_cnt - 4  ||'"'            
                WHEN week_day = 1 AND recent_order_forbid_date_cnt <= 3  THEN '"'|| recent_order_forbid_date_cnt || ',' || 0  ||'"'--周二 123 456 0
                WHEN week_day = 1 AND recent_order_forbid_date_cnt  > 3  AND recent_order_forbid_date_cnt <= 6  THEN '"'|| 3 || ',' || recent_order_forbid_date_cnt - 3  ||'"'
                WHEN week_day = 1 AND recent_order_forbid_date_cnt  = 7  THEN '"'|| 4 || ',' || 3  ||'"'                   
                WHEN week_day = 2 AND recent_order_forbid_date_cnt <= 2  THEN '"'|| recent_order_forbid_date_cnt || ',' || 0  ||'"'--周三 23 456 01     
                WHEN week_day = 2 AND recent_order_forbid_date_cnt  > 2 AND recent_order_forbid_date_cnt  <= 5  THEN '"'|| 2 || ',' || recent_order_forbid_date_cnt - 2  ||'"'
                WHEN week_day = 2 AND recent_order_forbid_date_cnt  > 5  THEN '"'|| recent_order_forbid_date_cnt - 3 || ',' || 3  ||'"'                       
                WHEN week_day = 3 AND recent_order_forbid_date_cnt = 1  THEN '"'|| 1 || ',' || 0 ||'"'--周四 3 456 012 
                WHEN week_day = 3 AND recent_order_forbid_date_cnt > 1 AND recent_order_forbid_date_cnt  <= 4  THEN '"'|| 1 || ',' || recent_order_forbid_date_cnt - 1  ||'"'
                WHEN week_day = 3 AND recent_order_forbid_date_cnt > 4  THEN '"'|| recent_order_forbid_date_cnt - 3 || ',' || 3  ||'"'                   
                WHEN week_day = 4 AND recent_order_forbid_date_cnt <= 3  THEN '"'|| 0 || ',' || recent_order_forbid_date_cnt  ||'"'--周五 456 0123   
                WHEN week_day = 4 AND recent_order_forbid_date_cnt > 3   THEN '"'|| recent_order_forbid_date_cnt - 3 || ',' || 3  ||'"'                     
                WHEN week_day = 5 AND recent_order_forbid_date_cnt <= 2  THEN '"'|| 0 || ',' || recent_order_forbid_date_cnt  ||'"'--周六 56 0123 4   
                WHEN week_day = 5 AND recent_order_forbid_date_cnt > 2 AND recent_order_forbid_date_cnt  <= 6 THEN '"'|| recent_order_forbid_date_cnt - 2 || ',' || 2  ||'"'
                WHEN week_day = 5 AND recent_order_forbid_date_cnt = 7  THEN '"'|| 4 || ',' || 3  ||'"'                        
                WHEN week_day = 6 AND recent_order_forbid_date_cnt = 1  THEN '"'|| 0 || ',' || 1  ||'"'--周天 6 0123 45
                WHEN week_day = 6 AND recent_order_forbid_date_cnt > 1 AND recent_order_forbid_date_cnt  <= 5 THEN '"'|| recent_order_forbid_date_cnt - 1 || ',' || 1  ||'"'
                WHEN week_day = 6 AND recent_order_forbid_date_cnt > 5  THEN '"'|| 4 || ',' || recent_order_forbid_date_cnt - 4  ||'"'
            ELSE '"' ||'NULL' || ',' || 'NULL'  ||'"'
            END AS c_k
FROM cytj_out2
),
cytj_ck_z AS (
    SELECT a.pos_store_id
        ,a.material_code
        ,'{' || WM_CONCAT(',', a.c_k || ':"' || a.real_order || ',' || ROUND(a.real_order_cnt/b.real_order_cnt_z,4) || '"') || '}' AS c_k_v
    FROM (
        SELECT pos_store_id     --门店编码
            ,material_code  --物料编码
            ,row_number() OVER (PARTITION BY pos_store_id,material_code,c_k ORDER BY real_order_cnt DESC) AS rn
            ,c_k
            ,real_order
            ,real_order_cnt
        FROM (
            SELECT pos_store_id     --门店编码
                ,material_code  --物料编码
                ,c_k
                ,real_order
                ,COUNT(1) AS  real_order_cnt
            FROM cytj_out1
            GROUP BY pos_store_id     --门店编码
                ,material_code  --物料编码
                ,c_k
                ,real_order
        )
    ) AS a
    JOIN (
        SELECT pos_store_id     --门店编码
            ,material_code  --物料编码
            ,c_k
            ,COUNT(1) AS  real_order_cnt_z
        FROM cytj_out1 
        GROUP BY pos_store_id     --门店编码
            ,material_code  --物料编码
            ,c_k
    ) AS b 
    ON a.pos_store_id = b.pos_store_id
        AND a.material_code = b.material_code
        AND a.c_k = b.c_k
    WHERE a.rn = 1
    GROUP BY a.pos_store_id
        ,a.material_code
),
cytj_ck AS (
    SELECT pos_store_id     --门店编码
        ,material_code  --物料编码
        ,'{' || WM_CONCAT(',',real_order_mx) || '}' AS real_order_mx
    FROM ( 
        SELECT pos_store_id     --门店编码
            ,material_code  --物料编码
            ,c_k ||':"' || WM_CONCAT(',',real_order) || '"' AS real_order_mx
        FROM cytj_out1
        GROUP BY pos_store_id     --门店编码
            ,material_code  --物料编码
            ,c_k
    )
    GROUP BY pos_store_id     --门店编码
        ,material_code  --物料编码
),
bzq AS(
    -- SELECT CAST(CAST(matnr AS BIGINT) AS STRING) material_code,MAX(mhdhb) AS safe_day
    -- FROM udi.ods_chain_mara_df AS e   
    -- WHERE  e.ds = MAX_PT('udi.ods_chain_mara_df')
    -- GROUP BY CAST(CAST(matnr AS BIGINT) AS STRING)
    select material_code,max(cast(safe_day as DOUBLE)) as safe_day
    from argo_2.dwd_jxc_store_material_base_df
    where ds = max_pt('argo_2.dwd_jxc_store_material_base_df')
    group by material_code
),
dxp AS (
    SELECT pos_store_id as shop_id
          ,material_code
    FROM argo_2.dwd_jxc_material_grading_wi_df
    WHERE ds = MAX_PT('argo_2.dwd_jxc_material_grading_wi_df')
      AND is_abc = 'C'
),
--历史一个月实际下单单位
real_order AS (
    SELECT 
        kh1.pos_store_id
       ,b.material_code
       ,b.unit_no   
       ,MAX(unit_name) AS unit_name
       ,MAX(order_data) AS order_data
    FROM (
        SELECT  
            order_code,customer_code,create_time AS order_data
        FROM udi.ods_supc_gyl_t_hi_order_hh_df 
        WHERE ds = '${bizdate}' 
            AND hh = '23'
            AND order_status IN ('finish','process')
            AND TO_CHAR(create_time,'yyyymmdd') >= '${bizdate_30}'
            and order_status <> 'cancel'
        ) a 
    INNER JOIN (
        SELECT  
            order_code,sap_product_code AS material_code,unit_no,unit_name      
        FROM  udi.ods_supc_gyl_t_hi_order_item_hh_df 
        WHERE ds = '${bizdate}' 
            AND hh = '23'
            AND item_status IN ('ready','delivery','init','receipt')
            AND nvl(real_ship_num,order_num) > 0
            and item_status <> 'cancel'
    ) b 
    ON a.order_code = b.order_code
    JOIN kh1
    ON kh1.customer_code = a.customer_code
        AND kh1.material_code = b.material_code
    GROUP BY 
        kh1.pos_store_id
       ,b.material_code
       ,b.unit_no
),
real_order_cnt AS (
    SELECT pos_store_id
        ,material_code
        ,'{'|| WM_CONCAT(',','"'||rn ||'":"'||unit_no||'"') ||'}' AS unit_no
        ,'{'|| WM_CONCAT(',','"'||rn ||'":"'||unit_name||'"') ||'}' AS unit_name
    FROM (
        SELECT pos_store_id
            ,material_code
            ,unit_no   
            ,unit_name
            ,row_number() OVER (PARTITION BY pos_store_id,material_code ORDER BY order_data DESC) AS rn
        FROM real_order
    )
    GROUP BY pos_store_id
        ,material_code
) 

INSERT OVERWRITE TABLE argo_2.dwd_algo_material_strategy_optimize_df PARTITION (ds = '${todayhh}')
SELECT a.store_code       --门店编码
      ,a.pos_store_id     --pos的门店id
      ,a.store_name       --门店名称
      ,a.material_code    --物料编码
      ,a.material_name    --物料名称
      ,a.parent_category_id     --物料类别
      ,a.parent_category_name   --物料类别名称
      ,a.biz_date       --业务日期
      ,a.material_qty   --预测销量
      --采纳率
      ,b.cnl AS is_rate_30              --历史一个月采纳率
      ,IF(b.cnl<0.3,1,0) AS is_low_rate --是否低采纳率 30%
      --库存是否可信
      ,c.avg_sale       --近7日均销
      ,c.inventory      --海豹库存
      ,c.order_date_real_order  --订货日实际下单数
      ,IF(c.inventory > (c.avg_sale*3) AND c.order_date_real_order >c.avg_sale,1,0) AS is_trust_1  --库存大于3倍参考日均销并定1倍参考日均销
      ,d.inventory_date --最近盘点日期
      ,d.days_difference --距上次盘点天数
      ,e.safe_day       --保质期
      ,IF(d.days_difference > e.safe_day AND d.days_difference > 0,1,0) AS is_safe_difference  --短保质期未盘点
      ,IF(IF(c.inventory > (c.avg_sale*3) AND c.order_date_real_order >c.avg_sale,1,0) = 1 OR (d.days_difference > e.safe_day AND d.days_difference > 0),0,1) AS is_inventory_trust --库存是否可信
      ,IF(e.safe_day >0 AND e.safe_day <= 3,1,0) AS is_short_article    --是否超短保品
      --是否存在常用推荐量 
      ,f1.c_k_v AS order_count              --历史一个月高频下单数量
      ,f2.real_order_mx AS order_details    --历史一个月下单明细数量
      ,IF(g.material_code IS NOT NULL,1,0) AS is_low_sales --是否低销品
      ,h.unit_no      --门店常用开货单位编码
      ,h.unit_name    --门店常用开货单位名称
FROM ma_lat AS a
JOIN kh AS b
ON a.pos_store_id = b.pos_store_id
    AND a.material_code = b.material_code
JOIN kh1 AS c
ON a.pos_store_id = c.pos_store_id
    AND a.material_code = c.material_code
LEFT JOIN inventory_count AS d
ON a.pos_store_id = d.shop_id
    AND a.material_code = d.material_code
LEFT JOIN bzq AS e  
ON a.material_code = e.material_code  
LEFT JOIN cytj_ck_z AS f1
ON a.pos_store_id = f1.pos_store_id
    AND a.material_code = f1.material_code
LEFT JOIN cytj_ck AS f2
ON a.pos_store_id = f2.pos_store_id
    AND a.material_code = f2.material_code
LEFT JOIN dxp AS g
ON a.pos_store_id = g.shop_id
    AND a.material_code = g.material_code
LEFT JOIN real_order_cnt as h
ON a.pos_store_id = h.pos_store_id
    AND a.material_code = h.material_code
; 

