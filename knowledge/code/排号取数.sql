--odps sql 
--********************************************************************--
--创建时间:2025-06-03 13:33:11
--创建者:冯毅-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;



SELECT 
    member_id,
    sum(if(a.city_name!=b.city_name,1,0)) 排号城市就餐城市不一致订单数,
    count(1) 总排号数
    -- sum(if(a.city_name!=b.city_name,1,0))/count(1) rate
FROM    
(
    SELECT member_id,a.ds,market_type,b.city_name
    FROM 
    uds.ads_trd_store_blacksea_row_num_details_di a
    INNER JOIN  (
        SELECT *
        FROM cmdm.dim_pub_store_basic
        WHERE ds=MAX_PT('cmdm.dim_pub_store_basic')
    ) b on a.store_code = b.store_code
    WHERE a.ds <= '20250602' AND a.ds >= '20250519' and number_status=2
    and nvl(member_id,'')!=''
)a 
LEFT JOIN 
(select mbr_id,a.ds,
        case when time_region ='08:00-13:59' THEN '午市'
        when time_region ='14:00-16:59' THEN '午市'
        when time_region ='17:00-21:59' THEN '晚市'
        ELSE '夜市' END market_type,b.city_name
    from edw_prd.dwd_trd_pos_bill_di a 
    INNER JOIN  (
        SELECT *
        FROM cmdm.dim_pub_store_basic
        WHERE ds=MAX_PT('cmdm.dim_pub_store_basic')
    ) b on a.store_code = b.store_code
 where a.ds <= '20250602' AND a.ds >= '20250519'
 and sales_mode=1 and nvl(mbr_id,'')!=''
)b
ON a.member_id=b.mbr_id and a.ds=b.ds and a.market_type=b.market_type
GROUP BY member_id
HAVING 总排号数>=5


HAVING rate>0.4








SELECT member_id,COLLECT_LIST(store_name),count(1) cnt
FROM 
uds.ads_trd_store_blacksea_row_num_details_di
WHERE ds = '${bizdate}' and number_status=2
GROUP BY member_id
HAVING cnt>1


SELECT 
    member_id,
    COUNT(a.member_id) cnt1,
    COUNT(b.mbr_id) cnt2
FROM    
(
    SELECT *
    FROM 
    uds.ads_trd_store_blacksea_row_num_details_di
    WHERE ds <= '20250602' AND ds >= '20250519' and number_status=2
)a 
LEFT JOIN 
(select * from edw_prd.dwd_trd_pos_bill_di  where ds <= '20250602' AND ds >= '20250519')b
ON a.member_id=b.mbr_id and a.ds=b.ds
GROUP BY a.member_id
HAVING cnt1>=5 and cnt2<=3


SELECT 
    *
from
(select member_id
from uds.ads_trd_store_blacksea_row_num_details_di where ds <= '20250602' AND ds >= '20250519')a 
LEFT JOIN 
(select * from edw_prd.dwd_trd_pos_bill_di  where ds <= '20250602' AND ds >= '20250519' )b
ON a.member_id=b.mbr_id and a.ds=b.ds
WHERE  ;


select q_customer_key,city_name,a.ds,count(1) cnt
from (select * from udi.src_paihao_q_number_list_bak_di where ds <= '20250602' AND ds >= '20250519'
 and nvl(q_customer_key,'') != '') a
INNER JOIN  (
    SELECT *
    FROM cmdm.dim_pub_store_basic
    WHERE ds=MAX_PT('cmdm.dim_pub_store_basic')
) b on a.store_id = b.store_no
GROUP BY q_customer_key,city_name,a.ds
ORDER BY cnt DESC

select * from udi.src_tydc_order_maininfo_di  where ds <= '20250602' AND ds >= '20250519'
and customer_key='n-88907328428992'
6B1A58DAF2BC9AAF0F4E9751EDC87000	100656	北京六店	2025-06-02 12:28:26	2025-06-02 14:01:03	2025-06-02 14:01:05	2025-06-02 00:00:00	2025-06-02 12:28:26	2025-06-02 14:01:05	2025-06-02 14:01:05	2025060200206	n-32981464	西单店	\N	2	0	\N	1	\N	105	\N	\N	11249314	薛雨晴	\N	\N	10000073	苏珂	08:00-13:59	12	0	0	0	0	1	0	0	0.0	0.0	0.0	0.0	1	4	4	461.0	461.0	461.0	0.0	10.0	0.0	0.0	461.0	0.0	0.0	0.0	0.0	0.0	0.0	0.0	0.0	0.0	461.0	451.0	大陆	2025-06-03 09:09:37	\N	\N	\N	\N	\N	\N	\N	\N	0	0	\N	0	0.0	\N	\N	\N	\N	\N	20250602