set odps.sql.hive.compatible=true;
-- drop table if EXISTS hzy_ai_phone_mbr0109;
CREATE TABLE IF NOT EXISTS hzy_ai_phone_mbr0109 as 
WITH  last_expense_time as (
SELECT mbr_id,max(bill_time) as last_expense_time,COUNT(1) as history_order_num,SUM(account_money) as history_total_cost,avg(account_money) as avg_acc_money,
    datediff(from_unixtime(unix_timestamp('${today}', 'yyyyMMdd')),from_unixtime(unix_timestamp(max(bill_time), 'yyyy-MM-dd HH:mm:ss'))) as df_last_expense_time,
    datediff(from_unixtime(unix_timestamp(max(bill_time), 'yyyy-MM-dd HH:mm:ss')),
        from_unixtime(unix_timestamp(min(bill_time), 'yyyy-MM-dd HH:mm:ss'))) as df_time_range
 from (
 SELECT * from edw_prd.dws_mbr_pos_bill_di a where a.ds >0  AND account_money > 0) GROUP BY mbr_id)
 ,
 table2 AS (
     select * from (
     SELECT mbr_id,bill_time,ROW_NUMBER() OVER (PARTITION BY mbr_id ORDER BY bill_time DESC) AS rn,mbr_level_name from edw_prd.dws_mbr_pos_bill_di 
where account_money > 0 and ds >0 and mbr_id is not null) 
where rn=1
 )
 select a.*,c.decrypt_mobile,b.mbr_level_name
 from last_expense_time a 
 left JOIN (SELECT   ds
            ,mbr_id
        ,reg_time --注册时间
        ,mbr_mobile --注册渠道(参考枚举值)
        ,encrypt_decrypt(mbr_mobile,'decrypt') AS  decrypt_mobile-- 解密
FROM    cmdm.dim_mbr_basic --会员基础信息表
WHERE   ds = MAX_PT('cmdm.dim_mbr_basic')
AND     mbr_country = 'CN' and 
is_stu IS NULL 
AND is_emp IS NULL 
AND is_hkh = 0
and mbr_status_code=0) c
on a.mbr_id = c.mbr_id
LEFT JOIN table2 b
on a.mbr_id = b.mbr_id
where c.decrypt_mobile is not NULL and c.mbr_id is not NULL and NOT EXISTS (select 1 from(SELECT
        member_id
            FROM    udi.src_crm_black_record_df  a
            WHERE   ds = ${bizdate}
            and replace(substr(gmt_create,1,10),'-','')>=TO_CHAR(DATEADD(TO_DATE('${bizdate}',"yyyymmdd"),-30,'dd'),"yyyymmdd")
            and (code like '%fr%')
        group by member_id) d where c.mbr_id =d.member_id ) ;

--

select mbr_level_name,
        -- 统计距今2-3年未出单的用户数量
        sum(if(df_last_expense_time > 2 * 365 and df_last_expense_time <= 3 * 365, 1, 0)) as last_2_to_3_years,

        -- 统计距今3-4年未出单的用户数量
        sum(if(df_last_expense_time > 3 * 365 and df_last_expense_time <= 4 * 365, 1, 0)) as last_3_to_4_years,

        -- 统计距今4-5年未出单的用户数量
        sum(if(df_last_expense_time > 4 * 365 and df_last_expense_time <= 5 * 365, 1, 0)) as last_4_to_5_years,

        -- 统计5年以上未出单的用户数量
        sum(if(df_last_expense_time > 5 * 365, 1, 0)) as more_than_5_years
 from(
select *,
    case 
        when history_order_num <= 5 then '累计5单以内'
        when history_order_num > 5 and history_order_num <= 10 then '累计5-10单'
        when history_order_num > 10 and history_order_num <= 20 then '累计10-20单'
        when history_order_num > 20 and history_order_num <= 50 then '累计20-50单'
        when history_order_num > 50 then '累计50单以上'
    end as cumulative_orders,
    case 
        when Th <= 30 then '最后一单前平均出单周期在30天内'
        when Th > 30 and Th <= 90 then '最后一单前平均出单周期在30-90天内'
        when Th > 90 and Th <= 180 then '最后一单前平均出单周期在90-180天内'
        when Th > 180 then '最后一单前平均出单周期在180天以上'
    end as avg_order_period,
    case 
        when avg_acc_money <= 200 then '平均出单金额200以内'
        when avg_acc_money > 200 and avg_acc_money <= 300 then '平均出单金额200-300元'
        when avg_acc_money > 300 and avg_acc_money <= 400 then '平均出单金额300-400元'
        when avg_acc_money > 400 then '平均出单金额400以上'
    end as avg_order_amount
from(
SELECT *, if(history_order_num=1,9999,round(df_time_range/history_order_num,2)) as Th        
         from hzy_ai_phone_mbr0109 where df_last_expense_time>=2*365)) GROUP BY mbr_level_name;