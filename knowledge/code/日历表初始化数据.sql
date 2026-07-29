--odps sql 
--********************************************************************--
--创建时间:2025-06-06 10:28:23
--创建者:冯毅-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

SELECT a.use_date,b.use_date,a.high_tables,b.high_tables
FROM 
(
    SELECT use_date,shop_id,shop_name,city_code,city_name,city_level,dept,area,low_tables,high_tables,calculate_tables,category_id,category_name,festival_holiday_num
    from alg_prd.ads_alg_ieos_marketing_calendar_item_di 
    WHERE ds = '20250609' ORDER BY use_date desc
)a 
INNER  JOIN 
(
    SELECT use_date,shop_id,shop_name,city_code,city_name,city_level,dept,area,low_tables,high_tables,calculate_tables,category_id,category_name,festival_holiday_num
    from alg_prd_dev.ads_alg_ieos_marketing_calendar_item_di 
    WHERE ds = '20250609' and TO_CHAR(use_date,'yyyymmdd')<='20250623'
)b on a.shop_id=b.shop_id and a.use_date=b.use_date AND a.category_id=b.category_id AND a.high_tables!=b.high_tables















