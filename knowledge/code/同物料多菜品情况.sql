--odps sql 
--********************************************************************--
--创建时间:2024-07-10 10:09:40
--创建者:刘杰 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

WITH data1 AS 
    (SELECT a.store_code,a.material_code,a.ds,COUNT(DISTINCT dish_code) AS dish_num FROM alg_prd.dwd_dish_status_df a 
    LEFT JOIN 
        (SELECT store_code,dish_unicode,ds,dish_code FROM cmdm.dim_itm_dish WHERE ds = '20240615' GROUP BY store_code,dish_unicode,ds,dish_code) b  
    ON  a.store_code = b.store_code AND a.dish_unicode = b.dish_unicode AND a.ds = b.ds
    WHERE a.ds = '20240615'
    AND a.is_sale = 'Y' AND a.is_delete = 'N'
    GROUP BY a.store_code,a.material_code,a.ds
    HAVING COUNT(DISTINCT dish_code) > 1 
    )
,data2 AS
    (SELECT a.store_code,a.material_code,a.ds,COUNT(DISTINCT dish_code) AS dish_num FROM alg_prd.dwd_dish_status_df a 
    LEFT JOIN 
        (SELECT store_code,dish_unicode,ds,dish_code FROM cmdm.dim_itm_dish WHERE ds = '20240614' GROUP BY store_code,dish_unicode,ds,dish_code) b  
    ON  a.store_code = b.store_code AND a.dish_unicode = b.dish_unicode AND a.ds = b.ds
    WHERE a.ds = '20240614'
    AND a.is_sale = 'Y' AND a.is_delete = 'N'
    GROUP BY a.store_code,a.material_code,a.ds
    HAVING COUNT(DISTINCT dish_code) > 1 
    )
,sell AS 
    (SELECT 
        shop_id,material_code,IF(busi_date >= '20240615','dish_sell2','dish_sell1') AS type,
        ABS(AVG(change_amount)) AS sale_quantity
    FROM alg_prd.dws_chain_scm_material_change_record_df a 
    WHERE ds = '20240704'
    AND busi_date >= '20240601'
    AND busi_date <= '20240630'
    AND change_type = 'REDUCE_SALE'
    GROUP BY 
        shop_id,material_code,IF(busi_date >= '20240615','dish_sell2','dish_sell1')
    )
SELECT 
    a.store_code	
    ,a.material_code
    ,a.dish_num
    ,b.dish_num
    ,d.sale_quantity
    ,e.sale_quantity
FROM 
    data1 a
INNER JOIN 
    data2 b
ON  a.store_code = b.store_code AND a.material_code = b.material_code 
LEFT JOIN 
    cmdm.dim_pub_store_basic c 
ON  a.store_code = c.store_code
LEFT JOIN 
    sell d
ON  c.pos_store_id = d.shop_id AND a.material_code = d.material_code AND d.type = 'dish_sell1'
LEFT JOIN 
    sell e
ON  c.pos_store_id = e.shop_id AND a.material_code = e.material_code AND e.type = 'dish_sell2'
WHERE 
a.dish_num = b.dish_num
AND 
c.ds = '20240709'

;
--看整体物料6月前后半月销量情况
SELECT  
    IF(busi_date >= '20240615','dish_sell2','dish_sell1') AS type
        ,ABS(AVG(change_amount)) AS sale_quantity
FROM    alg_prd.dws_chain_scm_material_change_record_df a
WHERE   ds = '20240704'
AND     busi_date >= '20240601'
AND     busi_date <= '20240630'
AND     change_type = 'REDUCE_SALE'
GROUP BY 
    IF(busi_date >= '20240615','dish_sell2','dish_sell1')