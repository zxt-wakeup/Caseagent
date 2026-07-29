--odps sql 
--********************************************************************--
--创建时间:2023-12-26 13:41:11
--创建者:临时账户-09 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

WITH tb AS (SELECT
                uuid() AS data_id,
                cal_day,
                if_znkhmd,
                store_name,
                dish_code,
                dish_name,
                bom_name,
                category_name,
                material_code,
                material_name,
                if_kh,
                receive_time_recent,
                receive_num_recent,
                trans_inventory_all,
                add_last1,
                receive_num_week,
                open_num_low,
                open_num_high,
                reduce_last1,
                hb_kc,
                labst,
                unit_type,
                getdate() AS etl_time,
                TO_DATE('${bizdate}','yyyymmdd') AS adb_time,
                ---------------------规则--------------------------------
                ---新物料未配置
                CASE WHEN NVL(reduce_last1,0) > 0    --流水
                    AND NVL(receive_num_week,0) = 0  --近一周订货数
                    AND NVL(labst,0) = 0   --sap库存
                    AND NVL(hb_kc,0) <= 0  --海豹库存
                    THEN '是' ELSE '否' END AS IS_1,
                ---物料未配置bom
                CASE WHEN NVL(reduce_last1,0) = 0    --流水
                    AND NVL(receive_num_week,0) > 0  --近一周订货数
                    AND NVL(labst,0) > 0   --sap库存
                    AND NVL(hb_kc,0) > 0  --海豹库存
                    THEN '是' ELSE '否' END AS IS_2,
                ---用量或规格配置错误
                CASE WHEN NVL(reduce_last1,0) > 0    --流水
                    AND NVL(receive_num_week,0) > 0  --近一周订货数
                    AND NVL(labst,0) > 0   --sap库存
                    AND NVL(hb_kc,0) <= 0  --海豹库存
                    THEN '是' ELSE '否' END AS IS_3,
                ---物料扣减异常
                CASE WHEN NVL(reduce_last1,0) > 0    --流水
                    AND NVL(receive_num_week,0) = 0  --近一周订货数
                    AND NVL(labst,0) = 0   --sap库存
                    AND NVL(hb_kc,0) <= 0  --海豹库存
                    THEN '是' ELSE '否' END AS IS_4,
                ---库存异常
                CASE WHEN NVL(reduce_last1,0) = 0    --流水
                    AND NVL(receive_num_week,0) = 0  --近一周订货数
                    AND NVL(labst,0) > 0   --sap库存
                    --AND NVL(hb_kc) <= 0  --海豹库存
                    THEN '是' ELSE '否' END AS IS_5,
                ---大盘盘点错误
                CASE WHEN NVL(reduce_last1,0) > 0    --流水
                    AND NVL(receive_num_week,0) = 0  --近一周订货数
                    AND NVL(labst,0) > 0   --sap库存
                    --AND NVL(hb_kc) <= 0  --海豹库存
                    THEN '是' ELSE '否' END AS IS_6,
                ---历史扣减错误
                CASE WHEN NVL(reduce_last1,0) = 0    --流水
                    AND NVL(receive_num_week,0) = 0  --近一周订货数
                    AND NVL(labst,0) = 0   --sap库存
                    AND NVL(hb_kc,0) <= 0  --海豹库存
                    THEN '是' ELSE '否' END AS IS_7,
                ---门店已无物料
                CASE WHEN NVL(reduce_last1,0) = 0    --流水
                    AND NVL(receive_num_week,0) = 0  --近一周订货数
                    AND NVL(labst,0) = 0   --sap库存
                    AND NVL(hb_kc,0) <= 0  --海豹库存
                    AND if_kh = '不可开货' --蜀海开货状态
                    THEN '是' ELSE '否' END AS IS_8,
                ---门店不使用物料
                CASE WHEN NVL(reduce_last1,0) = 0    --流水
                    AND NVL(receive_num_week,0) = 0  --近一周订货数
                    AND NVL(labst,0) = 0   --sap库存
                    AND NVL(hb_kc,0) <= 0  --海豹库存
                    AND if_kh = '可开货' --蜀海开货状态
                    THEN '是' ELSE '否' END AS IS_9,
                ---正常1
                CASE WHEN NVL(reduce_last1,0) = 0    --流水
                    AND NVL(receive_num_week,0) = 0  --近一周订货数
                    AND NVL(labst,0) = 0   --sap库存
                    AND NVL(hb_kc,0) <= 0  --海豹库存
                    AND if_kh = '可开货' --蜀海开货状态
                    THEN '是' ELSE '否' END AS IS_10,
                ---正常2
                CASE WHEN NVL(reduce_last1,0) = 0    --流水
                    AND NVL(receive_num_week,0) = 0  --近一周订货数
                    AND NVL(labst,0) = 0   --sap库存
                    AND NVL(hb_kc,0) <= 0  --海豹库存
                    AND if_kh = '不可开货' --蜀海开货状态
                    THEN '是' ELSE '否' END AS IS_11
                    

                FROM alg_prd.dwd_jxc_bom_warning_di
                WHERE   ds='${bizdate}'
                AND  category_name not IN ("底料及礼盒","调味酱料","调味油汁","后厨用品","花卉","前厅用品","手作饮品类","蔬果水饮"，"水果","赠送及其他"))
INSERT OVERWRITE TABLE alg_prd.ads_jxc_bom_warning_di PARTITION (ds='${bizdate}') 
SELECT
                uuid() AS data_id,
                cal_day,
                if_znkhmd,
                store_name,
                dish_code,
                dish_name,
                bom_name,
                category_name,
                material_code,
                material_name,
                if_kh,
                receive_time_recent,
                receive_num_recent,
                trans_inventory_all,
                add_last1,
                receive_num_week,
                open_num_low,
                open_num_high,
                reduce_last1,
                hb_kc,
                labst,
                unit_type,
                getdate() AS etl_time,
                TO_DATE('${bizdate}','yyyymmdd') AS adb_time,
                ---------------------规则--------------------------------
                ---新物料未配置
                IS_1,
                ---物料未配置bom
                IS_2,
                ---用量或规格配置错误
                IS_3,
                ---物料扣减异常
                IS_4,
                ---库存异常
                IS_5,
                ---大盘盘点错误
                IS_6,
                ---正常1
                IS_10,
                ---正常2
                IS_11
FROM tb
WHERE 
  ---历史扣减错误
  IS_7 = '否'
  ---门店已无物料
  AND IS_8 = '否'
  ---门店不使用物料
  AND IS_9 = '否'
 -- AND store_name = '重庆一店'
;