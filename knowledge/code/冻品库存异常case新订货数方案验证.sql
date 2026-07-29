--odps sql 
--********************************************************************--
--创建时间:2024-07-26 13:48:56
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
    (SELECT store_code,store_name,shop_id,material_code,material_name,surplus_available_stock,trans_sell_num_avg
    ,spec_proportion,recommendunit,recommendunitcode,material_base_unit_name,material_base_unit_code,sell_num_low,sell_num_hight
    FROM alg_prd.ads_algo_material_recommend_check_df
    WHERE ds = '${todayhh}'
    AND order_type = '冷冻'
    AND is_distribute = '是'
    AND order_inspection = '疑似检测到多日订货数据异常'
    )
,table_base2 AS 
    (SELECT shop_id,material_code,AVG(surplus_available_stock) AS surplus_available_stock 
    FROM alg_prd.dwd_seal_stock_scm_inventory_df WHERE ds >= TO_CHAR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'),-5,'dd'),'yyyymmdd')
    AND ds <= '${bizdate}' GROUP BY shop_id,material_code)
,table_base3 AS 
    (SELECT 
        a.shop_id,b.material_code,NVL(real_order,0) AS real_order
    FROM 
        (SELECT shop_id,material_code FROM alg_prd.ads_seal_stock_all_index_di 
        WHERE ds >= TO_CHAR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'),-5,'dd'),'yyyymmdd')
        AND ds <= '${bizdate}'
        GROUP BY shop_id,material_code HAVING SUM(IF(NVL(real_order,0)>0,1,0)） <= 3
        ) a 
    LEFT JOIN 
        (SELECT shop_id,material_code,real_order FROM alg_prd.ads_seal_stock_all_index_di 
        WHERE ds = '${bizdate}'
        ) b  
    ON  a.shop_id = b.shop_id AND a.material_code = b.material_code
    )
SELECT 
    a.store_name,a.material_code,a.material_name
    ,ceil(sell_num_hight/spec_proportion) AS recommendnum
    ,recommendunitcode,recommendunit
FROM 
    table_base1 a 
LEFT JOIN 
    table_base2 c
ON a.shop_id = c.shop_id AND a.material_code = c.material_code
WHERE NOT EXISTS 
    (SELECT 'X' FROM table_base3 b WHERE a.shop_id = b.shop_id AND a.material_code = b.material_code AND b.real_order > trans_sell_num_avg)

AND a.surplus_available_stock <= c.surplus_available_stock

；