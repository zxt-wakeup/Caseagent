--odps sql 
--********************************************************************--
--创建时间:2023-07-14 10:11:24
--创建者:孙文润 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

ads_supply_sap_inentory_snapshot_df

  SELECT werks AS sap_store_code
            ,replace(matnr,'00000000000','') AS material_code
            ,labst
    FROM udi.ods_caiwu_mard_df 
    WHERE ds = '${bizdate}'
        AND mandt = '800'
        AND werks = '3951'
        AND replace(matnr,'00000000000','') IN ('4035667','4024897')
;

SELECT 
        werks AS sap_store_code
        ,replace(matnr,'00000000000','') AS materialCode
        ,labst as inventory
        ,labst
        FROM udi.ods_caiwu_mard_df 
        WHERE
        mandt = '800'
        AND labst != 0
        and werks = '3745'
        and matnr in ("000000000008010071")
        AND  ds = '${bizdate}'
         