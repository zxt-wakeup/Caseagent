'''PyODPS 3
请确保不要使用从 MaxCompute下载数据来处理。下载数据操作常包括Table/Instance的open_reader以及 DataFrame的to_pandas方法。 
推荐使用 PyODPS DataFrame（从 MaxCompute 表创建）和MaxCompute SQL来处理数据。
更详细的内容可以参考：https://help.aliyun.com/document_detail/90481.html
'''

import requests
import time
from typing import List, Dict, Optional

class FeishuApprovalDeleter:
    def __init__(self, user_access_token: str):
        """
        初始化飞书审批删除器
        
        :param user_access_token: 用户访问令牌
        """
        self.base_url = "https://open.feishu.cn/open-apis/approval/v4"
        self.headers = {
            "Authorization": f"Bearer {user_access_token}",
            "Content-Type": "application/json"
        }
    
    def query_external_approvals(self, start_time: int, end_time: int, page_size: int = 100) -> List[Dict]:
        """
        接口1: 查询三方定义
        
        :param start_time: 开始时间(毫秒时间戳)
        :param end_time: 结束时间(毫秒时间戳)
        :param page_size: 每页大小(1-100)
        :return: 三方定义列表
        """
        url = f"{self.base_url}/external_approvals"
        params = {
            "start_time": start_time,
            "end_time": end_time,
            "page_size": page_size
        }
        
        all_approvals = []
        has_more = True
        page_token = None
        
        while has_more:
            if page_token:
                params["page_token"] = page_token
            
            response = requests.get(url, headers=self.headers, params=params)
            response.raise_for_status()
            data = response.json()
            
            if data.get("code") != 0:
                raise Exception(f"查询三方定义失败: {data.get('msg')}")
            
            all_approvals.extend(data["data"]["external_approvals"])
            has_more = data["data"]["has_more"]
            page_token = data["data"].get("page_token")
            
            # 遵守频控限制(Tier 3: 100次/分)
            time.sleep(0.6)
        
        return all_approvals
    
    def query_approval_instances(self, approval_code: str, start_time: int, end_time: int) -> List[Dict]:
        """
        接口2: 查询三方定义下的审批实例
        
        注意: 文档中未提供完整接口细节，这里假设与标准审批实例查询类似
        实际使用时需要根据实际接口文档调整
        
        :param approval_code: 审批定义code
        :param start_time: 开始时间(毫秒时间戳)
        :param end_time: 结束时间(毫秒时间戳)
        :return: 审批实例列表
        """
        # 这里使用文档中提到的链接，但实际接口可能不同
        url = "https://open.feishu.cn/open-apis/approval/v4/instances/query"
        
        # 假设请求体结构如下(需根据实际接口调整)
        payload = {
            "approval_code": approval_code,
            "start_time": start_time,
            "end_time": end_time
        }
        
        response = requests.post(url, headers=self.headers, json=payload)
        response.raise_for_status()
        data = response.json()
        
        if data.get("code") != 0:
            raise Exception(f"查询审批实例失败: {data.get('msg')}")
        
        return data.get("data", {}).get("instances", [])
    
    def sync_delete_approval_instances(self, approval_code: str, instance_ids: List[str]) -> bool:
        """
        接口3: 同步删除三方审批实例
        
        注意: 文档中未提供完整接口细节，这里假设与标准审批实例同步类似
        实际使用时需要根据实际接口文档调整
        
        :param approval_code: 审批定义code
        :param instance_ids: 要删除的实例ID列表
        :return: 是否成功
        """
        # 这里使用文档中提到的链接，但实际接口可能不同
        url = f"{self.base_url}/external_instances"
        
        for instance_id in instance_ids:
            # 假设请求体结构如下(需根据实际接口调整)
            payload = {
                "approval_code": approval_code,
                "instance_id": instance_id,
                "status": "DELETED",
                "task_list": [],
                "cc_list": [],
                "update_mode": "REPLACE"
            }
            
            response = requests.post(url, headers=self.headers, json=payload)
            response.raise_for_status()
            data = response.json()
            
            if data.get("code") != 0:
                raise Exception(f"同步删除审批实例失败: {data.get('msg')}")
            
            # 遵守频控限制(Tier 4: 1000次/分 50次/秒)
            time.sleep(0.02)
        
        return True
    
    def delete_external_approval(self, approval_code: str) -> bool:
        """
        接口4: 删除三方审批定义
        
        :param approval_code: 审批定义code
        :return: 是否成功
        """
        url = f"{self.base_url}/external_approvals/{approval_code}"
        
        response = requests.delete(url, headers=self.headers)
        response.raise_for_status()
        data = response.json()
        
        if data.get("code") != 0:
            raise Exception(f"删除三方定义失败: {data.get('msg')}")
        
        return True
    
    def delete_approval_flow(self, start_time: int, end_time: int) -> None:
        """
        完整的删除三方审批定义流程
        
        :param start_time: 开始时间(毫秒时间戳)
        :param end_time: 结束时间(毫秒时间戳)
        """
        try:
            # 1. 查询三方定义
            print("步骤1: 查询三方定义...")
            approvals = self.query_external_approvals(start_time, end_time)
            print(f"找到 {len(approvals)} 个三方定义")
            
            for approval in approvals:
                approval_code = approval["approval_code"]
                print(f"\n处理审批定义: {approval_code}")
                
                try:
                    # 2. 查询审批实例
                    print("步骤2: 查询审批实例...")
                    instances = self.query_approval_instances(approval_code, start_time, end_time)
                    print(f"找到 {len(instances)} 个审批实例")
                    
                    if instances:
                        # 3. 同步删除审批实例
                        print("步骤3: 同步删除审批实例...")
                        instance_ids = [inst["instance_id"] for inst in instances]
                        self.sync_delete_approval_instances(approval_code, instance_ids)
                        print("审批实例已标记为删除")
                    
                    # 4. 删除三方定义
                    print("步骤4: 删除三方定义...")
                    self.delete_external_approval(approval_code)
                    print("三方定义已成功删除")
                
                except Exception as e:
                    print(f"处理审批定义 {approval_code} 时出错: {str(e)}")
                    continue
        
        except Exception as e:
            print(f"删除流程出错: {str(e)}")
            raise


# 使用示例
if __name__ == "__main__":
    # 替换为实际的user_access_token
    USER_ACCESS_TOKEN = "your_user_access_token_here"
    
    # 设置时间范围(毫秒时间戳)
    current_time = int(time.time() * 1000)
    one_day_ago = current_time - 24 * 60 * 60 * 1000  # 1天前
    
    deleter = FeishuApprovalDeleter(USER_ACCESS_TOKEN)
    deleter.delete_approval_flow(one_day_ago, current_time)