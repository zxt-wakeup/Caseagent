--@exclude_input=alg_prd.ads_algo_material_recommend_check_df
--@exclude_input=udi.ods_chain_scm_inventory_count_details_df
--@exclude_input=alg_prd.dwd_algo_material_grading_wi
--@exclude_input=cmdm.dim_pub_store_basic
--odps sql 
--********************************************************************--
--创建时间:2024-11-26 16:38:49
--创建者:孙文润 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

--业务日期	门店	物料	历史一个月采纳率	是否低采纳率	库存大于3倍参考日均销并定1倍参考日均销	距上次盘点天数	库存是否可信
--保质期	小于3天为超短保销量	常用订货量 是否低销品	损耗率计算是否有问题	盘点结果数据与原始数据差异很大	
--门店在2周内对同一数量下单次数占比75%以上	一个月内（两个月）同日期类型、备货天数某个订货量出现次数大于50%	门店常用开货单位
 
WITH ma_lat AS (
        SELECT a.store_code
              ,st.store_name
              ,st.pos_store_id
              ,a.material_code
              ,a.material_name
              ,b.parent_category_id
              ,b.parent_category_name
              ,biz_date
              ,forecast_qty AS material_qty
            FROM alg_prd.ads_forecast_dish_sale_data_di AS a 
            JOIN cmdm.dim_pub_store_basic AS st
              ON a.store_code = st.store_code
             AND st.ds = MAX_PT('cmdm.dim_pub_store_basic') 
            LEFT JOIN (SELECT material_code
                             ,parent_category_id
                             ,MAX(parent_category_name) AS parent_category_name
                        FROM alg_prd.ads_jxc_material_grading_df
                        WHERE ds = MAX_PT('alg_prd.ads_jxc_material_grading_df')
                        GROUP BY  material_code
                            ,parent_category_id) AS b
                   ON a.material_code = b.material_code
            WHERE a.ds = '${bizdate}'
            AND a.biz_date = TO_CHAR(DATEADD(TO_DATE(a.ds,'yyyymmdd'),2,'dd'),'yyyymmdd')
            )
,kh AS (
    SELECT store_code
          ,material_code
          ,SUM(IF(order_date_recommend_byyy = order_date_real_order,1,0))/COUNT(1) AS cnl
    FROM alg_prd.ads_seal_stock_all_index_di AS a
    WHERE ds >= '${bizdate_30}'
    GROUP BY store_code
          ,material_code
)
,kh1 AS (
    SELECT store_code
          ,material_code
          ,avg_sale --近7日均销
          ,inventory --海豹库存 customer_code
          ,customer_code
          ,order_date_real_order --订货日实际下单数
    FROM alg_prd.ads_seal_stock_all_index_di
    WHERE ds = MAX_PT('alg_prd.ads_seal_stock_all_index_di') 
    AND data_id IN (SELECT MAX(data_id) AS data_id
                FROM alg_prd.ads_seal_stock_all_index_di
                WHERE ds = MAX_PT('alg_prd.ads_seal_stock_all_index_di') 
                GROUP BY store_code
                        ,material_code
                )
)
--盘点数据
,inventory_count AS 
    (SELECT 
        shop_id,material_code,MAX(REPLACE(SUBSTR(inventory_date,1,10),'-','')) AS inventory_date
      ,DATEDIFF(
            TO_DATE(REPLACE(SUBSTR('${bizdate}',1,10),'-',''), 'yyyyMMdd'), 
            TO_DATE(MAX(REPLACE(SUBSTR(inventory_date,1,10),'-','')), 'yyyyMMdd')
        ) AS days_difference --距上次盘点天数
    FROM 
        udi.ods_chain_scm_inventory_count_details_df
    WHERE ds = '${bizdate_1}' 
      --AND shop_name = '北京八十二店'
    GROUP BY shop_id,material_code
    )
,cytj_out2 AS (
    SELECT a.store_code     --门店编码
          ,a.material_code  --物料编码
          ,a.real_order     --实际下单数
          ,WEEKDAY(TO_DATE(TO_CHAR(DATEADD(TO_DATE(SUBSTR(b.ds,1,8),'yyyymmdd'),2,'dd'),'yyyymmdd'),'yyyymmdd')) AS week_day  --用货日 
          ,b.recent_order_forbid_date_cnt     --备货天数
          ,WEEKDAY(TO_DATE(TO_CHAR(DATEADD(TO_DATE(SUBSTR(b.ds,1,8),'yyyymmdd'),CAST(b.recent_order_forbid_date_cnt + 2 AS BIGINT ),'dd'),'yyyymmdd'),'yyyymmdd')) AS week_day_new  --备货用货日 
          ,b.ds
    FROM alg_prd.ads_seal_stock_all_index_di AS a
    JOIN alg_prd.ads_algo_material_recommend_check_df AS b
      ON a.store_code = b.store_code
     AND a.material_code = b.material_code
     AND SUBSTR(b.ds,1,8) >= '${bizdate_30}'
     AND SUBSTR(b.ds,1,8) = TO_CHAR(DATEADD(TO_DATE(a.ds,'yyyymmdd'),1,'dd'),'yyyymmdd')
     AND b.ds LIKE '%15'
    WHERE a.ds >= '${bizdate_30}'
      --AND a.store_code = '111573' 
      AND b.recent_order_forbid_date_cnt > 0
      AND b.recent_order_forbid_date_cnt <= 7 --只看备货天数<=7天的
      AND real_order > 0
)
,cytj_out1 AS (
    SELECT store_code     --门店编码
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
)          
,cytj_ck_z AS (
    SELECT a.store_code
          ,a.material_code
          ,'{' || WM_CONCAT(',', a.c_k || ':"' || a.real_order || ',' || ROUND(a.real_order_cnt/b.real_order_cnt_z,4) || '"') || '}' AS c_k_v
          --,a.real_order_cnt
          --,b.real_order_cnt_z
    FROM (
        SELECT store_code     --门店编码
                ,material_code  --物料编码
                ,row_number() OVER (PARTITION BY store_code,material_code,c_k ORDER BY real_order_cnt DESC) AS rn
                ,c_k
                ,real_order
                ,real_order_cnt
        FROM (
            SELECT store_code     --门店编码
                ,material_code  --物料编码
                ,c_k
                ,real_order
                ,COUNT(1) AS  real_order_cnt
            FROM cytj_out1
            GROUP BY store_code     --门店编码
                ,material_code  --物料编码
                ,c_k
                ,real_order
            )
    ) AS a
    JOIN (
         SELECT store_code     --门店编码
                ,material_code  --物料编码
                ,c_k
                ,COUNT(1) AS  real_order_cnt_z
        FROM cytj_out1 
        GROUP BY store_code     --门店编码
            ,material_code  --物料编码
            ,c_k
    ) AS b 
      ON a.store_code = b.store_code
     AND a.material_code = b.material_code
     AND a.c_k = b.c_k
    WHERE a.rn = 1
      --AND a.store_code = '100764'
      --AND a.material_code = '4025221'
    GROUP BY a.store_code
          ,a.material_code
)
,cytj_ck AS (
        SELECT store_code     --门店编码
              ,material_code  --物料编码
              ,'{' || WM_CONCAT(',',real_order_mx) || '}' AS real_order_mx
          FROM ( SELECT store_code     --门店编码
                          ,material_code  --物料编码
                          ,c_k ||':"' || WM_CONCAT(',',real_order) || '"' AS real_order_mx
                  FROM cytj_out1
                  --WHERE  store_code = '100764'
                  --AND material_code = '4025221'
                  GROUP BY store_code     --门店编码
                          ,material_code  --物料编码
                          ,c_k
              )
          GROUP BY store_code     --门店编码
                  ,material_code  --物料编码
)
,bzq AS(
    SELECT material_code,MAX(safe_day) AS safe_day
    FROM alg_prd.ads_supply_scm_material_safe_day_view_df AS e   
    WHERE  e.ds = MAX_PT('alg_prd.ads_supply_scm_material_safe_day_view_df')
    GROUP BY material_code
)
,dxp AS (
    SELECT shop_id
          ,material_code
    FROM alg_prd.dwd_algo_material_grading_wi
    WHERE ws = MAX_PT('alg_prd.dwd_algo_material_grading_wi')
      AND is_abc = 'C'
)
--历史一个月实际下单单位
,real_order AS (
    SELECT 
        kh1.store_code
       ,b.material_code
       ,b.unit_no   
       ,MAX(unit_name) AS unit_name
       ,MAX(order_data) AS order_data
    FROM 
        (SELECT  
            order_code,customer_code,create_time AS order_data
        FROM udi.ods_supc_gyl_t_hi_order_hh_df WHERE ds = '${bizdate}' AND hh = '23'
        AND order_status IN ('finish','process')
        AND TO_CHAR(create_time,'yyyymmdd') >= '${bizdate_30}'
        ) a 
    INNER JOIN 
        (SELECT  
            order_code,sap_product_code AS material_code,unit_no,unit_name      
        FROM  udi.ods_supc_gyl_t_hi_order_item_hh_df 
        WHERE ds = '${bizdate}' AND hh = '23'
        AND item_status IN ('ready','delivery','init','receipt')
        AND nvl(real_ship_num,order_num) > 0
        ) b 
    ON a.order_code = b.order_code
    JOIN kh1
      ON kh1.customer_code = a.customer_code
     AND kh1.material_code = b.material_code
    GROUP BY 
        kh1.store_code
       ,b.material_code
       ,b.unit_no
)
,real_order_cnt AS (
    SELECT store_code
    ,material_code
    ,'{'|| WM_CONCAT(',','"'||rn ||'":"'||unit_no||'"') ||'}' AS unit_no
    ,'{'|| WM_CONCAT(',','"'||rn ||'":"'||unit_name||'"') ||'}' AS unit_name
    FROM (
        SELECT store_code
        ,material_code
        ,unit_no   
        ,unit_name
        ,row_number() OVER (PARTITION BY store_code,material_code ORDER BY order_data DESC) AS rn
        FROM real_order
        )
--WHERE store_code = '100764'
--  AND material_code = '4025221'
GROUP BY store_code
    ,material_code
) 
INSERT OVERWRITE TABLE alg_prd.dwd_algo_material_strategy_optimize_di PARTITION (ds = '${bizdate}')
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
  ON a.store_code = b.store_code
 AND a.material_code = b.material_code
JOIN kh1 AS c
  ON a.store_code = c.store_code
 AND a.material_code = c.material_code
LEFT JOIN inventory_count AS d
  ON a.pos_store_id = d.shop_id
 AND a.material_code = d.material_code
LEFT JOIN bzq AS e  
  ON a.material_code = e.material_code  
LEFT JOIN cytj_ck_z AS f1
  ON a.store_code = f1.store_code
 AND a.material_code = f1.material_code
LEFT JOIN cytj_ck AS f2
  ON a.store_code = f2.store_code
 AND a.material_code = f2.material_code
LEFT JOIN dxp AS g
  ON a.pos_store_id = g.shop_id
 AND a.material_code = g.material_code
LEFT JOIN real_order_cnt as h
  ON a.store_code = h.store_code
 AND a.material_code = h.material_code
--WHERE a.store_code = '100764'
--  AND a.material_code = '4034850'
; 