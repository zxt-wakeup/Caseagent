--odps sql 
--********************************************************************--
--创建时间:2023-12-25 18:12:31
--创建者:临时账户-09 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;


SELECT store_code AS "门店编码"
                 ,store_name AS "门店名称"
                 ,employ_name AS "人员姓名"
                 ,employ_phone AS "联系方式"
                 ,job_name AS "职位"
                 ,employ_id AS "员工编码"
            FROM edw_prd.dwd_per_emp_staff_df AS a
            WHERE ds = MAX_PT('edw_prd.dwd_per_emp_staff_df')
            --AND job_name IN ('店经理','大堂经理','后堂经理','值班经理')
            AND empl_status = '在职'
            AND store_type = '大陆'
            AND job_name IN ('店经理','水吧员','门迎组二徒弟酒水员','库管','后堂经理','大堂经理')