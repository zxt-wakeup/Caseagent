SELECT COUNT(1) from (
SELECT a.id, if(b.mbr_id is null,a.mbr_id,b.mbr_id) as mbr_id,a.ds
FROM (
    SELECT id, mbr_id,ds
    FROM uds.ads_cdp_segmentations_detail_di 
    WHERE id IN ('1005400','1005405','1005410','1005415') and ds = MAX_PT("uds.ads_cdp_segmentations_detail_di")
) a
LEFT JOIN (
    SELECT mbr_id, unionid
    FROM cmdm.dim_mbr_private_basic
    WHERE ds = MAX_PT("cmdm.dim_mbr_private_basic")
    GROUP BY mbr_id, unionid
) b ON a.mbr_id = b.unionid);


SELECT COUNT(mbr_id) FROM (
SELECT a.cdp_id, if(b.mbr_id is null,a.mbr_id,b.mbr_id) as mbr_id,a.ds
FROM (
    SELECT cdp_id, mbr_id,ds
    FROM uds.ads_cdp_segmentations_detail_di_last
    WHERE cdp_id IN ('1005401','1005406','1005411','1005416') and ds = 20240815
) a
LEFT JOIN (
    SELECT mbr_id, unionid
    FROM cmdm.dim_mbr_private_basic
    WHERE ds = MAX_PT("cmdm.dim_mbr_private_basic")
    GROUP BY mbr_id, unionid
) b ON a.mbr_id = b.unionid);


SELECT COUNT(1)
FROM uds.ads_cdp_segmentations_detail_di 
WHERE id IN ('1005400','1005405','1005410','1005415') and ds = MAX_PT("uds.ads_cdp_segmentations_detail_di");