--odps sql 
--********************************************************************--
--create time:2025-10-16 16:25:35
--********************************************************************--
WITH table1 AS 
    (SELECT 
        a.shop_id,nvl(d.store_name,a.store_name) as store_name,a.material_code,b.material_name,order_date_real_order,COUNT(1) AS order_real_num
        ,IF(c.holiday_flag > 0,'非工作日','工作日') AS is_weekend
    FROM 
        argo_2.dwd_jxc_order_sale_stock_all_index_df a 
    left join (
        select shop_id,material_code,max(material_name) as material_name 
        from argo_2.dwd_jxc_order_sale_stock_all_index_df
        where ds >= '${biz-14}'
        GROUP BY shop_id,material_code
    ) b
    on a.shop_id = b.shop_id
    and a.material_code = b.material_code
    LEFT JOIN 
        (SELECT  IF(day_of_week_name IN ('星期五','星期六','星期日') AND is_working_day = 0,1,0) + int(is_holiday) AS holiday_flag,date_time AS sale_date
    FROM    cmdm.dim_date_ya) c  
        ON  TO_DATE(a.ds,'yyyymmdd') = c.sale_date
    left join 
        (select * from argo_2.ads_algo_gyl_base_organization_day_df
        where ds = MAX_PT('argo_2.ads_algo_gyl_base_organization_day_df') ) d 
        on a.shop_id = d.pos_store_id
    WHERE a.ds >= '${biz-14}'
    AND parent_category_name IN ('保鲜','果蔬')
    AND order_date_real_order > 0
    AND is_recommend = '1'
    GROUP BY 
        a.shop_id,nvl(d.store_name,a.store_name),a.material_code,b.material_name,order_date_real_order,IF(c.holiday_flag > 0,'非工作日','工作日')
    )

INSERT OVERWRITE TABLE argo_2.dwd_algo_material_order_num_df PARTITION (ds = '${todayhh}')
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

-- CREATE TABLE IF NOT EXISTS argo_2.dwd_algo_material_order_num_df(
-- 	shop_id STRING COMMENT '门店编码',
-- 	 store_name STRING COMMENT '门店名称',
-- 	 material_code STRING COMMENT '物料编码',
-- 	 material_name STRING COMMENT '物料名称',
-- 	 order_real_json STRING COMMENT '门店近2周下单情况',
-- 	 order_real_rate STRING COMMENT '同一订货数下单占比',
-- 	 order_date_real_order STRING COMMENT '最常用订货数'
-- ) 
-- PARTITIONED BY (ds STRING) 
-- STORED AS ALIORC  
-- TBLPROPERTIES ('columnar.nested.type'='true',
-- 	 'comment'='门店蔬菜保鲜常用订货数表');
