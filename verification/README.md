# 有限域契约验证

- 实现提交 `ce66faca40c85a7b85187495fb88387301282d95`，工具 `k v0.4.1-65-gaa152f5 (runtime ad0b647c1a57)`
- [端到端程序](../tests/e2e.k) 通过。验证范围为内存 B+ 树，八路分支及叶链，i64 键值，重复键更新，支持下界查找、删除、分裂、合并、再分配和节点复用。按自然序比较无需哈希。只验证公开树操作，不覆盖外部直接改写节点、并发或磁盘恢复。
- [独立判据及枚举](model.k) 生成 420 个观察值，期望为真的有 334 个，为假的有 86 个。
- 输入边界为正逆序插入 12 个偶数键，更新重复项，14 种删除与 15 个精确或间隙查询，对照线性扫描核对下界、输出保留、完整遍历与计数。端到端另做两轮 521 键置换插删，每步比对数组并检查节点占用、叶深度和子树上界。
- 契约文件 SHA-256 为 `03dea51cfaf8502fe8d730c6faa006911a3d5f8a8331ffd5e42d28f80ccf9e95`。

## 结果

```text
states: 839 generated, 420 distinct, 0 left on queue, depth 2
actions (times enabled): Done=419 Evaluate=419
VERDICT: PASS
states: 841 generated, 421 distinct, 0 left on queue, depth 2
actions (times enabled): Done=420 Evaluate=420
VERDICT: PASS
```

TLC 穷举前 N−1 和全部 N 个观察值。每个编号由 K 测试程序的循环确定。每行包含编号、独立预期、实际判定与后置条件。模型校验判定相符且后置条件成立。检查对象是实际 K 代码在有限域内的结果表，不覆盖未枚举输入、真实并发交错、编译器正确性或外部服务行为。

## 反例

在临时副本把 `pos == t.nodes[id].n { return 1;` 改为 `pos + 1 >= t.nodes[id].n { return 1;` 后，第 5 号观察值出现反例。预期 1，实际 0，后置条件 0。模型中反转 Observed 判断也触发 ContractHolds 违规。原始源码未被更改。

## 复核

运行 `k run tests/e2e.k` 和 `k run verification/model.k`。正式复核使用 kense 主仓库的 [验证脚本](https://github.com/kense-labs/kense/blob/main/ecosystem/verify.py) 和 dmoka/skills 的 model-check-design 工具。
