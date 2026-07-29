--@exclude_input=alg_prd.order
--@exclude_input=cmdm.dim_date_ya
--@exclude_input=alg_prd.q_stat
--@exclude_input=alg_prd.data
--@exclude_input=alg_prd.q2
--@exclude_input=alg_prd.q
--@exclude_input=alg_prd.date
--@exclude_input=alg_prd.q1
--odps sql 
--********************************************************************--
--创建时间:2023-03-02 16:30:39
--创建者:康乐 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;
set odps.sql.hive.compatible=true;
set odps.sql.session.resources=row_number_call_speed_stat.py;
with q as (
  select ds,store_code,table_type_id,market_type,int(orderby_number),number_status,data_editor_time,data_create_time
  from edw_prd.dwd_trd_row_num_di where ds>=${day120} and ds<=${bizdate}
),
  q1 as (
    select ds,store_code,market_type,table_type_id,hh,mi,count(1) as row_number_gen
    from
    (
      select *,split(l_update_time[1],":")[0] as hh,int(cast(split(l_update_time[1],":")[1] as int)/30)*30 as mi
      from
      (
        select *,split(data_create_time," ") as l_update_time from q
      ) a
    ) b group by ds,store_code,hh,mi,table_type_id,market_type
  ),
  q2 as (
    select ds,store_code,table_type_id,market_type,hh,mi,count(1) as row_number_call
    from
    (
      select *,split(l_update_time[1],":")[0] as hh,int(cast(split(l_update_time[1],":")[1] as int)/30)*30 as mi
      from
      (
        select *,split(data_editor_time," ") as l_update_time from q where number_status!=1
      ) a
    ) b group by ds,store_code,hh,mi,table_type_id,market_type
  ),
  q_stat as (
    select a.*, lag(row_number_gen, 1, 0) over(partition by ds,store_code ORDER BY hh,mi ) as last_row_number_gen
    from
    (
      select q1.*,nvl(q2.row_number_call,0) as row_number_call
      from q1
      full join q2 on q1.ds=q2.ds and q1.store_code=q2.store_code and q1.hh = q2.hh and q1.mi = q2.mi and q1.table_type_id = q2.table_type_id and q1.market_type = q2.market_type
    ) a where ds is not null and store_code is not null
  ),
  date as (
    select a.*,b.is_working_day as is_tommorrow_working_day
    from
    (
      select DATE_FORMAT(date_time,'yyyyMMdd') as ds,DATE_FORMAT(date_add(date_time,1),'yyyyMMdd') as tomorrow,day_of_week,is_working_day,holiday_type,other_holiday_type
      from cmdm.dim_date_ya
    ) a join (
      select DATE_FORMAT(date_time,'yyyyMMdd') as ds,day_of_week,is_working_day,holiday_type,other_holiday_type
      from cmdm.dim_date_ya
    ) b on a.tomorrow = b.ds
  ),
  order as (
    select ds,store_code,count(1) as cnt from edw_prd.dwd_trd_pos_bill_di
    where store_type='大陆' and ds>=${day120} and ds<=${bizdate} group by ds，store_code
  ),
  data as (
    select q_stat.*,order.cnt as order_cnt,day_of_week,is_working_day,holiday_type,other_holiday_type,is_tommorrow_working_day
    from q_stat join date on q_stat.ds = date.ds
    join order on q_stat.store_code = order.store_code and q_stat.ds = order.ds
  )
INSERT OVERWRITE TABLE alg_prd.dwd_queue_speed_forecast_di
PARTITION (ds='${bizdate}')
select transform(c.*) using 'python row_number_call_speed_stat.py'
as store_code,market_type,table_type_id,date_type,result
from
(
    select store_no,market_type,table_type_id,date_type,hh,mi,ds,row_number_call
    from
    (
  select
  store_code,market_type,table_type_id,concat(day_of_week,is_working_day,is_tommorrow_working_day) as date_type,hh,mi,ds,row_number_call
  from
  data
  where order_cnt>=100 and concat(day_of_week,is_working_day,is_tommorrow_working_day) in ("111","211","311","411","510","600","701")
) a join (
    select store_code,store_no
    from cmdm.dim_pub_store_basic 
    where ds=${bizdate}
) b on a.store_code = b.store_code
  DISTRIBUTE by store_no sort by store_no,market_type,table_type_id,date_type,hh,mi,ds desc
) c ;
INSERT OVERWRITE TABLE alg_prd.dwd_queue_speed_forecast_di
PARTITION (ds='${bizdate}')
select store_code,market_type,table_type,t1.dt1,data 
from (
    select "100" dt1,"600" dt2 UNION 
    select "200" dt1,"600" dt2 UNION 
    select "300" dt1,"600" dt2 UNION 
    select "400" dt1,"600" dt2 UNION 
    select "500" dt1,"600" dt2 UNION 
    select "700" dt1,"600" dt2 UNION
    select "101" dt1,"701" dt2 UNION 
    select "201" dt1,"701" dt2 UNION 
    select "301" dt1,"701" dt2 UNION 
    select "401" dt1,"701" dt2 UNION 
    select "501" dt1,"701" dt2 UNION 
    select "601" dt1,"701" dt2 UNION
    select "110" dt1,"510" dt2 UNION 
    select "210" dt1,"510" dt2 UNION 
    select "310" dt1,"510" dt2 UNION 
    select "410" dt1,"510" dt2 UNION 
    select "610" dt1,"510" dt2 UNION 
    select "710" dt1,"510" dt2 UNION
    select "511" dt1,"411" dt2 UNION 
    select "611" dt1,"411" dt2 UNION 
    select "711" dt1,"411" dt2 
) t1 join alg_prd.dwd_queue_speed_forecast_di t2 on t1.dt2 = t2.date_type and t2.ds='${bizdate}'
union ALL 
select store_code,market_type,table_type,date_type,data from alg_prd.dwd_queue_speed_forecast_di where ds='${bizdate}'