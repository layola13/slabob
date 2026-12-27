# 第 5 轮 A 线小批量语法差分（2026-12-27 19:34 优先序改后）

口径：同源构造双边编+跑对照 exit/stdout。Rattle oracle 一律
`--unproved`（不查证明）；SLA 侧 `@rattle_compat;` 前置同源
（main 返回 u8）。SLA 二进制口径：r5c=27647cf（P1 parse 面最前），
补齐后 efb67da（本地分支 xiaomao-sla-r5a-diff，基于 r5c）。
oracle 无 std（Option/Vec/Fn/Copy 不在作用域）与线性 drop 规则
造成的 oracle 拒不算 SLA 缺口，表中注明。

| 构造 | SLA | Rattle oracle | 判定 |
|---|---|---|---|
| p01 slice rest `[x, .., z]` | 拒（rest 未做）→ **补齐后 exit42** | exit42 | 已补齐 efb67da |
| p01b rest 绑定 `[first, rest @ ..]` | **exit42**（补齐后） | 编译器 bug `TypesFit` | SLA 通，oracle 局限 |
| p01c 短数组 rest 后备臂 | exit40（长度守卫） | 拒（数组模式须精确长度） | 语义差：SLA 数组/切片同面，记录 |
| p02 enum 载荷+守卫 | exit42 | 拒（线性 drop） | SLA 通 |
| p03 None 推断（返回位） | exit42 | 拒（无 Option） | SLA 通 |
| p04 泛型 impl `impl<T> Wrap<T>` | 拒 `type variable 'T' is not bound` | exit42 | **SLA 真缺口**（uv/math 墙） |
| p05 lifetime impl `impl<'a> Near<'a>` | 拒 `expected a type argument after a lifetime` | 拒（线性 drop） | **SLA 真缺口**（export/files 墙） |
| p06 dyn Fn 参数传递 | 拒 `closure parameters are not in the sla unit 12 subset` | 拒（无 Fn） | SLA 真缺口（gauge/csg 墙，C 线已记） |
| p07 u128 算术 | 拒（标注 u128 值 i32，不截断） | exit42 | SLA 真缺口（conv/text/num 墙） |
| p08 const `&[u8]` 字节串 | 拒 `consts of type '&[u8]' are not in the sla unit 8 subset` | 拒（缺 lang item ref_slice） | SLA 真缺口（packed 墙） |
| p09 while-let + None 推断 | 拒 `cannot infer the payload type of None` | 拒（无 Some） | SLA 真缺口（csg/files/lang 墙） |
| p10 derive(Copy) 字段 | exit42 | 拒（无 Copy） | SLA 通（math/rig/files 首错另因） |
| p11 match @绑定+范围 | exit42 | exit42 | 双通一致 |
| p12 for 元组解构（数组 of 元组） | 拒 `nested arrays are not in the sla unit 7 subset` | 拒（缺 std item） | SLA 真缺口（元组数组字面量） |

新补齐：slice rest 模式 `[a, .., b]` / `[.., b]` / `[a, rest @ ..]`
（扩展模式 if 链脱糖：len>=pre+post、尾元素从尾索引、rest 绑定
为 `__str_slice` 视图）；test_sla 新增 1 例，`--only-slabob`
子集 75 过/7 败（r5c 基线 74/7）。本地 commit efb67da，
未推远程、未跑 GHA 全量（19:34 令）。

剩余真缺口排序（bob 墙面）：泛型 impl、lifetime impl、
while-let/None 推断、const &[u8]、dyn Fn 传递、u128 宽度、
元组数组字面量。
