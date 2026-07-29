--@exclude_input=udi.ods_chain_scm_material_change_record_df
--odps sql 
--********************************************************************--
--创建时间:2023-03-08 17:36:02
--创建者:孙文润 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;



INSERT OVERWRITE TABLE alg_prd.ads_chain_scm_material_change_num_di PARTITION (ds='${bizdate}')
SELECT 
         f.parent_category_id --物料分类
        ,a.shop_id            --POS门店ID
        ,a.shop_name          --门店名称
        ,a.material_code      --物料编码
        ,a.material_name      --物料名称
        ,a.material_unit_code --物料单位编码
        ,a.material_unit      --物料单位
        ,ROUND(SUM(NVL(ABS(a.change_amount),0)),2) AS sale_quantity  --dish_num
    FROM udi.ods_chain_scm_material_change_record_df AS a
    JOIN udi.ods_chain_scm_material_category_rel_df AS f 
          ON f.ds = MAX_PT('udi.ods_chain_scm_material_category_rel_df')
         AND a.material_code = f.material_code
    WHERE a.ds = TO_CHAR(DATEADD(GETDATE(),-1,'dd'),'yyyymmdd')
    AND a.change_type = 'REDUCE_SALE' 
    AND a.change_time 
    BETWEEN CONCAT(TO_CHAR(TO_DATE('${bizdate}','yyyymmdd'),'yyyy-mm-dd'),' ','08:00:00') 
    AND CONCAT(TO_CHAR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'),1,'dd'),'yyyy-mm-dd'),' ','08:00:00')
    --AND shop_id = 'D08C6F4ED4000000B000000000140008'
    --    AND a.material_code IN ('3023745',
    --    '4026312',
    --    '4022782',
    --    '4020522',
    --    '4028508',
    --    '3001450',
    --    '4214663',
    --    '4031728',
    --    '4020799',
    --    '4027152')
    GROUP BY 
        f.parent_category_id
        ,a.shop_id
        ,a.shop_name
        ,a.material_code
        ,a.material_name
        ,a.material_unit_code
        ,a.material_unit
;