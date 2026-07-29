--odps sql 
--********************************************************************--
--创建时间:2025-04-01 10:26:56
--创建者:冯毅-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;


SELECT * from alg_prd.dwd_dish_new_df 
WHERE ds=20250330
and dish_code='90001591' and store_name='西安五十五店'
ORDER BY sx_effect_time desc;



select * from alg_prd.dwd_dishnew_bom_material_df
where ds=MAX_PT('alg_prd.dwd_dishnew_bom_material_df')
 and material_code='4000252' and store_code='103014';

-- 订货
SELECT * from
cmdm.dim_pub_store_basic
WHERE ds=MAX_PT('cmdm.dim_pub_store_basic')
and store_code='103014';

select * from alg_prd.dws_algo_new_material_sale_trend_df
where ds=20250329
 and material_code='4000252' and pos_store_id='C133532188000000A60000000016E000'
;
SELECT  relation_id
        ,shop
        ,status
        ,dish_code
        ,dr
        ,task_type
        ,FROM_UNIXTIME(CAST(create_time / 1000 AS BIGINT)) AS create_time
        ,FROM_UNIXTIME(CAST(effect_time / 1000 AS BIGINT)) AS effect_time
    FROM    udi.ods_ipms_wf_task_record_df --定时任务主表relationId 关联新品提报表主键id
    LATERAL VIEW EXPLODE(SPLIT(shop_name,',')) tmp AS shop
    WHERE   ds = '${bizdate}'
    AND     dr = 'N' --删除标识N有效Y无效
    AND     task_type IN ('01','03','04','09','10','20','PT02','SC24') --任务类型：01上新
    and shop_name=''
