--odps sql 
--********************************************************************--
--创建时间:2025-07-17 19:15:51
--创建者:黄泽艺-杜娅丽 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

INSERT OVERWRITE TABLE alg_prd.ads_put_in_learn_store_recommend_time_period_di PARTITION(ds = '${bizdate}')

WITH contrast_tfl as (
select store_code,store_name,sum(table_allowance) as table_allowance,
            CASE   WHEN position = '包间' THEN '包间'
                    WHEN table_type <= 4 THEN '2~4人桌'
                    WHEN table_type <= 6 THEN '6人桌'
                    WHEN table_type <= 8 THEN '8人桌'
                    WHEN table_type > 8 THEN '8人以上桌'
            END AS capacity ,start_time_str,end_time_str,time_slot,template_type,ds,
case when WEEKDAY(TO_DATE(ds,"yyyymmdd"))<=3 then 'weekday'
    when WEEKDAY(TO_DATE(ds,"yyyymmdd")) = 4 then 'friday'
    when WEEKDAY(TO_DATE(ds,"yyyymmdd"))= 5 then 'saturday'
    when WEEKDAY(TO_DATE(ds,"yyyymmdd")) = 6 then 'sunday' end as daytype
 FROM edw_prd.dwd_pub_tydc_table_launch_di 
where ds >= '${month_ago}' and ds<='${bizdate}' and store_name is not null and ds not in (SELECT
            date_key
 FROM alg_prd.dim_date where is_holiday=1 or other_holiday_type>1 ) --  去掉节假日
GROUP BY store_code,store_name,
          CASE   WHEN position = '包间' THEN '包间'
                    WHEN table_type <= 4 THEN '2~4人桌'
                    WHEN table_type <= 6 THEN '6人桌'
                    WHEN table_type <= 8 THEN '8人桌'
                    WHEN table_type > 8 THEN '8人以上桌'END,
         start_time_str,end_time_str,time_slot,template_type,ds),
table1 as(
    select *,ROW_NUMBER() OVER (PARTITION BY store_code,capacity,daytype ORDER BY ds DESC) as rn1
     from(
    select store_code,capacity,daytype,ds
     from contrast_tfl 
     GROUP BY store_code,capacity,daytype,ds)
),
table211 as(
SELECT * from table1 WHERE rn1=1)
, --- 取每个类型最近的一天投放
contrast_tfl2 as(
select * from contrast_tfl a where EXISTS (select 1 from table211  b where a.store_code=b.store_code 
                                                                    and a.capacity=b.capacity
                                                                 and a.daytype=b.daytype and a.ds=b.ds))
-- select * from contrast_tfl2 where store_name='杭州十七店';
,
table2 as ( -- 此处小时投放量 为时段的投放量
    select a.store_code,a.store_name,a.table_allowance as xs_tfl,a.time_slot,a.capacity,
            case when a.daytype='weekday' then 0
            when a.daytype='friday' then 1
            when a.daytype in ('saturday','sunday') then 2
            else 3
            end as template_type,
            a.daytype,
            b.user_reserve as pre_num,b.candidate_fail,b.empty_tab_aggregate as empty_tab,b.total_table,a.ds as adb_time,b.candidate
         from contrast_tfl2 a left JOIN alg_prd.ads_monitor_summary_aipush_di_new b on a.ds = b.ds and a.store_code = b.store_code  and a.capacity=b.capacity and a.time_slot = b.time_slot
)
-- SELECT * from table2 where store_name='杭州十七店';
,table3 AS 
(
    SELECT  adb_time
            ,store_code
            ,store_name,xs_tfl,time_slot,capacity,template_type,daytype,pre_num,candidate_fail,empty_tab,total_table
            ,time_decay_factor
            ,daytype_decay_factor -- 判断是否需要加量
            ,CASE   WHEN candidate_fail > 0
                        OR ( xs_tfl - pre_num > GREATEST(1,0.1*total_table)) THEN FALSE -- 候补失败直接不加量
                    ELSE (
                        empty_tab >= GREATEST(3,total_table * 0.15)
            ) -- 检查空桌数阈值
            END AS need_increase -- 计算加量值
            ,CASE   WHEN candidate_fail > 0
                        OR ( xs_tfl - pre_num >  GREATEST(1,0.1*total_table)) THEN 0 -- 候补失败加量值为0 或者投放出去也没人定
                    WHEN (
                                empty_tab >= GREATEST(3,total_table * 0.15)  -- 差值为投放加量值的上限
                    ) THEN GREATEST(
                    -- 最终结果至少为1
                    ROUND(
                    -- 四舍五入取整
                    LEAST(empty_tab * 0.2,total_table * b,empty_tab - GREATEST(3,total_table * 0.15)) -- 取20%空桌和10%总桌较小值 -- 担心加多 
                    ),1 -- 确保四舍五入后最小为1
                    )
                    ELSE 0 -- 不满足加量条件时加量值为0
            END AS increase_value
            ,CASE   WHEN candidate_fail > 0
                        OR ( xs_tfl - pre_num >  GREATEST(1,0.1*total_table)) THEN 0 -- 候补失败加量值为0
                    WHEN (
                                empty_tab >= GREATEST(3,total_table * 0.15)
                    ) THEN GREATEST(
                             
                             -- 最终结果至少为1
                             ROUND(
                             -- 四舍五入取整
                             LEAST(empty_tab * 0.2,total_table * b,empty_tab - GREATEST(3,total_table * 0.15)) * time_decay_factor * daytype_decay_factor -- 取20%空桌和10%总桌较小值 -- 担心加多
                             )
                    ,1 -- 确保四舍五入后最小为1
                    )
                    ELSE 0 -- 不满足加量条件时加量值为0
            END AS increase_value_with_factor
            ,b
    FROM    (
                SELECT  *
                        ,1 AS rn1
                        ,1 AS time_decay_factor
                        ,IF(WEEKDAY(TO_DATE(adb_time,"yyyymmdd")) >= 5,0.8,IF(WEEKDAY(TO_DATE(adb_time,"yyyymmdd")) = 4,0.9,1)) AS daytype_decay_factor
                        ,CASE
                            WHEN candidate <= total_table * 0.10 AND empty_tab <= total_table * 0.15 THEN 0.06
                            WHEN candidate > total_table * 0.10 AND empty_tab <= total_table * 0.15 THEN 0.08
                            WHEN candidate <= total_table * 0.10 AND empty_tab > total_table * 0.15 THEN 0.10
                            WHEN candidate > total_table * 0.10 AND empty_tab > total_table * 0.15 THEN 0.12
                        END AS b

                FROM    table2
            ) 
)SELECT    
        adb_time
        ,store_code
        ,store_name,xs_tfl,time_slot,capacity,template_type,daytype,pre_num,candidate_fail,empty_tab,total_table,
        time_decay_factor,
        daytype_decay_factor,
        need_increase,
        increase_value,
        increase_value_with_factor,
        CASE WHEN capacity in ('8人以上桌','8人桌','包间') then xs_tfl
            ELSE 
                nvl(LEAST(
                CASE
                    WHEN xs_tfl < pre_num 
                        THEN xs_tfl + LEAST(0.5 * (pre_num - xs_tfl),3)           -- 情况1：xs_tfl较小，按差值比例增长
                    ELSE 
                        CAST(xs_tfl AS FLOAT) + LEAST(increase_value_with_factor,3)  -- 情况2：原逻辑（已优化 GREATEST）
                END,
                total_table                                        -- 统一取最小值
                ),xs_tfl)    
            end AS xs_tfl_recommend_new
        ,cast(GREATEST(xs_tfl,pre_num) as FLOAT) as actual_tfl
FROM    table3
ORDER BY store_code,template_type,daytype,capacity,time_slot
;
---

---
