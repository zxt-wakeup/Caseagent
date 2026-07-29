--odps sql 
--********************************************************************--
--创建时间:2025-02-09 23:44:13
--创建者:黄泽艺-杜娅丽 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--

set odps.sql.type.system.odps2 = true;
set odps.sql.hive.compatible=true;
INSERT OVERWRITE TABLE alg_prd.ads_monitor_summary_aipush_di PARTITION(ds=${bizdate})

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
WHERE ds>=${bizdate}) a
left JOIN alg_prd.ads_put_in_learn_store_recommend_split_di b on a.ds_sub_1 = b.ds and a.ds = b.adb_time and a.store_code = b.store_code and a.TIME = b.TIME and a.capacity = b.capacity
left JOIN alg_prd.ods_forecast_put_in_foundation_di c on a.ds_sub_1 = c.ds and a.ds = c.forecast_date and a.store_code = c.store_code and a.TIME = c.TIME and a.capacity = c.capacity
)),
auto_refuse as ( --- 主动、被动拒单
    select store_id,store_code,桌型,bizdate,时段,
    count(1) as 候补量,
    sum(if(candidate_status=1,1,0)) as 候补成功量, 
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
 WHERE ds = ${bizdate} ) GROUP BY store_code,capacity,ds,time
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
    a.ds =  ${bizdate};


--- 查看数据情况
select * from alg_prd.ads_monitor_summary_aipush_di where ds='20250208';
--
-- drop table if exists alg_prd_dev.ads_monitor_summary_aipush_di;
-- CREATE TABLE IF NOT EXISTS alg_prd_dev.ads_monitor_summary_aipush_di(
-- 	store_name STRING COMMENT '门店名称',
-- 	 abd_time STRING COMMENT '业务日期',
-- 	 `month` INT COMMENT '月',
-- 	 `year` INT COMMENT '年',
-- 	 day_of_week_name STRING COMMENT '周几',
-- 	 weekofyear INT COMMENT '第几周',
-- 	 is_holiday INT COMMENT '是否节假日（春节前后几天也认为是）',
-- 	 time STRING COMMENT '时段（0开始）',
-- 	 capacity STRING COMMENT '桌型',
-- 	 total_table STRING COMMENT '桌型桌子数',
-- 	 real_tabs_num STRING COMMENT '门店桌子数',
-- 	 manager_region_name STRING COMMENT '大区',
-- 	 city_name STRING COMMENT '城市',
-- 	 province_name STRING COMMENT '省份',
-- 	 bus_open_date STRING COMMENT '营业时间',
-- 	 dc_ftl DOUBLE COMMENT '订餐翻台率（开台）',
-- 	 candidate STRING COMMENT '候补量',
-- 	 auto_cancel BIGINT COMMENT '自动取消',
-- 	 hand_cancel BIGINT COMMENT '门店取消',
-- 	 is_candidate_empty INT COMMENT '是否空桌候补',
-- 	 is_candidate_empty_rate INT COMMENT '是否空桌候补',
-- 	 bt_table_nue STRING COMMENT '跨时段营业桌数',
-- 	 open_table_num BIGINT COMMENT '营业桌数（看开台）',
-- 	 ftl DOUBLE COMMENT '翻台率',
-- 	 effect_table DOUBLE COMMENT '考核桌数',
-- 	 effect_ftl DOUBLE COMMENT '考核桌数翻台率',
-- 	 xs_tfl STRING COMMENT '小时投放量',
-- 	 xs_tfl_recommend BIGINT COMMENT '小时推荐投放量',
-- 	 dc_table_num STRING COMMENT '订餐订单数',
-- 	 user_cancel STRING COMMENT '订餐取消量',
-- 	 empty_table STRING COMMENT '空桌',
-- 	 if_accept INT COMMENT '是否采纳',
-- 	 if_reasonable STRING COMMENT '是否合理（包含多种情况，合理、不合理、未推荐、未投放、采纳）'
-- ) 
-- PARTITIONED BY (ds STRING) 
-- STORED AS ALIORC  
-- TBLPROPERTIES ('columnar.nested.type'='true');