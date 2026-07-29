--odps sql 
--********************************************************************--
--创建时间:2023-07-13 17:42:32
--创建者:康乐 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;
with base as (
    select belong_store_code,t1.mbr_id,t2.mbr_level_code,cast(rand()*100000000 as bigint) as r 
    from edw_prd.dws_mbr_belong_df t1
    join cmdm.dim_mbr_basic t2 on t1.mbr_id = t2.mbr_id and t2.mbr_status_code=0 and t2.ds=${bizdate} and t2.mbr_level_code in ('1','2','3','4')
    join edw_prd.dws_mbr_bill_df t3 on t1.mbr_id = t3.mbr_id and t3.last_bill_time >= "${year1} 08:00:00"  and t3.ds=MAX_PT("edw_prd.dws_mbr_bill_df")
    where t1.ds=${bizdate}
)
INSERT  OVERWRITE  TABLE alg_prd.ads_mbr_belong_sample_df
PARTITION (ds="${bizdate}")
SELECT
uuid() as data_id,
belong_store_code,
mbr_id,
mbr_level_code,
'${bizdate}' as adb_time
,TO_DATE('${bizdate}','yyyymmdd') AS data_time
,getdate() AS etl_time
from (
  select *,row_number() over (partition by belong_store_code order by r ) as rn 
  ,count(1) over (partition by belong_store_code) as rc
  from base
) a where rn <= rc * 0.1