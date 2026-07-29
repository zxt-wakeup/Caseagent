--@exclude_input=argo_2.dwd_algo_table_forecast_day_di
--@exclude_input=alg_prd.ads_forecast_table_evaluation_di
--@exclude_input=argo_2.ads_trd_krywm_store_bill_df
--@exclude_input=alg_prd.dwd_algo_takeout_forecast_di
--@exclude_input=argo_2.ads_alg_ieos_marketing_calendar_df
--odps sql 
--********************************************************************--
--创建时间:2025-12-16 20:04:26
--创建者:李杰-杜娅丽 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

-- create table if not EXISTS argo_2.dwd_jxc_consumables_strategy_deal_df(
--     pos_store_id string COMMENT 'pos门店id',
--     store_code string COMMENT '门店编码',
--     material_code string COMMENT '物料编码',
--     category_id string COMMENT '类目id',
--     category_level1 string COMMENT '策略一级分支',
--     category_level2 string COMMENT '策略二级分支'
-- )
-- comment '杂货策略路由分支'
-- PARTITIONED BY
-- (
--   ds string comment '日期'
-- );

-- CREATE TABLE IF NOT EXISTS argo_2.dwd_mid_jxc_consumables_strategy_deal_df(
-- 	pos_store_id STRING COMMENT 'pos门店id',
-- 	 store_code STRING COMMENT '门店编码',
-- 	 material_code STRING COMMENT '物料编码',
-- 	 category_id STRING COMMENT '类目id',
-- 	 category_level1 STRING COMMENT '策略一级分支',
-- 	 category_level2 STRING COMMENT '策略二级分支'
-- ) 
-- PARTITIONED BY (ds STRING COMMENT '日期') STORED AS aliorc 
-- TBLPROPERTIES ('columnar.nested.type'='true',
-- 	 'comment'='杂货策略路由分支中间表');

-- create table argo_2.dwd_jxc_consumables_income_tax_df(
--     pos_store_id string COMMENT '门店id',
--     store_cdoe string COMMENT '门店编码',
--     material_code string COMMENT '物料编码',
--     busi_date string COMMENT '计算日期',
--     category_level2 string COMMENT '策略二级分支',
--     one_category_level2 string COMMENT '第一个策略二级分支',
--     income_tax double COMMENT '营业额',
--     date_attribute string COMMENT '日期属性,1:高峰,2:低峰'
-- )
-- PARTITIONED BY (ds STRING COMMENT '日期') STORED AS aliorc 
-- TBLPROPERTIES ('columnar.nested.type'='true',
-- 	 'comment'='杂货营业额');


with base as (
    select from_json(get_json_object(config_values_json, '$.shopDtos'),'array<string>') as shopDtos,
        from_json(get_json_object(config_values_json, '$.categotyDtos'),'array<string>') as categotyDtos,
        from_json(get_json_object(config_values_json, '$.materialDtos'),'array<string>') as materialDtos,
        get_json_object(config_values_json, '$.priority') as priority,
        get_json_object(config_values_json, '$.categorylevel1') as category_level1,
        get_json_object(config_values_json, '$.categorylevel2') as category_level2
    from argo_2.src_scm_config_field_value_group_hf
    where ds = max_pt('argo_2.src_scm_config_field_value_group_hf')
        and config_id in (
            select id
            from argo_2.src_scm_config_field_type_hf
            where ds = max_pt('argo_2.src_scm_config_field_type_hf')
            and config_code = 'consumablesstrategypath'
        )
        and status = 0
        and  get_json_object(config_values_json, '$.status') = '0'
),
split_base as (
    select pos_store_id,
        category_id,
        material_code,
        priority,
        category_level1,
        category_level2
    from base
    LATERAL VIEW explode(shopDtos) t1 as pos_store_id
    LATERAL VIEW explode(categotyDtos) t2 as category_id
    LATERAL VIEW explode(materialDtos) t3 as material_code
),
xhp as (
    select pos_store_id,store_code,material_code,category_id
    from argo_2.dwd_jxc_store_material_base_df a
    where ds = max_pt('argo_2.dwd_jxc_store_material_base_df')
    AND EXISTS(
        SELECT 1 
        FROM argo_2.src_scm_material_configuration_item_df AS zh
        WHERE zh.ds = MAX_PT('argo_2.src_scm_material_configuration_item_df')
            AND a.material_code = zh.material_code
            AND zh.dr = 'N' and zh.config_type = 'LABEL'
            AND zh.config_value = 'WASTAGE'
    )
    group by pos_store_id,store_code,material_code,category_id
),
join_data as (
    select t.*,a.category_level1,a.category_level2,a.priority
    from 
    (select *,'1' as tag from split_base) a
    inner join 
    (select *,'1' as tag from xhp) t
    on a.tag=t.tag
        and if(TRIM(a.pos_store_id) = '*',TRIM(t.pos_store_id),TRIM(a.pos_store_id)) = TRIM(t.pos_store_id)
        and if(TRIM(a.material_code) = '*',TRIM(t.material_code),TRIM(a.material_code)) = TRIM(t.material_code)
        and if(TRIM(a.category_id) = '*',TRIM(t.category_id),if(TRIM(a.material_code) = '*',TRIM(a.category_id),TRIM(t.category_id))) = TRIM(t.category_id)
),
rank_num as (
    select pos_store_id,store_code,material_code,category_id,category_level1,category_level2,
        row_number() over(partition by pos_store_id,material_code order by priority desc) rn
    from join_data
)

insert overwrite table argo_2.dwd_mid_jxc_consumables_strategy_deal_df partition(ds='${todayhh}')
select xhp.pos_store_id,xhp.store_code,xhp.material_code,xhp.category_id,
    if(category_level1 = '' or category_level1 is null,'桌均',category_level1) category_level1,
    if(category_level1='外卖营业额',if(category_level2='' or category_level2 is null,'外卖总营业额',category_level2),'桌均') category_level2
from xhp
left join(
    select pos_store_id,store_code,material_code,category_id,category_level1,category_level2
    from rank_num
    where rn = 1
) t
on xhp.pos_store_id = t.pos_store_id
and xhp.material_code = t.material_code
;

----------------------------------------------------------------------------------
--营业额计算
with dt_q AS (    --营销日历数据
SELECT REPLACE(SUBSTR(use_date,1,10),'-','') AS data_time
FROM argo_2.ads_alg_ieos_marketing_calendar_df AS c
WHERE ds = MAX_PT('argo_2.ads_alg_ieos_marketing_calendar_df')
  AND REPLACE(SUBSTR(use_date,1,10),'-','') >= '${bizdate_62}'
  AND REPLACE(SUBSTR(use_date,1,10),'-','') <= '${today_14}'
)
,x_n AS (
    SELECT a.ts_store_code AS store_code
        ,a.forecast_date AS data_time
        ,a.type AS busi_type
        ,a.forecast_turnover AS income_tax
        ,b.income_tax_all
    FROM alg_prd.dwd_algo_takeout_forecast_di AS a
    LEFT JOIN (SELECT ts_store_code,forecast_date,SUM(forecast_turnover) AS income_tax_all
            FROM alg_prd.dwd_algo_takeout_forecast_di
            WHERE ds = MAX_PT('alg_prd.dwd_algo_takeout_forecast_di') 
            GROUP BY ts_store_code,forecast_date
                ) AS b
    ON a.ts_store_code = b.ts_store_code
    AND a.forecast_date = b.forecast_date
    WHERE ds = MAX_PT('alg_prd.dwd_algo_takeout_forecast_di')
      AND a.forecast_date >= '${today}'
)
,dt_q_low AS (  --营业额
    SELECT dt_q.data_time
          ,nvl(l.store_code,n.store_code) AS store_code
          ,nvl(l.busi_type,n.busi_type) AS busi_type
          ,nvl(l.income_tax,n.income_tax)/1000 AS income_tax
          ,nvl(l.income_tax_all,n.income_tax_all)/1000 AS income_tax_all
    FROM dt_q
    LEFT JOIN argo_2.ads_trd_krywm_store_bill_df AS l 
    ON dt_q.data_time = l.data_time
    AND l.ds = MAX_PT('argo_2.ads_trd_krywm_store_bill_df')
    LEFT JOIN x_n AS n
    ON dt_q.data_time = n.data_time
)
,dt_q_new AS (  

SELECT dt_q.data_time
      ,dt_q.store_code
      ,dt_q.income_tax_all --总营业额
      ,l1.income_tax --营业额
      ,l1.busi_type --类型
FROM (SELECT data_time,store_code,income_tax_all FROM dt_q_low GROUP BY data_time,store_code,income_tax_all) AS dt_q
LEFT JOIN dt_q_low AS l1
  ON dt_q.data_time = l1.data_time
 AND dt_q.store_code = l1.store_code

)
,for_tb AS (
    SELECT COALESCE(b.store_code,b1.store_code) as store_code
        ,COALESCE(b.pos_store_id,b1.pos_store_id) as pos_store_id
        ,a.ds
        ,SUM(forecast_qty) AS forecast_qty
        ,SUM(real_qty) AS real_qty
    FROM alg_prd.ads_forecast_table_evaluation_di AS a 
    left JOIN argo_2.ads_algo_gyl_base_organization_day_df AS b
      ON a.store_code = b.store_code
     AND b.ds = MAX_PT('argo_2.ads_algo_gyl_base_organization_day_df')
     left join argo_2.ads_algo_gyl_base_organization_day_df as b1
     on a.store_code = b1.store_old_code
     and b1.ds = max_pt('argo_2.ads_algo_gyl_base_organization_day_df')
    WHERE a.ds >= '${bizdate_62}'
    AND a.model = 'final'
    and COALESCE(b.pos_store_id,b1.pos_store_id) is not null
    GROUP BY COALESCE(b.store_code,b1.store_code),COALESCE(b.pos_store_id,b1.pos_store_id),a.ds
    UNION ALL
    SELECT a.store_code
        ,a.pos_store_id
        ,a.forecast_date AS ds
        ,a.forecast_qty
        ,b.table_num AS real_qty
    FROM (
            SELECT store_code,shop_id,pos_store_id,forecast_date,sum(forecast_qty) as forecast_qty
            FROM argo_2.dwd_algo_table_forecast_day_di
            WHERE ds = '${bizdate}'
            group by store_code,shop_id,pos_store_id,forecast_date
            UNION 
            SELECT store_code,shop_id,pos_store_id,forecast_date,sum(forecast_qty) as forecast_qty
            FROM argo_2.dwd_algo_table_forecast_day_di
            WHERE ds < '${bizdate}'
            AND ds >= '${bizdate_62}'
            AND forecast_date = TO_CHAR(DATEADD(TO_DATE(ds,'yyyymmdd'),1,'dd'),'yyyymmdd')
            group by store_code,shop_id,pos_store_id,forecast_date
        ) AS a
    LEFT JOIN uds.ads_trd_yqkr_daily_report_di AS b
      ON a.shop_id = b.shop_id
     AND a.forecast_date = b.ds 
     AND b.ds >= '${bizdate_62}'
)
,table_old_l_out AS (
SELECT a.pos_store_id AS shop_id,a.ds
    ,forecast_qty
    ,real_qty
    ,dt_q_new.income_tax_all --总营业额
    ,dt_q_new.income_tax --营业额
    ,dt_q_new.busi_type
    ,CASE WHEN c.date_attribute = '2' THEN 2
              WHEN c.date_attribute = '1' AND NVL(c.festival_holiday,'') <> '' THEN 3
              WHEN c.date_attribute = '1' AND NVL(c.festival_holiday,'') = '' THEN 1
            END AS date_attribute
FROM for_tb AS a 
JOIN argo_2.ads_alg_ieos_marketing_calendar_df AS c
ON REPLACE(SUBSTR(use_date,1,10),'-','') = a.ds
AND c.ds = '${bizdate}'
LEFT JOIN dt_q_new
  ON dt_q_new.store_code = a.store_code
  AND dt_q_new.data_time = a.ds
WHERE a.pos_store_id IS NOT NULL
  --AND a.pos_store_id = '41A7CD54A2605F64000163E06628F013'
GROUP BY a.pos_store_id,a.ds
    ,forecast_qty
    ,real_qty
    ,dt_q_new.income_tax_all --总营业额
    ,dt_q_new.income_tax --营业额
    ,dt_q_new.busi_type
    ,CASE WHEN c.date_attribute = '2' THEN 2
        WHEN c.date_attribute = '1' AND NVL(c.festival_holiday,'') <> '' THEN 3
        WHEN c.date_attribute = '1' AND NVL(c.festival_holiday,'') = '' THEN 1
    END 
)
,table_old_l AS (
SELECT shop_id
    ,ds
    ,MAX(forecast_qty) AS forecast_qty
    ,MAX(real_qty) AS real_qty
    ,MAX(income_tax_all) AS income_tax_all --总营业额
    ,MAX(income_tax) AS income_tax --营业额
    ,busi_type
    ,MAX(date_attribute) AS date_attribute
  FROM table_old_l_out
  GROUP BY shop_id
    ,ds
    ,busi_type
  UNION
  SELECT shop_id
    ,ds
    ,MAX(forecast_qty) AS forecast_qty
    ,MAX(real_qty) AS real_qty
    ,0 AS income_tax_all --总营业额
    ,MAX(IF(NVL(real_qty,0) = 0,forecast_qty,real_qty)) AS income_tax --营业额
    ,'桌均' AS busi_type
    ,MAX(date_attribute) AS date_attribute
  FROM table_old_l_out
  GROUP BY shop_id
    ,ds
  UNION
  SELECT shop_id
    ,ds
    ,MAX(forecast_qty) AS forecast_qty
    ,MAX(real_qty) AS real_qty
    ,MAX(income_tax_all) AS income_tax_all --总营业额
    ,MAX(income_tax_all) AS income_tax --营业额
    ,'外卖总营业额' AS busi_type
    ,MAX(date_attribute) AS date_attribute
  FROM table_old_l_out
  GROUP BY shop_id
    ,ds
)
insert overwrite table argo_2.dwd_jxc_consumables_income_tax_df partition(ds='${todayhh}')
SELECT a.pos_store_id 
    ,a.store_code
    ,a.material_code
    ,b.ds
    ,category_level2
    ,split(category_level2,';')[0] as one_category_level2
    --,sum(if(category_level2 = '外卖总营业额',income_tax_all, if(INSTR(category_level2,busi_type)>0,income_tax,0))) as real_qty
    ,SUM(if(INSTR(category_level2,busi_type)>0,income_tax,0)) AS real_qty
    ,b.date_attribute
FROM argo_2.dwd_mid_jxc_consumables_strategy_deal_df AS a
JOIN table_old_l AS b
  ON a.pos_store_id = b.shop_id
WHERE a.ds = '${todayhh}'
group by a.pos_store_id 
    ,a.store_code
    ,a.material_code
    ,b.ds
    ,b.date_attribute
    ,category_level2
    ,split(category_level2,';')[0]
;





insert overwrite table argo_2.dwd_jxc_consumables_strategy_deal_df partition(ds='${todayhh}')
select pos_store_id,store_code,material_code,category_id,category_level1,
    split(category_level2,';')[0]
from argo_2.dwd_mid_jxc_consumables_strategy_deal_df
where ds = '${todayhh}'


-- select xhp.pos_store_id,xhp.store_code,xhp.material_code,xhp.category_id,
--     if(category_level1 = '' or category_level1 is null,'桌均',category_level1) category_level1,
--     if(category_level1='外卖营业额',if(category_level2='' or category_level2 is null,'外卖总营业额',category_level2),'桌均'）category_level2
-- from xhp
-- left join(
--     select pos_store_id,store_code,material_code,category_id,category_level1,category_level2
--     from rank_num
--     where rn = 1
-- ) t
-- on xhp.pos_store_id = t.pos_store_id
-- and xhp.material_code = t.material_code
;
