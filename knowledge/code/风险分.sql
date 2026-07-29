--odps sql 
--********************************************************************--
--创建时间:2025-03-28 16:02:49
--创建者:冯毅-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

select count(distinct mbr_id) from alg_prd.dwd_anticheat_feature_label_system_di
where  ds>TO_CHAR(DATEADD(TO_DATE(${bizdate},"yyyymmdd"),-30,'dd'),"yyyymmdd")
and ds<=${bizdate} and ( split(feature,'\\|')[28] >0
or split(feature,'\\|')[29] >0) and type='label_system'


select 
ds,
mbr_id
,case when b.member_id is not null then 1 else 0 end  as is_black
from alg_prd.dwd_anticheat_feature_label_system_di a 
left join    
 (SELECT
    distinct  
    member_id
   -- ,gmt_create
    ,case when  code in  ('fr100113','fr000301','fr001101','fr001301',
'fr002401',
'fr002501',
'fr100101',
'fr100102',
'fr100103',
'fr100104',
'fr100105',
'fr100106',
'fr100110',
'fr100107',
'fr100108',
'fr100109',
'fr100111',
'fr100112',
'fr100113',
'fr100114',
'fr100115',
'fr100116',
'fr100122',
'fr100117',
'fr100118',
'fr100119',
'fr100120',
'fr100121',
'fr100123',
'fr100124',
'fr100125'
) then  TO_CHAR(DATEADD(TO_DATE(substr(gmt_create,1,10),"yyyy-mm-dd"),-1,'dd'),"yyyymmdd") 
    else  TO_CHAR(TO_DATE(substr(gmt_create,1,10),"yyyy-mm-dd"),"yyyymmdd")  end    匹配日期

    FROM    udi.src_crm_black_record_df --冻结
    WHERE   ds = {bizdate}
    AND code LIKE '%fr%'   --先看系统封禁  好查找对应的特征的时间
    -- and code <>'crm_freeze'
    -- and code  not in  ('fr001301','fr000701','mn001301','fr000401')--剔除封禁不准的策略
    and gmt_create>='2024-05-01 00:00:00'
    --AND expire_time >= GETDATE()

) b 
on a.ds=b.匹配日期
and a.mbr_id=b.member_id

where ds>TO_CHAR(DATEADD(TO_DATE(${bizdate},"yyyymmdd"),-30,'dd'),"yyyymmdd")
and ds<={bizdate}
and type='label_system'
and ( split(feature,'\\\|')[28] >0
or split(feature,'\\\|')[29] >0)