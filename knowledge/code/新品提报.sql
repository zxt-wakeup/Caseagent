--odps sql 
--********************************************************************--
--创建时间:2025-03-24 14:36:37
--创建者:冯毅-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;
SELECT a.dish_code
,st.pos_store_id AS shop_id
,a.task_type
,a.effect_time AS sx_effect_time   --预计要卖的时间
FROM    (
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
    WHERE   ds = '${bizdate}' AND dish_code is not null
    AND     dr = 'N' --删除标识N有效Y无效
    AND     task_type IN ('01','03','04','09','10','20','PT02','SC24') --任务类型：01上新
    ORDER BY effect_time desc
) AS a--新品提报表 id=上架任务管理表business_id且 上架任务管理表online_task_type=NEW_DISH_SHELF
LEFT JOIN cmdm.dim_pub_store_basic AS st  
    ON a.shop = st.store_name
    AND st.ds = MAX_PT('cmdm.dim_pub_store_basic')
WHERE dish_code IS NOT NULL ORDER BY effect_time desc
--AND shop like '%嘉兴五店%'
