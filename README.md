# k-collections-btree

K0088 · 多路搜索树 · **v0.2.0** · K `>=0.8.5` · [MIT](LICENSE) · [生态目录](https://github.com/kense-labs/kense/tree/main/ecosystem)

内存 B+ 树，八路分支及叶链，i64 键值，重复键更新，支持下界查找、删除、分裂、合并、再分配和节点复用。按自然序比较无需哈希。只验证公开树操作，不覆盖外部直接改写节点、并发或磁盘恢复。

## 架构与安装

公开接口与实现位于 [`collections_btree.k`](collections_btree.k)。

在消费项目运行以下命令安装并锁定兼容版本，随后在源码中 `import collections_btree;`：

```sh
k add kense-labs/k-collections-btree --version "^0.2.0"
k lock
k audit
```

## 本地验证与版本演进

[实现](collections_btree.k) · [端到端测试](tests/e2e.k) · [形式化验证与反例](verification/README.md) · [变更日志](CHANGELOG.md)

```sh
k task ci
# 或分步执行：
k install --locked --offline
k test --locked --offline
k verify
k build --locked --offline
k publish --dry-run
```

验证域：正逆序插入 12 个偶数键，更新重复项，14 种删除与 15 个精确或间隙查询，对照线性扫描核对下界、输出保留、完整遍历与计数。端到端另做两轮 521 键置换插删，每步比对数组并检查节点占用、叶深度和子树上界。

[设计](DESIGN.md)、[接口草案](API.md)与[验收规划](ACCEPTANCE.md)保留立项约定；版本演进遵循 [SemVer 2.0.0](https://github.com/kense-labs/kense/blob/main/ecosystem/VERSIONING.md)。
