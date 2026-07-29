--@exclude_input=cmdm.dim_date_ya
--odps sql 
--********************************************************************--
--创建时间:2022-11-07 16:59:07
--创建者:刘杰 
--所属主题：(例如：算法域)
--功能说明：门店菜品销量psd
--加工逻辑：取门店近8周的工作日/节假日酒水销量，计算均值和方差
--影响说明：
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

INSERT OVERWRITE TABLE alg_prd.dwd_forecast_dish_psd_di PARTITION (ds = '${bizdate}')
SELECT 
    a.store_code
    ,a.dish_code
    ,TO_CHAR(b.date_time,'yyyymmdd') AS adb_time
    ,a.avg
    ,a.sd
FROM
    (SELECT 
        store_code,dish_code,day_type,Ceiling(AVG(sale_quantity)) AS avg,ROUND(stddev(sale_quantity),2) AS sd
    FROM
        (SELECT 
            a.store_code,b.dish_code,a.ds
            ,IF(a.wk = 4 OR c.holiday_type IN (2,3,4,5,6,7,8,9,10),'周末','工作日') AS day_type
            ,SUM(sale_quantity*standard_code) AS sale_quantity
        FROM
            (SELECT 
                store_code,dish_unicode,sale_quantity,ds,WEEKDAY(TO_DATE(ds,'yyyymmdd')) AS wk
            FROM     
                alg_prd.ods_forecast_dish_basedata_di a                            
            WHERE    
                ds >= TO_CHAR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'),-55,'dd'),'yyyymmdd')
            AND ds <= '${bizdate}'  
            ) a  
        INNER JOIN 
            (SELECT
                store_code,dish_unicode,dish_code
                ,IF (dish_type_parent_name <> '酒水'AND standard_code = '01' ,2,1) standard_code
            FROM cmdm.dim_itm_dish
            WHERE  
                dish_type IN ('1','2')
            AND is_delete = 'N' 
            AND 
                ds = '20221109'
            GROUP BY 
                store_code,dish_unicode,IF (dish_type_parent_name <> '酒水'AND standard_code = '01' ,2,1),dish_code
            ) b 
        ON  a.dish_unicode = b.dish_unicode AND a.store_code = b.store_code
        INNER JOIN 
            (SELECT date_time,holiday_type FROM cmdm.dim_date_ya) c 
        ON TO_DATE(a.ds,'yyyymmdd') = c.date_time
        GROUP BY 
            a.store_code,b.dish_code,a.ds
            ,IF(a.wk = 4 OR c.holiday_type IN (2,3,4,5,6,7,8,9,10),'周末','工作日') 
        )
    GROUP BY 
        store_code,dish_code,day_type
    ) a 
INNER JOIN 
    (SELECT 
        date_time,holiday_type 
        ,IF(WEEKDAY(date_time) = 4 OR holiday_type IN (2,3,4,5,6,7,8,9,10),'周末','工作日') AS day_type
    FROM cmdm.dim_date_ya
    WHERE 
        date_time > TO_DATE('${bizdate}','yyyymmdd')
    AND date_time <= DATEADD(TO_DATE('${bizdate}','yyyymmdd'),8,'dd')
    ) b 
ON  a.day_type = b.day_type
;

