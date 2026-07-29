--@exclude_input=udi.ods_chain_scm_material_category_rel_df
--odps sql 
--********************************************************************--
--创建时间:2023-06-01 17:27:17
--创建者:临时账户-09 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

--DROP TABLE IF EXISTS uat.test_mendianlinyongguozhang_detail0401_0415;
--CREATE TABLE uat.test_mendianlinyongguozhang_detail0709 LIFECYCLE 1 AS
--DESCRIBE uat.test_mendianlinyongguozhang_detail0531

INSERT OVERWRITE TABLE alg_prd.ads_chain_scm_collect_di PARTITION(ds='${bizdate}')

SELECT  
        UUID() AS data_id
        ,CAST(a.collect_time AS DATETIME) AS collect_time
        ,a.shop_name
        ,b.parent_category_name --一级分类
        ,category_name --二级分类
        ,a.material_code
        ,a.material_name
        ,a.collect_number
        ,a.material_unit_name

        ,'' AS sap_number
        ,'' AS  material_base_unit_code

        ,COALESCE(a.unit_price,f.material_price) AS unit_price
        ,round(COALESCE(a.total_price,f.material_price* a.collect_number),4) AS total_price
        ,a.collect_type_name
        ,a.collect_reason
        ,a.general_ledger_name
        ,a.cost_name
        ,a.prctr_text
        ,sap_pz
        ,a.charge_against_status
        ,a.collect_status
        ,GETDATE() AS etl_time
        ,a.collect_time AS adb_date--业务日期-字符
        ,CAST(a.collect_time AS DATETIME ) AS adb_time--业务日期-日期
FROM    (
            SELECT  collect_time
                    ,shop_name
                    ,material_code
                    ,material_name
                    ,collect_number
                    ,material_unit_name
                    ,material_unit_code --物料基本单位编码
                    ,unit_price
                    ,total_price
                    ,collect_type_name
                    ,collect_reason
                    ,CONCAT(general_ledger_name,'-',general_ledger_code) AS general_ledger_name
                    ,CONCAT(cost_name,'-',cost_code) AS cost_name
                    ,CONCAT(prctr_text,'_',prctr_code) AS  prctr_text
                    ,sap_code
                    ,CASE   WHEN charge_against_status = 0 THEN '已领用'
                            WHEN charge_against_status = 1 THEN '已作废'
                            ELSE charge_against_status
                    END AS charge_against_status --0:未冲销（已领用），1:已冲销(已作废)
                    ,CASE   WHEN collect_status = 0 THEN '已过账'
                            WHEN collect_status = 1 THEN '未过账'
                            ELSE '计入成本'
                    END AS collect_status
                    ,shop_id
                    ,COALESCE(sap_batch_id,batch_id) AS sap_batch_id
                    ,CASE   WHEN collect_type_code = 'SCM_COLLECT_TYPE_NEW_03' THEN 'Z11'
                            ELSE '201'
                    END AS collect_type_code
            FROM    udi.ods_chain_scm_collect_df
            WHERE   ds = '${bizdate}'
            AND     REPLACE(SUBSTR(collect_time,1,10),'-','') ='${bizdate}'
        ) a
LEFT JOIN   (
                SELECT  material_code
                        ,parent_category_name --一级
                        ,category_name --二级
                FROM    udi.ods_chain_scm_material_category_rel_df --物料分类表
                WHERE   ds = MAX_PT("udi.ods_chain_scm_material_category_rel_df")
            ) b
ON      a.material_code = b.material_code
LEFT JOIN   (
                SELECT  SUBSTR(matnr,12,7) AS material_code -- 物料编码
                        ,bwkey AS sap_store_id -- sap编码
                        ,verpr AS material_price -- 价格
                FROM    udi.ods_caiwu_mbew_di
                WHERE   ds = '${bizdate}'
            ) f 
ON a.sap_code = f.sap_store_id 
AND a.material_code = f.material_code
LEFT JOIN   (--已过账才会有，未过账没有
                SELECT  shop_id
                        ,bill_code
                        ,material_code
                        ,bill_type
                        ,SPLIT(syn_message,'\\，')[1] AS sap_pz
                FROM    udi.src_chain_sap_synchronous_log_df --log表找sap凭证
                WHERE   ds = '${bizdate}'
                AND     dr = 'N'
                AND     syn_status = 'S' 
                GROUP BY  shop_id
                        ,bill_code
                        ,material_code
                        ,bill_type
                        ,SPLIT(syn_message,'\\，')[1] 
            ) d
ON      a.shop_id = d.shop_id
AND     a.sap_batch_id = d.bill_code
AND     a.collect_type_code = d.bill_type
AND     a.material_code = d.material_code








--LEFT JOIN 
--(
--SELECT * FROM 
--udi.ods_supply_scm_material_unit_conversion_view_df --物料单位换算表
--WHERE ds = MAX_PT("udi.ods_supply_scm_material_unit_conversion_view_df")
--) c  
--ON a.material_code = c.material_code
--AND a.material_unit_code = c.material_base_unit_code
--LEFT JOIN 
--(
--SELECT * FROM 
--udi.ods_supply_scm_unit_view_df --单位码表
--WHERE ds = MAX_PT("udi.ods_supply_scm_unit_view_df")
--) c1
--ON c.material_unit_code = c1.unit_code



--物料转换关系
--collect_number*NVL(unit_molecule,0)/unit_denominator)



--建表语句
--DROP TABLE  alg_prd_dev.ads_chain_collect_di;
--CREATE TABLE alg_prd_dev.ads_chain_collect_di(
--        data_id STRING    COMMENT 'data_id'
--        ,collect_time datetime    COMMENT '业务时间'
--        ,shop_name STRING    COMMENT '门店名称'
--        ,parent_category_name STRING    COMMENT '一级分类'
--        ,tegory_name STRING    COMMENT '二级分类'
--        ,material_code STRING    COMMENT '物料编码'
--        ,material_name STRING    COMMENT '物料名称'
--        ,collect_number STRING    COMMENT '数量'
--        ,material_unit_name STRING    COMMENT '单位'
--        ,sap_number STRING    COMMENT '合计SAP数量'
--        ,material_base_unit_code STRING    COMMENT 'SAP基本单位'
--        ,unit_price STRING    COMMENT '单价'
--        ,total_price STRING    COMMENT '金额'
--        ,collect_type_name STRING    COMMENT '领用类型'
--        ,collect_reason STRING    COMMENT '领用备注'
--        ,general_ledger_name STRING    COMMENT '总账科目'
--        ,cost_name STRING    COMMENT '成本中心'
--        ,prctr_text STRING    COMMENT '利润中心'
--        ,sap_pz STRING    COMMENT '凭证编码'
--        ,charge_against_status STRING    COMMENT '领用状态'
--        ,collect_status STRING    COMMENT '过账状态'
--        ,etl_time datetime    COMMENT 'etl_time'
--        ,adb_date STRING    COMMENT 'adb_date'
--        ,adb_time datetime    COMMENT 'adb_time'
--)  COMMENT '海报系统操作领用明细'
--PARTITIONED BY (ds STRING) 

																			