--odps sql 
--********************************************************************--
--创建时间:2025-03-13
--创建者:黄泽艺-杜娅丽 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：回抽海豹相关数据表 将inputdata模块中的gensql产生的sql 在此处执行，并且做merge操作。
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
-- 未来如果要增加新配置 需要 先根据python任务先生成sql 将对应代码放在该脚本中，并新增表字段。
-- 海豹新 目标库存阈值数据

---inputData.inputTarInvThreshold
----
drop table if exists uat.ai_order_seal_stock_data_redesign;
create table uat.ai_order_seal_stock_data_redesign as
with base as (
            select get_json_object(config_values_json, '$.c12') as c12,get_json_object(config_values_json, '$.categotyDtos') as categotyDtos,get_json_object(config_values_json, '$.materialDtos') as materialDtos,get_json_object(config_values_json, '$.priority') as priority,get_json_object(config_values_json, '$.effective') as effective,get_json_object(config_values_json, '$.maxTargetInventory') as maxTargetInventory,get_json_object(config_values_json, '$.minTargetInventory') as minTargetInventory,get_json_object(config_values_json, '$.a1') as a1,get_json_object(config_values_json, '$.a2') as a2,get_json_object(config_values_json, '$.a3') as a3,get_json_object(config_values_json, '$.a4') as a4,get_json_object(config_values_json, '$.b11') as b11,get_json_object(config_values_json, '$.b12') as b12,get_json_object(config_values_json, '$.b21') as b21,get_json_object(config_values_json, '$.b22') as b22,get_json_object(config_values_json, '$.c11') as c11,get_json_object(config_values_json, '$.shopDtos') as shopDtos
            from alg_prd.src_scm_config_field_value_group
            where ds=max_pt('alg_prd.src_scm_config_field_value_group')  and config_id in (select id from alg_prd.src_scm_config_field_type where ds =max_pt('alg_prd.src_scm_config_field_type')  and config_code='tarinvthreshold')
            and status = 0
            and  get_json_object(config_values_json, '$.status') = '0')
        ,split_data1 as (select a.c12 as c12, replace(replace(replace(substring_index(substring_index(a.categotyDtos, ',', t2.help_topic_id-10000 ), ',', - 1),'"',''),'[',''),']','') as category_id, replace(replace(replace(substring_index(substring_index(a.materialDtos, ',', t3.help_topic_id-10000 ), ',', - 1),'"',''),'[',''),']','') as material_code, a.priority as priority, a.effective as effective, a.maxTargetInventory as maxTargetInventory, a.minTargetInventory as minTargetInventory, a.a1 as a1, a.a2 as a2, a.a3 as a3, a.a4 as a4, a.b11 as b11, a.b12 as b12, a.b21 as b21, a.b22 as b22, a.c11 as c11, replace(replace(replace(substring_index(substring_index(a.shopDtos, ',', t17.help_topic_id-10000 ), ',', - 1),'"',''),'[',''),']','') as store_code FROM (select *,'1' as tag from base) a  INNER JOIN (select *,'1' as tag from alg_prd.src_bi_tab_help_topic where ds= max_pt('alg_prd.src_bi_tab_help_topic')) t2 ON  a.tag = t2.tag and (t2.help_topic_id-10000) <= (length(a.categotyDtos) - length(REPLACE(a.categotyDtos, ',', '')) + 1) INNER JOIN (select *,'1' as tag from alg_prd.src_bi_tab_help_topic where ds= max_pt('alg_prd.src_bi_tab_help_topic')) t3 ON  a.tag = t3.tag and (t3.help_topic_id-10000) <= (length(a.materialDtos) - length(REPLACE(a.materialDtos, ',', '')) + 1) INNER JOIN (select *,'1' as tag from alg_prd.src_bi_tab_help_topic where ds= max_pt('alg_prd.src_bi_tab_help_topic')) t17 ON  a.tag = t17.tag and (t17.help_topic_id-10000) <= (length(a.shopDtos) - length(REPLACE(a.shopDtos, ',', '')) + 1) )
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
        , join_data11 as (SELECT t.*,a.priority ,a.c12 as c_1_2,a.maxTargetInventory as max_target_inventory,a.minTargetInventory as min_target_inventory,a.a1 as a_1,a.a2 as a_2,a.a3 as a_3,a.a4 as a_4,a.b11 as b_1_1,a.b12 as b_1_2,a.b21 as b_2_1,a.b22 as b_2_2,a.c11 as c_1_1 FROM  (select *,'1' as tag from split_data1) a INNER JOIN (select *,'1' as tag from order_base) t ON a.tag=t.tag and  (TRIM(a.store_code) = TRIM(t.store_code)) AND  (TRIM(a.material_code) = TRIM(t.material_code)))
, join_data12 as (SELECT t.*,a.priority ,a.c12 as c_1_2,a.maxTargetInventory as max_target_inventory,a.minTargetInventory as min_target_inventory,a.a1 as a_1,a.a2 as a_2,a.a3 as a_3,a.a4 as a_4,a.b11 as b_1_1,a.b12 as b_1_2,a.b21 as b_2_1,a.b22 as b_2_2,a.c11 as c_1_1 FROM  (select *,'1' as tag from split_data1) a INNER JOIN (select *,'1' as tag from order_base) t ON a.tag=t.tag and   (TRIM(a.store_code) = '*' ) AND  (TRIM(a.category_id) = '*' ) AND  (TRIM(a.material_code) = '*' ))
, join_data13 as (SELECT t.*,a.priority ,a.c12 as c_1_2,a.maxTargetInventory as max_target_inventory,a.minTargetInventory as min_target_inventory,a.a1 as a_1,a.a2 as a_2,a.a3 as a_3,a.a4 as a_4,a.b11 as b_1_1,a.b12 as b_1_2,a.b21 as b_2_1,a.b22 as b_2_2,a.c11 as c_1_1 FROM  (select *,'1' as tag from split_data1) a INNER JOIN (select *,'1' as tag from order_base) t ON a.tag=t.tag and  (TRIM(a.store_code) = '*' ) AND  (TRIM(a.material_code) = TRIM(t.material_code)))
, join_data14 as (SELECT t.*,a.priority ,a.c12 as c_1_2,a.maxTargetInventory as max_target_inventory,a.minTargetInventory as min_target_inventory,a.a1 as a_1,a.a2 as a_2,a.a3 as a_3,a.a4 as a_4,a.b11 as b_1_1,a.b12 as b_1_2,a.b21 as b_2_1,a.b22 as b_2_2,a.c11 as c_1_1 FROM  (select *,'1' as tag from split_data1) a INNER JOIN (select *,'1' as tag from order_base) t ON a.tag=t.tag and  (TRIM(a.store_code) = TRIM(t.store_code)) AND  (TRIM(a.category_id) = '*' ) AND  (TRIM(a.material_code) = '*'))
, join_data15 as (SELECT t.*,a.priority ,a.c12 as c_1_2,a.maxTargetInventory as max_target_inventory,a.minTargetInventory as min_target_inventory,a.a1 as a_1,a.a2 as a_2,a.a3 as a_3,a.a4 as a_4,a.b11 as b_1_1,a.b12 as b_1_2,a.b21 as b_2_1,a.b22 as b_2_2,a.c11 as c_1_1 FROM  (select *,'1' as tag from split_data1) a INNER JOIN (select *,'1' as tag from order_base) t ON a.tag=t.tag and  (TRIM(a.store_code) = '*') AND  (TRIM(a.category_id) = TRIM(t.category_id)) AND  (TRIM(a.material_code) = '*'))
, join_data16 as (SELECT t.*,a.priority ,a.c12 as c_1_2,a.maxTargetInventory as max_target_inventory,a.minTargetInventory as min_target_inventory,a.a1 as a_1,a.a2 as a_2,a.a3 as a_3,a.a4 as a_4,a.b11 as b_1_1,a.b12 as b_1_2,a.b21 as b_2_1,a.b22 as b_2_2,a.c11 as c_1_1 FROM  (select *,'1' as tag from split_data1) a INNER JOIN (select *,'1' as tag from order_base) t ON a.tag=t.tag and  (TRIM(a.store_code) = TRIM(t.store_code)) AND  (TRIM(a.category_id) = TRIM(t.category_id)) AND  (TRIM(a.material_code) = '*'))
,inputTarInvThreshold as (
    select *, ROW_NUMBER() OVER (
      PARTITION BY shop_name, material_code 
      ORDER BY priority DESC
    ) AS rn from (SELECT * FROM join_data11
	                UNION 
                SELECT * FROM join_data12
	                UNION
                SELECT  * FROM join_data13
	                UNION 
                SELECT  * FROM join_data14
                    UNION 
                SELECT  * FROM join_data15
                    UNION 
                SELECT  * FROM join_data16))
,inputTarInvThresholdNew as(
select   
    shop_name,
    material_code,
    max_target_inventory,
    min_target_inventory,
    a_1,
    a_2,
    a_3,
    a_4,
    b_1_1,
    b_1_2,
    b_2_1,
    b_2_2,
    c_1_1,
    c_1_2
     from inputTarInvThreshold WHERE rn=1),


---- inputPrimersHood  + json拼接
 base1 as (
            select get_json_object(config_values_json, '$.invLowNum') as invLowNum,get_json_object(config_values_json, '$.categotyDtos') as categotyDtos,get_json_object(config_values_json, '$.materialDtos') as materialDtos,get_json_object(config_values_json, '$.priority') as priority,get_json_object(config_values_json, '$.effective') as effective,get_json_object(config_values_json, '$.strategyBranch') as strategyBranch,get_json_object(config_values_json, '$.isParameter') as isParameter,get_json_object(config_values_json, '$.invNormalMinZz') as invNormalMinZz,get_json_object(config_values_json, '$.invNormalMaxZz') as invNormalMaxZz,get_json_object(config_values_json, '$.invHighGrade') as invHighGrade,get_json_object(config_values_json, '$.invHighNum') as invHighNum,get_json_object(config_values_json, '$.invLowGrade') as invLowGrade,get_json_object(config_values_json, '$.shopDtos') as shopDtos
            from alg_prd.src_scm_config_field_value_group
            where ds=max_pt('alg_prd.src_scm_config_field_value_group')  and config_id in (select id from alg_prd.src_scm_config_field_type where ds =max_pt('alg_prd.src_scm_config_field_type')  and config_code='primersddclxs')
            and status = 0
            and  get_json_object(config_values_json, '$.status') = '0')
        ,split_data2 as (select a.invLowNum as invLowNum, replace(replace(replace(substring_index(substring_index(a.categotyDtos, ',', t2.help_topic_id-10000 ), ',', - 1),'"',''),'[',''),']','') as category_id, replace(replace(replace(substring_index(substring_index(a.materialDtos, ',', t3.help_topic_id-10000 ), ',', - 1),'"',''),'[',''),']','') as material_code, a.priority as priority, a.effective as effective, a.strategyBranch as strategyBranch, a.isParameter as isParameter, a.invNormalMinZz as invNormalMinZz, a.invNormalMaxZz as invNormalMaxZz, a.invHighGrade as invHighGrade, a.invHighNum as invHighNum, a.invLowGrade as invLowGrade, replace(replace(replace(substring_index(substring_index(a.shopDtos, ',', t13.help_topic_id-10000 ), ',', - 1),'"',''),'[',''),']','') as store_code FROM (select *,'1' as tag from base1) a  INNER JOIN (select *,'1' as tag from alg_prd.src_bi_tab_help_topic where ds= max_pt('alg_prd.src_bi_tab_help_topic')) t2 ON  a.tag = t2.tag and (t2.help_topic_id-10000) <= (length(a.categotyDtos) - length(REPLACE(a.categotyDtos, ',', '')) + 1) INNER JOIN (select *,'1' as tag from alg_prd.src_bi_tab_help_topic where ds= max_pt('alg_prd.src_bi_tab_help_topic')) t3 ON  a.tag = t3.tag and (t3.help_topic_id-10000) <= (length(a.materialDtos) - length(REPLACE(a.materialDtos, ',', '')) + 1) INNER JOIN (select *,'1' as tag from alg_prd.src_bi_tab_help_topic where ds= max_pt('alg_prd.src_bi_tab_help_topic')) t13 ON  a.tag = t13.tag and (t13.help_topic_id-10000) <= (length(a.shopDtos) - length(REPLACE(a.shopDtos, ',', '')) + 1) )

, join_data21 as (SELECT t.*,a.priority ,a.invLowNum as inv_low_num,a.strategyBranch as strategy_branch,a.isParameter as is_parameter,a.invNormalMinZz as inv_normal_min_zz,a.invNormalMaxZz as inv_normal_max_zz,a.invHighGrade as inv_high_grade,a.invHighNum as inv_high_num,a.invLowGrade as inv_low_grade FROM  (select *,'1' as tag from split_data2) a INNER JOIN (select *,'1' as tag from order_base) t ON a.tag=t.tag and  (TRIM(a.store_code) = TRIM(t.store_code)) AND  (TRIM(a.material_code) = TRIM(t.material_code)))
, join_data22 as (SELECT t.*,a.priority ,a.invLowNum as inv_low_num,a.strategyBranch as strategy_branch,a.isParameter as is_parameter,a.invNormalMinZz as inv_normal_min_zz,a.invNormalMaxZz as inv_normal_max_zz,a.invHighGrade as inv_high_grade,a.invHighNum as inv_high_num,a.invLowGrade as inv_low_grade FROM  (select *,'1' as tag from split_data2) a INNER JOIN (select *,'1' as tag from order_base) t ON a.tag=t.tag and   (TRIM(a.store_code) = '*' ) AND  (TRIM(a.category_id) = '*' ) AND  (TRIM(a.material_code) = '*' ))
, join_data23 as (SELECT t.*,a.priority ,a.invLowNum as inv_low_num,a.strategyBranch as strategy_branch,a.isParameter as is_parameter,a.invNormalMinZz as inv_normal_min_zz,a.invNormalMaxZz as inv_normal_max_zz,a.invHighGrade as inv_high_grade,a.invHighNum as inv_high_num,a.invLowGrade as inv_low_grade FROM  (select *,'1' as tag from split_data2) a INNER JOIN (select *,'1' as tag from order_base) t ON a.tag=t.tag and  (TRIM(a.store_code) = '*' ) AND  (TRIM(a.material_code) = TRIM(t.material_code)))
, join_data24 as (SELECT t.*,a.priority ,a.invLowNum as inv_low_num,a.strategyBranch as strategy_branch,a.isParameter as is_parameter,a.invNormalMinZz as inv_normal_min_zz,a.invNormalMaxZz as inv_normal_max_zz,a.invHighGrade as inv_high_grade,a.invHighNum as inv_high_num,a.invLowGrade as inv_low_grade FROM  (select *,'1' as tag from split_data2) a INNER JOIN (select *,'1' as tag from order_base) t ON a.tag=t.tag and  (TRIM(a.store_code) = TRIM(t.store_code)) AND  (TRIM(a.category_id) = '*' ) AND  (TRIM(a.material_code) = '*'))
, join_data25 as (SELECT t.*,a.priority ,a.invLowNum as inv_low_num,a.strategyBranch as strategy_branch,a.isParameter as is_parameter,a.invNormalMinZz as inv_normal_min_zz,a.invNormalMaxZz as inv_normal_max_zz,a.invHighGrade as inv_high_grade,a.invHighNum as inv_high_num,a.invLowGrade as inv_low_grade FROM  (select *,'1' as tag from split_data2) a INNER JOIN (select *,'1' as tag from order_base) t ON a.tag=t.tag and  (TRIM(a.store_code) = '*') AND  (TRIM(a.category_id) = TRIM(t.category_id)) AND  (TRIM(a.material_code) = '*'))
, join_data26 as (SELECT t.*,a.priority ,a.invLowNum as inv_low_num,a.strategyBranch as strategy_branch,a.isParameter as is_parameter,a.invNormalMinZz as inv_normal_min_zz,a.invNormalMaxZz as inv_normal_max_zz,a.invHighGrade as inv_high_grade,a.invHighNum as inv_high_num,a.invLowGrade as inv_low_grade FROM  (select *,'1' as tag from split_data2) a INNER JOIN (select *,'1' as tag from order_base) t ON a.tag=t.tag and  (TRIM(a.store_code) = TRIM(t.store_code)) AND  (TRIM(a.category_id) = TRIM(t.category_id)) AND  (TRIM(a.material_code) = '*'))
,
inputPrimersHood as (
    select *, ROW_NUMBER() OVER (
      PARTITION BY shop_name, material_code 
      ORDER BY priority DESC
    ) AS rn from (SELECT * FROM join_data21
	                UNION 
                SELECT * FROM join_data22
	                UNION
                SELECT  * FROM join_data23
	                UNION 
                SELECT  * FROM join_data24
                    UNION 
                SELECT  * FROM join_data25
                    UNION 
                SELECT  * FROM join_data26)),
inputPrimersHoodNew as (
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
    inputPrimersHood where rn=1),


--- inputForzenHood
 base2 as (
            select get_json_object(config_values_json, '$.upperCoefficients') as upperCoefficients,get_json_object(config_values_json, '$.effective') as effective,get_json_object(config_values_json, '$.shopDtos') as shopDtos,get_json_object(config_values_json, '$.categotyDtos') as categotyDtos,get_json_object(config_values_json, '$.materialDtos') as materialDtos,get_json_object(config_values_json, '$.lowerCoefficient1') as lowerCoefficient1,get_json_object(config_values_json, '$.lowerCoefficient2') as lowerCoefficient2,get_json_object(config_values_json, '$.lowerCoefficient3') as lowerCoefficient3,get_json_object(config_values_json, '$.lowerCoefficients') as lowerCoefficients,get_json_object(config_values_json, '$.upperCoefficient1') as upperCoefficient1,get_json_object(config_values_json, '$.upperCoefficient2') as upperCoefficient2,get_json_object(config_values_json, '$.upperCoefficient3') as upperCoefficient3,get_json_object(config_values_json, '$.priority') as priority
            from alg_prd.src_scm_config_field_value_group
            where ds=max_pt('alg_prd.src_scm_config_field_value_group')  and config_id in (select id from alg_prd.src_scm_config_field_type where ds =max_pt('alg_prd.src_scm_config_field_type')  and config_code='frozencoefficient')
            and status = 0
            and  get_json_object(config_values_json, '$.status') = '0')
        ,split_data3 as (select a.upperCoefficients as upperCoefficients, a.effective as effective, replace(replace(replace(substring_index(substring_index(a.shopDtos, ',', t3.help_topic_id-10000 ), ',', - 1),'"',''),'[',''),']','') as store_code, replace(replace(replace(substring_index(substring_index(a.categotyDtos, ',', t4.help_topic_id-10000 ), ',', - 1),'"',''),'[',''),']','') as category_id, replace(replace(replace(substring_index(substring_index(a.materialDtos, ',', t5.help_topic_id-10000 ), ',', - 1),'"',''),'[',''),']','') as material_code, a.lowerCoefficient1 as lowerCoefficient1, a.lowerCoefficient2 as lowerCoefficient2, a.lowerCoefficient3 as lowerCoefficient3, a.lowerCoefficients as lowerCoefficients, a.upperCoefficient1 as upperCoefficient1, a.upperCoefficient2 as upperCoefficient2, a.upperCoefficient3 as upperCoefficient3, a.priority as priority FROM (select *,'1' as tag from base2) a  INNER JOIN (select *,'1' as tag from alg_prd.src_bi_tab_help_topic where ds= max_pt('alg_prd.src_bi_tab_help_topic')) t3 ON  a.tag = t3.tag and (t3.help_topic_id-10000) <= (length(a.shopDtos) - length(REPLACE(a.shopDtos, ',', '')) + 1) INNER JOIN (select *,'1' as tag from alg_prd.src_bi_tab_help_topic where ds= max_pt('alg_prd.src_bi_tab_help_topic')) t4 ON  a.tag = t4.tag and (t4.help_topic_id-10000) <= (length(a.categotyDtos) - length(REPLACE(a.categotyDtos, ',', '')) + 1) INNER JOIN (select *,'1' as tag from alg_prd.src_bi_tab_help_topic where ds= max_pt('alg_prd.src_bi_tab_help_topic')) t5 ON  a.tag = t5.tag and (t5.help_topic_id-10000) <= (length(a.materialDtos) - length(REPLACE(a.materialDtos, ',', '')) + 1) )
,

    join_data31 as (SELECT t.*,a.priority ,a.upperCoefficients as upper_coefficients,a.lowerCoefficient1 as lower_coefficient_1,a.lowerCoefficient2 as lower_coefficient_2,a.lowerCoefficient3 as lower_coefficient_3,a.lowerCoefficients as lower_coefficients,a.upperCoefficient1 as upper_coefficient_1,a.upperCoefficient2 as upper_coefficient_2,a.upperCoefficient3 as upper_coefficient_3 FROM  (select *,'1' as tag from split_data3) a INNER JOIN (select *,'1' as tag from order_base) t ON a.tag=t.tag and  (TRIM(a.store_code) = TRIM(t.store_code)) AND  (TRIM(a.material_code) = TRIM(t.material_code)))
, join_data32 as (SELECT t.*,a.priority ,a.upperCoefficients as upper_coefficients,a.lowerCoefficient1 as lower_coefficient_1,a.lowerCoefficient2 as lower_coefficient_2,a.lowerCoefficient3 as lower_coefficient_3,a.lowerCoefficients as lower_coefficients,a.upperCoefficient1 as upper_coefficient_1,a.upperCoefficient2 as upper_coefficient_2,a.upperCoefficient3 as upper_coefficient_3 FROM  (select *,'1' as tag from split_data3) a INNER JOIN (select *,'1' as tag from order_base) t ON a.tag=t.tag and   (TRIM(a.store_code) = '*' ) AND  (TRIM(a.category_id) = '*' ) AND  (TRIM(a.material_code) = '*' ))
, join_data33 as (SELECT t.*,a.priority ,a.upperCoefficients as upper_coefficients,a.lowerCoefficient1 as lower_coefficient_1,a.lowerCoefficient2 as lower_coefficient_2,a.lowerCoefficient3 as lower_coefficient_3,a.lowerCoefficients as lower_coefficients,a.upperCoefficient1 as upper_coefficient_1,a.upperCoefficient2 as upper_coefficient_2,a.upperCoefficient3 as upper_coefficient_3 FROM  (select *,'1' as tag from split_data3) a INNER JOIN (select *,'1' as tag from order_base) t ON a.tag=t.tag and  (TRIM(a.store_code) = '*' ) AND  (TRIM(a.material_code) = TRIM(t.material_code)))
, join_data34 as (SELECT t.*,a.priority ,a.upperCoefficients as upper_coefficients,a.lowerCoefficient1 as lower_coefficient_1,a.lowerCoefficient2 as lower_coefficient_2,a.lowerCoefficient3 as lower_coefficient_3,a.lowerCoefficients as lower_coefficients,a.upperCoefficient1 as upper_coefficient_1,a.upperCoefficient2 as upper_coefficient_2,a.upperCoefficient3 as upper_coefficient_3 FROM  (select *,'1' as tag from split_data3) a INNER JOIN (select *,'1' as tag from order_base) t ON a.tag=t.tag and  (TRIM(a.store_code) = TRIM(t.store_code)) AND  (TRIM(a.category_id) = '*' ) AND  (TRIM(a.material_code) = '*'))
, join_data35 as (SELECT t.*,a.priority ,a.upperCoefficients as upper_coefficients,a.lowerCoefficient1 as lower_coefficient_1,a.lowerCoefficient2 as lower_coefficient_2,a.lowerCoefficient3 as lower_coefficient_3,a.lowerCoefficients as lower_coefficients,a.upperCoefficient1 as upper_coefficient_1,a.upperCoefficient2 as upper_coefficient_2,a.upperCoefficient3 as upper_coefficient_3 FROM  (select *,'1' as tag from split_data3) a INNER JOIN (select *,'1' as tag from order_base) t ON a.tag=t.tag and  (TRIM(a.store_code) = '*') AND  (TRIM(a.category_id) = TRIM(t.category_id)) AND  (TRIM(a.material_code) = '*'))
, join_data36 as (SELECT t.*,a.priority ,a.upperCoefficients as upper_coefficients,a.lowerCoefficient1 as lower_coefficient_1,a.lowerCoefficient2 as lower_coefficient_2,a.lowerCoefficient3 as lower_coefficient_3,a.lowerCoefficients as lower_coefficients,a.upperCoefficient1 as upper_coefficient_1,a.upperCoefficient2 as upper_coefficient_2,a.upperCoefficient3 as upper_coefficient_3 FROM  (select *,'1' as tag from split_data3) a INNER JOIN (select *,'1' as tag from order_base) t ON a.tag=t.tag and  (TRIM(a.store_code) = TRIM(t.store_code)) AND  (TRIM(a.category_id) = TRIM(t.category_id)) AND  (TRIM(a.material_code) = '*'))
,inputForzenHood as (
    select *, ROW_NUMBER() OVER (
      PARTITION BY shop_name, material_code 
      ORDER BY priority DESC
    ) AS rn from (SELECT * FROM join_data31
	                UNION 
                SELECT * FROM join_data32
	                UNION
                SELECT  * FROM join_data33
	                UNION 
                SELECT  * FROM join_data34
                    UNION 
                SELECT  * FROM join_data35
                    UNION 
                SELECT  * FROM join_data36)),
inputForzenHoodNew as(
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
        from inputForzenHood where rn=1),
----specround
base3 as (
            select get_json_object(config_values_json, '$.shopDtos') as shopDtos,get_json_object(config_values_json, '$.categotyDtos') as categotyDtos,get_json_object(config_values_json, '$.materialDtos') as materialDtos,get_json_object(config_values_json, '$.priority') as priority,get_json_object(config_values_json, '$.effective') as effective,get_json_object(config_values_json, '$.roundUnitCode') as roundUnitCode,get_json_object(config_values_json, '$.roundSafe') as roundSafe,get_json_object(config_values_json, '$.roundThreshold') as roundThreshold
            from alg_prd.src_scm_config_field_value_group
            where ds=max_pt('alg_prd.src_scm_config_field_value_group')  and config_id in (select id from alg_prd.src_scm_config_field_type where ds =max_pt('alg_prd.src_scm_config_field_type')  and config_code='specround')
            and status = 0
            and  get_json_object(config_values_json, '$.status') = '0')
        ,split_data4 as (select replace(replace(replace(substring_index(substring_index(a.shopDtos, ',', t1.help_topic_id-10000 ), ',', - 1),'"',''),'[',''),']','') as store_code, replace(replace(replace(substring_index(substring_index(a.categotyDtos, ',', t2.help_topic_id-10000 ), ',', - 1),'"',''),'[',''),']','') as category_id, replace(replace(replace(substring_index(substring_index(a.materialDtos, ',', t3.help_topic_id-10000 ), ',', - 1),'"',''),'[',''),']','') as material_code, a.priority as priority, a.effective as effective, a.roundUnitCode as roundUnitCode, a.roundSafe as roundSafe, a.roundThreshold as roundThreshold FROM (select *,'1' as tag from base3) a  INNER JOIN (select *,'1' as tag from alg_prd.src_bi_tab_help_topic where ds= max_pt('alg_prd.src_bi_tab_help_topic')) t1 ON  a.tag = t1.tag and (t1.help_topic_id-10000) <= (length(a.shopDtos) - length(REPLACE(a.shopDtos, ',', '')) + 1) INNER JOIN (select *,'1' as tag from alg_prd.src_bi_tab_help_topic where ds= max_pt('alg_prd.src_bi_tab_help_topic')) t2 ON  a.tag = t2.tag and (t2.help_topic_id-10000) <= (length(a.categotyDtos) - length(REPLACE(a.categotyDtos, ',', '')) + 1) INNER JOIN (select *,'1' as tag from alg_prd.src_bi_tab_help_topic where ds= max_pt('alg_prd.src_bi_tab_help_topic')) t3 ON  a.tag = t3.tag and (t3.help_topic_id-10000) <= (length(a.materialDtos) - length(REPLACE(a.materialDtos, ',', '')) + 1) )
,
        
        join_data41 as (SELECT t.*,a.priority ,a.roundUnitCode as round_unit_code,a.roundSafe as round_safe,a.roundThreshold as round_threshold FROM  (select *,'1' as tag from split_data4) a INNER JOIN (select *,'1' as tag from order_base) t ON a.tag=t.tag and  (TRIM(a.store_code) = TRIM(t.store_code)) AND  (TRIM(a.material_code) = TRIM(t.material_code)))
, join_data42 as (SELECT t.*,a.priority ,a.roundUnitCode as round_unit_code,a.roundSafe as round_safe,a.roundThreshold as round_threshold FROM  (select *,'1' as tag from split_data4) a INNER JOIN (select *,'1' as tag from order_base) t ON a.tag=t.tag and   (TRIM(a.store_code) = '*' ) AND  (TRIM(a.category_id) = '*' ) AND  (TRIM(a.material_code) = '*' ))
, join_data43 as (SELECT t.*,a.priority ,a.roundUnitCode as round_unit_code,a.roundSafe as round_safe,a.roundThreshold as round_threshold FROM  (select *,'1' as tag from split_data4) a INNER JOIN (select *,'1' as tag from order_base) t ON a.tag=t.tag and  (TRIM(a.store_code) = '*' ) AND  (TRIM(a.material_code) = TRIM(t.material_code)))
, join_data44 as (SELECT t.*,a.priority ,a.roundUnitCode as round_unit_code,a.roundSafe as round_safe,a.roundThreshold as round_threshold FROM  (select *,'1' as tag from split_data4) a INNER JOIN (select *,'1' as tag from order_base) t ON a.tag=t.tag and  (TRIM(a.store_code) = TRIM(t.store_code)) AND  (TRIM(a.category_id) = '*' ) AND  (TRIM(a.material_code) = '*'))
, join_data45 as (SELECT t.*,a.priority ,a.roundUnitCode as round_unit_code,a.roundSafe as round_safe,a.roundThreshold as round_threshold FROM  (select *,'1' as tag from split_data4) a INNER JOIN (select *,'1' as tag from order_base) t ON a.tag=t.tag and  (TRIM(a.store_code) = '*') AND  (TRIM(a.category_id) = TRIM(t.category_id)) AND  (TRIM(a.material_code) = '*'))
, join_data46 as (SELECT t.*,a.priority ,a.roundUnitCode as round_unit_code,a.roundSafe as round_safe,a.roundThreshold as round_threshold FROM  (select *,'1' as tag from split_data4) a INNER JOIN (select *,'1' as tag from order_base) t ON a.tag=t.tag and  (TRIM(a.store_code) = TRIM(t.store_code)) AND  (TRIM(a.category_id) = TRIM(t.category_id)) AND  (TRIM(a.material_code) = '*'))
,specround as (
    select *, ROW_NUMBER() OVER (
      PARTITION BY shop_name, material_code 
      ORDER BY priority DESC
    ) AS rn from (SELECT * FROM join_data41
	                UNION 
                SELECT * FROM join_data42
	                UNION
                SELECT  * FROM join_data43
	                UNION 
                SELECT  * FROM join_data44
                    UNION 
                SELECT  * FROM join_data45
                    UNION 
                SELECT  * FROM join_data46)),
specroundNew as(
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
        round_threshold from specround where rn=1),

---- inputInventoryLevelNew
base4 as (
            select get_json_object(config_values_json, '$.HighPeakordercoefficient') as HighPeakordercoefficient,get_json_object(config_values_json, '$.materialDtos') as materialDtos,get_json_object(config_values_json, '$.priority') as priority,get_json_object(config_values_json, '$.effective') as effective,get_json_object(config_values_json, '$.categotyDtos') as categotyDtos,get_json_object(config_values_json, '$.inventoryLevel') as inventoryLevel,get_json_object(config_values_json, '$.inventoryLevelUnit') as inventoryLevelUnit,get_json_object(config_values_json, '$.inventoryLevelUnitCode') as inventoryLevelUnitCode,get_json_object(config_values_json, '$.orderNum') as orderNum,get_json_object(config_values_json, '$.orderNumUnit') as orderNumUnit,get_json_object(config_values_json, '$.orderNumUnitCode') as orderNumUnitCode,get_json_object(config_values_json, '$.orderType') as orderType,get_json_object(config_values_json, '$.LowPeakordercoefficient') as LowPeakordercoefficient,get_json_object(config_values_json, '$.shopDtos') as shopDtos
            from alg_prd.src_scm_config_field_value_group
            where ds=max_pt('alg_prd.src_scm_config_field_value_group')  and config_id in (select id from alg_prd.src_scm_config_field_type where ds =max_pt('alg_prd.src_scm_config_field_type')  and config_code='shuiweixian')
            and status = 0
            and  get_json_object(config_values_json, '$.status') = '0')
        ,split_data5 as (select a.HighPeakordercoefficient as HighPeakordercoefficient, replace(replace(replace(substring_index(substring_index(a.materialDtos, ',', t2.help_topic_id-10000 ), ',', - 1),'"',''),'[',''),']','') as material_code, a.priority as priority, a.effective as effective, replace(replace(replace(substring_index(substring_index(a.categotyDtos, ',', t5.help_topic_id-10000 ), ',', - 1),'"',''),'[',''),']','') as category_id, a.inventoryLevel as inventoryLevel, a.inventoryLevelUnit as inventoryLevelUnit, a.inventoryLevelUnitCode as inventoryLevelUnitCode, a.orderNum as orderNum, a.orderNumUnit as orderNumUnit, a.orderNumUnitCode as orderNumUnitCode, a.orderType as orderType, a.LowPeakordercoefficient as LowPeakordercoefficient, replace(replace(replace(substring_index(substring_index(a.shopDtos, ',', t14.help_topic_id-10000 ), ',', - 1),'"',''),'[',''),']','') as store_code FROM (select *,'1' as tag from base4) a  INNER JOIN (select *,'1' as tag from alg_prd.src_bi_tab_help_topic where ds= max_pt('alg_prd.src_bi_tab_help_topic')) t2 ON  a.tag = t2.tag and (t2.help_topic_id-10000) <= (length(a.materialDtos) - length(REPLACE(a.materialDtos, ',', '')) + 1) INNER JOIN (select *,'1' as tag from alg_prd.src_bi_tab_help_topic where ds= max_pt('alg_prd.src_bi_tab_help_topic')) t5 ON  a.tag = t5.tag and (t5.help_topic_id-10000) <= (length(a.categotyDtos) - length(REPLACE(a.categotyDtos, ',', '')) + 1) INNER JOIN (select *,'1' as tag from alg_prd.src_bi_tab_help_topic where ds= max_pt('alg_prd.src_bi_tab_help_topic')) t14 ON  a.tag = t14.tag and (t14.help_topic_id-10000) <= (length(a.shopDtos) - length(REPLACE(a.shopDtos, ',', '')) + 1) )

, join_data51 as (SELECT t.*,a.priority ,a.HighPeakordercoefficient as _high_peakordercoefficient,a.inventoryLevel as inventory_level,a.inventoryLevelUnit as inventory_level_unit,a.inventoryLevelUnitCode as inventory_level_unit_code,a.orderNum as order_num,a.orderNumUnit as order_num_unit,a.orderNumUnitCode as order_num_unit_code,a.orderType as order_type,a.LowPeakordercoefficient as _low_peakordercoefficient FROM  (select *,'1' as tag from split_data5) a INNER JOIN (select *,'1' as tag from order_base) t ON a.tag=t.tag and  (TRIM(a.store_code) = TRIM(t.store_code)) AND  (TRIM(a.material_code) = TRIM(t.material_code)))
, join_data52 as (SELECT t.*,a.priority ,a.HighPeakordercoefficient as _high_peakordercoefficient,a.inventoryLevel as inventory_level,a.inventoryLevelUnit as inventory_level_unit,a.inventoryLevelUnitCode as inventory_level_unit_code,a.orderNum as order_num,a.orderNumUnit as order_num_unit,a.orderNumUnitCode as order_num_unit_code,a.orderType as order_type,a.LowPeakordercoefficient as _low_peakordercoefficient FROM  (select *,'1' as tag from split_data5) a INNER JOIN (select *,'1' as tag from order_base) t ON a.tag=t.tag and   (TRIM(a.store_code) = '*' ) AND  (TRIM(a.category_id) = '*' ) AND  (TRIM(a.material_code) = '*' ))
, join_data53 as (SELECT t.*,a.priority ,a.HighPeakordercoefficient as _high_peakordercoefficient,a.inventoryLevel as inventory_level,a.inventoryLevelUnit as inventory_level_unit,a.inventoryLevelUnitCode as inventory_level_unit_code,a.orderNum as order_num,a.orderNumUnit as order_num_unit,a.orderNumUnitCode as order_num_unit_code,a.orderType as order_type,a.LowPeakordercoefficient as _low_peakordercoefficient FROM  (select *,'1' as tag from split_data5) a INNER JOIN (select *,'1' as tag from order_base) t ON a.tag=t.tag and  (TRIM(a.store_code) = '*' ) AND  (TRIM(a.material_code) = TRIM(t.material_code)))
, join_data54 as (SELECT t.*,a.priority ,a.HighPeakordercoefficient as _high_peakordercoefficient,a.inventoryLevel as inventory_level,a.inventoryLevelUnit as inventory_level_unit,a.inventoryLevelUnitCode as inventory_level_unit_code,a.orderNum as order_num,a.orderNumUnit as order_num_unit,a.orderNumUnitCode as order_num_unit_code,a.orderType as order_type,a.LowPeakordercoefficient as _low_peakordercoefficient FROM  (select *,'1' as tag from split_data5) a INNER JOIN (select *,'1' as tag from order_base) t ON a.tag=t.tag and  (TRIM(a.store_code) = TRIM(t.store_code)) AND  (TRIM(a.category_id) = '*' ) AND  (TRIM(a.material_code) = '*'))
, join_data55 as (SELECT t.*,a.priority ,a.HighPeakordercoefficient as _high_peakordercoefficient,a.inventoryLevel as inventory_level,a.inventoryLevelUnit as inventory_level_unit,a.inventoryLevelUnitCode as inventory_level_unit_code,a.orderNum as order_num,a.orderNumUnit as order_num_unit,a.orderNumUnitCode as order_num_unit_code,a.orderType as order_type,a.LowPeakordercoefficient as _low_peakordercoefficient FROM  (select *,'1' as tag from split_data5) a INNER JOIN (select *,'1' as tag from order_base) t ON a.tag=t.tag and  (TRIM(a.store_code) = '*') AND  (TRIM(a.category_id) = TRIM(t.category_id)) AND  (TRIM(a.material_code) = '*'))
, join_data56 as (SELECT t.*,a.priority ,a.HighPeakordercoefficient as _high_peakordercoefficient,a.inventoryLevel as inventory_level,a.inventoryLevelUnit as inventory_level_unit,a.inventoryLevelUnitCode as inventory_level_unit_code,a.orderNum as order_num,a.orderNumUnit as order_num_unit,a.orderNumUnitCode as order_num_unit_code,a.orderType as order_type,a.LowPeakordercoefficient as _low_peakordercoefficient FROM  (select *,'1' as tag from split_data5) a INNER JOIN (select *,'1' as tag from order_base) t ON a.tag=t.tag and  (TRIM(a.store_code) = TRIM(t.store_code)) AND  (TRIM(a.category_id) = TRIM(t.category_id)) AND  (TRIM(a.material_code) = '*'))
,shuiweixian as (
            select *, ROW_NUMBER() OVER (
              PARTITION BY shop_name, material_code 
              ORDER BY priority DESC
            ) AS rn from (SELECT * FROM join_data51
                            UNION 
                        SELECT * FROM join_data52
                            UNION
                        SELECT  * FROM join_data53
                            UNION 
                        SELECT  * FROM join_data54
                            UNION 
                        SELECT  * FROM join_data55
                            UNION 
                        SELECT  * FROM join_data56)),
    shuiweixianNew as(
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
            from shuiweixian where rn=1),


----inputShortSafeNew
base5 as (
            select get_json_object(config_values_json, '$.shopDtos') as shopDtos,get_json_object(config_values_json, '$.categotyDtos') as categotyDtos,get_json_object(config_values_json, '$.priority') as priority,get_json_object(config_values_json, '$.effective') as effective,get_json_object(config_values_json, '$.materialDtos') as materialDtos,get_json_object(config_values_json, '$.safeMinCot') as safeMinCot,get_json_object(config_values_json, '$.safeMaxCot') as safeMaxCot
            from alg_prd.src_scm_config_field_value_group
            where ds=max_pt('alg_prd.src_scm_config_field_value_group')  and config_id in (select id from alg_prd.src_scm_config_field_type where ds =max_pt('alg_prd.src_scm_config_field_type')  and config_code='dbpddclxstz')
            and status = 0
            and  get_json_object(config_values_json, '$.status') = '0')
        ,split_data6 as (select replace(replace(replace(substring_index(substring_index(a.shopDtos, ',', t1.help_topic_id-10000 ), ',', - 1),'"',''),'[',''),']','') as store_code, replace(replace(replace(substring_index(substring_index(a.categotyDtos, ',', t2.help_topic_id-10000 ), ',', - 1),'"',''),'[',''),']','') as category_id, a.priority as priority, a.effective as effective, replace(replace(replace(substring_index(substring_index(a.materialDtos, ',', t5.help_topic_id-10000 ), ',', - 1),'"',''),'[',''),']','') as material_code, a.safeMinCot as safeMinCot, a.safeMaxCot as safeMaxCot FROM (select *,'1' as tag from base5) a  INNER JOIN (select *,'1' as tag from alg_prd.src_bi_tab_help_topic where ds= max_pt('alg_prd.src_bi_tab_help_topic')) t1 ON  a.tag = t1.tag and (t1.help_topic_id-10000) <= (length(a.shopDtos) - length(REPLACE(a.shopDtos, ',', '')) + 1) INNER JOIN (select *,'1' as tag from alg_prd.src_bi_tab_help_topic where ds= max_pt('alg_prd.src_bi_tab_help_topic')) t2 ON  a.tag = t2.tag and (t2.help_topic_id-10000) <= (length(a.categotyDtos) - length(REPLACE(a.categotyDtos, ',', '')) + 1) INNER JOIN (select *,'1' as tag from alg_prd.src_bi_tab_help_topic where ds= max_pt('alg_prd.src_bi_tab_help_topic')) t5 ON  a.tag = t5.tag and (t5.help_topic_id-10000) <= (length(a.materialDtos) - length(REPLACE(a.materialDtos, ',', '')) + 1) )


, join_data61 as (SELECT t.*,a.priority ,a.safeMinCot as safe_min_cot,a.safeMaxCot as safe_max_cot FROM  (select *,'1' as tag from split_data6) a INNER JOIN (select *,'1' as tag from order_base) t ON a.tag=t.tag and  (TRIM(a.store_code) = TRIM(t.store_code)) AND  (TRIM(a.material_code) = TRIM(t.material_code)))
, join_data62 as (SELECT t.*,a.priority ,a.safeMinCot as safe_min_cot,a.safeMaxCot as safe_max_cot FROM  (select *,'1' as tag from split_data6) a INNER JOIN (select *,'1' as tag from order_base) t ON a.tag=t.tag and   (TRIM(a.store_code) = '*' ) AND  (TRIM(a.category_id) = '*' ) AND  (TRIM(a.material_code) = '*' ))
, join_data63 as (SELECT t.*,a.priority ,a.safeMinCot as safe_min_cot,a.safeMaxCot as safe_max_cot FROM  (select *,'1' as tag from split_data6) a INNER JOIN (select *,'1' as tag from order_base) t ON a.tag=t.tag and  (TRIM(a.store_code) = '*' ) AND  (TRIM(a.material_code) = TRIM(t.material_code)))
, join_data64 as (SELECT t.*,a.priority ,a.safeMinCot as safe_min_cot,a.safeMaxCot as safe_max_cot FROM  (select *,'1' as tag from split_data6) a INNER JOIN (select *,'1' as tag from order_base) t ON a.tag=t.tag and  (TRIM(a.store_code) = TRIM(t.store_code)) AND  (TRIM(a.category_id) = '*' ) AND  (TRIM(a.material_code) = '*'))
, join_data65 as (SELECT t.*,a.priority ,a.safeMinCot as safe_min_cot,a.safeMaxCot as safe_max_cot FROM  (select *,'1' as tag from split_data6) a INNER JOIN (select *,'1' as tag from order_base) t ON a.tag=t.tag and  (TRIM(a.store_code) = '*') AND  (TRIM(a.category_id) = TRIM(t.category_id)) AND  (TRIM(a.material_code) = '*'))
, join_data66 as (SELECT t.*,a.priority ,a.safeMinCot as safe_min_cot,a.safeMaxCot as safe_max_cot FROM  (select *,'1' as tag from split_data6) a INNER JOIN (select *,'1' as tag from order_base) t ON a.tag=t.tag and  (TRIM(a.store_code) = TRIM(t.store_code)) AND  (TRIM(a.category_id) = TRIM(t.category_id)) AND  (TRIM(a.material_code) = '*'))
,dbpddclxstz as (
            select *, ROW_NUMBER() OVER (
              PARTITION BY shop_name, material_code 
              ORDER BY priority DESC
            ) AS rn from (SELECT * FROM join_data61
                            UNION 
                        SELECT * FROM join_data62
                            UNION
                        SELECT  * FROM join_data63
                            UNION 
                        SELECT  * FROM join_data64
                            UNION 
                        SELECT  * FROM join_data65
                            UNION 
                        SELECT  * FROM join_data66)),
dbpddclxstzNew as(
            select 
                shop_name,
                material_code,
                safe_min_cot,
                safe_max_cot
            from dbpddclxstz where rn=1),

-- inputData.inputAvailableDays
base6 as (
            select get_json_object(config_values_json, '$.shopDtos') as shopDtos,get_json_object(config_values_json, '$.categotyDtos') as categotyDtos,get_json_object(config_values_json, '$.materialDtos') as materialDtos,get_json_object(config_values_json, '$.priority') as priority,get_json_object(config_values_json, '$.effective') as effective,get_json_object(config_values_json, '$.isDealBusiDay') as isDealBusiDay,get_json_object(config_values_json, '$.dayNums') as dayNums
            from alg_prd.src_scm_config_field_value_group
            where ds=max_pt('alg_prd.src_scm_config_field_value_group')  and config_id in (select id from alg_prd.src_scm_config_field_type where ds =max_pt('alg_prd.src_scm_config_field_type')  and config_code='dhhkyr')
            and status = 0
            and  get_json_object(config_values_json, '$.status') = '0')
        ,split_data7 as (select replace(replace(replace(substring_index(substring_index(a.shopDtos, ',', t1.help_topic_id-10000 ), ',', - 1),'"',''),'[',''),']','') as store_code, replace(replace(replace(substring_index(substring_index(a.categotyDtos, ',', t2.help_topic_id-10000 ), ',', - 1),'"',''),'[',''),']','') as category_id, replace(replace(replace(substring_index(substring_index(a.materialDtos, ',', t3.help_topic_id-10000 ), ',', - 1),'"',''),'[',''),']','') as material_code, a.priority as priority, a.effective as effective, a.isDealBusiDay as isDealBusiDay, a.dayNums as dayNums FROM (select *,'1' as tag from base6) a  INNER JOIN (select *,'1' as tag from alg_prd.src_bi_tab_help_topic where ds= max_pt('alg_prd.src_bi_tab_help_topic')) t1 ON  a.tag = t1.tag and (t1.help_topic_id-10000) <= (length(a.shopDtos) - length(REPLACE(a.shopDtos, ',', '')) + 1) INNER JOIN (select *,'1' as tag from alg_prd.src_bi_tab_help_topic where ds= max_pt('alg_prd.src_bi_tab_help_topic')) t2 ON  a.tag = t2.tag and (t2.help_topic_id-10000) <= (length(a.categotyDtos) - length(REPLACE(a.categotyDtos, ',', '')) + 1) INNER JOIN (select *,'1' as tag from alg_prd.src_bi_tab_help_topic where ds= max_pt('alg_prd.src_bi_tab_help_topic')) t3 ON  a.tag = t3.tag and (t3.help_topic_id-10000) <= (length(a.materialDtos) - length(REPLACE(a.materialDtos, ',', '')) + 1) )

        , join_data71 as (SELECT t.*,a.priority ,a.isDealBusiDay as is_deal_busi_day,a.dayNums as day_nums FROM  (select *,'1' as tag from split_data7) a INNER JOIN (select *,'1' as tag from order_base) t ON a.tag=t.tag and  (TRIM(a.store_code) = TRIM(t.store_code)) AND  (TRIM(a.material_code) = TRIM(t.material_code)))
, join_data72 as (SELECT t.*,a.priority ,a.isDealBusiDay as is_deal_busi_day,a.dayNums as day_nums FROM  (select *,'1' as tag from split_data7) a INNER JOIN (select *,'1' as tag from order_base) t ON a.tag=t.tag and   (TRIM(a.store_code) = '*' ) AND  (TRIM(a.category_id) = '*' ) AND  (TRIM(a.material_code) = '*' ))
, join_data73 as (SELECT t.*,a.priority ,a.isDealBusiDay as is_deal_busi_day,a.dayNums as day_nums FROM  (select *,'1' as tag from split_data7) a INNER JOIN (select *,'1' as tag from order_base) t ON a.tag=t.tag and  (TRIM(a.store_code) = '*' ) AND  (TRIM(a.material_code) = TRIM(t.material_code)))
, join_data74 as (SELECT t.*,a.priority ,a.isDealBusiDay as is_deal_busi_day,a.dayNums as day_nums FROM  (select *,'1' as tag from split_data7) a INNER JOIN (select *,'1' as tag from order_base) t ON a.tag=t.tag and  (TRIM(a.store_code) = TRIM(t.store_code)) AND  (TRIM(a.category_id) = '*' ) AND  (TRIM(a.material_code) = '*'))
, join_data75 as (SELECT t.*,a.priority ,a.isDealBusiDay as is_deal_busi_day,a.dayNums as day_nums FROM  (select *,'1' as tag from split_data7) a INNER JOIN (select *,'1' as tag from order_base) t ON a.tag=t.tag and  (TRIM(a.store_code) = '*') AND  (TRIM(a.category_id) = TRIM(t.category_id)) AND  (TRIM(a.material_code) = '*'))
, join_data76 as (SELECT t.*,a.priority ,a.isDealBusiDay as is_deal_busi_day,a.dayNums as day_nums FROM  (select *,'1' as tag from split_data7) a INNER JOIN (select *,'1' as tag from order_base) t ON a.tag=t.tag and  (TRIM(a.store_code) = TRIM(t.store_code)) AND  (TRIM(a.category_id) = TRIM(t.category_id)) AND  (TRIM(a.material_code) = '*'))
,dhhkyr as (
            select *, ROW_NUMBER() OVER (
              PARTITION BY shop_name, material_code 
              ORDER BY priority DESC
            ) AS rn from (SELECT * FROM join_data71
                            UNION 
                        SELECT * FROM join_data72
                            UNION
                        SELECT  * FROM join_data73
                            UNION 
                        SELECT  * FROM join_data74
                            UNION 
                        SELECT  * FROM join_data75
                            UNION 
                        SELECT  * FROM join_data76)),
inputAvailableDays as(
            select 
            shop_name,
            material_code,
            is_deal_busi_day,
            day_nums from dhhkyr where rn=1),
        
-- inputData.inputSpecialMaterialDosage
base7 as (
            select get_json_object(config_values_json, '$.priority') as priority,get_json_object(config_values_json, '$.effective') as effective,get_json_object(config_values_json, '$.shopDtos') as shopDtos,get_json_object(config_values_json, '$.categotyDtos') as categotyDtos,get_json_object(config_values_json, '$.materialDtos') as materialDtos,get_json_object(config_values_json, '$.tabNum') as tabNum,get_json_object(config_values_json, '$.materialDosage') as materialDosage,get_json_object(config_values_json, '$.dosageUnitCode') as dosageUnitCode
            from alg_prd.src_scm_config_field_value_group
            where ds=max_pt('alg_prd.src_scm_config_field_value_group')  and config_id in (select id from alg_prd.src_scm_config_field_type where ds =max_pt('alg_prd.src_scm_config_field_type')  and config_code='specialmaterialdosage')
            and status = 0
            and  get_json_object(config_values_json, '$.status') = '0')
        ,split_data8 as (select a.priority as priority, a.effective as effective, replace(replace(replace(substring_index(substring_index(a.shopDtos, ',', t3.help_topic_id-10000 ), ',', - 1),'"',''),'[',''),']','') as store_code, replace(replace(replace(substring_index(substring_index(a.categotyDtos, ',', t4.help_topic_id-10000 ), ',', - 1),'"',''),'[',''),']','') as category_id, replace(replace(replace(substring_index(substring_index(a.materialDtos, ',', t5.help_topic_id-10000 ), ',', - 1),'"',''),'[',''),']','') as material_code, a.tabNum as tabNum, a.materialDosage as materialDosage, a.dosageUnitCode as dosageUnitCode FROM (select *,'1' as tag from base7) a  INNER JOIN (select *,'1' as tag from alg_prd.src_bi_tab_help_topic where ds= max_pt('alg_prd.src_bi_tab_help_topic')) t3 ON  a.tag = t3.tag and (t3.help_topic_id-10000) <= (length(a.shopDtos) - length(REPLACE(a.shopDtos, ',', '')) + 1) INNER JOIN (select *,'1' as tag from alg_prd.src_bi_tab_help_topic where ds= max_pt('alg_prd.src_bi_tab_help_topic')) t4 ON  a.tag = t4.tag and (t4.help_topic_id-10000) <= (length(a.categotyDtos) - length(REPLACE(a.categotyDtos, ',', '')) + 1) INNER JOIN (select *,'1' as tag from alg_prd.src_bi_tab_help_topic where ds= max_pt('alg_prd.src_bi_tab_help_topic')) t5 ON  a.tag = t5.tag and (t5.help_topic_id-10000) <= (length(a.materialDtos) - length(REPLACE(a.materialDtos, ',', '')) + 1) )

        , join_data81 as (SELECT t.*,a.priority ,a.tabNum as tab_num,a.materialDosage as material_dosage,a.dosageUnitCode as dosage_unit_code FROM  (select *,'1' as tag from split_data8) a INNER JOIN (select *,'1' as tag from order_base) t ON a.tag=t.tag and  (TRIM(a.store_code) = TRIM(t.store_code)) AND  (TRIM(a.material_code) = TRIM(t.material_code)))
, join_data82 as (SELECT t.*,a.priority ,a.tabNum as tab_num,a.materialDosage as material_dosage,a.dosageUnitCode as dosage_unit_code FROM  (select *,'1' as tag from split_data8) a INNER JOIN (select *,'1' as tag from order_base) t ON a.tag=t.tag and   (TRIM(a.store_code) = '*' ) AND  (TRIM(a.category_id) = '*' ) AND  (TRIM(a.material_code) = '*' ))
, join_data83 as (SELECT t.*,a.priority ,a.tabNum as tab_num,a.materialDosage as material_dosage,a.dosageUnitCode as dosage_unit_code FROM  (select *,'1' as tag from split_data8) a INNER JOIN (select *,'1' as tag from order_base) t ON a.tag=t.tag and  (TRIM(a.store_code) = '*' ) AND  (TRIM(a.material_code) = TRIM(t.material_code)))
, join_data84 as (SELECT t.*,a.priority ,a.tabNum as tab_num,a.materialDosage as material_dosage,a.dosageUnitCode as dosage_unit_code FROM  (select *,'1' as tag from split_data8) a INNER JOIN (select *,'1' as tag from order_base) t ON a.tag=t.tag and  (TRIM(a.store_code) = TRIM(t.store_code)) AND  (TRIM(a.category_id) = '*' ) AND  (TRIM(a.material_code) = '*'))
, join_data85 as (SELECT t.*,a.priority ,a.tabNum as tab_num,a.materialDosage as material_dosage,a.dosageUnitCode as dosage_unit_code FROM  (select *,'1' as tag from split_data8) a INNER JOIN (select *,'1' as tag from order_base) t ON a.tag=t.tag and  (TRIM(a.store_code) = '*') AND  (TRIM(a.category_id) = TRIM(t.category_id)) AND  (TRIM(a.material_code) = '*'))
, join_data86 as (SELECT t.*,a.priority ,a.tabNum as tab_num,a.materialDosage as material_dosage,a.dosageUnitCode as dosage_unit_code FROM  (select *,'1' as tag from split_data8) a INNER JOIN (select *,'1' as tag from order_base) t ON a.tag=t.tag and  (TRIM(a.store_code) = TRIM(t.store_code)) AND  (TRIM(a.category_id) = TRIM(t.category_id)) AND  (TRIM(a.material_code) = '*'))
,specialmaterialdosage as (
            select *, ROW_NUMBER() OVER (
              PARTITION BY shop_name, material_code 
              ORDER BY priority DESC
            ) AS rn from (SELECT * FROM join_data81
                            UNION 
                        SELECT * FROM join_data82
                            UNION
                        SELECT  * FROM join_data83
                            UNION 
                        SELECT  * FROM join_data84
                            UNION 
                        SELECT  * FROM join_data85
                            UNION 
                        SELECT  * FROM join_data86)),
inputSpecialMaterialDosage as(
select shop_name,
    material_code,
    to_json(
        named_struct(
            'tab_num', tab_num,
            'material_dosage', material_dosage,
            'dosage_unit_code', dosage_unit_code
        )
    ) AS special_material_dosage_json from specialmaterialdosage where rn=1),
-- inputData.inputMaterialOverdue
base8 as (
            select get_json_object(config_values_json, '$.priority') as priority,get_json_object(config_values_json, '$.effective') as effective,get_json_object(config_values_json, '$.shopDtos') as shopDtos,get_json_object(config_values_json, '$.categotyDtos') as categotyDtos,get_json_object(config_values_json, '$.materialDtos') as materialDtos,get_json_object(config_values_json, '$.shelfLife') as shelfLife,get_json_object(config_values_json, '$.openQuantity') as openQuantity,get_json_object(config_values_json, '$.baseUnitCode') as baseUnitCode
            from alg_prd.src_scm_config_field_value_group
            where ds=max_pt('alg_prd.src_scm_config_field_value_group')  and config_id in (select id from alg_prd.src_scm_config_field_type where ds =max_pt('alg_prd.src_scm_config_field_type')  and config_code='materialoverdue')
            and status = 0
            and  get_json_object(config_values_json, '$.status') = '0')
        ,split_data9 as (select a.priority as priority, a.effective as effective, replace(replace(replace(substring_index(substring_index(a.shopDtos, ',', t3.help_topic_id-10000 ), ',', - 1),'"',''),'[',''),']','') as store_code, replace(replace(replace(substring_index(substring_index(a.categotyDtos, ',', t4.help_topic_id-10000 ), ',', - 1),'"',''),'[',''),']','') as category_id, replace(replace(replace(substring_index(substring_index(a.materialDtos, ',', t5.help_topic_id-10000 ), ',', - 1),'"',''),'[',''),']','') as material_code, a.shelfLife as shelfLife, a.openQuantity as openQuantity, a.baseUnitCode as baseUnitCode FROM (select *,'1' as tag from base8) a  INNER JOIN (select *,'1' as tag from alg_prd.src_bi_tab_help_topic where ds= max_pt('alg_prd.src_bi_tab_help_topic')) t3 ON  a.tag = t3.tag and (t3.help_topic_id-10000) <= (length(a.shopDtos) - length(REPLACE(a.shopDtos, ',', '')) + 1) INNER JOIN (select *,'1' as tag from alg_prd.src_bi_tab_help_topic where ds= max_pt('alg_prd.src_bi_tab_help_topic')) t4 ON  a.tag = t4.tag and (t4.help_topic_id-10000) <= (length(a.categotyDtos) - length(REPLACE(a.categotyDtos, ',', '')) + 1) INNER JOIN (select *,'1' as tag from alg_prd.src_bi_tab_help_topic where ds= max_pt('alg_prd.src_bi_tab_help_topic')) t5 ON  a.tag = t5.tag and (t5.help_topic_id-10000) <= (length(a.materialDtos) - length(REPLACE(a.materialDtos, ',', '')) + 1) )

, join_data91 as (SELECT t.*,a.priority ,a.shelfLife as shelf_life,a.openQuantity as open_quantity,a.baseUnitCode as base_unit_code FROM  (select *,'1' as tag from split_data9) a INNER JOIN (select *,'1' as tag from order_base) t ON a.tag=t.tag and  (TRIM(a.store_code) = TRIM(t.store_code)) AND  (TRIM(a.material_code) = TRIM(t.material_code)))
, join_data92 as (SELECT t.*,a.priority ,a.shelfLife as shelf_life,a.openQuantity as open_quantity,a.baseUnitCode as base_unit_code FROM  (select *,'1' as tag from split_data9) a INNER JOIN (select *,'1' as tag from order_base) t ON a.tag=t.tag and   (TRIM(a.store_code) = '*' ) AND  (TRIM(a.category_id) = '*' ) AND  (TRIM(a.material_code) = '*' ))
, join_data93 as (SELECT t.*,a.priority ,a.shelfLife as shelf_life,a.openQuantity as open_quantity,a.baseUnitCode as base_unit_code FROM  (select *,'1' as tag from split_data9) a INNER JOIN (select *,'1' as tag from order_base) t ON a.tag=t.tag and  (TRIM(a.store_code) = '*' ) AND  (TRIM(a.material_code) = TRIM(t.material_code)))
, join_data94 as (SELECT t.*,a.priority ,a.shelfLife as shelf_life,a.openQuantity as open_quantity,a.baseUnitCode as base_unit_code FROM  (select *,'1' as tag from split_data9) a INNER JOIN (select *,'1' as tag from order_base) t ON a.tag=t.tag and  (TRIM(a.store_code) = TRIM(t.store_code)) AND  (TRIM(a.category_id) = '*' ) AND  (TRIM(a.material_code) = '*'))
, join_data95 as (SELECT t.*,a.priority ,a.shelfLife as shelf_life,a.openQuantity as open_quantity,a.baseUnitCode as base_unit_code FROM  (select *,'1' as tag from split_data9) a INNER JOIN (select *,'1' as tag from order_base) t ON a.tag=t.tag and  (TRIM(a.store_code) = '*') AND  (TRIM(a.category_id) = TRIM(t.category_id)) AND  (TRIM(a.material_code) = '*'))
, join_data96 as (SELECT t.*,a.priority ,a.shelfLife as shelf_life,a.openQuantity as open_quantity,a.baseUnitCode as base_unit_code FROM  (select *,'1' as tag from split_data9) a INNER JOIN (select *,'1' as tag from order_base) t ON a.tag=t.tag and  (TRIM(a.store_code) = TRIM(t.store_code)) AND  (TRIM(a.category_id) = TRIM(t.category_id)) AND  (TRIM(a.material_code) = '*'))
,materialoverdue as (
            select *, ROW_NUMBER() OVER (
              PARTITION BY shop_name, material_code 
              ORDER BY priority DESC
            ) AS rn from (SELECT * FROM join_data91
                            UNION 
                        SELECT * FROM join_data92
                            UNION
                        SELECT  * FROM join_data93
                            UNION 
                        SELECT  * FROM join_data94
                            UNION 
                        SELECT  * FROM join_data95
                            UNION 
                        SELECT  * FROM join_data96))
,inputMaterialOverdue as(
            select 
                shop_name,
                material_code,
                shelf_life,
                open_quantity,
                base_unit_code
            from materialoverdue where rn=1)

-- SELECT 
--      COALESCE(a.shop_name, b.shop_name, c.shop_name, d.shop_name, e.shop_name, f.shop_name, g.shop_name, h.shop_name, i.shop_name) AS shop_name,
--     COALESCE(a.material_code, b.material_code, c.material_code, d.material_code, e.material_code, f.material_code, g.material_code, h.material_code, i.material_code) AS material_code,
--     a.max_target_inventory,
--     a.min_target_inventory,
--     a.a_1,
--     a.a_2,
--     a.a_3,
--     a.a_4,
--     a.b_1_1,
--     a.b_1_2,
--     a.b_2_1,
--     a.b_2_2,
--     a.c_1_1,
--     a.c_1_2,

--     b.primers_hood_json,

--     c.upper_coefficients,
--     c.lower_coefficient_1,
--     c.lower_coefficient_2,
--     c.lower_coefficient_3,
--     c.lower_coefficients,
--     c.upper_coefficient_1,
--     c.upper_coefficient_2,
--     c.upper_coefficient_3,

--     d.round_unit_code,
--     d.round_safe,
--     d.round_threshold,

--     e.inventory_level,
--     e.inventory_level_unit,
--     e.inventory_level_unit_code,
--     e.order_num,
--     e.order_type,
--     e.order_num_unit,
--     e.order_num_unit_code,
--     e._low_peakordercoefficient,
--     e._high_peakordercoefficient,

--     f.safe_min_cot,
--     f.safe_max_cot,

--     g.is_deal_busi_day,
--     g.day_nums,

--     h.special_material_dosage_json,

--     i.shelf_life,
--     i.open_quantity,
--     i.base_unit_code

-- FROM inputTarInvThresholdNew a ---# 海豹新 目标库存阈值数据
-- FULL OUTER JOIN inputPrimersHoodNew b  --- 
--     ON a.shop_name = b.shop_name AND a.material_code = b.material_code
-- FULL OUTER JOIN inputForzenHoodNew c 
--     ON a.shop_name = c.shop_name AND a.material_code = c.material_code
-- FULL OUTER JOIN specroundNew d 
--     ON a.shop_name = d.shop_name AND a.material_code = d.material_code
-- FULL OUTER JOIN shuiweixianNew e 
--     ON a.shop_name = e.shop_name AND a.material_code = e.material_code
-- FULL OUTER JOIN dbpddclxstzNew f 
--     ON a.shop_name = f.shop_name AND a.material_code = f.material_code
-- FULL OUTER JOIN inputAvailableDays g 
--     ON a.shop_name = g.shop_name AND a.material_code = g.material_code
-- FULL OUTER JOIN inputSpecialMaterialDosage h 
--     ON a.shop_name = h.shop_name AND a.material_code = h.material_code
-- FULL OUTER JOIN inputMaterialOverdue i 
--     ON a.shop_name = i.shop_name AND a.material_code = i.material_code;

-- 步骤 1：合并所有表中的 shop_name 和 material_code 并去重
, main_table AS (
    SELECT shop_name, material_code FROM inputTarInvThresholdNew
    UNION
    SELECT shop_name, material_code FROM inputPrimersHoodNew
    UNION
    SELECT shop_name, material_code FROM inputForzenHoodNew
    UNION
    SELECT shop_name, material_code FROM specroundNew
    UNION
    SELECT shop_name, material_code FROM shuiweixianNew
    UNION
    SELECT shop_name, material_code FROM dbpddclxstzNew
    UNION
    SELECT shop_name, material_code FROM inputAvailableDays
    UNION
    SELECT shop_name, material_code FROM inputSpecialMaterialDosage
    UNION
    SELECT shop_name, material_code FROM inputMaterialOverdue
)

-- 步骤 2：主表左连接其他表取出字段
insert overwrite table alg_prd.dwd_strategy_inputdata_sealstock_gensql_remake PARTITION(ds = ${todayhh})
SELECT 
    mt.shop_name,
    mt.material_code,
    a.max_target_inventory,
    a.min_target_inventory,
    a.a_1,
    a.a_2,
    a.a_3,
    a.a_4,
    a.b_1_1,
    a.b_1_2,
    a.b_2_1,
    a.b_2_2,
    a.c_1_1,
    a.c_1_2,

    b.primers_hood_json,

    c.upper_coefficients,
    c.lower_coefficient_1,
    c.lower_coefficient_2,
    c.lower_coefficient_3,
    c.lower_coefficients,
    c.upper_coefficient_1,
    c.upper_coefficient_2,
    c.upper_coefficient_3,

    d.round_unit_code,
    d.round_safe,
    d.round_threshold,

    e.inventory_level,
    e.inventory_level_unit,
    e.inventory_level_unit_code,
    e.order_num,
    e.order_type,
    e.order_num_unit,
    e.order_num_unit_code,
    e._low_peakordercoefficient,
    e._high_peakordercoefficient,

    f.safe_min_cot,
    f.safe_max_cot,

    g.is_deal_busi_day,
    g.day_nums,

    h.special_material_dosage_json,

    i.shelf_life,
    i.open_quantity,
    i.base_unit_code

FROM main_table mt
LEFT JOIN inputTarInvThresholdNew a 
    ON mt.shop_name = a.shop_name AND mt.material_code = a.material_code
LEFT JOIN inputPrimersHoodNew b 
    ON mt.shop_name = b.shop_name AND mt.material_code = b.material_code
LEFT JOIN inputForzenHoodNew c 
    ON mt.shop_name = c.shop_name AND mt.material_code = c.material_code
LEFT JOIN specroundNew d 
    ON mt.shop_name = d.shop_name AND mt.material_code = d.material_code
LEFT JOIN shuiweixianNew e 
    ON mt.shop_name = e.shop_name AND mt.material_code = e.material_code
LEFT JOIN dbpddclxstzNew f 
    ON mt.shop_name = f.shop_name AND mt.material_code = f.material_code
LEFT JOIN inputAvailableDays g 
    ON mt.shop_name = g.shop_name AND mt.material_code = g.material_code
LEFT JOIN inputSpecialMaterialDosage h 
    ON mt.shop_name = h.shop_name AND mt.material_code = h.material_code
LEFT JOIN inputMaterialOverdue i 
    ON mt.shop_name = i.shop_name AND mt.material_code = i.material_code;
---

select count(1) from(
select 
  shop_name,
  material_code
 FROM uat.ai_order_seal_stock_data_redesign
);


---
select * from   uat.ai_order_seal_stock_data_redesign ;
---
-- CREATE TABLE IF NOT EXISTS alg_prd.dwd_strategy_inputdata_sealstock_gensql_remake(
-- 	shop_name STRING,
-- 	 material_code STRING,
-- 	 max_target_inventory STRING,
-- 	 min_target_inventory STRING,
-- 	 a_1 STRING,
-- 	 a_2 STRING,
-- 	 a_3 STRING,
-- 	 a_4 STRING,
-- 	 b_1_1 STRING,
-- 	 b_1_2 STRING,
-- 	 b_2_1 STRING,
-- 	 b_2_2 STRING,
-- 	 c_1_1 STRING,
-- 	 c_1_2 STRING,
-- 	 primers_hood_json STRING,
-- 	 upper_coefficients STRING,
-- 	 lower_coefficient_1 STRING,
-- 	 lower_coefficient_2 STRING,
-- 	 lower_coefficient_3 STRING,
-- 	 lower_coefficients STRING,
-- 	 upper_coefficient_1 STRING,
-- 	 upper_coefficient_2 STRING,
-- 	 upper_coefficient_3 STRING,
-- 	 round_unit_code STRING,
-- 	 round_safe STRING,
-- 	 round_threshold STRING,
-- 	 inventory_level STRING,
-- 	 inventory_level_unit STRING,
-- 	 inventory_level_unit_code STRING,
-- 	 order_num STRING,
-- 	 order_type STRING,
-- 	 order_num_unit STRING,
-- 	 order_num_unit_code STRING,
-- 	 `_low_peakordercoefficient` STRING,
-- 	 `_high_peakordercoefficient` STRING,
-- 	 safe_min_cot STRING,
-- 	 safe_max_cot STRING,
-- 	 is_deal_busi_day STRING,
-- 	 day_nums STRING,
-- 	 special_material_dosage_json STRING,
-- 	 shelf_life STRING,
-- 	 open_quantity STRING,
-- 	 base_unit_code STRING) 
-- PARTITIONED BY (ds STRING) 
-- STORED AS ALIORC  
-- TBLPROPERTIES ('columnar.nested.type'='true',
--          'comment'='海豹回抽优化gensql模块重构') 
-- LIFECYCLE 100;