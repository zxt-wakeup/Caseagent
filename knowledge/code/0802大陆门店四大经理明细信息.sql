--odps sql 
--********************************************************************--
--创建时间:2023-08-02 11:15:47
--创建者:孙文润 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;


SELECT store_code
                 ,store_name
                 ,employ_name
                 ,employ_phone
                 ,job_name
                 ,employ_id
            FROM edw_prd.dwd_per_emp_staff_df AS a
            WHERE ds = MAX_PT('edw_prd.dwd_per_emp_staff_df')
            --AND job_name IN ('店经理','大堂经理','后堂经理','值班经理')
            AND empl_status = '在职'
            AND store_type = '大陆'
            AND EXISTS(SELECT 1
                    FROM alg_prd.dwd_jxc_meals_chain_df AS b
                    WHERE b.ds = 20230820
                      AND a.store_code = b.store_code
                      AND a.employ_phone = b.employ_phone
                    )
;

SELECT *
FROM alg_prd.dwd_jxc_meals_chain_df
WHERE ds = 20230820
;