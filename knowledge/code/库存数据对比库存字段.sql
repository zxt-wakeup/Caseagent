SELECT
  a.shop_code,
  a.material_code,
  surplus_available_stock,
  round(a.available_stock,3) a1,
    round(a.available_stock,2) a11,

  round(b.available_stock,3) b1,
    round(b.available_stock,2) b11,

  source,
  change_time,
  b.update_time,
  ds
 FROM alg_prd.dws_stock_goods_inventory_snapshot_hh_df a 
 left JOIN (select shop_code,material_code,available_stock,update_time from alg_prd.src_seal_stock_scm_inventory_hour_df where ds='2025021819') b
 on a.shop_code=b.shop_code and a.material_code=b.material_code
 WHERE a.ds = '2025021819' and round(a.available_stock,3)!=round(b.available_stock,3) and b.update_time<='2025-02-18 19:00:00';


 ---
 SELECT
  a.shop_code,
  a.material_code,
  surplus_available_stock,
  round(a.available_stock,3) a1,
    round(a.available_stock,2) a11,
  round(b.available_stock,3) b1,
    round(b.available_stock,2) b11,
  source,
  change_time,
  b.update_time,
  ds
 FROM alg_prd.dws_stock_goods_inventory_snapshot_day_df a 
 left JOIN (select shop_code,material_code,available_stock,update_time from udi.src_seal_stock_scm_inventory_hf where ds='20250219') b
 on a.shop_code=b.shop_code and a.material_code=b.material_code
 WHERE a.ds = '20250219' and round(a.available_stock,3)!=round(b.available_stock,3) and b.update_time<='2025-02-19 08:00:00';
-- 替换物料集维度的原始数据
drop table uat.hzy_kucun_linshi1;
CREATE table uat.hzy_kucun_linshi1 as
 SELECT
 a.shop_id,
  a.shop_code,
  a.material_code,
  surplus_available_stock,
  round(a.available_stock,3) a1,
    round(a.available_stock,2) a11,
  round(b.available_stock,3) b1,
    round(b.available_stock,2) b11,
    c.material_group_id,
    c.conversion_scale,
  a.source,
  change_time,
  b.update_time,
  ds
 FROM alg_prd.dws_stock_goods_inventory_snapshot_day_df a 
 left JOIN (select shop_code,material_code,available_stock,update_time from udi.src_seal_stock_scm_inventory_hf where ds='20250219') b
 on a.shop_code=b.shop_code and a.material_code=b.material_code
 left JOIN 
                    (SELECT  material_group_id,material_code,CAST(conversion_scale AS DOUBLE ) AS conversion_scale
                    FROM    alg_prd.src_jxc_scm_material_group_relation_df
                    WHERE   ds = MAX_PT('alg_prd.src_jxc_scm_material_group_relation_df')
                    AND     dr = 'N'
                    ) c on a.material_code=c.material_code
 WHERE a.ds = '20250219' ;
 
 ---
 SELECT a.*,b.material_group_id,b.conversion_scale from(
SELECT 
    a.shop_id,
    a.material_code,
    a.available_stock AS inventory1, --库存快照，8/12点库存
    a.update_time,
    b.available_stock AS inventory2,
    a.material_unit_code AS material_unit,
    if(a.available_stock=b.available_stock,1,0) as equal
    
    FROM alg_prd.dwd_seal_stock_scm_inventory_df  a
    left JOIN (select * from alg_prd.dwd_seal_stock_scm_inventory_snapshot_replace_df where ds='20250219') b
    on a.shop_id=b.shop_id and a.material_code=b.material_code
    where a.ds='20250219') a left JOIN 
                    (SELECT  material_group_id,material_code,CAST(conversion_scale AS DOUBLE ) AS conversion_scale
                    FROM    alg_prd.src_jxc_scm_material_group_relation_df
                    WHERE   ds = MAX_PT('alg_prd.src_jxc_scm_material_group_relation_df')
                    AND     dr = 'N'
                    ) b on a.material_code=b.material_code
     where  b.material_group_id is not null 
                    and not EXISTS (select 1 from uat.hzy_kucun_linshi1 d where a1!=b1 and a.shop_id=d.shop_id and b.material_group_id = d.material_group_id)
                    and equal=0
; 

---
select * from uat.hzy_kucun_linshi1 
where material_group_id='40067' and shop_id='C13352AB4C000000A60000000016E000';
-- 上游库存不一致的看看
select * from uat.hzy_kucun_linshi1 where a1!=b1;
--- 6801206
select count(1) from (select shop_id,material_code from alg_prd.dwd_seal_stock_scm_inventory_snapshot_replace_df where ds='20250219' GROUP BY shop_id,material_code);
--- 6801238
select count(1) from (select shop_id,material_code from alg_prd.dwd_seal_stock_scm_inventory_df where ds='20250219' GROUP BY shop_id,material_code);

---
select * from uat.hzy_kucun_linshi1 d 
where a1!=b1 ;