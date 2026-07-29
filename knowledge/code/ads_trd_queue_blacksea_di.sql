--@exclude_output=alg_prd_dev.ads_trd_queue_blacksea_di
--odps sql 
--********************************************************************--
--创建时间:2023-08-08 13:39:51
--创建者:临时账户-09 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

--CREATE TABLE alg_prd_dev.ads_trd_queue_blacksea_di (
--  data_id STRING,
--  adb_time STRING,
--  data_time DATETIME,
--  store_type STRING,
--  manager_name STRING,
--  manager_fmy_name STRING,
--  province_name STRING,
--  city_name STRING,
--  store_code STRING,
--  store_name STRING,
--  store_status_name STRING,
--  number_type STRING,
--  number_source STRING,
--  table_type STRING,
--  market_type STRING,
--  total_num BIGINT,
--  arrive_num BIGINT,
--  blacksea_rate DOUBLE,
--  blacksea_arrive_rate DOUBLE,
--  avg_black_wait_time DOUBLE,
--  etl_time DATETIME
--)COMMENT "线下排队详情"
--PARTITIONED BY (ds STRING)

INSERT OVERWRITE TABLE alg_prd.ads_trd_queue_blacksea_di PARTITION (ds=${bizdate})
select 	
	uuid() as data_id,
	replace(t1.start_date,'-','') as adb_time,
	to_date(t1.start_date,'yyyy-mm-dd')	as data_time,
	t3.store_type,
	t3.manager_name,
	t3.manager_fmy_name,
	t3.province_name,
	t3.city_name,
	t3.store_code,
	t3.store_name,
	t3.store_status_name,
	t1.number_type,
	t1.number_source,
	t1.table_type,
	t1.market_type,
    COUNT(*) AS total_num,
    SUM(if(t4.rownum_id IS NOT NULL,1,0)) AS arrive_num,
    sum(if(t2.mbr_level_name = "黑海",1，0))/COUNT(*) AS blacksea_rate,
    NVL(SUM(if(t4.rownum_id IS NOT NULL AND t2.mbr_level_name = "黑海",1,0))/sum(if(t2.mbr_level_name = "黑海",1，0)),0)  AS blacksea_arrive_rate,
    AVG(if(t2.mbr_level_name = "黑海",wait_time,0)) AS avg_black_wait_time,
	getdate() as etl_time
from
( -- 当日排号数据
	select	
		start_date,-- 日期
		case when number_type='0' then '门店排号' when number_type='2' then '未签到预约排号' when number_type='3' then '过号重排' when number_type='4' then '已签到预约排号' else number_type end as number_type,-- 排号类型
		number_source as number_source,-- 渠道名称
		case when table_type_id='1' then '小桌' when table_type_id='2' then '大桌' when table_type_id='3' then '中桌' else table_type_id end	as table_type,-- 桌型
		case when market_type='3' then '夜市' when market_type='2' then '晚市' when market_type='1' then '午市' else market_type end as market_type,-- 市别
		member_id,-- 会员ID
		store_code,-- 门店编码
		number_name,-- 号码名称
		number_status,-- 叫号状态
		rownum_id,
		cater_order_id,
        DATEDIFF(TO_DATE(data_editor_time,'yyyy-MM-dd hh:mi:ss'),TO_DATE(data_create_time,'yyyy-MM-dd hh:mi:ss'),'mi') AS wait_time
	from
		edw_prd.dwd_trd_row_num_di
	where ds='${bizdate}'
    AND number_source IN ("1","2","15")
    AND member_id IS NOT NULL 
)t1
left join
(-- 会员信息
	select
		mbr_id,mbr_level_code,mbr_level_name
	from
		cmdm.dim_mbr_basic
	where ds='${bizdate}'
)t2
on t1.member_id=t2.mbr_id
left join
(-- 门店信息
	select
		store_code,store_name,dw_store_id,city_name,province_name,store_type,store_status_name,manager_fmy_name,manager_name
	from 
		cmdm.dim_pub_store_basic
	where ds='${bizdate}'
)t3
on t1.store_code=t3.store_code
left join
(-- 会员排号到店
	select
		distinct rownum_id -- 排号的营业日期当天到店就餐即判断为到店
	from
	(
		select
			rownum_id,member_id,store_code,data_create_time
		from 
			edw_prd.dwd_trd_row_num_di
		where ds='${bizdate}'
	)t01
	left semi join
	(
		select
			mbr_id,store_code,bill_time
		from 
			edw_prd.dwd_trd_pos_bill_di
		where ds='${bizdate}' and mbr_id is not null and pay_status='2'
		group by mbr_id,store_code,bill_time
		having sum(bill_origin_money)>0
	)t02
	on t01.member_id=t02.mbr_id 
	and t01.store_code=t02.store_code 
	AND t01.data_create_time < t02.bill_time
)t4
on t1.rownum_id=t4.rownum_id
GROUP BY 	t3.store_type,
	t3.manager_name,
	t3.manager_fmy_name,
	t3.province_name,
	t3.city_name,
	t3.store_code,
	t3.store_name,
	t3.store_status_name,
	t1.number_type,
	t1.number_source,
	t1.table_type,
	t1.market_type,
	t1.start_date