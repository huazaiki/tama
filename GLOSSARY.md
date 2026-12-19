# tama（Task Manager）

tama 是面向个人开发者的本地项目任务追踪工具。开发者、AI Agent 和脚本可以共同使用同一任务库。任务应当容易创建、容易被 Git 记录，也应当始终由用户掌握其内容。

## 核心概念

**Task**:
一个需要被记住、处理或追踪的个人工作单元。Task 有标题、生命周期状态以及可选的补充信息。
_Avoid_: Issue、Ticket

**Task Store**:
一组具有共同管理范围的 **Task**。一个项目可以包含多个 **Task Store**，子项目可以拥有自己的任务集合。
_Avoid_: Database、Workspace

**Task Document**:
描述单个 **Task** 的用户可读记录。它包含任务的标题、状态以及正文等信息，并且可以由用户直接编辑。
_Avoid_: Record、Entity

**HUID**:
Task 的稳定身份标识，由创建时的时间信息生成；它用于定位 Task，而不承担描述任务标题的职责。
_Avoid_: Task number、Sequence number

**Open Task**:
尚未完成、仍然需要用户关注或行动的 **Task**。
_Avoid_: Active Task、Pending Task

**Closed Task**:
已经完成或不再需要处理的 **Task**。
_Avoid_: Done Task、Resolved Task

**Status**:
描述 Task 是否仍然开放的二值生命周期状态，只区分 Open 和 Closed。
_Avoid_: State machine、Phase

**Tag**:
用户为 **Task** 自由添加的分类标记，无需预先登记。标签区分大小写，例如 `bug` 和 `Bug` 是两个不同的标签。
_Avoid_: Category、Label

**Priority**:
表示 **Task** 处理顺序的非负整数。数值越小越优先，0 为最高优先级。
_Avoid_: Severity、Importance
