-- ----
-- set odps.sql.hive.compatible=true;
-- with ftl AS (SELECT st.store_code,st.store_name,st.real_tabs_num,bill.ds
--         ,COUNT(1)/COUNT(DISTINCT bill.ds )/st.real_tabs_num AS ftl -- 天翻台率
--     FROM edw_prd.dwd_trd_pos_bill_di AS bill
--     JOIN cmdm.dim_pub_store_basic AS st
--     ON bill.store_code = st.store_code
--     AND st.ds = MAX_PT('cmdm.dim_pub_store_basic')
--     WHERE bill.ds >= '20241025'
--     AND bill.pay_status = 2  
--     AND bill.sales_mode = 1
--     AND bill.person_cou > 0
--     AND st.store_type = '大陆'
--     and bill_origin_money>0
--     --AND store_name = '天津六店'
--     GROUP BY bill.ds,st.store_code,st.store_name,st.real_tabs_num)，
-- dc_ftl as (
--     select 
--     store_name,ds,sum(pre_store_num)/avg(real_tabs_num) as dc_ftl,
--     sum(candidate) as total_cana,
--     sum(if(empty_tab>0 and candidate>0,1,0)) as 空桌候补量,
--     sum(if(empty_tab>0 and candidate>0,1,0))/COUNT(1) as 空桌候补率
--     from alg_prd.dwd_put_in_foundation_di where ds>='20241025'
--     GROUP BY store_name,ds
-- ),
-- dw_time as (
--     select ds,store_name,avg(UNIX_TIMESTAMP(call_time) - UNIX_TIMESTAMP(from_unixtime(unix_timestamp(data_create_time, 'yyyy-MM-dd HH:mm:ss')))) as avg_wait_time 
-- from edw_prd.dwd_trd_row_num_di where ds>='20241025'
-- GROUP BY ds,store_name
-- )
-- -- dda as(
-- --     select q_call_time-q_data_create_time from udi.src_paihao_q_number_list_bak_di
-- -- )
-- SELECT a.*,b.dc_ftl,b.total_cana,b.空桌候补量,b.空桌候补率,c.avg_wait_time
-- from ftl a 
-- left JOIN dc_ftl b on a.store_name = b.store_name and a.ds=b.ds
-- left JOIN dw_time c ON a.store_name = c.store_name AND a.ds = c.ds
-- where a.store_name in ("北京五十三店", "南京二十六店", "南京三十店","北京七十三店", "南京十七店", "南京十三店")
-- ;

-- ----
-- -- ftl、营业桌数单独取
-- SELECT
--   store_code,ds,open_time,HOUR(open_time) as time,is_area_room,person_cou,table_num_assess,
--     CASE   WHEN is_area_room = '1' THEN '包间'
--             WHEN person_cou <= 4 THEN '2~4人桌'
--             WHEN person_cou <= 6 THEN '6人桌'
--             WHEN person_cou <= 8 THEN '8人桌'
--             WHEN person_cou > 8 THEN '8人以上桌'
--     END AS capacity
--  FROM edw_prd.dws_mbr_pos_bill_di
--  WHERE ds = '20250205' and bill_money>0;

-- ---- 门店超时自动拒单、主动拒单
-- set odps.sql.hive.compatible=true;
-- select store_id,store_code,桌型,bizdate,时段,count(1) as 候补量,sum(if(candidate_status=1,1,0)) as 候补成功量, 
--         sum(if(candidate_status=2,1,0)) as 候补失败量
--         ,sum(if(candidate_status=3,1,0)) as 用户取消量 
--         ,sum(if(candidate_status=2 and handle_type=0,1,0)) as 候补失败量超时自动取消
--         ,sum(if(candidate_status=2 and handle_type=1,1,0)) as 候补失败量门店拒单
-- from (
-- select 
--     store_id,
--     dinning_time,
--     hour(dinning_time) as 时段,
--     candidate_status,
--     CASE 
--         WHEN hour(dinning_time) < 8 THEN replace(date_sub(cast(dinning_time as DATE), 1),'-','')
--         ELSE replace(cast(dinning_time as DATE),'-','')
--     END AS bizdate,
--     CASE   WHEN private_rooms = '1' THEN '包间'
--             WHEN table_type_id <= 4 THEN '2~4人桌'
--             WHEN table_type_id <= 6 THEN '6人桌'
--             WHEN table_type_id <= 8 THEN '8人桌'
--             WHEN table_type_id > 8 THEN '8人以上桌'
--     END AS "桌型",
--     participant_number as 人数,
--     handle_type,
--     st.store_code
-- from udi.ods_tydc_candidate_record_di a 
-- left JOIN cmdm.dim_pub_store_basic AS st
--   ON st.ds = MAX_PT('cmdm.dim_pub_store_basic')
--  AND a.store_id = st.store_no
-- where a.ds=MAX_PT("udi.ods_tydc_candidate_record_di") and store_code is NOT null) 
--     GROUP BY store_id,store_code,桌型,bizdate,时段;

-- ---
-- SELECT dinning_time,
--     CASE 
--         WHEN hour(dinning_time) < 8 THEN replace(date_sub(cast(dinning_time as DATE), 1),'-','')
--         ELSE replace(cast(dinning_time as DATE),'-','')
--     END AS bizdate
-- from udi.ods_tydc_candidate_record_di where ds=MAX_PT("udi.ods_tydc_candidate_record_di");

---
set odps.sql.hive.compatible=true;
with tfl_recommend as (   --- 推荐的投放量
    SELECT ds,store_code,store_name,time,capacity,xs_tfl_recommend
    from(
SELECT a.*,b.xs_tfl as xs_tfl_recommend,c.disperse_num as forecast_disperse_num from(
SELECT b.*,to_char(
    date_sub(
      from_unixtime(unix_timestamp(adb_time, 'yyyyMMdd')),
      1
    ),
    'yyyyMMdd'
  ) AS ds_sub_1
FROM alg_prd.dwd_put_in_foundation_di b
WHERE ds>='${s_time}') a
left JOIN alg_prd.ads_put_in_foundation_di b on a.ds_sub_1 = b.ds and a.ds = b.adb_time and a.store_code = b.store_code and a.TIME = b.TIME and a.capacity = b.capacity
left JOIN alg_prd.ods_forecast_put_in_foundation_di c on a.ds_sub_1 = c.ds and a.ds = c.forecast_date and a.store_code = c.store_code and a.TIME = c.TIME and a.capacity = c.capacity
)),
auto_refuse as ( --- 主动、被动拒单
    select store_id,store_code,桌型,bizdate,时段,count(1) as 候补量,sum(if(candidate_status=1,1,0)) as 候补成功量, 
        sum(if(candidate_status=2,1,0)) as 候补失败量
        ,sum(if(candidate_status=3,1,0)) as 用户取消量 
        ,sum(if(candidate_status=2 and handle_type=0,1,0)) as 候补失败量超时自动取消
        ,sum(if(candidate_status=2 and handle_type=1,1,0)) as 候补失败量门店拒单
from (
select 
    store_id,
    dinning_time,
    hour(dinning_time) as 时段,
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
    END AS "桌型",
    participant_number as 人数,
    handle_type,
    st.store_code
from udi.ods_tydc_candidate_record_di a 
left JOIN cmdm.dim_pub_store_basic AS st
  ON st.ds = MAX_PT('cmdm.dim_pub_store_basic')
 AND a.store_id = st.store_no
where a.ds=MAX_PT("udi.ods_tydc_candidate_record_di") and store_code is NOT null) 
    GROUP BY store_id,store_code,桌型,bizdate,时段
),
pos_bill as ( --- 考核桌数
    select store_code,capacity,ds,time,sum(table_num_assess) as table_num_assess,COUNT(1) as table_num from(
    SELECT
  store_code,ds,open_time,HOUR(open_time) as time,is_area_room,person_cou,table_num_assess,
    CASE   WHEN is_area_room = '1' THEN '包间'
            WHEN person_cou <= 4 THEN '2~4人桌'
            WHEN person_cou <= 6 THEN '6人桌'
            WHEN person_cou <= 8 THEN '8人桌'
            WHEN person_cou > 8 THEN '8人以上桌'
    END AS capacity
 FROM edw_prd.dws_mbr_pos_bill_di
 WHERE ds >= '20250204' ) GROUP BY store_code,capacity,ds,time
)
SELECT 
    a.store_name,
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
    a.time,
    a.capacity,
    a.total_table, -- 桌型桌子数,
    a.real_tabs_num, -- 门店桌子数,
    c.manager_region_name, -- 大区,
    c.city_name, -- 城市,
    c.province_name, -- 省份,
    c.bus_open_date, -- 营业时间,
    round(pre_store_num / real_tabs_num,3) AS dc_ftl,  -- 逐行计算
    a.candidate, -- 候补订单量,  -- 直接取 candidate 的值
    nvl(auto_refuse.候补失败量超时自动取消,0) auto_cancel,-- 候补失败量超时自动取消,
    nvl(auto_refuse.候补失败量门店拒单,0) as hand_cancel, --候补失败量门店拒单,
    CASE 
        WHEN empty_tab > 0 AND candidate > 0 THEN 1 
        ELSE 0 
    END AS is_candidate_empty ,--空桌候补量,  -- 逐行判断
    CASE 
        WHEN empty_tab > 0 AND candidate > 0 THEN 1 
        ELSE 0 
    END AS is_candidate_empty_rate,  -- 逐行判断
    a.busi_table_cou as bt_table_nue,-- 跨时段营业桌数,
    nvl(pos_bill.table_num,0) open_table_num, -- 开台营业桌数,  -- 直接取营业桌数的值
    round(nvl(pos_bill.table_num,0)/total_table,3) ftl,-- 翻台率,
    nvl(pos_bill.table_num_assess,0) as effect_table,-- 考核桌数,
    round(nvl(pos_bill.table_num_assess,0)/total_table,3) effect_ftl,-- 考核翻台率,
    xs_tfl,  -- 直接取 xs_tfl 的值
    b.xs_tfl_recommend AS xs_tfl_recommend,  -- 直接取推荐值
    pre_store_num as dc_table_num,--订餐订单量,  -- 直接取 pre_store_num 的值
    user_cancel ,-- 订餐取消量,  -- 逐行计算
    if(empty_tab<0,0,empty_tab) AS empty_table  -- 直接取 empty_tab 的值
    ,if(xs_tfl<(b.xs_tfl_recommend-1),0,1) as if_accept-- 是否采纳
    ,CASE 
            WHEN empty_tab > 0 -- 有空
                AND (a.candidate > 0 OR (a.pre_num + a.candidate_fail >= xs_tfl)) 
                AND xs_tfl < (b.xs_tfl_recommend - 1) THEN '不合理'
            WHEN a.candidate = 0 -- 有空 
                AND empty_tab > 0 
                AND xs_tfl < (b.xs_tfl_recommend - 1) THEN '合理'
            WHEN empty_tab <= 0  -- 无空
                AND xs_tfl < (b.xs_tfl_recommend - 1) THEN '合理'
            WHEN xs_tfl >= (b.xs_tfl_recommend - 1) THEN '采纳或者增量'
            when xs_tfl is null then '该时段未投放'
            when b.xs_tfl_recommend is null then '未推荐'
            ELSE '未命中规则请检查'
        END AS if_reasonable
FROM 
    alg_prd.dwd_put_in_foundation_di a 
LEFT JOIN 
    tfl_recommend b 
ON 
    a.ds = b.ds 
    AND a.store_code = b.store_code 
    AND a.TIME = b.TIME 
    AND a.capacity = b.capacity
left JOIN auto_refuse 
ON 
    a.store_code = auto_refuse.store_code 
    and a.adb_time = auto_refuse.bizdate 
    and a.capacity = auto_refuse.桌型 
    and a.time = auto_refuse.时段
left JOIN pos_bill
ON 
    a.store_code = pos_bill.store_code 
    and a.ds = pos_bill.ds 
    and a.time = pos_bill.time 
    and a.capacity = pos_bill.capacity
left JOIN (select store_code,province_name,zone_name,city_name,bus_open_date,manager_region_name from cmdm.dim_pub_store_basic where ds=MAX_PT('cmdm.dim_pub_store_basic')) c
ON a.store_code = c.store_code
left JOIN  cmdm.dim_date_ya date1
ON a.ds = replace(SUBSTR(date1.date_time, 1, 10),'-','')
WHERE 
    a.ds >= '20250204' and b.xs_tfl_recommend is not null;

---
set odps.sql.hive.compatible=true;
SELECT DATE_FORMAT(CONCAT(
                SUBSTR('20250204', 1, 4), '-',  -- 年份部分
                SUBSTR('20250204', 5, 2), '-',  -- 月份部分
                SUBSTR('20250204', 7, 2)        -- 日期部分
    ),'yyyy-MM-dd'),MONTH(TO_DATE(DATE_FORMAT(CONCAT(
                SUBSTR('20250204', 1, 4), '-',  -- 年份部分
                SUBSTR('20250204', 5, 2), '-',  -- 月份部分
                SUBSTR('20250204', 7, 2)        -- 日期部分
    ),'yyyy-MM-dd'))),YEAR(TO_DATE(DATE_FORMAT(CONCAT(
                SUBSTR('20250204', 1, 4), '-',  -- 年份部分
                SUBSTR('20250204', 5, 2), '-',  -- 月份部分
                SUBSTR('20250204', 7, 2)        -- 日期部分
    ),'yyyy-MM-dd'))),
    WEEKDAY(cast(TO_DATE(DATE_FORMAT(CONCAT(
                SUBSTR('20250204', 1, 4), '-',  -- 年份部分
                SUBSTR('20250204', 5, 2), '-',  -- 月份部分
                SUBSTR('20250204', 7, 2)        -- 日期部分
    ),'yyyy-MM-dd')) as DATETIME )),
    WEEKOFYEAR(TO_DATE(DATE_FORMAT(CONCAT(
                SUBSTR('20250204', 1, 4), '-',  -- 年份部分
                SUBSTR('20250204', 5, 2), '-',  -- 月份部分
                SUBSTR('20250204', 7, 2)        -- 日期部分
    ),'yyyy-MM-dd')));


--- 
select date_key,is_holiday,replace(SUBSTR(date_time, 1, 10),'-','') from cmdm.dim_date_ya date1;

---
SELECT * from alg_prd.ads_forecast_dish_sale_data_fusion_di WHERE ds = 20250212 LIMIT 10;
