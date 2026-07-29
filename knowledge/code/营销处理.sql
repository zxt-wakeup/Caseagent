select * from uat.ai_markting_auto_linshi1 where ds='20251113';


---
drop table if EXISTS uat.ai_markting_auto_linshi1_3;
CREATE table if not exists  uat.ai_markting_auto_linshi1_3 as 
with table1 as (
    select *,REPLACE(send_time,'-','') as s1  from uat.ai_markting_auto_linshi1 where ds='20251113'
)
select a.mbr_id as a1,b.mbr_id,send_time,
  strategy_name,
  channel,
  group_name,
  crowd_package_id,
  activity_id,
  coupon_id,
  store_reason
 from udi.ods_cdp_segmentations_detail_di_new a 
 left join cmdm.dim_mbr_private_basic b on a.mbr_id=b.unionid and b.ds = MAX_PT('cmdm.dim_mbr_private_basic')
 INNER JOIN table1 c on a.id=c.crowd_package_id and a.ds = c.s1
;

--
--  SELECT * from cmdm.dim_mbr_private_basic b where b.ds = MAX_PT('cmdm.dim_mbr_private_basic');
select * from uat.ai_markting_auto_linshi1_3;


---
select strategy_name,crowd_package_id,group_name,coupon_id,count(1) 
from uat.ai_markting_auto_linshi1_3 GROUP BY strategy_name,crowd_package_id,group_name,coupon_id;


----
--==============历史数据四层下钻========================
set odps.sql.hive.compatible=true;

WITH 
-- 1. 基准日期
base_date AS (
    SELECT 
        TO_DATE(MAX_PT('edw_prd.dws_mbr_pos_bill_di'), 'yyyyMMdd') AS max_bill_date,
        TO_DATE(MAX_PT('cmdm.dim_mbr_basic'), 'yyyyMMdd') AS max_mbr_date
    FROM (SELECT 1) t
),

-- 2. 全量历史消费统计
member_consume_all AS (
    SELECT
        mbr_id,
        COUNT(1) AS consume_order_num_all
    FROM edw_prd.dws_mbr_pos_bill_di
    WHERE
    	ds > 0 
    	AND ds <= MAX_PT('edw_prd.dws_mbr_pos_bill_di') 
        AND mbr_id IS NOT NULL 
        AND mbr_id != '' 
        AND mbr_id != 'None'
    GROUP BY mbr_id
),

-- 3. 近一年消费统计
member_consume_recent AS (
    SELECT
        mbr_id,
        COUNT(1) AS consume_order_num_recent,
        MAX(ds) AS last_consume_date
    FROM edw_prd.dws_mbr_pos_bill_di
    WHERE ds >= DATE_FORMAT(
            DATEADD((SELECT max_bill_date FROM base_date), -365, 'dd'), 
            'yyyyMMdd'
        )
        AND ds <= MAX_PT('edw_prd.dws_mbr_pos_bill_di')
        AND mbr_id IS NOT NULL 
        AND mbr_id != '' 
        AND mbr_id != 'None'
    GROUP BY mbr_id
),

-- 4. 计算会员最后一次消费间隔
member_interval AS (
    SELECT
        mbr_id,
        last_consume_date,
        DATEDIFF((SELECT max_bill_date FROM base_date), TO_DATE(last_consume_date, 'yyyyMMdd'), 'dd') AS days_since_last_consume,
        CASE
            WHEN DATEDIFF((SELECT max_bill_date FROM base_date), TO_DATE(last_consume_date, 'yyyyMMdd'), 'dd') <= 30 THEN '0_30天'
            WHEN DATEDIFF((SELECT max_bill_date FROM base_date), TO_DATE(last_consume_date, 'yyyyMMdd'), 'dd') <= 90 THEN '31_90天'
            WHEN DATEDIFF((SELECT max_bill_date FROM base_date), TO_DATE(last_consume_date, 'yyyyMMdd'), 'dd') <= 180 THEN '91_180天'
            WHEN DATEDIFF((SELECT max_bill_date FROM base_date), TO_DATE(last_consume_date, 'yyyyMMdd'), 'dd') <= 365 THEN '181_365天'
            ELSE '365天以上'
        END AS interval_layer
    FROM member_consume_recent
),

-- 5. 计算会员注册时间间隔
member_register_info AS (
    SELECT 
        mbr_id,
        reg_time,
        DATEDIFF((SELECT max_mbr_date FROM base_date), reg_time, 'dd') AS days_since_reg,
        CASE
            WHEN DATEDIFF((SELECT max_mbr_date FROM base_date), reg_time, 'dd') <= 30 THEN '0_30天新客'
            WHEN DATEDIFF((SELECT max_mbr_date FROM base_date), reg_time, 'dd') <= 90 THEN '31_90天次新客'
            WHEN DATEDIFF((SELECT max_mbr_date FROM base_date), reg_time, 'dd') <= 180 THEN '91_180天中期客'
            WHEN DATEDIFF((SELECT max_mbr_date FROM base_date), reg_time, 'dd') <= 365 THEN '181_365天长期客'
            WHEN DATEDIFF((SELECT max_mbr_date FROM base_date), reg_time, 'dd') <= 730 THEN '1_2年老客'
            WHEN DATEDIFF((SELECT max_mbr_date FROM base_date), reg_time, 'dd') <= 1095 THEN '2_3年老客'
            ELSE '3年以上老客'
        END AS reg_duration_layer,
        SUBSTR(reg_time, 1, 4) AS reg_year,
        CONCAT(SUBSTR(reg_time, 1, 4), 'Q', CEIL(CAST(SUBSTR(reg_time, 5, 2) AS INT)/3)) AS reg_quarter
    FROM cmdm.dim_mbr_basic
    WHERE ds = MAX_PT('cmdm.dim_mbr_basic')
        AND mbr_id IS NOT NULL 
        AND mbr_id != '' 
        AND mbr_id != 'None'
),

-- 6. 会员基础信息与消费数据关联
table1 AS (
    SELECT 
        a.mbr_id,

        -- 历史分层
        CASE
            WHEN COALESCE(mca.consume_order_num_all, 0) > 4 THEN '历史_4单以上会员'
            WHEN COALESCE(mca.consume_order_num_all, 0) >= 2 
                 AND COALESCE(mca.consume_order_num_all, 0) <= 4 THEN '历史_2-4单会员'
            WHEN COALESCE(mca.consume_order_num_all, 0) = 1 THEN '历史_1单会员'
            ELSE '历史_0单会员'
        END AS history_layer,

        -- 近一年分层
        CASE
            WHEN COALESCE(mcr.consume_order_num_recent, 0) > 4 THEN '近期_4单以上'
            WHEN COALESCE(mcr.consume_order_num_recent, 0) >= 2 
                 AND COALESCE(mcr.consume_order_num_recent, 0) <= 4 THEN '近期_2-4单'
            WHEN COALESCE(mcr.consume_order_num_recent, 0) = 1 THEN '近期_1单'
            ELSE '近期_0单'
        END AS recent_layer,

        -- 消费数据
        COALESCE(mca.consume_order_num_all, 0) AS all_orders,
        COALESCE(mcr.consume_order_num_recent, 0) AS recent_orders,

        -- 最后消费间隔
        mi.interval_layer,
        mi.days_since_last_consume,

        -- 注册信息
        mri.reg_duration_layer,
        mri.days_since_reg,
        mri.reg_year,
        mri.reg_quarter

    FROM cmdm.dim_mbr_basic AS a
    LEFT JOIN member_consume_all AS mca 
        ON a.mbr_id = mca.mbr_id
    LEFT JOIN member_consume_recent AS mcr
        ON a.mbr_id = mcr.mbr_id
    LEFT JOIN member_interval AS mi
        ON a.mbr_id = mi.mbr_id
    LEFT JOIN member_register_info AS mri
        ON a.mbr_id = mri.mbr_id
    WHERE a.ds = MAX_PT('cmdm.dim_mbr_basic')
        AND a.mbr_id IS NOT NULL 
        AND a.mbr_id != '' 
        AND a.mbr_id != 'None'
),

-- 7. 历史分层总计
history_total AS (
    SELECT 
        history_layer,
        COUNT(DISTINCT mbr_id) AS history_total_members,
        SUM(all_orders) AS history_total_orders
    FROM table1
    GROUP BY history_layer
),

-- 8. 近一年分层总计
recent_total AS (
    SELECT 
        history_layer,
        recent_layer,
        COUNT(DISTINCT mbr_id) AS recent_total_members,
        SUM(recent_orders) AS recent_total_orders
    FROM table1
    WHERE recent_layer != '近期_0单'
    GROUP BY history_layer, recent_layer
),

-- 9. 间隔分层总计
interval_total AS (
    SELECT 
        history_layer,
        recent_layer,
        interval_layer,
        COUNT(DISTINCT mbr_id) AS interval_total_members,
        SUM(recent_orders) AS interval_total_orders,
        AVG(days_since_last_consume) AS avg_interval_days
    FROM table1
    WHERE recent_layer != '近期_0单'
        AND interval_layer IS NOT NULL
    GROUP BY history_layer, recent_layer, interval_layer
),

-- 10. 有近一年消费的会员注册分层明细
with_recent_detail AS (
    SELECT 
        history_layer,
        recent_layer,
        interval_layer,
        reg_duration_layer,
        reg_year,
        reg_quarter,
        COUNT(DISTINCT mbr_id) AS reg_layer_members,
        SUM(all_orders) AS reg_layer_all_orders,
        SUM(recent_orders) AS reg_layer_recent_orders,
        AVG(days_since_reg) AS avg_reg_days
    FROM table1
    WHERE recent_layer != '近期_0单'
        AND interval_layer IS NOT NULL
        AND reg_duration_layer IS NOT NULL
    GROUP BY 
        history_layer,
        recent_layer,
        interval_layer,
        reg_duration_layer,
        reg_year,
        reg_quarter
),

-- 11. 近一年无消费的会员注册分层明细
no_recent_detail AS (
    SELECT 
        history_layer,
        '近期_0单' AS recent_layer,
        '近一年无消费' AS interval_layer,
        reg_duration_layer,
        reg_year,
        reg_quarter,
        COUNT(DISTINCT mbr_id) AS reg_layer_members,
        SUM(all_orders) AS reg_layer_all_orders,
        0 AS reg_layer_recent_orders,
        AVG(days_since_reg) AS avg_reg_days
    FROM table1
    WHERE recent_layer = '近期_0单'
        AND reg_duration_layer IS NOT NULL
    GROUP BY 
        history_layer,
        reg_duration_layer,
        reg_year,
        reg_quarter
),

-- 12. 合并所有明细
all_details AS (
    SELECT * FROM with_recent_detail
    UNION ALL
    SELECT * FROM no_recent_detail
),

-- 13. 最终关联所有分层总计
final_result AS (
    SELECT 
        -- 维度字段
        ad.history_layer AS 历史消费分层,
        ad.recent_layer AS 近一年消费情况,
        ad.interval_layer AS 最后一次消费间隔,
        ad.reg_duration_layer AS 注册时长分层,
        ad.reg_year AS 注册年份,
        ad.reg_quarter AS 注册季度,

        -- 历史分层总计
        ht.history_total_members AS 历史分层总会员数,
        ht.history_total_orders AS 历史分层完单总量,

        -- 近一年分层总计
        rt.recent_total_members AS 近一年消费会员数,
        rt.recent_total_orders AS 近一年完单量,

        -- 间隔分层总计
        it.interval_total_members AS 间隔分布会员数,
        it.interval_total_orders AS 间隔分布完单量,
        it.avg_interval_days AS 平均间隔天数,

        -- 注册分层明细
        ad.reg_layer_members AS 注册分层会员数,
        ad.reg_layer_all_orders AS 历史完单总量_注册分层,
        ad.reg_layer_recent_orders AS 近一年完单量_注册分层,
        ad.avg_reg_days AS 平均注册天数

    FROM all_details ad
    LEFT JOIN history_total ht ON ad.history_layer = ht.history_layer
    LEFT JOIN recent_total rt ON ad.history_layer = rt.history_layer 
        AND ad.recent_layer = rt.recent_layer
    LEFT JOIN interval_total it ON ad.history_layer = it.history_layer 
        AND ad.recent_layer = it.recent_layer 
        AND ad.interval_layer = it.interval_layer
)

-- 14. 最终结果
SELECT 
    历史消费分层,
    历史分层总会员数,
    历史分层完单总量,
    近一年消费情况,
    近一年消费会员数,
    近一年完单量,
    最后一次消费间隔,
    间隔分布会员数,
    间隔分布完单量,
    平均间隔天数,
    注册时长分层,
    注册年份,
    注册季度,
    注册分层会员数,
    历史完单总量_注册分层,
    近一年完单量_注册分层,
    平均注册天数
FROM final_result
ORDER BY 
    -- 历史分层排序
    CASE 历史消费分层
        WHEN '历史_4单以上会员' THEN 1
        WHEN '历史_2-4单会员' THEN 2
        WHEN '历史_1单会员' THEN 3
        WHEN '历史_0单会员' THEN 4
    END,
    -- 近一年消费排序
    CASE 近一年消费情况
        WHEN '近期_4单以上' THEN 1
        WHEN '近期_2-4单' THEN 2
        WHEN '近期_1单' THEN 3
        WHEN '近期_0单' THEN 4
    END,
    -- 间隔分层排序
    CASE 最后一次消费间隔
        WHEN '0_30天' THEN 1
        WHEN '31_90天' THEN 2
        WHEN '91_180天' THEN 3
        WHEN '181_365天' THEN 4
        WHEN '近一年无消费' THEN 5
        ELSE 6
    END,
    -- 注册时长排序
    CASE 注册时长分层
        WHEN '0_30天新客' THEN 1
        WHEN '31_90天次新客' THEN 2
        WHEN '91_180天中期客' THEN 3
        WHEN '181_365天长期客' THEN 4
        WHEN '1_2年老客' THEN 5
        WHEN '2_3年老客' THEN 6
        WHEN '3年以上老客' THEN 7
    END,
    注册年份 DESC,
    注册季度 DESC;

----
set odps.sql.hive.compatible=true;

WITH  
-- 1. 基准日期
base_date AS (
    SELECT 
        TO_DATE(MAX_PT('edw_prd.dws_mbr_pos_bill_di'), 'yyyyMMdd') AS max_bill_date,
        MAX_PT('edw_prd.dws_mbr_pos_bill_di') AS max_bill_ds,
        TO_DATE(MAX_PT('cmdm.dim_mbr_basic'), 'yyyyMMdd') AS max_mbr_date,
        MAX_PT('cmdm.dim_mbr_basic') AS max_mbr_ds
    FROM (SELECT 1) t
),

-- 2. 昨日整体消费统计
overall_stats AS (
    SELECT 
		COUNT(1)  AS total_orders_yesterday,  -- 昨日总完单量
		COUNT(DISTINCT mbr_id) AS total_members_yesterday  -- 昨日消费会员数
    FROM edw_prd.dws_mbr_pos_bill_di
	WHERE ds = (SELECT max_bill_ds FROM base_date)
		AND mbr_id IS NOT NULL 
		AND mbr_id != '' 
		AND mbr_id != 'None'
),

-- 3. 昨日新注册会员统计
new_members AS (
    SELECT 
        -- 昨日新增会员数
        COUNT(DISTINCT mbr_id) AS new_members_yesterday,

        -- 昨日新增会员完单会员数
        COUNT(DISTINCT CASE 
            WHEN EXISTS (
                SELECT 1 
                FROM edw_prd.dws_mbr_pos_bill_di d 
                WHERE d.ds = (SELECT max_bill_ds FROM base_date)
                  AND d.mbr_id = mb.mbr_id
            ) THEN mb.mbr_id 
        END) AS new_members_with_orders,

        -- 昨日新增会员完单量
        COALESCE(SUM(
            (SELECT COUNT(1) 
             FROM edw_prd.dws_mbr_pos_bill_di d 
             WHERE d.ds = (SELECT max_bill_ds FROM base_date)
               AND d.mbr_id = mb.mbr_id)
        ), 0) AS new_member_orders_yesterday
    FROM cmdm.dim_mbr_basic mb
    WHERE ds = (SELECT max_mbr_ds FROM base_date)
      AND TO_CHAR(TO_DATE(reg_time), 'yyyyMMdd') = (SELECT max_bill_ds FROM base_date)
      AND mbr_id IS NOT NULL 
      AND mbr_id != '' 
      AND mbr_id != 'None'
),

-- 4. 昨日历史消费会员（排除当日新注册用户）
yesterday_history_users AS (
    SELECT
        d.mbr_id,
        COUNT(1) AS orders_yesterday
    FROM edw_prd.dws_mbr_pos_bill_di d
    WHERE d.ds = (SELECT max_bill_ds FROM base_date)
      AND d.mbr_id IS NOT NULL 
      AND d.mbr_id != '' 
      AND d.mbr_id != 'None'
      -- 排除当日新注册用户
      AND NOT EXISTS (
          SELECT 1 
          FROM cmdm.dim_mbr_basic mb
          WHERE mb.ds = (SELECT max_mbr_ds FROM base_date)
            AND mb.mbr_id = d.mbr_id
            AND TO_CHAR(TO_DATE(mb.reg_time), 'yyyyMMdd') = (SELECT max_bill_ds FROM base_date)
      )
    GROUP BY d.mbr_id
),

-- 5. 历史用户统计
history_user_stats AS (
    SELECT 
        COUNT(DISTINCT mbr_id) AS history_members_yesterday,
        SUM(orders_yesterday) AS history_orders_yesterday
    FROM yesterday_history_users
),

-- 6. 历史用户全量消费统计
member_consume_all AS (
    SELECT
        yhu.mbr_id,
        COUNT(1) AS total_historical_orders
    FROM yesterday_history_users yhu
    LEFT JOIN edw_prd.dws_mbr_pos_bill_di d ON yhu.mbr_id = d.mbr_id
    WHERE d.ds <= (SELECT max_bill_ds FROM base_date)  -- 截至昨日的历史消费
        AND d.mbr_id IS NOT NULL 
        AND d.mbr_id != '' 
        AND d.mbr_id != 'None'
    GROUP BY yhu.mbr_id
),

-- 7. 近一年消费统计
member_consume_recent AS (
    SELECT
        yhu.mbr_id,
        COUNT(1) AS recent_year_orders,
		MAX(CASE WHEN d.ds < (SELECT max_bill_ds FROM base_date) THEN d.ds END) AS previous_consume_date,
        MAX(d.ds) AS last_consume_date
    FROM yesterday_history_users yhu
    LEFT JOIN edw_prd.dws_mbr_pos_bill_di d ON yhu.mbr_id = d.mbr_id
    WHERE d.ds >= DATE_FORMAT(
            DATEADD((SELECT max_bill_date FROM base_date), -365, 'dd'), 
            'yyyyMMdd'
        )
        AND d.ds <= (SELECT max_bill_ds FROM base_date)
        AND d.mbr_id IS NOT NULL 
        AND d.mbr_id != '' 
        AND d.mbr_id != 'None'
    GROUP BY yhu.mbr_id
),

-- 8. 计算会员最后一次消费间隔（截至昨日）
member_interval AS (
    SELECT
        mcr.mbr_id,
        mcr.last_consume_date,
		mcr.previous_consume_date,
        DATEDIFF((SELECT max_bill_date FROM base_date), TO_DATE(mcr.previous_consume_date, 'yyyyMMdd'), 'dd') AS days_since_last_consume,
        CASE
			WHEN mcr.previous_consume_date IS NULL THEN '近一年首单'
            WHEN DATEDIFF((SELECT max_bill_date FROM base_date), TO_DATE(mcr.previous_consume_date, 'yyyyMMdd'), 'dd') <= 30 THEN '0_30天'
            WHEN DATEDIFF((SELECT max_bill_date FROM base_date), TO_DATE(mcr.previous_consume_date, 'yyyyMMdd'), 'dd') <= 90 THEN '31_90天'
            WHEN DATEDIFF((SELECT max_bill_date FROM base_date), TO_DATE(mcr.previous_consume_date, 'yyyyMMdd'), 'dd') <= 180 THEN '91_180天'
            WHEN DATEDIFF((SELECT max_bill_date FROM base_date), TO_DATE(mcr.previous_consume_date, 'yyyyMMdd'), 'dd') <= 365 THEN '181_365天'
            ELSE '365天以上'
        END AS interval_layer
    FROM member_consume_recent mcr
),

-- 9. 会员注册信息
member_register_info AS (
    SELECT 
        yhu.mbr_id,
        mb.reg_time,
        DATEDIFF((SELECT max_mbr_date FROM base_date), mb.reg_time, 'dd') AS days_since_reg,
        CASE
            WHEN DATEDIFF((SELECT max_mbr_date FROM base_date), mb.reg_time, 'dd') <= 30 THEN '0_30天新客'
            WHEN DATEDIFF((SELECT max_mbr_date FROM base_date), mb.reg_time, 'dd') <= 90 THEN '31_90天次新客'
            WHEN DATEDIFF((SELECT max_mbr_date FROM base_date), mb.reg_time, 'dd') <= 180 THEN '91_180天中期客'
            WHEN DATEDIFF((SELECT max_mbr_date FROM base_date), mb.reg_time, 'dd') <= 365 THEN '181_365天长期客'
            WHEN DATEDIFF((SELECT max_mbr_date FROM base_date), mb.reg_time, 'dd') <= 730 THEN '1_2年老客'
            WHEN DATEDIFF((SELECT max_mbr_date FROM base_date), mb.reg_time, 'dd') <= 1095 THEN '2_3年老客'
            ELSE '3年以上老客'
        END AS reg_duration_layer,
        SUBSTR(mb.reg_time, 1, 4) AS reg_year,
        CONCAT(SUBSTR(mb.reg_time, 1, 4), 'Q', CEIL(CAST(SUBSTR(mb.reg_time, 6, 2) AS INT) / 3)) AS reg_quarter
    FROM yesterday_history_users yhu
    LEFT JOIN cmdm.dim_mbr_basic mb ON yhu.mbr_id = mb.mbr_id
    WHERE mb.ds = (SELECT max_mbr_ds FROM base_date)
        AND mb.mbr_id IS NOT NULL 
        AND mb.mbr_id != '' 
        AND mb.mbr_id != 'None'
),

-- 10. 合并基础数据
member_base_data AS (
    SELECT 
        yhu.mbr_id,
        yhu.orders_yesterday,
        COALESCE(mca.total_historical_orders, 0) AS total_historical_orders,
        COALESCE(mcr.recent_year_orders, 0) AS recent_year_orders,
        -- 注册信息
        mri.reg_duration_layer,
        mri.days_since_reg,
        mri.reg_year,

        mri.reg_quarter,


        mi.interval_layer,
        mi.days_since_last_consume,

        -- 历史分层
        CASE
            WHEN COALESCE(mca.total_historical_orders, 0) > 4 THEN '历史_4单以上会员'
            WHEN COALESCE(mca.total_historical_orders, 0) >= 2 
                 AND COALESCE(mca.total_historical_orders, 0) <= 4 THEN '历史_2-4单会员'
            WHEN COALESCE(mca.total_historical_orders, 0) = 1 THEN '历史_1单会员'
            ELSE '历史_0单会员'
        END AS history_layer,

        -- 近一年分层
        CASE
            WHEN COALESCE(mcr.recent_year_orders, 0) > 4 THEN '近期_4单以上'
            WHEN COALESCE(mcr.recent_year_orders, 0) >= 2 
                 AND COALESCE(mcr.recent_year_orders, 0) <= 4 THEN '近期_2-4单'
            WHEN COALESCE(mcr.recent_year_orders, 0) = 1 THEN '近期_1单'
            ELSE '近期_0单'
        END AS recent_layer

    FROM yesterday_history_users yhu
    LEFT JOIN member_consume_all mca ON yhu.mbr_id = mca.mbr_id
    LEFT JOIN member_consume_recent mcr ON yhu.mbr_id = mcr.mbr_id
    LEFT JOIN member_interval mi ON yhu.mbr_id = mi.mbr_id
    LEFT JOIN member_register_info mri ON yhu.mbr_id = mri.mbr_id
),

-- 11. 历史分层总计
history_total_with_sum AS (
    SELECT 
        history_layer,
        COUNT(DISTINCT mbr_id) AS history_layer_total_members,
        SUM(total_historical_orders) AS history_layer_total_orders,
        SUM(orders_yesterday) AS history_layer_orders_yesterday,
        SUM(COUNT(DISTINCT mbr_id)) OVER () AS total_history_members,
        SUM(SUM(orders_yesterday)) OVER () AS total_history_orders_yesterday
    FROM member_base_data
    GROUP BY history_layer
),

-- 12. 近一年分层总计
recent_total_with_sum AS (
    SELECT 
        history_layer,
        recent_layer,
        COUNT(DISTINCT mbr_id) AS recent_layer_members,
        SUM(recent_year_orders) AS recent_layer_orders,
        SUM(orders_yesterday) AS recent_layer_orders_yesterday,
        SUM(COUNT(DISTINCT mbr_id)) OVER (PARTITION BY history_layer) AS history_layer_members_total,
        SUM(SUM(orders_yesterday)) OVER (PARTITION BY history_layer) AS history_layer_orders_total
    FROM member_base_data
    WHERE recent_layer IS NOT NULL
    GROUP BY history_layer, recent_layer
),

-- 13. 间隔分层总计
interval_total_with_sum AS (
    SELECT 
        history_layer,
        recent_layer,
        interval_layer,
        COUNT(DISTINCT mbr_id) AS interval_layer_members,
        SUM(recent_year_orders) AS interval_layer_recent_orders,
        SUM(orders_yesterday) AS interval_layer_orders_yesterday,
        ROUND(AVG(days_since_last_consume),2) AS avg_interval_days,
        SUM(COUNT(DISTINCT mbr_id)) OVER (PARTITION BY history_layer, recent_layer) AS recent_layer_members_total,
        SUM(SUM(orders_yesterday)) OVER (PARTITION BY history_layer, recent_layer) AS recent_layer_orders_total
    FROM member_base_data
    WHERE interval_layer IS NOT NULL
      AND recent_layer != '近期_0单'
    GROUP BY history_layer, recent_layer, interval_layer
),

-- 14. 注册分层明细（有近一年消费）
with_recent_detail AS (
    SELECT 
        history_layer,
        recent_layer,
        interval_layer,
        reg_duration_layer,
        reg_year,
        reg_quarter,
        COUNT(DISTINCT mbr_id) AS reg_layer_members,
        SUM(total_historical_orders) AS reg_layer_total_orders,
        SUM(recent_year_orders) AS reg_layer_recent_orders,
        SUM(orders_yesterday) AS reg_layer_orders_yesterday,
        AVG(days_since_reg) AS avg_reg_days
    FROM member_base_data
    WHERE recent_layer != '近期_0单'
      AND interval_layer IS NOT NULL
      AND reg_duration_layer IS NOT NULL
    GROUP BY 
        history_layer,
        recent_layer,
        interval_layer,
        reg_duration_layer,
        reg_year,
        reg_quarter
),

-- 15. 注册分层明细（无近一年消费）
no_recent_detail AS (
    SELECT 
        history_layer,
        '近期_0单' AS recent_layer,
        '近一年无消费' AS interval_layer,
        reg_duration_layer,
        reg_year,
        reg_quarter,
        COUNT(DISTINCT mbr_id) AS reg_layer_members,
        SUM(total_historical_orders) AS reg_layer_total_orders,
        0 AS reg_layer_recent_orders,
        SUM(orders_yesterday) AS reg_layer_orders_yesterday,
        ROUND(AVG(days_since_reg), 2) AS avg_reg_days
    FROM member_base_data
    WHERE (recent_layer = '近期_0单' OR recent_layer IS NULL)
      AND reg_duration_layer IS NOT NULL
    GROUP BY 
        history_layer,
        reg_duration_layer,
        reg_year,
        reg_quarter
),

-- 16. 合并所有明细
all_details AS (
    SELECT * FROM with_recent_detail
    UNION ALL
    SELECT * FROM no_recent_detail
),

-- 17. 最终关联所有分层总计
final_result AS (
    SELECT 
        -- 维度字段
        ad.history_layer,
        ad.recent_layer,
        ad.interval_layer,
        ad.reg_duration_layer,
        ad.reg_year,
        ad.reg_quarter,

        -- 历史分层总计
        ht.history_layer_total_members,
        ht.history_layer_total_orders,
        ht.history_layer_orders_yesterday,
        -- 历史分层百分比
        ROUND(ht.history_layer_total_members * 100.0 / ht.total_history_members, 2) AS history_layer_members_pct,
        ROUND(ht.history_layer_orders_yesterday * 100.0 / ht.total_history_orders_yesterday, 2) AS history_layer_orders_pct,

        -- 近一年分层总计
        rt.recent_layer_members,
        rt.recent_layer_orders,
        rt.recent_layer_orders_yesterday,
        -- 近一年分层百分比
        ROUND(rt.recent_layer_members * 100.0 / rt.history_layer_members_total, 2) AS recent_layer_members_pct,
        ROUND(rt.recent_layer_orders_yesterday * 100.0 / rt.history_layer_orders_total, 2) AS recent_layer_orders_pct,

        -- 间隔分层总计
        it.interval_layer_members,
        it.interval_layer_recent_orders,
        it.interval_layer_orders_yesterday,
        it.avg_interval_days,
        -- 间隔分层百分比
        ROUND(it.interval_layer_members * 100.0 / it.recent_layer_members_total, 2) AS interval_layer_members_pct,
        ROUND(it.interval_layer_orders_yesterday * 100.0 / it.recent_layer_orders_total, 2) AS interval_layer_orders_pct,

        -- 注册分层明细
        ad.reg_layer_members,
        ad.reg_layer_total_orders,
        ad.reg_layer_recent_orders,
        ad.reg_layer_orders_yesterday,
        ad.avg_reg_days

    FROM all_details ad
    LEFT JOIN history_total_with_sum ht ON ad.history_layer = ht.history_layer
    LEFT JOIN recent_total_with_sum rt ON ad.history_layer = rt.history_layer 
        AND ad.recent_layer = rt.recent_layer
    LEFT JOIN interval_total_with_sum it ON ad.history_layer = it.history_layer 
        AND ad.recent_layer = it.recent_layer 
        AND ad.interval_layer = it.interval_layer
),

-- 18. 计算注册分层百分比
final_result_with_reg_pct AS (
    SELECT 
        *,
        -- 注册分层百分比（基于间隔分层）
        ROUND(reg_layer_members * 100.0 / 
              FIRST_VALUE(interval_layer_members) OVER (
                  PARTITION BY history_layer, recent_layer, interval_layer 
                  ORDER BY history_layer, recent_layer, interval_layer
              ), 2) AS reg_layer_members_pct,
        ROUND(reg_layer_orders_yesterday * 100.0 / 
              FIRST_VALUE(interval_layer_orders_yesterday) OVER (
                  PARTITION BY history_layer, recent_layer, interval_layer 
                  ORDER BY history_layer, recent_layer, interval_layer
              ), 2) AS reg_layer_orders_pct
    FROM final_result
)

-- 19. 输出最终结果
SELECT 
    -- 日期
    (SELECT max_bill_ds FROM base_date) AS 统计日期,

    -- 汇总统计
    (SELECT total_orders_yesterday FROM overall_stats) AS 昨日总完单量,
    (SELECT total_members_yesterday FROM overall_stats) AS 昨日总消费会员数,
    (SELECT new_members_yesterday FROM new_members) AS 昨日新增用户数,
    (SELECT new_member_orders_yesterday FROM new_members) AS 昨日新增用户完单量,
    (SELECT new_members_with_orders FROM new_members) AS 昨日新增用户完单会员数,
    (SELECT history_members_yesterday FROM history_user_stats) AS 昨日历史消费会员数,
    (SELECT history_orders_yesterday FROM history_user_stats) AS 昨日历史用户完单量,

    -- 分层分析详细指标
    fr.history_layer AS 历史分层,
    fr.history_layer_total_members AS 历史分层总会员数,
    fr.history_layer_members_pct AS 历史分层会员占比,
    fr.history_layer_orders_yesterday AS 历史分层昨日完单量,
    fr.history_layer_orders_pct AS 历史分层订单占比,

    fr.recent_layer AS 近一年分层,
    fr.recent_layer_members AS 近一年分层会员数,
    fr.recent_layer_members_pct AS 近一年分层会员占比,
    fr.recent_layer_orders_yesterday AS 近一年分层昨日完单量,
    fr.recent_layer_orders_pct AS 近一年分层订单占比,

    fr.interval_layer AS 最后一次消费间隔,
    fr.interval_layer_members AS 间隔分层会员数,
    fr.interval_layer_members_pct AS 间隔分层会员占比,
    fr.interval_layer_orders_yesterday AS 间隔分层昨日完单量,
    fr.interval_layer_orders_pct AS 间隔分层订单占比,
    fr.avg_interval_days AS 平均间隔天数,

    fr.reg_duration_layer AS 注册时长分层,
    fr.reg_year AS 注册年份,
    fr.reg_quarter AS 注册季度,
    fr.reg_layer_members AS 注册分层会员数,
    fr.reg_layer_members_pct AS 注册分层会员占比,
    fr.reg_layer_orders_yesterday AS 注册分层对应昨日完单量,
    fr.reg_layer_orders_pct AS 注册分层订单占比,
    fr.reg_layer_total_orders AS 注册分层对应会员历史完单总量,
    fr.reg_layer_recent_orders AS 注册分层对应会员近一年完单量,
    fr.avg_reg_days AS 平均注册天数

FROM final_result_with_reg_pct fr

-- 排序规则
ORDER BY 
    CASE fr.history_layer
        WHEN '历史_4单以上会员' THEN 1
        WHEN '历史_2-4单会员' THEN 2
        WHEN '历史_1单会员' THEN 3
        WHEN '历史_0单会员' THEN 4
        ELSE 5
    END,
    CASE fr.recent_layer
        WHEN '近期_4单以上' THEN 1
        WHEN '近期_2-4单' THEN 2
        WHEN '近期_1单' THEN 3
        WHEN '近期_0单' THEN 4
        ELSE 5
    END,
    CASE fr.interval_layer
        WHEN '0_30天' THEN 1
        WHEN '31_90天' THEN 2
        WHEN '91_180天' THEN 3
        WHEN '181_365天' THEN 4
        WHEN '近一年无消费' THEN 5
        ELSE 6
    END,
    CASE fr.reg_duration_layer
        WHEN '0_30天新客' THEN 1
        WHEN '31_90天次新客' THEN 2
        WHEN '91_180天中期客' THEN 3
        WHEN '181_365天长期客' THEN 4
        WHEN '1_2年老客' THEN 5
        WHEN '2_3年老客' THEN 6
        WHEN '3年以上老客' THEN 7
        ELSE 8
    END,
    fr.reg_year DESC,
    fr.reg_quarter DESC; 



----
SELECT  IF(cnt > 4,'4+',cnt) AS cnt
        ,COUNT(1)
FROM    (
            SELECT  mbr_id
                    ,COUNT(1) AS cnt
            FROM    edw_prd.dws_mbr_pos_bill_di a
            WHERE   ds >= '20250113'
            AND     busi_table_cou != 0
            AND     
EXISTS(
                        SELECT  1
                        FROM    cmdm.dim_mbr_basic b
                        WHERE   ds = 20260112
                        AND     a.mbr_id = b.mbr_id
                        AND     is_stu IS NULL
                        AND     is_emp IS NULL
                        AND     is_hkh = 0 and mbr_status_code=0 and mbr_id is not null 
                    )
and not  EXISTS (SELECT 1
        FROM cmdm.dim_mbr_private_basic c
        WHERE ds = 20260112 and a.mbr_id = c.mbr_id) 
            GROUP BY mbr_id
        ) 
GROUP BY IF(cnt > 4,'4+',cnt)
;


--
SELECT  COUNT(DISTINCT mbr_id) AS cnt
            FROM    edw_prd.dws_mbr_pos_bill_di a
            WHERE   ds >= '20250113'
            AND     busi_table_cou != 0
            AND     
EXISTS(
                        SELECT  1
                        FROM    cmdm.dim_mbr_basic b
                        WHERE   ds = 20260112
                        AND     a.mbr_id = b.mbr_id
                        AND     is_stu IS NULL
                        AND     is_emp IS NULL
                        AND     is_hkh = 0 and mbr_status_code=0 and mbr_id is not null 
                    )
                    and 
not EXISTS (SELECT 1
        FROM cmdm.dim_mbr_private_basic c
        WHERE ds = 20260112 and a.mbr_id = c.mbr_id);

---
SELECT  *
            FROM    edw_prd.dws_mbr_pos_bill_di a
            WHERE   ds = '20250113'
            AND     busi_table_cou != 0 limit 1000;
---

set odps.sql.hive.compatible=true;
select *
FROM cmdm.dim_mbr_basic a  -- 会员基础表，替换为你的实际表名
    WHERE
		ds = '20251130'
        AND mbr_id IS NOT NULL 
        AND mbr_id != '' 
        AND mbr_id != 'None'  -- 过滤有效会员;
        AND TO_DATE(reg_time) <= TO_DATE('20251130', 'yyyyMMdd')
        and not exists
        (select 1 
FROM cmdm.dim_mbr_basic  b 
    WHERE
		b.ds = '20251207'
        AND b.mbr_id IS NOT NULL 
        AND b.mbr_id != '' 
        AND b.mbr_id != 'None'  -- 过滤有效会员
        AND TO_DATE(b.reg_time) <= TO_DATE('20251130', 'yyyyMMdd')
        and a.mbr_id = b.mbr_id)
        ;


---
select *
FROM cmdm.dim_mbr_basic  -- 会员基础表，替换为你的实际表名
    WHERE
		ds = '20251207'
        AND mbr_id = 'n-79090141';





----
with st AS (
    SELECT pos_store_id,store_code,store_old_code
    FROM argo_2.ads_algo_gyl_base_organization_day_df
    where ds = max_pt('argo_2.ads_algo_gyl_base_organization_day_df')
)
select COALESCE(t2.pos_store_id,t3.pos_store_id) as pos_store_id
        ,COALESCE(t2.store_code,t3.store_code) AS store_code
        ,ds
        ,sum(forecast_qty) as forecast_qty
    from (
        SELECT store_code,ds,SUM(forecast_qty) AS forecast_qty
        FROM alg_prd.ads_forecast_table_evaluation_all_di 
        WHERE ds >= '${today}'
            AND ds <= '${today+7}'
            AND calc_date_t = 0
            AND model_name = 'final'
        GROUP BY store_code,ds
        union 
        select store_code,forecast_date as ds,SUM(forecast_qty) AS forecast_qty
        from argo_2.dwd_algo_table_forecast_day_di
        where ds = max_pt('argo_2.dwd_algo_table_forecast_day_di')
            and forecast_date >= '${today}'
            and forecast_date <= '${today+7}'
        group by store_code,forecast_date
    ) t1
    left join st t2
    on t1.store_code = t2.store_code
    left join st t3
    on t1.store_code = t3.store_old_code
    where COALESCE(t2.pos_store_id,t3.pos_store_id) = '4999FD4A04C64452000163E32A492018'
    group by COALESCE(t2.pos_store_id,t3.pos_store_id),
        COALESCE(t2.store_code,t3.store_code),
        ds;
--
with st AS (
    SELECT pos_store_id,store_code,store_old_code
    FROM argo_2.ads_algo_gyl_base_organization_day_df
    where ds =2026011517
)
select COALESCE(t2.pos_store_id,t3.pos_store_id) as pos_store_id
        -- ,COALESCE(t2.store_code,t3.store_code) AS store_code
        ,t1.store_code as t1cide
        ,t2.store_code
        ,t3.store_old_code
        ,ds,
        forecast_qty
    from (
        SELECT store_code,ds,SUM(forecast_qty) AS forecast_qty
        FROM alg_prd.ads_forecast_table_evaluation_all_di 
        WHERE ds >= '${today}'
            AND ds <= '${today+7}'
            AND calc_date_t = 0
            AND model_name = 'final'
        GROUP BY store_code,ds
        union 
        select store_code,forecast_date as ds,SUM(forecast_qty) AS forecast_qty
        from argo_2.dwd_algo_table_forecast_day_di
        where ds = max_pt('argo_2.dwd_algo_table_forecast_day_di')
            and forecast_date >= '${today}'
            and forecast_date <= '${today+7}'
        group by store_code,forecast_date
    ) t1
    left join st t2
    on t1.store_code = t2.store_code
    left join st t3
    on t1.store_code = t3.store_old_code
    where COALESCE(t2.pos_store_id,t3.pos_store_id) = '4999FD4A04C64452000163E32A492018';
--
    SELECT store_code,ds,SUM(forecast_qty) AS forecast_qty
FROM alg_prd.ads_forecast_table_evaluation_all_di 
WHERE ds >= '${today}'
    AND ds <= '${today+7}'
    AND calc_date_t = 0
    AND model_name = 'final'
    and store_code in ('138031','119959')
GROUP BY store_code,ds;