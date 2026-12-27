# SLA demo -> Rattle 差分小测试（2026-12-27，--unproved，禁止查证明）

口径：小测试差分，冒烟对照 exit；不全量编译、不跑全量单元测试。
Rattle oracle 无 std 库：Vec/Option/panic!/println! 不在作用域（oracle 局限，非 SLA 缺口）。

| 例 | SLA exit/墙钟 | Rattle exit/墙钟 | 注 |
|---|---|---|---|
| d1_fib | 42 / 110ms | 42 / 46ms | 一致 |
| d2_vec | 42 / 46ms | 编译拒 Vec 不在作用域 | oracle 无 std |
| d3_struct | 42 / 34ms | 编译拒：非 Drop 值丢失，且 Drop 亦不在作用域 | oracle 无 std |
| d4_enum | 42 / 34ms | 42 / 17ms | 一致 |
| d5_loop | 42 / 34ms | 42 / 10ms | 一致 |
| d6_option | 42 / 33ms | 编译拒 Option 不在作用域 | oracle 无 std |

速度：Rattle 单模块 unproved 5-48ms（A/B 路实测），不慢，无分钟级问题；
helloworld 对照（父级实测）：Rattle 8-11ms/产物 63344B，SLA 27-34ms/23376B；
编译器本体 rattle 111.9MB vs SLA 18.2MB。含证明口径未测（禁止查证明）。
