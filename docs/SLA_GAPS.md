# SLA 缺口清单（slabob 实验实测，2026-12-27）

编译器口径：本地树 bu-slabuild-20261224 的 main.exe（12-24 构建，非主线
7e23d572 现编；内存 <4GB 未重编，结论待主线复核）。单文件 `build x.sla -o out`。

## 已实测缺口

- **G1 证明契约无对应**：Rattle ensures/ghost/#[total] 在 SLA 只能降注释，
  bob kernel 的证明面（is_closed/glb 全输入证明）移植后丢失，只剩运行时探针。
- **G2 `&mut T` 参数语法不通**：`fn f(v: &mut Vec<u64>)` 报
  `expected a type, found 'mut'`；调用点 `&mut x` 报 `expected an expression,
  found 'mut'`。SLA 借用参数是 `^name` 形（test_sla unit11，数组面），
  Vec 面未核。bob 全仓 &mut 遍地，现行绕法 owned 参数+返回值
  （sort_u64/push_u32/pad 已如此改，语义等价但多一次 move）。
  注：用户定版 &mut 参数可用——此为本地旧编译器或语法形差异，待主线复核。
- **G3 `Vec<[u32; 3]>` 不支持**：报 `Vec of fixed arrays is not in the sla
  unit 8 subset`。bob 网格面 [[f64;3]]/[[u32;3]] 是核心表示，绕法 struct Tri，
  全仓表示层都要改形。
- **G4 元组返回类型不支持**：`-> (bool, Vec<u64>)` 报
  `expected a type, found '('`。meets() 因此内联进 is_closed。
- **G5 字面量窄化误判**：`(value % 256) as u8` 报
  `integer literal '256' does not fit in u8`——as 目标类型反向污染字面量检查；
  绕法先 `let b: u32 = value % 256;` 再 `b as u8`。
- **G6 std 面待压**：Vec sort_unstable/extend_from_slice/resize/get_mut/
  with_capacity 未逐一核，kernel 移植先手写插入排序+逐个 push 绕过，
  不冒认不存在，待逐项探针。

## 已验证可用（kernel.sla exit 42）

Vec<u64/u8/struct> push/len/下标读写、&Vec<T> 只读参数、Option<T>+match、
struct 定义/字面量/字段、u32/u64/usize 混算与 as、hex 字面量、while/短路逻辑、
owned Vec 参数变异后返回、单文件 build 全内存 SA。

## 预判待压（见 PORT_PLAN）

macro_rules、f64 数学函数面、字符串格式化/解析、文件 IO、递归枚举 drop、
HashMap 面、迭代器链（for t in tris 现改下标 while）。
