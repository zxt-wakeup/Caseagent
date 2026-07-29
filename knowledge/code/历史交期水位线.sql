

--交货日期
SELECT 
FROM udi.ods_supc_gyl_t_hi_order_hh_df

---在途数据表
SELECT shopid
      ,onthewaydate
      ,onthewaynum  --实收数量
      ,onthewayunitcode --基本单位编码
      ,onthewayunit --基本单位名称
FROM alg_prd.dws_stock_goods_ontheway_snapshot_hh_df
WHERE ds = '${today}'
  AND hh = 7

udi.ods_supc_gyl_t_hi_order_hh_df       --内销订单表
udi.ods_supc_gyl_t_hi_order_item_hh_df  --内销订单明细表
udi.ods_chain_scm_receive_bill_detail_used_inventory_hf --收货明细表
alg_prd.dws_stock_goods_inventory_snapshot_hh_df    --库存快照表

----8点剩余可用库存
SELECT shop_id,material_code
FROM alg_prd.dws_stock_goods_inventory_snapshot_hh_df
WHERE ds = '${bizdate}' || '08'
;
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
            FROM cmdm.dim_pub_store_basic 
            WHERE ds = MAX_PT('cmdm.dim_pub_store_basic ')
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
      WHERE product_category_num > 20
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
    FROM alg_prd.dws_chain_scm_material_change_record_30_df AS a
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
        FROM alg_prd.dwd_jxc_scm_stock_material_unit_df t1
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
        WHERE ds=MAX_PT('alg_prd.dwd_jxc_scm_stock_material_unit_df')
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
      FROM alg_prd.dws_stock_goods_ontheway_snapshot_hh_df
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
 and bhts.sale_date = sale_kc.sale_date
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
WHERE jq_kc.store_name = '罗源一店'
  AND jq_kc.material_code = '3000666'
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





select * from cmdm.dim_pub_store_basic where ds = 20250519;


---在途数据表
SELECT shopid
      ,material_code 
      ,count(1)
FROM alg_prd.dws_stock_goods_ontheway_snapshot_hh_df
WHERE ds = '${today}'
  AND hh = 7
  AND REPLACE(SUBSTR(onthewaydate,1,10),'-','') = '${today}'
GROUP BY shopid
      ,material_code 
      HAVING count(1) > 1



SELECT *
FROM alg_prd.dws_chain_scm_material_change_record_df
WHERE ds = '${bizdate}'
  AND shop_name = '罗源一店'


--内销订单明细
ods_supc_gyl_t_hi_order_item_hh_df

--收货明细
ods_chain_scm_receive_bill_detail_used_inventory_hf