# 多路搜索树接口草案

建议导入名为 `collections_btree`。以下为讨论用伪签名，未承诺 K ABI。

```text
put(t, key, value) -> i64
get(t, key, out) -> bool
contains(t, key) -> bool
erase(t, key) -> i64
seek_ge(t, key, out) -> i64
min_pair(t, out) -> bool
max_pair(t, out) -> bool
entries(t, out)
len(t) -> i64
is_empty(t) -> bool
clear(t)
btree_diagnostic(rc) -> const u8[:]
```

| 契约 | 含义 |
| --- | --- |
| 输入 | 元素序列与操作，首个夹具使用「为多路搜索树构造最小有效元素序列与操作，调用 seek_ge。对照组覆盖空集、重复键与相同哈希」 |
| 成功 | 返回查询结果和容器状态，可按[验收用例](ACCEPTANCE.md)复核 |
| 失败 | 保留错误分类和出错上下文。非法操作不得破坏已有元素 |
| 生命周期 | 调用方持有输入。跨调用保存的数据须显式复制或转移所有权 |
