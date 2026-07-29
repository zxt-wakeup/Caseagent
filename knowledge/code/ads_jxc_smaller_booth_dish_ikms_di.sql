--odps sql 
--********************************************************************--
--创建时间:2023-05-18 09:52:43
--创建者:孙文润 
--所属主题：(进销存)
--功能说明：(小份菜推送ikms)
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

INSERT OVERWRITE TABLE alg_prd.ads_jxc_smaller_booth_dish_ikms_di PARTITION(ds = ${daytime})
SELECT
  id,
  shopid,
  boothid,
  boothname,
  dishcode,
  dishname,
  showname,
  dishunicode,
  starttime,
  endtime,
  recommendstandby,
  showflag,
  dr,
  type,
  createdby,
  createdtime,
  updatedby,
  updatedtime,
  dishimagepath
 ,unix_timestamp()*1000     AS ts           --时间戳
 ,'0'                  AS del_flag     --删除标记',
 ,110023               AS dept_id      --商户ID',
 ,1                    AS tenant_id    --租户ID'
 FROM alg_prd.ads_jxc_smaller_booth_dish_di
WHERE ds = ${daytime}
  AND shopid = 'EEB9326004000000E28000000014B01F'
;
