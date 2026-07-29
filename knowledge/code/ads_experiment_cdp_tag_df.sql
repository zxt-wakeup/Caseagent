--odps sql 
--********************************************************************--
--创建时间:2023-07-11 16:00:18
--创建者:临时账户-05 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

INSERT OVERWRITE TABLE alg_prd.ads_experiment_cdp_tag_df PARTITION(ds = '${bizdate}')
SELECT UUID() AS data_id -- 数据id
        ,detail.mbr_id 
        ,main.cdp_id
        ,main.cdp_name
        ,main.experiment_name
        ,'${bizdate}' AS adb_time 
        ,TO_DATE('${bizdate}','yyyymmdd') AS data_time
        ,GETDATE() AS etl_time -- 数据写入时间
FROM(
    SELECT cdp_id
            ,cdp_name
            ,create_date
            ,experiment AS experiment_name
    FROM alg_prd.dim_experiment_cdp_config_df
    WHERE ds = '${bizdate}'
)main 
LEFT OUTER JOIN(
    SELECT s_id -- 人群包id
            ,mbr_id -- 会员id
            ,ds
    FROM udi.ods_cdp_segmentations_detail_di
    WHERE s_id IN (SELECT cdp_id FROM alg_prd.dim_experiment_cdp_config_df WHERE ds = '${bizdate}' GROUP BY cdp_id)
        AND ds IN (SELECT create_date FROM alg_prd.dim_experiment_cdp_config_df WHERE ds = '${bizdate}' GROUP BY create_date)
)detail 
ON main.cdp_id = detail.s_id 
    AND main.create_date = detail.ds;