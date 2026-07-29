--odps sql 
--********************************************************************--
--创建时间:2025-09-19 16:38:13
--创建者:吴兴宇-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;


set odps.sql.hive.compatible=true;
with guqing as
(select adb_time,store_code,store_name,dish_code,dish_name,create_time,cancle_time
,(unix_timestamp(cancle_time) - unix_timestamp(create_time)) as all_day_guqing_time
from uds.ads_itm_sell_out_increase_di
where ds >= TO_CHAR(DATEADD(TO_DATE('${today}','yyyymmdd'),-8,'dd'),'yyyymmdd')
and ds <= '${today}'
AND (unix_timestamp(cancle_time) - unix_timestamp(create_time)) > 1200
GROUP BY adb_time,store_code,store_name,dish_code,dish_name,create_time,cancle_time
,(unix_timestamp(cancle_time) - unix_timestamp(create_time))
)

,daily_guqing AS (
    SELECT DISTINCT
        adb_time,
        store_code,
        dish_code
    FROM guqing
)
, everyday_guqing as (
SELECT 
    dg.store_code,
    info.store_name,
    dg.dish_code,
    info.dish_name,
    COUNT(*) as days_count
FROM daily_guqing dg
JOIN (
    SELECT DISTINCT store_code, store_name, dish_code, dish_name
    FROM guqing
) info ON dg.store_code = info.store_code AND dg.dish_code = info.dish_code
GROUP BY 
    dg.store_code,
    info.store_name,
    dg.dish_code,
    info.dish_name
HAVING COUNT(*) >= 8
ORDER BY days_count DESC
)

,--实际桌数数据
real_table as (
    select store_code,sum(real_qty) as real_qty,ds from alg_prd.ads_forecast_table_evaluation_di
where ds>=TO_CHAR(DATEADD(TO_DATE('${today}','yyyymmdd'),-15,'dd'),'yyyymmdd')
and ds<='${bizdate}'
and model = 'final'
GROUP BY store_code,ds,data_time
)
----桌数详细开台时间
,table_details as (
    select store_code,open_time,busi_table_cou
    from edw_prd.dwd_trd_pos_bill_di
    where --ds = MAX_PT('edw_prd.dwd_trd_pos_bill_di')
    ds >= TO_CHAR(DATEADD(TO_DATE('${today}','yyyymmdd'),-15,'dd'),'yyyymmdd')
    and ds<='${bizdate}'
    and pay_status = 2
    GROUP BY store_code,open_time,busi_table_cou
)
,sale_num as ( --店菜品的近15天销售明细数据
select a.shop_id,st.store_code,a.shop_name,a.dish_name,a.dish_code,b.dish_unicode,
a.sale_quantity,a.shop_table_num,a.dish_id,
a.standard_name,a.unit,busi_date,
REPLACE(SUBSTR(a.busi_date,1,10),'-','') as sale_date
from udi.ods_pos_rep_dish_sale_shop_df a
JOIN cmdm.dim_pub_store_basic AS st 
  ON a.shop_id = st.pos_store_id
 AND st.ds = MAX_PT('cmdm.dim_pub_store_basic')
 left join (
     select * --dish_id,dish_unicode
     from cmdm.dim_itm_dish
     where ds=max_pt('cmdm.dim_itm_dish')
     ) b
     on a.dish_id = b.dish_id
     and a.standard_name =b.standard_name
where a.ds = '${bizdate}'
and REPLACE(SUBSTR(busi_date,1,10),'-','')>=TO_CHAR(DATEADD(TO_DATE('${today}','yyyymmdd'),-15,'dd'),'yyyymmdd')
and REPLACE(SUBSTR(busi_date,1,10),'-','')<='${today}'
)

--过滤过去15天，有八天及以上都沽清的店菜，统计高峰沽清时段和低峰沽清时段
,table1 as (
SELECT
    adb_time,
    store_code,
    store_name,
    dish_code,
    dish_name,
    create_time,
    cancle_time,
    -- 计算高峰时长（秒）
    (
        -- 计算第一个高峰时段(11:00-14:00)的交集
        GREATEST(0, 
            LEAST(UNIX_TIMESTAMP(cancle_time), UNIX_TIMESTAMP(DATE(create_time)) + 14*3600) - 
            GREATEST(UNIX_TIMESTAMP(create_time), UNIX_TIMESTAMP(DATE(create_time)) + 11*3600)
        ) +
        -- 计算第二个高峰时段(16:00-22:00)的交集
        GREATEST(0, 
            LEAST(UNIX_TIMESTAMP(cancle_time), UNIX_TIMESTAMP(DATE(create_time)) + 22*3600) - 
            GREATEST(UNIX_TIMESTAMP(create_time), UNIX_TIMESTAMP(DATE(create_time)) + 16*3600)
        )
    ) AS peak_seconds,
    -- 计算总时长减去高峰时长得到低峰时长
    (UNIX_TIMESTAMP(cancle_time) - UNIX_TIMESTAMP(create_time)) - 
    (
        GREATEST(0, 
            LEAST(UNIX_TIMESTAMP(cancle_time), UNIX_TIMESTAMP(DATE(create_time)) + 14*3600) - 
            GREATEST(UNIX_TIMESTAMP(create_time), UNIX_TIMESTAMP(DATE(create_time)) + 11*3600)
        ) +
        GREATEST(0, 
            LEAST(UNIX_TIMESTAMP(cancle_time), UNIX_TIMESTAMP(DATE(create_time)) + 22*3600) - 
            GREATEST(UNIX_TIMESTAMP(create_time), UNIX_TIMESTAMP(DATE(create_time)) + 16*3600)
        )
    ) AS off_peak_seconds
FROM guqing g
WHERE NOT EXISTS (
    SELECT 1
    FROM everyday_guqing e 
    WHERE g.store_code = e.store_code
    AND g.dish_code = e.dish_code
)
AND g.store_code IS NOT NULL
)

,
table2 as (
    select adb_time,t1.store_code,store_name,dish_code,dish_name,create_time,cancle_time,peak_seconds,off_peak_seconds,sum(busi_table_cou) as guqing_table
    from table1 t1 
    left join table_details td 
    where t1.store_code = td.store_code 
    and t1.create_time <= td.open_time 
    and t1.cancle_time >= td.open_time
    GROUP BY adb_time, t1.store_code,store_name,dish_code,dish_name,create_time,cancle_time,peak_seconds,off_peak_seconds
) 
,table3 as (
    select adb_time,store_code,store_name,dish_code,dish_name,sum(peak_seconds) as peak_seconds,
    sum(off_peak_seconds) as off_peak_seconds,sum(guqing_table) as guqing_table
    from table2
    group by adb_time,store_code,store_name,dish_code,dish_name
)
,table4 as (
select adb_time,t3.store_code,store_name,dish_code,
    dish_name,peak_seconds,off_peak_seconds,peak_seconds+off_peak_seconds as total_guqing,
    guqing_table,rt.real_qty as real_table from table3 t3 left join real_table rt 
on t3.store_code = rt.store_code 
and t3.adb_time = rt.ds)

-- 筛选沽清时间：总时长大于2h或高峰期大于1h --关联菜品实际销量数据
,table5 as (
select adb_time,t4.store_code,store_name,t4.dish_code,sn.dish_unicode,t4.dish_name,
peak_seconds,off_peak_seconds,total_guqing,guqing_table,real_table,sale_quantity,standard_name
from table4 t4 
left join sale_num sn
on t4.store_code = sn.store_code
and t4.dish_code = sn.dish_code
and t4.adb_time = sn.sale_date
where total_guqing > 2700
or peak_seconds > 3600
GROUP BY adb_time,t4.store_code,store_name,t4.dish_code,sn.dish_unicode,t4.dish_name,
peak_seconds,off_peak_seconds,total_guqing,guqing_table,real_table,sale_quantity,standard_name
)
--筛选沽清时段桌数>10 的数据
,table5_5 as (
    select adb_time,store_code,store_name,dish_code,dish_unicode,dish_name,
peak_seconds,off_peak_seconds,total_guqing,guqing_table,real_table,sale_quantity,standard_name
from table5 
where guqing_table>10
)
--非沽清时段桌数小于10桌的店菜-日期，后续计算过滤该数据
,nonguqingtable as (
    select adb_time,store_code,store_name,dish_code,dish_unicode
    from table5 
    where real_table-guqing_table<10
    GROUP BY adb_time,store_code,store_name,dish_code,dish_unicode
)

--销量数据还原（有效沽清的销售数据还原）
,table6 as (
select adb_time,store_code,store_name,dish_code,dish_unicode,dish_name
,guqing_table,real_table,sale_quantity,standard_name,ceil((sale_quantity/(real_table-guqing_table))*real_table) as real_sales  from table5_5
where dish_unicode is not null)
--有沽清的销售数据还原后，关联没有沽清的日期的销售数据，生成最近15天全量的销售数据
,table7_1 as (
select adb_time,store_code,store_name,dish_code,dish_unicode,dish_name
,real_table,standard_name,real_sales from table6
union all 
select sale_date,store_code,shop_name,dish_code,dish_unicode,dish_name
,shop_table_num,standard_name,sale_quantity
from sale_num s
where EXISTS (select 1 from table6 t6
where t6.store_code = s.store_code
and t6.dish_code = s.dish_code
)
and not EXISTS (select 1 from table6 t6
where t6.store_code = s.store_code
and t6.dish_code = s.dish_code
and t6.adb_time = s.sale_date
)
)
--过滤非沽清时段桌数小于10桌的数据
,table7 as (
    select adb_time,store_code,store_name,dish_code,dish_unicode,dish_name
,real_table,standard_name,real_sales 
from table7_1 a 
where not EXISTS (select 1
                from nonguqingtable n 
                where a.adb_time = n.adb_time
                and a.store_code = n.store_code
                and a.dish_unicode = n.dish_unicode
)
)


,peak_dates as (
    select 
        REPLACE(SUBSTR(use_date, 1, 10), '-', '') as use_date
        ,date_attribute,festival_holiday
    from alg_prd.ads_alg_ieos_marketing_calendar_df
    where ds='${today}'
),
store AS 
(
SELECT 
        a.store_code,a.store_name,a.pos_store_id,
        NVL(s.sap_new_code,a.sap_store_id) AS sap_store_id
        ,code AS customer_code
        ,a.city_name
    FROM 
        cmdm.dim_pub_store_basic a 
    LEFT JOIN udi.manual_feishu_jm_store_mapping AS s
           ON s.lose_date IS NULL
          AND a.store_code = s.store_old_code
    LEFT JOIN 
        (SELECT code,sap_code
        FROM udi.ods_supc_gyl_t_base_organization_hh_df 
        WHERE  ds = MAX_PT('udi.ods_supc_gyl_t_base_organization_hh_df')
        AND hh = (SELECT MAX(CAST(hh AS int)) FROM udi.ods_supc_gyl_t_base_organization_hh_df WHERE ds = MAX_PT('udi.ods_supc_gyl_t_base_organization_hh_df')) 
        ) b 
    ON NVL(s.sap_new_code,a.sap_store_id) = sap_code
    WHERE 
        ds = MAX_PT('cmdm.dim_pub_store_basic')
)
,peak_table_num as (
    select REPLACE(SUBSTR(a.use_date, 1, 10), '-', '') as use_date,
            shop_id,b.store_code,low_tables,high_tables,calculate_tables,p.date_attribute
    from alg_prd.ods_alg_ieos_marketing_calendar_item_df a
    left join store b
    on a.shop_id =b.pos_store_id
    left join peak_dates p 
on REPLACE(SUBSTR(a.use_date, 1, 10), '-', '') = p.use_date
    where ds = '${today}' --MAX_PT('alg_prd.ods_alg_ieos_marketing_calendar_item_df')
    and REPLACE(SUBSTR(a.use_date, 1, 10), '-', '') >= '${today}'
    and REPLACE(SUBSTR(a.use_date, 1, 10), '-', '') <= TO_CHAR(DATEADD(TO_DATE('${today}','yyyymmdd'),15,'dd'),'yyyymmdd')
    and calculate_tables is not null
    GROUP BY REPLACE(SUBSTR(a.use_date, 1, 10), '-', ''),shop_id,b.store_code,low_tables,high_tables,calculate_tables,p.date_attribute
)
,table8 as( 
select adb_time,store_code,store_name,dish_code,dish_unicode,dish_name,p.date_attribute,p.festival_holiday
,real_table,standard_name,real_sales from table7 t7
left join peak_dates p on t7.adb_time = p.use_date 
GROUP BY adb_time,store_code,store_name,dish_code,dish_unicode,dish_name
,real_table,standard_name,real_sales,p.date_attribute,festival_holiday
)
,table9 as (
SELECT 
    t8.store_code,
    store_name,
    dish_code,
    dish_unicode,
    max(dish_name) as dish_name,
    standard_name,
    -- 计算高峰点击率
    CASE 
        WHEN SUM(CASE WHEN date_attribute = 2 THEN real_table ELSE 0 END) > 0 
        THEN SUM(CASE WHEN date_attribute = 2 THEN real_sales ELSE 0 END) / SUM(CASE WHEN date_attribute = 2 THEN real_table ELSE 0 END)
        ELSE NULL 
    END AS high_click,
    -- 计算低峰点击率
    CASE 
        WHEN SUM(CASE WHEN date_attribute = 1 THEN real_table ELSE 0 END) > 0 
        THEN SUM(CASE WHEN date_attribute = 1 THEN real_sales ELSE 0 END) / SUM(CASE WHEN date_attribute = 1 THEN real_table ELSE 0 END)
        ELSE NULL 
    END AS low_click,
    low_tables,
    high_tables
FROM table8 t8
    LEFT JOIN (
        SELECT store_code, low_tables, high_tables
        FROM peak_table_num 
        WHERE use_date = '${today}'
    ) b ON t8.store_code = b.store_code
where t8.festival_holiday is null
GROUP BY t8.store_code, store_name, dish_code, dish_unicode,standard_name,low_tables,high_tables
)

,table10 as (
SELECT 
    store_code,
    store_name,
    dish_code,
    standard_name,
    dish_unicode,
    dish_name,
    low_tables,
    high_tables,
    CASE 
        WHEN high_click IS NOT NULL THEN high_click
        ELSE low_click * high_tables / NULLIF(low_tables, 0)  -- Prevent division by zero
    END AS high_click,
    -- Final low_click: Use original if available, otherwise estimate from high_click
    CASE 
        WHEN low_click IS NOT NULL THEN low_click
        ELSE high_click * low_tables / NULLIF(high_tables, 0)  -- Prevent division by zero
    END AS low_click
FROM table9
where low_tables is not null
)

,t11 as (
select     
    t10.store_code,
    store_name,
    dish_code,
    standard_name,
    dish_name,
    dish_unicode,
    t10.low_tables,
    t10.high_tables, 
    high_click,
    low_click,
    p.use_date,
    p.date_attribute,
    p.calculate_tables
    from table10 t10
    left join peak_table_num p 
    on t10.store_code = p.store_code
)

,md AS (SELECT a.pos_store_id,store_code,a.store_name,NVL(b.city_id,1) AS city_id,1 AS cou
         FROM cmdm.dim_pub_store_basic_lite a
         LEFT JOIN udi.ods_supply_td_shop_df AS b
            ON a.store_name = b.store_name
           AND b.ds = MAX_PT('udi.ods_supply_td_shop_df')
         WHERE a.ds = MAX_PT('cmdm.dim_pub_store_basic_lite')
           AND a.store_type = '大陆')
,st AS (
    SELECT --门店
        md.store_code,md.store_name,bom_relate_id,dish_code
        ,3 AS rn --将门店级别设置为3
    FROM 
        udi.src_aidish_pro_bom_area_df AS a --bom区域
    JOIN md
    ON a.area_name = md.store_name
    WHERE a.area_type = 3 --在BOM区域表中查找出门店级别
    AND a.ds = MAX_PT('udi.src_aidish_pro_bom_area_df')
    AND a.change_status = "1" 
    --AND a.nation_code = 'CN'
    AND channel_code = 'POS'
    AND a.dr ='N'
    )
,ct AS (SELECT --城市
        md.store_code,bom_relate_id,dish_code
        ,2 AS rn
    FROM 
        udi.src_aidish_pro_bom_area_df AS a
    JOIN md
    ON a.area_code = md.city_id
    WHERE a.area_type = 2
    AND a.ds = MAX_PT ( ' udi.src_aidish_pro_bom_area_df')
    AND a.change_status = "1" 
    --AND a.nation_code = 'CN'
    AND channel_code = 'POS'
    AND a.dr ='N')
,cou AS (SELECT --全国
        md.store_code,bom_relate_id,dish_code
        ,1 AS rn 
    FROM 
        udi.src_aidish_pro_bom_area_df AS a
    JOIN md
    ON IF(a.area_code = '',1,1) = md.cou
    WHERE a.area_type = 1
    AND a.ds =  MAX_PT ( ' udi.src_aidish_pro_bom_area_df')
    AND a.change_status = "1" 
    --AND a.nation_code = 'CN'
    AND channel_code = 'POS'
    AND a.dr ='N')
,d_bom AS (
    SELECT store_code,bom_relate_id,dish_code,rn FROM st --门店
    UNION ALL
    SELECT store_code,bom_relate_id,dish_code,rn FROM ct
    UNION ALL
    SELECT store_code,bom_relate_id,dish_code,rn FROM cou
)

,tb_fgd AS (SELECT store_code,dish_code,material_code,material_name,standard_name,stock_usage
                ,stock_unit_code,stock_unit --物料单位
                ,dish_unicode,standard_relate_id,materia_relate_id,priority
                ,re_name
            FROM (SELECT a.store_code,a.dish_code,b.material_code,b.material_name,b.standard_name,b.stock_usage
                    ,b.stock_unit_code,b.stock_unit --物料单位
                    ,b.dish_unicode,b.standard_relate_id  ,materia_relate_id,priority
                    ,c.re_name
                    ,ROW_NUMBER() OVER(PARTITION BY a.store_code,dish_unicode,b.material_code ORDER BY CAST (b.stock_usage AS INT) DESC) rn1
                FROM 
                    (SELECT 
                        store_code,bom_relate_id,dish_code
                        ,ROW_NUMBER() OVER(PARTITION BY store_code,dish_code ORDER BY rn DESC) rn 
                    FROM 
                        d_bom
                    ) a 
                INNER JOIN 
                    (SELECT 
                        bom_relate_id,materia_relate_id,material_code,material_name,standard_name,standard_relate_id
                        ,stock_usage,stock_unit,stock_unit_code,dish_unicode
                        ,priority
                        -- ,ROW_NUMBER() OVER(PARTITION BY dish_unicode,materia_relate_id ORDER BY CAST (priority AS INT) DESC) rn1
                    FROM 
                        udi.src_aidish_pro_bom_stock_consume_df 
                    WHERE 
                        ds =  MAX_PT ( 'udi.src_aidish_pro_bom_stock_consume_df') AND status = 'Y' AND dr ='N'
                    ) b
                ON  a.bom_relate_id = b.bom_relate_id
                LEFT JOIN 
                    (SELECT 
                        bom_relate_id,relate_id,WM_CONCAT(DISTINCT ',',material_name) AS re_name
                        -- ,ROW_NUMBER() OVER(PARTITION BY dish_unicode,materia_relate_id ORDER BY CAST (priority AS INT) DESC) rn1
                    FROM 
                        udi.src_ipms_pro_bom_material_df
                    WHERE 
                        ds =  MAX_PT ( 'udi.src_ipms_pro_bom_material_df') 
                      AND dr ='N'
                    GROUP BY bom_relate_id,relate_id
                    ) c
                ON  a.bom_relate_id = c.bom_relate_id
                AND b.materia_relate_id = c.relate_id
                WHERE a.rn = 1
                -- AND b.rn = 1
                )
    WHERE rn1 = 1)

,t111 as (
select     
    t1.store_code,
    t1.store_name,
    t1.dish_code,
    t1.standard_name,
    t1.dish_name,
    t1.dish_unicode,
    t1.low_tables,
    t1.high_tables, 
    high_click,
    low_click,
    use_date,
    date_attribute,
    calculate_tables,
    material_code
    from t11 t1
    left join tb_fgd tb
    on t1.store_code = tb.store_code
    and t1.dish_unicode = tb.dish_unicode
)

,cat as (
    SELECT
  material_code,
  category_id,
  category_name,
  parent_category_id,
  parent_category_name
 FROM alg_prd.src_jxc_scm_material_category_rel_df
 WHERE ds = MAX_PT('alg_prd.src_jxc_scm_material_category_rel_df')
 GROUP BY   material_code,
  category_id,
  category_name,
  parent_category_id,
  parent_category_name
)
, t12 as (
    select     
    t1.store_code,
    store_name,
    dish_code,
    standard_name,
    dish_name,
    dish_unicode,
    t1.low_tables,
    t1.high_tables, 
    high_click,
    low_click,
    use_date,
    date_attribute,
    calculate_tables,
    t1.material_code,
    parent_category_name
    from t111 t1 
    left join cat c 
    on t1.material_code = c.material_code
    GROUP BY     t1.store_code,
    store_name,
    dish_code,
    standard_name,
    dish_name,
    dish_unicode,
    t1.low_tables,
    t1.high_tables, 
    high_click,
    low_click,
    use_date,
    date_attribute,
    calculate_tables,
    t1.material_code,
    parent_category_name

)


,t13 as (select    
    store_code,
    store_name,
    dish_code,
    dish_name,
    dish_unicode,
    standard_name,
    low_tables,
    high_tables, 
    low_click,
    high_click,
    use_date as forecast_date,
    date_attribute,
    calculate_tables,
    case 
        when date_attribute = 1 then FLOOR(calculate_tables*high_click)
        else FLOOR(calculate_tables*low_click)
    end as dish_fore_num
    from t12
    where parent_category_name <> '酒水'
)

INSERT OVERWRITE TABLE alg_prd.ads_algo_guqing_theory_sales_df PARTITION (ds = '${today}')
    select     store_code,
    store_name,
    dish_code,
    dish_name,
    dish_unicode,
    standard_name,
    low_tables,
    high_tables, 
    low_click,
    high_click,
    forecast_date,
    date_attribute,
    calculate_tables,
    dish_fore_num
    from t13
    GROUP BY store_code,
    store_name,
    dish_code,
    dish_name,
    dish_unicode,
    standard_name,
    low_tables,
    high_tables, 
    low_click,
    high_click,
    forecast_date,
    date_attribute,
    calculate_tables,
    dish_fore_num
;

