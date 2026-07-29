--odps sql 
--********************************************************************--
--创建时间:2023-04-18 16:10:12
--创建者:刘杰 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;



SELECT 
    shop_name,material_name
    ,IF(CAST(SUBSTR(change_time,12,2) AS BIGINT ) >=8,TO_CHAR(change_time,'yyyymmdd'),TO_CHAR(dateadd(change_time,-1,'dd'),'yyyymmdd'))
    AS busi_date
    ,ceiling( SUM(ABS(change_amount))) as sell_num_today 
FROM udi.ods_chain_scm_material_change_record_df a 
WHERE ds = MAX_PT ('udi.ods_chain_scm_material_change_record_df')
AND change_type = 'REDUCE_SALE'
AND change_time                             
BETWEEN CONCAT(TO_CHAR(TO_DATE('${today-30}','yyyymmdd'),'yyyy-mm-dd'),' ','08:00:00') 
AND CONCAT(TO_CHAR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'),1,'dd'),'yyyy-mm-dd'),' ','08:00:00')
AND material_code IN (SELECT
                        material_code
                    FROM udi.ods_chain_scm_material_category_rel_df
                    WHERE ds = '20230416' 
                        AND category_name IN ('白酒','红酒')
                    GROUP BY 
                        material_code
                    )
GROUP BY 
    shop_name,material_name
    ,IF(CAST(SUBSTR(change_time,12,2) AS BIGINT ) >=8,TO_CHAR(change_time,'yyyymmdd'),TO_CHAR(dateadd(change_time,-1,'dd'),'yyyymmdd'))



