# RattleDemos — bob Rattle 语法拆分验证

用户令 2026-12-29：整程序 compile+run 卡墙（首错 main.rt:278 inlined、warning 852），改拆分语法逐个小 demo 验证。
口径：SLA 主线 xiaomao-sla=bf5d25fe epoch70 本地小构建（dune -j2 bin/main.exe），每 demo `@rattle_compat;` .sla 形，`main.exe build X.sla -o bin` 后运行，期望 exit=42。bob 源码零改动；ghost/ensures 只解析+warning，不查证明；&mut 返回冻结负例应拒。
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
| 21 | mod 内联模块+crate 路径 | 21_mod_inline.sla | exit42 | FAIL-compile | RattleDemos/21_mod_inline.sla:3:16: 'inner::v' cannot be resolved: type 'inner' is not declared in this program (module and std associated functions are outside sla unit 7) |
| 22 | const fn/const 数组长度 | 22_const_eval.sla | exit42 | pass |  |
| 23 | 只读借用返回源自 receiver(at/span) | 23_lifetime_elision.sla | exit42 | pass |  |
| 24 | std::fs::write 限定路径(缺口) | 24_io_fs.sla | exit42 | FAIL-compile | RattleDemos/24_io_fs.sla:2:16: qualified trait call 'fs::write' has no                         impl for this receiver in the slabob                         subset (recorded blocker) |
| 25 | Box/env::args/thread::scope 串行降级 | 25_box_env_thread.sla | exit42+warning | pass+warning |  |
| 26 | SIMD f32x8 标量降级 | 26_simd.sla | exit42+warning | pass+warning |  |
| 27 | u128 div/rem 前端长除 | 27_u128.sla | exit42 | pass |  |
| 28 | AtomicUsize/Mutex | 28_atomic_mutex.sla | exit42+warning | pass+warning |  |
| 29 | supertrait | 29_supertrait.sla | exit42 | FAIL-compile | RattleDemos/29_supertrait.sla:7:19: type 'S' has no method 'b' in sla unit 7 |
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
| 41 | impl Trait 返回闭包 env 泄漏(缺口) | 41_impl_trait.sla | exit42 | FAIL-compile | RattleDemos/41_impl_trait.sla: error[MemoryLeak]: live register(s) at exit: sla_t11 |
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
| 52 | Bytes/GrowVec std 面 | 52_bytes_growvec.sla | exit42 | FAIL-compile | RattleDemos/52_bytes_growvec.sla:2:22: 'Bytes::from' cannot be resolved: type 'Bytes' is not declared in this program (module and std associated functions are outside sla unit 7) |
| 53 | shader @capability(gpu) extern 声明 | 53_shader_cap.sla | exit42 | pass+warning |  |
| 54 | &mut 返回冻结应拒(负例) | 54_mut_return_frozen.sla | reject-expected | reject | [build] failed: 1 unit(s) |
| 55 | #[derive(Drop)]/#[unconfined]/#[total] | 55_derive_drop_unconfined.sla | exit42+warning | pass |  |
| 56 | Box<dyn Fn> 容器(缺口) | 56_box_dyn_fn_gap.sla | exit42 | FAIL-compile | RattleDemos/56_box_dyn_fn_gap.sla:2:54: Box<|i32| -> i32> is not in the sla unit 21 subset (scalar, string, Vec, array and aggregate payloads only) |
| 57 | dyn Fn i32 形 env 泄漏(缺口) | 57_dyn_fn_i32_leak.sla | exit42 | FAIL-compile | RattleDemos/57_dyn_fn_i32_leak.sla: error[MemoryLeak]: live register(s) at exit: sla_t17 |
| 58 | GrowVec 裸名(缺口) | 58_growvec_gap.sla | exit42 | FAIL-compile | RattleDemos/58_growvec_gap.sla:2:26: 'GrowVec::new' cannot be resolved: type 'GrowVec' is not declared in this program (module and std associated functions are outside sla unit 7) |
| 59 | shader extern 无 cap 应拒(负例) | 59_shader_no_cap_reject.sla | reject-expected | FAIL-run | 编译通过且运行 exit=99（无 cap extern 被静默 stub，未响亮拒） |

## 缺口清单（fail，不删）

- 21_mod_inline mod 内联模块+crate 路径：RattleDemos/21_mod_inline.sla:3:16: 'inner::v' cannot be resolved: type 'inner' is not declared in this program (module and std associated functions are outside sla unit 7)
- 24_io_fs std::fs::write 限定路径(缺口)：RattleDemos/24_io_fs.sla:2:16: qualified trait call 'fs::write' has no                         impl for this receiver in the slabob                         subset (recorded blocker)
- 29_supertrait supertrait：RattleDemos/29_supertrait.sla:7:19: type 'S' has no method 'b' in sla unit 7
- 41_impl_trait impl Trait 返回闭包 env 泄漏(缺口)：RattleDemos/41_impl_trait.sla: error[MemoryLeak]: live register(s) at exit: sla_t11
- 52_bytes_growvec Bytes/GrowVec std 面：RattleDemos/52_bytes_growvec.sla:2:22: 'Bytes::from' cannot be resolved: type 'Bytes' is not declared in this program (module and std associated functions are outside sla unit 7)
- 56_box_dyn_fn_gap Box<dyn Fn> 容器(缺口)：RattleDemos/56_box_dyn_fn_gap.sla:2:54: Box<|i32| -> i32> is not in the sla unit 21 subset (scalar, string, Vec, array and aggregate payloads only)
- 57_dyn_fn_i32_leak dyn Fn i32 形 env 泄漏(缺口)：RattleDemos/57_dyn_fn_i32_leak.sla: error[MemoryLeak]: live register(s) at exit: sla_t17
- 58_growvec_gap GrowVec 裸名(缺口)：RattleDemos/58_growvec_gap.sla:2:26: 'GrowVec::new' cannot be resolved: type 'GrowVec' is not declared in this program (module and std associated functions are outside sla unit 7)
- 59_shader_no_cap_reject shader extern 无 cap 应拒(负例)：编译通过且运行 exit=99（无 cap extern 被静默 stub，未响亮拒）

注：21 inline mod 路径不通（bob 整程序走跨文件 mod 加载 27/27 已通，inline 形是缺口）；24 fs 限定路径不通（io/fs 建模在整程序面，单文件限定形缺口）；52/58 Bytes/GrowVec 裸名未注册（非 bob 实际语法，Zig std 面）；29 supertrait 默认方法不通；56 Box<dyn Fn> 容器不通（&dyn 参数形通）；57/41 dyn/impl Fn i32/闭包 env 泄漏（i64 &dyn 形通）；59 shader 无 cap 未响亮拒。
