--odps sql 
--********************************************************************--
--创建时间:2023-10-10 16:33:22
--创建者:刘杰 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

drop table uat.liujie003;
CREATE TABLE uat.liujie003 LIFECYCLE 1 AS 
SELECT 
    SUBSTR(a.adb_time,1,6) AS month
    ,a.adb_time
    ,b.store_name
    ,a.dish_code
    ,material_money
    ,sale_money
    ,a.gross_margin
    ,c.zllmll
    ,real_material_money
    ,real_gross_margin
FROM 
    (SELECT
        adb_time,dish_code,material_money,sale_money,store_code,gross_margin,real_material_money,real_gross_margin
 FROM alg_prd.ads_dish_gross_profit_df
 WHERE ds >= '20230501' 
 AND ds <= '20230930'
AND dish_code IN ('10020071','10020075','09010232','09010311','09010009') 
AND store_code NOT IN (SELECT 
            a.pos_shop_code
        FROM 
            (SELECT dept_id,pos_shop_code
            FROM udi.ods_ikms_ikms_shop_df 
            WHERE ds = '${bizdate}' AND del_flag = 0 AND enable_bi = 'Y'
            ) a 
        INNER JOIN 
            (SELECT 
                a.dept_id
            FROM 
                udi.ods_ikms_ikms_device_df a 
            LEFT JOIN 
                udi.ods_ikms_ikms_station_df b 
            ON  a.station_code = b.station_code 
            WHERE   
                a.enable = 'Y'
            AND a.del_flag = '0'
            AND b.station_type = '1'
            AND a.device_category = '1'
            AND b.del_flag = '0'
            AND b.`enable` = 'Y'
            AND a.ds = '${bizdate}'
            AND b.ds = '${bizdate}'
            GROUP BY a.dept_id
            ) b 
        ON  a.dept_id = b.dept_id)
    ) a
INNER JOIN 
    (SELECT * FROM cmdm.dim_pub_store_basic 
    WHERE ds = '${bizdate}' AND city_name = '北京市') b  
ON a.store_code = b.store_code
LEFT JOIN 
    (SELECT
        zmdmc,zcpbm,adb_time,zllmll
    FROM uds.ads_caiwu_view_dpmll_mdzf_mi
    WHERE ms >= '202305'
    AND zcpbm IN ('10020071','10020075','9010232','9010311','9010009') 
    ) c 
ON b.store_name = c.zmdmc
AND CAST(a.dish_code AS INT) = c.zcpbm
AND SUBSTR(a.adb_time,1,6) = c.adb_time
WHERE gross_margin IS NOT NULL
;

SELECT COUNT(1) FROM uat.liujie003;