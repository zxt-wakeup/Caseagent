--odps sql 
--********************************************************************--
--创建时间:2025-02-19 10:42:34
--创建者:吴兴宇-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;
INSERT OVERWRITE TABLE alg_prd.ads_algo_today_plan_shipment_df PARTITION (ds = '${todayhh}')
WITH  store AS 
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
    ) b
    ON 
        a.order_code = b.order_code
    WHERE 
        REPLACE(SUBSTR(b.create_time, 1, 10), '-', '') = ${today}
        AND REPLACE(SUBSTR(b.delivery_date, 1, 10), '-', '') = ${tomorrow}
) t
GROUP BY 
    t.order_code,
    t.customer_code,
    t.delivery_date,
    t.create_time,
    t.unit_no,
    t.sap_product_code
        
)
,table2 AS 
(
    SELECT  material_code -- 物料编码
            ,customer_code
            ,SUM(recommend_byyy) AS total_yesterday_recommend_num -- 推荐订货数
    FROM    alg_prd.ads_seal_stock_all_index_di
    WHERE   ds = MAX_PT('alg_prd.ads_seal_stock_all_index_di')
    GROUP BY material_code
             ,customer_code
)
,table3 AS 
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
table4 as(  -- 做单位处理
SELECT  
        t1.order_code
        ,t1.customer_code
        ,t1.delivery_date
        ,t1.create_time
        ,t1.unit_no
        ,t1.sap_product_code
        ,t1.total_real_ship_num_sum
        ,cast(nvl(t1.total_real_ship_num_sum*t3.unit_molecule/t3.unit_denominator,0)AS DOUBLE) as onTheWayNum
FROM    
   table1 t1  -- 明细表
left join table3 t3
on 
    t1.sap_product_code=t3.material_code
and 
    t1.unit_no = t3.material_unit_code
),
table5 as  -- 店物料的一个下单量
(
    select 
    customer_code,
    sap_product_code,
    sum(t4.onTheWayNum) as onTheWayNum 
    from table4 t4
    GROUP BY  customer_code,sap_product_code
)
,
table6 as( -- 主表关联上 两个字段
select 
        m.pos_store_id
        ,m.shop_name
        ,m.material_code
        ,m.material_name
        ,m.customer_code
        ,m.store_code
        ,t5.onTheWayNum
        ,t2.total_yesterday_recommend_num
from material m
LEFT join table5 t5
on m.customer_code=t5.customer_code 
and m.material_code=t5.sap_product_code
left JOIN  table2 t2
on m.customer_code=t2.customer_code and m.material_code=t2.material_code)
--sELECT count(1) from table6 a where EXISTS(SELECT 1 from table5 b where a.customer_code = b.customer_code and a.material_code = b.sap_product_code)
--sELECT count(1) from table6 a where onTheWayNum is not null
SELECT 	t6.pos_store_id,
	 t6.shop_name,
	 t6.material_code,
	 t6.material_name,
	 t6.customer_code,
     t6.store_code,
     t6.onTheWayNum,
	 t6.total_yesterday_recommend_num,
    nvl(t6.onTheWayNum,nvl(t6.total_yesterday_recommend_num,0)) as today_plan_shipment 
FROM  table6 t6;