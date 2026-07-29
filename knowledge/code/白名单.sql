--odps sql 
--********************************************************************--
--创建时间:2025-03-11 13:48:54
--创建者:冯毅-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

select nvl(split(feature,'\\|')[44],0) as in_whitelist
from alg_prd.dwd_anticheat_feature_di
            where ds >= "20250310"
            and key='n-31244047'


select 
from alg_prd.dws_anticheat_blackwhite_list_hi 
where type='white' and hh='white_list' and ds ='20250310'
group by ENCRYPT_DECRYPT(mbr_mobile ,'encrypt')
union 
select 
ENCRYPT_DECRYPT(mbr_mobile ,'encrypt') AS mbr_mobile
from  alg_prd.dws_anticheat_blackwhite_list_hi
where type = "white" 
and  ds = '20250310'
and  hh = "white_list_temporary"
and expire_time>=CURRENT_TIMESTAMP()
group by ENCRYPT_DECRYPT(mbr_mobile ,'encrypt')


SELECT * from alg_prd.dws_anticheat_blackwhite_list_hi 
WHERE ds='20250310' AND hh='white_list' AND type='white' and mbr_mobile='15112189621'

select *
from  alg_prd.dws_anticheat_blackwhite_list_hi
where type = "white" 
and  ds = '20250310'
and mbr_mobile='15112189621'


select hh,type,COUNT(1)
from  alg_prd.dws_anticheat_blackwhite_list_hi
where ds = '20250310'
GROUP BY hh,type