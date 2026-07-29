--创建时间:20250414
--创建者:黄泽艺
--所属主题：(例如：算法域)
--功能说明：智能投放 学习门店推荐量
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
INSERT OVERWRITE TABLE alg_prd.dwd_put_in_learn_num_di PARTITION (ds = ${bizdate})
WITH table1 AS 
(
    SELECT  
            adb_time,
            store_code,
            store_name,
            time,
            real_tabs_num,
            capacity,
            cast(total_table as int) total_table,
            cast(busi_table_cou as int) busi_table_cou,
            busi_table_rate,
            cast(pre_num as int) pre_num,
            pre_store_num,
            pre_store_trade_num,
            max_tab_num,
            disperse_num,
            cast(empty_tab as int) empty_tab,
            cast(candidate as int) candidate,
            cast(candidate_success as int) candidate_success,
            cast(candidate_fail as int) candidate_fail,
            user_cancel,
            ftl,
            cast(nvl(xs_tfl,0) as int) as xs_tfl,
            table_allowance,
            ds
            ,IF(WEEKDAY(TO_DATE(adb_time,"yyyymmdd")) >= 5,'weekend',IF(WEEKDAY(TO_DATE(adb_time,"yyyymmdd")) = 4,'friday','weekday')) AS daytype
            -- ,WEEKDAY(TO_DATE(adb_time,"yyyymmdd")) as week_type
            ,if(WEEKDAY(TO_DATE(adb_time,"yyyymmdd"))<=3,0,WEEKDAY(TO_DATE(adb_time,"yyyymmdd"))) as week_type
    FROM    alg_prd.dwd_put_in_foundation_di
    WHERE   ds > ${last4month}
    AND     ds <= ${bizdate}
    and adb_time not in (SELECT
            date_key
 FROM alg_prd.dim_date where is_holiday=1 or other_holiday_type>1  -- 剔除节假日\ 非放假节日也得剔除。
)
)
,table2 AS 
(
    SELECT  *
            ,ROW_NUMBER() OVER (PARTITION BY store_code,capacity,week_type,time ORDER BY adb_time DESC ) AS rn_time_diff
    FROM    table1
)
,table3 AS 
(
    SELECT  adb_time
            ,store_code
            ,store_name
            ,time
            ,real_tabs_num
            ,capacity
            ,total_table
            ,busi_table_cou
            ,max_tab_num
            ,disperse_num
            ,empty_tab
            ,candidate
            ,candidate_success
            ,candidate_fail
            ,user_cancel
            ,xs_tfl
            ,daytype
            ,week_type
            ,pre_num
            ,rn1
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
                        ,ROW_NUMBER() OVER (PARTITION BY adb_time,store_code,capacity ORDER BY CAST(busi_table_cou AS INT) DESC ) AS rn1
                        ,IF(ROW_NUMBER() OVER (PARTITION BY adb_time,store_code,capacity ORDER BY CAST(busi_table_cou AS INT) DESC ) <= 2,0.8,
                           IF(ROW_NUMBER() OVER (PARTITION BY adb_time,store_code,capacity ORDER BY CAST(busi_table_cou AS INT) DESC ) <= 4,0.9,1)
                        ) AS time_decay_factor
                        ,IF(WEEKDAY(TO_DATE(adb_time,"yyyymmdd")) >= 5,0.8,IF(WEEKDAY(TO_DATE(adb_time,"yyyymmdd")) = 4,0.9,1)) AS daytype_decay_factor
                        ,CASE
                            WHEN candidate <= total_table * 0.10 AND empty_tab <= total_table * 0.15 THEN 0.06
                            WHEN candidate > total_table * 0.10 AND empty_tab <= total_table * 0.15 THEN 0.08
                            WHEN candidate <= total_table * 0.10 AND empty_tab > total_table * 0.15 THEN 0.10
                            WHEN candidate > total_table * 0.10 AND empty_tab > total_table * 0.15 THEN 0.12
                        END AS b

                FROM    table2
                WHERE   rn_time_diff <= 1
            ) 
)SELECT    
        adb_time,
        store_code,
        store_name,
        time,
        real_tabs_num,
        capacity,
        total_table,
        busi_table_cou,
        max_tab_num,
        disperse_num,
        empty_tab,
        candidate,
        candidate_success,
        candidate_fail,
        user_cancel,
        xs_tfl,
        daytype,
        pre_num,
        rn1,
        time_decay_factor,
        daytype_decay_factor,
        need_increase,
        increase_value,
        increase_value_with_factor,
        CASE WHEN capacity in ('8人以上桌','8人桌','包间') then xs_tfl
            ELSE 
                LEAST(
                CASE
                    WHEN xs_tfl < pre_num 
                        THEN xs_tfl + LEAST(0.5 * (pre_num - xs_tfl),3)           -- 情况1：xs_tfl较小，按差值比例增长
                    ELSE 
                        CAST(xs_tfl AS FLOAT) + increase_value_with_factor  -- 情况2：原逻辑（已优化 GREATEST）
                END,
                total_table                                        -- 统一取最小值
                )    
            end AS xs_tfl_recommend_new
        ,cast(b*100 as int) b
        ,cast(GREATEST(xs_tfl,pre_num) as FLOAT) as actual_tfl
        ,week_type
FROM    table3
;
--
-- select capacity from  alg_prd.dwd_put_in_learn_num_di  WHERE ds='${bizdate}' GROUP BY capacity;
-- ALTER TABLE alg_prd.dwd_put_in_learn_num_di ADD COLUMNS (week_type STRING);
-- select * from alg_prd.dwd_put_in_learn_num_di where ds='${bizdate}' and xs_tfl_recommend_new<xs_tfl and xs_tfl<=total_table;

-- select * from alg_prd.dwd_put_in_learn_num_di 
-- where ds='${bizdate}' and store_name='合肥三店'
-- and capacity='2~4人桌' and adb_time='20250525';

-- ---
-- SELECT
--   adb_time,
--   store_code,
--   store_name,
--   time,
--   real_tabs_num,
--   capacity,
--   total_table,
--   busi_table_cou,
--   max_tab_num,
--   disperse_num,
--   empty_tab,
--   candidate,
--   candidate_success,
--   candidate_fail,
--   user_cancel,
--   xs_tfl,
--   actual_tfl,
--   daytype,
--   pre_num,
--   rn1,
--   time_decay_factor,
--   daytype_decay_factor,
--   need_increase,
--   increase_value,
--   increase_value_with_factor,
--   xs_tfl_recommend_new,
--   b,
--   ds
--  FROM alg_prd.dwd_put_in_learn_num_di
--  WHERE ds = '20250414';
 --
--  ALTER TABLE alg_prd.dwd_put_in_learn_num_di
-- ADD COLUMNS (actual_tfl FLOAT);
-- drop TABLE alg_prd.dwd_put_in_learn_num_di;
-- drop table alg_prd_dev.dwd_put_in_learn_num_di;
-- CREATE TABLE IF NOT EXISTS alg_prd_dev.dwd_put_in_learn_num_di(
-- 	adb_time STRING,
-- 	 store_code STRING,
-- 	 store_name STRING,
-- 	 time STRING,
-- 	 real_tabs_num STRING,
-- 	 capacity STRING,
-- 	 total_table INT,
-- 	 busi_table_cou INT,
-- 	 max_tab_num STRING,
-- 	 disperse_num STRING,
-- 	 empty_tab INT,
-- 	 candidate INT,
-- 	 candidate_success INT,
-- 	 candidate_fail INT,
-- 	 user_cancel STRING,
-- 	 xs_tfl INT,
-- 	 daytype STRING,
-- 	 pre_num INT,
-- 	 rn1 BIGINT,
-- 	 time_decay_factor DOUBLE,
-- 	 daytype_decay_factor DOUBLE,
-- 	 need_increase BOOLEAN,
-- 	 increase_value DOUBLE,
-- 	 increase_value_with_factor DOUBLE,
-- 	 xs_tfl_recommend_new DOUBLE,
-- 	 b INT,
-- 	 actual_tfl FLOAT) 
-- PARTITIONED BY (ds STRING) 
-- STORED AS ALIORC  
-- TBLPROPERTIES ('columnar.nested.type'='true',
--          'comment'='参考门店最近投放') 
-- LIFECYCLE 300;
