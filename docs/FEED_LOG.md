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
