WITH table1 as (
SELECT shop_id,shop_name,shop_code,material_code,material_name,material_unit,material_unit_code,change_time,surplus_available_stock
from( 
 SELECT
  *,
  ROW_NUMBER() OVER (PARTITION BY shop_id,material_code ORDER BY id DESC) AS rn
 FROM udi.src_chain_scm_material_change_record_hi
 WHERE ds = '20250113'  and update_time< (select concat(substr(max(update_time),1,14),'00:00') 
                                    from udi.src_chain_scm_material_change_record_hi  WHERE ds = '20250113'))
  where rn=1),
 
 table2 as(
SELECT 
shop_id,shop_name,shop_code,material_code,material_name,material_unit,material_unit_code,update_time,surplus_available_stock,'scm_inventory' as source
  from alg_prd.src_seal_stock_scm_inventory_hour_df a where ds = CONCAT('20250114','08') 
        and not EXISTS (select 1 FROM table1 b where a.shop_id = b.shop_id and a.material_code = b.material_code)
 UNION 
 select *,'change_record' as source from table1       
        )
SELECT * from table2;

---

set odps.sql.type.system.odps2 = true;
SELECT 
    d.sap_code          -- sap门店编码
    ,d.short_name       -- 门店简称
    ,d.customer_code    -- 客户编码
    ,f.store_code       -- 门店编码 
    ,f.store_name AS shopName   -- 门店名称
    ,f.pos_store_id AS shopId   -- pos门店id
    ,d.sap_product_code AS material_code    -- 物料编码
    ,e.material_name                        -- 物料名称
    ,d.delivery_date as onTheWayDate        -- 交货日期
    ,cast(sum(nvl(d.real_ship_num*e.unit_molecule/e.unit_denominator,0))AS DOUBLE) as onTheWayNum  -- 在途数量
    ,e.material_base_unit_code AS onTheWayUnitCode  -- 在途物料基本单位编码
    ,e.unit_name AS onTheWayUnit            -- 在途物料基本单位名称
    ,GETDATE() AS currentDate               -- 当前时间
    ,to_char(GETDATE(),'yyyymmddhh') AS version     -- 数据版本
    ,GETDATE()
FROM (
    SELECT 
        c.sap_code          -- sap门店编码
        ,c.short_name       -- 门店简称
        ,a.customer_code    -- 客户编码
        ,b.sap_product_code -- 物料编码
        ,a.delivery_date    -- 交货日期
        ,b.real_ship_num    -- 实发数量
        ,b.unit_no          -- 物料开货单位编码
    FROM (
        SELECT  
            order_code      -- 订单编码
            ,customer_code  -- 顾客编码
            ,delivery_date  -- 交货日期
        FROM udi.ods_supc_gyl_t_hi_order_hh_df 
        WHERE ds=${today}
        AND hh=${hour}
        AND order_status = 'process'   
        -- AND delivery_date >= TO_DATE(${today},'yyyymmdd') 
        -- AND delivery_date < DATEADD(TO_DATE(${today},'yyyymmdd'),2,'dd')
        ) a 
    INNER JOIN (
        SELECT  
            order_code          -- 订单编码
            ,sap_product_code   -- 物料编码
            ,item_status        -- 物料状态
            ,nvl(real_ship_num,order_num) as real_ship_num  -- 实收数量
            ,unit_no            -- 物料开货单位编码
        FROM  udi.ods_supc_gyl_t_hi_order_item_hh_df 
        WHERE  ds=${today}
        AND hh=${hour}
        AND item_status IN ('ready','delivery','init')  -- 备货中、配送中、待处理
        ) b 
    ON a.order_code = b.order_code
    INNER JOIN (
        SELECT  
            code            -- 顾客编码
            ,sap_code       -- sap门店编码
            ,short_name     -- 门店简称
            ,level          -- 门店级别
        FROM  udi.ods_supc_gyl_t_base_organization_hh_df 
        WHERE  ds=${today}
        AND hh=${hour}
        ) c 
    ON a.customer_code = c.code
    ) d 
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
ON d.sap_product_code = e.material_code
AND d.unit_no = e.material_unit_code
INNER JOIN (
    SELECT 
        pos_store_id    -- pos门店id
        ,store_code     -- 门店编码
        ,store_name     -- 门店名称
        ,sap_store_id   -- sap门店id
    FROM cmdm.dim_pub_store_basic 
    WHERE ds = MAX_PT('cmdm.dim_pub_store_basic ')
    ) f 
ON d.sap_code = f.sap_store_id
GROUP BY 
    d.sap_code
    ,d.short_name
    ,d.customer_code
    ,f.store_code
    ,f.store_name
    ,f.pos_store_id
    ,d.sap_product_code
    ,e.material_name
    ,d.delivery_date
    ,e.material_base_unit_code
    ,e.unit_name;

--
SELECT *  FROM udi.ods_supc_gyl_t_hi_order_hh_df 
    WHERE ds=20250114 AND hh=14 ORDER BY create_time DESC;

--
SELECT *  
FROM  udi.ods_supc_gyl_t_hi_order_item_hh_df 
WHERE  ds=20250114 AND hh=14 ORDER BY create_time DESC;