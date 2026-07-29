---inputData.inputTarInvThreshold
----
with base as (
            select get_json_object(config_values_json, '$.c12') as c12,get_json_object(config_values_json, '$.categotyDtos') as categotyDtos,get_json_object(config_values_json, '$.materialDtos') as materialDtos,get_json_object(config_values_json, '$.priority') as priority,get_json_object(config_values_json, '$.effective') as effective,get_json_object(config_values_json, '$.maxTargetInventory') as maxTargetInventory,get_json_object(config_values_json, '$.minTargetInventory') as minTargetInventory,get_json_object(config_values_json, '$.a1') as a1,get_json_object(config_values_json, '$.a2') as a2,get_json_object(config_values_json, '$.a3') as a3,get_json_object(config_values_json, '$.a4') as a4,get_json_object(config_values_json, '$.b11') as b11,get_json_object(config_values_json, '$.b12') as b12,get_json_object(config_values_json, '$.b21') as b21,get_json_object(config_values_json, '$.b22') as b22,get_json_object(config_values_json, '$.c11') as c11,get_json_object(config_values_json, '$.shopDtos') as shopDtos
            from alg_prd.src_scm_config_field_value_group
            where ds=max_pt('alg_prd.src_scm_config_field_value_group')  and config_id in (select id from alg_prd.src_scm_config_field_type where ds =max_pt('alg_prd.src_scm_config_field_type')  and config_code='tarinvthreshold')
            and status = 0
            and  get_json_object(config_values_json, '$.status') = '0')
        ,split_data as (select a.c12 as c12, replace(replace(replace(substring_index(substring_index(a.categotyDtos, ',', t2.help_topic_id-10000 ), ',', - 1),'"',''),'[',''),']','') as category_id, replace(replace(replace(substring_index(substring_index(a.materialDtos, ',', t3.help_topic_id-10000 ), ',', - 1),'"',''),'[',''),']','') as material_code, a.priority as priority, a.effective as effective, a.maxTargetInventory as maxTargetInventory, a.minTargetInventory as minTargetInventory, a.a1 as a1, a.a2 as a2, a.a3 as a3, a.a4 as a4, a.b11 as b11, a.b12 as b12, a.b21 as b21, a.b22 as b22, a.c11 as c11, replace(replace(replace(substring_index(substring_index(a.shopDtos, ',', t17.help_topic_id-10000 ), ',', - 1),'"',''),'[',''),']','') as store_code FROM (select *,'1' as tag from base) a  INNER JOIN (select *,'1' as tag from alg_prd.src_bi_tab_help_topic where ds= max_pt('alg_prd.src_bi_tab_help_topic')) t2 ON  a.tag = t2.tag and (t2.help_topic_id-10000) <= (length(a.categotyDtos) - length(REPLACE(a.categotyDtos, ',', '')) + 1) INNER JOIN (select *,'1' as tag from alg_prd.src_bi_tab_help_topic where ds= max_pt('alg_prd.src_bi_tab_help_topic')) t3 ON  a.tag = t3.tag and (t3.help_topic_id-10000) <= (length(a.materialDtos) - length(REPLACE(a.materialDtos, ',', '')) + 1) INNER JOIN (select *,'1' as tag from alg_prd.src_bi_tab_help_topic where ds= max_pt('alg_prd.src_bi_tab_help_topic')) t17 ON  a.tag = t17.tag and (t17.help_topic_id-10000) <= (length(a.shopDtos) - length(REPLACE(a.shopDtos, ',', '')) + 1) )
,order_base as (
            SELECT 
            pos_store_id as store_code,
            shop_name,
            material_code,
            material_name,
            category_name,
            parent_category_name,
            category_id
            FROM 
            (SELECT
                  pos_store_id,
                  shop_name,
                  material_code,
                  material_name,
                  category_id,
                  category_name,
                  parent_category_id,
                  parent_category_name,
                  material_base_unit_code,
                  material_base_unit_name,
                  stock_days,
                  work_time,
                  ds
                 FROM alg_prd.ads_openstore_material_df
                 WHERE ds = max_pt('alg_prd.ads_openstore_material_df'))
        GROUP BY  pos_store_id,shop_name,material_code,material_name,category_name,parent_category_name,category_id
        )
        , join_data1 as (SELECT t.*,a.priority ,a.c12 as c_1_2,a.maxTargetInventory as max_target_inventory,a.minTargetInventory as min_target_inventory,a.a1 as a_1,a.a2 as a_2,a.a3 as a_3,a.a4 as a_4,a.b11 as b_1_1,a.b12 as b_1_2,a.b21 as b_2_1,a.b22 as b_2_2,a.c11 as c_1_1 FROM  (select *,'1' as tag from split_data) a INNER JOIN (select *,'1' as tag from order_base) t ON a.tag=t.tag and  (TRIM(a.store_code) = TRIM(t.store_code)) AND  (TRIM(a.material_code) = TRIM(t.material_code)))
, join_data2 as (SELECT t.*,a.priority ,a.c12 as c_1_2,a.maxTargetInventory as max_target_inventory,a.minTargetInventory as min_target_inventory,a.a1 as a_1,a.a2 as a_2,a.a3 as a_3,a.a4 as a_4,a.b11 as b_1_1,a.b12 as b_1_2,a.b21 as b_2_1,a.b22 as b_2_2,a.c11 as c_1_1 FROM  (select *,'1' as tag from split_data) a INNER JOIN (select *,'1' as tag from order_base) t ON a.tag=t.tag and   (TRIM(a.store_code) = '*' ) AND  (TRIM(a.category_id) = '*' ) AND  (TRIM(a.material_code) = '*' ))
, join_data3 as (SELECT t.*,a.priority ,a.c12 as c_1_2,a.maxTargetInventory as max_target_inventory,a.minTargetInventory as min_target_inventory,a.a1 as a_1,a.a2 as a_2,a.a3 as a_3,a.a4 as a_4,a.b11 as b_1_1,a.b12 as b_1_2,a.b21 as b_2_1,a.b22 as b_2_2,a.c11 as c_1_1 FROM  (select *,'1' as tag from split_data) a INNER JOIN (select *,'1' as tag from order_base) t ON a.tag=t.tag and  (TRIM(a.store_code) = '*' ) AND  (TRIM(a.material_code) = TRIM(t.material_code)))
, join_data4 as (SELECT t.*,a.priority ,a.c12 as c_1_2,a.maxTargetInventory as max_target_inventory,a.minTargetInventory as min_target_inventory,a.a1 as a_1,a.a2 as a_2,a.a3 as a_3,a.a4 as a_4,a.b11 as b_1_1,a.b12 as b_1_2,a.b21 as b_2_1,a.b22 as b_2_2,a.c11 as c_1_1 FROM  (select *,'1' as tag from split_data) a INNER JOIN (select *,'1' as tag from order_base) t ON a.tag=t.tag and  (TRIM(a.store_code) = TRIM(t.store_code)) AND  (TRIM(a.category_id) = '*' ) AND  (TRIM(a.material_code) = '*'))
, join_data5 as (SELECT t.*,a.priority ,a.c12 as c_1_2,a.maxTargetInventory as max_target_inventory,a.minTargetInventory as min_target_inventory,a.a1 as a_1,a.a2 as a_2,a.a3 as a_3,a.a4 as a_4,a.b11 as b_1_1,a.b12 as b_1_2,a.b21 as b_2_1,a.b22 as b_2_2,a.c11 as c_1_1 FROM  (select *,'1' as tag from split_data) a INNER JOIN (select *,'1' as tag from order_base) t ON a.tag=t.tag and  (TRIM(a.store_code) = '*') AND  (TRIM(a.category_id) = TRIM(t.category_id)) AND  (TRIM(a.material_code) = '*'))
, join_data6 as (SELECT t.*,a.priority ,a.c12 as c_1_2,a.maxTargetInventory as max_target_inventory,a.minTargetInventory as min_target_inventory,a.a1 as a_1,a.a2 as a_2,a.a3 as a_3,a.a4 as a_4,a.b11 as b_1_1,a.b12 as b_1_2,a.b21 as b_2_1,a.b22 as b_2_2,a.c11 as c_1_1 FROM  (select *,'1' as tag from split_data) a INNER JOIN (select *,'1' as tag from order_base) t ON a.tag=t.tag and  (TRIM(a.store_code) = TRIM(t.store_code)) AND  (TRIM(a.category_id) = TRIM(t.category_id)) AND  (TRIM(a.material_code) = '*'))
,inputTarInvThreshold as (
    select *, ROW_NUMBER() OVER (
      PARTITION BY shop_name, material_code 
      ORDER BY priority DESC
    ) AS rn from (SELECT * FROM join_data1
	                UNION 
                SELECT * FROM join_data2
	                UNION
                SELECT  * FROM join_data3
	                UNION 
                SELECT  * FROM join_data4
                    UNION 
                SELECT  * FROM join_data5
                    UNION 
                SELECT  * FROM join_data6))
select * from inputTarInvThreshold WHERE rn=1;


---- inputPrimersHood  + json拼接
with base as (
            select get_json_object(config_values_json, '$.invLowNum') as invLowNum,get_json_object(config_values_json, '$.categotyDtos') as categotyDtos,get_json_object(config_values_json, '$.materialDtos') as materialDtos,get_json_object(config_values_json, '$.priority') as priority,get_json_object(config_values_json, '$.effective') as effective,get_json_object(config_values_json, '$.strategyBranch') as strategyBranch,get_json_object(config_values_json, '$.isParameter') as isParameter,get_json_object(config_values_json, '$.invNormalMinZz') as invNormalMinZz,get_json_object(config_values_json, '$.invNormalMaxZz') as invNormalMaxZz,get_json_object(config_values_json, '$.invHighGrade') as invHighGrade,get_json_object(config_values_json, '$.invHighNum') as invHighNum,get_json_object(config_values_json, '$.invLowGrade') as invLowGrade,get_json_object(config_values_json, '$.shopDtos') as shopDtos
            from alg_prd.src_scm_config_field_value_group
            where ds=max_pt('alg_prd.src_scm_config_field_value_group')  and config_id in (select id from alg_prd.src_scm_config_field_type where ds =max_pt('alg_prd.src_scm_config_field_type')  and config_code='primersddclxs')
            and status = 0
            and  get_json_object(config_values_json, '$.status') = '0')
        ,split_data as (select a.invLowNum as invLowNum, replace(replace(replace(substring_index(substring_index(a.categotyDtos, ',', t2.help_topic_id-10000 ), ',', - 1),'"',''),'[',''),']','') as category_id, replace(replace(replace(substring_index(substring_index(a.materialDtos, ',', t3.help_topic_id-10000 ), ',', - 1),'"',''),'[',''),']','') as material_code, a.priority as priority, a.effective as effective, a.strategyBranch as strategyBranch, a.isParameter as isParameter, a.invNormalMinZz as invNormalMinZz, a.invNormalMaxZz as invNormalMaxZz, a.invHighGrade as invHighGrade, a.invHighNum as invHighNum, a.invLowGrade as invLowGrade, replace(replace(replace(substring_index(substring_index(a.shopDtos, ',', t13.help_topic_id-10000 ), ',', - 1),'"',''),'[',''),']','') as store_code FROM (select *,'1' as tag from base) a  INNER JOIN (select *,'1' as tag from alg_prd.src_bi_tab_help_topic where ds= max_pt('alg_prd.src_bi_tab_help_topic')) t2 ON  a.tag = t2.tag and (t2.help_topic_id-10000) <= (length(a.categotyDtos) - length(REPLACE(a.categotyDtos, ',', '')) + 1) INNER JOIN (select *,'1' as tag from alg_prd.src_bi_tab_help_topic where ds= max_pt('alg_prd.src_bi_tab_help_topic')) t3 ON  a.tag = t3.tag and (t3.help_topic_id-10000) <= (length(a.materialDtos) - length(REPLACE(a.materialDtos, ',', '')) + 1) INNER JOIN (select *,'1' as tag from alg_prd.src_bi_tab_help_topic where ds= max_pt('alg_prd.src_bi_tab_help_topic')) t13 ON  a.tag = t13.tag and (t13.help_topic_id-10000) <= (length(a.shopDtos) - length(REPLACE(a.shopDtos, ',', '')) + 1) )
,
        order_base as (
            SELECT 
            pos_store_id as store_code,
            shop_name,
            material_code,
            material_name,
            category_name,
            parent_category_name,
            category_id
            FROM 
            (SELECT
                  pos_store_id,
                  shop_name,
                  material_code,
                  material_name,
                  category_id,
                  category_name,
                  parent_category_id,
                  parent_category_name,
                  material_base_unit_code,
                  material_base_unit_name,
                  stock_days,
                  work_time,
                  ds
                 FROM alg_prd.ads_openstore_material_df
                 WHERE ds = max_pt('alg_prd.ads_openstore_material_df'))
        GROUP BY  pos_store_id,shop_name,material_code,material_name,category_name,parent_category_name,category_id
        )
        , join_data1 as (SELECT t.*,a.priority ,a.invLowNum as inv_low_num,a.strategyBranch as strategy_branch,a.isParameter as is_parameter,a.invNormalMinZz as inv_normal_min_zz,a.invNormalMaxZz as inv_normal_max_zz,a.invHighGrade as inv_high_grade,a.invHighNum as inv_high_num,a.invLowGrade as inv_low_grade FROM  (select *,'1' as tag from split_data) a INNER JOIN (select *,'1' as tag from order_base) t ON a.tag=t.tag and  (TRIM(a.store_code) = TRIM(t.store_code)) AND  (TRIM(a.material_code) = TRIM(t.material_code)))
, join_data2 as (SELECT t.*,a.priority ,a.invLowNum as inv_low_num,a.strategyBranch as strategy_branch,a.isParameter as is_parameter,a.invNormalMinZz as inv_normal_min_zz,a.invNormalMaxZz as inv_normal_max_zz,a.invHighGrade as inv_high_grade,a.invHighNum as inv_high_num,a.invLowGrade as inv_low_grade FROM  (select *,'1' as tag from split_data) a INNER JOIN (select *,'1' as tag from order_base) t ON a.tag=t.tag and   (TRIM(a.store_code) = '*' ) AND  (TRIM(a.category_id) = '*' ) AND  (TRIM(a.material_code) = '*' ))
, join_data3 as (SELECT t.*,a.priority ,a.invLowNum as inv_low_num,a.strategyBranch as strategy_branch,a.isParameter as is_parameter,a.invNormalMinZz as inv_normal_min_zz,a.invNormalMaxZz as inv_normal_max_zz,a.invHighGrade as inv_high_grade,a.invHighNum as inv_high_num,a.invLowGrade as inv_low_grade FROM  (select *,'1' as tag from split_data) a INNER JOIN (select *,'1' as tag from order_base) t ON a.tag=t.tag and  (TRIM(a.store_code) = '*' ) AND  (TRIM(a.material_code) = TRIM(t.material_code)))
, join_data4 as (SELECT t.*,a.priority ,a.invLowNum as inv_low_num,a.strategyBranch as strategy_branch,a.isParameter as is_parameter,a.invNormalMinZz as inv_normal_min_zz,a.invNormalMaxZz as inv_normal_max_zz,a.invHighGrade as inv_high_grade,a.invHighNum as inv_high_num,a.invLowGrade as inv_low_grade FROM  (select *,'1' as tag from split_data) a INNER JOIN (select *,'1' as tag from order_base) t ON a.tag=t.tag and  (TRIM(a.store_code) = TRIM(t.store_code)) AND  (TRIM(a.category_id) = '*' ) AND  (TRIM(a.material_code) = '*'))
, join_data5 as (SELECT t.*,a.priority ,a.invLowNum as inv_low_num,a.strategyBranch as strategy_branch,a.isParameter as is_parameter,a.invNormalMinZz as inv_normal_min_zz,a.invNormalMaxZz as inv_normal_max_zz,a.invHighGrade as inv_high_grade,a.invHighNum as inv_high_num,a.invLowGrade as inv_low_grade FROM  (select *,'1' as tag from split_data) a INNER JOIN (select *,'1' as tag from order_base) t ON a.tag=t.tag and  (TRIM(a.store_code) = '*') AND  (TRIM(a.category_id) = TRIM(t.category_id)) AND  (TRIM(a.material_code) = '*'))
, join_data6 as (SELECT t.*,a.priority ,a.invLowNum as inv_low_num,a.strategyBranch as strategy_branch,a.isParameter as is_parameter,a.invNormalMinZz as inv_normal_min_zz,a.invNormalMaxZz as inv_normal_max_zz,a.invHighGrade as inv_high_grade,a.invHighNum as inv_high_num,a.invLowGrade as inv_low_grade FROM  (select *,'1' as tag from split_data) a INNER JOIN (select *,'1' as tag from order_base) t ON a.tag=t.tag and  (TRIM(a.store_code) = TRIM(t.store_code)) AND  (TRIM(a.category_id) = TRIM(t.category_id)) AND  (TRIM(a.material_code) = '*'))
,
inputPrimersHood as (
    select *, ROW_NUMBER() OVER (
      PARTITION BY shop_name, material_code 
      ORDER BY priority DESC
    ) AS rn from (SELECT * FROM join_data1
	                UNION 
                SELECT * FROM join_data2
	                UNION
                SELECT  * FROM join_data3
	                UNION 
                SELECT  * FROM join_data4
                    UNION 
                SELECT  * FROM join_data5
                    UNION 
                SELECT  * FROM join_data6))
SELECT 
    shop_name,
    material_code,
    to_json(
        named_struct(
            'strategy_branch', strategy_branch,
            'is_parameter', is_parameter,
            'inv_normal_min_zz', inv_normal_min_zz,
            'inv_normal_max_zz', inv_normal_max_zz,
            'inv_high_grade', inv_high_grade,
            'inv_high_num', inv_high_num,
            'inv_low_grade', inv_low_grade,
            'inv_low_num', inv_low_num
        )
    ) AS primers_hood_json
FROM 
    inputPrimersHood where rn=1;


--- inputForzenHood
with base as (
            select get_json_object(config_values_json, '$.upperCoefficients') as upperCoefficients,get_json_object(config_values_json, '$.effective') as effective,get_json_object(config_values_json, '$.shopDtos') as shopDtos,get_json_object(config_values_json, '$.categotyDtos') as categotyDtos,get_json_object(config_values_json, '$.materialDtos') as materialDtos,get_json_object(config_values_json, '$.lowerCoefficient1') as lowerCoefficient1,get_json_object(config_values_json, '$.lowerCoefficient2') as lowerCoefficient2,get_json_object(config_values_json, '$.lowerCoefficient3') as lowerCoefficient3,get_json_object(config_values_json, '$.lowerCoefficients') as lowerCoefficients,get_json_object(config_values_json, '$.upperCoefficient1') as upperCoefficient1,get_json_object(config_values_json, '$.upperCoefficient2') as upperCoefficient2,get_json_object(config_values_json, '$.upperCoefficient3') as upperCoefficient3,get_json_object(config_values_json, '$.priority') as priority
            from alg_prd.src_scm_config_field_value_group
            where ds=max_pt('alg_prd.src_scm_config_field_value_group')  and config_id in (select id from alg_prd.src_scm_config_field_type where ds =max_pt('alg_prd.src_scm_config_field_type')  and config_code='frozencoefficient')
            and status = 0
            and  get_json_object(config_values_json, '$.status') = '0')
        ,split_data as (select a.upperCoefficients as upperCoefficients, a.effective as effective, replace(replace(replace(substring_index(substring_index(a.shopDtos, ',', t3.help_topic_id-10000 ), ',', - 1),'"',''),'[',''),']','') as store_code, replace(replace(replace(substring_index(substring_index(a.categotyDtos, ',', t4.help_topic_id-10000 ), ',', - 1),'"',''),'[',''),']','') as category_id, replace(replace(replace(substring_index(substring_index(a.materialDtos, ',', t5.help_topic_id-10000 ), ',', - 1),'"',''),'[',''),']','') as material_code, a.lowerCoefficient1 as lowerCoefficient1, a.lowerCoefficient2 as lowerCoefficient2, a.lowerCoefficient3 as lowerCoefficient3, a.lowerCoefficients as lowerCoefficients, a.upperCoefficient1 as upperCoefficient1, a.upperCoefficient2 as upperCoefficient2, a.upperCoefficient3 as upperCoefficient3, a.priority as priority FROM (select *,'1' as tag from base) a  INNER JOIN (select *,'1' as tag from alg_prd.src_bi_tab_help_topic where ds= max_pt('alg_prd.src_bi_tab_help_topic')) t3 ON  a.tag = t3.tag and (t3.help_topic_id-10000) <= (length(a.shopDtos) - length(REPLACE(a.shopDtos, ',', '')) + 1) INNER JOIN (select *,'1' as tag from alg_prd.src_bi_tab_help_topic where ds= max_pt('alg_prd.src_bi_tab_help_topic')) t4 ON  a.tag = t4.tag and (t4.help_topic_id-10000) <= (length(a.categotyDtos) - length(REPLACE(a.categotyDtos, ',', '')) + 1) INNER JOIN (select *,'1' as tag from alg_prd.src_bi_tab_help_topic where ds= max_pt('alg_prd.src_bi_tab_help_topic')) t5 ON  a.tag = t5.tag and (t5.help_topic_id-10000) <= (length(a.materialDtos) - length(REPLACE(a.materialDtos, ',', '')) + 1) )
,
        order_base as (
            SELECT 
            pos_store_id as store_code,
            shop_name,
            material_code,
            material_name,
            category_name,
            parent_category_name,
            category_id
            FROM 
            (SELECT
                  pos_store_id,
                  shop_name,
                  material_code,
                  material_name,
                  category_id,
                  category_name,
                  parent_category_id,
                  parent_category_name,
                  material_base_unit_code,
                  material_base_unit_name,
                  stock_days,
                  work_time,
                  ds
                 FROM alg_prd.ads_openstore_material_df
                 WHERE ds = max_pt('alg_prd.ads_openstore_material_df'))
        GROUP BY  pos_store_id,shop_name,material_code,material_name,category_name,parent_category_name,category_id
        )
        , join_data1 as (SELECT t.*,a.priority ,a.upperCoefficients as upper_coefficients,a.lowerCoefficient1 as lower_coefficient_1,a.lowerCoefficient2 as lower_coefficient_2,a.lowerCoefficient3 as lower_coefficient_3,a.lowerCoefficients as lower_coefficients,a.upperCoefficient1 as upper_coefficient_1,a.upperCoefficient2 as upper_coefficient_2,a.upperCoefficient3 as upper_coefficient_3 FROM  (select *,'1' as tag from split_data) a INNER JOIN (select *,'1' as tag from order_base) t ON a.tag=t.tag and  (TRIM(a.store_code) = TRIM(t.store_code)) AND  (TRIM(a.material_code) = TRIM(t.material_code)))
, join_data2 as (SELECT t.*,a.priority ,a.upperCoefficients as upper_coefficients,a.lowerCoefficient1 as lower_coefficient_1,a.lowerCoefficient2 as lower_coefficient_2,a.lowerCoefficient3 as lower_coefficient_3,a.lowerCoefficients as lower_coefficients,a.upperCoefficient1 as upper_coefficient_1,a.upperCoefficient2 as upper_coefficient_2,a.upperCoefficient3 as upper_coefficient_3 FROM  (select *,'1' as tag from split_data) a INNER JOIN (select *,'1' as tag from order_base) t ON a.tag=t.tag and   (TRIM(a.store_code) = '*' ) AND  (TRIM(a.category_id) = '*' ) AND  (TRIM(a.material_code) = '*' ))
, join_data3 as (SELECT t.*,a.priority ,a.upperCoefficients as upper_coefficients,a.lowerCoefficient1 as lower_coefficient_1,a.lowerCoefficient2 as lower_coefficient_2,a.lowerCoefficient3 as lower_coefficient_3,a.lowerCoefficients as lower_coefficients,a.upperCoefficient1 as upper_coefficient_1,a.upperCoefficient2 as upper_coefficient_2,a.upperCoefficient3 as upper_coefficient_3 FROM  (select *,'1' as tag from split_data) a INNER JOIN (select *,'1' as tag from order_base) t ON a.tag=t.tag and  (TRIM(a.store_code) = '*' ) AND  (TRIM(a.material_code) = TRIM(t.material_code)))
, join_data4 as (SELECT t.*,a.priority ,a.upperCoefficients as upper_coefficients,a.lowerCoefficient1 as lower_coefficient_1,a.lowerCoefficient2 as lower_coefficient_2,a.lowerCoefficient3 as lower_coefficient_3,a.lowerCoefficients as lower_coefficients,a.upperCoefficient1 as upper_coefficient_1,a.upperCoefficient2 as upper_coefficient_2,a.upperCoefficient3 as upper_coefficient_3 FROM  (select *,'1' as tag from split_data) a INNER JOIN (select *,'1' as tag from order_base) t ON a.tag=t.tag and  (TRIM(a.store_code) = TRIM(t.store_code)) AND  (TRIM(a.category_id) = '*' ) AND  (TRIM(a.material_code) = '*'))
, join_data5 as (SELECT t.*,a.priority ,a.upperCoefficients as upper_coefficients,a.lowerCoefficient1 as lower_coefficient_1,a.lowerCoefficient2 as lower_coefficient_2,a.lowerCoefficient3 as lower_coefficient_3,a.lowerCoefficients as lower_coefficients,a.upperCoefficient1 as upper_coefficient_1,a.upperCoefficient2 as upper_coefficient_2,a.upperCoefficient3 as upper_coefficient_3 FROM  (select *,'1' as tag from split_data) a INNER JOIN (select *,'1' as tag from order_base) t ON a.tag=t.tag and  (TRIM(a.store_code) = '*') AND  (TRIM(a.category_id) = TRIM(t.category_id)) AND  (TRIM(a.material_code) = '*'))
, join_data6 as (SELECT t.*,a.priority ,a.upperCoefficients as upper_coefficients,a.lowerCoefficient1 as lower_coefficient_1,a.lowerCoefficient2 as lower_coefficient_2,a.lowerCoefficient3 as lower_coefficient_3,a.lowerCoefficients as lower_coefficients,a.upperCoefficient1 as upper_coefficient_1,a.upperCoefficient2 as upper_coefficient_2,a.upperCoefficient3 as upper_coefficient_3 FROM  (select *,'1' as tag from split_data) a INNER JOIN (select *,'1' as tag from order_base) t ON a.tag=t.tag and  (TRIM(a.store_code) = TRIM(t.store_code)) AND  (TRIM(a.category_id) = TRIM(t.category_id)) AND  (TRIM(a.material_code) = '*'))
,inputForzenHood as (
    select *, ROW_NUMBER() OVER (
      PARTITION BY shop_name, material_code 
      ORDER BY priority DESC
    ) AS rn from (SELECT * FROM join_data1
	                UNION 
                SELECT * FROM join_data2
	                UNION
                SELECT  * FROM join_data3
	                UNION 
                SELECT  * FROM join_data4
                    UNION 
                SELECT  * FROM join_data5
                    UNION 
                SELECT  * FROM join_data6))
        select 
            store_code,
            shop_name,
            material_code,
            material_name,
            category_name,
            parent_category_name,
            category_id,
            priority,
            upper_coefficients,
            lower_coefficient_1,
            lower_coefficient_2,
            lower_coefficient_3,
            lower_coefficients,
            upper_coefficient_1,
            upper_coefficient_2,
            upper_coefficient_3
        from inputForzenHood where rn=1;
;
----specround
with base as (
            select get_json_object(config_values_json, '$.shopDtos') as shopDtos,get_json_object(config_values_json, '$.categotyDtos') as categotyDtos,get_json_object(config_values_json, '$.materialDtos') as materialDtos,get_json_object(config_values_json, '$.priority') as priority,get_json_object(config_values_json, '$.effective') as effective,get_json_object(config_values_json, '$.roundUnitCode') as roundUnitCode,get_json_object(config_values_json, '$.roundSafe') as roundSafe,get_json_object(config_values_json, '$.roundThreshold') as roundThreshold
            from alg_prd.src_scm_config_field_value_group
            where ds=max_pt('alg_prd.src_scm_config_field_value_group')  and config_id in (select id from alg_prd.src_scm_config_field_type where ds =max_pt('alg_prd.src_scm_config_field_type')  and config_code='specround')
            and status = 0
            and  get_json_object(config_values_json, '$.status') = '0')
        ,split_data as (select replace(replace(replace(substring_index(substring_index(a.shopDtos, ',', t1.help_topic_id-10000 ), ',', - 1),'"',''),'[',''),']','') as store_code, replace(replace(replace(substring_index(substring_index(a.categotyDtos, ',', t2.help_topic_id-10000 ), ',', - 1),'"',''),'[',''),']','') as category_id, replace(replace(replace(substring_index(substring_index(a.materialDtos, ',', t3.help_topic_id-10000 ), ',', - 1),'"',''),'[',''),']','') as material_code, a.priority as priority, a.effective as effective, a.roundUnitCode as roundUnitCode, a.roundSafe as roundSafe, a.roundThreshold as roundThreshold FROM (select *,'1' as tag from base) a  INNER JOIN (select *,'1' as tag from alg_prd.src_bi_tab_help_topic where ds= max_pt('alg_prd.src_bi_tab_help_topic')) t1 ON  a.tag = t1.tag and (t1.help_topic_id-10000) <= (length(a.shopDtos) - length(REPLACE(a.shopDtos, ',', '')) + 1) INNER JOIN (select *,'1' as tag from alg_prd.src_bi_tab_help_topic where ds= max_pt('alg_prd.src_bi_tab_help_topic')) t2 ON  a.tag = t2.tag and (t2.help_topic_id-10000) <= (length(a.categotyDtos) - length(REPLACE(a.categotyDtos, ',', '')) + 1) INNER JOIN (select *,'1' as tag from alg_prd.src_bi_tab_help_topic where ds= max_pt('alg_prd.src_bi_tab_help_topic')) t3 ON  a.tag = t3.tag and (t3.help_topic_id-10000) <= (length(a.materialDtos) - length(REPLACE(a.materialDtos, ',', '')) + 1) )
,
        order_base as (
            SELECT 
            pos_store_id as store_code,
            shop_name,
            material_code,
            material_name,
            category_name,
            parent_category_name,
            category_id
            FROM 
            (SELECT
                  pos_store_id,
                  shop_name,
                  material_code,
                  material_name,
                  category_id,
                  category_name,
                  parent_category_id,
                  parent_category_name,
                  material_base_unit_code,
                  material_base_unit_name,
                  stock_days,
                  work_time,
                  ds
                 FROM alg_prd.ads_openstore_material_df
                 WHERE ds = max_pt('alg_prd.ads_openstore_material_df'))
        GROUP BY  pos_store_id,shop_name,material_code,material_name,category_name,parent_category_name,category_id
        )
        , join_data1 as (SELECT t.*,a.priority ,a.roundUnitCode as round_unit_code,a.roundSafe as round_safe,a.roundThreshold as round_threshold FROM  (select *,'1' as tag from split_data) a INNER JOIN (select *,'1' as tag from order_base) t ON a.tag=t.tag and  (TRIM(a.store_code) = TRIM(t.store_code)) AND  (TRIM(a.material_code) = TRIM(t.material_code)))
, join_data2 as (SELECT t.*,a.priority ,a.roundUnitCode as round_unit_code,a.roundSafe as round_safe,a.roundThreshold as round_threshold FROM  (select *,'1' as tag from split_data) a INNER JOIN (select *,'1' as tag from order_base) t ON a.tag=t.tag and   (TRIM(a.store_code) = '*' ) AND  (TRIM(a.category_id) = '*' ) AND  (TRIM(a.material_code) = '*' ))
, join_data3 as (SELECT t.*,a.priority ,a.roundUnitCode as round_unit_code,a.roundSafe as round_safe,a.roundThreshold as round_threshold FROM  (select *,'1' as tag from split_data) a INNER JOIN (select *,'1' as tag from order_base) t ON a.tag=t.tag and  (TRIM(a.store_code) = '*' ) AND  (TRIM(a.material_code) = TRIM(t.material_code)))
, join_data4 as (SELECT t.*,a.priority ,a.roundUnitCode as round_unit_code,a.roundSafe as round_safe,a.roundThreshold as round_threshold FROM  (select *,'1' as tag from split_data) a INNER JOIN (select *,'1' as tag from order_base) t ON a.tag=t.tag and  (TRIM(a.store_code) = TRIM(t.store_code)) AND  (TRIM(a.category_id) = '*' ) AND  (TRIM(a.material_code) = '*'))
, join_data5 as (SELECT t.*,a.priority ,a.roundUnitCode as round_unit_code,a.roundSafe as round_safe,a.roundThreshold as round_threshold FROM  (select *,'1' as tag from split_data) a INNER JOIN (select *,'1' as tag from order_base) t ON a.tag=t.tag and  (TRIM(a.store_code) = '*') AND  (TRIM(a.category_id) = TRIM(t.category_id)) AND  (TRIM(a.material_code) = '*'))
, join_data6 as (SELECT t.*,a.priority ,a.roundUnitCode as round_unit_code,a.roundSafe as round_safe,a.roundThreshold as round_threshold FROM  (select *,'1' as tag from split_data) a INNER JOIN (select *,'1' as tag from order_base) t ON a.tag=t.tag and  (TRIM(a.store_code) = TRIM(t.store_code)) AND  (TRIM(a.category_id) = TRIM(t.category_id)) AND  (TRIM(a.material_code) = '*'))
,specround as (
    select *, ROW_NUMBER() OVER (
      PARTITION BY shop_name, material_code 
      ORDER BY priority DESC
    ) AS rn from (SELECT * FROM join_data1
	                UNION 
                SELECT * FROM join_data2
	                UNION
                SELECT  * FROM join_data3
	                UNION 
                SELECT  * FROM join_data4
                    UNION 
                SELECT  * FROM join_data5
                    UNION 
                SELECT  * FROM join_data6))
    select 
        store_code,
        shop_name,
        material_code,
        material_name,
        category_name,
        parent_category_name,
        category_id,
        priority,
        round_unit_code,
        round_safe,
        round_threshold from specround where rn=1;

---- inputInventoryLevelNew
with base as (
            select get_json_object(config_values_json, '$.HighPeakordercoefficient') as HighPeakordercoefficient,get_json_object(config_values_json, '$.materialDtos') as materialDtos,get_json_object(config_values_json, '$.priority') as priority,get_json_object(config_values_json, '$.effective') as effective,get_json_object(config_values_json, '$.categotyDtos') as categotyDtos,get_json_object(config_values_json, '$.inventoryLevel') as inventoryLevel,get_json_object(config_values_json, '$.inventoryLevelUnit') as inventoryLevelUnit,get_json_object(config_values_json, '$.inventoryLevelUnitCode') as inventoryLevelUnitCode,get_json_object(config_values_json, '$.orderNum') as orderNum,get_json_object(config_values_json, '$.orderNumUnit') as orderNumUnit,get_json_object(config_values_json, '$.orderNumUnitCode') as orderNumUnitCode,get_json_object(config_values_json, '$.orderType') as orderType,get_json_object(config_values_json, '$.LowPeakordercoefficient') as LowPeakordercoefficient,get_json_object(config_values_json, '$.shopDtos') as shopDtos
            from alg_prd.src_scm_config_field_value_group
            where ds=max_pt('alg_prd.src_scm_config_field_value_group')  and config_id in (select id from alg_prd.src_scm_config_field_type where ds =max_pt('alg_prd.src_scm_config_field_type')  and config_code='shuiweixian')
            and status = 0
            and  get_json_object(config_values_json, '$.status') = '0')
        ,split_data as (select a.HighPeakordercoefficient as HighPeakordercoefficient, replace(replace(replace(substring_index(substring_index(a.materialDtos, ',', t2.help_topic_id-10000 ), ',', - 1),'"',''),'[',''),']','') as material_code, a.priority as priority, a.effective as effective, replace(replace(replace(substring_index(substring_index(a.categotyDtos, ',', t5.help_topic_id-10000 ), ',', - 1),'"',''),'[',''),']','') as category_id, a.inventoryLevel as inventoryLevel, a.inventoryLevelUnit as inventoryLevelUnit, a.inventoryLevelUnitCode as inventoryLevelUnitCode, a.orderNum as orderNum, a.orderNumUnit as orderNumUnit, a.orderNumUnitCode as orderNumUnitCode, a.orderType as orderType, a.LowPeakordercoefficient as LowPeakordercoefficient, replace(replace(replace(substring_index(substring_index(a.shopDtos, ',', t14.help_topic_id-10000 ), ',', - 1),'"',''),'[',''),']','') as store_code FROM (select *,'1' as tag from base) a  INNER JOIN (select *,'1' as tag from alg_prd.src_bi_tab_help_topic where ds= max_pt('alg_prd.src_bi_tab_help_topic')) t2 ON  a.tag = t2.tag and (t2.help_topic_id-10000) <= (length(a.materialDtos) - length(REPLACE(a.materialDtos, ',', '')) + 1) INNER JOIN (select *,'1' as tag from alg_prd.src_bi_tab_help_topic where ds= max_pt('alg_prd.src_bi_tab_help_topic')) t5 ON  a.tag = t5.tag and (t5.help_topic_id-10000) <= (length(a.categotyDtos) - length(REPLACE(a.categotyDtos, ',', '')) + 1) INNER JOIN (select *,'1' as tag from alg_prd.src_bi_tab_help_topic where ds= max_pt('alg_prd.src_bi_tab_help_topic')) t14 ON  a.tag = t14.tag and (t14.help_topic_id-10000) <= (length(a.shopDtos) - length(REPLACE(a.shopDtos, ',', '')) + 1) )
,
        order_base as (
            SELECT 
            pos_store_id as store_code,
            shop_name,
            material_code,
            material_name,
            category_name,
            parent_category_name,
            category_id
            FROM 
            (SELECT
                  pos_store_id,
                  shop_name,
                  material_code,
                  material_name,
                  category_id,
                  category_name,
                  parent_category_id,
                  parent_category_name,
                  material_base_unit_code,
                  material_base_unit_name,
                  stock_days,
                  work_time,
                  ds
                 FROM alg_prd.ads_openstore_material_df
                 WHERE ds = max_pt('alg_prd.ads_openstore_material_df'))
        GROUP BY  pos_store_id,shop_name,material_code,material_name,category_name,parent_category_name,category_id
        )
        , join_data1 as (SELECT t.*,a.priority ,a.HighPeakordercoefficient as _high_peakordercoefficient,a.inventoryLevel as inventory_level,a.inventoryLevelUnit as inventory_level_unit,a.inventoryLevelUnitCode as inventory_level_unit_code,a.orderNum as order_num,a.orderNumUnit as order_num_unit,a.orderNumUnitCode as order_num_unit_code,a.orderType as order_type,a.LowPeakordercoefficient as _low_peakordercoefficient FROM  (select *,'1' as tag from split_data) a INNER JOIN (select *,'1' as tag from order_base) t ON a.tag=t.tag and  (TRIM(a.store_code) = TRIM(t.store_code)) AND  (TRIM(a.material_code) = TRIM(t.material_code)))
, join_data2 as (SELECT t.*,a.priority ,a.HighPeakordercoefficient as _high_peakordercoefficient,a.inventoryLevel as inventory_level,a.inventoryLevelUnit as inventory_level_unit,a.inventoryLevelUnitCode as inventory_level_unit_code,a.orderNum as order_num,a.orderNumUnit as order_num_unit,a.orderNumUnitCode as order_num_unit_code,a.orderType as order_type,a.LowPeakordercoefficient as _low_peakordercoefficient FROM  (select *,'1' as tag from split_data) a INNER JOIN (select *,'1' as tag from order_base) t ON a.tag=t.tag and   (TRIM(a.store_code) = '*' ) AND  (TRIM(a.category_id) = '*' ) AND  (TRIM(a.material_code) = '*' ))
, join_data3 as (SELECT t.*,a.priority ,a.HighPeakordercoefficient as _high_peakordercoefficient,a.inventoryLevel as inventory_level,a.inventoryLevelUnit as inventory_level_unit,a.inventoryLevelUnitCode as inventory_level_unit_code,a.orderNum as order_num,a.orderNumUnit as order_num_unit,a.orderNumUnitCode as order_num_unit_code,a.orderType as order_type,a.LowPeakordercoefficient as _low_peakordercoefficient FROM  (select *,'1' as tag from split_data) a INNER JOIN (select *,'1' as tag from order_base) t ON a.tag=t.tag and  (TRIM(a.store_code) = '*' ) AND  (TRIM(a.material_code) = TRIM(t.material_code)))
, join_data4 as (SELECT t.*,a.priority ,a.HighPeakordercoefficient as _high_peakordercoefficient,a.inventoryLevel as inventory_level,a.inventoryLevelUnit as inventory_level_unit,a.inventoryLevelUnitCode as inventory_level_unit_code,a.orderNum as order_num,a.orderNumUnit as order_num_unit,a.orderNumUnitCode as order_num_unit_code,a.orderType as order_type,a.LowPeakordercoefficient as _low_peakordercoefficient FROM  (select *,'1' as tag from split_data) a INNER JOIN (select *,'1' as tag from order_base) t ON a.tag=t.tag and  (TRIM(a.store_code) = TRIM(t.store_code)) AND  (TRIM(a.category_id) = '*' ) AND  (TRIM(a.material_code) = '*'))
, join_data5 as (SELECT t.*,a.priority ,a.HighPeakordercoefficient as _high_peakordercoefficient,a.inventoryLevel as inventory_level,a.inventoryLevelUnit as inventory_level_unit,a.inventoryLevelUnitCode as inventory_level_unit_code,a.orderNum as order_num,a.orderNumUnit as order_num_unit,a.orderNumUnitCode as order_num_unit_code,a.orderType as order_type,a.LowPeakordercoefficient as _low_peakordercoefficient FROM  (select *,'1' as tag from split_data) a INNER JOIN (select *,'1' as tag from order_base) t ON a.tag=t.tag and  (TRIM(a.store_code) = '*') AND  (TRIM(a.category_id) = TRIM(t.category_id)) AND  (TRIM(a.material_code) = '*'))
, join_data6 as (SELECT t.*,a.priority ,a.HighPeakordercoefficient as _high_peakordercoefficient,a.inventoryLevel as inventory_level,a.inventoryLevelUnit as inventory_level_unit,a.inventoryLevelUnitCode as inventory_level_unit_code,a.orderNum as order_num,a.orderNumUnit as order_num_unit,a.orderNumUnitCode as order_num_unit_code,a.orderType as order_type,a.LowPeakordercoefficient as _low_peakordercoefficient FROM  (select *,'1' as tag from split_data) a INNER JOIN (select *,'1' as tag from order_base) t ON a.tag=t.tag and  (TRIM(a.store_code) = TRIM(t.store_code)) AND  (TRIM(a.category_id) = TRIM(t.category_id)) AND  (TRIM(a.material_code) = '*'))
,shuiweixian as (
            select *, ROW_NUMBER() OVER (
              PARTITION BY shop_name, material_code 
              ORDER BY priority DESC
            ) AS rn from (SELECT * FROM join_data1
                            UNION 
                        SELECT * FROM join_data2
                            UNION
                        SELECT  * FROM join_data3
                            UNION 
                        SELECT  * FROM join_data4
                            UNION 
                        SELECT  * FROM join_data5
                            UNION 
                        SELECT  * FROM join_data6))
            select 
                store_code,
                shop_name,
                material_code,
                material_name,
                category_name,
                parent_category_name,
                category_id,
                priority,
                _high_peakordercoefficient,
                inventory_level,
                inventory_level_unit,
                inventory_level_unit_code,
                order_num,
                order_num_unit,
                order_num_unit_code,
                order_type,
                _low_peakordercoefficient 
            from shuiweixian where rn=1;


----inputShortSafeNew
with base as (
            select get_json_object(config_values_json, '$.shopDtos') as shopDtos,get_json_object(config_values_json, '$.categotyDtos') as categotyDtos,get_json_object(config_values_json, '$.priority') as priority,get_json_object(config_values_json, '$.effective') as effective,get_json_object(config_values_json, '$.materialDtos') as materialDtos,get_json_object(config_values_json, '$.safeMinCot') as safeMinCot,get_json_object(config_values_json, '$.safeMaxCot') as safeMaxCot
            from alg_prd.src_scm_config_field_value_group
            where ds=max_pt('alg_prd.src_scm_config_field_value_group')  and config_id in (select id from alg_prd.src_scm_config_field_type where ds =max_pt('alg_prd.src_scm_config_field_type')  and config_code='dbpddclxstz')
            and status = 0
            and  get_json_object(config_values_json, '$.status') = '0')
        ,split_data as (select replace(replace(replace(substring_index(substring_index(a.shopDtos, ',', t1.help_topic_id-10000 ), ',', - 1),'"',''),'[',''),']','') as store_code, replace(replace(replace(substring_index(substring_index(a.categotyDtos, ',', t2.help_topic_id-10000 ), ',', - 1),'"',''),'[',''),']','') as category_id, a.priority as priority, a.effective as effective, replace(replace(replace(substring_index(substring_index(a.materialDtos, ',', t5.help_topic_id-10000 ), ',', - 1),'"',''),'[',''),']','') as material_code, a.safeMinCot as safeMinCot, a.safeMaxCot as safeMaxCot FROM (select *,'1' as tag from base) a  INNER JOIN (select *,'1' as tag from alg_prd.src_bi_tab_help_topic where ds= max_pt('alg_prd.src_bi_tab_help_topic')) t1 ON  a.tag = t1.tag and (t1.help_topic_id-10000) <= (length(a.shopDtos) - length(REPLACE(a.shopDtos, ',', '')) + 1) INNER JOIN (select *,'1' as tag from alg_prd.src_bi_tab_help_topic where ds= max_pt('alg_prd.src_bi_tab_help_topic')) t2 ON  a.tag = t2.tag and (t2.help_topic_id-10000) <= (length(a.categotyDtos) - length(REPLACE(a.categotyDtos, ',', '')) + 1) INNER JOIN (select *,'1' as tag from alg_prd.src_bi_tab_help_topic where ds= max_pt('alg_prd.src_bi_tab_help_topic')) t5 ON  a.tag = t5.tag and (t5.help_topic_id-10000) <= (length(a.materialDtos) - length(REPLACE(a.materialDtos, ',', '')) + 1) )
,
        order_base as (
            SELECT 
            pos_store_id as store_code,
            shop_name,
            material_code,
            material_name,
            category_name,
            parent_category_name,
            category_id
            FROM 
            (SELECT
                  pos_store_id,
                  shop_name,
                  material_code,
                  material_name,
                  category_id,
                  category_name,
                  parent_category_id,
                  parent_category_name,
                  material_base_unit_code,
                  material_base_unit_name,
                  stock_days,
                  work_time,
                  ds
                 FROM alg_prd.ads_openstore_material_df
                 WHERE ds = max_pt('alg_prd.ads_openstore_material_df'))
        GROUP BY  pos_store_id,shop_name,material_code,material_name,category_name,parent_category_name,category_id
        )
        , join_data1 as (SELECT t.*,a.priority ,a.safeMinCot as safe_min_cot,a.safeMaxCot as safe_max_cot FROM  (select *,'1' as tag from split_data) a INNER JOIN (select *,'1' as tag from order_base) t ON a.tag=t.tag and  (TRIM(a.store_code) = TRIM(t.store_code)) AND  (TRIM(a.material_code) = TRIM(t.material_code)))
, join_data2 as (SELECT t.*,a.priority ,a.safeMinCot as safe_min_cot,a.safeMaxCot as safe_max_cot FROM  (select *,'1' as tag from split_data) a INNER JOIN (select *,'1' as tag from order_base) t ON a.tag=t.tag and   (TRIM(a.store_code) = '*' ) AND  (TRIM(a.category_id) = '*' ) AND  (TRIM(a.material_code) = '*' ))
, join_data3 as (SELECT t.*,a.priority ,a.safeMinCot as safe_min_cot,a.safeMaxCot as safe_max_cot FROM  (select *,'1' as tag from split_data) a INNER JOIN (select *,'1' as tag from order_base) t ON a.tag=t.tag and  (TRIM(a.store_code) = '*' ) AND  (TRIM(a.material_code) = TRIM(t.material_code)))
, join_data4 as (SELECT t.*,a.priority ,a.safeMinCot as safe_min_cot,a.safeMaxCot as safe_max_cot FROM  (select *,'1' as tag from split_data) a INNER JOIN (select *,'1' as tag from order_base) t ON a.tag=t.tag and  (TRIM(a.store_code) = TRIM(t.store_code)) AND  (TRIM(a.category_id) = '*' ) AND  (TRIM(a.material_code) = '*'))
, join_data5 as (SELECT t.*,a.priority ,a.safeMinCot as safe_min_cot,a.safeMaxCot as safe_max_cot FROM  (select *,'1' as tag from split_data) a INNER JOIN (select *,'1' as tag from order_base) t ON a.tag=t.tag and  (TRIM(a.store_code) = '*') AND  (TRIM(a.category_id) = TRIM(t.category_id)) AND  (TRIM(a.material_code) = '*'))
, join_data6 as (SELECT t.*,a.priority ,a.safeMinCot as safe_min_cot,a.safeMaxCot as safe_max_cot FROM  (select *,'1' as tag from split_data) a INNER JOIN (select *,'1' as tag from order_base) t ON a.tag=t.tag and  (TRIM(a.store_code) = TRIM(t.store_code)) AND  (TRIM(a.category_id) = TRIM(t.category_id)) AND  (TRIM(a.material_code) = '*'))
,dbpddclxstz as (
            select *, ROW_NUMBER() OVER (
              PARTITION BY shop_name, material_code 
              ORDER BY priority DESC
            ) AS rn from (SELECT * FROM join_data1
                            UNION 
                        SELECT * FROM join_data2
                            UNION
                        SELECT  * FROM join_data3
                            UNION 
                        SELECT  * FROM join_data4
                            UNION 
                        SELECT  * FROM join_data5
                            UNION 
                        SELECT  * FROM join_data6))
            select 
                shop_name,
                material_code,
                safe_min_cot,
                safe_max_cot
            from dbpddclxstz where rn=1;


-- inputData.inputAvailableDays
with base as (
            select get_json_object(config_values_json, '$.shopDtos') as shopDtos,get_json_object(config_values_json, '$.categotyDtos') as categotyDtos,get_json_object(config_values_json, '$.materialDtos') as materialDtos,get_json_object(config_values_json, '$.priority') as priority,get_json_object(config_values_json, '$.effective') as effective,get_json_object(config_values_json, '$.isDealBusiDay') as isDealBusiDay,get_json_object(config_values_json, '$.dayNums') as dayNums
            from alg_prd.src_scm_config_field_value_group
            where ds=max_pt('alg_prd.src_scm_config_field_value_group')  and config_id in (select id from alg_prd.src_scm_config_field_type where ds =max_pt('alg_prd.src_scm_config_field_type')  and config_code='dhhkyr')
            and status = 0
            and  get_json_object(config_values_json, '$.status') = '0')
        ,split_data as (select replace(replace(replace(substring_index(substring_index(a.shopDtos, ',', t1.help_topic_id-10000 ), ',', - 1),'"',''),'[',''),']','') as store_code, replace(replace(replace(substring_index(substring_index(a.categotyDtos, ',', t2.help_topic_id-10000 ), ',', - 1),'"',''),'[',''),']','') as category_id, replace(replace(replace(substring_index(substring_index(a.materialDtos, ',', t3.help_topic_id-10000 ), ',', - 1),'"',''),'[',''),']','') as material_code, a.priority as priority, a.effective as effective, a.isDealBusiDay as isDealBusiDay, a.dayNums as dayNums FROM (select *,'1' as tag from base) a  INNER JOIN (select *,'1' as tag from alg_prd.src_bi_tab_help_topic where ds= max_pt('alg_prd.src_bi_tab_help_topic')) t1 ON  a.tag = t1.tag and (t1.help_topic_id-10000) <= (length(a.shopDtos) - length(REPLACE(a.shopDtos, ',', '')) + 1) INNER JOIN (select *,'1' as tag from alg_prd.src_bi_tab_help_topic where ds= max_pt('alg_prd.src_bi_tab_help_topic')) t2 ON  a.tag = t2.tag and (t2.help_topic_id-10000) <= (length(a.categotyDtos) - length(REPLACE(a.categotyDtos, ',', '')) + 1) INNER JOIN (select *,'1' as tag from alg_prd.src_bi_tab_help_topic where ds= max_pt('alg_prd.src_bi_tab_help_topic')) t3 ON  a.tag = t3.tag and (t3.help_topic_id-10000) <= (length(a.materialDtos) - length(REPLACE(a.materialDtos, ',', '')) + 1) )
,
        order_base as (
            SELECT 
            pos_store_id as store_code,
            shop_name,
            material_code,
            material_name,
            category_name,
            parent_category_name,
            category_id
            FROM 
            (SELECT
                  pos_store_id,
                  shop_name,
                  material_code,
                  material_name,
                  category_id,
                  category_name,
                  parent_category_id,
                  parent_category_name,
                  material_base_unit_code,
                  material_base_unit_name,
                  stock_days,
                  work_time,
                  ds
                 FROM alg_prd.ads_openstore_material_df
                 WHERE ds = max_pt('alg_prd.ads_openstore_material_df'))
        GROUP BY  pos_store_id,shop_name,material_code,material_name,category_name,parent_category_name,category_id
        )
        , join_data1 as (SELECT t.*,a.priority ,a.isDealBusiDay as is_deal_busi_day,a.dayNums as day_nums FROM  (select *,'1' as tag from split_data) a INNER JOIN (select *,'1' as tag from order_base) t ON a.tag=t.tag and  (TRIM(a.store_code) = TRIM(t.store_code)) AND  (TRIM(a.material_code) = TRIM(t.material_code)))
, join_data2 as (SELECT t.*,a.priority ,a.isDealBusiDay as is_deal_busi_day,a.dayNums as day_nums FROM  (select *,'1' as tag from split_data) a INNER JOIN (select *,'1' as tag from order_base) t ON a.tag=t.tag and   (TRIM(a.store_code) = '*' ) AND  (TRIM(a.category_id) = '*' ) AND  (TRIM(a.material_code) = '*' ))
, join_data3 as (SELECT t.*,a.priority ,a.isDealBusiDay as is_deal_busi_day,a.dayNums as day_nums FROM  (select *,'1' as tag from split_data) a INNER JOIN (select *,'1' as tag from order_base) t ON a.tag=t.tag and  (TRIM(a.store_code) = '*' ) AND  (TRIM(a.material_code) = TRIM(t.material_code)))
, join_data4 as (SELECT t.*,a.priority ,a.isDealBusiDay as is_deal_busi_day,a.dayNums as day_nums FROM  (select *,'1' as tag from split_data) a INNER JOIN (select *,'1' as tag from order_base) t ON a.tag=t.tag and  (TRIM(a.store_code) = TRIM(t.store_code)) AND  (TRIM(a.category_id) = '*' ) AND  (TRIM(a.material_code) = '*'))
, join_data5 as (SELECT t.*,a.priority ,a.isDealBusiDay as is_deal_busi_day,a.dayNums as day_nums FROM  (select *,'1' as tag from split_data) a INNER JOIN (select *,'1' as tag from order_base) t ON a.tag=t.tag and  (TRIM(a.store_code) = '*') AND  (TRIM(a.category_id) = TRIM(t.category_id)) AND  (TRIM(a.material_code) = '*'))
, join_data6 as (SELECT t.*,a.priority ,a.isDealBusiDay as is_deal_busi_day,a.dayNums as day_nums FROM  (select *,'1' as tag from split_data) a INNER JOIN (select *,'1' as tag from order_base) t ON a.tag=t.tag and  (TRIM(a.store_code) = TRIM(t.store_code)) AND  (TRIM(a.category_id) = TRIM(t.category_id)) AND  (TRIM(a.material_code) = '*'))
,dhhkyr as (
            select *, ROW_NUMBER() OVER (
              PARTITION BY shop_name, material_code 
              ORDER BY priority DESC
            ) AS rn from (SELECT * FROM join_data1
                            UNION 
                        SELECT * FROM join_data2
                            UNION
                        SELECT  * FROM join_data3
                            UNION 
                        SELECT  * FROM join_data4
                            UNION 
                        SELECT  * FROM join_data5
                            UNION 
                        SELECT  * FROM join_data6))
            select 
            shop_name,
            material_code,
            is_deal_busi_day,
            day_nums from dhhkyr where rn=1;
        
-- inputData.inputSpecialMaterialDosage

-- inputData.inputMaterialOverdue
