# slabob 移植计划（bob → SLA 全程照抄）

原版：bndrwe/bob head 68960398，MIT。3D 建模/光照/渲染引擎（给 AI agent），
Rattle（.rt，Rust 形）源码 src/ 33,940 行 + kernel/src/lib.rt 182 行 = 35,667 行
（含 render/draw.rt 1,545）；304 个 .pipe 脚本（examples 42）；dist/bob-linux-x86_64
1.27MB 官方二进制（sha256 9212bc74… 与 dist/SHA256SUMS 一致）作差分 oracle。
远程仓未建（fine token 无建仓权限 403），先本地仓推进，等用户建 layola13/slabob。

## 模块盘点（行数 / 职责 / crate 依赖）

| 模块 | 行 | 职责 | 依赖 |
|---|---:|---|---|
| packed | 10 | 生成的文本包偏移表（pack.py 生成，勿手改） | — |
| gauge | 83 | 两 part 距离/运动间隙 | at conv csg lang math mesh |
| main | 114 | 入口+宏 cat!/words!/put! | math text |
| coat | 122 | fur() 毛发股 | at conv math mesh render rig |
| kernel/lib | 182 | is_closed/glb 契约核（零依赖，带 ensures 证明） | — |
| at | 201 | 运行时检查索引 | — |
| mend | 211 | repair/deform/scatter | at conv csg inset lang math mesh ops render |
| real | 240 | f64 无证明目标算术包装 | conv |
| blend | 263 | smooth_add/cut/intersect | at conv csg lang math mesh ops text |
| conv | 278 | 数值类型全域转换 | real |
| flat | 330 | 2D 草图布尔/偏移 | at conv csg math mesh ops |
| inset | 345 | 平面侧/inset() | at conv csg math mesh ops real text |
| anim | 359 | 动画缓动/路径/骨骼循环 | at conv export lang math mesh rig |
| unwrap | 431 | UV 展开 | at conv math mesh |
| decimate | 480 | 边塌陷简化（QEM） | at conv csg math mesh real text |
| num | 485 | 十进制文本↔数（整数算术） | at conv math real text |
| uv | 493 | 加载网格 UV/PNG 纹理 | at conv csg export lang math mesh rig |
| text | 678 | 字符串拼装 Piece | at conv lang num packed real |
| math | 745 | 3 向量/4x4 仿射 | at conv real |
| rig | 763 | 骨骼/姿势/蒙皮 | at conv lang math mesh text |
| files | 952 | GLB/OBJ/STL/3MF 外格式+STEP | at conv csg export math mesh packed render text uv |
| read | 1008 | GLB/glTF/3MF/PLY/OFF 读取（敌意输入） | at cli conv lang math mesh num rig text uv |
| render/draw | 1545 | 快速绘制 | (render 子模块) |
| cli | 1841 | 命令行 eval/render/check（唯一 IO） | anim at conv lang math mesh num rig text uv |
| export | 1846 | STL/OBJ/GLB/PNG 导出 | anim at cli conv lang math math mesh render rig text |
| mesh | 2910 | 多边形网格/图元/诊断 | at cli conv csg math render rig text |
| ops | 3032 | bevel/shell/细分/阵列/放置 | at conv csg inset lang math mesh text |
| csg | 4178 | BSP 布尔+焊接+T 形修复 | at conv flat math mesh ops |
| render | 5400 | 路径追踪 BVH/BSDF/光源/天空/程序纹理 | at conv export lang math mesh rig text uv |
| lang | 6142 | Bob-Pipe 语言+场景命令 | 几乎全部 |

注：依赖含环（mesh↔csg、lang↔cli/export/render、text↔num/lang），Rattle 单 crate
模块互引；SLA 侧先按单工程多文件/单文件合并推进，环靠同工程可见性消解，勿拆 crate。

## 照抄顺序（依赖序，叶子先行）

1. **kernel**（182，零依赖）→ src/kernel.sla ✅ 第一批
2. **at**（201，零依赖）、**conv+real**（278+240，互引一对）、**packed**（生成表，脚本再生）
3. **math**（745）、**num**（485）、**text**（678）——基础层
4. **mesh**（2910）+ **csg**（4178）+ **flat/ops/inset/blend/gauge/mend/decimate/unwrap**——几何层
5. **rig/anim/coat/uv**——骨骼动画层
6. **export/files/read**——格式层
7. **render+draw**（6945）——渲染层
8. **lang**（6142）+ **cli**（1841）+ **main**——语言与入口，最后合龙

每模块 SLA 对应文件 src/<mod>.sla，函数名/语义/注释照抄，Rattle 契约
（ensures/ghost/#[total]）降为注释+运行时断言（SLA 无证明器，见 SLA_GAPS）。

## 差分法

- oracle：bob-ref/dist/bob-linux-x86_64（sha 已核）。跑 examples/*.pipe 与
  bench 脚本：`bob eval --json --out x.glb --render x.png scene.pipe`，
  记录 stdout/stderr/exit/产物 sha。
- slabob 同命令面（cli 照抄后）逐项对比：stdout 字节一致为首选；
  浮点/排序相关允许归一化（数字容差、行序）但须逐项登记理由。
- 中间层：每模块移植完写 @test 探针（已知输入→已知输出，取自原版语义手算/
  oracle 旁证），本地子集跑、全量走 GHA（用户 2026-12-26 令）。
- 禁 --run-file；native 编译运行；秒级纪律。

## 已知 SLA 缺口预判（实测后记 SLA_GAPS.md）

- Rattle 证明契约（ensures/ghost/total）无对应——只能注释+断言，证明面丢失。
- macro_rules（cat!/words!/put! 等）——SLA 用户宏面未全（imported macro 留账），
  可能需逐调用点展开。
- Vec sort_unstable / extend_from_slice / resize / get_mut 等 std 面齐全度待压。
- f64 数学函数面（sin/cos/sqrt/pow/atan2…）render/math 大量使用，待核。
- 字符串格式化/解析（num/text/lang）与文件 IO（cli/files/read）面待核。
- &mut 返回冻结：Rattle 大量 &mut Vec 链式/返回模式须改参数式。
- 递归数据结构（BSP 树 csg、场景树 lang）Box/枚举载荷 drop 深释放为已知 P0 族。
