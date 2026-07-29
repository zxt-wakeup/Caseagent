--odps sql 
--********************************************************************--
--创建时间:2025-03-24 10:49:37
--创建者:冯毅-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;



SELECT *
FROM alg_prd.ads_algo_material_recommend_check_df
WHERE ds=2025032320 
and  order_type='新品订货';


SELECT 
    CASE WHEN 
        status=1 AND 
        d.product_id IS NOT NULL AND
        (sourcecode IS NOT NULL AND sourcecode != '') AND
        xp.material_code IS NOT NULL
    THEN 0
    ELSE status END AS status
FROM 
    alg_prd.ads_material_recommend_num_di AS a
    LEFT JOIN thd
        ON a.shopid = thd.shopid
        AND a.material_code = thd.material_code
    LEFT JOIN alg_prd.dwd_dishnew_bom_material_df AS xp
        ON a.store_code = xp.store_code
        AND a.material_code = xp.material_code
        AND xp.ds = MAX_PT('alg_prd.dwd_dishnew_bom_material_df')
    left JOIN today_real_trans c
    on c.s1 = a.store_code and c.m1 = a.material_code
    LEFT JOIN
    (SELECT store.store_code,ll.product_id
    FROM alg_prd.dwd_algo_material_price_df AS ll
    JOIN store 
        ON ll.customer_id = store.customer_code
    WHERE ll.ds = MAX_PT('alg_prd.dwd_algo_material_price_df'))d
    ON a.store_code = d.store_code and a.sourcecode = d.product_id
WHERE
    a.ds = 'result'