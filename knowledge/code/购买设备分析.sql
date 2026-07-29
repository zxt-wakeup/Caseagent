--odps sql 
--********************************************************************--
--创建时间:2023-07-25 10:47:55
--创建者:临时账户-09 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
SET odps.sql.type.system.odps2 = TRUE;

WITH
    device AS ( 
SELECT mbr_id ,device_id FROM 
( 
    SELECT GET_JSON_OBJECT(value,'$.properties.$track_signup_original_id') AS device_id 
    ,GET_JSON_OBJECT(value,'$.login_id') AS mbr_id 
    ,GET_JSON_OBJECT(value,'$.properties.all_platform') AS all_platform 
    ,GET_JSON_OBJECT(value,'$.properties.$city') AS city 
    FROM 
    udi.src_shence_events_di 
    WHERE CONCAT(ys,ms,ds) <= '${bizdate}' 
    --AND GET_JSON_OBJECT(value,'$.properties.all_platform') NOT IN ('门店点餐（iPad）','海外ipad') 
    AND GET_JSON_OBJECT(value,'$.properties.$track_signup_original_id') IN ( "90968a334108e901" ,"5A7B20C2-4AAA-415C-84A0-85181BF121C3" ,"8C18C8EA-2800-416A-9F75-A2751B22F4DA" ,"2FD7606B-3A6F-46A4-BD01-361015F412D9" ,"407D694E-7B1A-41BF-9B3A-1F9E24534F2C" ,"339854AA-8594-45C7-BCE7-2E57DE9BBBB0" ,"E3D8EC8D-ABEA-4B8A-946E-07CC804F5276" ,"0cb13cc6a2965387" ,"7493e2d1109e5cb5" ,"339854AA-8594-45C7-BCE7-2E57DE9BBBB0" ,"90968a334108e901" ,"cf1097482c1c9aef" ,"bca7cd6c7be28759" ,"1E1B5EF9-4050-4E9A-965B-A618EBC11AEF" ,"C04CB25E-905E-4941-A7F4-D03201AB2C9E" ,"19683FB4-C811-41BF-86CC-F9F40304EDEF" ,"941A978E-55F1-40F9-A3A1-FBDC7D8FE124" ,"403DB3D6-4A53-4469-9EC3-BD655FBE6B7C" ,"7493e2d1109e5cb5" ,"4BB12033-9FE2-489E-A9F3-D8C85D3EB859" ,"75C27A11-42B1-4E62-8300-DA65B56D4433" ,"6F2F3861-A9C3-4622-BDEB-69F6CF072960" ,"80F24336-E840-481F-BB36-F35DA7FFBE18" ,"982F6500-ABD3-4556-B022-43B8D7960303" ,"403DB3D6-4A53-4469-9EC3-BD655FBE6B7C" ,"7493e2d1109e5cb5" ,"619BBA13-21F2-45D0-AF91-311BA0690FE4" ,"E3D8EC8D-ABEA-4B8A-946E-07CC804F5276" ,"0cb13cc6a2965387" ,"EC4ACA2F-467D-46B0-8344-0CE97F76620D" ,"60B25C01-6145-43ED-86BC-626002DDFD3D" ,"44207A10-C5DB-4A65-89B0-F272DA5C2EE5" ,"B5545505-EA8D-43AC-94FF-2B25AA9CAADF" ,"d0bc0cd49dd745a9" ,"B263E1DB-69E0-4D20-92C3-AD4F82DF63A9" ,"80416851-772C-4851-8CA5-99D3D874AA12" ,"aec6be7f03f00c5f" ,"00b70e4ec3601473" ,"867D472E-A32C-4E98-811C-D340DECA77B4" ,"AA3EE304-04C7-46DA-A164-24A866CFC151" ,"4941e8a261337f04" ,"9EC2F7D7-C709-46ED-AAF8-184D45E3EE74" ,"284180CF-93BF-4E8D-BE98-3D5FB36CAF26" ,"B8914D37-A701-4AF4-9460-469EA01DDEBC" ,"80416851-772C-4851-8CA5-99D3D874AA12" ,"10b60a0a122591e2" ,"7410F7BA-A7E8-4615-8D26-5BC2DE132FE4" ,"29d46094d5b331ee" ,"ae30f6a44eb794ef" ,"67a1763975451bfe" ,"4e61f9d952e12661" ,"B932B5AE-51C1-4756-BA00-1FD92662D516" ,"45F2189B-4448-4CB3-9902-875A16AB8201" ,"e906e2ee332182a0" ,"EF09752E-1798-40F0-B729-ADA28EDA6096" ,"91DEB46C-4E4E-4CB3-9066-C044E2F302DB" ,"4bfd7cd63482a90c" ,"C0117F06-613D-4549-A36B-38D75DD18CF0" ,"D2D26C1B-91E4-4D4B-8ECF-52475524998F" ,"142A8914-DE31-4A86-B571-C97D094E443E" ,"65D24E9C-C456-4DCD-BF43-03C02BBCD8C0" ,"7a960e252ba01182" ,"90968a334108e901" ,"493C81E8-B64C-4412-99C6-54D204785D03" ,"b8d39d4b46d14a0e" ,"97B239BF-3949-4BC6-BDBE-B239DC8FFBF0" ,"481A824A-671B-4503-B633-DDA4C0600906" ,"28bb7e2be0979f8c" ,"9102B6BD-191E-47AA-971B-094D74056EAD" ,"4BA2EF2A-6286-49D3-A5CF-E55E93252C91" ,"2E6E3465-84E4-4BD5-A276-608CDB88D3F8" ,"AA3EE304-04C7-46DA-A164-24A866CFC151" ,"4941e8a261337f04" ) 
    ) GROUP BY mbr_id,device_id )    --CONCAT(GET_JSON_OBJECT(value,'$.properties.$model'),"_",GET_JSON_OBJECT(value,'$.properties.$track_signup_original_id')) AS device_id
,mbr AS (
SELECT  mbr_id
        ,mbr_level_name
        ,mbr_mobile
        ,mbr_discnt_name
        ,mbr_status_name
FROM    cmdm.dim_mbr_basic
WHERE   ds = MAX_PT("cmdm.dim_mbr_basic")  
),fr AS (
SELECT 
mbr_id
,mbr_level
,mbr_moblie
,createTime
,expireTime
FROM 
(
SELECT 
key AS mbr_id
,split(feature,'\\|')[1] AS mbr_moblie
,split(feature,'\\|')[0] AS mbr_level
,GET_JSON_OBJECT(execute_msg,'$.createTime') AS createTime
,GET_JSON_OBJECT(GET_JSON_OBJECT(execute_msg,'$.param'),'$.expireTime') AS expireTime
,ROW_NUMBER() OVER(PARTITION BY key ORDER BY GET_JSON_OBJECT(execute_msg,'$.createTime') DESC ) AS rn 
FROM 
alg_prd.dws_anticheat_rule_hi 
WHERE 
type='mbr'
AND 
ds>='20230508'
AND SUBSTRING(rule_code,1,2)  IN ('fr','bn')
AND execute_code = '1'
)
WHERE rn = 1
AND 
createtime <= '2023-07-25 00:00:00'
AND 
expireTime > GETDATE()
)
SELECT 
device.device_id
,mbr.mbr_id
,mbr.mbr_level_name
,mbr.mbr_mobile
,mbr.mbr_discnt_name
,mbr.mbr_status_name
,if(fr.mbr_id IS null ,"未冻结"，"冻结中") AS if_fr
from
device
LEFT JOIN
mbr
ON device.mbr_id = mbr.mbr_id
LEFT JOIN 
fr
ON mbr.mbr_id = fr.mbr_id