set odps.sql.hive.compatible=true;
with ftl AS (SELECT st.store_code,st.store_name,st.real_tabs_num,bill.ds
        ,COUNT(1)/COUNT(DISTINCT bill.ds )/st.real_tabs_num AS ftl -- 天翻台率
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
    --AND store_name = '天津六店'
    GROUP BY bill.ds,st.store_code,st.store_name,st.real_tabs_num)，
dc_ftl as (
    select 
    store_name,ds,sum(pre_store_num)/avg(real_tabs_num) as dc_ftl,
    sum(candidate) as total_cana,
    sum(if(empty_tab>0 and candidate>0,1,0)) as 空桌候补量,
    sum(if(empty_tab>0 and candidate>0,1,0))/COUNT(1) as 空桌候补率
    from alg_prd.dwd_put_in_foundation_di where ds>='20241025'
    GROUP BY store_name,ds
),
dw_time as (
    select ds,store_name,avg(UNIX_TIMESTAMP(call_time) - UNIX_TIMESTAMP(from_unixtime(unix_timestamp(data_create_time, 'yyyy-MM-dd HH:mm:ss')))) as avg_wait_time 
from edw_prd.dwd_trd_row_num_di where ds>='20241025'
GROUP BY ds,store_name
)
-- dda as(
--     select q_call_time-q_data_create_time from udi.src_paihao_q_number_list_bak_di
-- )
SELECT a.*,b.dc_ftl,b.total_cana,b.空桌候补量,b.空桌候补率,c.avg_wait_time
from ftl a 
left JOIN dc_ftl b on a.store_name = b.store_name and a.ds=b.ds
left JOIN dw_time c ON a.store_name = c.store_name AND a.ds = c.ds
where a.store_name in ("北京五十三店", "南京二十六店", "南京三十店","北京七十三店", "南京十七店", "南京十三店")
;


--------
set odps.sql.hive.compatible=true;
select ds,store_name,avg(UNIX_TIMESTAMP(call_time) - UNIX_TIMESTAMP(from_unixtime(unix_timestamp(data_create_time, 'yyyy-MM-dd HH:mm:ss')))) as avg_wait_time 
from edw_prd.dwd_trd_row_num_di where ds>='20241101'
GROUP BY ds,store_name;


set odps.sql.hive.compatible=true;
SELECT from_unixtime(unix_timestamp('2010-06-15 20:45:30', 'yyyy-MM-dd HH:mm:ss')) AS datetime_col;


select  from_utc_timestamp(q_call_time, 'PST'),
        from_utc_timestamp(q_call_time, 'Asia/Shanghai'),
        q_call_time,
        from_unixtime(q_call_time),
        q_data_create_time from udi.src_paihao_q_number_list_bak_di WHERE ds=MAX_PT('udi.src_paihao_q_number_list_bak_di');


---
select * from udi.src_paihao_q_number_list_bak_di WHERE ds=MAX_PT('udi.src_paihao_q_number_list_bak_di');

--

--
SELECT from_utc_timestamp(1629637370845, 'Asia/Shanghai') AS datetime;

-- 
SELECT from_utc_timestamp(1629637370845, 'PST') AS datetime;



set odps.sql.hive.compatible=true;
SELECT a.*,b.xs_tfl as xs_tfl_recommend,c.disperse_num as forecast_disperse_num from(
SELECT b.*,to_char(
    date_sub(
      from_unixtime(unix_timestamp(adb_time, 'yyyyMMdd')),
      1
    ),
    'yyyyMMdd'
  ) AS ds_sub_1
FROM alg_prd.dwd_put_in_foundation_di b
WHERE ds>=20241101 and store_name IN ('南京十三店','南京十七店','北京七十三店')) a
left JOIN alg_prd.ads_put_in_foundation_di b on a.ds_sub_1 = b.ds and a.ds = b.adb_time and a.store_code = b.store_code and a.TIME = b.TIME and a.capacity = b.capacity
left JOIN alg_prd.ods_forecast_put_in_foundation_di c on a.ds_sub_1 = c.ds and a.ds = c.forecast_date and a.store_code = c.store_code and a.TIME = c.TIME and a.capacity = c.capacity;

