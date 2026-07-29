--odps sql 
--********************************************************************--
--创建时间:2023-01-05 16:15:30
--创建者:朱朋洋 
--所属主题：
--功能说明：计算今日在途和非今日在途
--加工逻辑：
--影响说明：
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
SET odps.sql.type.system.odps2 = true
;

INSERT OVERWRITE TABLE alg_prd.ads_stock_opengoods_ontheway_hh_v2_df PARTITION (ds = ${today})
SELECT  sap_code
        ,short_name
        ,customer_code
        ,store_code
        ,shopname
        ,shopid
        ,material_code
        ,material_name
        ,TO_DATE('${today}','yyyymmdd') AS onthewaydate
        ,SUM(IF(TO_CHAR(onthewaydate,'yyyymmdd') <= '${today}',NVL(onthewaynum,0),0)) AS onthewaynum
        ,SUM(IF(TO_CHAR(onthewaydate,'yyyymmdd') <= '${today}',0,NVL(onthewaynum,0))) AS otherOnTheWayNum
        ,onthewayunitcode
        ,onthewayunit
        ,currentdate
        ,version
        ,GETDATE() AS etl_time
FROM    alg_prd.dws_stock_goods_ontheway_snapshot_hh_df
WHERE   ds = ${today}
AND     hh = ${hour}
AND onthewaydate >= DATEADD(TO_DATE(${today},'yyyymmdd'),-2,'dd')
AND     material_name IS NOT NULL
GROUP BY sap_code
         ,short_name
         ,customer_code
         ,store_code
         ,shopname
         ,shopid
         ,material_code
         ,material_name
         ,onthewayunitcode
         ,onthewayunit
         ,currentdate
         ,version
;


INSERT OVERWRITE TABLE alg_prd.alg_backflow_flag PARTITION (type = 'stock_opengoods_ontheway_v2')
SELECT 
    'stock_opengoods_ontheway_v2' AS key
    ,CAST(version AS bigint) AS value
FROM 
    alg_prd.ads_stock_opengoods_ontheway_hh_v2_df
WHERE 
    ds = '${today}'
GROUP BY
    version
;

