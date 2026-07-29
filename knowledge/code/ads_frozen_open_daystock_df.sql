--odps sql 
--********************************************************************--
--create time:2025-10-22 17:36:52
--********************************************************************--

WITH base AS (
SELECT 
  pos_store_id,
  material_code,
  split(translate(order_date, '[]"', ''), ',') AS date_array,
  ds
FROM 
  argo_2.dwd_jxc_scm_store_material_order_freq_hf
WHERE ds=concat(TO_CHAR(DATEADD(TO_DATE('${today}','yyyymmdd'),-20,'dd'),'yyyymmdd'),'10')
    -- hs = MAX_PT('alg_prd.ads_scm_order_freq_conf_df')
)
,exploded AS (
  SELECT 
    pos_store_id,
    material_code,
    pos,
    date_str
  FROM 
    base
  LATERAL VIEW posexplode(date_array) t AS pos, date_str
)
,-- 2. 定位today在数组中的位置
target_positions AS (
  SELECT 
    pos_store_id,
    material_code,
    MAX(pos) AS target_pos  -- 取最大索引（假设日期升序排列）
  FROM 
    exploded
  WHERE 
    date_str = '${today}'  -- 替换为实际参数（如20250331）
  GROUP BY 
    pos_store_id, material_code
)
  -- 3. 筛选出today之前的五个日期（pos在target_pos-5到target_pos-1之间）
,filtered AS (
  SELECT 
    e.pos_store_id,
    e.material_code,
    e.pos,
    e.date_str
  FROM 
    exploded e
  INNER JOIN 
    target_positions tp
  ON 
    e.pos_store_id = tp.pos_store_id 
    AND e.material_code = tp.material_code
  WHERE 
    e.pos >= tp.target_pos -5 
    AND e.pos < tp.target_pos
)
,ranked AS (
  SELECT 
    pos_store_id,
    material_code,
    date_str,
    ROW_NUMBER() OVER (
      PARTITION BY pos_store_id, material_code 
      ORDER BY pos DESC
    ) AS rn  -- 行号1表示最近的日期
  FROM 
    filtered
)
,hecha_history as(
    SELECT 
store_code,
material_code,
sales_days as stock_day,
SUBSTR(ds, 1, 8) as ds,
nvl(recommendnum,0) as recommendnum,
sell_num_avg_begin_inventory,
final_date,
calc_date_sale_log,
shop_id,
is_order_day,
NVL(GET_JSON_OBJECT(calc_date_sale_log,'$.calc_date_1_sale'),0) as calc_date_1_sale,
NVL(GET_JSON_OBJECT(calc_date_sale_log,'$.calc_date_2_sale'),0) as calc_date_2_sale,
NVL(GET_JSON_OBJECT(calc_date_sale_log,'$.calc_date_3_sale'),0) as calc_date_3_sale,
NVL(GET_JSON_OBJECT(calc_date_sale_log,'$.calc_date_4_sale'),0) as calc_date_4_sale,
NVL(GET_JSON_OBJECT(calc_date_sale_log,'$.calc_date_5_sale'),0) as calc_date_5_sale,
NVL(GET_JSON_OBJECT(calc_date_sale_log,'$.calc_date_6_sale'),0) as calc_date_6_sale,
NVL(GET_JSON_OBJECT(calc_date_sale_log,'$.calc_date_7_sale'),0) as calc_date_7_sale
FROM 
argo_2.dwd_algo_material_recommend_check_df
WHERE SUBSTRING(ds, 1, 8) >=  TO_CHAR(DATEADD(TO_DATE('${today}','yyyymmdd'),-20,'dd'),'yyyymmdd')
    AND SUBSTRING(ds, 9, 2) = '11'
    and sales_days<15
GROUP BY store_code,
material_code,sales_days,ds,shop_id,is_order_day,
recommendnum,sell_num_avg_begin_inventory,final_date,
calc_date_sale_log,calc_date_1_sale,calc_date_2_sale,
calc_date_3_sale,calc_date_4_sale,calc_date_5_sale,
calc_date_6_sale,calc_date_7_sale
)
,hecha_rank AS (
    SELECT 
        *,
        ROW_NUMBER() OVER (PARTITION BY store_code, material_code, ds ORDER BY sell_num_avg_begin_inventory,calc_date_1_sale DESC) AS rn
    FROM 
        hecha_history
)
,day_diff as (
    select pos_store_id,material_code,day_diff from argo_2.dws_algo_day_diff_df
    where ds = '${todayhh}'
)
,hecha as (
    SELECT 
    store_code,
    a.material_code,
    b.day_diff as stock_day,
    ds,
    recommendnum,
    sell_num_avg_begin_inventory,
    final_date,
    calc_date_sale_log,
    shop_id,
    is_order_day,
    calc_date_1_sale,
    calc_date_2_sale,
    calc_date_3_sale,
    calc_date_4_sale,
    calc_date_5_sale,
    calc_date_6_sale,
    calc_date_7_sale
FROM 
    hecha_rank a 
    left join day_diff b 
    on a.shop_id = b.pos_store_id 
    and a.material_code = b.material_code 
WHERE 
    rn = 1
    )
,sale_all as (
SELECT a.pos_store_id,
    a.material_code,
    TO_CHAR(DATEADD(TO_DATE(a.date_str,'yyyymmdd'),1,'dd'),'yyyymmdd') as date,
    b.calc_date_1_sale as date_sale
    ,b.ds
    ,a.rn
FROM ranked a
LEFT JOIN hecha b
ON a.pos_store_id = b.shop_id
AND a.material_code = b.material_code
AND a.date_str = b.ds

UNION ALL

SELECT a.pos_store_id,
    a.material_code,
    TO_CHAR(DATEADD(TO_DATE(a.date_str,'yyyymmdd'),2,'dd'),'yyyymmdd') as date,
    b.calc_date_2_sale as date_sale
    ,b.ds
    ,a.rn
FROM ranked a
LEFT JOIN hecha b
ON a.pos_store_id = b.shop_id
AND a.material_code = b.material_code
AND a.date_str = b.ds

UNION ALL

SELECT a.pos_store_id,
    a.material_code,
    TO_CHAR(DATEADD(TO_DATE(a.date_str,'yyyymmdd'),3,'dd'),'yyyymmdd') as date,
    b.calc_date_3_sale AS date_sale
    ,b.ds
    ,a.rn
FROM ranked a
LEFT JOIN hecha b
ON a.pos_store_id = b.shop_id
AND a.material_code = b.material_code
AND a.date_str = b.ds

UNION ALL

SELECT a.pos_store_id,
    a.material_code,
    TO_CHAR(DATEADD(TO_DATE(a.date_str,'yyyymmdd'),4,'dd'),'yyyymmdd') as date,
    b.calc_date_4_sale AS date_sale
    ,b.ds
    ,a.rn
FROM ranked a
LEFT JOIN hecha b
ON a.pos_store_id = b.shop_id
AND a.material_code = b.material_code
AND a.date_str = b.ds

UNION ALL

SELECT a.pos_store_id,
    a.material_code,
    TO_CHAR(DATEADD(TO_DATE(a.date_str,'yyyymmdd'),5,'dd'),'yyyymmdd') as date,
    b.calc_date_5_sale AS date_sale
    ,b.ds
    ,a.rn
FROM ranked a
LEFT JOIN hecha b
ON a.pos_store_id = b.shop_id
AND a.material_code = b.material_code
AND a.date_str = b.ds

UNION ALL

SELECT a.pos_store_id,
    a.material_code,
    TO_CHAR(DATEADD(TO_DATE(a.date_str,'yyyymmdd'),6,'dd'),'yyyymmdd') as date,
    b.calc_date_6_sale AS date_sale
    ,b.ds
    ,a.rn
FROM ranked a
LEFT JOIN hecha b
ON a.pos_store_id = b.shop_id
AND a.material_code = b.material_code
AND a.date_str = b.ds

UNION ALL

SELECT a.pos_store_id,
    a.material_code,
    TO_CHAR(DATEADD(TO_DATE(a.date_str,'yyyymmdd'),7,'dd'),'yyyymmdd') as date,
    b.calc_date_7_sale AS date_sale
    ,b.ds
    ,a.rn
FROM ranked a
LEFT JOIN hecha b
ON a.pos_store_id = b.shop_id
AND a.material_code = b.material_code
AND a.date_str = b.ds
UNION ALL

SELECT a.pos_store_id,
    a.material_code,
    TO_CHAR(DATEADD(TO_DATE(a.date_str,'yyyymmdd'),8,'dd'),'yyyymmdd') as date,
    b.calc_date_1_sale as date_sale
    ,b.ds
    ,a.rn
FROM ranked a
LEFT JOIN hecha b
ON a.pos_store_id = b.shop_id
AND a.material_code = b.material_code
AND a.date_str = b.ds

UNION ALL

SELECT a.pos_store_id,
    a.material_code,
    TO_CHAR(DATEADD(TO_DATE(a.date_str,'yyyymmdd'),9,'dd'),'yyyymmdd') as date,
    b.calc_date_2_sale as date_sale
    ,b.ds
    ,a.rn
FROM ranked a
LEFT JOIN hecha b
ON a.pos_store_id = b.shop_id
AND a.material_code = b.material_code
AND a.date_str = b.ds

UNION ALL

SELECT a.pos_store_id,
    a.material_code,
    TO_CHAR(DATEADD(TO_DATE(a.date_str,'yyyymmdd'),10,'dd'),'yyyymmdd') as date,
    b.calc_date_3_sale AS date_sale
    ,b.ds
    ,a.rn
FROM ranked a
LEFT JOIN hecha b
ON a.pos_store_id = b.shop_id
AND a.material_code = b.material_code
AND a.date_str = b.ds

UNION ALL

SELECT a.pos_store_id,
    a.material_code,
    TO_CHAR(DATEADD(TO_DATE(a.date_str,'yyyymmdd'),11,'dd'),'yyyymmdd') as date,
    b.calc_date_4_sale AS date_sale
    ,b.ds
    ,a.rn
FROM ranked a
LEFT JOIN hecha b
ON a.pos_store_id = b.shop_id
AND a.material_code = b.material_code
AND a.date_str = b.ds

UNION ALL

SELECT a.pos_store_id,
    a.material_code,
    TO_CHAR(DATEADD(TO_DATE(a.date_str,'yyyymmdd'),12,'dd'),'yyyymmdd') as date,
    b.calc_date_5_sale AS date_sale
    ,b.ds
    ,a.rn
FROM ranked a
LEFT JOIN hecha b
ON a.pos_store_id = b.shop_id
AND a.material_code = b.material_code
AND a.date_str = b.ds

UNION ALL

SELECT a.pos_store_id,
    a.material_code,
    TO_CHAR(DATEADD(TO_DATE(a.date_str,'yyyymmdd'),13,'dd'),'yyyymmdd') as date,
    b.calc_date_6_sale AS date_sale
    ,b.ds
    ,a.rn
FROM ranked a
LEFT JOIN hecha b
ON a.pos_store_id = b.shop_id
AND a.material_code = b.material_code
AND a.date_str = b.ds

UNION ALL

SELECT a.pos_store_id,
    a.material_code,
    TO_CHAR(DATEADD(TO_DATE(a.date_str,'yyyymmdd'),14,'dd'),'yyyymmdd') as date,
    b.calc_date_7_sale AS date_sale
    ,b.ds
    ,a.rn
FROM ranked a
LEFT JOIN hecha b
ON a.pos_store_id = b.shop_id
AND a.material_code = b.material_code
AND a.date_str = b.ds
UNION ALL

SELECT a.pos_store_id,
    a.material_code,
    TO_CHAR(DATEADD(TO_DATE(a.date_str,'yyyymmdd'),15,'dd'),'yyyymmdd') as date,
    b.calc_date_1_sale as date_sale
    ,b.ds
    ,a.rn
FROM ranked a
LEFT JOIN hecha b
ON a.pos_store_id = b.shop_id
AND a.material_code = b.material_code
AND a.date_str = b.ds

UNION ALL

SELECT a.pos_store_id,
    a.material_code,
    TO_CHAR(DATEADD(TO_DATE(a.date_str,'yyyymmdd'),16,'dd'),'yyyymmdd') as date,
    b.calc_date_2_sale as date_sale
    ,b.ds
    ,a.rn
FROM ranked a
LEFT JOIN hecha b
ON a.pos_store_id = b.shop_id
AND a.material_code = b.material_code
AND a.date_str = b.ds

UNION ALL

SELECT a.pos_store_id,
    a.material_code,
    TO_CHAR(DATEADD(TO_DATE(a.date_str,'yyyymmdd'),17,'dd'),'yyyymmdd') as date,
    b.calc_date_3_sale AS date_sale
    ,b.ds
    ,a.rn
FROM ranked a
LEFT JOIN hecha b
ON a.pos_store_id = b.shop_id
AND a.material_code = b.material_code
AND a.date_str = b.ds

UNION ALL

SELECT a.pos_store_id,
    a.material_code,
    TO_CHAR(DATEADD(TO_DATE(a.date_str,'yyyymmdd'),18,'dd'),'yyyymmdd') as date,
    b.calc_date_4_sale AS date_sale
    ,b.ds
    ,a.rn
FROM ranked a
LEFT JOIN hecha b
ON a.pos_store_id = b.shop_id
AND a.material_code = b.material_code
AND a.date_str = b.ds

UNION ALL

SELECT a.pos_store_id,
    a.material_code,
    TO_CHAR(DATEADD(TO_DATE(a.date_str,'yyyymmdd'),19,'dd'),'yyyymmdd') as date,
    b.calc_date_5_sale AS date_sale
    ,b.ds
    ,a.rn
FROM ranked a
LEFT JOIN hecha b
ON a.pos_store_id = b.shop_id
AND a.material_code = b.material_code
AND a.date_str = b.ds

UNION ALL

SELECT a.pos_store_id,
    a.material_code,
    TO_CHAR(DATEADD(TO_DATE(a.date_str,'yyyymmdd'),20,'dd'),'yyyymmdd') as date,
    b.calc_date_6_sale AS date_sale
    ,b.ds
    ,a.rn
FROM ranked a
LEFT JOIN hecha b
ON a.pos_store_id = b.shop_id
AND a.material_code = b.material_code
AND a.date_str = b.ds

UNION ALL

SELECT a.pos_store_id,
    a.material_code,
    TO_CHAR(DATEADD(TO_DATE(a.date_str,'yyyymmdd'),21,'dd'),'yyyymmdd') as date,
    b.calc_date_7_sale AS date_sale
    ,b.ds
    ,a.rn
FROM ranked a
LEFT JOIN hecha b
ON a.pos_store_id = b.shop_id
AND a.material_code = b.material_code
AND a.date_str = b.ds
)
-- SELECT * from sale_all
-- where material_code='3004633'
-- and pos_store_id='C13352C0B4000000A60000000016E000';

,date_series AS (
    SELECT 
        h.store_code,
        h.material_code,
        h.stock_day,
        h.shop_id,
        h.ds,
        h.recommendnum,
        h.final_date,
        -- sequence(TO_DATE(h.final_date, 'yyyymmdd'),DATEADD(TO_DATE(h.final_date,'yyyymmdd'),
        -- cast(h.stock_day as int)-1,'dd'), interval 1 DAY) as clc_date 
        CASE 
            WHEN h.stock_day IS NULL THEN NULL
            WHEN cast(h.stock_day as int) = 0 THEN NULL
            WHEN CAST(h.stock_day AS INT) = 1 THEN array(TO_DATE(h.final_date, 'yyyymmdd'))
            ELSE sequence(
                TO_DATE(h.final_date, 'yyyymmdd'),
                DATEADD(TO_DATE(h.final_date, 'yyyymmdd'), cast(h.stock_day as int) - 1, 'dd'),
                interval 1 DAY
            )
        END AS clc_date 
    FROM 
        hecha h)
-- 假设 date_series 表结构包含 store_code, material_code, stock_day, shop_id, ds, recommendnum, final_date, clc_date 字段
,exploded_data AS (
    SELECT 
        store_code,
        material_code,
        stock_day,
        shop_id,
        ds,
        recommendnum,
        final_date,
        replace(SUBSTR(exploded_clc_date,1,10),'-','') as clc_date
    FROM 
        date_series
    LATERAL VIEW explode(clc_date) exploded_table AS exploded_clc_date 

)

 ,result as (
    SELECT a.store_code,a.material_code,a.ds,a.shop_id,a.stock_day,a.final_date,
    SUM(b.date_sale) AS sumsale,b.rn
from exploded_data a
left join sale_all b
on a.material_code = b.material_code
and a.shop_id=b.pos_store_id
and a.clc_date=b.date
and a.ds=b.ds
GROUP BY a.store_code,
a.material_code,
a.ds,a.shop_id,a.stock_day,a.final_date,b.rn
)
-- ,store AS 
-- (
--     SELECT  pos_store_id
--             ,store_code
--             ,sap_store_id
--             ,store_name
--             ,code
--     FROM    cmdm.dim_pub_store_basic a
--     LEFT JOIN   (
--                     SELECT  code
--                             ,sap_code
--                     FROM    udi.ods_supc_gyl_t_base_organization_hh_df
--                     WHERE   ds = MAX_PT('udi.ods_supc_gyl_t_base_organization_hh_df')
--                     AND     hh = (
--                                 SELECT  MAX(CAST(hh AS INT))
--                                 FROM    udi.ods_supc_gyl_t_base_organization_hh_df
--                                 WHERE   ds = MAX_PT('udi.ods_supc_gyl_t_base_organization_hh_df')
--                             ) 
--                 ) b
--     ON      a.sap_store_id = sap_code
--     WHERE   ds = MAX_PT('cmdm.dim_pub_store_basic')
-- )
-- ,material AS 
-- (
--     SELECT   a.pos_store_id
--             ,a.shop_name
--             ,a.material_code
--             ,a.material_name
--             ,b.store_code
--             ,b.code as customer_code
--     FROM    alg_prd.ads_openstore_material_df A
--     left JOIN store b
--     ON      a.pos_store_id = b.pos_store_id
--     WHERE   ds = MAX_PT('alg_prd.ads_openstore_material_df') 
--     GROUP BY a.pos_store_id,a.shop_name,a.material_code,a.material_name,b.store_code,b.code
    
-- )
,store as (
    select store_code,store_old_code,pos_store_id,store_name
    from argo_2.ads_algo_gyl_base_organization_day_df 
    where ds = MAX_PT('argo_2.ads_algo_gyl_base_organization_day_df')
)
,material as(
    select pos_store_id,store_name,material_code,material_name,store_code,customer_code
    from argo_2.dwd_jxc_store_material_base_df
    where ds = MAX_PT('argo_2.dwd_jxc_store_material_base_df')
    GROUP BY pos_store_id,store_name,material_code,material_name,store_code,customer_code

)

,table_order AS 
(SELECT 
    t.order_code,
    t.customer_code,
    t.delivery_date,
    t.create_time,
    t.unit_no,
    t.sap_product_code,
    SUM(t.total_real_ship_num) AS total_real_ship_num_sum
FROM (
    SELECT 
        b.order_code,
        b.customer_code,
        b.delivery_date,
        b.create_time,
        a.unit_no,
        a.sap_product_code,
        a.real_ship_num AS total_real_ship_num
    FROM (
        SELECT 
            order_code,
            sap_product_code,
            sum(NVL(real_ship_num, order_num)) AS real_ship_num, 
            unit_no
        FROM 
            udi.ods_supc_gyl_t_hi_order_item_hh_df
        WHERE 
            ds = ${today}
            AND hh = ${hour}
            and item_status <> 'cancel'
        GROUP BY 
            order_code,
            sap_product_code,
            unit_no
        
    ) a
    INNER JOIN (
        SELECT 
            order_code,
            customer_code,
            delivery_date,
            create_time
        FROM 
            udi.ods_supc_gyl_t_hi_order_hh_df
        WHERE 
            ds = ${today}
            AND hh = ${hour}
            and order_status <> 'cancel'
    ) b
    ON 
        a.order_code = b.order_code
        where 
        REPLACE(SUBSTR(b.create_time, 1, 10), '-', '') > TO_CHAR(DATEADD(TO_DATE('${today}','yyyymmdd'),-20,'dd'),'yyyymmdd')
        AND REPLACE(SUBSTR(b.delivery_date, 1, 10), '-', '') > TO_CHAR(DATEADD(TO_DATE('${today}','yyyymmdd'),-20,'dd'),'yyyymmdd')
) t
GROUP BY 
    t.order_code,
    t.customer_code,
    t.delivery_date,
    t.create_time,
    t.unit_no,
    t.sap_product_code
        
)
,table_nuit AS 
(
    SELECT  DISTINCT material_code -- 物料编码
            ,material_name -- 物料名称
            ,material_base_unit_code -- 物料基本单位
            ,t2.unit_name AS unit_name -- 物料基本单位名称
            ,material_unit_code -- 物料开货单位编码
            ,unit_denominator -- 开货单位转基本单位分母
            ,unit_molecule -- 开货单位转基本单位分子
    FROM    argo_2.dwd_jxc_scm_material_unit_base_df t1
    LEFT JOIN   (
                    SELECT  unit_code -- 基本单位编码
                            ,unit_name -- 基本单位名称
                    FROM    (
                                SELECT  unit_code
                                        ,unit_name
                                        ,ROW_NUMBER() OVER (PARTITION BY unit_code ORDER BY unit_name ) AS rn
                                FROM    (
                                            SELECT  msehi AS unit_code -- 单位编码
                                                    ,mseht AS unit_name -- 单位名称
                                            FROM    udi.ods_chain_t006a_df
                                            WHERE   ds = MAX_PT('udi.ods_chain_t006a_df')
                                            AND     spras = '1'
                                            GROUP BY msehi
                                                     ,mseht
                                        ) a
                            ) b
                    WHERE   rn = 1
                ) t2
    ON      t1.material_base_unit_code = t2.unit_code
    WHERE   ds = MAX_PT('argo_2.dwd_jxc_scm_material_unit_base_df')
)
,table4 as(  -- 做单位处理
SELECT  
        t1.order_code
        ,t1.customer_code
        ,t1.delivery_date
        ,t1.create_time
        ,t1.unit_no
        ,t1.sap_product_code
        --,t1.total_real_ship_num_sum as oredernum
        ,cast(nvl(t1.total_real_ship_num_sum*t3.unit_molecule/t3.unit_denominator,0)AS DOUBLE) as total_real_ship_num_sum
FROM    
   table_order t1  -- 明细表
left join table_nuit t3
on 
    t1.sap_product_code=t3.material_code
and 
    t1.unit_no = t3.material_unit_code

)

,real_order_data as (
    select a.sap_product_code,
        a.total_real_ship_num_sum AS real_order,
        REPLACE(SUBSTR(a.create_time, 1, 10), '-', '') as order_data,
        REPLACE(SUBSTR(a.delivery_date, 1, 10), '-', '') as delivery_data,
        a.customer_code,
        b.store_code,
        b.material_code,
        b.pos_store_id
from table4 a
left join material b
on a.customer_code=b.customer_code
and a.sap_product_code=b.material_code
)



,summed_and_min_order AS (
    SELECT 
        store_code,
        pos_store_id,
        material_code,
        delivery_data,
        SUM(real_order) AS real_order_sum,
        MIN(order_data) AS min_order_data
    FROM 
        real_order_data
    GROUP BY 
        store_code,
        pos_store_id,
        material_code,
        delivery_data
),
-- 最后，将初步处理的数据和分组求和、找出最小 order_data 的结果进行连接，筛选出 order_data 最小的记录
final_result AS (
    SELECT 
        cd.sap_product_code,
        samor.real_order_sum AS real_order,
        samor.min_order_data AS order_data,
        cd.delivery_data,
        cd.customer_code,
        cd.store_code,
        cd.pos_store_id,
        cd.material_code
    FROM 
        real_order_data cd
    JOIN 
        summed_and_min_order samor
    ON 
        cd.store_code = samor.store_code
        AND cd.material_code = samor.material_code
        AND cd.delivery_data = samor.delivery_data
        AND cd.order_data = samor.min_order_data
)

-- 从最终结果中选择所需字段
,real_order_date as (SELECT 
    sap_product_code,
    real_order,
    order_data,
    delivery_data,
    customer_code,
    store_code,
    pos_store_id,
    material_code
FROM 
    final_result
GROUP BY    sap_product_code,
    real_order,
    order_data,
    delivery_data,
    customer_code,
    store_code,
    pos_store_id,
    material_code
)

,final_date as (
    select 
    a.store_code,
    a.material_code,
    a.stock_day,   -- 备货天数
    a.ds,          -- 开货日期
    a.recommendnum,    --开货数
    a.sell_num_avg_begin_inventory,   --销售日期初量
    a.final_date,      --实际可用日
    a.shop_id,         
    a.is_order_day,  
    b.sumsale,         --参考销量和
    b.rn,              --前面第几个开货日
    c.delivery_data,
    nvl(c.real_order,0) as real_order --实际订货数
from hecha a
left join result b
on a.shop_id = b.shop_id
and a.material_code = b.material_code
and a.ds=b.ds
left join real_order_date c
on a.shop_id = c.pos_store_id
and a.material_code = c.sap_product_code
and a.ds=c.order_data

)

,finall_date as (
    select     a.store_code,
    a.material_code,
    a.stock_day,   -- 备货天数
    a.ds,          -- 开货日期
    a.recommendnum,    --开货数
    a.sell_num_avg_begin_inventory,   --销售日期初量
    a.final_date,      --实际可用日
    a.shop_id,         
    a.is_order_day,  
    a.sumsale,         --参考销量和
    a.rn,              --前面第几个开货日
    a.real_order,
    a.delivery_data,
    b.order_type
    from final_date a
    left join (select store_code,material_code,order_type from argo_2.dwd_algo_material_recommend_check_df
where ds=MAX_PT('argo_2.dwd_algo_material_recommend_check_df')
GROUP BY store_code,material_code,order_type ) b
on a.store_code=b.store_code
and a.material_code=b.material_code
)

,group_data AS (
    SELECT 
        *,
        -- 计算 (销售日期初量 - 开货数 + 实际订货数) * 备货天数 / 参考销量
        ((sell_num_avg_begin_inventory - recommendnum + real_order) * stock_day / sumsale) AS ratio1,
        -- 计算 (销售日期初量 - 开货数) * 备货天数 / 参考销量
        ((sell_num_avg_begin_inventory - recommendnum) * stock_day / sumsale) AS ratio2
    FROM 
        finall_date
),
flag_data AS (
    SELECT 
        *,
        -- 判断 rn = 1 和 rn = 2 时是否满足条件 A
        CASE 
            WHEN rn IN (1, 2) 
                AND ratio1 < stock_day 
                AND recommendnum > 0
                and recommendnum > real_order
            THEN 1 
            ELSE 0 
        END AS flag_a,
        -- 判断 rn = 1 和 rn = 2 时是否满足条件 B
        CASE 
            WHEN rn IN (1, 2) 
                AND ratio2 > stock_day + 2 
                AND recommendnum = 0 
                AND real_order > 0 
            THEN 1 
            ELSE 0 
        END AS flag_b_12,
        -- 判断 rn = 1, 2, 3, 4, 5 时是否满足条件 B
        CASE 
            WHEN rn IN (1, 2, 3, 4, 5) 
                AND ratio2 > stock_day + 2 
                AND recommendnum = 0 
                AND real_order > 0 
            THEN 1 
            ELSE 0 
        END AS flag_b_12345
    FROM 
        group_data
),
flag_num AS (
    SELECT 
        *,
        SUM(flag_a) OVER (PARTITION BY store_code, material_code) AS sum_flag_a,
        SUM(flag_b_12) OVER (PARTITION BY store_code, material_code) AS sum_flag_b_12,
        SUM(flag_b_12345) OVER (PARTITION BY store_code, material_code) AS sum_flag_b_12345
    FROM 
        flag_data
)
-- , final as (
INSERT OVERWRITE TABLE argo_2.ads_frozen_open_daystock_df PARTITION (hs = '${todayhh}')
    SELECT 
    shop_id,
    store_code,
    material_code,
    stock_day,
    ds,
    recommendnum,
    sell_num_avg_begin_inventory,
    final_date,
    is_order_day,
    sumsale,
    rn,
    real_order,
    order_type,
    ratio1,
    ratio2,
    CASE 
        WHEN sum_flag_a >= 2 THEN 'A'
        WHEN sum_flag_b_12 >= 2 OR sum_flag_b_12345 >= 3 THEN 'B'
        ELSE NULL
    END AS hecha_group,
    delivery_data
FROM 
    flag_num
    ;






--     CREATE TABLE IF NOT EXISTS argo_2.ads_frozen_open_daystock_df(
-- 	shop_id STRING COMMENT '门店id',
-- 	 store_code STRING COMMENT '门店编码',
-- 	 material_code STRING COMMENT '物料编码',
-- 	 stock_day STRING COMMENT '备货天数',
-- 	 ds STRING COMMENT '开货日',
-- 	 recommendnum STRING COMMENT '推荐开货数',
-- 	 sell_num_avg_begin_inventory STRING COMMENT '销售日期初',
-- 	 final_date STRING COMMENT '实际可用日',
-- 	 is_order_day STRING COMMENT '是否开货',
-- 	 sumsale STRING COMMENT '参考销量和',
-- 	 rn STRING COMMENT '前推第几个开货日',
-- 	 real_order STRING COMMENT '实际订货量',
-- 	 order_type STRING COMMENT '订货类型',
-- 	 ratio1 DOUBLE COMMENT '低估库存推荐偏高，门店实际减量开货',
-- 	 ratio2 DOUBLE COMMENT '高估库存，推荐偏低，门店实际加量开货',
-- 	 hecha_group STRING COMMENT '类别分组，A:过去两个开货日减量开货；B:过去两个开货日加量，或五个开货日有三个加量',
-- 	 develiver_date STRING
-- ) 
-- PARTITIONED BY (hs STRING) 
-- STORED AS ALIORC  
-- TBLPROPERTIES ('columnar.nested.type'='true',
-- 	 'comment'='兜底策略数据');