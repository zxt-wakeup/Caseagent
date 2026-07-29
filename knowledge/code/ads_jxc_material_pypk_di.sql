--odps sql 
--********************************************************************--
--创建时间:2023-09-20 13:56:24
--创建者:临时账户-09 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;


SELECT UUID() AS data_id
        ,TO_CHAR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'),1,'dd'),'yyyymmdd') AS adb_time
        ,main.store_name
        ,main.manager_name
        ,main.manager_region_name
        ,parent_category_name
        ,material_code
        ,material_name
        ,material_unit
        ,num.total_less_amonut AS pk -- 盘亏差异
        ,num.total_more_amonut AS py -- 盘盈差异
        ,num.total_less_amonut + num.total_more_amonut AS pypk
        ,GETDATE() AS etl_time
FROM(
    -- 存储全量门店信息
    SELECT pos_store_id -- pos门店id
            ,store_code -- 门店名称
            ,store_name -- 门店编码
            ,manager_fmy_name -- 管理家族长姓名
            ,manager_region_name -- 管理大区姓名
            ,manager_name -- 店经理姓名
            ,store_status_code -- 营业状态
            ,city_name -- 城市名称
    FROM cmdm.dim_pub_store_basic 
    WHERE ds = '${bizdate}'
        AND store_type = '大陆' 
        AND store_name NOT IN(
            '商洛一店',
            '宝鸡二店',
            '临汾一店')
)main
LEFT OUTER JOIN(
SELECT  temp.shop_id
        ,temp1.parent_category_name
        ,temp.material_code
        ,temp.material_name
        ,temp.material_unit
        ,ROUND(
              SUM(
                  CASE    WHEN temp.total_change_amonut < 0 THEN total_change_amonut
                          ELSE 0
                  END
              )
        ,2) AS total_less_amonut -- 盘亏差异
        ,ROUND(
              SUM(
                  CASE    WHEN temp.total_change_amonut > 0 THEN total_change_amonut
                          ELSE 0
                  END
              )
        ,2) AS total_more_amonut -- 盘盈差异
FROM    (
            SELECT  shop_id
                    ,material_code
                    ,SUM(CAST(change_amount AS DOUBLE)) AS total_change_amonut -- 总盘亏盘盈(变化量)
                    ,material_unit --单位名称
                    ,material_name
            FROM    udi.ods_chain_scm_inventory_count_details_df
            WHERE   ds = MAX_PT('udi.ods_chain_scm_inventory_count_details_df')
            AND     REPLACE(SUBSTR(inventory_date,1,10),'-','') = TO_CHAR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'),1,'dd'),'yyyymmdd')
            GROUP BY shop_id
                     ,material_code
                     ,material_unit
                     ,material_name
        ) temp
INNER JOIN  (
                -- 只关注酒水差异
                SELECT  material_code
                        ,parent_category_id
                        ,parent_category_name
                FROM    udi.ods_chain_scm_material_category_rel_df
                WHERE   ds = MAX_PT('udi.ods_chain_scm_material_category_rel_df')
                AND     parent_category_id = 'C25A97FCD00000008E0000000035700A'
                AND     material_code NOT IN ('4028846','4018490','4733334','4026907','4030353','4025630','4027826','4769583','4021261','4025632','4039133')
            ) temp1
ON      temp.material_code = temp1.material_code
GROUP BY temp.shop_id
         ,temp1.parent_category_name
         ,temp.material_code
         ,temp.material_name
         ,temp.material_unit
)num 
ON main.pos_store_id = num.shop_id
LEFT OUTER JOIN(
    SELECT store_name,no_check_date
    FROM udi.manual_no_check_store -- 关联剔除不盘点门店配置信息
    WHERE ds = '19700101' AND no_check_date = TO_CHAR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'),1,'dd'),'yyyymmdd')  
)manual
ON main.store_name = manual.store_name