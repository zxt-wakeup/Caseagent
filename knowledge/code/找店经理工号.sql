--odps sql 
--********************************************************************--
--创建时间:2024-02-01 15:26:34
--创建者:临时账户-09 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

--第一期推送 广州、北京、上海、深圳地区各店店经理 共240家涉及227个店经理
SELECT  employ_id
        ,employ_name
        ,employ_phone
        ,hire_date
        ,job_name
        ,store_name
        ,empl_rcd
FROM    cmdm.dim_per_emp_staff
WHERE   ds = '${bizdate}'
AND     empl_status = '在职'
AND     (store_name LIKE '%北京%' OR store_name LIKE '%上海%' OR store_name LIKE '%广州%' OR store_name LIKE '%深圳%')
AND     job_name = "店经理"
AND     empl_rcd = 0

--第二期2+11个省市
SELECT  employ_id
        ,employ_name
        ,employ_phone
        ,hire_date
        ,job_name
        ,store_name
        ,empl_rcd
        ,province_name
FROM    cmdm.dim_per_emp_staff
WHERE   ds = '${bizdate}'
AND     empl_status = '在职'
AND     
(store_name LIKE '%天津%' OR store_name LIKE '%重庆%' OR province_name LIKE '%山西%' OR province_name LIKE '%河南%'
 OR province_name LIKE '%河北%' OR province_name LIKE '%浙江%' OR province_name LIKE '%江苏%' OR province_name LIKE '%安徽%' 
 OR province_name LIKE '%福建%' OR province_name LIKE '%江西%'
 OR province_name LIKE '%湖北%' OR province_name LIKE '%湖南%' 
 )
AND     job_name = "店经理"
AND     empl_rcd = 0

--第三期：剩余334个店经理
SELECT  employ_id
        ,employ_name
        ,employ_phone
        ,hire_date
        ,job_name
        ,store_name
        ,empl_rcd
        ,province_name
FROM    cmdm.dim_per_emp_staff
WHERE   ds = '${bizdate}'
AND     empl_status = '在职'
AND     
( province_name LIKE '%内蒙%' OR province_name LIKE '%广西%'
 OR province_name LIKE '%宁夏%' OR province_name LIKE '%新疆%' OR province_name LIKE '%西藏%' OR province_name LIKE '%辽宁%' 
 OR province_name LIKE '%吉林%' OR province_name LIKE '%黑龙江%' OR province_name LIKE '%四川%' OR province_name LIKE '%贵州%'
 OR province_name LIKE '%山东%' OR province_name LIKE '%海南%' OR province_name LIKE '%云南%' OR province_name LIKE '%陕西%'
 OR province_name LIKE '%甘肃%' OR province_name LIKE '%青海%'
 )
AND     job_name = "店经理"
AND     empl_rcd = 0



-- SELECT  employ_id
--         ,employ_name
--         ,employ_phone
--         ,hire_date
--         ,job_name
--         ,store_name
--         ,empl_rcd
-- FROM    cmdm.dim_per_emp_staff
-- WHERE   ds = '${bizdate}'
-- AND     empl_status = '在职'
-- AND      (store_name NOT LIKE '%北京%' AND store_name NOT LIKE '%上海%' AND  store_name NOT LIKE '%广州%' AND store_name NOT LIKE '%深圳%')
-- AND     job_name = "店经理"
-- AND     empl_rcd = 0