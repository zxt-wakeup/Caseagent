'''PyODPS 3
请确保不要使用从 MaxCompute下载数据来处理。下载数据操作常包括Table/Instance的open_reader以及 DataFrame的to_pandas方法。 
推荐使用 PyODPS DataFrame（从 MaxCompute 表创建）和MaxCompute SQL来处理数据。
更详细的内容可以参考：https://help.aliyun.com/document_detail/90481.html
'''

'''
广告模型验证0722：新增两个活动的数据，做为数据验证。私域、短信各跑两个再。
广告模型样本获取及特征_0721_私域： 加入了私域训练样本
广告模型样本获取及特征_0714：加入随机试验的样本，并增加了特征。


'''