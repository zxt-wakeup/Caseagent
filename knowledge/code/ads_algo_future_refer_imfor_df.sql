--@exclude_input=argo_2.ads_algo_material_recommend_check_df
--odps sql 
--********************************************************************--
--创建时间:2026-01-28 19:22:59
--创建者:黄泽艺-杜娅丽 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--

        -- ,b.avg_hight_dailysales -- 参考高峰销量
        -- ,b.avg_low_dailysales  -- 参考低峰销量
        -- ,c.set_low_goods_arrived --物料集合低峰参考订货
        -- ,c.one_low_goods_arrived --单物料低峰参考订货
        -- ,c.set_tall_goods_arrived -- 物料集合高峰参考订货
        -- ,c.one_tall_goods_arrived --单物料高峰参考订货
-- CREATE TABLE IF NOT EXISTS argo_2_dev.ads_algo_future_refer_imfor_df(
-- 	pos_store_id STRING COMMENT '门店ID',
-- 	 shop_name STRING COMMENT '门店名称',
-- 	 material_code STRING COMMENT '物料编码',
-- 	 material_name STRING COMMENT '物料名称',
-- 	 store_code STRING COMMENT '门店编码',
-- 	 avg_hight_dailysales DOUBLE COMMENT '参考高峰销量',
-- 	 avg_low_dailysales DOUBLE COMMENT '参考低峰销量',
-- 	 set_low_goods_arrived DOUBLE COMMENT '物料集合低峰参考订货',
-- 	 one_low_goods_arrived DOUBLE COMMENT '单物料低峰参考订货',
-- 	 set_tall_goods_arrived DOUBLE COMMENT '物料集合高峰参考订货'，
--     one_tall_goods_arrived DOUBLE COMMENT '单物料高峰参考订货'

-- ) 
-- PARTITIONED BY (ds STRING) 
-- TBLPROPERTIES ('columnar.nested.type'='true',
-- 	 'comment'='参考销量、订货');

SET odps.sql.type.system.odps2 = true
;
INSERT OVERWRITE TABLE  argo_2.ads_algo_future_refer_imfor_df PARTITION(ds='${today}')

WITH material AS 
(
    SELECT  pos_store_id
            ,store_name AS shop_name
            ,material_code
            ,material_name
            ,store_code
            ,customer_code
    FROM    argo_2.dwd_jxc_store_material_base_df
    WHERE   ds = MAX_PT('argo_2.dwd_jxc_store_material_base_df')
    GROUP BY pos_store_id
             ,store_name
             ,material_code
             ,material_name
             ,store_code
             ,customer_code
)
,sell1_new AS 
(
    --节假日修正高低峰
    SELECT  shop_id
            ,material_code
            ,avg_hight_dailysales
            ,avg_low_dailysales
    FROM    argo_2.ads_algo_material_avg_dailysales_fix_df
    WHERE   ds = MAX_PT('argo_2.ads_algo_material_avg_dailysales_fix_df')
)
,average_daily_num AS 
(
    SELECT  a.shop_id
            ,a.shop_name
            ,a.material_code
            ,a.set_low_goods_arrived --物料集合低峰参考订货
            ,a.one_low_goods_arrived --单物料低峰参考订货
            ,a.set_tall_goods_arrived -- 物料集合高峰参考订货
            ,a.one_tall_goods_arrived --单物料高峰参考订货
            ,b.store_code
    FROM    argo_2.dws_chain_scm_material_wlj_dwl_df a
    LEFT JOIN material b
    ON      a.shop_id = b.pos_store_id
    AND     a.material_code = b.material_code
    WHERE   ds = MAX_PT('argo_2.dws_chain_scm_material_wlj_dwl_df')
)
,store_and_material AS 
(
    SELECT  a.store_code
            ,a.material_code
            ,a.shop_id
            ,a.store_name
            ,a.material_name
    FROM    argo_2.dwd_algo_material_recommend_check_df a
    WHERE   ds = concat('${today}','11')
    GROUP BY a.store_code
             ,a.material_code
             ,a.shop_id
             ,a.store_name
             ,a.material_name
)
SELECT  a.shop_id
        ,a.store_name
        ,a.material_code
        ,a.material_name
        ,a.store_code
        ,b.avg_hight_dailysales -- 参考高峰销量
        ,b.avg_low_dailysales  -- 参考低峰销量
        ,c.set_low_goods_arrived --物料集合低峰参考订货
        ,c.one_low_goods_arrived --单物料低峰参考订货
        ,c.set_tall_goods_arrived -- 物料集合高峰参考订货
        ,c.one_tall_goods_arrived --单物料高峰参考订货
FROM    store_and_material a
LEFT JOIN sell1_new b
ON      a.shop_id = b.shop_id
AND     a.material_code = b.material_code
LEFT JOIN average_daily_num c
ON      a.shop_id = c.shop_id
AND     a.material_code = c.material_code
;

---
-- SELECT store_code,material_code,COUNT(1) from  argo_2_dev.ads_algo_future_refer_imfor_df
-- where ds =MAX_PT('argo_2_dev.ads_algo_future_refer_imfor_df') 
-- GROUP BY store_code,material_code HAVING COUNT(1)>1;