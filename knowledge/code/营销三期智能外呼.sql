-- 从近730天没有出单且有手机号码的用户里边
-- 按照历史完单量和总收入排序，取头部2千用户（随机55实验和对照）；
-- 从完单量1单的里边按照最后一次消费时间排序取头部的2千用户（随机55实验和对照）；
-- 剩下的用户里边随机取3千人实验，3千对照组；


set odps.sql.hive.compatible=true;
drop table if EXISTS hzy_ai_phone_mbr1120;
CREATE TABLE IF NOT EXISTS hzy_ai_phone_mbr1120 as 
WITH  last_expense_time as (
SELECT mbr_id,max(bill_time) as last_expense_time,COUNT(1) as history_order_num,SUM(account_money) as history_total_cost,
    datediff(from_unixtime(unix_timestamp('${today}', 'yyyyMMdd')),from_unixtime(unix_timestamp(max(bill_time), 'yyyy-MM-dd HH:mm:ss'))) as df_last_expense_time
 from (
 SELECT * from edw_prd.dws_mbr_pos_bill_di a where a.ds >0  AND account_money > 0) GROUP BY mbr_id)
 select a.*,c.decrypt_mobile from last_expense_time a 
 left JOIN (SELECT   ds
            ,mbr_id
        ,reg_time --注册时间
        ,mbr_mobile --注册渠道(参考枚举值)
        ,encrypt_decrypt(mbr_mobile,'decrypt') AS  decrypt_mobile-- 解密
        ,mbr_level_name
FROM    cmdm.dim_mbr_basic --会员基础信息表
WHERE   ds = MAX_PT('cmdm.dim_mbr_basic')
AND     mbr_country = 'CN' and 
is_stu IS NULL 
AND is_emp IS NULL 
AND is_hkh = 0
and mbr_status_code=0) c
on a.mbr_id = c.mbr_id
where c.decrypt_mobile is not NULL and c.mbr_id is not NULL and NOT EXISTS (select 1 from(SELECT
        member_id
            FROM    udi.src_crm_black_record_df  a
            WHERE   ds = ${bizdate}
            and replace(substr(gmt_create,1,10),'-','')>=TO_CHAR(DATEADD(TO_DATE('${bizdate}',"yyyymmdd"),-30,'dd'),"yyyymmdd")
            and (code like '%fr%')
        group by member_id) d where c.mbr_id =d.member_id ) ;


select AVG(history_order_num),STDDEV(history_order_num) from hzy_ai_phone_mbr1120;
SELECT COUNT(1) from hzy_ai_phone_mbr1120;

-- 首先限制 用户为730以上未出单
-- 按照历史完单量和总收入排序，取头部2千用户（随机55实验和对照）
drop TABLE if EXISTS hzy_ai_phone_mbr1120_e1;
CREATE TABLE IF NOT EXISTS hzy_ai_phone_mbr1120_e1 as 
WITH high_value_users AS (
  SELECT
    mbr_id,
    last_expense_time,
    history_order_num,
    history_total_cost,
    df_last_expense_time,
    1 as type,
    RAND() AS group
  FROM
    hzy_ai_phone_mbr1120
  WHERE
    df_last_expense_time > 730
    and history_order_num<=50
  ORDER BY
    history_order_num DESC,
    history_total_cost DESC
  LIMIT 2000
),
ranked_users AS (
  SELECT
    *,
    ROW_NUMBER() OVER (ORDER BY history_order_num DESC, history_total_cost DESC) AS rank
  FROM
    high_value_users
),
ranked_users_h as(
SELECT
  mbr_id,
  last_expense_time,
  history_order_num,
  history_total_cost,
  df_last_expense_time,
  type,
  CASE
    WHEN rank <= 1000 THEN 1
    ELSE 2
  END AS group
FROM
  ranked_users),

-- 从完单量1单的里边按照最后一次消费时间排序取头部的2千用户（随机55实验和对照）
single_order_users AS (
  SELECT
    mbr_id,
    last_expense_time,
    history_order_num,
    history_total_cost,
    df_last_expense_time,
    2 as type,
    if(RAND()>0.5,1,0) AS group
  FROM
    hzy_ai_phone_mbr1120
  WHERE
    df_last_expense_time > 730
    AND history_order_num = 1
  ORDER BY
    last_expense_time DESC
  LIMIT 2000
),
ranked_users_s AS (
  SELECT
    *,
    ROW_NUMBER() OVER (ORDER BY history_order_num DESC, history_total_cost DESC) AS rank
  FROM
    single_order_users
),
ranked_users_ss as(
SELECT
  mbr_id,
  last_expense_time,
  history_order_num,
  history_total_cost,
  df_last_expense_time,
  type,
  CASE
    WHEN rank <= 1000 THEN 1
    ELSE 2
  END AS group
FROM
  ranked_users_s),

-- 剩下的用户里边随机取3千人实验，3千对照组
remaining_users AS (
  SELECT
    mbr_id,
    last_expense_time,
    history_order_num,
    history_total_cost,
    df_last_expense_time
  FROM
    hzy_ai_phone_mbr1120
  WHERE
    df_last_expense_time > 730
    and history_order_num<=50
    AND NOT EXISTS (
      SELECT 1
      FROM high_value_users
      WHERE hzy_ai_phone_mbr1120.mbr_id = high_value_users.mbr_id
    )
    AND NOT EXISTS (
      SELECT 1
      FROM single_order_users
      WHERE hzy_ai_phone_mbr1120.mbr_id = single_order_users.mbr_id
    )
),
-- 随机分配实验和对照组
randomized_users AS (
  SELECT
    mbr_id,
    last_expense_time,
    history_order_num,
    history_total_cost,
    df_last_expense_time,
    3 AS TYPE,
    rand() AS group
  FROM
    remaining_users
  LIMIT 6000
),
ranked_users_re AS (
  SELECT
    *,
    ROW_NUMBER() OVER (ORDER BY history_order_num DESC, history_total_cost DESC) AS rank
  FROM
    randomized_users
),
ranked_users_rere as(
SELECT
  mbr_id,
  last_expense_time,
  history_order_num,
  history_total_cost,
  df_last_expense_time,
  type,
  CASE
    WHEN rank <=3000 THEN 1
    ELSE 2
  END AS group
FROM
  ranked_users_re)

-- 最终选择实验组和对照组
SELECT
 * FROM 
(select * from ranked_users_h
UNION 
select * from ranked_users_ss
UNION 
select * from ranked_users_rere)
ORDER BY
  group,
  mbr_id;
--- 10000 10000

SELECT type,group,type_group,COUNT(1) FROM (
SELECT a.*,CASE WHEN type=1 and group=1 THEN 1
        when TYPE= 1 and group=2 then 2
        when type=2 and group = 1 THEN 3
        WHEN TYPE=2 AND GROUP = 2 THEN 4
        WHEN TYPE=3 AND GROUP = 1 THEN 5
        WHEN TYPE=3 AND GROUP = 2 THEN 6
        END AS TYPE_GROUP
 FROM hzy_ai_phone_mbr1120_e1 a) GROUP BY type_group,TYPE,GROUP;


-- SELECT COUNT(1) FROM hzy_ai_phone_mbr1120_e1;
-- SELECT COUNT(DISTINCT mbr_id) FROM hzy_ai_phone_mbr1120_e1;
-- SELECT * FROM hzy_ai_phone_mbr1120_e1;
-- SELECT type,group,COUNT(1) FROM hzy_ai_phone_mbr1120_e1 GROUP BY TYPE,GROUP;
----

-- INSERT INTO table volce_cdp.ads_algo_mbr_coupon_type_p3_qw_coupon PARTITION (ds='${bizdate}')
-- SELECT  mbr_id
--         ,type_group
--         ,'三期-智能外呼'
-- FROM    (SELECT a.*,CASE WHEN type=1 and group=1 THEN 1
--         when TYPE= 1 and group=2 then 2
--         when type=2 and group = 1 THEN 3
--         WHEN TYPE=2 AND GROUP = 2 THEN 4
--         WHEN TYPE=3 AND GROUP = 1 THEN 5
--         WHEN TYPE=3 AND GROUP = 2 THEN 6
--         END AS TYPE_GROUP
--  FROM hzy_ai_phone_mbr1120_e1 a);

---
select describe,mbr_type,COUNT(1) from volce_cdp.ads_algo_mbr_coupon_type_p3_qw_coupon 
where ds = MAX_PT('volce_cdp.ads_algo_mbr_coupon_type_p3_qw_coupon') GROUP BY describe,mbr_type;
---- 
-- INSERT OVERWRITE TABLE volce_cdp.ads_algo_mbr_coupon_type_p3_new_dish_coupon_df PARTITION (ds = '${bizdate}')
-- SELECT * from(
-- SELECT  mbr_id,type,if(group=1,1,0)
-- FROM    hzy_ai_phone_mbr1120_e1);

---

--  SELECT    pos_id,
--   store_code,
--   store_name,
--   open_time,
--   bill_time,
--   clear_time,
--   mbr_id,
--   mbr_level_name,
--   person_cou,
--   account_money,
--   reduce_money
-- from edw_prd.dws_mbr_pos_bill_di a where a.ds >0  AND account_money > 0 and mbr_id='0100000058637967' limit 1000;
-- SELECT a.*,b.is_stu,b.is_emp,b.is_hkh,if(c.member_id is null,0,1) 是否封禁用户
-- from hzy_ai_phone_mbr1120_e1 a  left JOIN (SELECT   ds
--             ,mbr_id
--         ,reg_time --注册时间
--         ,mbr_mobile --注册渠道(参考枚举值)
--         ,encrypt_decrypt(mbr_mobile,'decrypt') AS  decrypt_mobile-- 解密
--         ,mbr_level_name
--         ,is_stu
--         ,is_emp
--         ,is_hkh
-- FROM    cmdm.dim_mbr_basic --会员基础信息表
-- WHERE   ds = MAX_PT('cmdm.dim_mbr_basic')
-- AND     mbr_country = 'CN' and 
-- is_stu IS NULL 
-- AND is_emp IS NULL 
-- AND is_hkh = 0) b
-- on a.mbr_id = b.mbr_id
-- left JOIN (SELECT
--         member_id
--             FROM    udi.src_crm_black_record_df  a
--             WHERE   ds = ${bizdate}
--             and replace(substr(gmt_create,1,10),'-','')>=TO_CHAR(DATEADD(TO_DATE('${bizdate}',"yyyymmdd"),-30,'dd'),"yyyymmdd")
--             and (code like '%fr%')
--         group by member_id) c on a.mbr_id=c.member_id;