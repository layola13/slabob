# SLA demo -> Rattle 差分小测试（2026-12-27 第四轮 B，--unproved，禁止查证明）

口径：8 个最小自包含 demo 语义等价双写（SLA `let` 默认可变；Rattle `let` 不可变/`let mut` 可变，
Rattle main 返回 u8 作 exit，SLA 返回 i32）；小测试差分，不全量编译、不跑全量单元测试。
复跑：`./run_diff.sh`（编译时间 3 次取中位，htch-runtime 本地口径）。
两边均无 `println!`（SLA 词法拒 `!`，Rattle oracle 无此宏），故 stdout 皆空、靠 exit 对照。

| 例 | SLA exit/stdout/编译/大小 | Rattle exit/stdout/编译/大小 | 判定 |
|---|---|---|---|
| d1_fib | 42 / [] / 34ms / 23408B | 42 / [] / 9ms / 63376B | 一致 |
| d2_vec | 42 / [] / 29ms / 23416B | 编译拒 `nothing named Vec is in scope` | oracle 无 std，非 SLA 缺口 |
| d3_struct | 42 / [] / 32ms / 23376B | 42 / [] / 8ms / 63344B | 一致（见下线性注） |
| d4_enum | 42 / [] / 35ms / 23456B | 42 / [] / 8ms / 63344B | 一致 |
| d5_loop | 42 / [] / 26ms / 23376B | 42 / [] / 7ms / 63344B | 一致 |
| d6_option | 42 / [] / 26ms / 23376B | 编译拒 `nothing named Option is in scope` | oracle 无 std，非 SLA 缺口 |
| d7_array | 42 / [] / 35ms / 23376B | 42 / [] / 11ms / 63344B | 一致 |
| d8_generic | 42 / [] / 59ms / 23416B | 42 / [] / 18ms / 63344B | 一致 |

结论：6/8 双通且 exit/stdout 全一致；2 例 Rattle oracle 无 std 库（Vec/Option 不在作用域）无法对照。
速度：Rattle 单模块 unproved 7-18ms，SLA 26-59ms（约 3-4x 慢，皆秒级以下，无分钟级问题）；
产物 SLA ~23.4KB 约为 Rattle ~63.3KB 的 37%。含证明口径未测（禁止查证明）。

## 缺口/差异记录（不擅自大改编译器）

1. **Rattle 线性类型**（d3）：struct 值不能隐式丢弃，`p.x + p.y` 被拒
   （"a value that can't be dropped is lost here"），须解构消费 `let P { x, y } = p;`；
   `#[derive(Drop)]` 亦因 oracle 无 `Drop` 在作用域而不可用。SLA 无此限制，字段直读即可。
   bob 源码若按 Rattle 线性口径写，SLA 兼容方向是宽松侧，不阻塞；反之 SLA demo 搬 Rattle 须补消费。
2. **oracle 无 std**（d2/d6 及探针）：Vec/Option/字符串字面量/println! 均缺
   （string: "the standard library lacks an item that this needs"）；SLA 侧 Vec/Option/字符串/闭包均可编。
   这是 oracle 资产局限，不能据此判 SLA 缺口；bob 真实源码的 std 面需另路对照。
3. **Rattle 探针额外拒**（未入表）：tuple `(40, 2)` 报 codegen interface 缺失；
   闭包 `|x| x+2` 报缺 lang item `fn_once`。SLA 两者均 exit 42。同样属 oracle 局限。
4. **SLA 侧真缺口**：无 `println!`/格式化输出宏（词法层拒 `!`），demo 只能靠 exit 观测；
   若 bob 源码用 println! 类宏，SLA 需补（与 bob 语法盘点线汇合，本轮不改编译器）。
