# slabob 语法盘点：bob 原版 Rattle 实际用到的语法构造

- 范围：`bob-ref/src/*.rt`、`bob-ref/src/render/*.rt`、`bob-ref/kernel/src/lib.rt`，共 **30 个文件、35667 行**（只读扫描，未运行原版）。
- 方法：Python 正则计数。先做词法掩码——注释、字符串/原始字符串/字节字符串、字符字面量替换为空格（保行号）后再数代码构造，避免注释/字符串里的英文词（如 where/union）误报；字面量类构造在「仅去注释」文本上数。enum 变体用花括号深度小解析器数。
- 误差：正则非完整解析器。标注「近似/粗」的行有已知高估或漏数（见各行备注与文末误差说明）；未标注行为词法级精确计数（token 形明确）。频次为出现次数（非行数），「文件数」为至少出现一次的文件数。示例为前 1–2 处出处（相对 bob-ref/）。

## 结论摘要（详表见下）

- **主力构造**：let/let mut、方法调用/字段访问、浮点字面量、宏调用（自有 w!/free!/put!/m!/words!/cat!/t! 为主，format!/println! 为 0）、&mut（参数 395 + &mut self 265 + 表达式借用约 1056）、Vec<T>、for-in、as 转换、match/if let、元组解构与元组下标、闭包（多为迭代器/ok_or_else 实参）、字符串字面量（多经 w!/m! 宏）、#[inline]、pub、use（含 ::* 通配 53）。
- **必须支持但量小**：&mut 返回 10 处（at.rt 的 AtMut/SpanMut trait 9 + rig.rt get_mut 1）——与 SLA 现行 &mut 返回冻结直接冲突，移植 at 层需先决；dyn Fn 6、impl Trait 2（均为 impl Fn + Copy/Unconditional）、泛型 bound 8、where 0、supertrait 0、生命周期标注约 231（集中 at/lang 等少数文件）、const 泛型见详表、@ 绑定 2、切片模式 2、move 闭包 1、collect 1、Rc 9（1 文件）、Arc 22。
- **完全未用（0）**：union、unsafe、async/await、where 子句、supertrait、enum 结构体载荷变体、ref 模式、引用模式（let &x/for &x 形）、标签 break/continue、break 带值、结构体更新 ..base、原始字符串、format!/println!、pub(crate) 等限定可见性、static mut、裸指针、extern、#[cfg]、derive(Eq/Ord/Hash/Default)、HashMap/HashSet/BTree*、filter_map/flat_map/for_each/sort_by 等迭代器方法。
- **Rattle 特有**：#[unconfined] 41、#[total] 10、ensures 契约 10（kernel + math）、ghost 3、#![targets] 2、#[global_allocator] 1；契约符号 ≡/↔ 与 .now/.old、specs. 仅 kernel。

## 文件清单

| 文件 | 行数 |
|---|---:|
| `kernel/src/lib.rt` | 182 |
| `src/anim.rt` | 359 |
| `src/at.rt` | 201 |
| `src/blend.rt` | 263 |
| `src/cli.rt` | 1841 |
| `src/coat.rt` | 122 |
| `src/conv.rt` | 278 |
| `src/csg.rt` | 4178 |
| `src/decimate.rt` | 480 |
| `src/export.rt` | 1846 |
| `src/files.rt` | 952 |
| `src/flat.rt` | 330 |
| `src/gauge.rt` | 83 |
| `src/inset.rt` | 345 |
| `src/lang.rt` | 6142 |
| `src/main.rt` | 114 |
| `src/math.rt` | 745 |
| `src/mend.rt` | 211 |
| `src/mesh.rt` | 2910 |
| `src/num.rt` | 485 |
| `src/ops.rt` | 3032 |
| `src/packed.rt` | 10 |
| `src/read.rt` | 1008 |
| `src/real.rt` | 240 |
| `src/render.rt` | 5400 |
| `src/render/draw.rt` | 1545 |
| `src/rig.rt` | 763 |
| `src/text.rt` | 678 |
| `src/unwrap.rt` | 431 |
| `src/uv.rt` | 493 |

## 1. 引用 / 切片 / 数组 / 元组

| 构造 | 频次 | 文件数 | 出处示例 | 备注 |
|---|---:|---:|---|---|
| &mut 总出现 | 1470 | 27 | `kernel/src/lib.rt:82` `fn meets(sorted: &[u64], next: &mut Vec<usize>, key: u64) -> bool`<br>`kernel/src/lib.rt:122` `if back == keys[j] \|\| !meets(&keys, &mut next, back) {` |  |
| &mut 参数（具名形参 `x: &mut T`） | 395 | 24 | `kernel/src/lib.rt:82` `fn meets(sorted: &[u64], next: &mut Vec<usize>, key: u64) -> bool`<br>`kernel/src/lib.rt:135` `fn push_u32(out: &mut Vec<u8>, value: u32)` |  |
| &mut self 接收者 | 265 | 15 | `src/at.rt:12` `fn at_mut(&mut self, i: usize) -> &mut T;`<br>`src/at.rt:27` `fn span_mut(&mut self, lo: usize, hi: usize) -> &mut [T];` |  |
| &self 接收者 | 352 | 20 | `src/anim.rt:84` `pub fn point(&self, d: Real) -> V3 {`<br>`src/anim.rt:97` `fn heading(&self, d: Real) -> (Real, Real) {` |  |
| self 按值接收者（fn 签名首参） | 143 | 10 | `src/cli.rt:281` `fn put_to(self, out: &mut String) {`<br>`src/cli.rt:297` `fn put_to(self, out: &mut String) {` |  |
| &mut 返回（`-> &mut` / `-> &'a mut`） | 10 | 2 | `src/at.rt:12` `fn at_mut(&mut self, i: usize) -> &mut T;`<br>`src/at.rt:27` `fn span_mut(&mut self, lo: usize, hi: usize) -> &mut [T];` |  |
| & 返回（`-> &T`，含 &str/&[T]/&dyn） | 60 | 10 | `src/at.rt:8` `fn at(&self, i: usize) -> &T;`<br>`src/at.rt:12` `fn at_mut(&mut self, i: usize) -> &mut T;` |  |
| &mut 表达式借用（`&mut x`，非类型位近似） | 1056 | 26 | `kernel/src/lib.rt:122` `if back == keys[j] \|\| !meets(&keys, &mut next, back) {`<br>`kernel/src/lib.rt:160` `pad(&mut json, 32);` |  |
| &[T] 切片类型（含 &mut [T]、&[[T;n]]） | 193 | 21 | `kernel/src/lib.rt:36` `pub fn edges(tris: &[[u32; 3]]) -> Vec<u64>`<br>`kernel/src/lib.rt:50` `pub fn in_range(tris: &[[u32; 3]], vertex_count: u32) -> bool` |  |
| &str 类型 | 287 | 15 | `src/anim.rt:11` `pub fn shape(name: &str, x: Real) -> Option<Real> {`<br>`src/anim.rt:126` `pub const MOVES: [(&str, f64, f64); 9] = [("walk", 1.1, 1.25), ("run", 0.7, 2.4), ("idle", 4.0, 0.0), ("fla...` |  |
| [T; n] 数组类型（任意位置，含表达式重复的误报） | 254 | 24 | `kernel/src/lib.rt:36` `pub fn edges(tris: &[[u32; 3]]) -> Vec<u64>`<br>`kernel/src/lib.rt:50` `pub fn in_range(tris: &[[u32; 3]], vertex_count: u32) -> bool` | 与 [x;n] 重复表达式同形，见下行区分 |
| [[T; n]] 嵌套数组类型（内层为 [T;n]） | 15 | 6 | `kernel/src/lib.rt:36` `pub fn edges(tris: &[[u32; 3]]) -> Vec<u64>`<br>`kernel/src/lib.rt:50` `pub fn in_range(tris: &[[u32; 3]], vertex_count: u32) -> bool` |  |
| &[[T; n]] 切片的数组元素 | 5 | 3 | `kernel/src/lib.rt:36` `pub fn edges(tris: &[[u32; 3]]) -> Vec<u64>`<br>`kernel/src/lib.rt:50` `pub fn in_range(tris: &[[u32; 3]], vertex_count: u32) -> bool` |  |
| Vec<[T; n]> | 27 | 8 | `src/csg.rt:409` `pub fn cut_cells(m: &Mesh, tris: &(Vec<V3>, Vec<[u32; 3]>), pieces: usize, lo: V3, sz: V3, n: V3) -> BoxMesh {`<br>`src/csg.rt:797` `pub fn tris_near((vs, ts): &(Vec<V3>, Vec<[u32; 3]>), lo: V3, hi: V3, pad: Real) -> Vec<(V3, V3, V3)> {` |  |
| Vec<T> 总出现 | 1133 | 24 | `kernel/src/lib.rt:36` `pub fn edges(tris: &[[u32; 3]]) -> Vec<u64>`<br>`kernel/src/lib.rt:64` `fn starts(sorted: &[u64], count: usize) -> Vec<usize> {` |  |
| 元组类型（`:`/`->`/`<`/`(` 后 `(A, B…)` 近似） | 489 | 24 | `src/anim.rt:47` `p: Vec<(V3, Real)>,`<br>`src/anim.rt:68` `let mut p: Vec<(V3, Real)> = Vec::new();` | 函数调用实参元组/分组可能误报；下两行更严 |
| 元组返回类型 `-> (A, B…)` | 98 | 21 | `src/anim.rt:97` `fn heading(&self, d: Real) -> (Real, Real) {`<br>`src/anim.rt:289` `fn farthest(rest: &Vec<V3>, a: V3, k: usize, e: V3) -> (usize, Real) {` |  |
| 元组类型标注 `let x: (A, B)` / 字段/参数 `: (A, B)` | 70 | 13 | `src/cli.rt:31` `size: (usize, usize),`<br>`src/cli.rt:170` `let mut o = Opts { json: false, outs: Vec::new(), format: String::new(), renders: Vec::new(), scene: false,...` |  |
| 单位类型 `-> ()` | 0 | 0 | —（未出现） |  |
| 元组值/解构候选 `(a, b)` 形（全文件粗数） | 4113 | 28 | `kernel/src/lib.rt:41` `out.push(pack(t[0], t[1]));`<br>`kernel/src/lib.rt:42` `out.push(pack(t[1], t[2]));` | 含普通函数调用多实参，严重高估，仅作上界 |
| 元组下标 `.0`/`.1`… | 1089 | 26 | `src/anim.rt:40` `f.0.turn(p).add(f.1)`<br>`src/anim.rt:40` `f.0.turn(p).add(f.1)` |  |
| tuple struct 定义 `struct S(…);` | 20 | 8 | `src/cli.rt:277` `struct Jn(Real);`<br>`src/cli.rt:293` `struct G(Real, bool);` |  |
| 具名字段 struct 定义 `struct S {…}` | 93 | 17 | `src/anim.rt:45` `pub struct Path {`<br>`src/anim.rt:179` `pub struct Spring {` |  |
| unit struct 定义 `struct S;` | 1 | 1 | `src/text.rt:669` `pub struct Sep;` |  |
| union 定义 | 0 | 0 | —（未出现） |  |
## 2. enum / match / 模式

| 构造 | 频次 | 文件数 | 出处示例 | 备注 |
|---|---:|---:|---|---|
| enum 定义 | 8 | 4 | `src/csg.rt:541` `pub enum Op {`<br>`src/lang.rt:29` `pub enum Tok {` |  |
| enum 元组载荷变体 `V(T,…)` | 41 | 3 | `src/lang.rt:30` `Num(Real),`<br>`src/lang.rt:31` `Str(String),` |  |
| enum 结构体载荷变体 `V {…}` | 0 | 0 | —（未出现） |  |
| enum 无载荷变体 | 10 | 4 | `src/csg.rt:542` `Union,`<br>`src/csg.rt:543` `Subtract,` |  |
| match 表达式 | 266 | 20 | `kernel/src/lib.rt:85` `match next.get_mut((key / 4294967296) as usize) {`<br>`src/anim.rt:14` `Some(match name {` |  |
| match 臂 `=>`（含闭包/宏规则臂的少量混入） | 1014 | 22 | `kernel/src/lib.rt:86` `Some(at) => {`<br>`kernel/src/lib.rt:94` `None => false,` |  |
| if let | 188 | 19 | `kernel/src/lib.rt:70` `if let Some(at) = out.get_mut((sorted[i] / 4294967296) as usize) {`<br>`src/anim.rt:169` `if let Some(i) = r.find(["toes_l", "toes_r", "", ""][k % 4], false) {` |  |
| while let | 25 | 8 | `src/csg.rt:231` `while let Some((id, mut ps)) = work.pop() {`<br>`src/csg.rt:286` `while let Some((nid, ps)) = work.pop() {` |  |
| let-else（可反驳模式 `let Some/Ok/V(…)/(…) = … else {`） | 20 | 9 | `src/anim.rt:158` `let Some(i) = r.find(["foot_l", "foot_r", "hand_l", "hand_r"][k % 4], false) else { return };`<br>`src/cli.rt:500` `let Stmt::Assign(name, e, _) = st else { return Err(words!(w!("--set "), s, m!(": give name=value"))) };` | 同行、且 = 与 else 间无 if/{ 者；跨行漏 |
| match guard（同行 `if … =>`） | 66 | 8 | `src/cli.rt:962` `Some(b) if k == 0 \|\| crate::rig::alike(&b.rig, t.poses.at(0)) => &b.rig,`<br>`src/cli.rt:979` `None if f == last && f > 0 => t.path.put(*t.path.at(k.minus(1))),` | 只数同行；跨行 guard 漏 |
| @ 绑定 `x @ pat` | 2 | 1 | `src/lang.rt:439` `let op = if let Expr::Bin(op @ OP_EQ..=OP_GE, x, y, _) = e {`<br>`src/lang.rt:4187` `match v { Some(x @ Value::Str(_)) => std::slice::from_ref(x), Some(v) => items(v), None => &[] }` |  |
| 切片模式（`[a, .., b]` 含 .. 的数组模式，同行近似） | 2 | 1 | `src/render.rt:3442` `let [x0, y0, x1, y1, rad, edge, thick, depth, ..] = f;`<br>`src/render.rt:4136` `let [length, density, thick, ..] = &mut f.num;` |  |
| let 元组解构 `let (a, b) =` | 936 | 24 | `src/anim.rt:86` `let (mut lo, mut hi) = (0, self.p.len().minus(1));`<br>`src/anim.rt:91` `let ((p, a), (q, b)) = (*self.p.at(lo), *self.p.at(hi));` |  |
| let 结构体解构 `let S {…} =` | 1 | 1 | `src/render.rt:730` `let Wide { b, kid } = &(*self.wides.at((c >> 5) as usize));` |  |
| let 数组解构 `let [a, b] =` | 51 | 10 | `src/anim.rt:339` `let [i, j, k, w] = crate::export::quat_of(x.mul(rl(1.0) / s.x), y.mul(rl(1.0) / s.y), z.mul(rl(1.0) / s.z));`<br>`src/csg.rt:801` `let [a, b, c] = t.map(\|i\| *vs.at(i as usize));` |  |
| 模式中的结构体形 `V {…} =>`（match 臂近似） | 0 | 0 | —（未出现） |  |
| _ 通配（`_ =>`/`let _`/`(_,`/`, _)` 等模式位近似） | 294 | 17 | `src/anim.rt:31` `_ => return None,`<br>`src/cli.rt:113` `_ => "failed printing to stdout",` |  |
| _ 占位总出现（独立 `_` token，含类型推断 `_`） | 367 | 20 | `src/anim.rt:31` `_ => return None,`<br>`src/cli.rt:113` `_ => "failed printing to stdout",` |  |
| ref 模式 `ref x` / `ref mut x` | 0 | 0 | —（未出现） |  |
| 引用模式（`let &x`/`if let &x`/`for &x in` 近似） | 0 | 0 | —（未出现） |  |
| 或模式 `A | B =>`（同行、排除 guard 与 || 近似） | 83 | 9 | `src/cli.rt:187` `/* --quiet -q */ 4 \| 5 => o.quiet = true,`<br>`src/cli.rt:190` `/* --strict --no-strict */ 8 \| 9 => o.strict = k == 8,` | 位或表达式同行 => 仍可能误报 |
| 范围模式 `a..=b =>` / `a..b =>`（同行） | 11 | 4 | `src/cli.rt:191` `/* --out -o --draw */ 10..=12 => {`<br>`src/cli.rt:221` `/* --spp --frames --fps */ 21..=23 => {` |  |
| 字面量模式（数字/字符后 `=>`，同行近似） | 242 | 10 | `src/cli.rt:183` `/* --json */ 0 => o.json = true,`<br>`src/cli.rt:184` `/* --full */ 1 => (o.json, o.full) = (true, true),` |  |
## 3. trait / 泛型 / derive / 类型系统

| 构造 | 频次 | 文件数 | 出处示例 | 备注 |
|---|---:|---:|---|---|
| trait 定义 | 20 | 5 | `src/at.rt:7` `pub trait At<T> {`<br>`src/at.rt:11` `pub trait AtMut<T> {` |  |
| supertrait `trait X: Y` | 0 | 0 | —（未出现） |  |
| impl 块总出现 | 145 | 22 | `src/anim.rt:52` `impl Path {`<br>`src/anim.rt:212` `impl Spring {` |  |
| impl Trait for Type | 72 | 13 | `src/at.rt:30` `impl<T> Span<T> for Vec<T> {`<br>`src/at.rt:40` `impl<'a, T> Span<T> for &'a [T] {` |  |
| 固有 impl `impl Type {`（impl 总数减 trait-impl/impl-Trait 近似） | 66 | 19 | `src/anim.rt:52` `impl Path {`<br>`src/anim.rt:212` `impl Spring {` |  |
| 泛型参数表（fn/struct/enum/trait/impl/type 后 `<…>`） | 98 | 13 | `src/at.rt:7` `pub trait At<T> {`<br>`src/at.rt:11` `pub trait AtMut<T> {` |  |
| 泛型 bound `<T: …>` / `, T: …`（泛型表内近似） | 8 | 3 | `src/csg.rt:2202` `fn splice<T: Copy>(ring: &mut Vec<T>, pick: usize, hole: &Vec<T>, hv: usize) {`<br>`src/math.rt:443` `pub fn discard<T: Default + Drop>(mut x: T) {` |  |
| where 子句 | 0 | 0 | —（未出现） |  |
| 复合 bound `+ Trait`（impl Trait/dyn/泛型后） | 16 | 7 | `src/cli.rt:689` `fn clock() -> &'static (dyn Fn(std::time::Instant) -> Real + Unconditional) {`<br>`src/csg.rt:3708` `pub fn first(&self, lo: V3, hi: V3, f: &(impl Fn(usize) -> bool + Unconditional)) -> usize {` |  |
| impl Trait（参数/返回位 `impl Trait`，同行） | 2 | 2 | `src/csg.rt:3708` `pub fn first(&self, lo: V3, hi: V3, f: &(impl Fn(usize) -> bool + Unconditional)) -> usize {`<br>`src/math.rt:34` `pub fn ring_normal(n: usize, at: impl Fn(usize) -> V3 + Copy + Unconditional) -> V3 {` |  |
| dyn Trait | 6 | 5 | `src/cli.rt:689` `fn clock() -> &'static (dyn Fn(std::time::Instant) -> Real + Unconditional) {`<br>`src/csg.rt:2102` `let q: &dyn Fn(usize) -> _ = &\|i: usize\| (*ring2.at((*last.at(i))));` |  |
| 关联类型定义 `type X = …;`（trait/impl 内与别名混） | 29 | 15 | `src/anim.rt:34` ``<br>`src/cli.rt:781` `` |  |
| type 别名总出现（行首 type） | 29 | 15 | `src/anim.rt:34` ``<br>`src/cli.rt:781` `` |  |
| derive 属性 `#[derive(…)]` | 122 | 21 | `src/anim.rt:44` `#[derive(Drop)]`<br>`src/anim.rt:178` `#[derive(Clone, Copy)]` |  |
|   derive(Clone) | 53 | 14 | `src/anim.rt:178` `#[derive(Clone, Copy)]`<br>`src/anim.rt:192` `#[derive(Clone, Copy)]` |  |
|   derive(Copy) | 47 | 14 | `src/anim.rt:178` `#[derive(Clone, Copy)]`<br>`src/anim.rt:192` `#[derive(Clone, Copy)]` |  |
|   derive(Debug) | 26 | 5 | `src/lang.rt:73` `#[derive(Clone, Copy, Debug)]`<br>`src/lang.rt:282` `#[derive(Drop, Debug)]` |  |
|   derive(PartialEq) | 6 | 6 | `src/anim.rt:279` `#[derive(Clone, Copy, PartialEq)]`<br>`src/csg.rt:540` `#[derive(Clone, Copy, PartialEq)]` |  |
|   derive(Eq) | 0 | 0 | —（未出现） |  |
|   derive(PartialOrd) | 1 | 1 | `src/real.rt:14` `#[derive(Clone, Copy, Debug, PartialEq, PartialOrd)]` |  |
|   derive(Ord) | 0 | 0 | —（未出现） |  |
|   derive(Hash) | 0 | 0 | —（未出现） |  |
|   derive(Default) | 0 | 0 | —（未出现） |  |
| Fn/FnMut/FnOnce bound 或类型 | 8 | 6 | `src/cli.rt:689` `fn clock() -> &'static (dyn Fn(std::time::Instant) -> Real + Unconditional) {`<br>`src/csg.rt:2102` `let q: &dyn Fn(usize) -> _ = &\|i: usize\| (*ring2.at((*last.at(i))));` |  |
| 生命周期标注 `&'a` / `<'a` / `, 'a`（含 'static） | 231 | 12 | `src/at.rt:40` `impl<'a, T> Span<T> for &'a [T] {`<br>`src/at.rt:40` `impl<'a, T> Span<T> for &'a [T] {` |  |
| 'static | 15 | 7 | `src/cli.rt:689` `fn clock() -> &'static (dyn Fn(std::time::Instant) -> Real + Unconditional) {`<br>`src/export.rt:352` `fn uses(all: &mut Vec<&'static str>, name: &'static str) {` |  |
| 具名生命周期参数 `<'a>` 形 | 97 | 11 | `src/at.rt:40` `impl<'a, T> Span<T> for &'a [T] {`<br>`src/at.rt:50` `impl<'a> StrSpan for &'a str {` |  |
| 裸指针 `*const T` / `*mut T` | 0 | 0 | —（未出现） |  |
| extern 块/extern "C" fn | 0 | 0 | —（未出现） |  |
| turbofish `::<…>` | 1 | 1 | `src/render.rt:5394` `let _ = Vec::<u8>::new().try_reserve_exact(1 << 26);` |  |
| const 泛型参数 `const N: usize`（泛型表内） | 3 | 2 | `src/at.rt:153` `impl<T, const N: usize> At<T> for [T; N] {`<br>`src/at.rt:174` `impl<T, const N: usize> AtMut<T> for [T; N] {` |  |
| 生命周期省略 `'_` | 4 | 4 | `src/lang.rt:1406` `impl Args<'_> {`<br>`src/mesh.rt:1107` `impl Flats<'_> {` |  |
| never 类型 `-> !` | 3 | 2 | `src/at.rt:103` `fn out_of_range() -> ! {`<br>`src/conv.rt:33` `fn too_big() -> ! {` |  |
| 路径分隔 `::` 总出现 | 3269 | 29 | `kernel/src/lib.rt:39` `let mut out = Vec::new();`<br>`kernel/src/lib.rt:65` `let mut out = Vec::new();` |  |
## 4. 宏 / 闭包 / 迭代器 / 控制流

| 构造 | 频次 | 文件数 | 出处示例 | 备注 |
|---|---:|---:|---|---|
| macro_rules! 定义 | 16 | 5 | `src/at.rt:70` `macro_rules! checked {`<br>`src/at.rt:84` `macro_rules! checked_mut {` |  |
| 宏调用 `name!`（不含 macro_rules!，! 须紧贴名） | 1862 | 27 | `src/anim.rt:78` `free!(c);`<br>`src/at.rt:98` `checked! { Vec<T>, [T]; [T; N], [T, const N: usize]; &'a [T], ['a, T] }` |  |
| format! 调用 | 0 | 0 | —（未出现） |  |
| println!/print!/eprintln! 调用 | 0 | 0 | —（未出现） |  |
| vec! 调用 | 34 | 9 | `src/csg.rt:230` `let mut work: Vec<(usize, Vec<Poly>)> = vec![(root, polys)];`<br>`src/csg.rt:285` `let mut work: Vec<(usize, Vec<Poly>)> = vec![(id, polys)];` |  |
| panic!/assert!/debug_assert! 调用 | 10 | 4 | `src/at.rt:104` `panic!("index out of range")`<br>`src/conv.rt:34` `panic!("number out of range")` |  |
| 闭包 `|…|`（`= |x|`/`(|x|`/`, |x|`/`return |x|` 位近似） | 448 | 22 | `src/anim.rt:72` `let d = p.last().map_or(rl(1.0), \|l\| q.sub(l.0).len());`<br>`src/anim.rt:132` `MOVES.iter().position(\|m\| w.starts_with(m.0))` | 实参位闭包计入；位或在上述位置后同形者少量误报 |
| 无参闭包 `||`（表达式位近似） | 26 | 6 | `src/cli.rt:180` `v = st(args.get(i).ok_or_else(\|\| words!(a, " needs a value"))?);`<br>`src/cli.rt:222` `let n = parse_usize(&v).ok_or_else(\|\| words!(a, " needs a number"))?;` |  |
| move 闭包 `move |…|` | 1 | 1 | `src/render.rt:5397` `scope.spawn_with_stack(1 << 23, move \|\| f());` |  |
|   迭代器/集合方法 .map( | 52 | 11 | `src/cli.rt:395` `num = parse_usize(name.span(k, name.len())).map(\|n\| (k, n));`<br>`src/cli.rt:1001` `bad.map(\|_\| (takes, spans))` |  |
|   迭代器/集合方法 .filter( | 18 | 9 | `src/cli.rt:1052` `let bind = m.mat.bind().filter(\|b\| b.mark == crate::rig::mark(&m.verts, 0));`<br>`src/csg.rt:2483` `for k in short.iter().filter(\|_\| even) {` |  |
|   迭代器/集合方法 .filter_map( | 0 | 0 | —（未出现） |  |
|   迭代器/集合方法 .fold( | 8 | 6 | `src/cli.rt:1032` `let all = chosen.iter().fold(rl(0.0), \|n, i\| n + much(sc, *i));`<br>`src/cli.rt:1130` `name.iter().fold(5381, \|h: u64, b\| (h ^ *b as u64).wrapping_mul(0x9E37_79B9_7F4A_7C15).rotate_left(29))` |  |
|   迭代器/集合方法 .collect( | 1 | 1 | `src/cli.rt:1225` `export::stl(&picked(&it.scene, &all).iter().map(\|p\| p.1).collect())` |  |
|   迭代器/集合方法 .iter( | 229 | 22 | `src/anim.rt:132` `MOVES.iter().position(\|m\| w.starts_with(m.0))`<br>`src/anim.rt:242` `for (o, b) in s.b.iter().enumerate() {` |  |
|   迭代器/集合方法 .iter_mut( | 95 | 18 | `src/anim.rt:138` `for b in r.bones.iter_mut() {`<br>`src/blend.rt:78` `for p in m.verts.iter_mut() {` |  |
|   迭代器/集合方法 .into_iter( | 1 | 1 | `src/render.rt:4471` `for (k, ls) in [&sc.lights, &rig].into_iter().enumerate() {` |  |
|   迭代器/集合方法 .enumerate( | 67 | 17 | `src/anim.rt:242` `for (o, b) in s.b.iter().enumerate() {`<br>`src/anim.rt:291` `for (i, p) in rest.iter().enumerate() {` |  |
|   迭代器/集合方法 .zip( | 33 | 14 | `src/anim.rt:342` `for (p, o) in rest.iter().zip(now.iter()) {`<br>`src/blend.rt:133` `for (d, v) in dist.iter_mut().zip(&votes) {` |  |
|   迭代器/集合方法 .chain( | 2 | 2 | `src/lang.rt:3155` `for (k, x) in avoid.iter().chain(bones.iter()).enumerate() {`<br>`src/ops.rt:2267` `for p in fpts.iter().chain(epts.iter()) {` |  |
|   迭代器/集合方法 .flat_map( | 0 | 0 | —（未出现） |  |
|   迭代器/集合方法 .any( | 70 | 13 | `src/cli.rt:467` `it.keep = (n > 1 \|\| has(src, "frames") \|\| has(src, "clips")) && !(o.outs.is_empty() && o.renders.is_empty()...`<br>`src/cli.rt:536` `if sc.tex.iter().any(\|f\| nth(f, 0).is_empty()) {` |  |
|   迭代器/集合方法 .all( | 22 | 8 | `src/cli.rt:710` `let empty = held.hi.x < held.lo.x && all.iter().all(\|m\| m.faces.is_empty());`<br>`src/files.rt:933` `if to == 14 && parts.iter().all(\|p\| p.1.faces.is_empty()) {` |  |
|   迭代器/集合方法 .find( | 17 | 5 | `src/anim.rt:158` `let Some(i) = r.find(["foot_l", "foot_r", "hand_l", "hand_r"][k % 4], false) else { return };`<br>`src/anim.rt:169` `if let Some(i) = r.find(["toes_l", "toes_r", "", ""][k % 4], false) {` |  |
|   迭代器/集合方法 .position( | 10 | 8 | `src/anim.rt:132` `MOVES.iter().position(\|m\| w.starts_with(m.0))`<br>`src/cli.rt:546` `if let Some(j) = old.iter().position(\|im\| is(&im.of, &of)) {` |  |
|   迭代器/集合方法 .sum( | 1 | 1 | `src/cli.rt:1200` `n = sc.clips.iter().map(\|c\| c.frames(rl(fps.f64())).to_usize()).sum();` |  |
|   迭代器/集合方法 .count( | 6 | 3 | `src/decimate.rt:295` `let (fu, lu) = self.count(u, u, s);`<br>`src/decimate.rt:296` `let (fv, lv) = self.count(v, v, s);` |  |
|   迭代器/集合方法 .rev( | 7 | 5 | `src/csg.rt:1308` `for t in tools.iter().rev() {`<br>`src/csg.rt:1814` `for k in (i..j).rev() {` |  |
|   迭代器/集合方法 .take( | 25 | 7 | `src/csg.rt:3130` `all.take(p);`<br>`src/export.rt:1397` `for x in q.at(*k).iter().take(n) {` |  |
|   迭代器/集合方法 .skip( | 28 | 6 | `src/cli.rt:1779` `for s in o.scripts.iter_mut().skip(1) {`<br>`src/csg.rt:931` `for v in f.iter().skip(1) {` |  |
|   迭代器/集合方法 .cloned( | 3 | 2 | `src/lang.rt:3351` `let b = m.mat.bind().cloned().filter(\|b\| b.mark == rig::mark(&m.verts, 0));`<br>`src/mesh.rt:286` `let bind = bind.or(self.bind().cloned());` |  |
|   迭代器/集合方法 .copied( | 17 | 9 | `src/csg.rt:1387` `let mut a = f.last().copied().unwrap_or(0);`<br>`src/csg.rt:2694` `let mut a = f.last().copied().unwrap_or(0);` |  |
|   迭代器/集合方法 .for_each( | 0 | 0 | —（未出现） |  |
|   迭代器/集合方法 .sort_by( | 0 | 0 | —（未出现） |  |
|   迭代器/集合方法 .sort( | 1 | 1 | `src/render/draw.rt:1536` `let mut lists = st.sort();` |  |
|   迭代器/集合方法 .dedup( | 0 | 0 | —（未出现） |  |
|   迭代器/集合方法 .min_by( | 0 | 0 | —（未出现） |  |
|   迭代器/集合方法 .max_by( | 0 | 0 | —（未出现） |  |
|   迭代器/集合方法 .unzip( | 0 | 0 | —（未出现） |  |
|   迭代器/集合方法 .partition( | 0 | 0 | —（未出现） |  |
|   迭代器/集合方法 .scan( | 0 | 0 | —（未出现） |  |
|   迭代器/集合方法 .windows( | 0 | 0 | —（未出现） |  |
|   迭代器/集合方法 .chunks( | 4 | 3 | `src/export.rt:1840` `for ch in bw.out.chunks(255) {`<br>`src/mesh.rt:1330` `for t in m.of.chunks(3) {` |  |
| for-in 循环 | 994 | 25 | `kernel/src/lib.rt:40` `for t in tris {`<br>`kernel/src/lib.rt:53` `for t in tris {` |  |
| while 循环（不含 while let） | 612 | 25 | `kernel/src/lib.rt:68` `while i > 0 {`<br>`kernel/src/lib.rt:111` `while i < keys.len() {` |  |
| loop 循环 | 34 | 11 | `src/cli.rt:758` `loop {`<br>`src/cli.rt:793` `loop {` |  |
| 标签定义 `'label:`（loop/for/while 前） | 0 | 0 | —（未出现） |  |
| break 'label | 0 | 0 | —（未出现） |  |
| continue 'label | 0 | 0 | —（未出现） |  |
| break（总） | 89 | 16 | `src/cli.rt:416` `break;`<br>`src/cli.rt:707` `break;` |  |
| continue（总） | 121 | 17 | `src/anim.rt:226` `continue;`<br>`src/blend.rt:113` `continue;` |  |
| break 带值 `break expr;`（近似） | 0 | 0 | —（未出现） |  |
| return | 563 | 22 | `kernel/src/lib.rt:55` `return false;`<br>`kernel/src/lib.rt:89` `return false;` |  |
| ? 运算符（`?;`/`?)`/`?,`/`?.`/`?]` 等后随位） | 196 | 10 | `src/anim.rt:310` `let (a, fa) = (*rest.first()?, *now.first()?);`<br>`src/anim.rt:310` `let (a, fa) = (*rest.first()?, *now.first()?);` | 宏 $(,)? 的 ? 亦计入，见宏定义数 |
| unsafe（块/fn/impl） | 0 | 0 | —（未出现） |  |
| async | 0 | 0 | —（未出现） |  |
| .await | 0 | 0 | —（未出现） |  |
## 5. Option/Result/Box/Rc/Arc 与常用类型

| 构造 | 频次 | 文件数 | 出处示例 | 备注 |
|---|---:|---:|---|---|
| Option<…> 类型 | 145 | 18 | `kernel/src/lib.rt:154` `pub fn glb(mut json: Vec<u8>, mut bin: Vec<u8>) -> Option<Vec<u8>>`<br>`src/anim.rt:11` `pub fn shape(name: &str, x: Real) -> Option<Real> {` |  |
| Some(…) | 546 | 21 | `kernel/src/lib.rt:70` `if let Some(at) = out.get_mut((sorted[i] / 4294967296) as usize) {`<br>`kernel/src/lib.rt:86` `Some(at) => {` |  |
| None | 343 | 20 | `kernel/src/lib.rt:94` `None => false,`<br>`kernel/src/lib.rt:158` `return None;` |  |
| Result<…> 类型 | 102 | 8 | `src/blend.rt:164` `pub fn blend(a: &Mesh, b: &Mesh, op: u8, r: Real, size: Real, warn: &mut Vec<String>) -> Result<BoxMesh, Fa...`<br>`src/cli.rt:169` `fn parse_opts(args: &Vec<String>, start: usize) -> Result<Opts, Fail> {` |  |
| Ok(…) | 194 | 9 | `src/blend.rt:262` `Ok(out)`<br>`src/cli.rt:244` `Ok(o)` |  |
| Err(…) | 192 | 8 | `src/blend.rt:166` `return Err(m!("smooth: needs two parts, a radius above 0 and a voxel_size from 0 on").fail());`<br>`src/blend.rt:259` `return Err(m!("smooth: nothing is left, or too thin for this voxel_size").fail());` |  |
| Box<…> / Box:: | 70 | 10 | `src/cli.rt:740` `let mut was = Box::new(Scene::new());`<br>`src/cli.rt:933` `let mut scene = Box::new(Scene::new());` |  |
| Rc<…> / Rc:: | 9 | 1 | `src/lang.rt:307` `Assign(String, std::rc::Rc<Expr>, usize),`<br>`src/lang.rt:308` `Def(std::rc::Rc<Func>),` |  |
| Arc<…> / Arc:: | 22 | 5 | `src/coat.rt:87` `pub fn tubes(hair: &Hair, looks: &Vec<V3>, k: usize, of: &Mesh, bind: Option<&Arc<Bind>>) -> BoxMesh {`<br>`src/lang.rt:1245` `pub binds: Vec<Arc<rig::Bind>>,` |  |
| String 类型/构造 | 279 | 13 | `src/blend.rt:164` `pub fn blend(a: &Mesh, b: &Mesh, op: u8, r: Real, size: Real, warn: &mut Vec<String>) -> Result<BoxMesh, Fa...`<br>`src/cli.rt:23` `outs: Vec<String>,` |  |
| &str / str 类型（str token） | 293 | 15 | `src/anim.rt:11` `pub fn shape(name: &str, x: Real) -> Option<Real> {`<br>`src/anim.rt:126` `pub const MOVES: [(&str, f64, f64); 9] = [("walk", 1.1, 1.25), ("run", 0.7, 2.4), ("idle", 4.0, 0.0), ("fla...` |  |
| HashMap/HashSet/BTreeMap/BTreeSet | 0 | 0 | —（未出现） |  |
| Cell/RefCell | 17 | 1 | `src/lang.rt:5` `use core::cell::Cell;`<br>`src/lang.rt:296` `Call(Box<(String, Vec<Expr>, Vec<Kwarg>)>, Pos, Cell<u64>),` |  |
## 6. 字面量 / 转换 / 运算

| 构造 | 频次 | 文件数 | 出处示例 | 备注 |
|---|---:|---:|---|---|
| 字符串字面量 `"…"`（含 format 串；不含注释内） | 1671 | 21 | `kernel/src/lib.rt:9` `#![targets("x86_64-linux")]`<br>`src/anim.rt:15` `"smooth" => x * x * (rl(3.0) - x * 2.0),` |  |
| 原始字符串 `r#"…"#` / `r"…"` | 0 | 0 | —（未出现） |  |
| 字节字符串 `b"…"` | 25 | 7 | `src/cli.rt:115` `b"",`<br>`src/cli.rt:148` `core::panicking::abort_at("failed printing to stderr", b"");` |  |
| 字符字面量 `'x'`（不含 b'x'） | 198 | 11 | `src/cli.rt:132` `say_s(words!(s, '\n'));`<br>`src/cli.rt:146` `let mut line = cat!(pre, e, '\n');` |  |
| 字节字符 `b'x'` | 268 | 9 | `src/cli.rt:57` `if c >= b'A' && c <= b'Z' {`<br>`src/cli.rt:57` `if c >= b'A' && c <= b'Z' {` |  |
| 浮点字面量 `1.0`/`1e5`/`1.0e-3`（无后缀） | 4743 | 25 | `src/anim.rt:12` `let x = clamp(x, rl(0.0), rl(1.0));`<br>`src/anim.rt:12` `let x = clamp(x, rl(0.0), rl(1.0));` |  |
| 浮点后缀 `1.0f64`/`1f32` 等 | 19 | 4 | `src/csg.rt:3432` `let mut maxd = 0.0f64;`<br>`src/csg.rt:3886` `let mut t0 = 0.0f64;` |  |
| 整数后缀 `1u32`/`1usize` 等 | 187 | 19 | `src/blend.rt:84` `let (mut votes, mut cuts) = (filled(n, 0u8), filled(n, rl(1.0)));`<br>`src/blend.rt:200` `let step = [1usize, dims[0], dims[0].times(dims[1])];` |  |
| 十六进制字面量 0x… | 166 | 19 | `kernel/src/lib.rt:169` `push_u32(&mut out, 0x46546C67); // "glTF"`<br>`kernel/src/lib.rt:173` `push_u32(&mut out, 0x4E4F534A); // "JSON"` |  |
| 二进制/八进制字面量 0b…/0o… | 4 | 1 | `src/coat.rt:100` `weave(&mut m, a, a, 0o231);`<br>`src/coat.rt:106` `weave(&mut m, a, c, if !on { 0o321 } else if last { 0o413432421 } else { 0o643413562632451521 });` |  |
| 数字下划线分隔 `1_000` | 4 | 4 | `src/cli.rt:846` `let free = (memory("/proc/meminfo", "MemAvailable:") / 4).min(300_000);`<br>`src/csg.rt:229` `let cap = polys.len().saturating_mul(64).saturating_add(100_000);` |  |
| as 转换 | 749 | 26 | `kernel/src/lib.rt:22` `(a as u64) * 4294967296 + (b as u64)`<br>`kernel/src/lib.rt:22` `(a as u64) * 4294967296 + (b as u64)` |  |
| as _ 推断转换 | 3 | 1 | `src/main.rt:12` `use crate::text::Piece as _;`<br>`src/main.rt:23` `use crate::text::Piece as _;` |  |
| 左移 `<<` | 100 | 16 | `src/cli.rt:636` `im.raw.put(c(0) \| c(1) << 8 \| c(2) << 16 \| c(3) << 24);`<br>`src/cli.rt:636` `im.raw.put(c(0) \| c(1) << 8 \| c(2) << 16 \| c(3) << 24);` |  |
| 右移 `>>`（泛型闭合 >> 混入，高估） | 196 | 23 | `kernel/src/lib.rt:154` `pub fn glb(mut json: Vec<u8>, mut bin: Vec<u8>) -> Option<Vec<u8>>`<br>`src/blend.rt:242` `let (x, y, z) = (i & 1, i >> 1 & 1, i >> 2 & 1);` | 嵌套泛型 Vec<Vec<T>> 的 >> 计入 |
| 位与/或/异或复合赋值 `&=`/`|=`/`^=` | 34 | 10 | `src/cli.rt:975` `t.key \|= !t.path.first().map_or(true, \|a\| a.same(&m)) as u64;`<br>`src/csg.rt:94` `ptype \|= ty;` |  |
| 位非 `!x`（`!` 前缀近似，含逻辑非） | 551 | 24 | `kernel/src/lib.rt:104` `if !in_range(tris, vertex_count) {`<br>`kernel/src/lib.rt:122` `if back == keys[j] \|\| !meets(&keys, &mut next, back) {` | 逻辑非与位非不分 |
| 逻辑与/或 `&&`/`||`（|| 与无参闭包同形） | 1632 | 26 | `kernel/src/lib.rt:54` `if t[0] >= vertex_count \|\| t[1] >= vertex_count \|\| t[2] >= vertex_count {`<br>`kernel/src/lib.rt:54` `if t[0] >= vertex_count \|\| t[1] >= vertex_count \|\| t[2] >= vertex_count {` |  |
| 复合赋值 `+= -= *= /= %=` | 207 | 16 | `kernel/src/lib.rt:69` `i -= 1;`<br>`kernel/src/lib.rt:115` `i += 1;` |  |
| 比较 `== != <= >=` | 1888 | 26 | `kernel/src/lib.rt:54` `if t[0] >= vertex_count \|\| t[1] >= vertex_count \|\| t[2] >= vertex_count {`<br>`kernel/src/lib.rt:54` `if t[0] >= vertex_count \|\| t[1] >= vertex_count \|\| t[2] >= vertex_count {` |  |
## 7. 声明 / 可见性 / 模块 / 属性

| 构造 | 频次 | 文件数 | 出处示例 | 备注 |
|---|---:|---:|---|---|
| fn 定义总出现 | 1550 | 29 | `kernel/src/lib.rt:19` `pub fn pack(a: u32, b: u32) -> u64`<br>`kernel/src/lib.rt:28` `pub fn flip(edge: u64) -> u64` |  |
| pub 总出现 | 912 | 29 | `kernel/src/lib.rt:19` `pub fn pack(a: u32, b: u32) -> u64`<br>`kernel/src/lib.rt:28` `pub fn flip(edge: u64) -> u64` |  |
| pub(crate)/pub(super)/pub(in …) | 0 | 0 | —（未出现） |  |
| const 项 `const X:` | 179 | 21 | `src/anim.rt:126` `pub const MOVES: [(&str, f64, f64); 9] = [("walk", 1.1, 1.25), ("run", 0.7, 2.4), ("idle", 4.0, 0.0), ("fla...`<br>`src/anim.rt:127` `pub const ONCE: usize = 5;` |  |
| const fn | 7 | 4 | `src/math.rt:22` `pub const fn vf(x: f64, y: f64, z: f64) -> V3 {`<br>`src/read.rt:144` `const fn key(w: &str) -> usize {` |  |
| static 项 | 1 | 1 | `src/main.rt:81` `static HEAP: pool::Heap = pool::Heap;` |  |
| static mut | 0 | 0 | —（未出现） |  |
| let 绑定 | 7168 | 28 | `kernel/src/lib.rt:39` `let mut out = Vec::new();`<br>`kernel/src/lib.rt:65` `let mut out = Vec::new();` |  |
| let mut 绑定 | 2119 | 26 | `kernel/src/lib.rt:39` `let mut out = Vec::new();`<br>`kernel/src/lib.rt:65` `let mut out = Vec::new();` |  |
| use 导入 | 207 | 27 | `src/anim.rt:1` `// Animation: easing, paths, ready-made cycles for skeletons, and the motion of a mesh between frames.`<br>`src/anim.rt:4` `use crate::conv::{Strict, ToF64};` |  |
| use 花括号组 `use a::{…}` | 89 | 24 | `src/anim.rt:3` `use crate::at::cold::{At, AtMut};`<br>`src/anim.rt:4` `use crate::conv::{Strict, ToF64};` |  |
| use as 重命名 | 3 | 1 | `src/main.rt:12` `use crate::text::Piece as _;`<br>`src/main.rt:23` `use crate::text::Piece as _;` |  |
| use 通配 `::*` | 53 | 21 | `src/anim.rt:5` `use crate::math::*;`<br>`src/blend.rt:10` `use crate::csg::*;` |  |
| mod 声明 `mod x;` | 28 | 2 | `src/main.rt:83` `mod anim;`<br>`src/main.rt:84` `mod at;` |  |
| 内联 mod `mod x {…}` | 2 | 2 | `src/at.rt:110` `pub mod cold {`<br>`src/rig.rt:394` `mod heat {` |  |
| crate:: 路径 | 252 | 27 | `src/anim.rt:3` `use crate::at::cold::{At, AtMut};`<br>`src/anim.rt:4` `use crate::conv::{Strict, ToF64};` |  |
| super:: 路径 | 10 | 3 | `src/at.rt:149` `super::At::at(self, i)`<br>`src/at.rt:156` `super::At::at(self, i)` |  |
| self:: 路径 | 0 | 0 | —（未出现） |  |
| 属性 `#[…]` | 1274 | 29 | `kernel/src/lib.rt:17` `#[total]`<br>`kernel/src/lib.rt:18` `#[inline(always)]` |  |
| 内层属性 `#![…]` | 2 | 2 | `kernel/src/lib.rt:9` `#![targets("x86_64-linux")]`<br>`src/main.rt:6` `#![targets("x86_64-linux")]` |  |
| #[inline…] | 1094 | 28 | `kernel/src/lib.rt:18` `#[inline(always)]`<br>`kernel/src/lib.rt:27` `#[inline(always)]` |  |
| #[cfg…] / cfg!() | 0 | 0 | —（未出现） |  |
| 文档注释 `///` 行 | 2182 | 30 | `kernel/src/lib.rt:15` ``<br>`kernel/src/lib.rt:24` `` |  |
| 普通注释 `//` 行（不含 ///） | 1387 | 30 | `kernel/src/lib.rt:1` `// Bob's kernel: the parts whose results other programs rely on, written in plain Rattle with`<br>`kernel/src/lib.rt:2` `// contracts. Building this crate proves each `ensures` below, for every input.` |  |
## 8. 结构体/数组/范围表达式

| 构造 | 频次 | 文件数 | 出处示例 | 备注 |
|---|---:|---:|---|---|
| 结构体字面量更新 `..base`（`,`/`{` 后 `..ident`） | 0 | 0 | —（未出现） |  |
| 结构体字面量 `S { f: v }`（大写名+{字段: 近似） | 116 | 13 | `src/anim.rt:57` `return Some(Path { p: Vec::new(), len: rl(0.0), closed: false });`<br>`src/cli.rt:170` `let mut o = Opts { json: false, outs: Vec::new(), format: String::new(), renders: Vec::new(), scene: false,...` | 字段简写形不计，见下行；模式解构混入少量 |
| 字段简写候选 `S { x, y }`（无冒号花括号，粗） | 59 | 15 | `src/anim.rt:79` `if p.len() > 1 && len.is_finite() { Some(Path { p, len, closed }) } else { None }`<br>`src/anim.rt:340` `let q = Quat { w, v: v3(i, j, k) };` |  |
| 数组字面量（`= [`/`([`/`return [`/`, [` 位近似） | 226 | 22 | `src/anim.rt:126` `pub const MOVES: [(&str, f64, f64); 9] = [("walk", 1.1, 1.25), ("run", 0.7, 2.4), ("idle", 4.0, 0.0), ("fla...`<br>`src/anim.rt:156` `pub fn stand(r: &mut Rig, k: usize, four: bool, [up, tip, yaw]: [Real; 3], size: Real, f: Place) {` | 切片索引 a[..] 不计；泛型/属性 [ 可能混入 |
| 数组重复 `[x; n]` 表达式位（`= [x; n]` 等） | 69 | 17 | `src/blend.rt:214` `let mut slope = filled(n, [V3::zero(); 3]);`<br>`src/blend.rt:237` `let mut cs = [(0usize, from, rl(1.0)); 8];` |  |
| 索引表达式 `a[i]`（标识符/`)`/`]` 后 `[`） | 1122 | 23 | `kernel/src/lib.rt:41` `out.push(pack(t[0], t[1]));`<br>`kernel/src/lib.rt:41` `out.push(pack(t[0], t[1]));` | 数组类型 [T;n] 前接标识符时可能混入 |
| 范围 `..`（总，含模式/结构体更新/切片） | 333 | 24 | `src/anim.rt:221` `for i in 0..r.bones.len() {`<br>`src/at.rt:33` `match self.get(lo..hi) {` |  |
| 范围 `..=`（含模式） | 18 | 5 | `src/cli.rt:191` `/* --out -o --draw */ 10..=12 => {`<br>`src/cli.rt:221` `/* --spp --frames --fps */ 21..=23 => {` |  |
| for 范围 `for i in a..b` | 262 | 23 | `src/anim.rt:221` `for i in 0..r.bones.len() {`<br>`src/blend.rt:186` `for i in 0..4 {` |  |
| 切片范围 `a[..]`/`a[x..y]`（`[..` 或 `..]`） | 8 | 5 | `src/cli.rt:1129` `let name = if there { &stat[..16] } else { path.as_bytes() };`<br>`src/csg.rt:2327` `let pick = bridge_pick(&ring2, hp, &loops2, &boxes, &hs[hi..]);` |  |
| 方法调用 `.name(`（总） | 15227 | 29 | `kernel/src/lib.rt:41` `out.push(pack(t[0], t[1]));`<br>`kernel/src/lib.rt:42` `out.push(pack(t[1], t[2]));` |  |
| 字段访问 `.name`（非调用） | 22092 | 29 | `kernel/src/lib.rt:11` `ghost { from std.List use Mem, Nodup };`<br>`kernel/src/lib.rt:20` `ensures { result ≡ specs.pack a b }` |  |
| 解引用 `*x`（一元位：`= *x`/`(*x`/`, *x`/`return *x` 近似） | 2169 | 26 | `kernel/src/lib.rt:70` `if let Some(at) = out.get_mut((sorted[i] / 4294967296) as usize) {`<br>`kernel/src/lib.rt:87` `let i = *at;` | 乘法不计；行首/运算符后解引用漏数 |
## 9. Rattle 特有 / 契约（非 Rust 形）

| 构造 | 频次 | 文件数 | 出处示例 | 备注 |
|---|---:|---:|---|---|
| ghost 块/声明 | 3 | 2 | `kernel/src/lib.rt:11` `ghost { from std.List use Mem, Nodup };`<br>`src/math.rt:474` `ghost with_last: { Self → T → Self };` |  |
| ensures 契约 | 10 | 2 | `kernel/src/lib.rt:20` `ensures { result ≡ specs.pack a b }`<br>`kernel/src/lib.rt:29` `ensures { result ≡ specs.flip edge }` |  |
| requires 契约 | 0 | 0 | —（未出现） |  |
| #[total] 属性 | 10 | 1 | `kernel/src/lib.rt:17` `#[total]`<br>`kernel/src/lib.rt:26` `#[total]` |  |
| #[unconfined] 属性 | 41 | 2 | `src/cli.rt:103` `#[unconfined]`<br>`src/cli.rt:121` `#[unconfined]` |  |
| #![targets(…)] | 2 | 2 | `kernel/src/lib.rt:9` `#![targets("x86_64-linux")]`<br>`src/main.rt:6` `#![targets("x86_64-linux")]` |  |
| #[global_allocator] | 1 | 1 | `src/main.rt:80` `#[global_allocator]` |  |
| 契约符号 ≡ / ↔（kernel） | 11 | 2 | `kernel/src/lib.rt:20` `ensures { result ≡ specs.pack a b }`<br>`kernel/src/lib.rt:29` `ensures { result ≡ specs.flip edge }` |  |
| .now / .old 契约投影 | 11 | 3 | `kernel/src/lib.rt:37` `ensures { result ≡ specs.edges tris.now }`<br>`kernel/src/lib.rt:51` `ensures { result ≡ true ↔ specs.InRange vertex_count tris.now }` |  |
| specs. 规格引用 | 8 | 1 | `kernel/src/lib.rt:20` `ensures { result ≡ specs.pack a b }`<br>`kernel/src/lib.rt:29` `ensures { result ≡ specs.flip edge }` |  |

## 宏调用分名统计（name!，不含 macro_rules! 定义）

| 宏名 | 频次 | 文件数 |
|---|---:|---:|
| `w!` | 661 | 6 |
| `free!` | 338 | 22 |
| `put!` | 256 | 7 |
| `m!` | 251 | 10 |
| `words!` | 113 | 3 |
| `cat!` | 65 | 7 |
| `t!` | 48 | 3 |
| `k!` | 39 | 1 |
| `matches!` | 34 | 6 |
| `vec!` | 34 | 9 |
| `assert!` | 7 | 2 |
| `operator!` | 4 | 1 |
| `panic!` | 3 | 2 |
| `simd_swizzle!` | 2 | 1 |
| `checked!` | 1 | 1 |
| `checked_mut!` | 1 | 1 |
| `exact_f64!` | 1 | 1 |
| `wide_f64!` | 1 | 1 |
| `to_u32!` | 1 | 1 |
| `to_i64!` | 1 | 1 |
| `strict!` | 1 | 1 |

## 误差说明与读法

- **精确类**：关键字/标点 token 形明确者（match、if let、while let、unsafe、async、dyn、where、union、trait/impl/derive、use/mod、pub、const/static、?、as、Option/Result/Box/Rc/Arc、字面量后缀、标签 break/continue、@ 绑定、ref 模式等）为掩码后词法计数，误差仅来自宏定义体内的模板文本（如 `$(,)?` 的 `?`、宏体里的 `&mut`）——这些文本最终展开成代码，计入合理，但 `?` 行因此略高估真实 `?` 运算符。
- **近似类（高估）**：元组值粗数含普通多实参调用；闭包 `|…|` 含位或/或模式；`<<`/`>>` 含嵌套泛型闭合；数组字面量/索引/结构体字面量靠位置启发；`[T;n]` 与 `[x;n]` 同形靠位置分行、仍有交叉；结构体更新 `..base` 与 RangeTo `..x` 同形；或模式/字面量模式只数同行 `=>`（漏跨行、低估）；match guard 只数同行（漏跨行）；let-else 跨行可能漏。
- **低估类**：跨行构造（多行元组类型、多行 guard/模式、跨行 let-else）正则多行模式覆盖有限；宏展开后才出现的构造（如宏体生成的 match/闭包）按宏体文本只数一次、展开次数不计。
- **未出现即 0**：频次 0 的构造在扫描范围内确实未以该 token 形出现（掩码后），可据此判定 SLA 首期可不实现；但宏展开/别名（如 type 别名掩盖的 dyn）不在此列。
- enum 变体数由深度解析器数：变体名须大写开头；`#[attr]` 前缀已处理；判别式 `V = 1` 计入无载荷。

