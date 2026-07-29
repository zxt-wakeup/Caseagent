set odps.sql.hive.compatible=true;
drop TABLE if exists hzy_toufang_ana_linshi1217a;
create table hzy_toufang_ana_linshi1217a as
with ftl AS (SELECT st.store_code,st.store_name,st.real_tabs_num,bill.ds
        ,COUNT(1)/COUNT(DISTINCT bill.ds )/st.real_tabs_num AS ftl,count(1) AS total_num -- 天翻台率
    FROM edw_prd.dwd_trd_pos_bill_di AS bill
    JOIN cmdm.dim_pub_store_basic AS st
    ON bill.store_code = st.store_code
    AND st.ds = MAX_PT('cmdm.dim_pub_store_basic')
    WHERE bill.ds >= '20241025'
    AND bill.pay_status = 2  
    AND bill.sales_mode = 1
    AND bill.person_cou > 0
    AND st.store_type = '大陆'
    and bill_origin_money>0
    and HOUR(bill_time) IN (11,12,13,18,19,20)
    and HOUR(open_time) IN (11,12,13,18,19,20)
    --AND store_name = '天津六店'
    GROUP BY bill.ds,st.store_code,st.store_name,st.real_tabs_num)，
dc_ftl as (
    select 
    store_name,ds,sum(pre_store_num)/avg(real_tabs_num) as dc_ftl,sum(disperse_num)/AVG(real_tabs_num) as walker_ftl,sum(xs_tfl) as total_real_tfl,
    sum(candidate) as total_cana,
    sum(if(empty_tab>0 and candidate>0,1,0)) as 空桌候补量,
    sum(if(empty_tab>0 and candidate>0,1,0))/COUNT(1) as 空桌候补率,
    sum(empty_tab) as empty_tab

    from alg_prd.dwd_put_in_foundation_di 
    where ds>='20241025'
    and time in (11,12,13,18,19,20)
    GROUP BY store_name,ds
),
tfl_recommend as (
    SELECT ds,store_name,time,capacity,xs_tfl_recommend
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
))
,
base_data as (
    select 
    a.store_name,a.ds,a.busi_table_cou,a.time,a.capacity,a.pre_store_num/a.real_tabs_num as dc_ftl,a.xs_tfl,a.empty_tab,tfl_recommend.xs_tfl_recommend,
    candidate,candidate_success,candidate_fail,pre_num,ftl,busi_table_rate,if(a.capacity in ('6人桌','包间','8人桌'),'大桌','小桌') as 大小桌,
    IF(WEEKDAY(TO_DATE(a.ds,'yyyymmdd')) >= 5 AND WEEKDAY(TO_DATE(a.ds,'yyyymmdd')) <= 6,'周末',if(WEEKDAY(TO_DATE(a.ds,'yyyymmdd')) =4,'周五','工作日')) as 日期类型,
    if(a.time in ('11','12','13','17','18','19'),'高峰时段','低峰时段') as 高低峰时段,
    a.xs_tfl - tfl_recommend.xs_tfl_recommend as tfl_diff,
    if(a.xs_tfl - tfl_recommend.xs_tfl_recommend<=-2,'投放减量','其它') as tfl_status,
    CASE 
        when a.empty_tab>0 and (a.candidate>0 or a.pre_num + a.candidate_fail>xs_tfl) then '门店减量不合理'
        when a.empty_tab>0 and a.candidate = 0 then '门店减量合理'
        when a.empty_tab<=0 and candidate_success>0 then '门店减量不合理'
        when a.empty_tab<=0 and candidate_fail>0 then '门店减量合理'
        else '门店减量合理'
        end as judge_store_status,
    CASE 
        when a.empty_tab>0 and (a.candidate>0 or a.pre_num + a.candidate_fail>xs_tfl) then '算法合理'
        when a.empty_tab>0 and a.candidate = 0 then '算法合理'
        when a.empty_tab<=0 and candidate_success>0 then '算法合理'
        when a.empty_tab<=0 and candidate_fail>0 then '算法不合理'
        else '算法合理'
        end as judge_alg_status,

    CASE 
        when a.empty_tab>0 and (a.candidate>0 or a.pre_num + a.candidate_fail>xs_tfl) then '有空桌且线上有需求未被满足'
        when a.empty_tab>0 and a.candidate = 0 then '有空桌且线上没有额外需求'
        when a.empty_tab<=0 and (a.candidate>0 or a.pre_num + a.candidate_fail>xs_tfl) then '无空桌且线上有需求未被满足'
        else '无空桌且线上没有额外需求'
        end as judge_status,
    CASE 
        when a.empty_tab>0 and (a.candidate>0 or a.pre_num + a.candidate_fail>xs_tfl) then '门店减量不合理-算法投放合理'
        when a.empty_tab>0 and a.candidate = 0 then '门店减量合理-算法投放合理'
        when a.empty_tab<=0 and (a.candidate>0 or a.pre_num + a.candidate_fail>xs_tfl) then '暂无法判定'
        else '门店减量合理-算法投放合理'
        end as judge_status1
    from alg_prd.dwd_put_in_foundation_di a
    left JOIN tfl_recommend on tfl_recommend.ds = a.ds 
        and tfl_recommend.store_name = a.store_name 
        and tfl_recommend.time = a.time 
        and tfl_recommend.capacity = a.capacity
    where a.ds>='${s_time}' and a.ds<='${e_time}' and a.store_name in ('北京八十九店')
    -- where a.ds>='${s_time}' and a.ds<='${e_time}' and a.store_name in ('北京六十一店','北京三十九店','北京三十二店','北京六十九店','北京十六店')
)
select * from base_data;


--
select * from  hzy_toufang_ana_linshi1217a
where tfl_status='投放减量' and judge_status1='门店减量不合理-算法投放合理';


---
SELECT 日期类型,大小桌,高低峰时段,sum(if(tfl_status='投放减量',0,1)) as 采纳的量,sum(if(tfl_status='投放减量',1,0)) as 不采纳的量,
    sum(if(tfl_status='投放减量',if(judge_store_status='门店减量合理',1,0),0)) as 不采纳的合理量,
    sum(if(tfl_status='投放减量',if(judge_alg_status='算法合理',1,0),0)) as 不采纳的算法合理量,
    sum(if(tfl_status='投放减量',if(judge_status1='门店减量不合理-算法投放合理',1,0),0))/sum(if(tfl_status='投放减量',1,0)) as 门店减量不合理算法投放合理量,
    sum(if(tfl_status='投放减量',if(judge_status1='门店减量合理-算法投放合理',1,0),0))/sum(if(tfl_status='投放减量',1,0)) as 门店减量合理算法投放合理量,
    sum(if(tfl_status='投放减量',if(judge_status1='暂无法判定',1,0),0))/sum(if(tfl_status='投放减量',1,0)) as 暂无法判定量,

    sum(if(tfl_status='投放减量',if(judge_status='有空桌且线上有需求未被满足',1,0),0))/sum(if(tfl_status='投放减量',1,0)) as 有空桌且线上有需求未被满足量,
    sum(if(tfl_status='投放减量',if(judge_status='有空桌且线上没有额外需求',1,0),0))/sum(if(tfl_status='投放减量',1,0)) as 有空桌且线上没有额外需求量,
    sum(if(tfl_status='投放减量',if(judge_status='无空桌且线上有需求未被满足',1,0),0))/sum(if(tfl_status='投放减量',1,0)) as 无空桌且线上有需求未被满足量,
    sum(if(tfl_status='投放减量',if(judge_status='无空桌且线上没有额外需求',1,0),0))/sum(if(tfl_status='投放减量',1,0)) as 无空桌且线上没有额外需求量,

    avg(candidate) as 平均候补量,
    avg(pre_num) as 平均预约量,
    avg(candidate_fail) as 平均候补失败量,
    avg(candidate_success) as 平均候补成功量,
    avg(empty_tab) as 平均空桌量,
    avg(busi_table_rate) as 平均小时翻台率,
    avg(busi_table_cou) as 平均就餐人数
from hzy_toufang_ana_linshi1217a  where capacity!='包间' group by 日期类型,大小桌,高低峰时段;


--

select * from hzy_toufang_ana_linshi1217a where capacity!='包间';
--
-- SELECT 日期类型,高低峰时段,sum(if(tfl_status='投放减量',0,1)) as 采纳的量,sum(if(tfl_status='投放减量',1,0)) as 不采纳的量,
--     sum(if(tfl_status='投放减量',if(judge_store_status='门店减量合理',1,0),0)) as 不采纳的合理量,
--     sum(if(tfl_status='投放减量',if(judge_alg_status='算法合理',1,0),0)) as 不采纳的算法合理量,
--     avg(candidate) as 平均候补量,
--     avg(pre_num) as 平均预约量,
--     avg(candidate_fail) as 平均候补失败量,
--     avg(candidate_success) as 平均候补成功量,
--     avg(xs_tfl) as 平均小时投放量,
--     avg(xs_tfl_recommend) as 平均建议投放量,
--     avg(empty_tab) as 平均空桌量,
--     avg(busi_table_rate) as 平均小时翻台率,
--     avg(busi_table_cou) as 平均就餐人数
-- from hzy_toufang_ana_linshi1217a group by 日期类型,高低峰时段;
-- ,
-- dw_time as (
--     select ds,store_name,avg(UNIX_TIMESTAMP(call_time) - UNIX_TIMESTAMP(from_unixtime(unix_timestamp(data_create_time, 'yyyy-MM-dd HH:mm:ss')))) as avg_wait_time 
-- from edw_prd.dwd_trd_row_num_di where ds>='20241025'
-- and HOUR(data_create_time) IN (11,12,13,18,19,20)
-- GROUP BY ds,store_name
-- )
-- SELECT a.*,b.empty_tab,b.dc_ftl,b.total_cana,b.空桌候补量,b.空桌候补率,b.total_real_tfl,c.avg_wait_time,d.tfl_recommend,d.forecast_disperse_num,d.disperse_num
-- from ftl a 
-- left JOIN dc_ftl b on a.store_name = b.store_name and a.ds=b.ds
-- left JOIN dw_time c ON a.store_name = c.store_name AND a.ds = c.ds
-- left JOIN tfl_recommend d ON a.store_name = d.store_name AND a.ds = d.ds
-- where a.store_name in ("北京五十三店", "南京二十六店", "南京三十店","北京七十三店", "南京十七店", "南京十三店")
-- ;


---
 select * from   edw_prd.dwd_pub_tydc_table_launch_di
 WHERE ds =20241116 and  store_name="北京三十九店";



-- 
 SELECT *,REPLACE(REPLACE(SUBSTR(a.dinning_time,1,13),'-',''),' ','')
FROM udi.ods_tydc_order_maininfo_di AS a
JOIN cmdm.dim_pub_store_basic AS st
  ON st.ds = MAX_PT('cmdm.dim_pub_store_basic')
 AND a.store_id = st.store_no
WHERE a.ds = MAX_PT('udi.ods_tydc_order_maininfo_di')
  AND status <> '7' --剃掉无效数据
  AND order_type = '1' and st.store_name = '北京三十九店' and REPLACE(REPLACE(SUBSTR(a.dinning_time,1,11),'-',''),' ','') = 20241116
  and REPLACE(REPLACE(SUBSTR(a.dinning_time,1,13),'-',''),' ','') = 2024111622;