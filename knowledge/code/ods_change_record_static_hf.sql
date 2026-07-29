--odps sql 
--********************************************************************--
--创建时间:2025-05-15 13:39:44
--创建者:黄泽艺-杜娅丽 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--

INSERT OVERWRITE TABLE alg_prd_dev.ods_change_record_static_hf PARTITION(ds='${todayhh}')
with open2 AS 
    (SELECT 
        shop_id,material_code,material_base_unit_code,'add' AS type
        ,CAST(SUM((change_amount * unit_molecule) / unit_denominator) AS DOUBLE) as open_num_today -- 本期购进
    FROM udi.src_chain_scm_material_change_record_hi a 
    LEFT JOIN 
        (SELECT 
            material_base_unit_code,material_unit_code AS material_unit,material_code AS material,unit_denominator ,unit_molecule 
        FROM 
            alg_prd.dwd_jxc_scm_stock_material_unit_df
        WHERE ds = MAX_PT('alg_prd.dwd_jxc_scm_stock_material_unit_df')
        ) b 
    ON a.material_code = b.material AND a.material_unit_code = b.material_unit
    WHERE ds >='${today-8}' and ds<='${today-7}'
    AND change_type = 'ADD_ORDER_GOODS'
    AND change_time                             
    BETWEEN CONCAT(TO_CHAR(TO_DATE('${today-7}','yyyymmdd'),'yyyy-mm-dd'),' ','08:00:00') 
    AND CONCAT(TO_CHAR(TO_DATE('${today-6}','yyyymmdd'),'yyyy-mm-dd'),' ','08:00:00')
    GROUP BY shop_id,material_code,material_base_unit_code
    )
,open3 AS 
    (SELECT 
        shop_id,material_code,material_base_unit_code
        ,IF(change_type IN ('ADD_ORDER_GOODS'),'add','reduce') AS type
        ,CAST(SUM((ABS(change_amount) * unit_molecule) / unit_denominator) AS DOUBLE) as open_num_today -- 本期购进
    FROM udi.src_chain_scm_material_change_record_hi a 
    LEFT JOIN 
        (SELECT 
            material_base_unit_code,material_unit_code AS material_unit,material_code AS material,unit_denominator ,unit_molecule 
        FROM 
            alg_prd.dwd_jxc_scm_stock_material_unit_df
        WHERE ds = MAX_PT('alg_prd.dwd_jxc_scm_stock_material_unit_df')
        ) b 
    ON a.material_code = b.material AND a.material_unit_code = b.material_unit
    WHERE ds >='${bizdate_1}' AND ds<='${bizdate}'
    AND change_type IN ('ADD_ORDER_GOODS','REDUCE_SALE') 
    AND change_time                             
    BETWEEN CONCAT(TO_CHAR(TO_DATE('${bizdate}','yyyymmdd'),'yyyy-mm-dd'),' ','08:00:00') 
    AND CONCAT(TO_CHAR(TO_DATE('${today}','yyyymmdd'),'yyyy-mm-dd'),' ','08:00:00')
    GROUP BY 
        shop_id,material_code,material_base_unit_code
        ,IF(change_type IN ('ADD_ORDER_GOODS'),'add','reduce')
    ),
open3_new AS 
    (SELECT 
        shop_id,material_code,ROUND(ABS(NVL(change_amount,0)),2) AS change_amount
    FROM
        alg_prd_dev.dws_chain_scm_material_change_record_df a 
    WHERE ds = MAX_PT ('alg_prd_dev.dws_chain_scm_material_change_record_df')
    AND change_type = 'REDUCE_SALE'
    AND busi_date = '${bizdate}'
    ),
max_30 AS 
    (SELECT 
        a.shop_id,a.material_code,ROUND(MAX(ABS(NVL(change_amount,0))),2) AS max_qty
    FROM
        alg_prd_dev.dws_chain_scm_material_change_record_df a
    LEFT JOIN 
    (select * from 
        alg_prd.dws_chain_scm_material_change_stat_percentiles_df
        where ds=MAX_PT('alg_prd.dws_chain_scm_material_change_stat_percentiles_df')
         and category_name like '%酒%' and is_new='0'
    ) b
    ON a.shop_id = b.shop_id and a.material_code=b.material_code
    WHERE a.ds = MAX_PT ('alg_prd_dev.dws_chain_scm_material_change_record_df')
    AND change_type = 'REDUCE_SALE'
    AND TO_DATE(busi_date,'yyyymmdd') >= DATEADD(TO_DATE(${today},'yyyymmdd'),-1,'mm')
    AND (b.material_code IS NULL 
        OR ABS(NVL(change_amount,0))/b.sales_threshold_1 <=3 
        OR ABS(NVL(change_amount,0))<=b.sales_threshold_2)
    GROUP BY 
        a.shop_id,a.material_code
    )
,open4 AS 
    (SELECT 
        shop_id,material_code,material_base_unit_code
        ,IF(change_type IN ('ADD_ORDER_GOODS'),'add','reduce') AS type
        ,CAST(SUM((ABS(change_amount) * unit_molecule) / unit_denominator) AS DOUBLE) as open_num_today -- 本期购进
    FROM udi.src_chain_scm_material_change_record_hi a 
    LEFT JOIN 
        (SELECT 
            material_base_unit_code,material_unit_code AS material_unit,material_code AS material,unit_denominator ,unit_molecule 
        FROM 
            alg_prd.dwd_jxc_scm_stock_material_unit_df
        WHERE ds = MAX_PT('alg_prd.dwd_jxc_scm_stock_material_unit_df')
        ) b 
    ON a.material_code = b.material AND a.material_unit_code = b.material_unit
    WHERE ds = '${bizdate}'
    AND change_type IN ('ADD_ORDER_GOODS','REDUCE_SALE') 
    AND change_time                             
    BETWEEN CONCAT(TO_CHAR(TO_DATE('${today}','yyyymmdd'),'yyyy-mm-dd'),' ','08:00:00') 
    AND CONCAT(TO_CHAR(TO_DATE('${today+1}','yyyymmdd'),'yyyy-mm-dd'),' ','08:00:00')
    GROUP BY 
        shop_id,material_code,material_base_unit_code
        ,IF(change_type IN ('ADD_ORDER_GOODS'),'add','reduce')
    ),
material_replace as (
    select nvl(a.shop_id,b.shop_id) as shop_id,nvl(a.material_code,b.material_code) as material_code,a.change_amount as replace_yesterday_out,b.max_qty as replace_max30_in from open3_new a
    FULL OUTER JOIN max_30 b on a.shop_id = b.shop_id and a.material_code = b.material_code
)

,all_tabs as(
    select shop_id,material_code,material_base_unit_code from open2 GROUP BY shop_id,material_code,material_base_unit_code
    union 
    select shop_id,material_code,material_base_unit_code from open3 GROUP BY shop_id,material_code,material_base_unit_code
    union 
    select shop_id,material_code,material_base_unit_code from open4 GROUP BY shop_id,material_code,material_base_unit_code
)
select nvl(a.shop_id,e.shop_id) as shop_id,
        nvl(a.material_code,e.material_code) as material_code,
        a.material_base_unit_code,
        b.open_num_today as t_7_arrive,
        c.open_num_today as t_1_arrive,
        c1.open_num_today as t_1_out,
        d.open_num_today as t_arrive,
        d1.open_num_today as t_out,
        e.replace_yesterday_out,
        e.replace_max30_in
from all_tabs a 
left join  open2 b on a.shop_id = b.shop_id  and a.material_code = b.material_code and a.material_base_unit_code = b.material_base_unit_code 
left join  open3 c on a.shop_id = c.shop_id  and a.material_code = c.material_code and a.material_base_unit_code = c.material_base_unit_code and c.type='add'
left join  open3 c1 on a.shop_id = c1.shop_id  and a.material_code = c1.material_code and a.material_base_unit_code = c1.material_base_unit_code and c1.type='reduce'
left join  open4 d on a.shop_id = d.shop_id  and a.material_code = d.material_code and a.material_base_unit_code = d.material_base_unit_code and d.type='add'
left join  open4 d1 on a.shop_id = d1.shop_id  and a.material_code = d1.material_code and a.material_base_unit_code = d1.material_base_unit_code and d1.type='reduce'
full OUTER JOIN  material_replace e on a.shop_id = e.shop_id and a.material_code = e.material_code
;



set odps.sql.type.system.odps2 = true;
INSERT OVERWRITE TABLE alg_prd_dev.ods_change_record_static_hf PARTITION(ds='${todayhh}_old')
with open2 AS 
    (SELECT 
        shop_id,material_code,material_base_unit_code,'add' AS type
        ,CAST(SUM((change_amount * unit_molecule) / unit_denominator) AS DOUBLE) as open_num_today -- 本期购进
    FROM udi.ods_chain_scm_material_change_record_df a 
    LEFT JOIN 
        (SELECT 
            material_base_unit_code,material_unit_code AS material_unit,material_code AS material,unit_denominator ,unit_molecule 
        FROM 
            alg_prd.dwd_jxc_scm_stock_material_unit_df
        WHERE ds = MAX_PT('alg_prd.dwd_jxc_scm_stock_material_unit_df')
        ) b 
    ON a.material_code = b.material AND a.material_unit_code = b.material_unit
    WHERE ds = MAX_PT ('udi.ods_chain_scm_material_change_record_df')
    AND change_type = 'ADD_ORDER_GOODS'
    AND change_time                             
    BETWEEN CONCAT(TO_CHAR(TO_DATE('${today-7}','yyyymmdd'),'yyyy-mm-dd'),' ','08:00:00') 
    AND CONCAT(TO_CHAR(TO_DATE('${today-6}','yyyymmdd'),'yyyy-mm-dd'),' ','08:00:00')
    GROUP BY shop_id,material_code,material_base_unit_code
    )
,open3 AS 
    (SELECT 
        shop_id,material_code,material_base_unit_code
        ,IF(change_type IN ('ADD_ORDER_GOODS'),'add','reduce') AS type
        ,CAST(SUM((ABS(change_amount) * unit_molecule) / unit_denominator) AS DOUBLE) as open_num_today -- 本期购进
    FROM udi.ods_chain_scm_material_change_record_df a 
    LEFT JOIN 
        (SELECT 
            material_base_unit_code,material_unit_code AS material_unit,material_code AS material,unit_denominator ,unit_molecule 
        FROM 
            alg_prd.dwd_jxc_scm_stock_material_unit_df
        WHERE ds = MAX_PT('alg_prd.dwd_jxc_scm_stock_material_unit_df')
        ) b 
    ON a.material_code = b.material AND a.material_unit_code = b.material_unit
    WHERE ds = MAX_PT ('udi.ods_chain_scm_material_change_record_df')
    AND change_type IN ('ADD_ORDER_GOODS','REDUCE_SALE') 
    AND change_time                             
    BETWEEN CONCAT(TO_CHAR(TO_DATE('${bizdate}','yyyymmdd'),'yyyy-mm-dd'),' ','08:00:00') 
    AND CONCAT(TO_CHAR(TO_DATE('${today}','yyyymmdd'),'yyyy-mm-dd'),' ','08:00:00')
    GROUP BY 
        shop_id,material_code,material_base_unit_code
        ,IF(change_type IN ('ADD_ORDER_GOODS'),'add','reduce')
    )
,
open3_new AS 
    (SELECT 
        shop_id,material_code,ROUND(ABS(NVL(change_amount,0)),2) AS change_amount
    FROM
        alg_prd_dev.dws_chain_scm_material_change_record_df a 
    WHERE ds = MAX_PT ('alg_prd_dev.dws_chain_scm_material_change_record_df')
    AND change_type = 'REDUCE_SALE'
    AND busi_date = '${bizdate}'
    ),
max_30 AS 
    (SELECT 
        a.shop_id,a.material_code,ROUND(MAX(ABS(NVL(change_amount,0))),2) AS max_qty
    FROM
        alg_prd_dev.dws_chain_scm_material_change_record_df a
    LEFT JOIN 
    (select * from 
        alg_prd.dws_chain_scm_material_change_stat_percentiles_df
        where ds=MAX_PT('alg_prd.dws_chain_scm_material_change_stat_percentiles_df')
         and category_name like '%酒%' and is_new='0'
    ) b
    ON a.shop_id = b.shop_id and a.material_code=b.material_code
    WHERE a.ds = MAX_PT ('alg_prd_dev.dws_chain_scm_material_change_record_df')
    AND change_type = 'REDUCE_SALE'
    AND TO_DATE(busi_date,'yyyymmdd') >= DATEADD(TO_DATE(${today},'yyyymmdd'),-1,'mm')
    AND (b.material_code IS NULL 
        OR ABS(NVL(change_amount,0))/b.sales_threshold_1 <=3 
        OR ABS(NVL(change_amount,0))<=b.sales_threshold_2)
    GROUP BY 
        a.shop_id,a.material_code
    )
,open4 AS 
    (SELECT 
        shop_id,material_code,material_base_unit_code
        ,IF(change_type IN ('ADD_ORDER_GOODS'),'add','reduce') AS type
        ,CAST(SUM((ABS(change_amount) * unit_molecule) / unit_denominator) AS DOUBLE) as open_num_today -- 本期购进
    FROM udi.ods_chain_scm_material_change_record_df a 
    LEFT JOIN 
        (SELECT 
            material_base_unit_code,material_unit_code AS material_unit,material_code AS material,unit_denominator ,unit_molecule 
        FROM 
            alg_prd.dwd_jxc_scm_stock_material_unit_df
        WHERE ds = MAX_PT('alg_prd.dwd_jxc_scm_stock_material_unit_df')
        ) b 
    ON a.material_code = b.material AND a.material_unit_code = b.material_unit
    WHERE ds = MAX_PT ('udi.ods_chain_scm_material_change_record_df')
    AND change_type IN ('ADD_ORDER_GOODS','REDUCE_SALE') 
    AND change_time                             
    BETWEEN CONCAT(TO_CHAR(TO_DATE('${today}','yyyymmdd'),'yyyy-mm-dd'),' ','08:00:00') 
    AND CONCAT(TO_CHAR(TO_DATE('${today+1}','yyyymmdd'),'yyyy-mm-dd'),' ','08:00:00')
    GROUP BY 
        shop_id,material_code,material_base_unit_code
        ,IF(change_type IN ('ADD_ORDER_GOODS'),'add','reduce')
    )
,
material_replace as (
    select nvl(a.shop_id,b.shop_id) as shop_id,nvl(a.material_code,b.material_code) as material_code,a.change_amount as replace_yesterday_out,b.max_qty as replace_max30_in from open3_new a
    FULL OUTER JOIN max_30 b on a.shop_id = b.shop_id and a.material_code = b.material_code
)
,all_tabs as(
    select shop_id,material_code,material_base_unit_code from open2 GROUP BY shop_id,material_code,material_base_unit_code
    union 
    select shop_id,material_code,material_base_unit_code from open3 GROUP BY shop_id,material_code,material_base_unit_code
    union 
    select shop_id,material_code,material_base_unit_code from open4 GROUP BY shop_id,material_code,material_base_unit_code
)
select  nvl(a.shop_id,e.shop_id) as shop_id,
        nvl(a.material_code,e.material_code) as material_code,
        a.material_base_unit_code,
        b.open_num_today as t_7_arrive,
        c.open_num_today as t_1_arrive,
        c1.open_num_today as t_1_out,
        d.open_num_today as t_arrive,
        d1.open_num_today as t_out,
        e.replace_yesterday_out,
        e.replace_max30_in
from all_tabs a 
left join  open2 b on a.shop_id = b.shop_id  and a.material_code = b.material_code and a.material_base_unit_code = b.material_base_unit_code 
left join  open3 c on a.shop_id = c.shop_id  and a.material_code = c.material_code and a.material_base_unit_code = c.material_base_unit_code and c.type='add'
left join  open3 c1 on a.shop_id = c1.shop_id  and a.material_code = c1.material_code and a.material_base_unit_code = c1.material_base_unit_code and c1.type='reduce'
left join  open4 d on a.shop_id = d.shop_id  and a.material_code = d.material_code and a.material_base_unit_code = d.material_base_unit_code and d.type='add'
left join  open4 d1 on a.shop_id = d1.shop_id  and a.material_code = d1.material_code and a.material_base_unit_code = d1.material_base_unit_code and d1.type='reduce'
full OUTER JOIN  material_replace e on a.shop_id = e.shop_id and a.material_code = e.material_code
;

----
-- SELECT COUNT(1) from(select shop_id,material_code,type 
--             from uat.ai_order_temporary_0515 GROUP BY  shop_id,material_code,type);

