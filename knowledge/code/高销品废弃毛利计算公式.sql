--odps sql 
--********************************************************************--
--创建时间:2023-09-11 17:52:37
--创建者:李越-数据组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;


SELECT 
    f.parent_category_id --物料分类
    ,a.shop_id            --POS门店ID
    ,a.shop_name          --门店名称
    ,a.material_code      --物料编码
    ,a.material_name      --物料名称
    ,a.material_unit_code --物料单位编码
    ,a.material_unit      --物料单位
    ,c.unit_denominator
    ,c.unit_molecule
    ,ROUND(SUM(NVL(ABS(a.change_amount),0)),2) AS sale_quantity  --dish_num
    ,IF(CAST(SUBSTR(change_time,12,2) AS BIGINT ) >=8,TO_CHAR(change_time,'yyyymmdd'),TO_CHAR(dateadd(change_time,-1,'dd'),'yyyymmdd'))
    AS busi_date
FROM udi.ods_chain_scm_material_change_record_df AS a
JOIN udi.ods_chain_scm_material_category_rel_df AS f 
        ON f.ds = '${yestday}'
        AND a.material_code = f.material_code
JOIN (
    SELECT material_code
      ,material_name
      ,material_base_unit_code
      ,NVL(material_base_unit_name,unit_name) AS material_base_unit_name 
      ,material_unit_code
      ,material_unit_name
      ,unit_denominator
      ,unit_molecule
    FROM udi.src_scm_material_unit_conversion_df AS b 
        LEFT JOIN 
            (SELECT 
                msehi AS unit_code -- 单位编码
                ,MAX(mseht) AS unit_name -- 单位名称
            FROM udi.ods_caiwu_t006a_df 
            WHERE ds = MAX_PT('udi.ods_caiwu_t006a_df')
            AND spras = '1'
            GROUP BY msehi
            ) b1 
        ON  b.material_base_unit_code = b1.unit_code
    WHERE b.ds = MAX_PT('udi.src_scm_material_unit_conversion_df')
) c
on a.material_code=c.material_code and a.material_unit_code=c.material_unit_code
WHERE a.ds = '20230909'
AND a.change_type = 'REDUCE_SALE' 
AND a.change_time 
BETWEEN CONCAT(TO_CHAR(TO_DATE('${biz_7}','yyyymmdd'),'yyyy-mm-dd'),' ','08:00:00') 
AND CONCAT(TO_CHAR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'),1,'dd'),'yyyy-mm-dd'),' ','08:00:00')
GROUP BY 
    f.parent_category_id
    ,a.shop_id
    ,a.shop_name
    ,a.material_code
    ,a.material_name
    ,a.material_unit_code
    ,a.material_unit
    ,c.unit_denominator
    ,c.unit_molecule
    ,IF(CAST(SUBSTR(change_time,12,2) AS BIGINT ) >=8,TO_CHAR(change_time,'yyyymmdd'),TO_CHAR(dateadd(change_time,-1,'dd'),'yyyymmdd'))

;