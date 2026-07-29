--odps sql 
--********************************************************************--
--创建时间:2023-05-09 14:58:07
--创建者:临时账户-09 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

--见任务
--1.创建飞书表格并发消息
飞书创建表和发消息
--2.往飞书表格里写数据
hilaocard_mbr_stat
--3.飞书删除表格，并且写回去
alg_prd.ads_feishu_pub_store_basic_df
--4.机器人发消息
ads_jxc_meals_chain_df

--2.拿飞书表格数据（资源组选择正确）
src_new_dish_add_df
--3.拿飞书数据2，全
ads_anticheat_white_list_hi


--python引用另一个python任务
run

--引入资源
反黑产-飞书-test

--调度实例
	
2023-06-05 00:15:00
bizdate=${yyyymmdd}
today=$[yyyymmdd-1/24]
lasthour=$[hh24-1/24]
ftoday=$[yyyy-mm-dd-1/24]
ds_30=${yyyymmdd-29}
day7=$[yyyymmdd-7]
yesterday=$[yyyymmdd-1-1/24]

bizdate=20230604
today=20230604
lasthour=23
ftoday=2023-06-04
ds_30=20230506
day7=20230529
yesterday=20230603

-1/24相当于往回拨一下2023-06-05 00:15:00，今天就是2023-06-04



--增量改全量：ods的df拿前天，src的di拿昨天，full out join，bizdate昨天分区
--1.将src增量抽<bizdate的放到ods前天的分区（相当于全量）。2.将src与ods来full out join合成bizdate的ods
udi.ods_chain_scm_material_change_record_df


--抽增量表
示例 udi.src_pos_pro_table_bill_hi
ts>=UNIX_TIMESTAMP(DATE_FORMAT('${curdate}', '%Y-%m-%d'))*1000 and ts<UNIX_TIMESTAMP(DATE_FORMAT(${tomorrow}, '%Y-%m-%d'))*1000


--推数，推增量di
--建表前语句
delete from qbi.ads_itm_xxxx_beer_mi 
where adb_time>=substr('${bizdate}',1,6)||'01' and adb_time<='${bizdate}'
--插入语句
INSERT INTO  

运行时注意，只有发布后才能运行成功，因为开发环境没有该分区

发布后只能补数据，不能重跑，重跑 发布时间之前的默认为空跑

补数据，业务日期默认为今天前一天，所以选择当前时间之前的可以补数据


--数据倾斜怎么解决？由于数据分布不均，在某一节点的数据量过大
--1.设置参数 2.过滤空值，转换相等类型 3.mapjoin 4.切分2键 5.分散值、分桶
