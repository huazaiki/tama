# 分诊标签

| 技能角色 | tama 标签 | 含义 |
| --- | --- | --- |
| needs-triage | needs-triage | 等待维护者评估 |
| needs-info | needs-info | 等待补充信息 |
| ready-for-agent | ready-for-agent | 规格充分，可交给 Agent 独立执行 |
| ready-for-human | ready-for-human | 需要人工实现 |
| wontfix | wontfix | 已决定不处理 |

更新分诊结果时，只替换任务文档 TAGS 中的分诊标签，保留其他标签。
分诊与任务生命周期分开管理，STATUS 只使用 OPEN 或 CLOSED。
