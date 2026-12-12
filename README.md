# k-collections-btree

K0088 · 多路搜索树 · **实验性实现** · [MIT](LICENSE) · [生态目录](https://github.com/kense-labs/kense/tree/main/ecosystem)

内存 B+ 树，八路分支及叶链，i64 键值，重复键更新，支持下界查找、删除、分裂、合并、再分配和节点复用。按自然序比较无需哈希。只验证公开树操作，不覆盖外部直接改写节点、并发或磁盘恢复。

## 使用与验证

在消费项目运行 `k add kense-labs/k-collections-btree` 和 `k lock`，然后在源码中使用 `import collections_btree;`。

[实现](collections_btree.k) · [端到端示例](tests/e2e.k) · [验证记录与反例](verification/README.md)

~~~sh
k install --locked --offline
k test --locked --offline
k verify
k build --locked --offline
~~~

正逆序插入 12 个偶数键，更新重复项，14 种删除与 15 个精确或间隙查询，对照线性扫描核对下界、输出保留、完整遍历与计数。端到端另做两轮 521 键置换插删，每步比对数组并检查节点占用、叶深度和子树上界。

[设计](DESIGN.md)、[接口草案](API.md)和[验收规划](ACCEPTANCE.md)保留立项时的约定。已验证边界以当前证据为准。
