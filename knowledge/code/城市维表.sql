--odps sql 
--********************************************************************--
--创建时间:2024-03-11 11:26:28
--创建者:临时账户-09 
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
              ,city_name
              ,manager_name, pos_store_id, store_no
      FROM    cmdm.dim_pub_store_basic_simple  
      WHERE   ds = '${bizdate}'
      AND     pos_store_id = "4BC284697C65D291000163E10FA4A047"