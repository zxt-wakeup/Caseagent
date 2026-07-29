--odps sql 
--********************************************************************--
--创建时间:2025-02-20 10:14:31
--创建者:黄泽艺-杜娅丽 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;
DROP table if exists uat.hzy_linshi_toufa_a;
CREATE table uat.hzy_linshi_toufa_a as
SELECT
  store_code,
  store_name,
  table_type as 桌型,
  position,
  template_type,
  ds,
CONCAT_WS(',', COLLECT_SET(time_slot)) AS b_combined
from (
        select  store_code,store_name,table_type,position,template_type,ds,time_slot,SUM(table_allowance) as table_allowance -- 聚合会员投放量
    FROM edw_prd.dwd_pub_tydc_table_launch_di
    WHERE ds = ${bizdate} GROUP BY store_code,store_name,table_type,position,template_type,ds,time_slot)
 GROUP BY store_code,store_name,table_type,position,template_type,ds;


-- 主表
DROP table if EXISTS uat.hzy_linshi_toufa_a_1;
create table uat.hzy_linshi_toufa_a_1 as
select  store_code,store_name,table_type,position,template_type,ds,time_slot,    
    CASE   WHEN position = '包间' THEN '包间'
            WHEN table_type <= 4 THEN '2~4人桌'
            WHEN table_type <= 6 THEN '6人桌'
            WHEN table_type <= 8 THEN '8人桌'
            WHEN table_type > 8 THEN '8人以上桌'
    END AS capacity,
    if(cast(SUBSTR(time_slot,1,2) as BIGINT)<8,
                TO_DATE(CONCAT(${today},' ',SUBSTR(time_slot,1,5)), 'yyyymmdd hh:mi'),
                TO_DATE(CONCAT(${bizdate},' ',SUBSTR(time_slot,1,5)), 'yyyymmdd hh:mi')) AS start_date,
    CASE 
            WHEN CAST(SUBSTR(time_slot, 7, 2) AS BIGINT) < 8 THEN 
                TO_DATE(CONCAT(${today}, ' ', SUBSTR(time_slot, 7, 5)), 'yyyymmdd hh:mi')
            WHEN CAST(SUBSTR(time_slot, 7, 2) AS BIGINT) = 8 THEN 
                CASE 
                    WHEN CAST(SUBSTR(time_slot, 1, 2) AS BIGINT) = 8 THEN 
                        TO_DATE(CONCAT(${bizdate}, ' ', SUBSTR(time_slot, 7, 5)), 'yyyymmdd hh:mi')
                    ELSE 
                        TO_DATE(CONCAT(${today}, ' ', SUBSTR(time_slot, 7, 5)), 'yyyymmdd hh:mi')
                END
            WHEN CAST(SUBSTR(time_slot, 7, 2) AS BIGINT) > 8 THEN 
                TO_DATE(CONCAT(${bizdate}, ' ', SUBSTR(time_slot, 7, 5)), 'yyyymmdd hh:mi')
        END AS end_date,
    SUM(table_allowance) as table_allowance -- 聚合会员投放量
    FROM edw_prd.dwd_pub_tydc_table_launch_di
    WHERE ds = ${bizdate}  GROUP BY store_code,store_name,table_type,position,template_type,ds,time_slot;


----
DROP table if EXISTS uat.hzy_linshi_toufa_a_end;
set odps.sql.type.system.odps2 = true;
set odps.sql.hive.compatible=true;
-- create table uat.hzy_linshi_toufa_a_end as
INSERT OVERWRITE TABLE alg_prd.ads_monitor_summary_aipush_di_new PARTITION(ds=${bizdate})
with pos_bill as ( --- 考核桌数
    SELECT
  store_code,ds,open_time,is_area_room,person_cou,table_num_assess,
    CASE   WHEN is_area_room = '1' THEN '包间'
            WHEN person_cou <= 4 THEN '2~4人桌'
            WHEN person_cou <= 6 THEN '6人桌'
            WHEN person_cou <= 8 THEN '8人桌'
            WHEN person_cou > 8 THEN '8人以上桌'
    END AS capacity
 FROM edw_prd.dws_mbr_pos_bill_di
 WHERE ds = ${bizdate} 
),
yydd AS ( -- 订餐订单量、订餐取消量
SELECT st.store_code
      ,st.store_name
      ,dinning_number --AS "用餐人数"
    --   ,REPLACE(REPLACE(SUBSTR(dinning_time,1,13),'-',''),' ','') AS dinning_time--AS "用餐时间(预定到店时间)"
       ,dinning_time
      ,CASE   WHEN position = '1' THEN '包间'
              WHEN dinning_number <= 4 THEN '2~4人桌'
              WHEN dinning_number <= 6 THEN '6人桌'
              WHEN dinning_number <= 8 THEN '8人桌'
              WHEN dinning_number > 8 THEN '8人以上桌'
      END AS capacity--"桌型"
      ,if(status <> '7',1,0) AS is_effect --"预定量"
      ,IF(status IN ('20','25'),1,0) AS ydddl--"预定到店数量"
FROM udi.ods_tydc_order_maininfo_di AS a
JOIN cmdm.dim_pub_store_basic AS st
  ON st.ds = MAX_PT('cmdm.dim_pub_store_basic')
 AND a.store_id = st.store_no
LEFT JOIN   (SELECT  order_id
                    ,position
            FROM    udi.src_tydc_order_table_df
            WHERE   ds > '${bizdate_30}'
            GROUP BY order_id
                    ,position
            ) b
ON      a.order_id = b.order_id
WHERE a.ds = '${bizdate}'
--   AND status <> '7' --剃掉无效数据
  AND order_type = '1'
  --AND st.store_name = '天津六店'
  AND REPLACE(REPLACE(SUBSTR(dinning_time,1,13),'-',''),' ','') >= CAST('${bizdate}' || '08' AS INT)
  AND REPLACE(REPLACE(SUBSTR(dinning_time,1,13),'-',''),' ','') < CAST('${today}' || '08' AS INT)

),
canadiate as (
        select 
            st.store_code,
            store_id,
            dinning_time,
            candidate_status,
            CASE 
                WHEN hour(dinning_time) < 8 THEN replace(date_sub(cast(dinning_time as DATE), 1),'-','')
                ELSE replace(cast(dinning_time as DATE),'-','')
            END AS bizdate,
            CASE   WHEN private_rooms = '1' THEN '包间'
                    WHEN table_type_id <= 4 THEN '2~4人桌'
                    WHEN table_type_id <= 6 THEN '6人桌'
                    WHEN table_type_id <= 8 THEN '8人桌'
                    WHEN table_type_id > 8 THEN '8人以上桌'
            END AS capacity,
            participant_number as 人数,
            handle_type
        from udi.ods_tydc_candidate_record_di a 
        left JOIN cmdm.dim_pub_store_basic AS st
        ON st.ds = MAX_PT('cmdm.dim_pub_store_basic')
        AND a.store_id = st.store_no
        where a.ds=MAX_PT("udi.ods_tydc_candidate_record_di") and st.store_code is NOT null
        and   REPLACE(REPLACE(SUBSTR(dinning_time,1,13),'-',''),' ','') >= CAST('${bizdate}' || '08' AS INT)
        AND   REPLACE(REPLACE(SUBSTR(dinning_time,1,13),'-',''),' ','') < CAST('${today}' || '08' AS INT)
),
table1 as(
SELECT
    a.store_code,
    a.store_name,
    a.table_type,
    a.position,
    a.template_type,
    a.ds,
    a.time_slot,
    a.capacity,
    a.start_date,
    a.end_date,
    a.table_allowance,
    SUM(b.table_num_assess) as effect_table_num,
    COUNT(b.table_num_assess) as normal_table_num
    FROM uat.hzy_linshi_toufa_a_1 a 
    left JOIN pos_bill b on a.store_code=b.store_code and a.capacity=b.capacity and a.start_date<=b.open_time and b.open_time<a.end_date
    GROUP BY     a.store_code,
                a.store_name,
                a.table_type,
                a.position,
                a.template_type,
                a.ds,
                a.time_slot,
                a.capacity,
                a.start_date,
                a.end_date,
                a.table_allowance
),
table2 as(
    SELECT     
        a.store_code,
        a.store_name,
        a.table_type,
        a.position,
        a.template_type,
        a.ds,
        a.time_slot,
        a.capacity,
        a.start_date,
        a.end_date,
        a.table_allowance,
        a.effect_table_num,
        a.normal_table_num,
        sum(if(c.is_effect=0,1,0)) as user_cancel_num,
        sum(c.is_effect) as user_reserve
    from table1 a left JOIN yydd c on a.store_code=c.store_code and a.capacity=c.capacity and a.start_date<=c.dinning_time and c.dinning_time<a.end_date
        GROUP BY         a.store_code,
                        a.store_name,
                        a.table_type,
                        a.position,
                        a.template_type,
                        a.ds,
                        a.time_slot,
                        a.capacity,
                        a.start_date,
                        a.end_date,
                        a.table_allowance,
                        a.effect_table_num,
                        a.normal_table_num
),
table3 as (
    select         a.store_code,
        a.store_name,
        a.table_type,
        a.position,
        a.template_type,
        a.ds,
        a.time_slot,
        a.capacity,
        a.start_date,
        a.end_date,
        a.table_allowance,
        a.effect_table_num,
        a.normal_table_num,
        a.user_cancel_num,
        a.user_reserve ,
        sum(if(d.store_code is not null,1,0)) as 候补量,
        sum(if(candidate_status=1,1,0)) as 候补成功量, 
        sum(if(candidate_status=2,1,0)) as 候补失败量
        ,sum(if(candidate_status=3,1,0)) as 候补用户取消量 
        ,sum(if(candidate_status=2 and handle_type=0,1,0)) as 候补失败量超时自动取消
        ,sum(if(candidate_status=2 and handle_type=1,1,0)) as 候补失败量门店拒单
    from table2 a left JOIN canadiate d on a.store_code=d.store_code and a.capacity=d.capacity and a.start_date<=d.dinning_time and d.dinning_time<a.end_date
        GROUP BY a.store_code,
        a.store_name,
        a.table_type,
        a.position,
        a.template_type,
        a.ds,
        a.time_slot,
        a.capacity,
        a.start_date,
        a.end_date,
        a.table_allowance,
        a.effect_table_num,
        a.normal_table_num, 
        a.user_cancel_num,
        a.user_reserve  
),
table1_em as( ---将投放量拆分到分钟， 每天的投放量从0分钟开始
SELECT store_code,capacity,time,empty_tab,time_slot_piecce,nvl(empty_tab,0)/60 as empty_tab_minute from(
SELECT store_code,capacity,time,empty_tab,SEQUENCE(start_minutes,end_minutes,1) as index1 from(
select store_code,capacity,time,empty_tab,cast(time * 60 as bigint) AS start_minutes, -- 每小时的开始分钟
            cast((time + 1) * 60 - 1 as bigint) AS end_minutes
            from alg_prd.dwd_put_in_foundation_di where ds='${bizdate}'
)
) 
                LATERAL VIEW EXPLODE(index1) adTable AS time_slot_piecce),
table2_em as (
    SELECT
    a.store_code,
    a.store_name,
    a.table_type,
    a.position,
    a.template_type,
    a.ds,
    a.time_slot,
    a.capacity,
    a.start_date,
    a.end_date,
    a.table_allowance,
    CAST(SUBSTR(SPLIT(time_slot, '~')[0], 1, 2) AS INT) * 60 + 
    CAST(SUBSTR(SPLIT(time_slot, '~')[0], 4, 2) AS INT) AS start_minutes1, -- 分钟数 对应的index 会跟投放量做关联
    -- 计算结束时间的分钟数
    CAST(SUBSTR(SPLIT(time_slot, '~')[1], 1, 2) AS INT) * 60 + 
    CAST(SUBSTR(SPLIT(time_slot, '~')[1], 4, 2) AS INT) AS end_minutes1  --- 分钟数 对应的index 会跟投放量做关联
    FROM uat.hzy_linshi_toufa_a_1 a 
),
table3_em as(
    select     a.store_code,
                a.store_name,
                a.table_type,
                a.position,
                a.template_type,
                a.ds,
                a.time_slot,
                a.capacity,
                a.start_date,
                a.end_date,
                a.start_minutes1,
                a.end_minutes1,
                round(sum(b.empty_tab_minute),0) as empty_tab_aggregate
            from table2_em a left JOIN table1_em b 
            on a.store_code=b.store_code and a.capacity=b.capacity and b.time_slot_piecce>=a.start_minutes1 and b.time_slot_piecce<=a.end_minutes1--投放的分钟在区间内，则关联
            GROUP BY 
                    a.store_code,
                    a.store_name,
                    a.table_type,
                    a.position,
                    a.template_type,
                    a.ds,
                    a.time_slot,
                    a.capacity,
                    a.start_date,
                    a.end_date,
                    a.start_minutes1,
                    a.end_minutes1),
table1_tf as( ---将投放量拆分到分钟， 每天的投放量从0分钟开始
SELECT *,nvl(xs_tfl,0)/60 as xs_tfl_minute from(
SELECT *,SEQUENCE(start_minutes,end_minutes,1) as index1 from(
select *,    cast(time * 60 as bigint) AS start_minutes, -- 每小时的开始分钟
            cast((time + 1) * 60 - 1 as bigint) AS end_minutes
            ,CASE
        WHEN WEEKDAY(TO_DATE(adb_time, 'yyyymmdd')) BETWEEN 0 AND 3 THEN 0
        WHEN WEEKDAY(TO_DATE(adb_time, 'yyyymmdd')) = 4 THEN 1
        WHEN WEEKDAY(TO_DATE(adb_time, 'yyyymmdd')) IN (5, 6) THEN 2
        ELSE -1
    END AS day_category
            from alg_prd.ads_put_in_foundation_di where ds='${bizdate_1}' and adb_time = ${bizdate}
)
) 
                LATERAL VIEW EXPLODE(index1) adTable AS time_slot_piecce),
table2_tf as (
    SELECT
    a.store_code,
    a.store_name,
    a.table_type,
    a.position,
    a.template_type,
    a.ds,
    a.time_slot,
    a.capacity,
    a.start_date,
    a.end_date,
    a.table_allowance,
    CAST(SUBSTR(SPLIT(time_slot, '~')[0], 1, 2) AS INT) * 60 + 
    CAST(SUBSTR(SPLIT(time_slot, '~')[0], 4, 2) AS INT) AS start_minutes1, -- 分钟数 对应的index 会跟投放量做关联
    -- 计算结束时间的分钟数
    CAST(SUBSTR(SPLIT(time_slot, '~')[1], 1, 2) AS INT) * 60 + 
    CAST(SUBSTR(SPLIT(time_slot, '~')[1], 4, 2) AS INT) AS end_minutes1  --- 分钟数 对应的index 会跟投放量做关联
    FROM uat.hzy_linshi_toufa_a_1 a 
),

table3_tf as(
    select     a.store_code,
                a.store_name,
                a.table_type,
                a.position,
                a.template_type,
                a.ds,
                a.time_slot,
                a.capacity,
                a.start_date,
                a.end_date,
                a.table_allowance,
                a.start_minutes1,
                a.end_minutes1,
                sum(b.xs_tfl_minute) as tfl_recommend_aggregation
            from table2_tf a left JOIN table1_tf b 
            on a.store_code=b.store_code and a.capacity=b.capacity and b.time_slot_piecce>=a.start_minutes1 and b.time_slot_piecce<=a.end_minutes1--投放的分钟在区间内，则关联
            GROUP BY 
                    a.store_code,
                    a.store_name,
                    a.table_type,
                    a.position,
                    a.template_type,
                    a.ds,
                    a.time_slot,
                    a.capacity,
                    a.start_date,
                    a.end_date,
                    a.table_allowance,
                    a.start_minutes1,
                    a.end_minutes1)
,
capacity_imf as (
    select store_code,capacity,     
    total_table, -- 桌型桌子数,
    real_tabs_num -- 门店桌子数, 
    from   alg_prd.dwd_put_in_foundation_di a  where a.ds=${bizdate}
    GROUP BY store_code,capacity,     
    total_table, -- 桌型桌子数,
    real_tabs_num -- 门店桌子数, 
),
table3_tf1 as(

    select     a.store_code,
                a.store_name,
                a.table_type,
                a.position,
                a.template_type,
                a.ds,
                a.time_slot,
                a.capacity,
                a.start_date,
                a.end_date,
                a.table_allowance,
                a.start_minutes1,
                a.end_minutes1,
                round(if(a.tfl_recommend_aggregation>b.total_table,b.total_table,a.tfl_recommend_aggregation),0) as tfl_recommend_aggregation
    from table3_tf a
    LEFT JOIN capacity_imf b on a.store_code=b.store_code and a.capacity = b.capacity
)

select  DISTINCT 
        a.store_code,
        a.store_name,
        a.table_type,
        a.position,
        a.template_type,
        a.ds,
        MONTH(TO_DATE(DATE_FORMAT(CONCAT(
                SUBSTR(a.ds, 1, 4), '-',  -- 年份部分
                SUBSTR(a.ds, 5, 2), '-',  -- 月份部分
                SUBSTR(a.ds, 7, 2)        -- 日期部分
        ),'yyyy-MM-dd'))) as MONTH
        ,YEAR(TO_DATE(DATE_FORMAT(CONCAT(
                    SUBSTR(a.ds, 1, 4), '-',  -- 年份部分
                    SUBSTR(a.ds, 5, 2), '-',  -- 月份部分
                    SUBSTR(a.ds, 7, 2)        -- 日期部分
        ),'yyyy-MM-dd'))) as year,
        date1.day_of_week_name,
        WEEKOFYEAR(TO_DATE(DATE_FORMAT(CONCAT(
                    SUBSTR(a.ds, 1, 4), '-',  -- 年份部分
                    SUBSTR(a.ds, 5, 2), '-',  -- 月份部分
                    SUBSTR(a.ds, 7, 2)        -- 日期部分
        ),'yyyy-MM-dd'))) as WEEKOFYEAR,
    date1.is_holiday,
        store.manager_region_name, -- 大区,
        store.city_name, -- 城市,
        store.province_name, -- 省份,
        store.bus_open_date, -- 营业时间,
        a.time_slot,
        a.capacity,
        e1.total_table, -- 桌型桌子数
        e1.real_tabs_num, -- 门店桌子数
        a.start_date,
        a.end_date,
        nvl(a.effect_table_num,0) as effect_table_num,
        nvl(a.effect_table_num,0)/e1.real_tabs_num as effect_ftl,
        nvl(a.normal_table_num,0) as normal_table_num,
        nvl(a.normal_table_num,0)/e1.real_tabs_num as normal_ftl,
        a.user_cancel_num,  -- 用户预定取消量
        a.user_reserve , -- 用户预定量 订餐订单量
        a.候补量 as candidate,
        a.候补成功量 as candidate_sucess, 
        a.候补失败量 as candidate_fail
        ,a.候补用户取消量 as candidate_cancel
        ,a.候补失败量超时自动取消 candidate_cancel_auto
        ,a.候补失败量门店拒单 as candidate_cancel_hand_store
        ,b.empty_tab_aggregate
        ,a.table_allowance
        ,c.tfl_recommend_aggregation
        ,if(c.tfl_recommend_aggregation is null or a.table_allowance is null,'未投放或者未推荐','正常') as tf_status
        ,if(c.tfl_recommend_aggregation is null or a.table_allowance is null,-99,(a.table_allowance-c.tfl_recommend_aggregation)/c.tfl_recommend_aggregation) as change_ratio
        ,CASE 
                WHEN empty_tab_aggregate > 0 AND a.候补量 > 0 THEN 1 
                ELSE 0 
            END AS is_candidate_empty --空桌候补量,  -- 逐行判断
        ,if(c.tfl_recommend_aggregation is null,'未推荐',if(a.table_allowance<(c.tfl_recommend_aggregation-1),'减量',if(a.table_allowance>(c.tfl_recommend_aggregation+1),'加量','相等'))) as if_accept-- 是否采纳
        ,CASE 
            WHEN empty_tab_aggregate > 0 -- 有空
                AND (a.候补量 > 0 OR (a.user_reserve + a.候补失败量 >= a.table_allowance)) 
                AND a.table_allowance < (c.tfl_recommend_aggregation - 1) THEN '不合理'
            WHEN a.候补量 = 0 -- 有空 
                AND empty_tab_aggregate > 0 
                AND a.table_allowance < (c.tfl_recommend_aggregation - 1) THEN '合理'
            WHEN empty_tab_aggregate <= 0  -- 无空
                AND a.table_allowance < (c.tfl_recommend_aggregation - 1) THEN '合理'
            WHEN a.table_allowance >= (c.tfl_recommend_aggregation - 1) THEN '采纳或者增量'
            when a.table_allowance is null then '该时段未投放'
            when c.tfl_recommend_aggregation is null then '未推荐'
            ELSE '未命中规则请检查'
        END AS if_reasonable
     FROM table3 a 
     left join table3_em b on a.store_code= b.store_code and a.capacity=b.capacity  and a.template_type = b.template_type and a.time_slot = b.time_slot
    left join table3_tf1 c on a.store_code= c.store_code and a.capacity=c.capacity  and a.template_type = c.template_type and a.time_slot = c.time_slot
    left JOIN capacity_imf e1 on a.store_code = e1.store_code and a.capacity = e1.capacity
    left JOIN (select store_code,province_name,zone_name,city_name,bus_open_date,manager_region_name from cmdm.dim_pub_store_basic where ds=MAX_PT('cmdm.dim_pub_store_basic')) store
            ON a.store_code = store.store_code
    left JOIN  cmdm.dim_date_ya date1
        ON a.ds = replace(SUBSTR(date1.date_time, 1, 10),'-','')
    where a.store_name in ( "北京二十四店",
                            "北京二十八店",
                            "北京四十一店",
                            "北京五十五店",
                            "北京九十八店",
                            "北京八十七店",
                            "北京五十四店",
                            "北京九十四店",
                            "北京七十三店",
                            "北京五十三店",
                            "北京七十店",
                            "北京七十二店",
                            "北京十七店",
                            "北京十四店",
                            "北京三十六店",
                            "北京五十八店",
                            '南京十七店',
                            '南京二十六店', 
                            '南京十八店',
                            '南京三十三店',
                            '南京十三店',
                            '南京三十店',
                            '北京六十一店',
                            '北京三十九店',
                            '北京三十二店',
                            '北京六十九店',
                            '北京八十九店',
                            '北京十六店')
;
---
SELECT * from uat.hzy_linshi_toufa_a_end;

--- 获取时段的投放量

-- with table1_tf as( ---将投放量拆分到分钟， 每天的投放量从0分钟开始
-- SELECT *,nvl(xs_tfl,0)/60 as xs_tfl_minute from(
-- SELECT *,SEQUENCE(start_minutes,end_minutes,1) as index1 from(
-- select *,    cast(time * 60 as bigint) AS start_minutes, -- 每小时的开始分钟
--             cast((time + 1) * 60 - 1 as bigint) AS end_minutes
--             ,CASE
--         WHEN WEEKDAY(TO_DATE(adb_time, 'yyyymmdd')) BETWEEN 0 AND 3 THEN 0
--         WHEN WEEKDAY(TO_DATE(adb_time, 'yyyymmdd')) = 4 THEN 1
--         WHEN WEEKDAY(TO_DATE(adb_time, 'yyyymmdd')) IN (5, 6) THEN 2
--         ELSE -1
--     END AS day_category
--             from alg_prd.ads_put_in_foundation_di where ds='${bizdate_1}' and adb_time = ${bizdate}
-- )
-- ) 
--                 LATERAL VIEW EXPLODE(index1) adTable AS time_slot_piecce),
-- table2_tf as (
--     SELECT
--     a.store_code,
--     a.store_name,
--     a.table_type,
--     a.position,
--     a.template_type,
--     a.ds,
--     a.time_slot,
--     a.capacity,
--     a.start_date,
--     a.end_date,
--     a.table_allowance,
--     CAST(SUBSTR(SPLIT(time_slot, '~')[0], 1, 2) AS INT) * 60 + 
--     CAST(SUBSTR(SPLIT(time_slot, '~')[0], 4, 2) AS INT) AS start_minutes1, -- 分钟数 对应的index 会跟投放量做关联
--     -- 计算结束时间的分钟数
--     CAST(SUBSTR(SPLIT(time_slot, '~')[1], 1, 2) AS INT) * 60 + 
--     CAST(SUBSTR(SPLIT(time_slot, '~')[1], 4, 2) AS INT) AS end_minutes1  --- 分钟数 对应的index 会跟投放量做关联
--     FROM uat.hzy_linshi_toufa_a_1 a 
-- ),
-- table3_tf as(
--     select     a.store_code,
--                 a.store_name,
--                 a.table_type,
--                 a.position,
--                 a.template_type,
--                 a.ds,
--                 a.time_slot,
--                 a.capacity,
--                 a.start_date,
--                 a.end_date,
--                 a.table_allowance,
--                 a.start_minutes1,
--                 a.end_minutes1,
--                 sum(b.xs_tfl_minute) as tfl_recommend_aggregation
--             from table2 a left JOIN table1 b 
--             on a.store_code=b.store_code and a.capacity=b.capacity and b.time_slot_piecce>=a.start_minutes1 and b.time_slot_piecce<=a.end_minutes1--投放的分钟在区间内，则关联
--             GROUP BY 
--                     a.store_code,
--                     a.store_name,
--                     a.table_type,
--                     a.position,
--                     a.template_type,
--                     a.ds,
--                     a.time_slot,
--                     a.capacity,
--                     a.start_date,
--                     a.end_date,
--                     a.table_allowance,
--                     a.start_minutes1,
--                     a.end_minutes1)
-- select 1;
-- ---
-- select *  from alg_prd.dwd_put_in_foundation_di where ds='${bizdate}' and store_code='100656' and capacity='2~4人桌';

-- --- 获取时段空桌量
-- with table1_em as( ---将投放量拆分到分钟， 每天的投放量从0分钟开始
-- SELECT store_code,capacity,time,empty_tab,time_slot_piecce,nvl(empty_tab,0)/60 as empty_tab_minute from(
-- SELECT store_code,capacity,time,empty_tab,SEQUENCE(start_minutes,end_minutes,1) as index1 from(
-- select store_code,capacity,time,empty_tab,cast(time * 60 as bigint) AS start_minutes, -- 每小时的开始分钟
--             cast((time + 1) * 60 - 1 as bigint) AS end_minutes
--             from alg_prd.dwd_put_in_foundation_di where ds='${bizdate}'
-- )
-- ) 
--                 LATERAL VIEW EXPLODE(index1) adTable AS time_slot_piecce),
-- table2_em as (
--     SELECT
--     a.store_code,
--     a.store_name,
--     a.table_type,
--     a.position,
--     a.template_type,
--     a.ds,
--     a.time_slot,
--     a.capacity,
--     a.start_date,
--     a.end_date,
--     a.table_allowance,
--     CAST(SUBSTR(SPLIT(time_slot, '~')[0], 1, 2) AS INT) * 60 + 
--     CAST(SUBSTR(SPLIT(time_slot, '~')[0], 4, 2) AS INT) AS start_minutes1, -- 分钟数 对应的index 会跟投放量做关联
--     -- 计算结束时间的分钟数
--     CAST(SUBSTR(SPLIT(time_slot, '~')[1], 1, 2) AS INT) * 60 + 
--     CAST(SUBSTR(SPLIT(time_slot, '~')[1], 4, 2) AS INT) AS end_minutes1  --- 分钟数 对应的index 会跟投放量做关联
--     FROM uat.hzy_linshi_toufa_a_1 a 
-- )
--     select     a.store_code,
--                 a.store_name,
--                 a.table_type,
--                 a.position,
--                 a.template_type,
--                 a.ds,
--                 a.time_slot,
--                 a.capacity,
--                 a.start_date,
--                 a.end_date,
--                 a.table_allowance,
--                 a.start_minutes1,
--                 a.end_minutes1,
--                 sum(b.empty_tab_minute) as empty_tab_aggregate
--             from table2 a left JOIN table1 b 
--             on a.store_code=b.store_code and a.capacity=b.capacity and b.time_slot_piecce>=a.start_minutes1 and b.time_slot_piecce<=a.end_minutes1--投放的分钟在区间内，则关联
--             GROUP BY 
--                     a.store_code,
--                     a.store_name,
--                     a.table_type,
--                     a.position,
--                     a.template_type,
--                     a.ds,
--                     a.time_slot,
--                     a.capacity,
--                     a.start_date,
--                     a.end_date,
--                     a.table_allowance,
--                     a.start_minutes1,
--                     a.end_minutes1;

-- ----
-- select store_code,count(distinct b_combined) from uat.hzy_linshi_toufa_a GROUP BY store_code;
-- --- 
-- select * from uat.hzy_linshi_toufa_a where store_code='102116';
-- --
-- select * from uat.hzy_linshi_toufa_a_1;
--  --
--  SELECT * from edw_prd.dwd_pub_tydc_table_launch_di
--  WHERE ds = 20250219;
--  --
-- SELECT TO_DATE(CONCAT(${bizdate},' ',SUBSTR(s1,1,5)), 'yyyymmdd hh:mi') AS start_date,SUBSTR(s1,1,5),SUBSTR(s1,7,5)
-- from(select '03:01~04:00' as s1);

-- ---
-- SELECT cast(SUBSTR(s1,1,2) as BIGINT),SUBSTR(s1,1,2)
-- from(select '03:01~04:00' as s1);