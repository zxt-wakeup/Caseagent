--odps sql 
--********************************************************************--
--创建时间:2025-04-21 16:22:12
--创建者:冯毅-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;



SELECT *
,FROM_UNIXTIME(CAST(create_time / 1000 AS BIGINT)) AS create_time
                        ,TO_CHAR(TO_DATE(FROM_UNIXTIME(CAST(create_time / 1000 AS BIGINT))),'yyyymmdd') create_time_dt
                        ,TO_CHAR(TO_DATE(FROM_UNIXTIME(CAST(modify_time / 1000 AS BIGINT))),'yyyymmdd') modify_time_dt
                        ,ROW_NUMBER() OVER(PARTITION BY shop_id,dish_code ORDER BY create_time desc) AS rn 
FROM    udi.src_ipms_wf_task_record_detail_di 
WHERE   ds = MAX_PT('udi.src_ipms_wf_task_record_detail_di')
AND     dr = 'N'
AND     dish_code IS NOT NULL AND dish_code<>'' AND shop_id='410828305260DE50000163E06628F034' 
and dish_code='90006370'


SELECT 
    t1.dish_code,t1.shop_id,t2.store_code,t2.material_code,dish_off_status
FROM 
(
    SELECT a.dish_code
        ,a.shop_id
        ,st.store_code
        ,a.detail_type
        ,a.status
        ,case when status in (2,11,6) THEN '菜品上架完成'
            when status in (21) THEN '菜品上架中' END dish_off_status
        ,create_time_dt
        FROM    (
        SELECT  shop_id
                ,status
                ,dish_code
                ,dr
                ,detail_type
                ,FROM_UNIXTIME(CAST(create_time / 1000 AS BIGINT)) AS create_time
                ,TO_CHAR(TO_DATE(FROM_UNIXTIME(CAST(create_time / 1000 AS BIGINT))),'yyyymmdd') create_time_dt
                ,TO_CHAR(TO_DATE(FROM_UNIXTIME(CAST(modify_time / 1000 AS BIGINT))),'yyyymmdd') modify_time_dt
                ,ROW_NUMBER() OVER(PARTITION BY shop_id,dish_code ORDER BY create_time desc) AS rn 
        FROM    udi.src_ipms_wf_task_record_detail_di 
        WHERE   ds = MAX_PT('udi.src_ipms_wf_task_record_detail_di')
        AND     dr = 'N'
        AND     dish_code IS NOT NULL AND dish_code<>''
        ) AS a
        LEFT JOIN cmdm.dim_pub_store_basic AS st  
            ON a.shop_id = st.pos_store_id
        WHERE rn=1 
            and status in (2,11,6,0,21)
            and detail_type IN ('01','03','04','06','10','20','SC24') and st.store_code is NOT NULL  AND st.ds = MAX_PT('cmdm.dim_pub_store_basic')
            AND create_time_dt>TO_CHAR(DATEADD(TO_DATE('${today}','yyyymmdd'),-1,'dd'),'yyyymmdd')
)t1
LEFT JOIN dish_bom t2 ON t1.dish_code=t2.dish_code and t1.store_code=t2.store_code
WHERE material_code='4026180' AND store_code='111344'