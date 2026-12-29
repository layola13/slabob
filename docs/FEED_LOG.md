# 报错驱动日志（bob .rt 直喂 SLA 编译器）

打法（用户 2026-12-27 17:48 CST）：边修 SLA 边编 bob 工程，小改动支持其语法。
编译器口径：bu-slabuild-20261224 main.exe（12-24 本地树；主线 7e23d572 干净树
克隆后被 execution-risk 标旗，未构建未运行，待提取/放行后换主线编译器复核）。

## 第 0 轮（2026-12-27 17:49 CST，.rt 改名 .sla 直喂）

| 文件 | 首错 | 缺口 |
|---|---|---|
| kernel/lib.rt | 9:1 invalid character '#' | 属性标记 #[...] 词法面全无（第一批优先） |
| src/at.rt | 7:5 expected declaration after 'pub', found 'trait' | pub trait |
| src/conv.rt | 7:1 expected declaration, found 'use' | use 导入 |
| src/packed.rt | 7:26 expected ';' after const, found string literal | const 字符串/字节串 |
| src/real.rt | 9:1 expected declaration, found 'use' | use 导入 |

属性频次（bob 全仓）：#[inline(never)] 976、#[inline(always)] 115、
#[derive(Drop)] 58+组合约76、#[unconfined] 41、#[derive(Clone,Copy)] 33、
#[total] 10、#[cold] 3、#[inline] 3。SLA 已有 derive(Clone/Copy/Debug/
PartialEq/Eq/Hash/Default)（@derive 形）；Drop/inline/unconfined/total/cold 无处理。

## SLA 现有面探针（同编译器，exit42=通）

通：^Vec 借用参数（&mut 等价形）、闭包、? 运算符、match guard、struct 更新 ..a、
迭代器 iter().sum()、&Vec 只读参数、Option/match、struct/Vec 基本面。
不通：元组类型/返回、if-let（unit7 子集外响亮拒）、&[T] 切片参数（ref 传 plain 参拒）、
for-in 集合（只整数范围）、tuple struct、let-else、let 解构、Vec::sort（方法面
push/len/clone/remove/iter/pop）、format!、sqrt 等 f64 数学函数、Vec<[T;n]>。

## 第 1 轮设计（2026-12-27 17:52 CST 用户 let/const 映射）
方案见 SLA_GAPS「let/const 映射设计」：默认 let 不变 + let mut 接受 +
局部 const 不可变 + @rattle_compat 文件开关（bob let→const）。
属性语义调研：slabob-exp/attr-semantics.md；探针：probes2/RESULTS.md。

## 第 2 轮（2026-12-27 17:52-17:56 CST，编译器内建映射落地）
用户定版：映射设在编译器里、尽量兼容 Rattle 语法全集、bob 零改动。
已落地（sla-clean 提取树，主线 7e23d572 基线）：
- 属性 #[inline(never/always)]/#[cold]/#[unconfined]/#[total]/#[allow]/
  #![targets] 解析接受+记录，未知属性响亮拒绝；#[derive(Drop)] 放行
  标记（SLA 默认 drop），rattle 模式 derive(PartialOrd) 记录接受。
- let mut 接受（=SLA let）；局部 const 不可变（赋值/&mut 响亮拒绝）；
  @rattle_compat; 文件开关：let→const、let mut→let。
- use 声明、ghost{...}、ensures/requires 契约解析记录（无证明器，
  语义降级明示）；-> ! never 类型；if-let 脱糖 match。
- test_sla 新增 slabob 7 例（1389→1396 预期）；本地全量 115s 超时
  1218 ok/0 FAIL（全量走 GHA 口径）。
直喂（@rattle_compat 前置，bob 原文件未改）：kernel/lib.rt 推进到
92 行（*at 解引用赋值/get_mut Option 推断）；conv.rt 35 行 panic!；
real.rt 16 行 tuple struct；at.rt 8 行 generic trait。

## 第 3 轮（2026-12-27 18:00 CST 起）
- 591bbb7 已推 layola13/ocaml-sci 分支 xiaomao-sla-rattle 并回读一致；
  父提交即主线头 7e23d572，FF 推主线 xiaomao-sla=591bbb7 触发 GHA
  sla-full-test run 52091824825（dispatch 被 token 403，靠 push 触发）。
- P0 三路并发：A panic!/macro_rules、B tuple struct/generic trait/
  derive(PartialOrd)、C &mut 参数形/for-in/Vec<[T;n]>/f64/元组返回。
- P0 三路合并落地 ocaml-sci xiaomao-sla-rattle=cb76275（A d3e3521
  panic!/macro_rules，conv 直喂 34->193 行；B a5bc5ba tuple struct/
  generic trait/derive PartialOrd，at 7->62 行、real 14->19 行；
  C cb76275 &mut 参数/for-in/Vec<[T;n]>/f64/元组返回，kernel 182 行全通）。
  已推远程回读；主线 xiaomao-sla=591bbb7，GHA run 52091824825 success
  （test_sla 1396 口径）。18:15 令后停全量/GHA，只小测试差分。
- Rattle oracle 下载验 SHA f33002fb…，--unproved 单模块 5-48ms 不慢；
  无 std 库 Vec/Option/panic! 不在作用域。demo 差分 6 例见
  sla/tests-rattle-diff/RESULTS.md。禁止查证明（18:23 令）。
- 第 4 轮 P0-D 0480133（Self/primitive impl/assoc type）+ P0-E 9e7215c
  （&mut self 写回/builtin trait 分发/std 最小面）合并构建通过，
  已推 xiaomao-sla-rattle=9e7215c 回读；主线仍 591bbb7（GHA 全量停令后未推主线）。

## 第 4 轮单模块直喂（2026-12-27 18:53 CST 起，子任务 C）
口径：@rattle_compat 内存前置、bob 原文件零改动、单模块 build；
首错行=原文件行（报告行-1）。无 main 模块 rc=0 只证明声明面
parse/lower 通过（fallback 链接无 _start），非执行证明。
基线（9e7215c 二进制）30 模块首墙几乎全是跨模块宏
free!(340)/put!(257)/words!/cat!/matches!/assert! 未定义；
注意宏展开整文件先行，旧轮次首错行掩盖了宏墙之前的 parse 错，
宏墙拆除后首错行回退是真墙显形，非退步。

修复三单元（ocaml-sci xiaomao-sla-rattle 本地 8307d49，叠在
A 线 bear 合并 fc9cedb 上；远程仍 9e7215c，推流待链统一，
未替 A 推其合并）：
- P0-F 内建宏回退（用户 macro_rules! 定义优先，整程序 main.rt
  定义不被遮）：assert!/matches!(or-pattern 拆臂+guard)/vec!
  真语义；free!/put!→unit、cat!/words!→""、w!→0、t!/m! 保字面
  的单模块 stub（明示有损，整程序由真定义接管）。
- P0-G char/byte 字面量词法（'{'} / b'.' / b"..."，lifetime
  不受影响）；rattle 模式未知大写类型/泛型 opaque（glob 导入
  的 Mesh/V3/Real）；type alias/pub use/static 记录跳过，
  alias 名登记 opaque。u128 不假映射（截断语义错，留档）。
- P0-H struct 字段 shorthand、loop{}→while true、{break}/
  {continue} 无分号尾、mod name; 记录跳过、闭包块体、
  fn/方法/字段关键字名（fn go）。
验证：探针 p_p0f/p_p0g/p_p0h 均 exit42；远程树副本合并构建
bin/main.exe+test/test_sla.exe 编译通过（test_sla 新增 8 例、
改旧 2 例：w! 内建、闭包块体接受）；全量 test_sla 未跑
（内存可用 <1GB，走 GHA 口径）。

直喂结果（模块 总行 首错行 首错构造）：
kernel/lib 182 全通；at 201 全通；real 240 全通；
main 114→113 cli::run 未解析（mod; 已跳过）；
conv 278→278 u128 类型；packed 10→7 字节串 \x 转义；
gauge 83→63 dyn Fn 类型；coat 122→80 >>= 复合赋值；
blend 263→181 let cut; 未初始化；mend 211→171 None 推断；
anim 359→15 字符串模式；flat 330→32 常量模式 JOIN；
inset 345→22 char 模式；ops 3032→125 char 模式；
cli 1841→109 Some(5) 字面载荷模式；read 1008→115 字面模式；
export 1846→281 if-let 元组模式；decimate 480→151 let [a,b,c]；
mesh 2910→41 let [r,g,b]；csg 4178→176 元组赋值 (lo,hi)=..；
math 745→9 / rig 763→18 / lang 6142→90 / files 952→96
derive(Copy) opaque 字段类型；unwrap 431→23 struct V3 未声明；
uv 493→149 impl<'a> Near<'a>；draw 1545→24 f64x4 SIMD 类型；
render 5400→178 simd_swizzle!；num 485→123 1u128；
text 678→26 u128。
剩余分档：P1 parse 面（match 字面/常量/元组/切片模式、
let 数组解构、let 未初始化、元组赋值、>>=、dyn Fn、
泛型 impl、derive Copy opaque、\x 转义、SIMD 类型/宏、
u128 宽度语义、None 推断）；P2 整程序面（跨模块类型/方法
解析、mod 文件加载、String/Piece 文本面、cli::run 入口）。

## 第 5 轮 C 线（2026-12-27 19:20 CST 起，println! + P1 parse 面）
ocaml-sci 分支 xiaomao-sla-r5c=27647cf（基于主线 77e05a7，
已推远程回读一致，未推主线）。bob 零改动。
补齐：println!/print!/eprintln!/eprint!/format! 内建宏映射
既有 println/format（{} / {:?}、println!() 裸换行；eprintln/
eprint 暂写 stdout——SA 运行时无 stderr extern，明示有损）；
match 字面/常量/char/字符串/bool/范围/or/元组/数组/
Some(字面)/@绑定/守卫模式与 if-let 元组模式（parser 脱糖
if 链，plain enum 臂保持原路径含 get/get_mut 脱糖与穷尽
检查；非穷尽扩展 match 运行时 panic，非静态拒，明示）；
let [a,b,c] 数组解构；let 未初始化（标量/字符串/Vec 注解
零值，绑定可变待赋值，无注解/聚合注解 i64 占位使后续
聚合赋值响亮类型错，不假映射）；元组/数组赋值（值先入
合成 let，交换正确）；>>=/<<=/^= 复合赋值；dyn Fn/FnMut/
FnOnce 与 impl Fn 类型（+Trait 界记录丢弃，参数使用仍响亮
拒 closure parameters——函数指针传递未做）；\xHH/\u{...}
字符串转义；u128/i128 与 SIMD 车道类型（f64x4 等）仅解析
为 opaque 记录、算术响亮拒，不截断假映射（1u128 字面量仍
响亮拒）。直喂新墙顺手补：嵌套块注释、0b/0o 进制字面量、
b"" 空字节串、match 臂 return/break 体。
验证：探针全 exit42/stdout 对照（println! hello 42 true 等）；
test_sla 新增 14 例，--only-slabob 子集 74 过/7 败（7 败为
77e05a7 基线既有，暂存对照确认；全量走 GHA 未跑）。Rattle
oracle --unproved 差分：match 范围/复合赋值/let 数组解构
双边 exit42 一致；println! oracle 无此宏（无 std），元组
赋值 oracle codegen interface 缺失，SLA 侧均 exit42。
直喂首错推进（原行）：anim 15->89、inset 22->180、
flat 32->195、mesh 41->158、csg 176->231、cli 109->183；
packed \x 已通、卡 const &[u8] 类型；gauge dyn Fn 已通、
卡跨模块 V3；coat >>= 已通、卡 None 推断（语义墙显形）；
blend/decimate 卡跨模块常量/At::at（B 线面）。
剩余 P1：dyn Fn 函数指针传递语义、u128 宽度/SIMD 车道
语义、enum 载荷内嵌扩展模式（Expr::Bin(op @ .., ..)）、
slice rest 模式 [a, .., b]、None 推断、泛型 impl。

## 第 5 轮 B 线整程序拼接（2026-12-27 19:20 CST 起）
ocaml-sci 分支 xiaomao-sla-r5b=7f87061（基于 77e05a7，
未含 C 线 27647cf；协调员合并后首错再推进），已推远程
回读一致；未推 xiaomao-sla 主线。
实现（lib/sla/sla_rattle_mod.ml 新增）：
- mod name; 文件加载：同目录 name.rt/.sla、stem 目录
  name.rt（render->render/draw）、name/mod.rt；inline
  mod 持有全部 decl 种类（struct/enum/trait/impl/const/
  use/type/static 记录跳过），decl 名按模块前缀 mangle，
  68 组跨模块重名共存。
- 整树 union type surface seed 逐文件 parse，根
  macro_rules!（cat!/words!/put!/free!/w!/t!/m! 真体）
  注入每模块（单模块 stub 不再遮）；#[allow]+局部 use
  语句接受（宏体面）。
- use 解析：别名/glob（源序首个）/self 模块别名/
  pub use re-export（fixpoint）；crate::/super::/self::/
  平路径（heat::/cold::/cli::run）最长模块前缀解析；
  限定 struct-lit/枚举变体/类型/trait/impl 目标路径
  编码后由 resolver 改写；trait 身份前缀
  __slabob_trait_<mangled>__ 保持区分（at::At 与
  at::cold::At 不混）；局部绑定遮蔽模块名。
- sla build 直喂 .rt crate 根（bob 零改动，隐含
  @rattle_compat）；rattle 源绕 defcache（模块依赖
  不在 cache key）；无 mod 文件可解析时回退单模块
  直喂旧行为（内存源/拷贝根不变）；.rt 根缺模块响亮错。
- 记录限：type alias/static 为 opaque 名（右值未建模）、
  glob 歧义取源序首个、fn 内 use 入文件作用域、
  可见性不强制、@import 与整程序并存时走旧路。
验证：合成多模块 crate（重名/glob/别名/self/子目录
submodule/inline mod+super/根宏/限定构造）exit41；
bob real.rt 子集整程序（Real 加法）exit42；SLA inline
mod+using 扩展回归 exit42；test_sla 新增整程序 1 例
（全量走 GHA，本地未跑）。
bob 整程序（main.rt 零改动直喂）：27 模块全部加载，
首错 anim.rt:15 字符串 match 模式——C 线 P1 parse 面
（本分支基线未含 C 线合并）。逐模块整程序口径首错
（根宏+union seed，单模块子集）：real 全通构建；
mend/unwrap parse 全通、卡 free! 真体 crate::math::empty
（子集缺 math，整程序有）；at 卡 Span &T 返回借用
证明（P0-E 记录墙）；cli/lang 卡 w! 体 u128、read 推进
76->115 字面模式；其余同第 4 轮 P1 表（anim/inset/
ops 字符串/char 模式、blend let 未初始化、coat >>=
后新墙、decimate/mesh let 数组解构、csg 元组赋值、
export if-let 元组模式、flat 常量模式、gauge dyn Fn、
conv/text u128、num 1u128、packed \x 转义、render
simd_swizzle!、uv 泛型 impl、math/rig/files derive
Copy opaque 字段）。冒烟（--help/spec）待 C 线合并后
整程序编译过再跑，本轮未达。

## 第 5 轮 A 线（GHA 修红挂账 + 小批量语法差分，19:34 改优先序）
GHA 修红停：36 FAIL 根因=P0-D block_diverges 把 return 算发散、
普通函数调用后语句全丢（void/borrow Fallthrough 5、async 段
13、executor array 103s/exit235、executor vec 挂死 807s+ 即
15m 超时慢例）。已修 never 分析/&mut 降级拒绝（param.pmut）/
using-ext 链式推断/文案期望/epoch33，推 ocaml-sci 分支
xiaomao-sla-r5a=1b20e73（本地 607342b+84ae564+bc52e47 同 tree）；
run 52101550254 实测 1450 过/10 败（36->10、无超时），余 10
已修并推 1b20e73，其 GHA run 52102339256 按 19:34 令停查挂账，
未推主线，协调员合并后以主线 GHA 为准。
小批量差分（oracle --unproved vs SLA r5c，同源构造 12 例，
详 sla/tests-rattle-diff/RESULTS-R5A.md）：双通 p11 @绑定范围；
SLA 独通 p02 enum 守卫/p03 None 返回推断/p10 derive Copy
（oracle 无 std/线性 drop）；SLA 真缺口 p04 泛型 impl、p05
lifetime impl、p06 dyn Fn 传递、p07 u128、p08 const &[u8]、
p09 while-let None 推断、p12 元组数组字面量。
新补齐 slice rest 模式 [a, .., b]/[rest @ ..]（p01 oracle
exit42、SLA 原拒）：本地分支 xiaomao-sla-r5a-diff=efb67da
（基于 r5c 27647cf，未推远程），test_sla --only-slabob
75 过/7 败（基线 74/7）。

## 第 5 轮 D 线（r5b+r5c 合并 + 小批量差分，19:34 令）
ocaml-sci 分支 xiaomao-sla-r5d（基于 77e05a7，未推主线，
主线仍 77e05a7 回读确认）：合并提交 4872711（r5b 7f87061
+ r5c 27647cf，冲突 2 处：sla_parser 类型名 qname 与 C 线
u128/SIMD 分支并存、test_sla 两组用例并列），子集
--only-slabob 75 过/7 败（7 为 77e05a7 基线既有）。
整程序首错推进：anim:15 字符串模式 -> anim:89 赋值块尾
-> anim:156 参数解构 -> anim:179 derive(Copy) 跨模块
字段 -> cli 模块 t! 宏体 [u8; S.1]（const 元组字段作
数组长度 + const fn squeeze/first<const N> 打包，
const-eval 墙，下一大件）。
批1 375f6a8：赋值块尾无分号、enum 载荷内嵌扩展模式
（E::Bin(op @ 2..=5, x)/字面载荷/Some(x @ V::Str(n))）、
slice rest [a, .., b]（注：A 线 efb67da 另有 [rest @ ..]
binder 形未推版，合并时择一，D 线无 binder）、
const &[u8] 字节串（物化数组 const、传 &[u8] 参/len/索引）。
批2 cd3d27c：参数解构 [a,b,c]: [T;3]/(a,b): (T,T)
（方法元组参连带修 async 使用检测漏 Impl 签名）、
let-else 块尾 return、None 推断（同块后续 x=Some(v)/
x=Option 表达式/renew(&mut x, Some(v)) 扫描）、泛型
impl 展开（impl<T> Wrap<T> 内在/trait、泛型 enum，
mono 按实例化展开；具体目标泛型 trait impl 仍响亮拒）。
批3 6f6da5f：derive(Copy) 嵌套 struct/enum/泛型字段
（rattle 模式信任源 derive、plain SLA 须字段类型先
derive Copy、mono 泛型实例化递归布局查）、数组长度
常量名 [[T; STACK]]/[[0; KEPT]]（同文件 int const
prescan 简单表达式，跨模块长度 const 响亮拒）。
差分（Rattle --unproved vs SLA，探针 r5d-probes/）：
双通 exit42 赋值块尾/参数解构；双边一致 40 enum 字面
载荷；SLA 独通 exit42 嵌套元组解构、enum @范围、
slice rest、const &[u8]、let-else、None 推断、泛型
impl、derive Copy 嵌套、数组长度 const（oracle 无
std/Clone/Option、ref_slice lang item、线性 drop、
元组 codegen interface 缺失，均为 oracle 局限）。
未做记账：dyn Fn 传递语义（闭包内联展开、无函数指针/
间接调用面，SA 级大件）、t!/w!/m! const-eval 打包
（u128 pack/message 同墙）、slice rest binder、
跨模块数组长度 const。test_sla --only-slabob
83 过/7 败（基线 7 败不变）；全量走 GHA 未跑（19:34
令小批量）。每批已推 xiaomao-sla-r5d 并回读一致
（头 6f6da5f）。

## 第 6 轮收尾（2026-12-27 20:06 CST 起，const 合并 + 整程序 parse 面）
口径：小批量差分、bob 零改动、不查证明、不全量本地、
全量只走 GHA、&mut 返回冻结。
- const-eval 线 c899884（基线 r5d 6f6da5f）合入
  xiaomao-sla-r6（头 8713c2b epoch35，GHA 52105372015
  全绿）：merge 99b5c92 + epoch36 9eb6a73，子集
  --only-slabob 101/0，fine-token Git Data 推远程主线
  xiaomao-sla 回读一致，GHA run 52106115703 全绿
  （含 defcache）。
- 整程序首错推进（bob main.rt 零改动直喂，逐墙小批量）：
  cli:183 match arm 赋值体（0 => o.json = true /
  (o.json, o.full) = (true, true) / 复合赋值 / 链式）
  -> cli:446 Result<(), Fail> unit 类型/值（i64 word）
  -> cli:448 |mut f| 闭包参数 -> cli:500 let-else
  enum 模式（剩余块包进 match 臂，绑定作用域正确；
  String 载荷 match 提取走不通故用此形，探针 exit42）
  -> cli:1544 |&i| ref 闭包参数 -> cli:1574 char=u32
  -> csg:231 while-let Some((id, mut ps)) 元组 binder
  -> csg:1814 (i..j).rev() 降序脱糖（探针 exit34 算术对）
  -> csg:1957 闭包返回标注 -> csg:3176 闭包元组解构
  参数 -> csg:3432 0.0f64 浮点后缀 -> export:417
  derive(Copy) &'a str 字段（rattle 信任源 derive）
  -> export:419 Xml<'a> 纯 lifetime 类型参数
  -> export:1712 数组元素块表达式 -> export:1734
  嵌套数组类型（仅 rattle；const 数组 lowering 仍墙）
  -> files:398 usize::MAX { } 不吞 struct lit
  -> lang:90 derive(Copy) &'a Tok ref 字段
  -> lang:1530 泛型方法 fn fail<T>（parse 面通，
  mono 实例化未做，调用仍响亮拒 T 未绑定）
  -> const-eval 步数上限 4M->64M（m! 扫描 MESSAGES，
  整程序 1.2s）-> lang:2500 while-let Some(enum 模式)
  -> lang:2959 .map(Some) 构造器作函数值（闭包脱糖）
  -> lang:3183 let [a, b] = v else 切片 let-else
  -> math:373 .map(u32::swap_bytes) assoc 函数作值
  -> math:443 T: Default + Drop 多界
  -> math:474 ghost/ensures 证明面跳过（不查证明）
  -> read:444 self.values(k, 3) 非 map values()
  -> ops:988 for &(x, y) binder ref 模式
  -> render:178 simd_swizzle! 占位调用（车道语义未建模，
  lowering 响亮拒）-> render:730 struct 解构 let
  -> render:1631 binder 名 go / 表达式 go（rattle 普通名）
  -> render:3442 数组 binder .. rest（尾索引从 len 倒算）
  -> render:5394 Vec::<u8>::new() turbofish assoc call
  -> text:238 impl Piece for &'a &'b str 嵌套引用目标
  -> text:442 &'a std::io::Error 限定引用目标
  -> text:456 self.0.0 链式元组字段（词法拆分）
  -> text:573 u8x32 SIMD 类型名。
- 结果：bob 整程序 parse 全模块通过，首错进入
  lowering：at.rt:35 Span::span 引用返回不证明借用
  receiver（P0-E 记录墙，&T 返回只建模真借用）。
  这是语义墙非 parse 墙；dyn Fn 函数指针传递、
  u128 余项、SIMD 车道语义、泛型方法 mono 实例化、
  const 数组、lifetime impl 语义均记账未做。
- 落地：2b2c1f0 epoch37 推主线回读一致，子集
  --only-slabob 103/0（新增 2 例 exit42：match arm
  赋值/unit/let-else/rev/char、闭包 mut/ref/返回标注/
  浮点后缀/ref 解构）；GHA run 52107602148 红
  （test_sla 全量 3 例 plain 回归：while-let 扩展模式、
  多界类型参数误放 plain），本地二分定位后 scope 到
  rattle 模式，c31d65c epoch38 推主线回读一致，
  GHA 全量复跑见主线 run。

## 第 7 轮 B 线（dyn Fn 传递 + 泛型方法 mono，20:31 令）
口径：bob 零改动、小批量差分、不查证明、全量只走 GHA、
&mut 返回冻结、不能动 SA（只改 SLA 前端 sla_mono，
生成 SA 全直调）。基线主线 c31d65c epoch38。
- dyn Fn 去函数化（mono 模板+克隆）：带 Closure_ty/
  &dyn Fn 参数或 &dyn Fn 返回的自由函数不直接发射，
  调用点把闭包字面/let 绑定闭包/fn 项（&since）/
  转发 dyn Fn 参数/clock() 纯生产者（&fn 体）合成
  helper（捕获变额外参数，自由变量分析+捕获赋值
  响亮拒 FnMut write-back），callee 克隆去掉闭包
  参数、f(args) 重写为 helper 直调；局部
  let q: &dyn Fn = &|..| 剥引用为普通闭包绑定。
  覆盖 bob 形：gauge gap_on_way(V3,Real)->V3、
  render crew Fn()、cli clock()->&dyn Fn、csg/lang
  局部 &dyn Fn。存函数值/存 dyn Fn 返回/嵌套闭包
  捕获/方法 dyn Fn 参数仍响亮拒记账。
- 泛型方法 mono：fn fail<T>(&self,e,x:T)->T（lang:1530）
  按调用点参数类型绑 T 实例化（mangle+队列排空），
  含泛型 impl 内方法 fn id<U>、assoc 调用、Option<T>
  形；仅返回位 T 响亮拒。&mut 返回冻结不变。
- 探针 r7b-probes/ 14 例 SLA exit42（dyn 9 + 泛型
  方法 5），2 例响亮拒（FnMut 捕获赋值、return-only
  T）；oracle 单 crate 无 std（Fn/Option/Drop 不在
  作用域）为已知局限，差分以 bob 语义+exit42 为准。
- test_sla --only-slabob 109/0（103 基线，dyn loud
  旧例换 7 例新回归）；整程序首墙仍 at Span 引用
  返回（他线），本线两墙在其后。
- 落地 ae8d608 epoch39，独立分支 xiaomao-sla-r7b
  fine-token Git Data 推远程回读一致
  ae8d608fd64b414147be84e08c874ff305207390；
  全量走 GHA（xiaomao-sla-* 触发）未本地跑。

## 第 7 轮合并线（r7b+r7c+r7f 合主线 + warning 补齐 +
## read__Place，2026-12-27 20:58 令）
口径：bob 零改动、小批量、不查证明、不全量本地、全量
只走 GHA、&mut 返回冻结、不能动 SA、降级处显式
warning 带 file:line 默认开 --quiet 关。
- 合并：基主线 c31d65c epoch38。r7f 链（r7a d6fde21
  Span never 证明 epoch39 -> r7d b33f78c 限定 trait
  epoch40 -> r7e e3ce34a Mutex 非标量 epoch41 ->
  r7f 626633a map Mutex::new+warning 通道 epoch42）
  为底，merge r7b ae8d608（dyn Fn+泛型方法 mono）
  得 13ea27f epoch43，merge r7c 2df1ff9（const 数组/
  u128/SIMD/lifetime）得 6b9166a epoch44。冲突仅
  compiler_version epoch 行两处，代码文件自动合并
  无冲突。子集 --only-slabob 152/0。
- warning 通道补齐（aacb0a1 epoch45 + f987274
  epoch46）：生命周期省略（accept_lifetime 中央，
  每处 warn）、ensures/requires 跳过（2 处）、ghost
  跳过（assoc item + 2 处 block）、eprintln/eprint
  写 stdout（sla_lower）、SIMD 标量回退（simd_make
  中央，含 f32 f64 计算舍入注）。parse 期 warning
  按模块文件命名（sla_rattle_mod 逐文件
  set_filename，去重键带文件名）；async/lower 期
  warning 仍为入口文件名+模块内行号（span 不带
  文件，记账）。--quiet 实测关。
- 首错攻坚：read__Place 已清。根因 Place<'a> 纯
  lifetime 泛型应用解析为 Generic_ty(name, [])
  （lifetime 参数被丢），mono 既不在 gstructs 也
  （字段解析顺序下）不在 plain_structs，报 not
  declared。修：plain struct/enum 名预收集，
  空参数 Generic_ty 回落 plain Struct_ty/Enum_ty，
  前向声明亦可；非空参数仍响亮拒 not generic。
  连带清下一墙 Rc：std::rc::Rc<T>/std::sync::Arc<T>
  限定内建句柄（rattle 模式）读作裸 Rc/Arc
  （Box/RefCell/Cell 同形）。
- 整程序首错推进：mono generic type 'read__Place'
  not declared -> 'Rc' not declared -> 现
  cli.rt:439 std::io::Result<T> 单参数别名
  （Result takes exactly two type arguments, got 1；
  opened() 返回 io::Result<File>，and_then/map_err
  消费，下一墙）。
- bob 整程序 warning 清单（main.rt 零改动直喂，
  至首错止的口径：parse 全模块 + async 面，
  lower 面未达故 eprintln/SIMD 为 0）：共 262 条。
  按类：lifetime 省略 227、array map 结果类型
  不可推断分类 i64 10、array of tuple 字面量分类
  8、array repeat tuple 分类 7、Mutex::into_inner
  不回收 3、ghost 跳过 2、Mutex tuple 字段跨用
  推断 2、split_at_mut mutability 未跟踪 1、
  ensures 跳过 1、array map 闭包参数标注未查 1。
  按文件：read 49、render 47、main 32、lang 23、
  export 23、files 21、text 19、render/draw 18、
  at 12、uv 5、cli 5、mesh 4、math 3、ops 1
  （async 期 32 条记在入口 main.rt 名下，见上
  记账）。每条带 file:line:col。
- 回归：新增 4 例（lifetime 泛型字段前向声明
  exit42、lifetime/ensures/ghost/eprintln/SIMD
  warning 存在性），子集 --only-slabob 156/0。
- 落地：主线 xiaomao-sla 推至 f987274 epoch46
  回读一致；GHA run 52112649201/52112799726 红
  （test_sla full：r7c 泛型 struct 字面量类型参数
  推断误放 plain，unit13 reject generic struct
  without targs；r7c 单独 run 52111706221 亦红，
  r7a/b/d/e/f 各自全绿）。本地按组二分定位
  （临时 group 过滤，定位后撤销；br_heap 组本地
  60s 超时未确认，以 GHA 为准），推断 scope 到
  rattle（全局 rattle 标志，frontend 入口复位、
  parser 指令置位），b694275 epoch47 推主线回读
  一致，GHA run 52113564310 全量全绿
  （test_sla full + defcache）。

## 第 9 轮 Q 线（2026-12-28，Vec<Box<T>> 元素容器）
口径：bob 零改动、不动 SA、&mut 返回冻结、SAB 不做、
warning file:line、本地小构建+子集、不全量不 push
（协调员推）。
- 首错（r9n 后）：Vec of Box/RefCell，Vec<BoxMesh>
  别名族（csg.rt:3096 all_apart &Vec<BoxMesh>、
  3122 union_all Vec<BoxMesh> 按值、3153 Step 元组、
  lang.rt:4138 tools Result<Vec<BoxMesh>>、
  read.rt:709 Model.meshes 字段；BoxMesh=Box<Mesh>
  mesh.rt:413）。
- 建模（ocaml-sci-r7f cba4f55 epoch68，基线
  21ee32e epoch67）：元素槽 8 字节 alloc-base ptr，
  容器拥有 pointee。值拷贝/clone 深克隆元素块；
  grow/reserve/reverse/swap/remove 移位/insert
  旋转词移动槽；pop/pop-Option/remove/swap_remove
  把基址转出；Vec drop/clear/truncate/retain 逐槽
  释放 pointee+块，防双释。push 具名绑定 move、
  字段/索引 place 克隆（源保持活）；index/get/
  first/last 与新增 first_mut/last_mut（read.rt:768，
  &mut payload warning file:line）、iter/enumerate/
  any 绑定基址词；let 自索引克隆块（Vec<Box>/&[Box]
  for binder 不再 drop 容器 pointee）；Vec<Box> 索引
  字段写先载基址（不再写进槽覆盖基址）；eq/contains
  经 pointee 比较、struct 字段递归；&[BoxMesh] 切片
  视图与 Box/RefCell 分支结果（csg match pop 形，
  尾 move 标记、place 尾克隆）走 ptr 槽；mono Deref
  强转计借用层（iter_mut &mut Box<Mesh> binder 对
  &Mesh 物化 **p，union_all all.take(p)）；
  Vec.reverse/swap/swap_remove 词移动建模。
- 探针：union_all/tools/Model 形、clone 独立/clear/
  truncate/insert/remove/retain/contains/eq/nested/
  Step 元组/RefCell、索引赋值/字段克隆/slice/swap/
  swap_remove/100 轮 stress，原生+解释器均 exit42。
- 子集：slabob 260/0（+3 例）、z1 17/0、z2 10/0、
  z3 14/0、bq 65/0、bh 28/0；全量走 GHA 未跑。
- 整程序直喂（bob main.rt 零改动）：首墙越过
  Vec of Box/RefCell，现 Vec of fixed arrays
  （Vec<[u32; 3]> 族，main.rt:48:1 inlined），
  warning 841 条（与 r9n 同数）。

## 2026-12-29 RattleDemos 语法拆分验证

用户令整程序卡墙改拆分：RattleDemos/ 59 demo（@rattle_compat .sla，SLA bf5d25fe epoch70），pass 40、pass+warning 9、fail 9、reject 负例 1；oracle 差分 4/4 exit42。fail 清单见 RattleDemos/README.md。bob 零改动。
