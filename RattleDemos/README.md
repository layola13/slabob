# RattleDemos — bob Rattle 语法拆分验证

用户令 2026-12-29：整程序 compile+run 卡墙（首错 main.rt:278 inlined、warning 852），改拆分语法逐个小 demo 验证。
口径：SLA 主线 xiaomao-sla=5601b02 epoch71（gapfix 九缺口修复轮，2026-12-29；初验 bf5d25fe epoch70） 本地小构建（dune -j2 bin/main.exe），每 demo `@rattle_compat;` .sla 形，`main.exe build X.sla -o bin` 后运行，期望 exit=42。bob 源码零改动；ghost/ensures 只解析+warning，不查证明；&mut 返回冻结负例应拒。
Rattle oracle 差分（Abreto build-3237c1496 --unproved）：oracle/o1_let,o2_match,o3_loop,o4_iflet 四例 exit=42 与 SLA 对应 demo 一致；Vec/Option/String 等 oracle 无 std 不对照（既有结论）。

| # | 语法点 | demo | 期望 | 结果 | 首错/注 |
|---|---|---|---|---|---|
| 01 | #[inline(never)]/#[derive(Drop,Clone)] 属性 | 01_attr_inline_derive.sla | exit42 | pass |  |
| 02 | let 不可变/let mut 可变/const 项映射 | 02_let_mut_const.sla | exit42 | pass |  |
| 03 | use 路径与 glob | 03_use_paths.sla | exit42 | pass |  |
| 04 | ghost/ensures/requires 只解析+warning(不查证明) | 04_ghost_ensures.sla | exit42+warning | pass+warning |  |
| 05 | never 类型 ! 分叉 | 05_never.sla | exit42 | pass |  |
| 06 | if let | 06_if_let.sla | exit42 | pass |  |
| 07 | let-else | 07_let_else.sla | exit42 | pass |  |
| 08 | while let pop | 08_while_let.sla | exit42 | pass |  |
| 09 | panic! 宏(死分支) | 09_panic_macro.sla | exit42 | pass |  |
| 10 | macro_rules! 定义与调用 | 10_macro_rules.sla | exit42 | pass |  |
| 11 | tuple struct + .0 | 11_tuple_struct.sla | exit42 | pass |  |
| 12 | 泛型 trait + bound | 12_generic_trait.sla | exit42 | pass |  |
| 13 | &mut 参数(不逃逸) | 13_mut_param.sla | exit42 | pass |  |
| 14 | for-in Vec/范围 | 14_for_in.sla | exit42 | pass |  |
| 15 | Vec<[u32;3]> 固定数组元素 | 15_vec_fixed_array.sla | exit42 | pass |  |
| 16 | f32/f64 后缀字面量 | 16_float_suffix.sla | exit42 | pass |  |
| 17 | 元组返回+解构 | 17_tuple_return.sla | exit42 | pass |  |
| 18 | println!/format! | 18_println_format.sla | exit42 | pass | v=42 |
| 19 | match guard/or/@/切片模式 | 19_match_patterns.sla | exit42 | pass |  |
| 20 | dyn Fn 闭包捕获(&dyn 参数,i64形) | 20_dyn_fn.sla | exit42 | pass |  |
| 21 | mod 内联模块+crate 路径 | 21_mod_inline.sla | exit42 | pass | gapfix epoch71 修复，exit42 |
| 22 | const fn/const 数组长度 | 22_const_eval.sla | exit42 | pass |  |
| 23 | 只读借用返回源自 receiver(at/span) | 23_lifetime_elision.sla | exit42 | pass |  |
| 24 | std::fs::write 限定路径(缺口) | 24_io_fs.sla | exit42 | pass | gapfix epoch71 修复，exit42 |
| 25 | Box/env::args/thread::scope 串行降级 | 25_box_env_thread.sla | exit42+warning | pass+warning |  |
| 26 | SIMD f32x8 标量降级 | 26_simd.sla | exit42+warning | pass+warning |  |
| 27 | u128 div/rem 前端长除 | 27_u128.sla | exit42 | pass |  |
| 28 | AtomicUsize/Mutex | 28_atomic_mutex.sla | exit42+warning | pass+warning |  |
| 29 | supertrait | 29_supertrait.sla | exit42 | pass | gapfix epoch71 修复，exit42 |
| 30 | union 载荷 | 30_union.sla | exit42 | pass |  |
| 31 | derive(PartialOrd,Ord) | 31_derive_ord.sla | exit42 | pass |  |
| 32 | #[macro_use] mod imported macro | 32_imported_macro.sla | exit42 | pass |  |
| 33 | iterator collect | 33_collect.sla | exit42 | pass |  |
| 34 | struct/enum 值形(main.rt:278 相关) | 34_struct_enum_value.sla | exit42 | pass |  |
| 35 | 嵌套闭包捕获 plain closure(&dyn) | 35_nested_closure.sla | exit42+warning | pass+warning |  |
| 36 | any/all/position/filter/map/skip/step_by | 36_iter_adaptors.sla | exit42 | pass+warning |  |
| 37 | Option/Result 组合子 | 37_option_result.sla | exit42 | pass |  |
| 38 | String/str 方法 | 38_string_str.sla | exit42 | pass |  |
| 39 | first_chunk/chunks/copy_from_slice | 39_slice_methods.sla | exit42 | pass |  |
| 40 | 泛型 fn/struct/method 单态化 | 40_generic_mono.sla | exit42 | pass |  |
| 41 | impl Trait 返回闭包 env 泄漏(缺口) | 41_impl_trait.sla | exit42 | pass | gapfix epoch71 修复，exit42 |
| 42 | Rc/Arc/Cell/RefCell | 42_rc_arc_cell_refcell.sla | exit42 | pass |  |
| 43 | mem::replace/take/swap | 43_mem_ops.sla | exit42 | pass |  |
| 44 | turbofish/try_into/try_reserve_exact | 44_turbofish_tryinto.sla | exit42+warning | pass+warning |  |
| 45 | as 优先级 !x as u32 | 45_as_precedence.sla | exit42 | pass |  |
| 46 | char/byte/hex/underscore 字面量 | 46_literals.sla | exit42 | pass |  |
| 47 | zip/enumerate/rev 范围 | 47_zip_enumerate_rev.sla | exit42 | pass |  |
| 48 | type alias/assoc const | 48_alias_assoc_const.sla | exit42 | pass |  |
| 49 | Vec<&T>/Vec<Box<T>> 容器 | 49_vec_ref_box.sla | exit42+warning | pass+warning |  |
| 50 | get_mut/span_mut place 内联 | 50_get_mut_span_mut.sla | exit42+warning | pass |  |
| 51 | io::Result/ErrorKind | 51_io_result_errorkind.sla | exit42 | pass |  |
| 52 | Bytes/GrowVec std 面 | 52_bytes_growvec.sla | exit42 | pass | gapfix epoch71 修复，exit42 |
| 53 | shader @capability(gpu) extern 声明 | 53_shader_cap.sla | exit42 | pass+warning |  |
| 54 | &mut 返回冻结应拒(负例) | 54_mut_return_frozen.sla | reject-expected | reject | [build] failed: 1 unit(s) |
| 55 | #[derive(Drop)]/#[unconfined]/#[total] | 55_derive_drop_unconfined.sla | exit42+warning | pass |  |
| 56 | Box<dyn Fn> 容器(缺口) | 56_box_dyn_fn_gap.sla | exit42 | pass | gapfix epoch71 修复，exit42 |i32| -> i32> is not in the sla unit 21 subset (scalar, string, Vec, array and aggregate payloads only) |
| 57 | dyn Fn i32 形 env 泄漏(缺口) | 57_dyn_fn_i32_leak.sla | exit42 | pass | gapfix epoch71 修复，exit42 |
| 58 | GrowVec 裸名(缺口) | 58_growvec_gap.sla | exit42 | pass | gapfix epoch71 修复，exit42 |
| 59 | shader extern 无 cap 应拒(负例) | 59_shader_no_cap_reject.sla | reject-expected | pass（响亮拒） | gapfix epoch71：无 cap extern 编译期响亮拒 |

## 缺口清单（已全修，epoch71）

九缺口 2026-12-29 五线并发修复并合并主线 5601b02 epoch71，逐 demo 复验：21/24/29/41/52/56/57/58 build+run exit42，59 编译期响亮拒（无 cap token）。全目录 60 文件：58 exit42 + 2 预期拒（54 &mut 返回冻结、59 shader 无 cap）。子集 slabob 281/0、z1 20/0、z3 20/0、bh 28/0。
残余限制（响亮拒/既有）：泛型 trait 默认体带 trait 参数不继承、std::fs::read 未建模（原生静默空读既有问题）、dyn env 逃逸 heap env 未做、Vec<dyn Fn>/struct field Box<dyn Fn> 未做。

注（初验 epoch70，历史）：21 inline mod 路径不通（bob 整程序走跨文件 mod 加载 27/27 已通，inline 形是缺口）；24 fs 限定路径不通（io/fs 建模在整程序面，单文件限定形缺口）；52/58 Bytes/GrowVec 裸名未注册（非 bob 实际语法，Zig std 面）；29 supertrait 默认方法不通；56 Box<dyn Fn> 容器不通（&dyn 参数形通）；57/41 dyn/impl Fn i32/闭包 env 泄漏（i64 &dyn 形通）；59 shader 无 cap 未响亮拒。

## 扩面轮（2026-12-29，60-99，主线 70cda9d8 epoch72）

新增 37 demo（60-66 残余限制、70-84 bob 真实组合形、85-99 语法查漏），合并二进制逐个 build+run 复验：**30 exit42、7 fail**。全目录 97 .sla：88 exit42 + 2 预期拒（54/59）+ 7 fail。

- 60-66 全部 pass：泛型 trait 默认体带参数、std::fs::read/read_to_string、dyn env 逃逸 heap env、Vec<dyn Fn>、Vec<Box<dyn Fn>>、fs Result 链、supertrait 泛型——四项残余限制全修通。
- 70-84：71/72/74/75/79/80/81/82/83/84 pass；fail 70 span+at_mut+iter run253、73 io Result and_then+map_err 编译拒、76 span_mut 写回 run215、77 chunks_exact_mut 未建模、78 get().and_then(first_chunk) run0 静默错值（70/76/78 解释器绿/native 红分叉）。
- 85-99：85-89/92-99 pass（..=、or/range 模式、where、关联类型、vec!/assert!/matches!、cfg、HashMap、VecDeque/Path/Ordering/size_of、raw/byte string、进制后缀、labeled loop、unsafe ptr/concat!/env! 等新面已修）；fail 90 dyn Trait 非 Fn、91 impl Trait 参数位强制转换缺失。

残余：上述 7 fail + extend_from_slice 切片形静默垃圾、dyn 借用捕获逃逸无 lifetime 校验、heap env leak（warning 明示）、const 泛型实例化响亮拒。子集 slabob 281/0（合并树）。

## 残余 7 fail 修复轮（2026-12-29，主线 5124819 epoch74）

7 fail 三线并发修复合并，逐 demo 复验 exit42：70 span+at_mut+iter、73 io Result and_then+map_err、76 span_mut 写回、77 chunks_exact_mut+try_into、78 get().and_then(first_chunk)、90 dyn Trait 非 Fn（&dyn 借用形堆拷贝+warning）、91 impl Trait 参数位。全目录 97 .sla：**95 exit42 + 2 预期拒（54/59）+ 0 fail**。子集 slabob 281/0、z1 20/0。
根因：70/78 slice-range clamp/长度分支寄存器重赋值被 native mem2reg 丢弃（改 stack slot join；SA 后端同形 bug 未动 SA，前端避开）；76 &mut [T] pair slot 存临时地址非指针值；77 chunks 家族 for-head 未建模+packed u8 view 写回；73 and_then 裸 Ok 载荷推断；90/91 dyn/impl Trait unsizing 强制转换缺失+never 分析误判 dispatch。残余：方法实参位 dyn/impl 强制转换、impl Trait 返回位、rchunks/windows for-head、get_mut(lo..hi) packed 写回未做。

## 残余四项轮（2026-12-29 B线，编号 100-103，98/99 已占用）

主线 5124819 epoch74 首验四项全 fail；本地树 resid-b/sci 试修（commit b0558ee，未推 xiaomao-sla，patch resid-b/resid-b-100-103.patch）后逐个 build+run exit42。相关旧 demo 子集 21/21 exit42（20/35/39/41/50/56/57/62/63/64/66/70/76/77/78/90/91+100-103），54/59 预期拒不变。全量 test/GHA 待合并后裁定。

| # | 语法点 | demo | epoch74 首验 | 试修后 | 根因/修法 |
|---|---|---|---|---|---|
| 100 | 方法实参位 dyn/impl 强制转换 | 100_method_arg_dyn_impl_coerce.sla | 编译拒 `argument for 'd' has type &Sq, expected &__BtDyn_Shape` | exit42+warning | 强制转换只接自由函数 Call；抽 `coerce_dyn_args` 共用，新增 method_sigs 表接 Method_call 通用落点与 dyn dispatch 实参 |
| 101 | impl Trait 返回位 | 101_impl_trait_return.sla | 编译拒 `function tail has type W, expected __BtDyn_Val` | exit42 | 返回位无强制转换；transform_func/method 设 ret_dyn_ty，尾表达式（pending 只在尾部）与 return 语句 coerce；&dyn/Box<dyn>/Rc<dyn> 返回、if/else 不同具体型、early return 探针均 exit42 |
| 102 | rchunks/windows for-head | 102_rchunks_windows_for.sla | 编译拒 `Vec has no method 'rchunks'` | exit42 | parser for-head 脱糖只有 chunks 家族四形；补 rchunks/rchunks_exact/rchunks_mut/rchunks_exact_mut/windows 同 index-loop 脱糖（windows n=0 以 0/n trap，len<n 零次）；rchunks_mut 探针 exit42 |
| 103 | get_mut(lo..hi) packed 写回 | 103_get_mut_range_packed.sla | build 通 run40（写回丢失） | exit42+warning | range 脱糖 get/get_mut 都用只读 __str_slice；get_mut 改 span_mut place borrow，get 不变；i32/偏移 range 探针 exit42 |

残余：非 for-head 的 rchunks/windows 迭代器值（let it=..; it.next()）未建模；async fn impl Trait 返回未接；dyn 方法实参为关联函数形（Holder::take(&h,..)）未验。demo 未推 slabob，等 A线合并后统一推。

## 候选 104/105/108/110（2027-01-01，主线 epoch115 37e8404）

新增 4 demo 逐个 build+run exit42：104 spawn_with_stack/scope 复合面（串行降级 warning）、105 AtomicUsize Relaxed fetch_add/load + Vec<AtomicUsize> 字段形、108 mem::take/swap/replace、110 array iter/enumerate。全目录 105 .sla = 103 exit42 + 2 预期拒（54/59）；口径：101 文件时点 99 exit42 + 2 预期拒，本轮新增四例逐个实测 exit42，旧 101 未全量复跑。
候选 109 derive/macro_rules 未入仓：递归 macro_rules 多臂形 `sum!(20,22)` 被单参臂 `$e:expr` 整段吞顶层逗号误匹配（parse 错 expected ';' or '}' found ','），待修 expr 片段捕获不得越顶层逗号/分号（除非后随字面 matcher），停点登记于主线回报。
