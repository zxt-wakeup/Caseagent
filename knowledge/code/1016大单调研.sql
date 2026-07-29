--odps sql 
--********************************************************************--
--创建时间:2023-10-16 17:59:19
--创建者:孙文润 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;


SELECT store_code,store_name,ds,cs,COUNT(1)
FROM (SELECT store_code,store_name,ds,nvl(a.parent_id,a.pos_id) AS bt,COUNT(1) AS cs
    FROM edw_prd.dwd_trd_pos_bill_di AS a
    WHERE ds >= 20231001
    AND EXISTS(SELECT 1 FROM cmdm.dim_pub_store_basic AS b
                        WHERE b.ds = MAX_PT('cmdm.dim_pub_store_basic')
                            AND b.store_type = '大陆'
                            AND a.store_code = b.store_code
                        )
    GROUP BY store_code,store_name,ds,nvl(a.parent_id,a.pos_id))
WHERE cs >= 5 --并台大于等于5桌
GROUP BY store_code,store_name,ds,cs 

;

SELECT store_code,ds,nvl(a.parent_id,a.pos_id) AS bt,COUNT(1) AS cs
    FROM edw_prd.dwd_trd_pos_bill_di AS a
    WHERE ds = 20231010
    AND store_code = '122570'
    AND EXISTS(SELECT 1 FROM cmdm.dim_pub_store_basic AS b
                        WHERE b.ds = MAX_PT('cmdm.dim_pub_store_basic')
                            AND b.store_type = '大陆'
                            AND a.store_code = b.store_code
                        )
    GROUP BY store_code,ds,nvl(a.parent_id,a.pos_id)