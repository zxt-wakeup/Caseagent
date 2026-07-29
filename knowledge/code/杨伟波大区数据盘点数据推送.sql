--odps sql 
--********************************************************************--
--创建时间:2023-05-16 16:21:09
--创建者:孙文润 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

SELECT store.store_name,store.manager_name,store.manager_fmy_name
                    ,ROUND(SUM(CASE 
                            WHEN temp.total_change_amonut <0 THEN total_change_amonut
                            ELSE 0
                         END),2) AS total_change_amonut -- 盘亏差异
            FROM(
                SELECT shop_id
                        ,shop_name
                        ,material_code
                        ,SUM(CAST(change_amount AS DOUBLE)) AS total_change_amonut -- 总盘亏盘盈(变化量)
                FROM udi.ods_chain_scm_inventory_count_details_df
                WHERE ds = MAX_PT('udi.ods_chain_scm_inventory_count_details_df')
                    AND REPLACE(SUBSTR(inventory_date,1,10),'-','') = '20230516'
                    and shop_name NOT IN(
            '商洛一店',
            '宝鸡二店',
            '临汾一店',
            '彬州一店')
                    AND shop_name NOT IN (SELECT store_name
                                            FROM alg_prd.ods_jxc_notinfo_store_df
                                        WHERE ds = MAX_PT('alg_prd.ods_jxc_notinfo_store_df'))
                GROUP BY shop_id
                        ,shop_name
                        ,material_code
            )temp
            INNER JOIN(
                -- 只关注酒水差异
                SELECT material_code
                        ,parent_category_id
                        ,parent_category_name
                FROM udi.ods_chain_scm_material_category_rel_df
                WHERE ds = max_pt('udi.ods_chain_scm_material_category_rel_df')
                    AND parent_category_id = 'C25A97FCD00000008E0000000035700A'
                    AND material_code NOT IN('4028846','4018490','4733334','4026907','4030353','4025630','4027826','4769583','4021261')
            )temp1
            ON temp.material_code = temp1.material_code
            LEFT OUTER JOIN(
                SELECT store_name,pos_store_id,manager_name,manager_fmy_name,manager_region_name
                FROM cmdm.dim_pub_store_basic 
                WHERE ds = MAX_PT('cmdm.dim_pub_store_basic ')
            )store
            ON temp.shop_id = store.pos_store_id
            WHERE store.manager_region_name = '杨伟波'
            GROUP BY store.store_name,
                   store.manager_name,
                   store.manager_fmy_name
            ORDER BY total_change_amonut DESC
;

----0511至今未盘点数据
SELECT adb_time,store_name,manager_name,manager_fmy_name,manager_region_name
FROM uds.ads_itm_region_inventory_log_di
WHERE ds >= 20230503
  AND inventory_material_list is null 
  AND manager_region_name = '朱小林'
;