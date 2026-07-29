--odps sql 
--********************************************************************--
--创建时间:2024-09-04 19:36:53
--创建者:刘杰 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

WITH table1 AS 
    (SELECT 
        a.shop_id,a.store_name,a.material_code,b.material_name,order_date_real_order,COUNT(1) AS order_real_num
        ,IF(c.holiday_flag > 0,'非工作日','工作日') AS is_weekend
    FROM 
        alg_prd.ads_seal_stock_all_index_di a 
    left join (
        select shop_id,store_code,material_code,max(material_name) as material_name 
        from alg_prd.ads_seal_stock_all_index_di
        where ds >= '${biz-14}'
        GROUP BY shop_id,store_code,material_code
    ) b
    on a.shop_id = b.shop_id
    and a.material_code = b.material_code

    LEFT JOIN 
        (SELECT  IF(day_of_week_name IN ('星期五','星期六','星期日') AND is_working_day = 0,1,0) + int(is_holiday) AS holiday_flag,date_time AS sale_date
    FROM    cmdm.dim_date_ya) c  
    ON  TO_DATE(a.ds,'yyyymmdd') = c.sale_date
    WHERE ds >= '${biz-14}'
    AND parent_category_name IN ('保鲜','果蔬')
    AND order_date_real_order > 0
    AND is_recommend = '1'
    GROUP BY 
        a.shop_id,a.store_name,a.material_code,b.material_name,order_date_real_order,IF(c.holiday_flag > 0,'非工作日','工作日')
    )

INSERT OVERWRITE TABLE alg_prd.dwd_algo_material_order_num_di PARTITION (ds = '${today}')
SELECT 
    a.shop_id,a.store_name,a.material_code,a.material_name
    ,to_json(map_agg(a.is_weekend,order_real_json)) AS order_real_json
    ,to_json(map_agg(a.is_weekend,order_real_rate)) AS order_real_rate
    ,to_json(map_agg(a.is_weekend,order_date_real_order)) AS order_date_real_order
FROM 
    (SELECT 
        shop_id,store_name,material_code,material_name,is_weekend
        ,to_json(map_agg(order_date_real_order,order_real_num)) AS order_real_json
        ,MAX(order_real_num) / SUM(order_real_num) AS order_real_rate
    FROM 
        table1
    GROUP BY 
        shop_id,store_name,material_code,material_name,is_weekend
    HAVING
        SUM(order_date_real_order) > 0 AND SUM(order_real_num) > 3
    ) a 
LEFT JOIN 
    (SELECT 
        shop_id,store_name,material_code,material_name,order_date_real_order,is_weekend
        ,ROW_NUMBER() OVER (PARTITION BY shop_id,material_code,is_weekend ORDER BY order_real_num DESC) rn
    FROM 
        table1
    ) b
ON  a.shop_id = b.shop_id AND a.material_code = b.material_code AND a.is_weekend = b.is_weekend
WHERE b.rn = 1
GROUP BY
    a.shop_id,a.store_name,a.material_code,a.material_name
;
