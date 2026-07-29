--odps sql 
--********************************************************************--
--创建时间:2024-07-23 16:59:18
--创建者:刘杰 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

WITH table_base1 AS 
    (SELECT 
        store_name,material_code,material_name,flag
        ,COUNT(1) AS flag_num
    FROM 
        (SELECT 
            store_name,material_code,material_name,order_date_recommend,order_date_real_order,ds
            ,IF(order_date_recommend > order_date_real_order,-1,1) AS flag
            ,ROW_NUMBER() OVER(PARTITION BY store_name,material_code,IF(order_date_recommend > order_date_real_order,-1,1) ORDER BY ds) rn
            FROM alg_prd.ads_seal_stock_all_index_di 
            WHERE ds >= '20240715' AND ds <= '20240721'
            AND category_name = '蔬菜'
            AND store_name LIKE '杭州%'
            AND order_date_recommend <> order_date_real_order
        ) 
    GROUP BY 
        store_name,material_code,material_name,flag
        ,CAST(ds AS INT) - rn
    )

,table_base2 AS 
    (SELECT 
        shop_name,shop_id,material_name,material_code,material_unit,change_amount
        ,SUBSTR(inventory_date,1,10) AS inventory_date,task_code
        ,CASE WHEN change_amount < 0 THEN 1
            WHEN change_amount = 0 THEN 999
            WHEN change_amount > 0 THEN -1
            ELSE 0 
          END AS change_flag
        ,ROW_NUMBER() OVER(PARTITION BY shop_id,material_code,SUBSTR(inventory_date,1,10) ORDER BY inventory_date DESC) rn 
    FROM 
    udi.ods_chain_scm_inventory_count_details_df
    WHERE ds = '20240722'
    AND STATUS = '0'
    AND CAST(inventory_date AS DATETIME ) >= TO_DATE('20240715','yyyymmdd')
    AND CAST(inventory_date AS DATETIME ) <= TO_DATE('20240721','yyyymmdd')
    AND shop_name LIKE '杭州%'
    AND material_code IN (SELECT 
                            material_code
                        FROM 
                            udi.src_chain_scm_material_category_rel_df
                        WHERE ds = MAX_PT ('udi.src_chain_scm_material_category_rel_df') AND category_name = '蔬菜'
                        ))

SELECT 
    store_name,a.material_code,a.material_name,flag AS order_flag,change_flag AS inventory_flag
    ,a.flag_num AS order_flag_num,change_num AS inventory_num
FROM 
    table_base1 a 
LEFT JOIN 
    (SELECT 
    shop_name,material_name,material_code
    ,SUM(change_flag) AS change_flag_num
    ,COUNT(1) AS change_num
    ,SUM(change_flag) change_flag
    FROM 
        table_base2
    GROUP BY 
        shop_name,material_name,material_code
    ) b 
ON  a.store_name = b.shop_name AND a.material_code = b.material_code
;

SELECT shop_name,AVG(change_amount) AS avg_sale FROM 
    alg_prd.dws_chain_scm_material_change_record_df
WHERE ds = '20240725'
AND busi_date >= '20240716' AND busi_date <= '20240722'
AND shop_name LIKE '杭州%'
AND change_type = 'REDUCE_SALE'
AND material_code IN ('1012399','1000198','4000629','4700046','1000154','4025029','1012397','4026382','4700060')
GROUP BY shop_name

;

WITH table_base1 AS 
    (SELECT 
        store_name,material_code,material_name,flag
        ,COUNT(1) AS flag_num
    FROM 
        (SELECT 
            store_name,material_code,material_name,order_date_recommend,order_date_real_order,ds
            ,IF(order_date_recommend > order_date_real_order,-1,1) AS flag
            ,ROW_NUMBER() OVER(PARTITION BY store_name,material_code,IF(order_date_recommend > order_date_real_order,-1,1) ORDER BY ds) rn
            FROM alg_prd.ads_seal_stock_all_index_di 
            WHERE ds >= '20240715' AND ds <= '20240721'
            AND category_name = '蔬菜'
            AND store_name LIKE '杭州%'
            AND order_date_recommend <> order_date_real_order
        ) 
    GROUP BY 
        store_name,material_code,material_name,flag
        ,CAST(ds AS INT) - rn
    HAVING COUNT(1) = 7
    )
SELECT  a.store_name,a.material_code,a.material_name,a.order_date_recommend,a.order_date_real_order,c.ds
        ,CEIL(c.sell_num_avg_sellday/c.spec_proportion)*c.spec_proportion AS new_order_date_recommend,c.spec_proportion
        ,CEIL(c.reduce_last1/c.spec_proportion) * c.spec_proportion AS new_order_date_recommend1
        ,a.order_date_recommend+(d.order_date_real_order-d.order_date_recommend) AS new_order_date_recommend2
        ,e.order_date_recommend AS new_order_date_recommend3

FROM    alg_prd.ads_seal_stock_all_index_di a 
LEFT JOIN 
    (SELECT store_name,material_code,ds,sell_num_avg_sellday,spec_proportion,reduce_last1
    FROM alg_prd.ads_algo_material_recommend_check_df WHERE SUBSTR(ds,1,8) >= '20240713' AND SUBSTR(ds,9,2) = '13') c  
ON  a.store_name = c.store_name AND a.material_code = c.material_code 
AND TO_CHAR(DATEADD(TO_DATE(a.ds,'yyyymmdd'),-2,'dd'),'yyyymmdd') = SUBSTR(C.ds,1,8)
LEFT JOIN 
    (SELECT *
    FROM alg_prd.ads_seal_stock_all_index_di WHERE ds >= '20240714') d  
ON  a.store_name = d.store_name AND a.material_code = d.material_code 
AND TO_CHAR(DATEADD(TO_DATE(a.ds,'yyyymmdd'),-1,'dd'),'yyyymmdd') = d.ds
LEFT JOIN 
    (SELECT *
    FROM alg_prd.ads_seal_stock_all_index_di WHERE ds <= '20240714' AND ds >= '20240708') e  
ON  a.store_name = e.store_name AND a.material_code = e.material_code 
AND TO_CHAR(DATEADD(TO_DATE(a.ds,'yyyymmdd'),-7,'dd'),'yyyymmdd') = e.ds
WHERE   a.ds >= '20240715'
AND     a.ds <= '20240721'
AND     a.category_name = '蔬菜'
AND     a.store_name LIKE '杭州%'
AND     a.order_date_recommend <> a.order_date_real_order
AND EXISTS 
    (SELECT 1 FROM table_base1 b WHERE a.store_name = b.store_name AND a.material_code = b.material_code)
ORDER BY 
    a.store_name,a.material_code,c.ds
;

