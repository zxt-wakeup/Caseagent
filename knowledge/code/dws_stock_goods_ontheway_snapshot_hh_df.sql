--odps sql 
--********************************************************************--
--创建时间:2025-02-10 13:58:51
--创建者:黄泽艺-杜娅丽 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--

-- CREATE TABLE IF NOT EXISTS alg_prd.dws_stock_goods_ontheway_snapshot_hh_df(
-- 	sap_code STRING COMMENT 'sap门店编码',
-- 	 short_name STRING COMMENT '门店简称',
-- 	 customer_code STRING COMMENT '客户编码',
-- 	 store_code STRING COMMENT '门店编码',
-- 	 shopname STRING COMMENT '门店名称',
-- 	 shopid STRING COMMENT 'pos门店id',
-- 	 material_code STRING COMMENT 'SAP 商品编码',
-- 	 material_name STRING COMMENT '物料名称',
-- 	 onthewaydate DATETIME COMMENT '交货日期',
-- 	 onthewaynum DOUBLE COMMENT '实发数量(基本单位)',
-- 	 onthewayunitcode STRING COMMENT '基本单位code',
-- 	 onthewayunit STRING COMMENT '基本单位名称',
-- 	 currentdate DATETIME COMMENT '当前时间',
-- 	 `version` STRING COMMENT '版本号',
-- 	 etl_time DATETIME COMMENT '数据时间'
-- ) 
-- PARTITIONED BY (ds STRING,
-- 	 hh STRING) 
-- STORED AS ALIORC  
-- TBLPROPERTIES ('comment'='在途物料汇总表');
-- ALTER TABLE alg_prd.dws_stock_goods_ontheway_snapshot_hh_df ADD COLUMNS (order_codes STRING);
-- ALTER TABLE alg_prd_dev.dws_stock_goods_ontheway_snapshot_hh_df ADD COLUMNS (order_codes STRING);
---
set odps.sql.type.system.odps2 = true;
INSERT OVERWRITE TABLE alg_prd.dws_stock_goods_ontheway_snapshot_hh_df PARTITION (ds = ${today},hh=${hour})
with table1 as (
SELECT  a.create_time,
        b.create_time as create_time2,
        c.sap_code          -- sap门店编码
        ,c.short_name       -- 门店简称
        ,a.customer_code    -- 客户编码
        ,b.sap_product_code -- 物料编码
        ,a.delivery_date    -- 交货日期
        ,b.real_ship_num    -- 实发数量
        ,b.unit_no          -- 物料开货单位编码
        ,ce.receive_time    -- 收货时间
        ,ce.receiving_status
        ,ce.submit_receive_time
        ,if(ce.open_bill_id is not null,1,0) as 是否关联上
        ,a.order_status
        ,b.item_status
        ,b.order_code
        ,b.id
        ,(
		CASE 
			WHEN ce.receiving_status = 1 THEN 1 
			WHEN a.order_storage_type = "FRCKH-ZGKC" AND ce.open_bill_status = "receipt" THEN 1
			WHEN a.order_storage_type <> "FRCKH-ZGKC" AND ce.consignment_order_item_status = "SIGN" THEN 1
			ELSE 0 END
	) as receiving_status_new --  = 1签收，0未签收
    ,a.order_storage_type
    ,ce.open_bill_status
    ,ce.consignment_order_item_status
    FROM (
        SELECT  
            order_code      -- 订单编码
            ,customer_code  -- 顾客编码
            ,delivery_date  -- 交货日期
            ,order_status
            ,order_storage_type
            ,create_time
        FROM udi.ods_supc_gyl_t_hi_order_hh_df 
        WHERE ds=${today}
        AND hh=${hour}
        and order_status <> 'cancel'
        -- AND order_status = 'process'   
        -- AND delivery_date >= TO_DATE(${today},'yyyymmdd') 
        -- AND delivery_date < DATEADD(TO_DATE(${today},'yyyymmdd'),2,'dd')
        ) a 
    INNER JOIN (
        SELECT
             id  
            ,order_code          -- 订单编码
            ,sap_product_code   -- 物料编码
            ,item_status        -- 物料状态
            ,nvl(real_ship_num,order_num) as real_ship_num  -- 实收数量
            ,unit_no            -- 物料开货单位编码
            ,line_no
            ,create_time
            ,gaia_product_code
        FROM  udi.ods_supc_gyl_t_hi_order_item_hh_df 
        WHERE  ds=${today}
        AND hh=${hour}
        and item_status <> 'cancel'
        -- AND item_status IN ('ready','delivery','init')  -- 备货中、配送中、待处理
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
    left JOIN (
        select id,order_item_id,open_bill_id,receiving_status,receive_time,material_id,line_no,open_bill_status,unit_type_code,sku_id
                ,consignment_order_item_status,submit_receive_time
        from udi.ods_chain_scm_receive_bill_detail_used_inventory_hf 
        where ds=${today} AND hh=${hour}
    ) ce
    ON b.order_code = ce.open_bill_id 
	AND b.sap_product_code = ce.material_id 
    and b.gaia_product_code = ce.sku_id
    AND ( CASE WHEN ce.line_no IS NOT NULL THEN ce.line_no = b.line_no ELSE 1 = 1 END )
    where 
          nvl(b.item_status,'') NOT IN ("cancel","reject")
        and nvl(a.order_storage_type,'') NOT IN ("FRCKH-NDZZHKH","FRCKH-DZZHKH") -- 非大宗杂货订单
        and (
         (nvl(ce.open_bill_status,'') NOT IN ("cancel","reject") -- 直送收货单不等于取消
        and nvl(ce.consignment_order_item_status,'') NOT in ("CANCEL") -- 非直送收货单不等于取消
         ) or
         (ce.open_bill_id is NULL )
        )
    ),
-- table2 as (
--     SELECT * from table1 where create_time<=TO_DATE(${todayhh}, 'yyyymmddhh') ---创建时间大于当前点的不管 !!!!!todayhh 为当前整点小时
--         and (receiving_status_new=0 
--                 or (是否关联上=0 and order_status = 'process' and item_status IN ('ready','delivery','init')) 
--                 or (receiving_status_new=1 and submit_receive_time>TO_DATE(${todayhh}, 'yyyymmddhh') and submit_receive_time is not null)) --- 签收时间大于当前点的 当作在途
--  ORDER BY create_time DESC
-- )

--
table2 as (
    SELECT * from table1 where create_time<=TO_DATE(${todayhh}, 'yyyymmddhh') ---创建时间大于当前点的不管 !!!!!todayhh 为当前整点小时
         AND (
        (是否关联上 = 1 AND (
            receiving_status_new = 0 
            OR 
            (receiving_status_new = 1 AND submit_receive_time > TO_DATE(${todayhh}, 'yyyymmddhh') AND submit_receive_time IS NOT NULL)
        ))
        OR
        (是否关联上 = 0 AND order_status = 'process' AND item_status IN ('ready', 'delivery', 'init'))
    ) --- 签收时间大于当前点的 当作在途
 ORDER BY create_time DESC
)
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
    ,concat_ws(',', collect_list(d.order_code)) AS order_codes --订单编号

FROM  table2 d 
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


---
-- select * from  alg_prd.dws_stock_goods_ontheway_snapshot_hh_df where ds = ${today} and hh=${hour};