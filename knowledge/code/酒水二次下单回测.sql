--odps sql 
--********************************************************************--
--创建时间:2023-08-14 19:21:51
--创建者:刘杰 
--所属主题：
--功能说明：
--加工逻辑：
--影响说明：
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;
--- 算法运营开货偏移量
WITH algo_recommend1 AS 
    (SELECT shop_id, shop_name,material_code,material_name,category_name,recommend,recommend_unit,SUBSTR(hs,1,8) ds
    FROM alg_prd.ods_feishu_material_recommend_check_di WHERE hs >= '2023080122' AND type = 'beverage' AND SUBSTR(hs,9,2) > 18
    AND status IN ('0','3')
    AND check_status = '已核查'
    )
,unit AS 
    (
    SELECT 
        DISTINCT 
        material_code               -- 物料编码
        ,material_base_unit_code    -- 物料基本单位
        ,material_unit_code         -- 物料开货单位编码
        ,unit_name AS material_unit_name 
        ,unit_denominator           -- 开货单位转基本单位分母
        ,unit_molecule              -- 开货单位转基本单位分子
    FROM edw_prd.dws_itm_scm_material_unit_conversion_df t1
    LEFT JOIN (
        SELECT 
            unit_code   -- 基本单位编码
            ,unit_name  -- 基本单位名称
        FROM (
            SELECT 
                unit_code,unit_name,ROW_NUMBER() OVER(PARTITION BY unit_code ORDER BY unit_name) AS rn  
            FROM (
                SELECT 
                    msehi AS unit_code -- 单位编码
                    ,mseht AS unit_name -- 单位名称
                FROM udi.ods_chain_t006a_df 
                WHERE ds = MAX_PT('udi.ods_chain_t006a_df')
                AND spras = '1'
                GROUP BY msehi,mseht
                )a
            )b
        WHERE rn=1
    ) t2 
    ON t1.material_unit_code = t2.unit_code
    WHERE ds=MAX_PT('edw_prd.dws_itm_scm_material_unit_conversion_df')
    )
,algo_recommend AS 
    (SELECT 
        shop_id,shop_name,a.material_code,material_name
        ,ds,cast(nvl(a.recommend*b.unit_molecule/b.unit_denominator,0)AS DOUBLE) AS recommendnum_algo,recommend
    FROM 
        algo_recommend1 a 
    INNER JOIN 
        unit b
    ON  a.material_code = b.material_code 
    AND a.recommend_unit = b.material_unit_name
    )
,sale AS 
    (SELECT 
            shop_id,material_code,material_base_unit_code
            ,IF(CAST(SUBSTR(change_time,12,2) AS BIGINT ) >=12,TO_CHAR(change_time,'yyyymmdd'),TO_CHAR(dateadd(change_time,-1,'dd'),'yyyymmdd'))
            AS busi_date
            ,CAST(SUM((change_amount * unit_molecule) / unit_denominator) AS DOUBLE) as open_num_today -- 本期购进
        FROM udi.ods_chain_scm_material_change_record_df a 
        LEFT JOIN 
            (SELECT 
                material_base_unit_code,material_unit_code AS material_unit,material_code AS material,unit_denominator ,unit_molecule 
            FROM 
                edw_prd.dws_itm_scm_material_unit_conversion_df
            WHERE ds = MAX_PT('edw_prd.dws_itm_scm_material_unit_conversion_df')
            ) b 
        ON a.material_code = b.material AND a.material_unit_code = b.material_unit
        WHERE ds = MAX_PT ('udi.ods_chain_scm_material_change_record_df')
        AND change_type = 'REDUCE_SALE'
        AND change_time >= CONCAT(TO_CHAR(TO_DATE('20230729','yyyymmdd'),'yyyy-mm-dd'),' ','12:00:00')
        GROUP BY shop_id,material_code,material_base_unit_code
        ,IF(CAST(SUBSTR(change_time,12,2) AS BIGINT ) >=12,TO_CHAR(change_time,'yyyymmdd'),TO_CHAR(dateadd(change_time,-1,'dd'),'yyyymmdd'))
    )
,inventory AS 
    (SELECT 
        shop_id,material_code,surplus_available_stock,ds,material_unit_code
    FROM 
        alg_prd.src_seal_stock_scm_inventory_12_df
    WHERE 
        ds >= '20230729'
    )
SELECT 
    TO_CHAR(DATEADD(TO_DATE(a.ds,'yyyymmdd'),2,'dd'),'yyyymmdd') AS 销售日期
    ,a.ds AS 下单日期 
    ,a.shop_name
    ,a.material_name
    ,a.material_code
    ,a.recommendnum_algo AS 二次下单数量
    ,surplus_available_stock AS 实际期初
    ,surplus_available_stock - recommendnum_algo AS 仿真期初
    ,ABS(NVL(b.open_num_today,0)) 销量
FROM 
    algo_recommend a
LEFT JOIN 
    sale b 
ON  a.shop_id = b.shop_id AND a.material_code = b.material_code 
AND a.ds = TO_CHAR(DATEADD(TO_DATE(b.busi_date,'yyyymmdd'),-2,'dd'),'yyyymmdd')
LEFT JOIN 
    inventory c 
ON  a.shop_id = c.shop_id AND a.material_code = c.material_code 
AND a.ds = TO_CHAR(DATEADD(TO_DATE(c.ds,'yyyymmdd'),-2,'dd'),'yyyymmdd')
WHERE 
    NVL(c.surplus_available_stock,0) > 0
;