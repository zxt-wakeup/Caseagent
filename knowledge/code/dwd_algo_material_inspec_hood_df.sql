--odps sql 
--********************************************************************--
--create time:2025-10-17 15:42:40
--********************************************************************--
with sell1_new AS --节假日修正高低峰
    (SELECT 
        shop_id,material_code,avg_hight_dailysales,avg_low_dailysales
    FROM 
        argo_2.ads_algo_material_avg_dailysales_fix_df 
    WHERE 
        ds = MAX_PT ('argo_2.ads_algo_material_avg_dailysales_fix_df')
    )
,max_30 AS 
    (SELECT 
        a.shop_id,a.material_code,ROUND(MAX(ABS(NVL(change_amount,0))),2) AS max_qty
    FROM
        argo_2.dws_chain_scm_material_change_record_df a
    LEFT JOIN 
    (select * from 
        argo_2.dws_chain_scm_material_change_stat_percentiles_df
        where ds=MAX_PT('argo_2.dws_chain_scm_material_change_stat_percentiles_df')
         and category_name like '%酒%' and is_new='0'
    ) b
    ON a.shop_id = b.pos_store_id and a.material_code=b.material_code
    WHERE a.ds = MAX_PT ('argo_2.dws_chain_scm_material_change_record_df')
    AND change_type = 'REDUCE_SALE'
    AND TO_DATE(busi_date,'yyyymmdd') >= DATEADD(TO_DATE(${today},'yyyymmdd'),-1,'mm')
    AND (b.material_code IS NULL 
        OR ABS(NVL(change_amount,0))/b.sales_threshold_1 <=3 
        OR ABS(NVL(change_amount,0))<=b.sales_threshold_2)
    GROUP BY 
        a.shop_id,a.material_code
    ),
open3 AS 
    (SELECT 
        shop_id,material_code,ROUND(ABS(NVL(change_amount,0)),2) AS change_amount
    FROM
        argo_2.dws_chain_scm_material_change_record_df a 
    WHERE ds = MAX_PT ('argo_2.dws_chain_scm_material_change_record_df')
    AND change_type = 'REDUCE_SALE'
    AND busi_date = '${bizdate}'
    ),
date_type as (
    SELECT 
        order_date,
        to_json(map_agg(sale_date,fc_list)) AS date_type_list
    FROM 
    (
        SELECT 
            '${today}' as order_date
            ,to_char(use_date,'yyyymmdd') as sale_date 
            ,CONCAT('[', if(date_attribute=1,1,0) ,',',if(festival_holiday is not null,1,0),']') AS fc_list

        FROM 
            argo_2.ads_alg_ieos_marketing_calendar_df 
        WHERE ds = MAX_PT('argo_2.ads_alg_ieos_marketing_calendar_df') 
            and TO_CHAR(DATE_ADD(use_date,2),'yyyymmdd') >= '${today}'
                and TO_CHAR(DATE_ADD(use_date,-16),'yyyymmdd') <= '${today}'
    )t
    GROUP BY order_date
)
, material_category AS 
    (SELECT 
        material_code,category_name,parent_category_name,category_id,parent_category_id
    FROM 
        argo_2.src_jxc_scm_material_category_rel_df
    WHERE ds = MAX_PT ('argo_2.src_jxc_scm_material_category_rel_df')
    )
,max_30_in AS 
    (SELECT shop_id,material_code
    ,to_json(map_agg(ds,real_order)) max_30_in
    FROM argo_2.dwd_jxc_order_sale_stock_all_index_df a WHERE ds >= '${biz-30}'
    AND NOT EXISTS 
        (SELECT 1 FROM alg_prd.ads_algo_material_recommend_check_df b WHERE SUBSTR(ds,1,8) >= '${biz-30}'
        AND a.shop_id = b.shop_id AND a.material_code = b.material_code AND a.ds = SUBSTR(b.ds,1,8)
        AND b.recent_order_forbid_date_cnt > 1
        )
    GROUP BY shop_id,material_code
    )
,recommend_abnormal_flag AS 
    (SELECT * FROM argo_2.dwd_algo_material_recommend_abnormal_flag_df WHERE ds = MAX_PT("argo_2.dwd_algo_material_recommend_abnormal_flag_df") AND ds >='${bizdate}')
, recommend_learning_about_humanity AS 
    (SELECT * FROM argo_2.dwd_algo_recommend_learning_about_humanity_df WHERE ds = MAX_PT("argo_2.dwd_algo_recommend_learning_about_humanity_df") AND ds >='${bizdate}') 
, inventory_count AS 
    (SELECT shop_id,material_code 
    FROM
    (
    SELECT 
        shop_id,material_code,1 AS flag
    FROM 
        (SELECT  
            COALESCE(b.pos_store_id,b1.pos_store_id) AS shop_id,store_name,material_code,material_name,inventory_date_last,if_case
            ,ROW_NUMBER() OVER(PARTITION BY COALESCE(b.pos_store_id,b1.pos_store_id),material_code ORDER BY ds DESC) AS rn
        FROM    alg_prd.ads_jxc_inventory_alarm_df_v2 a 
        left JOIN 
            (SELECT store_code,pos_store_id FROM argo_2.ads_algo_gyl_base_organization_day_df WHERE ds = MAX_PT("argo_2.ads_algo_gyl_base_organization_day_df")) b 
        ON  a.store_code = b.store_code
        left join 
            (SELECT store_old_code,pos_store_id FROM argo_2.ads_algo_gyl_base_organization_day_df WHERE ds = MAX_PT("argo_2.ads_algo_gyl_base_organization_day_df")) b1
        on a.store_code = b1.store_old_code
        WHERE    ds >= '${today-7}'
        AND material_type IN ('保鲜','果蔬') AND inventory_date_last IS NOT NULL
        and COALESCE(b.pos_store_id,b1.pos_store_id) is not null
        )
    WHERE rn = 1 AND if_case = 1
    UNION 
    SELECT 
        shop_id,material_code,1 AS flag
    FROM 
        (SELECT  
            COALESCE(b.pos_store_id,b1.pos_store_id) AS shop_id,material_code,sorting_inventory,total_diff
            ,ROW_NUMBER() OVER(PARTITION BY COALESCE(b.pos_store_id,b1.pos_store_id),material_code ORDER BY ds DESC) AS rn
        FROM    alg_prd.ads_jxc_inventory_alarm_df a 
        left JOIN 
            (SELECT store_code,pos_store_id FROM argo_2.ads_algo_gyl_base_organization_day_df WHERE ds = MAX_PT("argo_2.ads_algo_gyl_base_organization_day_df")) b 
        ON  a.store_code = b.store_code
        left join
            (SELECT store_old_code,pos_store_id FROM argo_2.ads_algo_gyl_base_organization_day_df WHERE ds = MAX_PT("argo_2.ads_algo_gyl_base_organization_day_df")) b1
        on a.store_code = b1.store_old_code
        WHERE    ds >= '${today-4}'
        and COALESCE(b.pos_store_id,b1.pos_store_id) is not null
        )
    WHERE     rn = 1 
    AND ((material_code = '4027693' AND (total_diff > 36 AND sorting_inventory > 36))
        OR (material_code = '4034560' AND (total_diff > 24 AND sorting_inventory > 24))
        OR (material_code = '4025713' AND (total_diff > 480 AND sorting_inventory > 480))
        )
    UNION 
    SELECT shop_id,material_code,0 AS flag
    FROM 
        (SELECT shop_id,material_code,MAX(inventory_date) max_date
        FROM argo_2.src_chain_scm_inventory_count_details_df a
        WHERE ds = MAX_PT("argo_2.src_chain_scm_inventory_count_details_df") 
        AND EXISTS 
            (SELECT 1 FROM alg_prd.ads_material_recommend_num_di b WHERE ds = 'result' AND a.shop_id = b.shopid AND a.material_code = b.material_code)
        GROUP BY 
            shop_id,material_code
        ) a
    WHERE max_date > TO_DATE('${today-7}','yyyymmdd')
    )
    GROUP BY 
        shop_id,material_code 
    HAVING SUM(flag) = 0 
)

,recommend_habit AS 
    (SELECT * FROM argo_2.dwd_algo_material_order_num_df WHERE ds = MAX_PT("argo_2.dwd_algo_material_order_num_df"))
,material as (
    select *,'${today}' as order_date1 from argo_2.dwd_jxc_store_material_base_df
    where ds = '${todayhh}'
)   
INSERT OVERWRITE TABLE argo_2.dwd_algo_material_inspec_hood_df PARTITION(ds='${todayhh}')
SELECT 
m.pos_store_id,
m.material_code,
nvl(a.avg_hight_dailysales,0) as avg_hight_dailysales,
nvl(a.avg_low_dailysales,0) as avg_low_dailysales,
b.max_qty,
NVL(c.change_amount,0) as open_num_today,
d.date_type_list
,NVL(e.max_30_in,'{}') AS max_30_in
,IF(f.material_code IS NOT NULL,1,0) AS recommend_abnormal_flag
,IF(f.material_code IS NOT NULL,NVL(recommend_diff,'{}'),recommend_diff) AS recommend_diff
,IF(g.material_code IS NOT NULL,NVL(turn_day,'{}'),turn_day) AS learning_about_humanity
,IF(h.material_code IS NOT NULL,1,0) AS inventory_y
,order_real_json,NVL(order_real_rate,'{}') AS order_real_rate
,NVL(order_date_real_order,'{}') AS order_date_real_order

from material m 
left join 
sell1_new a       
on a.shop_id = m.pos_store_id
AND a.material_code = m.material_code
left JOIN 
max_30 b
ON  m.pos_store_id = b.shop_id
AND m.material_code = b.material_code
left JOIN 
date_type d
on m.order_date1 = d.order_date
left JOIN 
open3 c
ON  m.pos_store_id = c.shop_id
AND m.material_code = c.material_code
LEFT JOIN 
   material_category d 
ON a.material_code = d.material_code
LEFT JOIN 
    max_30_in e  
ON m.pos_store_id = e.shop_id AND a.material_code = e.material_code
LEFT JOIN 
    recommend_abnormal_flag f  
ON m.pos_store_id = f.shop_id AND a.material_code = f.material_code
LEFT JOIN 
    recommend_learning_about_humanity g  
ON m.pos_store_id = g.pos_store_id AND a.material_code = g.material_code
LEFT JOIN 
    inventory_count h 
ON m.pos_store_id = h.shop_id AND a.material_code = h.material_code
LEFT JOIN 
    recommend_habit i 
ON m.pos_store_id = i.shop_id AND a.material_code = i.material_code
;



-- CREATE TABLE IF NOT EXISTS argo_2.dwd_algo_material_inspec_hood_df(
-- 	pos_store_id STRING COMMENT '门店编码',
-- 	 material_code STRING COMMENT '映射物料编码',
-- 	 avg_hight_dailysales STRING COMMENT '近一周高销',
-- 	 avg_low_dailysales STRING COMMENT '近一周低销',
-- 	 max_qty STRING COMMENT '30天最高销量',
-- 	 open_num_today STRING COMMENT '昨日销量',
-- 	 date_type_list STRING COMMENT '日期类型',
-- 	 max_qty_in STRING COMMENT '30天日配最大开货量',
-- 	 recommend_abnormal_flag STRING COMMENT '异常修正标识',
-- 	 recommend_diff STRING COMMENT '昨日推荐差值',
-- 	 learning_about_humanity STRING,
-- 	 inventory_y STRING COMMENT '库存是否可信',
-- 	 order_real_json STRING COMMENT '近2周下单习惯',
-- 	 order_real_rate STRING COMMENT '偏好比例',
-- 	 order_date_real_order STRING COMMENT '偏好下单数'
-- ) 
-- PARTITIONED BY (ds STRING) 
-- STORED AS ALIORC  
-- TBLPROPERTIES ('comment'='底料兜底逻辑数据');

