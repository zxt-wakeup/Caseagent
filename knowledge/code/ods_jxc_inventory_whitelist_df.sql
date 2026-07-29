--odps sql 
--********************************************************************--
--创建时间:2023-07-25 13:58:07
--创建者:孙文润 
--所属主题：(进销存)
--功能说明：（日盘点门店白名单数据表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;
--门店名称	物料大类名称	物料编码	物料名称	是否新增	新增日期



WITH tb AS (SELECT split_part(txzt_text,',',1)   AS store_name  --门店名称
                  ,split_part(txzt_text,',',2,2) AS wldl        --物料大类名称
                  ,split_part(txzt_text,',',3,3) AS is_ct              --城市
                  ,split_part(txzt_text,',',4,4) AS material_code        --物料编码
                  ,split_part(txzt_text,',',5,5) AS material_name        --物料名称
                  ,split_part(txzt_text,',',6,6) AS into_date            --新增日期
             FROM(SELECT REPLACE(REPLACE(REPLACE(REPLACE(txzt_text,'[',''),'\'',''),']',''),' ','') AS txzt_text
                            FROM alg_prd.src_jxc_inventory_whitelist_df
                            WHERE ds = MAX_PT('alg_prd.src_jxc_inventory_whitelist_df')))
INSERT OVERWRITE TABLE alg_prd.ods_jxc_inventory_whitelist_df PARTITION (ds = '${bizdate}')
SELECT store_name       --门店名称',
      ,wldl             --物料大类名称',
      ,is_ct            --城市',
      ,material_code    --物料编码',
      ,material_name    --物料名称',
      ,into_date        --新增日期'
FROM tb
;
