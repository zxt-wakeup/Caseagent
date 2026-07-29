--odps sql 
--********************************************************************--
--创建时间:2023-04-03 14:08:52
--创建者:孙文润 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;


WITH tb AS (SELECT dish_code,material_code,material_name,standard_name,stock_usage
                ,stock_unit_code,stock_unit --物料单位
                ,dish_unicode,standard_relate_id,ds
            FROM (SELECT a.dish_code,b.material_code,b.material_name,b.standard_name,b.stock_usage
                    ,b.stock_unit_code,b.stock_unit --物料单位
                    ,b.dish_unicode,b.standard_relate_id,a.ds
                    ,ROW_NUMBER() OVER(PARTITION BY dish_unicode,b.material_code ORDER BY CAST (b.stock_usage AS INT) DESC) rn1
                FROM 
                    (SELECT 
                        bom_relate_id,dish_code,ds
                        ,ROW_NUMBER() OVER(PARTITION BY dish_code ORDER BY area_type DESC) rn 
                    FROM 
                        udi.src_aidish_pro_bom_area_df 
                    WHERE
                        ds = '${bizdate}' AND change_status = "1" AND dr ='N'
                    ) a 
                INNER JOIN 
                    (SELECT 
                        bom_relate_id,materia_relate_id,material_code,material_name,standard_name,standard_relate_id
                        ,stock_usage,stock_unit,stock_unit_code,dish_unicode,ds
                    FROM 
                        udi.src_aidish_pro_bom_stock_consume_df 
                    WHERE 
                        ds = '${bizdate}' AND status = 'Y' AND dr ='N'
                    ) b
                ON  a.bom_relate_id = b.bom_relate_id
               AND  a.ds = b.ds
                AND a.rn = 1)
    WHERE rn1 = 1)
SELECT  material_code,material_name,
       SUM(IF(change_type_name = '盘盈入库',ABS(change_amount), 0)) AS "盘盈入库",
       SUM(IF(change_type_name = '盘盈入库',ABS(change_amount), 0))/SUM(IF(change_type_name NOT IN ('开货收货入库') ,ABS(change_amount), 0)) AS "盘盈入库占比",
       SUM(IF(change_type_name = '盘亏出库',ABS(change_amount), 0)) AS "盘亏出库",
       SUM(IF(change_type_name = '盘亏出库',ABS(change_amount), 0))/SUM(IF(change_type_name NOT IN ('开货收货入库'),ABS(change_amount), 0)) AS "盘亏出库占比",
       SUM(IF(change_type_name <> '开货收货入库',ABS(change_amount), 0)) AS "总出库数量"
FROM udi.ods_chain_scm_material_change_record_df AS a
WHERE shop_name like '西安%'  --先只限制西安门店
  AND ds = '${bizdate}'
  AND material_code IN (SELECT distinct material_code
                        FROM tb 
                        WHERE dish_unicode IN (SELECT distinct dish_unicode
                                                FROM cmdm.dim_itm_dish 
                                                WHERE ds = '${bizdate}'
                                                AND dish_type_children_code = '2203'))  --先只限制手作茶物料 2203
  --AND change_type_name = '盘亏出库'
    AND a.change_time 
       BETWEEN CONCAT(TO_CHAR(TO_DATE('${biz_30}','yyyymmdd'),'yyyy-mm-dd'),' ','08:00:00') 
     AND CONCAT(TO_CHAR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'),1,'dd'),'yyyy-mm-dd'),' ','08:00:00')
GROUP BY material_code,material_name
;