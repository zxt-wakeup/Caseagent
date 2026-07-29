--odps sql 
--********************************************************************--
--创建时间:2023-07-14 17:02:15
--创建者:临时账户-13 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

select *,
       sum(nums) over (partition by mbr_level_name order by range_days) accumulate
from (select mbr_level_name,
             diff_days                 range_days,
             count(distinct mbr_id) as nums
      from alg_prd_dev.rfm_tmp_0712
      group by mbr_level_name,
               diff_days) t
where range_days >= 1
;


select *, sum(nums) over (partition by mbr_level_name order by bill_nums) accumulate
from (select mbr_level_name,
             bill_nums,
             count(distinct mbr_id) as nums
      from alg_prd_dev.rfm_tmp_0712
      group by mbr_level_name,
               bill_nums) t
;

SELECT  mbr_level_name
        ,range_money
        ,nums
        ,SUM(nums) OVER (PARTITION BY mbr_level_name ORDER BY SPLIT(range_money,'_')[0] ) accumulate
        ,SPLIT(range_money,'_')[0] AS rk
FROM    (
            SELECT  mbr_level_name
                    ,CONCAT(int(bill_money / 100) * 100,"-",(int(bill_money / 100) + 1) * 100) AS range_money
                    ,COUNT(DISTINCT mbr_id) AS nums
            FROM    alg_prd_dev.rfm_tmp_0712
            GROUP BY mbr_level_name
                     ,CONCAT(int(bill_money / 100) * 100,"-",(int(bill_money / 100) + 1) * 100)
        ) T
;