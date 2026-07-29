--odps sql 
--********************************************************************--
--创建时间:2026-05-15 15:49:50
--创建者:吴兴宇-宋振组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

select * from 
uds.ads_fin_view_zd_mll_mi
where ms = MAX_PT('uds.ads_fin_view_zd_mll_mi')

;;

INSERT OVERWRITE TABLE dwd_fin_view_zd_mll_mi PARTITION (ms)
SELECT 
     zny	  AS  adb_time                  --年月
    ,hsjbmk   AS  three_department_code     --三级部门编码
    ,hsjbmt   AS  three_department_name     --三级部门名称
    ,ztemp    AS  ztemp_code                --ztemp字段
    ,zshop    AS  hht_store_id              --hht门店id
    ,hzbkk    AS  plate_code                --板块编码
    ,hzbkt    AS  plate_name                --板块名称
    ,hejbmk   AS  two_department_code       --二级部门编码
    ,hejbmt   AS  two_department_name       --二级部门名称
    ,hcityk   AS  city_code                 --城市编码
    ,hcityt   AS  city_name                 --城市名称
    ,hcscjk   AS  city_level_code           --城市层级编码
    ,hcscjt   AS  city_level_name           --城市层级名称
    ,hjzk     AS  fmy_code                  --家族编码
    ,hjzt     AS  fmy_name                  --家族名称
    ,hjzzk    AS  fmy_leader_code           --家族长编码
    ,hjzzt    AS  fmy_leader_name           --家族长名称
    ,htcbmk   AS  area_code                 --大区编码
    ,htcbmt   AS  area_name                 --大区名称
    ,za_tab00 AS  main_income               --主营业务收入
    ,za_tab38 AS  boiler_income             --锅底类收入
    ,za_tab39 AS  meat_income               --荤菜类收入
    ,za_tab40 AS  vegetable_income          --素菜类收入
    ,za_tab41 AS  wine_income               --酒水类收入
    ,za_tab42 AS  s_platform_income         --小类台类收入
    ,za_tab43 AS  other_income              --其他类收入
    ,yjfl00   AS  main_cost                 --主营业务成本
    ,yjfl01   AS  boiler_cost               --锅底类成本
    ,yjfl02   AS  meat_cost                 --荤菜类成本
    ,yjfl03   AS  vegetable_cost            --素菜类成本
    ,yjfl04   AS  wine_cost                 --酒水类成本
    ,yjfl05   AS  s_platform_cost           --小类台类成本
    ,yjfl06   AS  other_cost                --其他类成本
    ,(NVL(za_tab00,0) - NVL(yjfl00,0)) / za_tab00  AS main_gpm          --主营业务毛利率
    ,(NVL(za_tab38,0) - NVL(yjfl01,0)) / za_tab38  AS boiler_gpm        --锅底类毛利率
    ,(NVL(za_tab39,0) - NVL(yjfl02,0)) / za_tab39  AS meat_gpm          --荤菜类毛利率
    ,(NVL(za_tab40,0) - NVL(yjfl03,0)) / za_tab40  AS vegetable_gpm     --素菜类毛利率
    ,(NVL(za_tab41,0) - NVL(yjfl04,0)) / za_tab41  AS wine_gpm          --酒水类毛利率
    ,(NVL(za_tab42,0) - NVL(yjfl05,0)) / za_tab42  AS s_platform_gpm    --小类台类毛利率
    ,(NVL(za_tab43,0) - NVL(yjfl06,0)) / za_tab43  AS other_gpm         --其他类毛利率 
    ,(SUM(za_tab00) OVER(PARTITION BY zny, hcityk) - SUM(yjfl00) OVER(PARTITION BY zny, hcityk)) / SUM(za_tab00) OVER(PARTITION BY zny, hcityk) AS main_gpm_city_avg            --主营业务毛利率_城市平均    
    ,(SUM(za_tab38) OVER(PARTITION BY zny, hcityk) - SUM(yjfl01) OVER(PARTITION BY zny, hcityk)) / SUM(za_tab38) OVER(PARTITION BY zny, hcityk) AS boiler_gpm_city_avg          --锅底类毛利率_城市平均
    ,(SUM(za_tab39) OVER(PARTITION BY zny, hcityk) - SUM(yjfl02) OVER(PARTITION BY zny, hcityk)) / SUM(za_tab39) OVER(PARTITION BY zny, hcityk) AS meat_gpm_city_avg            --荤菜类毛利率_城市平均
    ,(SUM(za_tab40) OVER(PARTITION BY zny, hcityk) - SUM(yjfl03) OVER(PARTITION BY zny, hcityk)) / SUM(za_tab40) OVER(PARTITION BY zny, hcityk) AS vegetable_gpm_city_avg       --素菜类毛利率_城市平均       
    ,(SUM(za_tab41) OVER(PARTITION BY zny, hcityk) - SUM(yjfl04) OVER(PARTITION BY zny, hcityk)) / SUM(za_tab41) OVER(PARTITION BY zny, hcityk) AS wine_gpm_city_avg            --酒水类毛利率_城市平均
    ,(SUM(za_tab42) OVER(PARTITION BY zny, hcityk) - SUM(yjfl05) OVER(PARTITION BY zny, hcityk)) / SUM(za_tab42) OVER(PARTITION BY zny, hcityk) AS s_platform_gpm_city_avg      --小类台类毛利率_城市平均
    ,(SUM(za_tab43) OVER(PARTITION BY zny, hcityk) - SUM(yjfl06) OVER(PARTITION BY zny, hcityk)) / SUM(za_tab43) OVER(PARTITION BY zny, hcityk) AS other_gpm_city_avg           --其他类毛利率_城市平均
    ,etl_flag   --增删标识
    ,etl_date   --业务数据变动时间
    ,etl_time   --增量数据批量写入时间
    ,(NVL(za_tab46,0) - NVL(yjfl07,0)) / za_tab46  AS snack_gpm         --小吃类毛利率
    ,(SUM(za_tab46) OVER(PARTITION BY zny, hcityk) - SUM(yjfl07) OVER(PARTITION BY zny, hcityk)) / SUM(za_tab46) OVER(PARTITION BY zny, hcityk) AS snack_gpm_city_avg           --小吃类毛利率_城市平均
    ,zny AS ms  -- 分区字段
FROM udi.ods_caiwu_view_zd_mll_mi 
WHERE ms = '${last_month}' OR ms = '${last_last_month}' OR ms = '${last_year_month}';





select hsjbmt AS store_name,
     hcityt as city,
     za_tab00 as 主营业务收入,
     yjfl00 as 主营业务成本,
     ms 
 from udi.ods_caiwu_view_zd_mll_mi
where ms =202601


;
select city,ms,total_revenue,total_cost,gross_profit,gross_margin_pct from (
select
    hcityt as city,
    ms,
    sum(za_tab00) as total_revenue,      -- 总收入
    sum(yjfl00) as total_cost,           -- 总成本
    sum(za_tab00) - sum(yjfl00) as gross_profit, -- 毛利额
    concat(
        cast(
            round(
                (sum(za_tab00) - sum(yjfl00)) / nullif(sum(za_tab00), 0) * 100,
                2
            ) as string
        ),
        '%'
    ) as gross_margin_pct           -- 毛利率
from udi.ods_caiwu_view_zd_mll_mi
where ms >= 202601
group by
    hcityt,
    ms
)
WHERE  gross_margin_pct is not NULL 
ORDER BY gross_margin_pct DESC 
