--odps sql 
--********************************************************************--
--创建时间:2023-11-20 17:28:50
--创建者:刘杰 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;
WITH 
busi_tab AS
    (SELECT 
        store_code,AVG(real_qty) AS real_qty ,'X' AS link_flag                                         
    FROM     
        alg_prd.ods_forecast_sale_table_basedata_di a                            
    WHERE    
        ds >= '20231101'
    GROUP BY 
        store_code
    )
,table_num AS 
    (SELECT store_code,store_name,city_name,NVL(tabs_num,0) AS tabs_num FROM cmdm.dim_pub_store_basic WHERE ds = '20231119' )

SELECT 
    b.store_name AS 门店
    ,ROUND(a.real_qty) AS 11月日均营业桌数
    ,b.tabs_num AS 桌子数
    ,d.store_name AS 对标门店
    ,ROUND(c.real_qty) AS 对标门店11月日均营业桌数
    ,d.tabs_num AS 对标门店桌子数
    ,ABS(b.tabs_num - d.tabs_num) AS 桌子数差值
    ,ROUND(ABS(a.real_qty - c.real_qty)) AS 营业桌数差值
    ,ROW_NUMBER() OVER (PARTITION BY b.store_name ORDER BY ABS(a.real_qty - c.real_qty) ASC, ABS(a.real_qty - c.real_qty) ASC ) AS 最优门店排序
FROM 
    busi_tab a 
INNER JOIN 
    table_num b  
ON  a.store_code = b.store_code
INNER JOIN 
    busi_tab c  
ON  a.link_flag = c.link_flag
INNER JOIN 
    table_num d
ON  c.store_code = d.store_code
WHERE 
    b.store_name IN ('北京六十店','北京六十一店','天津八店','天津六店','天津二十四店','天津二十八店','天津三十店','北京二十六店','秦皇岛二店',
'唐山二店','天津二十店','天津二十五店','天津九店','天津三店','天津三十三店','天津三十四店','天津十店','天津十二店')
AND d.store_name NOT IN ('北京六十店','北京六十一店','天津八店','天津六店','天津二十四店','天津二十八店','天津三十店','北京二十六店','秦皇岛二店',
'唐山二店','天津二十店','天津二十五店','天津九店','天津三店','天津三十三店','天津三十四店','天津十店','天津十二店')
AND d.city_name = '北京市'
AND ABS(b.tabs_num - d.tabs_num) <= 10
; 


