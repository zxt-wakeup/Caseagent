--odps sql 
--********************************************************************--
--create time:2025-10-21 20:50:55
--********************************************************************--

set odps.sql.type.system.odps2 = true;

----历史门店交货日期
WITH jq AS (
        SELECT  f.pos_store_id AS shop_id          -- sap门店编码
                ,f.store_code     -- 门店编码
                ,f.store_name     -- 门店名称
                ,REPLACE(SUBSTR(a.delivery_date,1,10),'-','') delivery_date   -- 交货日期
                ,SUM(product_category_num) AS product_category_num
            FROM (
                SELECT  
                    order_code      -- 订单编码
                    ,customer_code  -- 顾客编码
                    ,delivery_date  -- 交货日期
                    ,order_status
                    ,order_storage_type
                    ,create_time
                    ,product_category_num
                FROM udi.ods_supc_gyl_t_hi_order_hh_df 
                WHERE ds=${today}
                AND hh = 7
                AND order_storage_type = 'RCKH' --常规要货
                AND order_status<>'cancel'  --剔除取消
                ) a 
            INNER JOIN (
                SELECT  
                    code            -- 顾客编码
                    ,sap_code       -- sap门店编码
                    ,short_name     -- 门店简称
                    ,level          -- 门店级别
                FROM  udi.ods_supc_gyl_t_base_organization_hh_df 
                WHERE  ds='${today}'
                AND hh=7
                ) c 
            ON a.customer_code = c.code
        INNER JOIN (
            SELECT 
                pos_store_id    -- pos门店id
                ,store_code     -- 门店编码
                ,store_name     -- 门店名称
                ,sap_store_id   -- sap门店id
            FROM argo_2.ads_algo_gyl_base_organization_day_df 
            WHERE ds = MAX_PT('argo_2.ads_algo_gyl_base_organization_day_df')
            ) f 
        ON c.sap_code = f.sap_store_id
        --where f.store_name = '罗源一店'
        GROUP BY f.pos_store_id -- sap门店编码
                ,f.store_code     -- 门店编码
                ,f.store_name     -- 门店名称
                ,REPLACE(SUBSTR(a.delivery_date,1,10),'-','')
)
,yq1 AS (
    SELECT shop_id          -- sap门店编码
          ,store_code     -- 门店编码
          ,store_name     -- 门店名称
          ,delivery_date   -- 交货日期
      FROM jq
      WHERE product_category_num > 50
)
,jq_new AS (
SELECT 
        shop_id
        ,store_code     -- 门店编码
        ,store_name     -- 门店名称
        ,REPLACE(SUBSTR(b_date,1,10),'-','') AS delivery_date
        ,REPLACE(SUBSTR(DATEADD(TO_DATE(REPLACE(SUBSTR(b_date,1,10),'-',''),'yyyymmdd'),1,'dd'),1,10),'-','') AS sale_date
        ,ABS(COALESCE(DATEDIFF(b_date, prev_b_date, 'dd'), 0)) AS delivery_time  -- 处理 NULL 值
FROM (
    SELECT 
        shop_id
        ,store_code     -- 门店编码
        ,store_name     -- 门店名称
        ,TO_DATE(delivery_date, 'yyyymmdd') AS b_date,
        LAG(TO_DATE(delivery_date, 'yyyymmdd'), 1) OVER (
            PARTITION BY shop_id 
            ORDER BY TO_DATE(delivery_date, 'yyyymmdd') DESC
        ) AS prev_b_date
    FROM yq1
) t
ORDER BY 
        shop_id
        ,store_code     -- 门店编码
        ,store_name     -- 门店名称
        , b_date DESC
)
,bhts AS (
    SELECT shop_id
      ,store_code     -- 门店编码
      ,store_name     -- 门店名称
      ,delivery_date  -- 交货日期
      ,sale_date      -- 销售日期
      ,REPLACE(SUBSTR(DATEADD(TO_DATE(sale_date,'yyyymmdd'),delivery_time,'dd'),1,10),'-','') AS sale_end_date --开货量销售截止日
      ,delivery_time  -- 备货天数
FROM jq_new
)
,kc AS (    
    ---销售日当天8点库存
    SELECT SUBSTR(a.ds,1,8) AS sale_date --业务日期
        ,a.shop_id
        ,a.material_code
        --,a.material_unit_code   --开货单位编码
        --,a.new_amount
        ,e.material_base_unit_code    -- 物料基本单位
        --,e.unit_name                  -- 物料基本单位名称
        ,cast(SUM(nvl(a.new_amount*e.unit_molecule/e.unit_denominator,0))AS DOUBLE) as onthewaynum  -- 实时库存
    FROM argo_2.dws_chain_scm_material_change_record_08_df AS a
    LEFT JOIN (
        SELECT 
            DISTINCT 
            material_code               -- 物料编码
            ,material_name              -- 物料名称
            ,material_base_unit_code    -- 物料基本单位
            ,t2.unit_name               -- 物料基本单位名称
            ,material_unit_code         -- 物料开货单位编码
            ,unit_denominator           -- 开货单位转基本单位分母
            ,unit_molecule              -- 开货单位转基本单位分子
        FROM argo_2.dwd_jxc_scm_material_unit_base_df t1
        LEFT JOIN (
            SELECT 
                unit_code   -- 基本单位编码
                ,unit_name  -- 基本单位名称
            FROM (
                SELECT 
                    unit_code,unit_name,ROW_NUMBER() OVER(PARTITION BY unit_code ORDER BY unit_name) AS rn  
                FROM (
                    SELECT 
                        msehi AS unit_code -- 单位编码
                        ,mseht AS unit_name -- 单位名称
                    FROM udi.ods_chain_t006a_df 
                    WHERE ds = MAX_PT('udi.ods_chain_t006a_df')
                    AND spras = '1'
                    GROUP BY msehi,mseht
                    )a
                )b
            WHERE rn=1
        ) t2 
        ON t1.material_base_unit_code = t2.unit_code
        WHERE ds=MAX_PT('argo_2.dwd_jxc_scm_material_unit_base_df')
        ) e 
    ON a.material_code = e.material_code
    AND a.material_unit_code = e.material_unit_code
    WHERE ds >= '${bizdate30_08}'
      AND busi_date = REPLACE(SUBSTR(DATEADD(TO_DATE(SUBSTR(ds,1,8),'yyyymmdd'),-1,'dd'),1,10),'-','')
    GROUP BY SUBSTR(a.ds,1,8) 
        ,a.shop_id
        ,a.material_code
        ,e.material_base_unit_code
)
,zt AS (
    SELECT ds AS sale_date 
          ,shopid
          ,material_code 
          ,onthewaynum --实发数量
          ,onthewayunitcode --基本单位编码
      FROM argo_2.dwd_stock_goods_ontheway_snapshot_hf
      WHERE ds >= '${bizdate30}'
      AND hh = 7
      AND REPLACE(SUBSTR(onthewaydate,1,10),'-','') = REPLACE(SUBSTR(DATEADD(TO_DATE(ds,'yyyymmdd'),-1,'dd'),1,10),'-','') --取昨日在途
)
,sale_kc AS (
        SELECT NVL(kc.sale_date,zt.sale_date) AS sale_date
                ,NVL(kc.shop_id,zt.shopid) AS shop_id
                ,NVL(kc.material_code,zt.material_code) AS material_code
                ,IF(NVL(kc.onthewaynum,0)<=0,0,kc.onthewaynum) + IF(NVL(zt.onthewaynum,0)<=0,0,zt.onthewaynum) AS onthewaynum
                ,NVL(kc.material_base_unit_code,zt.onthewayunitcode) AS material_base_unit_code
            FROM kc
            FULL JOIN zt
            ON kc.shop_id = zt.shopid
            AND kc.material_code = zt.material_code
            AND kc.sale_date = zt.sale_date 
)
,jq_kc_old AS (
        SELECT bhts.shop_id
            ,bhts.delivery_time  -- 备货天数
            ,sale_kc.material_code --物料编码
            ,AVG(sale_kc.onthewaynum)*1.2 AS avg_num_buffer   --物料数量
        FROM bhts
        JOIN sale_kc
        ON bhts.shop_id = sale_kc.shop_id
        and bhts.sale_date = sale_kc.sale_date
        AND sale_kc.onthewaynum > 0
        GROUP BY bhts.shop_id
                ,bhts.delivery_time
                ,sale_kc.material_code
)
,jq_kc AS (
    SELECT bhts.shop_id
      ,bhts.store_code     -- 门店编码
      ,bhts.store_name     -- 门店名称
      ,bhts.delivery_date  -- 交货日期
      ,bhts.sale_date      -- 销售日期
      ,bhts.sale_end_date --开货量销售截止日
      ,bhts.delivery_time  -- 备货天数
      ,sale_kc.material_code --物料编码
      ,ROUND(sale_kc.onthewaynum,2) AS onthewaynum   --物料数量
      ,sale_kc.material_base_unit_code   --基本单位
FROM bhts
JOIN sale_kc
  ON bhts.shop_id = sale_kc.shop_id
 and bhts.sale_date = sale_kc.sale_date
JOIN jq_kc_old AS d
  ON bhts.shop_id = d.shop_id
 and sale_kc.material_code = d.material_code
 AND bhts.delivery_time = d.delivery_time
 and sale_kc.onthewaynum <= d.avg_num_buffer
)
,table_zs AS 
(
    SELECT store_code
      ,ds
      ,SUM(forecast_qty) AS forecast_qty 
FROM alg_prd.ads_forecast_table_evaluation_di
WHERE model = 'final'
  AND ds >= '${bizdate30}'
GROUP BY store_code
      ,ds
)
INSERT OVERWRITE TABLE argo_2.dws_chain_algo_history_month_inventory_df PARTITION(ds = '${bizdate}')
SELECT jq_kc.shop_id
      ,jq_kc.store_code     -- 门店编码
      ,jq_kc.store_name     -- 门店名称
      ,jq_kc.delivery_date  -- 交货日期
      ,jq_kc.sale_date      -- 销售日期
      ,jq_kc.sale_end_date --开货量销售截止日
      ,jq_kc.delivery_time  -- 备货天数
      ,jq_kc.material_code --物料编码
      ,jq_kc.onthewaynum   --物料数量
      ,jq_kc.material_base_unit_code   --基本单位
      ,SUM(table_zs.forecast_qty) AS forecast_qty --预测桌数 
FROM jq_kc
LEFT JOIN table_zs
     ON jq_kc.store_code = table_zs.store_code
    AND jq_kc.sale_date <= table_zs.ds
    AND jq_kc.sale_end_date > table_zs.ds
--WHERE jq_kc.store_name = '罗源一店'
--  AND jq_kc.material_code = '3000666'
GROUP BY jq_kc.shop_id
      ,jq_kc.store_code     -- 门店编码
      ,jq_kc.store_name     -- 门店名称
      ,jq_kc.delivery_date  -- 交货日期
      ,jq_kc.sale_date      -- 销售日期
      ,jq_kc.sale_end_date --开货量销售截止日
      ,jq_kc.delivery_time  -- 备货天数
      ,jq_kc.material_code --物料编码
      ,jq_kc.onthewaynum   --物料数量
      ,jq_kc.material_base_unit_code   --基本单位
;

---分三类 2天，3天，>=4天
INSERT OVERWRITE TABLE argo_2.dws_chain_algo_history_month_inventory_level_df PARTITION(ds = '${bizdate}')
SELECT shop_id,
       store_code, 
       material_code,
       material_base_unit_code,
       MAX(store_name) AS store_name,
       CASE WHEN delivery_time IN (2,3) THEN delivery_time ELSE 4
       END AS delivery_time,  
       ROUND(MIN(CAST(onthewaynum AS DOUBLE)),2) AS onthewaynum_1,
       ROUND((AVG(CAST(onthewaynum AS DOUBLE)) + MIN(CAST(onthewaynum AS DOUBLE)))/2,2) AS onthewaynum_2,
       ROUND(AVG(CAST(onthewaynum AS DOUBLE)),2) AS onthewaynum_3,
       ROUND((AVG(CAST(onthewaynum AS DOUBLE)) + MAX(CAST(onthewaynum AS DOUBLE)))/2,2) AS onthewaynum_4,
       ROUND(MAX(CAST(onthewaynum AS DOUBLE)),2) AS onthewaynum_5,
       ROUND(MIN(forecast_qty),0) AS forecast_qty_1,
       ROUND((AVG(forecast_qty) + MIN(forecast_qty))/2,0) AS forecast_qty_2,
       ROUND(AVG(forecast_qty),0) AS forecast_qty_3,
       ROUND((AVG(forecast_qty) + MAX(forecast_qty))/2,0) AS forecast_qty_4,
       ROUND(MAX(forecast_qty),0) AS forecast_qty_5
FROM argo_2.dws_chain_algo_history_month_inventory_df
WHERE ds = '${bizdate}' 
AND CAST(onthewaynum AS DOUBLE) > 0
    AND CAST(forecast_qty AS DOUBLE) > 0
    --AND shop_id = '48BC8BECDC741771000163E32A492085'
    --AND material_code = '4023987'
GROUP BY shop_id,
         store_code, 
         material_code,
         material_base_unit_code,
         CASE WHEN delivery_time IN (2,3) THEN delivery_time
              ELSE 4
         END
;
--  CREATE TABLE IF NOT EXISTS argo_2.dws_chain_algo_history_month_inventory_level_df(
-- 	shop_id STRING COMMENT '门店id',
-- 	 store_code STRING COMMENT '门店code',
-- 	 material_code STRING COMMENT '物料编码',
-- 	 material_base_unit_code STRING COMMENT '基本单位编码',
-- 	 store_name STRING COMMENT '门店名称',
-- 	 delivery_time STRING COMMENT '备货天数分组',
-- 	 onthewaynum_1 STRING COMMENT '备货数量_低水位',
-- 	 onthewaynum_2 STRING COMMENT '备货数量_中低水位',
-- 	 onthewaynum_3 STRING COMMENT '备货数量_中水位',
-- 	 onthewaynum_4 STRING COMMENT '备货数量_中高水位',
-- 	 onthewaynum_5 STRING COMMENT '备货数量_高水位',
-- 	 forecast_qty_1 STRING COMMENT '预测桌数_低水位',
-- 	 forecast_qty_2 STRING COMMENT '预测桌数_中低水位',
-- 	 forecast_qty_3 STRING COMMENT '预测桌数_中水位',
-- 	 forecast_qty_4 STRING COMMENT '预测桌数_中高水位',
-- 	 forecast_qty_5 STRING COMMENT '预测桌数_高水位'
-- ) 
-- PARTITIONED BY (ds STRING) 
-- STORED AS ALIORC  
-- TBLPROPERTIES ('columnar.nested.type'='true',
-- 	 'comment'='过去一个月门店库存及预测桌数');


--  CREATE TABLE IF NOT EXISTS argo_2.dws_chain_algo_history_month_inventory_df(
-- 	shop_id STRING COMMENT '门店id',
-- 	 store_code STRING COMMENT '门店code',
-- 	 store_name STRING COMMENT '门店名称',
-- 	 delivery_date STRING COMMENT '交货日期',
-- 	 sale_date STRING COMMENT '销售日期',
-- 	 sale_end_date STRING COMMENT '开货量销售截止日',
-- 	 delivery_time STRING COMMENT '备货天数',
-- 	 material_code STRING COMMENT '物料编码',
-- 	 onthewaynum STRING COMMENT '物料数量(基本单位)',
-- 	 material_base_unit_code STRING COMMENT '基本单位编码',
-- 	 forecast_qty STRING COMMENT '预测桌数'
-- ) 
-- PARTITIONED BY (ds STRING) 
-- STORED AS ALIORC  
-- TBLPROPERTIES ('columnar.nested.type'='true',
-- 	 'comment'='过去一个月门店库存及预测桌数');