--@exclude_input=argo_2.open3_new
--@exclude_input=argo_2.dwd_jxc_scm_material_unit_base_df
--@exclude_input=argo_2.material_replace
--@exclude_input=argo_2.open4
--@exclude_input=argo_2.open3
--@exclude_input=argo_2.open2
--@exclude_input=argo_2.max_30
--@exclude_input=argo_2.dws_chain_scm_material_change_stat_percentiles_df
--@exclude_input=argo_2.all_tabs
--odps sql 
--********************************************************************--
--create time:2025-10-23 10:29:49
--********************************************************************--
create table if not EXISTS argo_2.dwd_change_record_static_hf(
    shop_id STRING COMMENT '店铺ID',
    material_code STRING COMMENT '物料编码',
    material_base_unit_code STRING COMMENT '物料基本单位编码',
    t_7_arrive DOUBLE COMMENT 't-7天到达量(同比)',
    t_1_arrive DOUBLE COMMENT '1天到达量',
    t_1_out DOUBLE COMMENT '1天出库量',
    t_arrive DOUBLE COMMENT '到达量',
    t_out DOUBLE COMMENT '出库量',
    replace_yesterday_out DOUBLE,
    replace_max30_in DOUBLE
)
PARTITIONED BY (ds STRING) 
STORED AS ALIORC  
TBLPROPERTIES ('columnar.nested.type'='true',
	 'comment'='订单流水数据统计') 
LIFECYCLE 300;


with open2 AS (
    SELECT 
        shop_id,material_code,material_base_unit_code,'add' AS type
        ,CAST(SUM((change_amount * unit_molecule) / unit_denominator) AS DOUBLE) as open_num_today -- 本期购进
    FROM (
        select *
        from udi.src_chain_scm_material_change_record_hi
        WHERE ds >='${today-8}' and ds<='${today-7}'
            AND change_type = 'ADD_ORDER_GOODS'
            AND change_time                             
                BETWEEN CONCAT(TO_CHAR(TO_DATE('${today-7}','yyyymmdd'),'yyyy-mm-dd'),' ','08:00:00') 
                AND CONCAT(TO_CHAR(TO_DATE('${today-6}','yyyymmdd'),'yyyy-mm-dd'),' ','08:00:00')
    ) a 
    LEFT JOIN (
        SELECT 
            material_base_unit_code,material_unit_code AS material_unit,material_code AS material,
            unit_denominator ,unit_molecule 
        FROM argo_2.dwd_jxc_scm_material_unit_base_df
        WHERE ds = MAX_PT('argo_2.dwd_jxc_scm_material_unit_base_df')
    ) b 
    ON a.material_code = b.material AND a.material_unit_code = b.material_unit
    GROUP BY shop_id,material_code,material_base_unit_code
)
,open3 AS (
    SELECT 
        shop_id,material_code,material_base_unit_code
        ,IF(change_type IN ('ADD_ORDER_GOODS'),'add','reduce') AS type
        ,CAST(SUM((ABS(change_amount) * unit_molecule) / unit_denominator) AS DOUBLE) as open_num_today -- 本期购进
    FROM (
        select *
        from udi.src_chain_scm_material_change_record_hi
        WHERE ds >='${bizdate_1}' AND ds<='${bizdate}'
            AND change_type IN ('ADD_ORDER_GOODS','REDUCE_SALE') 
            AND change_time                             
                BETWEEN CONCAT(TO_CHAR(TO_DATE('${bizdate}','yyyymmdd'),'yyyy-mm-dd'),' ','08:00:00') 
                AND CONCAT(TO_CHAR(TO_DATE('${today}','yyyymmdd'),'yyyy-mm-dd'),' ','08:00:00')
    ) a 
    LEFT JOIN (
        SELECT 
            material_base_unit_code,material_unit_code AS material_unit,material_code AS material,unit_denominator ,unit_molecule 
        FROM argo_2.dwd_jxc_scm_material_unit_base_df
        WHERE ds = MAX_PT('argo_2.dwd_jxc_scm_material_unit_base_df')
    ) b 
    ON a.material_code = b.material AND a.material_unit_code = b.material_unit
    GROUP BY 
        shop_id,material_code,material_base_unit_code
        ,IF(change_type IN ('ADD_ORDER_GOODS'),'add','reduce')
),
open3_new AS (
    SELECT 
        shop_id,material_code,ROUND(ABS(NVL(change_amount,0)),2) AS change_amount
    FROM argo_2.dws_chain_scm_material_change_record_df a 
    WHERE ds = MAX_PT ('argo_2.dws_chain_scm_material_change_record_df')
        AND change_type = 'REDUCE_SALE'
        AND busi_date = '${bizdate}'
),
max_30 AS (
    SELECT 
        a.shop_id,a.material_code,ROUND(MAX(ABS(NVL(change_amount,0))),2) AS max_qty
    FROM (
        select *
        from argo_2.dws_chain_scm_material_change_record_df
        WHERE ds = MAX_PT ('argo_2.dws_chain_scm_material_change_record_df')
            AND change_type = 'REDUCE_SALE'
            AND TO_DATE(busi_date,'yyyymmdd') >= DATEADD(TO_DATE(${today},'yyyymmdd'),-1,'mm')
    ) a
    LEFT JOIN (
        select * 
        from argo_2.dws_chain_scm_material_change_stat_percentiles_df
        where ds=MAX_PT('argo_2.dws_chain_scm_material_change_stat_percentiles_df')
            and category_name like '%酒%' and is_new='0'
    ) b
    ON a.shop_id = b.pos_store_id and a.material_code=b.material_code
    where (b.material_code IS NULL 
        OR ABS(NVL(change_amount,0))/b.sales_threshold_1 <=3 
        OR ABS(NVL(change_amount,0))<=b.sales_threshold_2)
    GROUP BY 
        a.shop_id,a.material_code
)
,open4 AS (
    SELECT 
        shop_id,material_code,material_base_unit_code
        ,IF(change_type IN ('ADD_ORDER_GOODS'),'add','reduce') AS type
        ,CAST(SUM((ABS(change_amount) * unit_molecule) / unit_denominator) AS DOUBLE) as open_num_today -- 本期购进
    FROM (
        select *
        from udi.src_chain_scm_material_change_record_hi
        WHERE ds = '${bizdate}'
            AND change_type IN ('ADD_ORDER_GOODS','REDUCE_SALE') 
            AND change_time                             
                BETWEEN CONCAT(TO_CHAR(TO_DATE('${today}','yyyymmdd'),'yyyy-mm-dd'),' ','08:00:00') 
                AND CONCAT(TO_CHAR(TO_DATE('${today+1}','yyyymmdd'),'yyyy-mm-dd'),' ','08:00:00')
    ) a 
    LEFT JOIN (
        SELECT 
            material_base_unit_code,material_unit_code AS material_unit,material_code AS material,unit_denominator ,unit_molecule 
        FROM argo_2.dwd_jxc_scm_material_unit_base_df
        WHERE ds = MAX_PT('argo_2.dwd_jxc_scm_material_unit_base_df')
    ) b 
    ON a.material_code = b.material AND a.material_unit_code = b.material_unit
    GROUP BY 
        shop_id,material_code,material_base_unit_code
        ,IF(change_type IN ('ADD_ORDER_GOODS'),'add','reduce')
    ),
material_replace as (
    select nvl(a.shop_id,b.shop_id) as shop_id,nvl(a.material_code,b.material_code) as material_code,
        a.change_amount as replace_yesterday_out,b.max_qty as replace_max30_in 
    from open3_new a
    FULL OUTER JOIN max_30 b 
    on a.shop_id = b.shop_id and a.material_code = b.material_code
)
,all_tabs as (
    select shop_id,material_code,material_base_unit_code 
    from open2 
    GROUP BY shop_id,material_code,material_base_unit_code
    union 
    select shop_id,material_code,material_base_unit_code 
    from open3 
    GROUP BY shop_id,material_code,material_base_unit_code
    union 
    select shop_id,material_code,material_base_unit_code 
    from open4 
    GROUP BY shop_id,material_code,material_base_unit_code
)

insert overwrite table argo_2.dwd_change_record_static_hf PARTITION(ds='${todayhh}')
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
left join  open2 b 
on a.shop_id = b.shop_id  
    and a.material_code = b.material_code 
    and a.material_base_unit_code = b.material_base_unit_code 
left join  open3 c 
on a.shop_id = c.shop_id  
    and a.material_code = c.material_code 
    and a.material_base_unit_code = c.material_base_unit_code 
    and c.type='add'
left join  open3 c1 
on a.shop_id = c1.shop_id  
    and a.material_code = c1.material_code 
    and a.material_base_unit_code = c1.material_base_unit_code 
    and c1.type='reduce'
left join  open4 d 
on a.shop_id = d.shop_id  
    and a.material_code = d.material_code 
    and a.material_base_unit_code = d.material_base_unit_code 
    and d.type='add'
left join  open4 d1 
on a.shop_id = d1.shop_id  
    and a.material_code = d1.material_code 
    and a.material_base_unit_code = d1.material_base_unit_code 
    and d1.type='reduce'
full OUTER JOIN  material_replace e 
on a.shop_id = e.shop_id 
    and a.material_code = e.material_code
;





with open2 AS (
    SELECT 
        shop_id,material_code,material_base_unit_code,'add' AS type
        ,CAST(SUM((change_amount * unit_molecule) / unit_denominator) AS DOUBLE) as open_num_today -- 本期购进
    FROM (
        select *
        from udi.ods_chain_scm_material_change_record_df
        WHERE ds = MAX_PT ('udi.ods_chain_scm_material_change_record_df')
            AND change_type = 'ADD_ORDER_GOODS'
            AND change_time                             
                BETWEEN CONCAT(TO_CHAR(TO_DATE('${today-7}','yyyymmdd'),'yyyy-mm-dd'),' ','08:00:00') 
                AND CONCAT(TO_CHAR(TO_DATE('${today-6}','yyyymmdd'),'yyyy-mm-dd'),' ','08:00:00')
    ) a 
    LEFT JOIN (
        SELECT 
            material_base_unit_code,material_unit_code AS material_unit,material_code AS material,unit_denominator ,unit_molecule 
        FROM argo_2.dwd_jxc_scm_material_unit_base_df
        WHERE ds = MAX_PT('argo_2.dwd_jxc_scm_material_unit_base_df')
        ) b 
    ON a.material_code = b.material AND a.material_unit_code = b.material_unit
    GROUP BY shop_id,material_code,material_base_unit_code
)
,open3 AS (
    SELECT 
        shop_id,material_code,material_base_unit_code
        ,IF(change_type IN ('ADD_ORDER_GOODS'),'add','reduce') AS type
        ,CAST(SUM((ABS(change_amount) * unit_molecule) / unit_denominator) AS DOUBLE) as open_num_today -- 本期购进
    FROM (
        select *
        from udi.ods_chain_scm_material_change_record_df
        WHERE ds = MAX_PT ('udi.ods_chain_scm_material_change_record_df')
            AND change_type IN ('ADD_ORDER_GOODS','REDUCE_SALE') 
            AND change_time                             
                BETWEEN CONCAT(TO_CHAR(TO_DATE('${bizdate}','yyyymmdd'),'yyyy-mm-dd'),' ','08:00:00') 
                AND CONCAT(TO_CHAR(TO_DATE('${today}','yyyymmdd'),'yyyy-mm-dd'),' ','08:00:00')
    ) a 
    LEFT JOIN (
        SELECT 
            material_base_unit_code,material_unit_code AS material_unit,material_code AS material,unit_denominator ,unit_molecule 
        FROM argo_2.dwd_jxc_scm_material_unit_base_df
        WHERE ds = MAX_PT('argo_2.dwd_jxc_scm_material_unit_base_df')
    ) b 
    ON a.material_code = b.material AND a.material_unit_code = b.material_unit
    GROUP BY 
        shop_id,material_code,material_base_unit_code
        ,IF(change_type IN ('ADD_ORDER_GOODS'),'add','reduce')
)
,open3_new AS (
    SELECT 
        shop_id,material_code,ROUND(ABS(NVL(change_amount,0)),2) AS change_amount
    FROM argo_2.dws_chain_scm_material_change_record_df a 
    WHERE ds = MAX_PT ('argo_2.dws_chain_scm_material_change_record_df')
    AND change_type = 'REDUCE_SALE'
    AND busi_date = '${bizdate}'
    ),
max_30 AS (
    SELECT 
        a.shop_id,a.material_code,ROUND(MAX(ABS(NVL(change_amount,0))),2) AS max_qty
    FROM (
        select *
        from argo_2.dws_chain_scm_material_change_record_df
        WHERE ds = MAX_PT ('argo_2.dws_chain_scm_material_change_record_df')
            AND change_type = 'REDUCE_SALE'
            AND TO_DATE(busi_date,'yyyymmdd') >= DATEADD(TO_DATE(${today},'yyyymmdd'),-1,'mm')
    ) a
    LEFT JOIN (
        select * 
        from argo_2.dws_chain_scm_material_change_stat_percentiles_df
        where ds=MAX_PT('argo_2.dws_chain_scm_material_change_stat_percentiles_df')
            and category_name like '%酒%' and is_new='0'
    ) b
    ON a.shop_id = b.pos_store_id and a.material_code=b.material_code
    where (b.material_code IS NULL 
            OR ABS(NVL(change_amount,0))/b.sales_threshold_1 <=3 
            OR ABS(NVL(change_amount,0))<=b.sales_threshold_2
        )
    GROUP BY 
        a.shop_id,a.material_code
)
,open4 AS (
    SELECT 
        shop_id,material_code,material_base_unit_code
        ,IF(change_type IN ('ADD_ORDER_GOODS'),'add','reduce') AS type
        ,CAST(SUM((ABS(change_amount) * unit_molecule) / unit_denominator) AS DOUBLE) as open_num_today -- 本期购进
    FROM (
        select *
        from udi.ods_chain_scm_material_change_record_df
        WHERE ds = MAX_PT ('udi.ods_chain_scm_material_change_record_df')
            AND change_type IN ('ADD_ORDER_GOODS','REDUCE_SALE') 
            AND change_time                             
                BETWEEN CONCAT(TO_CHAR(TO_DATE('${today}','yyyymmdd'),'yyyy-mm-dd'),' ','08:00:00') 
                AND CONCAT(TO_CHAR(TO_DATE('${today+1}','yyyymmdd'),'yyyy-mm-dd'),' ','08:00:00')
    ) a 
    LEFT JOIN (
        SELECT 
            material_base_unit_code,material_unit_code AS material_unit,material_code AS material,unit_denominator ,unit_molecule 
        FROM argo_2.dwd_jxc_scm_material_unit_base_df
        WHERE ds = MAX_PT('argo_2.dwd_jxc_scm_material_unit_base_df')
    ) b 
    ON a.material_code = b.material AND a.material_unit_code = b.material_unit
    GROUP BY 
        shop_id,material_code,material_base_unit_code
        ,IF(change_type IN ('ADD_ORDER_GOODS'),'add','reduce')
)
,material_replace as (
    select nvl(a.shop_id,b.shop_id) as shop_id,nvl(a.material_code,b.material_code) as material_code,
        a.change_amount as replace_yesterday_out,b.max_qty as replace_max30_in 
    from open3_new a
    FULL OUTER JOIN max_30 b 
    on a.shop_id = b.shop_id and a.material_code = b.material_code
)
,all_tabs as (
    select shop_id,material_code,material_base_unit_code 
    from open2 
    GROUP BY shop_id,material_code,material_base_unit_code
    union 
    select shop_id,material_code,material_base_unit_code 
    from open3 
    GROUP BY shop_id,material_code,material_base_unit_code
    union 
    select shop_id,material_code,material_base_unit_code 
    from open4 
    GROUP BY shop_id,material_code,material_base_unit_code
)


insert overwrite table argo_2.dwd_change_record_static_hf PARTITION(ds='${todayhh}_old')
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
left join  open2 b 
on a.shop_id = b.shop_id  
    and a.material_code = b.material_code 
    and a.material_base_unit_code = b.material_base_unit_code 
left join  open3 c 
on a.shop_id = c.shop_id  
    and a.material_code = c.material_code 
    and a.material_base_unit_code = c.material_base_unit_code 
    and c.type='add'
left join  open3 c1 
on a.shop_id = c1.shop_id  
    and a.material_code = c1.material_code 
    and a.material_base_unit_code = c1.material_base_unit_code 
    and c1.type='reduce'
left join  open4 d 
on a.shop_id = d.shop_id  
    and a.material_code = d.material_code 
    and a.material_base_unit_code = d.material_base_unit_code 
    and d.type='add'
left join  open4 d1 
on a.shop_id = d1.shop_id  
    and a.material_code = d1.material_code 
    and a.material_base_unit_code = d1.material_base_unit_code 
    and d1.type='reduce'
full OUTER JOIN  material_replace e 
on a.shop_id = e.shop_id 
    and a.material_code = e.material_code
;