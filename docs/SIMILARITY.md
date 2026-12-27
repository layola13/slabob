# bob ↔ SLA 相似度全盘扫描（2026-12-27）

bob：bndrwe/bob head 68960398，MIT，30 个 .rt 文件 35,667 行（src 33,940 +
render/draw 1,545 + kernel 182），304 .pipe，dist 二进制 1.27MB。
SLA：主线 xiaomao-sla 7e23d572 epoch31，test_sla 1389/0/0；下表 SLA 现状为
bu-slabuild-20261224 编译器实测探针（主线复核待标旗树提取/放行）。
频次出处：docs 盘点 syntax-inventory.md（掩码注释/字符串后正则计数）。

## 结论先行

**骨架基本一样**（用户判断成立）：Rust 形语法、struct/enum/impl/泛型、
Option/Result+?、Vec、所有权+借用、derive、宏、单二进制无依赖、spec 面
（bob `bob spec` ≈ SLA spec/docs）、CLI eval/build 形。bob 未用 union/unsafe/
async/where/supertrait/HashMap/format!——恰是 SLA 尾巴或已另有面，冲突面比
预想小。差异集中在：属性标记词法、let mut、&mut 形、元组、trait、切片、
for-in 集合、f64 字段/Vec<f64>/标量方法、证明契约。

## 逐项对照（频次 = bob 全仓）

### 相似 / 已有等价
| 构造 | bob 频次 | SLA 现状 |
|---|---:|---|
| fn/struct/enum/impl/泛型 | 1550/93/8/145/98 | 有，探针通 |
| Option/Result/? | 145/102/196 | 有，? 探针通 |
| Vec<T> push/len/clone/remove/iter/pop | 1133 | 有（方法面窄，见缺失） |
| 闭包 / 迭代器 iter/map/filter/fold | ≈448/229+ | 有，iter().sum() 通 |
| match+guard/或模式/_ | 266/≈66/≈83 | guard 通 |
| struct 更新 ..base | 0（未用） | 有，通 |
| derive Clone/Copy/Debug/PartialEq | 53/47/26/6 | 有（@derive 形，非 #[derive] 形） |
| as 转换/位运算/范围 .. | 749/—/333 | 有 |
| async/Chan/select、cap | 0（未用） | SLA 独有，bob 不需要 |
| spec/CLI 面 | bob spec/eval/render | sla build/spec 形似 |

### 差异（有等价、形不同）
| 构造 | bob | SLA |
|---|---|---|
| 可变绑定 | let mut 2119 / let 7168（let 不可变） | let 默认可变（用户定版）；**令：解析接受 let mut 等同 let**；bob 不可变检查依赖=语义差异项，SLA 不查（只会更宽容，不改语义结果） |
| &mut 参数 | 具名 395 + &mut self 265 + 表达式 ≈1056 | ^name 借用参数（^Vec 探针通）；&mut 字面形不通 |
| &mut 返回 | 10（at trait 9 + rig get_mut 1） | 冻结禁止——bob 侧仅 at 层，冲突面小，先决项 |
| 属性 | #[inline(never)] 976 等 | @derive/@test/@import 形；# 词法全无 |
| 宏 | 自有宏 w!/free!/put!/m!…1862，macro_rules 16 | 用户宏面部分（imported macro 留账） |
| 证明 | ensures 10/ghost 3/#[total] 10 | 无证明器，降注释（G1） |
| 字符串 | w!/m! 宏拼装 1671 字面量 | String 面部分，format! 无（bob 亦未用） |

### 缺失（bob 用、SLA 无/子集外响亮拒）
| 构造 | 频次 | 实测报错 |
|---|---:|---|
| #[inline(never/always)] | 976/115 | invalid character '#' |
| #[derive(Drop)] | ≈76 | 同上（derive 面无 Drop） |
| #[unconfined]/#[total]/#[cold] | 41/10/3 | 同上 |
| let mut | 2119 | 待补（用户令，解析接受） |
| 元组类型/返回/解构/.0 | 98/936/≈1089 | expected a type, found '(' |
| trait 定义/impl Trait for | 20/72 | 'trait' not in unit 7 subset |
| use 导入 | 207 | expected declaration, found 'use' |
| pub trait/pub 项 | 912 | expected declaration after 'pub' |
| for-in 集合 | 994（范围 262） | only integer ranges |
| if-let/while-let/let-else | 188/25/20 | if-let not in unit 7 / 解析错 |
| &[T] 切片/&str | 193/287 | ref 传 plain 参拒、切片不可构造 |
| Vec<[T;n]>/[[T;n]] | 27/15 | Vec of fixed arrays not in unit 8 |
| tuple struct | 20 | not in unit 7 |
| struct f64 字段/Vec<f64>/f32 | 遍地 | not in unit 9 |
| 标量方法 sqrt/abs/checked_* | 遍地 | methods only on struct/enum/Vec… |
| Vec sort/get/swap/truncate | 多 | 方法面仅 push/len/clone/remove/iter/pop |
| type 别名/mod/const 数组/const 字符串 | 多 | not in unit 7/8 |
| u128/never !/panic!("msg") | 少 | 未声明/解析错 |
| f64 %/to_bits | 少 | not in unit 9 / 无 extern |

### bob 未用（SLA 尾巴不冲突）
union、unsafe、async、where、supertrait、derive(Ord/Eq/Hash/Default)、
HashMap、format!/println!、标签 break、ref 模式、原始字符串、extern、#[cfg]。

## 补齐优先序（频次×难度，用户定版）

1. 属性标记词法+语义：inline(never/always) 解析接受+emit 提示、derive(Drop)
   字段递归 drop 注册、unconfined/total/cold 查 Rattle 语义后定（不静默吞）。
2. let mut 解析接受（等同 let）。
3. use/pub 解析接受、元组类型/返回/解构、trait/impl Trait for。
4. for-in 集合、if-let/while-let/let-else、切片 &[T]/&str 构造。
5. f64 字段/Vec<f64>、标量方法面、Vec 方法面扩（sort/get/swap…）。
打法：bob 源码零改动，.rt 直喂报错驱动，每撞一缺口最小改 SLA，FEED_LOG 记录。

## 移植验证场进度（照抄改写形，非零改动直喂）

kernel 182→231 行、at 201→276、conv 278→609、real 240→566、math 745→1357，
五模块单文件编译+探针全 exit 42（本地仓 f821985）。行数膨胀主因 trait/macro
逐实例展开与数学函数纯 SLA 实现——正是补语法后可回收的量。
远程 xiaomao-slabob 分支未推成：fine token blob POST 403（仓可读、push=true
但 token 选区/Contents 写权限未覆盖 slabob），待用户把 slabob 加入 token。
