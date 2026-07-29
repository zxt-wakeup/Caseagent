--odps sql 
--********************************************************************--
--创建时间:2025-03-18 15:49:31
--创建者:吴兴宇-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;


WITH store AS 
(
SELECT 
        a.store_code,a.store_name,a.pos_store_id,
        NVL(s.sap_new_code,a.sap_store_id) AS sap_store_id
        ,code
        ,a.city_name
    FROM 
        cmdm.dim_pub_store_basic a 
    LEFT JOIN udi.manual_feishu_jm_store_mapping AS s
           ON s.lose_date IS NULL
          AND a.store_code = s.store_old_code
    LEFT JOIN 
        (SELECT code,sap_code
        FROM udi.ods_supc_gyl_t_base_organization_hh_df 
        WHERE  ds = MAX_PT('udi.ods_supc_gyl_t_base_organization_hh_df')
        AND hh = (SELECT MAX(CAST(hh AS int)) FROM udi.ods_supc_gyl_t_base_organization_hh_df WHERE ds = MAX_PT('udi.ods_supc_gyl_t_base_organization_hh_df')) 
        ) b 
    ON NVL(s.sap_new_code,a.sap_store_id) = sap_code
    WHERE 
        ds = MAX_PT('cmdm.dim_pub_store_basic')
)
,material AS 
(
    SELECT   a.pos_store_id
            ,a.shop_name
            ,a.material_code
            ,a.material_name
            ,b.store_code
            ,b.code as customer_code
    FROM    alg_prd.ads_openstore_material_df A
    left JOIN store b
    ON      a.pos_store_id = b.pos_store_id
    WHERE   ds = MAX_PT('alg_prd.ads_openstore_material_df') 
    GROUP BY a.pos_store_id,a.shop_name,a.material_code,a.material_name,b.store_code,b.code
)
,table1 AS 
(SELECT 
    t.order_code,
    t.customer_code,
    t.unit_no,
    t.sap_product_code,
    SUM(t.total_real_ship_num) AS real_ship_num_sum,
    t.receiver_time,
    t.last_modifier_time,
    t.create_time
FROM (
    SELECT 
        b.order_code,
        b.customer_code,
        b.receiver_time,
        a.last_modifier_time,
        a.unit_no,
        a.sap_product_code,
        a.real_ship_num AS total_real_ship_num,
        a.create_time
    FROM (
        SELECT 
            order_code,
            sap_product_code,
            sum(NVL(real_ship_num, order_num)) AS real_ship_num, 
            unit_no,
            last_modifier_time,
            create_time
        FROM 
            udi.ods_supc_gyl_t_hi_order_item_hh_df
        WHERE 
            ds = ${today}
            AND hh = ${hour}
            and item_status <> 'cancel'
        GROUP BY 
            order_code,
            sap_product_code,
            unit_no,
            last_modifier_time,
            create_time
    ) a
    INNER JOIN (
        SELECT 
            order_code,
            customer_code,
            receiver_time  --收货时间
        FROM 
            udi.ods_supc_gyl_t_hi_order_hh_df
        WHERE 
            ds = ${today}
            AND hh = ${hour}
            and order_status <> 'cancel'
    ) b
    ON 
        a.order_code = b.order_code
) t
GROUP BY 
    t.order_code,
    t.customer_code,
    t.unit_no,
    t.sap_product_code,
    t.receiver_time,
    t.last_modifier_time,
    t.create_time
)
,table2 AS 
(
    SELECT  DISTINCT material_code -- 物料编码
            ,material_name -- 物料名称
            ,material_base_unit_code -- 物料基本单位
            ,t2.unit_name AS unit_name -- 物料基本单位名称
            ,material_unit_code -- 物料开货单位编码
            ,unit_denominator -- 开货单位转基本单位分母
            ,unit_molecule -- 开货单位转基本单位分子
    FROM    alg_prd.dwd_jxc_scm_stock_material_unit_df t1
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
    WHERE   ds = MAX_PT('alg_prd.dwd_jxc_scm_stock_material_unit_df')
),
table3 as(  -- 做单位处理
SELECT  
        t1.order_code
        ,t1.customer_code
        ,t1.unit_no
        ,unit_name
        ,t1.sap_product_code
        ,cast(nvl(t2.unit_molecule/t2.unit_denominator,0)AS DOUBLE) as standard_quantity --转基本单位的理论规格
        ,CAST(NVL(t1.real_ship_num_sum * t2.unit_molecule / t2.unit_denominator,0) AS DOUBLE) AS real_order
        ,t1.receiver_time
        ,t1.last_modifier_time
        ,t1.create_time
FROM    
   table1 t1  -- 明细表
left join table2 t2
on 
    t1.sap_product_code=t2.material_code
and 
    t1.unit_no = t2.material_unit_code
)
,liushui as (         
    select shop_id,a.material_code,change_time,change_type_name,change_type,change_amount as add_goods,material_unit,a.material_unit_code
    ,cast(nvl(t2.unit_molecule/t2.unit_denominator,0)AS DOUBLE) as standard_quantity --转基本单位的理论规格
    from udi.ods_chain_scm_material_change_record_df a

    LEFT join table2 t2
    on a.material_code = t2.material_code
    and a.material_unit_code = t2.material_unit_code

    where ds = MAX_PT('udi.ods_chain_scm_material_change_record_df') 
    and change_type = 'ADD_ORDER_GOODS'
    and replace(substr(change_time,1,10),'-','') >= '${today-40}'
)

,
table4 as  
(
    select 
    customer_code,
    sap_product_code,
    standard_quantity,
    receiver_time,
    real_order
    from table3 t3
    GROUP BY  customer_code,sap_product_code,receiver_time,standard_quantity,real_order
)
,filtered_data AS (
    SELECT 
        a.shop_code,
        a.shop_id,
        a.shop_name,
        a.material_code,
        a.material_name,
        a.create_time,      --物料提交的盘点时间
        a.change_amount,    --盘差
        a.inventory_date    --最近盘点时间
        ,a.sorting_inventory -- 本次盘点库存
        ,a.check_time
        ,a.complete_time
        ,a.material_unit
        ,b.code as customer_code
    FROM 
        udi.src_chain_scm_inventory_count_details_time11_df a
    left JOIN store b
    ON      a.shop_id = b.pos_store_id
    WHERE 
        a.ds = MAX_PT('udi.src_chain_scm_inventory_count_details_time11_df')
),
ranked_data AS (
    SELECT 
        shop_code,
        shop_id,
        shop_name,
        material_code,
        create_time,
        change_amount,
        inventory_date,
        sorting_inventory,
        material_unit,
        check_time,
        complete_time,
        customer_code,
        ROW_NUMBER() OVER (PARTITION BY shop_id, material_code ORDER BY inventory_date DESC) AS rn
    FROM 
        filtered_data
)
-- 筛选出每个分组内 rn 为 1 的记录，即 inventory_date 最大的记录
,rank_result as 
(SELECT 
    a.shop_code,
    a.shop_id,
    a.shop_name,
    a.material_code,
    a.create_time,
    a.change_amount,
    a.material_unit,
    a.inventory_date,
    a.sorting_inventory,
    a.check_time,
    a.complete_time,
    a.customer_code,
    b.change_time,
    b.add_goods,
    b.standard_quantity
FROM 
    ranked_data a
left join liushui b
on a.shop_id=b.shop_id
and a.material_code=b.material_code
WHERE 
    a.rn = 1
    )

,table5 as (SELECT 
    sub.shop_code,
    sub.shop_id,
    sub.shop_name,
    sub.material_code,
    sub.create_time,
    sub.check_time,
    sub.complete_time,
    sub.change_amount,
    sub.material_unit,
    sub.inventory_date,
    sub.sorting_inventory,
    sub.customer_code,
    sub.change_time,
    sub.add_goods,
    sub.standard_quantity
FROM 
(
    SELECT 
        *,
        ROW_NUMBER() OVER (PARTITION BY shop_id, material_code ORDER BY change_time DESC) AS rnk
    FROM 
        rank_result
    WHERE 
        change_time < complete_time
) AS sub
WHERE 
    sub.rnk = 1)
    
INSERT OVERWRITE TABLE alg_prd.ads_algo_inventory_count_isnormal_df PARTITION (ds = '${todayhh}')  
    SELECT 
    a.pos_store_id,
    a.shop_name,
    a.material_code,
    a.material_name,
    a.customer_code,
    a.store_code,
    t5.change_time, --收货时间
    t5.standard_quantity,
    t5.change_amount, 
    t5.material_unit,
    t5.check_time,  -- 盘点时间
    t5.complete_time,  -- 盘点完成时间
    t5.sorting_inventory, --盘点库存
    t5.add_goods, --收货入库数量
    -- 根据条件判断 is_normal 字段的值
    CASE 
             when t5.check_time < t5.change_time 
             AND t5.change_amount > 0.5 * t5.standard_quantity
             and t5.sorting_inventory > t5.add_goods
        THEN '收货异常'
        ELSE '正常'
    END AS is_normal   --物料最近盘点是否异常
FROM 
    material a
left JOIN 
    table5 t5
ON 
    a.pos_store_id = t5.shop_id 
    AND a.material_code = t5.material_code
    ;



-- CREATE TABLE IF NOT EXISTS alg_prd_dev.ads_algo_inventory_count_isnormal_df(
-- 	pos_store_id STRING COMMENT '门店id',
-- 	 shop_name STRING COMMENT '门店名称',
-- 	 material_code STRING COMMENT '物料编码',
-- 	 material_name STRING COMMENT '物料名称',
-- 	 customer_code STRING,
-- 	 store_code STRING,
-- 	 change_time DATETIME COMMENT '库存流水收货入库时间',
-- 	 standard_quantity STRING COMMENT '标准规格',
-- 	 change_amount STRING COMMENT '盘差',
-- 	 material_unit STRING COMMENT '单位',
-- 	 check_time DATETIME COMMENT '最近盘点核查时间',
--      complete_time DATETIME COMMENT '最近盘点完成时间',
--      sorting_inventory STRING COMMENT '盘点库存',
--      add_goods STRING COMMENT '收货入库',
-- 	 is_normal STRING COMMENT '最近盘点是否正常'
-- ) 
-- PARTITIONED BY (ds STRING) 
-- STORED AS ALIORC  
-- TBLPROPERTIES ('columnar.nested.type'='true',
-- 	 'comment'='最近盘点是否正常') 
-- LIFECYCLE 36500;

