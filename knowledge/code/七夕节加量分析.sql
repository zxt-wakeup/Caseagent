--odps sql 
--********************************************************************--
--创建时间:2024-08-06 15:47:21
--创建者:刘杰 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
SET odps.sql.type.system.odps2 = true
;

SELECT  AVG(real_qty) AS real_qty
        ,ds AS biz_date
FROM    alg_prd.ads_forecast_table_evaluation_di
WHERE   ds IN ('20230822','20230819')
AND     model = 'final'
AND     store_code IN (
            SELECT  store_code
            FROM    alg_prd.ads_material_recommend_num_di
            WHERE   ds = 'result'
            GROUP BY store_code
        ) 
GROUP BY ds
;

 SELECT  
    IF(CAST(SUBSTR(change_time,12,2) AS BIGINT) >= 8,TO_CHAR(change_time,'yyyymmdd'),TO_CHAR(DATEADD(change_time,-1,'dd'),'yyyymmdd')) AS busi_date
    ,c.parent_category_name
    ,ROUND(SUM(NVL(change_amount,0)),2) AS change_amount
    FROM    udi.ods_chain_scm_material_change_record_df a
    LEFT JOIN 
        (SELECT 
        material_code,parent_category_name
    FROM 
        udi.src_chain_scm_material_category_rel_df
    WHERE ds = MAX_PT ('udi.src_chain_scm_material_category_rel_df') )c  
    ON a.material_code = c.material_code
    WHERE   a.ds = MAX_PT("udi.ods_chain_scm_material_change_record_df")
    AND change_type = 'REDUCE_SALE'
    AND IF(CAST(SUBSTR(change_time,12,2) AS BIGINT) >= 8,TO_CHAR(change_time,'yyyymmdd'),TO_CHAR(DATEADD(change_time,-1,'dd'),'yyyymmdd')) 
        IN ('20230814','20230815','20230816','20230817','20230819','20230820','20230822')
    AND EXISTS 
        (SELECT  1
        FROM    alg_prd.ads_material_recommend_num_di b 
        WHERE   ds = 'result'
        AND a.shop_id = b.shopid AND a.material_code = b.material_code
        )
    GROUP BY 
        IF(CAST(SUBSTR(change_time,12,2) AS BIGINT) >= 8,TO_CHAR(change_time,'yyyymmdd'),TO_CHAR(DATEADD(change_time,-1,'dd'),'yyyymmdd'))
        ,c.parent_category_name
        ;