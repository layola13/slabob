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
