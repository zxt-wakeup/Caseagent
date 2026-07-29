--odps sql 
--********************************************************************--
--创建时间:2025-12-25 14:22:58
--创建者:吴兴宇-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

WITH table1 as (
select shop_id,shop_name,material_name,material_code,material_unit_name,material_unit_code,COUNT(1) as collect_count
from udi.ods_chain_scm_collect_df
where ds = MAX_PT('udi.ods_chain_scm_collect_df')
and  charge_against_status = 0
and create_time  >= TO_DATE('${today_30}', 'yyyymmdd')
group by shop_id,shop_name,material_name,material_code,material_unit_name,material_unit_code
)
-- 单位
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
)
,table3 as (
select 
    b.material_code,
    b.material_unit_code, 
    b.material_base_unit_code,
    b.unit_name,
    b.unit_denominator,
    b.unit_molecule
    from udi.ods_chain_scm_inventory_df a 
inner join table2 b
on a.material_code = b.material_code 
and a.material_unit_code = b.material_unit_code
where ds = MAX_PT('udi.ods_chain_scm_inventory_df')
GROUP BY b.material_code,
    b.material_unit_code, 
    b.material_base_unit_code,
    b.unit_name,
    b.unit_denominator,
    b.unit_molecule
)
,order_time AS 
(SELECT 
    t.customer_code,
    max(t.create_time) as create_time,
    t.sap_product_code

FROM (
    SELECT 
        b.customer_code,
        a.create_time,
        a.sap_product_code
    FROM (
        SELECT 
            order_code,
            sap_product_code,
            create_time
        FROM 
            udi.ods_supc_gyl_t_hi_order_item_hh_df
        WHERE 
            ds = ${today}
            AND hh = ${hour}
        GROUP BY 
            order_code,
            sap_product_code,
            create_time
    ) a
    INNER JOIN (
        SELECT 
            order_code,
            customer_code
        FROM 
            udi.ods_supc_gyl_t_hi_order_hh_df
        WHERE 
            ds = ${today}
            AND hh = ${hour}
    ) b
    ON 
        a.order_code = b.order_code
) t
GROUP BY 
    t.customer_code,
    t.sap_product_code  
)
,store AS 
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
,table4 as (
select 
    customer_code,
    create_time,
    sap_product_code as material_code,
    pos_store_id
    from order_time 
    left join store on customer_code = code
)
INSERT OVERWRITE TABLE argo_2.dwd_jxc_scm_collect_count_df PARTITION (ds = '${bizdate}')
select 
    t1.shop_id,
    t1.shop_name,
    t1.material_name,
    t1.material_code,
    t1.material_unit_name as unit_name,
    t1.material_unit_code as unit_code,
    t3.unit_denominator,
    t3.unit_molecule,
    t3.unit_name as base_unit_name,
    t3.material_base_unit_code as base_unit_code,
    t1.collect_count,
    t4.create_time
    from table1 t1 
    left join table3 t3
    on t1.material_code = t3.material_code
    and t1.material_unit_code = t3.material_unit_code
    left join table4 t4
    on t1.shop_id = t4.pos_store_id
    and t1.material_code = t4.material_code
;



-- create table if not EXISTS argo_2.dwd_jxc_scm_collect_count_df(
--         shop_id STRING comment '门店ID',
--         shop_name STRING comment '门店名称',
--         material_name string comment '物料名称',
--         material_code string comment '物料code',
--         unit_name STRING COMMENT '单位名称',
--         unit_code STRING COMMENT '单位名称',
--         unit_denominator string comment '分母',
--         unit_molecule string comment '分子',
--         base_unit_name string comment '物料基本单位名称',
--         base_unit_code string comment '物料基本单位code',
--         collect_count string comment '领用次数',
--         create_time string comment '上次开货时间'
-- )
-- comment '物料单位码表'
-- PARTITIONED BY
-- (
-- ds string comment '日期'
-- );
