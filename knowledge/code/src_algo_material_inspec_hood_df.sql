--@exclude_input=alg_prd.ads_algo_material_avg_dailysales_df
--@exclude_input=udi.ods_chain_scm_material_change_record_df
--@exclude_input=cmdm.dim_date_ya
--odps sql 
--********************************************************************--
--创建时间:2023-09-04 11:10:25
--创建者:李越-数据组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

with sell1 as (
SELECT 
    shop_id,material_code,avg_hight_dailysales,avg_low_dailysales,'${today}' as order_date
FROM 
    alg_prd.ads_algo_material_avg_dailysales_df 
WHERE 
    ds = MAX_PT ('alg_prd.ads_algo_material_avg_dailysales_df')
)
,sell1_new AS --节假日修正高低峰
    (SELECT 
        shop_id,material_code,avg_hight_dailysales,avg_low_dailysales,'${today}' as order_date
    FROM 
        alg_prd.ads_algo_material_avg_dailysales_fix_df 
    WHERE 
        ds = MAX_PT ('alg_prd.ads_algo_material_avg_dailysales_fix_df')
    )
,max_30 AS 
    (SELECT 
        a.shop_id,a.material_code,ROUND(MAX(ABS(NVL(change_amount,0))),2) AS max_qty
    FROM
        alg_prd.dws_chain_scm_material_change_record_df a
    LEFT JOIN 
    (select * from 
        alg_prd.dws_chain_scm_material_change_stat_percentiles_df
        where ds=MAX_PT('alg_prd.dws_chain_scm_material_change_stat_percentiles_df')
         and category_name like '%酒%' and is_new='0'
    ) b
    ON a.shop_id = b.shop_id and a.material_code=b.material_code
    WHERE a.ds = MAX_PT ('alg_prd.dws_chain_scm_material_change_record_df')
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
        alg_prd.dws_chain_scm_material_change_record_df a 
    WHERE ds = MAX_PT ('alg_prd.dws_chain_scm_material_change_record_df')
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
            ,CONCAT('[', if(date_attribute=1,1,0) ,',',if(NVL(festival_holiday,'') <> '',1,0),']') AS fc_list

        FROM 
            alg_prd.ads_alg_ieos_marketing_calendar_df 
        WHERE ds = MAX_PT('alg_prd.ads_alg_ieos_marketing_calendar_df') 
            and TO_CHAR(DATE_ADD(use_date,2),'yyyymmdd') >= '${today}'
                and TO_CHAR(DATE_ADD(use_date,-16),'yyyymmdd') <= '${today}'
    )t
    GROUP BY order_date
)
, material_category AS 
    (SELECT 
        material_code,category_name,parent_category_name,category_id,parent_category_id
    FROM 
        udi.src_chain_scm_material_category_rel_df
    WHERE ds = MAX_PT ('udi.src_chain_scm_material_category_rel_df')
    )
,max_30_in AS 
    (SELECT shop_id,material_code
    ,to_json(map_agg(ds,real_order)) max_30_in
    FROM alg_prd.ads_seal_stock_all_index_di a WHERE ds >= '${biz-30}'
    AND NOT EXISTS 
        (SELECT 1 FROM alg_prd.ads_algo_material_recommend_check_df b WHERE SUBSTR(ds,1,8) >= '${biz-30}'
        AND a.shop_id = b.shop_id AND a.material_code = b.material_code AND a.ds = SUBSTR(b.ds,1,8)
        AND b.recent_order_forbid_date_cnt > 1
        )
    GROUP BY shop_id,material_code
    )
,recommend_abnormal_flag AS 
    (SELECT * FROM alg_prd.dwd_algo_material_recommend_abnormal_flag_di WHERE ds = MAX_PT("alg_prd.dwd_algo_material_recommend_abnormal_flag_di") AND ds >='${bizdate}')
, recommend_learning_about_humanity AS 
    (SELECT * FROM alg_prd.dwd_algo_recommend_learning_about_humanity_di WHERE ds = MAX_PT("alg_prd.dwd_algo_recommend_learning_about_humanity_di") AND ds >='${bizdate}') 
, inventory_count AS 
    (SELECT shop_id,material_code 
    FROM
    (
    SELECT 
        shop_id,material_code,1 AS flag
    FROM 
        (SELECT  
            pos_store_id AS shop_id,store_name,material_code,material_name,inventory_date_last,if_case
            ,ROW_NUMBER() OVER(PARTITION BY pos_store_id,material_code ORDER BY ds DESC) AS rn
        FROM    alg_prd.ads_jxc_inventory_alarm_df_v2 a 
        INNER JOIN 
            (SELECT store_code,pos_store_id FROM cmdm.dim_pub_store_basic WHERE ds = MAX_PT("cmdm.dim_pub_store_basic")) b 
        ON  a.store_code = b.store_code
        WHERE    ds >= '${today-7}'
        AND material_type IN ('保鲜','果蔬') AND inventory_date_last IS NOT NULL
        )
    WHERE rn = 1 AND if_case = 1
    UNION 
    SELECT 
        shop_id,material_code,1 AS flag
    FROM 
        (SELECT  
            pos_store_id AS shop_id,material_code,sorting_inventory,total_diff
            ,ROW_NUMBER() OVER(PARTITION BY pos_store_id,material_code ORDER BY ds DESC) AS rn
        FROM    alg_prd.ads_jxc_inventory_alarm_df a 
        INNER JOIN 
            (SELECT store_code,pos_store_id FROM cmdm.dim_pub_store_basic WHERE ds = MAX_PT("cmdm.dim_pub_store_basic")) b 
        ON  a.store_code = b.store_code
        WHERE    ds >= '${today-4}'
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
        FROM udi.src_chain_scm_inventory_count_details_df a
        WHERE ds = MAX_PT("udi.src_chain_scm_inventory_count_details_df") 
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
    (SELECT * FROM alg_prd.dwd_algo_material_order_num_di WHERE ds = MAX_PT("alg_prd.dwd_algo_material_order_num_di"))
    
INSERT OVERWRITE TABLE alg_prd.src_algo_material_inspec_hood_df PARTITION(ds='${today}')
SELECT 
a.shop_id as pos_store_id,
a.material_code,
a.avg_hight_dailysales,
a.avg_low_dailysales,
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
FROM
sell1_new a       
JOIN 
max_30 b
ON  a.shop_id = b.shop_id
AND a.material_code = b.material_code
JOIN date_type d
on a.order_date=d.order_date
left JOIN 
open3 c
ON  a.shop_id = c.shop_id
AND a.material_code = c.material_code
LEFT JOIN 
   material_category d 
ON a.material_code = d.material_code
LEFT JOIN 
    max_30_in e  
ON a.shop_id = e.shop_id AND a.material_code = e.material_code
LEFT JOIN 
    recommend_abnormal_flag f  
ON a.shop_id = f.shop_id AND a.material_code = f.material_code
LEFT JOIN 
    recommend_learning_about_humanity g  
ON a.shop_id = g.pos_store_id AND a.material_code = g.material_code
LEFT JOIN 
    inventory_count h 
ON a.shop_id = h.shop_id AND a.material_code = h.material_code
LEFT JOIN 
    recommend_habit i 
ON a.shop_id = i.shop_id AND a.material_code = i.material_code
;



