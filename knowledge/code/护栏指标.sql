--odps sql 
--********************************************************************--
--创建时间:2026-03-07 11:44:19
--创建者:冯毅-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;


WITH table1 AS (
    SELECT 
        shop_id,
        shop_name,
        material_code,
        material_name,
        TO_DATE(SUBSTR(change_time, 1, 10)) AS change_date
    FROM udi.ods_chain_scm_material_change_record_df a
    WHERE a.ds = MAX_PT('udi.ods_chain_scm_material_change_record_df')
      AND a.change_time >= TO_DATE('${start_dt}', 'yyyymmdd')
       AND a.change_time >= TO_DATE('${end_dt}', 'yyyymmdd')
      AND a.change_type = 'REDUCE_GOODS_REFUND'
      AND a.shop_name IN (
          '北京新四十三店','北京六十一店','深圳十五店','深圳二十六店',
          '深圳十九店','深圳六十二店','深圳三十六店','深圳三十八店','深圳五店'
      )
      AND EXISTS (
          SELECT 1
          FROM argo_2.ads_algo_material_recommend_check_df b
          WHERE b.ds = MAX_PT('argo_2.ads_algo_material_recommend_check_df')
            AND b.shop_id = a.shop_id
            AND b.material_code = a.material_code
      )
)

select count(1) 退货次数 from table1
;