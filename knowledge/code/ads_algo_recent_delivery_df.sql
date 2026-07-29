--odps sql 
--********************************************************************--
--创建时间:2025-03-13 17:01:15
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
    t.delivery_date,
    t.create_time,
    t.unit_no,
    t.sap_product_code,
    --t.real_ship_num,
    t.arrival_period,
    SUM(t.real_ship_num) AS real_ship_num_sum
FROM (
    SELECT 
        b.order_code,
        b.customer_code,
        b.delivery_date,
        b.create_time,
        a.unit_no,
        a.sap_product_code,
        a.arrival_period,
        a.real_ship_num 
    FROM (
        SELECT 
            order_code,
            sap_product_code,
            sum(NVL(real_ship_num, order_num)) AS real_ship_num, 
            unit_no,
            arrival_period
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
            arrival_period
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
            AND TO_CHAR(delivery_date, 'yyyymmdd') < ${today}
    ) b
    ON 
        a.order_code = b.order_code

) t
-- where customer_code='0N50000003'
-- and sap_product_code='3002668'
GROUP BY 
    t.order_code,
    t.customer_code,
    t.delivery_date,
    t.create_time,
    t.unit_no,
    t.sap_product_code,
    t.arrival_period

        
)
,ranked_data AS (
    SELECT 
        *,
        ROW_NUMBER() OVER (
            PARTITION BY customer_code,sap_product_code
            ORDER BY create_time  DESC 
        ) AS rn
    FROM 
        table1
)
-- 筛选出每个分组内 rn 为 1 的记录，即距离当天最近的 delivery_date 那组数据
,t2 as (
    SELECT 
    order_code,
    customer_code,
    delivery_date,
    create_time,
    unit_no,
    sap_product_code,
    arrival_period,
    real_ship_num_sum
FROM 
    ranked_data
WHERE 
    rn = 1

)
,table3 as (SELECT 
    t2.order_code,
    t2.customer_code,
    t2.delivery_date,
    t2.create_time,
    t2.unit_no,
    t2.sap_product_code,
    t2.arrival_period,
    t2.real_ship_num_sum,
    s.store_code,
    s.store_name
    from t2 
left join store s
on t2.customer_code =s.code
where s.code is not null
--and t2.sap_product_code=m.material_code
)
,table4 AS   --读取基本单位数据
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
)
--,table5 as(  -- 做单位处理
INSERT OVERWRITE TABLE alg_prd.ads_algo_recent_delivery_df PARTITION (ds = '${todayhh}')
SELECT  
        t3.order_code
        ,t3.customer_code
        --,TO_CHAR(t3.delivery_date, 'yyyymmdd') as 
        ,t3.delivery_date as recent_delivery_date
        --,t3.delivery_date as recent_delivery_date
        ,t3.create_time
        ,t3.sap_product_code as material_code
        ,t3.store_code
        --,t3.real_ship_num_sum
        ,cast(nvl(t3.real_ship_num_sum*t4.unit_molecule/t4.unit_denominator,0)AS DOUBLE) as recent_ship_num
        ,t3.unit_no
        ,t4.unit_name
FROM    
   table3 t3  
left join table4 t4
on 
    t3.sap_product_code=t4.material_code
and 
    t3.unit_no = t4.material_unit_code