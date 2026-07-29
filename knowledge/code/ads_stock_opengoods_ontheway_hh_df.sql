--odps sql 
--********************************************************************--
--创建时间:2023-01-05 16:15:30
--创建者:朱朋洋 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：增加前两日在途
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

INSERT OVERWRITE TABLE alg_prd.ads_stock_opengoods_ontheway_hh_df PARTITION (ds = ${today})
SELECT
  sap_code,
  short_name,
  customer_code,
  store_code,
  shopname,
  shopid,
  material_code,
  material_name,
  onthewaydate,
  nvl(onthewaynum,0)AS onthewaynum,
  onthewayunitcode,
  onthewayunit,
  currentdate,
  version,
  getdate() as etl_time
 FROM alg_prd.dws_stock_goods_ontheway_snapshot_hh_df
 WHERE ds = ${today}
 AND hh = ${hour}
 AND onthewaydate >= DATEADD(TO_DATE(${today},'yyyymmdd'),-2,'dd')
 AND onthewaydate <= DATEADD(TO_DATE(${today},'yyyymmdd'),2,'dd')
 AND material_name IS NOT NULL 
 ;