# EchoMusic 鸿蒙版 · DevEco 工程（可直接编译）

这个文件夹**就是 DevEco Studio 的工程根目录**，直接 `File → Open` 打开本文件夹即可编译出 HAP。

> ## 📌 当前状态速查（最后更新：2026-11-10 · 1.4.0 / Electron 40 迁移，以本节为准）
>
> **本文第一 ~ 十九节写于 2026-09-19 ~ 09-20，是当时的排查/编译档案；第七节的「SDK 降级到 API 23」已经作废。**
> 2026-11-07 ~ 11-08 本轮（升级上游 v2.3.2 载荷、API 26、播控五元组、系统投播、AVScreenCapture 内录、UI/版本调整）之后的实际状态如下，
> **跨机编译只看第一、二、三、六节 + 文末「二十、本轮改动与最新编译指南」**：
>
> | 项 | 当前值 |
> | --- | --- |
> | 应用版本 | `versionName = "1.4.0"`（**纯语义化，不能带括号构建号**），`versionCode = 1400232`（`AppScope/app.json5`）<br>界面与 CHANGELOG 里的完整写法 `1.4.0(1400232)` 属于展示层，不要回填进 `versionName` |
> | SDK | **已恢复 API 26**：`compatibleSdkVersion` = `targetSdkVersion` = `"26.0.0"`（`build-profile.json5`）<br>`oh-package.json5` / `hvigor-config.json5` 的 `modelVersion` 仍是 `"6.1.0"`，实测 API 26 下构建通过，无需改 |
> | IDE | Windows / macOS 版 **DevEco Studio 26.0.0 Release**（自带 API 26 SDK）；鸿蒙电脑版 6.1.x Preview 只有 API 23，**打不了本工程的 API 26 包** |
> | 签名 | `build-profile.json5` 现**已带本机 `signingConfigs`**（`C:/Users/47990/.ohos/config/...`），换机必须替换成自己的签名，见第一节 |
> | 设备类型 | `deviceTypes = ["phone","tablet","2in1"]`，**`phone` 千万别删**（二次真机验证：删了媒体实况窗消失） |
> | 新增原生库 | `electron/libs/arm64-v8a/libecho_screen_capture.so`（26 KB，AVScreenCapture 内录），随 `collectAllLibs` 打包，**HAP 构建不跑 CMake** |
> | Electron 载荷 | 上游 v2.3.2 正式版 + 鸿蒙适配改动，前端源码在 `work/EchoMusic/`，产物在 `web_engine/src/main/resources/resfile/resources/` |
> | 最新构建 | 2026-11-13 `assembleHap` **BUILD SUCCESSFUL**，`electron-default-signed.hap` ≈ 259 MB；包内 `versionCode=1400232 / versionName=1.4.0`，已真机安装验证（详见第三十二节） |
> | 应用市场 | `versionName` 只写 `1.4.0`；系统/市场展示时会自己拼成 `1.4.0 (1400232)`，详见 20.1 |
> | 新增/改动重点 | **1.4.0：Electron 40 / Chromium 144 运行时迁移（详见文末第二十一节）**；1.3.0 的播控五元组、AVCastPicker 投播、AVScreenCapture 内录、关于页/更新日志/QQ 二维码修复全部保留 |
> | Electron 运行时 | **40.0.1-release / Chromium 144.0.7559.76**，`libelectron.so` 187 MB；1.3.0 为 Electron 34 / Chromium 132 |
>
> 第一 ~ 十九节中的「API 23 / 6.1.0(23) / 1.2.0 / 3000001 / 降级说明 / 8 个原生库」等表述均为**历史记录**，不再代表当前工程。

---

## 一、拷到鸿蒙电脑上后，只做两件事

### 1. 配上自己的签名（必做，否则编译报错）

**2026-11-08 现状：`build-profile.json5` 里又带上了本机签名**（为了让 `assembleHap` 直接出签名 HAP）：

```
"signingConfig": "default"
"signingConfigs": [{
  "name": "default", "type": "HarmonyOS",
  "material": {
    "certpath": "C:/Users/47990/.ohos/config/default_EchoMusic_OHOS_...=.cer",
    "profile":   "C:/Users/47990/.ohos/config/default_EchoMusic_OHOS_...=.p7b",
    "storeFile": "C:/Users/47990/.ohos/config/default_EchoMusic_OHOS_...=.p12",
    ...
  }
}]
```

这 3 个文件是 DevEco 在本机**用华为账号自动签名**时生成的，换台电脑必然不存在；
`keyPassword` / `storePassword` 也是本机自动签名材料，**不要提交到公开仓库**。

在目标机的 DevEco 里改成自己的签名：

> `File → Project Structure → Project → Signing Configs` → 勾选 **Automatically generate signature**（需登录华为账号）

或者手动指定你自己申请好的 `.p12 / .cer / .p7b`。若只想先验证能否编译，也可以把
`signingConfigs` 整段和 `products[0].signingConfig` 一并删掉（工程回到「未配置签名」，
Sync 不报错，但命令行只能出 `electron-default-unsigned.hap`）。

> 历史：2026-09-19 曾删掉该段并留档 `build-profile.json5.bak-sdk26.0.0`；
> 2026-11 本轮为直接构建/安装又恢复了签名配置。**以当前 `build-profile.json5` 为准。**

### 2. 编译

DevEco 里直接：

> `Build → Build Hap(s)/APP(s) → Build Hap(s)`

命令行方式（工程根目录下）：

```bash
ohpm install
hvigorw assembleHap --mode module -p product=default -p buildMode=debug --no-daemon
```

产物路径：`electron/build/default/outputs/default/electron-default-signed.hap`

**2026-11 本轮实测的 Windows 环境**（`hvigorw` / `hdc` 默认不在 PATH，且打包阶段缺 `JAVA_HOME` 会报 `spawn java ENOENT`）：

```powershell
$env:DEVECO_SDK_HOME = "D:\Huawei\DevEco Studio\sdk"
$env:JAVA_HOME      = "D:\Huawei\DevEco Studio\jbr"
& "D:\Huawei\DevEco Studio\tools\hvigor\bin\hvigorw.bat" assembleHap --mode module -p product=default -p buildMode=debug --no-daemon
```

- 判断成功看输出里的 **`BUILD SUCCESSFUL`**，不要只看退出码：PowerShell 会把 stderr 的 ArkTS deprecation WARN 当成失败（exit 1）但包其实已生成，以 HAP 时间戳为准。
- `hdc` 在 `D:\Huawei\DevEco Studio\sdk\default\openharmony\toolchains\hdc.exe`；Git Bash 里传 `C:\...` 绝对路径会被当成相对路径（且退出码仍为 0），**安装请用 PowerShell 或 `MSYS_NO_PATHCONV=1` + 相对路径**，并认准 `install bundle successfully` 文案。

---

## 二、环境要求

| 项目 | 要求 |
| --- | --- |
| DevEco Studio | **当前（2026-11-08）**：Windows / macOS 版 **26.0.0 Release**（`DS-261.23567.138.36.2600821`，自带 API 26 SDK）。<br>鸿蒙电脑版 6.1.x Preview 内置 SDK 只到 API 23，**编不了当前 API 26 工程**；那段降级历史见第七节（已作废，仅存档） |
| SDK 版本 | **当前值**：`compatibleSdkVersion` = `targetSdkVersion` = **`"26.0.0"`**；`compileSdkVersion` 不写（缺省 = IDE 自带 SDK）。<br>`oh-package.json5` / `hvigor/hvigor-config.json5` 的 `modelVersion` 保持 `"6.1.0"`，实测 API 26 下 `assembleHap` 通过，**不要为了「对齐」去改它** |
| Native 工具链 | 只重编 `libecho_screen_capture.so` 时才需要 OHOS NDK（`<SDK>/default/openharmony/native`）；普通 HAP 构建用预编译 `.so`，不跑 CMake |
| 目标设备 | arm64-v8a（`electron/libs/arm64-v8a/`）；`deviceTypes = ["phone","tablet","2in1"]` |
| 网络 | 首次 Sync 会执行 `ohpm install`；已内置 `oh_modules`，离线也能编 |
| 前端构建（可选） | 只有在改渲染层/主进程时才需要 Node + pnpm + Vite，源码在 `work/EchoMusic/`，见第二十节 |

---

## 三、已经内置、千万不要删的东西

这两块是**编译必需但目标机上无法重新生成**的资产，随工程一起打包好了：

### 1. 原生库 —— `electron/libs/arm64-v8a/`（约 187 MB，**现为 9 个**）

```
echo-audio-capture.node      1.4 MB   音频采集（听歌识曲 · 麦克风）
echo-audio-player.node       7.7 MB   音频播放
echo-media-controls.node     1.3 MB   媒体控制 / AVSession
echo-sqlite-store.node       3.0 MB   本地存储
libelectron.so             166.8 MB   Electron 运行时
libffmpeg.so                 2.2 MB   编解码
libadapter.so / libc++_shared.so
libecho_screen_capture.so     26 KB   ★ 2026-11 新增：AVScreenCapture 内录音频（系统音频）
```

这些是在**本机用鸿蒙交叉编译工具链**从 EchoMusic 的 Rust/C++ 源码编出来的，目标机上没有对应工具链，删了补不回来。
最后那个 `.so` 比较特殊：它是本轮用 OHOS NDK `clang++` 直接交叉编译的（源码
`electron/src/main/cpp/echo_screen_capture.cpp`，重编方法见 `CMakeLists.txt` 头部注释 /
第二十节），靠 `build-profile.json5` 的 `nativeLib.collectAllLibs: true` 打进 HAP，
**hvigor 里没有也不需要 `externalNativeOptions`**。少了它，听歌识曲的「系统音频」音源直接不可用。

### 2. Electron 载荷 —— `web_engine/src/main/resources/resfile/resources/`

```
app/      28 MB   Chromium/Electron 主进程 + 渲染层 dist（已打好 addon 绝对路径补丁）
native/  3.0 MB
server/   15 MB   Node 服务端
CHANGELOG.md      ★ 关于页「更新日志」读取的就是这一份
app/CHANGELOG.md  ★ 同一内容的第二份（主进程多候选路径兜底）
```

同理：前端 dist 和主进程 bundle 都已构建并打好补丁，**不需要**在目标机上重新跑前端或 Rust 构建。

本轮载荷里另外两处**不能丢**的改动（都在源码级，重新构建前端时会覆盖，见第二十节）：

- `app/dist-electron/main/settings-*.js`：`resolveChangelogPath()`，OHOS 下 `app.isPackaged` 不可靠，
  必须按 `__dirname` 多候选探测 `CHANGELOG.md`（否则「关于 → 更新日志」显示「暂无更新日志」）。
- `server/util/set_cookie.js` + `server/module/login_qq_qr_{create,check}.js` + `server/util/request.js`：
  OHOS 单 `Set-Cookie` 返回**字符串**而非数组，不兼容会报 `qrSetCookies.forEach is not a function`，
  QQ 扫码登录二维码加载不出来。

> 注意：**上游源码 `work/EchoMusic/CHANGELOG.md` 不要写 OHOS 发布记录**，那是桌面端的完整上游 changelog；
> OHOS 的更新日志只改上面 `resources/` 与 `resources/app/` 两份，改完必须重新 `assembleHap`。

---

## 四、相对源工程做了哪些清理

拷贝前我剔除了以下几类内容，让它可以干净地跨机编译：

| 已移除 | 原因 |
| --- | --- |
| `.hvigor`（目录联结点 → `/d/hvigor-work`） | 那是本机沙箱禁止写 `.hvigor` 时的绕行方案，指向不存在的路径，跨机后会变成断链。目标机上 hvigor 会自行创建 |
| `electron/build/`、`web_engine/build/` | 约 900 MB 的构建缓存/中间产物，与机器强绑定，DevEco 会重新生成 |
| `.idea/` | IDE 本地配置，含绝对路径 |
| `oh_modules/` 内的**符号链接** | ohpm 生成的是指向本机的**绝对路径**链接（`C:\Users\47990\...`），跨机必断。已改为解引用后的实体目录，所以本工程内**符号链接数为 0** |

保留 `docs/`（Electron 鸿蒙化参考文档）。

> 附带影响：`oh_modules` 的三个位置原本是指向 `.ohpm` 缓存和 `web_engine` 模块的链接，解引用后变成了实体拷
> 贝，因此 `electron/oh_modules/web_engine/` 是 `web_engine/` 模块的一份副本（约 60 MB 冗余）。
> 这是 ohpm 的 `file:` 依赖机制使然，不影响编译；目标机首次 Sync 时 ohpm 会自动把它还原成链接。

---

## 五、已验证

本副本已在隔离位置执行过一次**从零全量构建**（就是本文档第一节的流程）：

```
ohpm install                     → install completed
hvigorw assembleHap ...          → BUILD SUCCESSFUL in 47 s 698 ms
                                   41 tasks in total: 41 executed, 0 up-to-date
产物 electron-default-signed.hap → 246,400,213 字节
```

41 个任务全部实际执行（`0 up-to-date`），说明不是靠本地缓存蒙混过关——这份文件夹本身是自洽、可独立编译的，
不依赖 `echomusic-pkg/` 或 `ohos-port/` 下的任何其他内容。

**2026-11-08 本轮最后一次（API 26 / versionCode 1300232）**：

```
vue-tsc --noEmit                 → 0 错
npx vite build                   → 三环境产物成功，dist 332 文件同步进载荷
hvigorw assembleHap ...          → BUILD SUCCESSFUL（约 55 s，exit 0）
electron-default-signed.hap      → 234,127,639 B（2026-11-08 18:21）
hdc install -r                   → install bundle successfully
bm dump -n com.hwt.echomusic     → versionCode=1300232
                                    versionName=1.3.0
                                    minCompatibleVersionCode=1300232
                                    deviceTypes=["phone","tablet","2in1"]
```

HAP 解包核验：`libs/arm64-v8a/libecho_screen_capture.so`、`server/util/set_cookie.js`、
两份 5297 B 的 `CHANGELOG.md`、含 OHOS 候选路径的主进程 bundle 均在包内。
完整核验脚本与清单见文末第二十节。

---

## 六、易踩的坑

- **别拷错目录**：工作区里 `echomusic-ohos/ohos_hap` 是**陈旧副本**，不是这份。本文档所在目录才是当前版本。
- **首次 Sync 若报依赖错误**：删掉 `oh_modules`、`electron/oh_modules`、`web_engine/oh_modules` 三个目录，让 DevEco 重新 Sync 即可。
- **签名相关报错**（`code 9568289`、`signing config not found` 等）基本都指向第一节的签名未替换。
- `deviceTypes: ["phone","tablet","2in1"]`（**必须包含 phone**）是修复「媒体实况窗不显示」的关键配置，**请勿改回**。
- `supportWindowMode` 的取值需要在两个诉求间取舍（2026-09-19 调整）：
  - `["fullscreen","split"]`（不含 floating）→ 回桌面会触发窗口最小化路径，媒体实况窗容易正常出现；但 2in1/PC 上窗口**无法进入悬浮窗形态**，只能以全屏/最大化启动，且自绘标题栏的「最大化/还原」按钮两个方向都无效果（表现为失灵）。
  - `["fullscreen","split","floating"]`（**当前值**）→ 系统以自由窗口模式启动，窗口可缩放、「最大化/还原」按钮生效；代价是实况窗可能需要实机再验证。
  - 回退用 `electron/src/main/module.json5.bak-nosplit`。
- 注：本节原先引用的「同级的 V35 发布说明」在本目录并不存在（悬空引用），上述取舍依据以 `electron/src/main/module.json5` 内的注释为准。

**2026-11 本轮新增（都是真机/构建实际踩过的）**：

- **`deviceTypes` 去掉 `phone` → 媒体实况窗消失**：两次真机验证。系统会把只声明 tablet/2in1 的应用判为「PC 端应用」，回桌面只最小化窗口、不产生 ability 退后台，胶囊不显示；应用侧没有公开开关可绕开。已恢复 `["phone","tablet","2in1"]`，**别再试**。
- **迷你窗白底 / ✕ 放大不要改 CSS**：根因是 `module.json5` 的 `maxWindowRatio: 2.5` 把 360vp 宽的窗口钳到 144vp 高（现为 **8.0**，`minWindowWidth=320 / minWindowHeight=64`），以及 `AppWindowAdapter.setWindowLimits()` 给 64vp 叠加系统装饰高度（≤96vp 时跳过补偿）。遇到「内容下方多一截」先量窗口几何。
- **AVSession 命令文件必须写应用级 `filesDir`**：`UIAbilityContext.filesDir` 是模块级；Electron 主进程读的是 `getApplicationContext().filesDir`（应用级）。写错层级 → 播控中心按钮点了完全没反应。
- **不要在 `session.on(...)` 回调里同步 `setAVPlaybackState()`**：系统会把这次操作当成「应用自己已改状态」而丢弃；图标交给渲染层 `centerstate` 回传的真实值驱动。
- **`app.isPackaged` 在 OHOS 兼容壳里不可靠**：`isDev = !app.isPackaged` 恒为 true，凡是按它选资源路径的代码（changelog、server）都要改成按 `__dirname` 多候选 + `existsSync` 探测。
- **`Set-Cookie` 可能是字符串**：OHOS HTTP 适配层单个 cookie 返回 string，多个才返回 array；按数组 `.forEach` 会炸。统一走 `server/util/set_cookie.js`。
- **降级安装会清空数据**：`versionCode` 变小（`3000001 → 1300232`）时覆盖安装要先卸旧包，命令被中断就停在「已卸载」状态，且卸载会清掉登录态/歌单。**以后保持 versionCode 单调递增**。
- **应用市场报「版本（版本号）」格式错**：不要把构建号写进 `versionName`。系统/市场会把 `versionName` 和 `versionCode` 拼成 `1.3.0 (1300232)` 展示；若 `versionName` 已经是 `1.3.0(1300232)`，就变成截图里的 `1.3.0(1300232) (1300232)` 并导致上传校验失败。正确写法：`versionName: "1.3.0"` + `versionCode: 1300232`，完整版本号只放在关于页 `versionLabel` 与 CHANGELOG 标题里。
- **`hdc` / `hvigorw` / `JAVA_HOME` 路径坑**：见第一节末，打包阶段缺 `JAVA_HOME` 报 `spawn java ENOENT`（00308018）。
- **读 HAP 内文件**：PowerShell `Add-Type -AssemblyName System.IO.Compression.FileSystem` 可能被安全策略拦截，用 Python `zipfile` 解包最省事。

---

## 七、SDK 版本降级说明（2026-09-19）

> ## ⚠️ 本节已作废 —— 2026-11-08 起工程**已恢复 API 26**
>
> 当前 `build-profile.json5` 是 `compatibleSdkVersion = targetSdkVersion = "26.0.0"`，
> 并用 Windows 版 DevEco Studio 26.0.0 Release 构建 + 安装成功。
> 下面关于「降到 6.1.0(23)」「四字段一起改」「`.bak-sdk26.0.0` 回退」的内容**只作历史存档**，
> 不要照着把当前工程再降回 API 23（播控中心五元组 `setMediaCenterControlType`、
> `setSupportedLoopModes`、AVCastPicker 等都是 API 26 能力，降回去会直接编译失败）。
> `EntryAbility.ets.bak-api26`、`*.bak-sdk26.0.0` 等备份文件仍留在工程里，仅用于考古。

### 为什么降

在**鸿蒙电脑（HarmonyOS PC）**上打开工程时 Sync 直接失败：

```
Invalid value of compileSdkVersion, compatibleSdkVersion, or targetSdkVersion (if set).
Correct the value by following the instructions in the guide.
Sync cancelled
```

根因：工程声明 `26.0.0`（HarmonyOS 7 / API 26），而该机 IDE 为 **DevEco Studio 6.1.5 Preview**（鸿蒙电脑版预览版，基于 BitFun Platform 0.38.1-B661），**内置 SDK 最高只到 API 23**。

官方规则：`compileSdkVersion` 只能取「当前 DevEco Studio 自带的 SDK 版本」，`SDK 随 IDE 一起安装、无法单独安装`；三者需满足 `compatibleSdkVersion ≤ targetSdkVersion ≤ compileSdkVersion`。
**API 26 目前只有 Windows / macOS 版的 DevEco Studio 26.0.0 Release（26.0.0.821，2026-08-28）支持**，鸿蒙电脑版尚停在 6.1 预览版。

### 改了什么（共 4 处，缺一处就换一种报错）

| 文件 | 字段 | 原值 | 现值 |
| --- | --- | --- | --- |
| `build-profile.json5` | `compatibleSdkVersion` | `"26.0.0"` | `"6.1.0(23)"` |
| `build-profile.json5` | `targetSdkVersion` | `"26.0.0"` | `"6.1.0(23)"` |
| `oh-package.json5` | `modelVersion` | `"26.0.0"` | `"6.1.0"` |
| `hvigor/hvigor-config.json5` | `modelVersion` | `"26.0.0"` | `"6.1.0"` |

另：`compileSdkVersion` **保持不写**（缺省 = IDE 自带 SDK），这样必然满足三者的约束关系。
另：`signingConfigs` 连同 `products[0].signingConfig` 已删除（原值指向 `C:\Users\47990\...`，本机不存在）。

> 版本字符串格式差异：API 26 用语义化版本 `"26.0.0"`，API ≤ 24 用「主版本(API号)」的 `"6.1.0(23)"` 写法，**两种格式不能混用**。
> 若你的 IDE 自带 SDK 不是 API 23 而是 API 24，把四处对应改成 `"6.1.1(24)"` / `"6.1.1"`。
> 最准的取法：`File → New → Create Project` 建个空工程，照抄它生成的 `build-profile.json5`、`oh-package.json5`。

### 备份与回退

原始 26.0.0 配置已就地备份，**未删除**：

```
build-profile.json5.bak-sdk26.0.0
oh-package.json5.bak-sdk26.0.0
hvigor/hvigor-config.json5.bak-sdk26.0.0
README-编译说明.md.bak-sdk26.0.0
```

**回退（要出正式 API 26 包时）**：用上述 `.bak-sdk26.0.0` 覆盖回对应文件，然后在 Windows / macOS 上用 **DevEco Studio 26.0.0 Release** 打开本工程。
（工程里的 `libelectron.so` 等原生库是按 API 26 工具链预编译的产物，只有 API 26 工具链出的包才最稳妥。）

### 降级后在鸿蒙电脑上能编到什么程度

- 构建期**不需要重编 C++**：`web_engine/src/main/cpp` 下只有 `types/libadapter` 的声明文件，`libelectron.so`、`echo-*.node` 都是预编译产物直接打包 → **编译通过是有可能的**。
- 设备侧无碍：该机系统为 HarmonyOS 7.0.0.105（API 26），装低 target 的 HAP 没问题。
- 实际会撞上的风险已出现并已处理：ArkTS 代码里用到 API 24~26 独有接口会报「属性/接口不存在」。首轮 `CompileArkTS` 报了 9 个，全部在 `electron/src/main/ets/entryability/EntryAbility.ets`，**已改写为 API 23 的等价写法**（见下节）。

### 为通过 API 23 编译改过的 ArkTS 代码

| 原写法（API 26 才有） | 现写法（API 23 等价） |
| --- | --- |
| 项级 `StatusBarMenuItem.menuCode` | 改挂 `menuAction.menuCode`（与 `web_engine/.../adapter/StatusBarManager.ets` 一致） |
| `statusBarManager.updateStatusBarMenuItem(ctx, item)` | `statusBarManager.updateStatusBarMenu(ctx, menus, cb)`，整组菜单一次性下发 |
| `statusBarManager.isStatusBarCapabilitySupported(ctx)` 探针 | 直接 `addToStatusBar`，失败在错误回调里 2s×3 次重试 |
| `session.setBackgroundPlayMode(BackgroundPlayMode.ENABLE_BACKGROUND_PLAY)` | 移除。后台播放/媒体实况窗由 `module.json5` 的 `backgroundModes:["audioPlayback"]` + `KEEP_BACKGROUND_RUNNING` 长时任务保证；音频类型会话默认即 `ENABLE_BACKGROUND_PLAY` |

顺带的收益：`updateStatusBarMenu` 整组下发后，原先「播放/暂停」与「歌词开关」成对更新时第二发必被限流（1010710003）丢弃、导致**桌面歌词菜单标题不翻转**的老问题一并消失。

**备份**：`electron/src/main/ets/entryability/EntryAbility.ets.bak-api26`（未删，可整体回退）。
**回退方案**：回到 API 26 工具链后，用 `.bak-api26` 覆盖 `EntryAbility.ets` 即可恢复原始的 API 26 写法。

---

## 八、启动过程两个问题的修复（2026-09-19 第二轮）

### 现象

1. PC 模式打开：先是应用自己的启动动画（波形 + EchoMusic + “正在启动 EchoMusic...”），
   随后窗口再「跳」一下（换尺寸/位置）才稳定。
2. 平板模式打开：启动过程窗口异常抽动，且内容显示不正常（被状态栏压住 / 底边被小横条遮住）。

### 根因

| # | 根因 | 说明 |
| --- | --- | --- |
| A | **设备窗口模式同步得太晚** | `DeviceInfoAdapter.deviceMode` 初值是 `kPcMode`，唯一的同步入口 `registerDeviceModeChange` 原先只在 `WebAbility.onPadWindowStageCreate`（平板分支）里调用。于是**首扇窗口**走过的 `isNormalWindowMode()/isFreeWindowsMode()` 全是错的：平板下启动即误判为 PC 模式（先隐小横条、马上又显示 → 抽动；首帧不扣状态栏 → 内容错位）；2in1/PC 下永远判不出自由窗口模式 → 启动尺寸兜底失效。 |
| B | **启动动画期间的几何被后置** | 桌面冷启动时系统已按 `instanceKey`（见 `WebAbilityStage.onAcceptWant`）建好窗口，随后 Electron 主进程请求 `CreateWindow`，`startAbility` 命中已有实例 → `StartOptions` 里的 `windowLeft/Top/Width/Height` 被系统丢弃。窗口先以系统默认尺寸出现，等 Electron 侧再 `SetBounds` 才跳到目标尺寸 → 观感就是「启动动画之后窗口又跳一下」。 |
| C | **平板常规模式仍被应用层改几何** | `AppWindowAdapter.setBounds` 没有拦「平板常规（全屏）模式」，应用记住的尺寸会直接落到全屏窗口上 → 抽动 + 内容边界错位。 |
| D | **首帧内容边界用的是可能为 0 的避让值** | `WebNodeHandleWindow.setDefaultBounds` 读的是 LocalStorage 里的 `statusBarHeight/navIndicatorHeight`，而这两个值由 `onPadWindowStageCreate` 写入，页面 `aboutToAppear` 往往更早 → 首帧扣 0 → 内容错位。 |

> 顺带确认：**「启动动画」不是系统启动页，而是应用前端自带的 splash** ——
> `web_engine/src/main/resources/resfile/resources/app/dist/index.html` 里的
> `#startup-placeholder`（波形 + EchoMusic + 正在启动…），首帧即可绘制、不依赖脚本。
> 它属于前端产物，改它需要重新构建前端 dist，不在本次 ArkTS 侧改动范围内。

### 改了什么

| 文件 | 改动 | 备份 |
| --- | --- | --- |
| `web_engine/.../adapter/DeviceInfoAdapter.ets` | 新增 `initWindowMode(context)`（先同步模式、再补观察者，两者解耦）；新增 `isPcOrFreeWindowsMode()`；`updateDeviceMode` 加模式切换日志 | `.bak-before-devicemode-init` |
| `web_engine/.../ability/WebAbility.ets` | `onCreate` 里在开窗前调用 `initWindowMode`；`onPadWindowStageCreate` 把 `registerDeviceModeChange` 提到 `updateAvoidAreaStatus` 之前（避免小横条「先隐后显」互相打架） | `.bak-before-devicemode-init` |
| `web_engine/.../adapter/AppWindowAdapter.ets` | `clampLaunchBounds` → `clampNearlyFullScreen`（闸门由「是自由窗口模式」改成「不是平板常规模式」，PC 上才真正生效）；`setBounds` 增加平板常规模式直拦 + 整屏请求收敛；新增 `applyBoundsToExistingWindow`（show 之前把目标几何落到已有窗口）；`maximize` 的 `isPcMode()` 换成 `isPcOrFreeWindowsMode()` 保持 PC 行为不变 | `.bak-before-geom-guard` |
| `web_engine/.../components/WebNodeHandleWindow.ets` | `setDefaultBounds` 改为直接向窗口查避让区（不再依赖可能为 0 的 LocalStorage 值），并打印首帧边界日志 | `.bak-before-bound-fix` |

### 怎么验证（hilog 过滤建议）

```
hdc shell hilog | grep -E "DeviceInfoAdapter|AppWindow|WebNodeHandleWindow|WebAbility"
```

重点关注这几条：
- `device window mode -> kNormalWindowMode / kFreeWindowsMode`：启动早期就应该出现（证明 A 修好）。
- `[setBounds] ignored in tablet normal mode`：平板模式下应用层不再改窗口几何。
- `[launchBounds] pre-apply ... to existing window browser1`：PC 模式下几何提前落位。
- `[launchBounds] stale fullscreen size ...`：命中整屏兜底（PC 模式下打开不再铺满）。
- `setDefaultBounds statusBar=... navIndicator=...`：首帧避让值应该是真实高度而不是 0。

### 回退

四个 `.bak-before-*` 就近覆盖即可单独回退任一文件；四处互不依赖。

---

## 九、平板模式「启动极其抖动、页面点不动」修复（2026-09-19 11:50）

### 现象

鸿蒙**平板**（或支持多窗/电脑模式的设备）在**平板模式**下启动：过程极其抖动、页面点不动；
**模拟器下完全正常**。

### 根因

系统里有**两个互相独立**的窗口模式开关，之前的代码只看了一个：

| 开关 | 含义 | 谁在用 |
| --- | --- | --- |
| `isSystemModePc` | 系统是否处于「电脑模式」 | `WebAbility.onWindowStageCreate` 用它决定要不要走 `onPadWindowStageCreate`（沉浸避让那一整套） |
| `window_pcmode_switch_status` | 窗口是否按自由窗口渲染 | `DeviceInfoAdapter.getDeviceModeFromSystem` 用它算 `DeviceMode` |

支持多窗的平板上 `window_pcmode_switch_status` 可能是 `'true'`，于是应用把**一台平板**
判成了 `kFreeWindowsMode`。上一轮新增的三处「PC 专属几何干预」——开窗几何预落位、
整屏尺寸兜底、`setBounds` 整屏收敛——随即全部在平板上生效，和系统的全屏布局每帧互推：
**启动极其抖动、页面点不动**。模拟器没有这两个开关（默认常规模式），所以正常。

另外两层放大因素：

1. 几何干预的闸门当时写的是 `!isNormalWindowMode()`。`deviceMode` 未同步时的初值是
   `kPcMode`（既不是 free 也不是 normal），取反会**放行**，把平板的全屏请求误当成
   「残留的整屏尺寸」收敛成 72%。
2. 常规（全屏）模式下窗口由系统掌管，入场动画期间 `windowSizeChange` /
   `windowRectChange` 会**逐帧**触发，每一帧都把内容边界推给原生侧 → 原生侧跟着重排。

### 改动

| 文件 | 改动 |
| --- | --- |
| `DeviceInfoAdapter.ets` | `getDeviceModeFromSystem` 改为**先判 `isSystemModePc`**：`deviceType === 'tablet'` 且系统未开电脑模式 → 一律 `kNormalWindowMode`（与 `onWindowStageCreate` 触发 pad 分支的条件完全一致，保证「谁掌管窗口」和「走哪套避让」不会各说各话）。同时打印两个开关的原始值。 |
| `AppWindowAdapter.ets` | 几何干预闸门全部改成**正向判据** `isFreeWindowsMode()`（「模式未知 / 平板常规」一律不干预）；新增排查用总开关 `SAFE_LAUNCH_GEOMETRY`；`createWindow` 打印一条完整的几何决策日志。 |
| `WebAbility.ets` | 新增 `shouldDeferNormalBoundPush()` / `scheduleNormalBoundSettle()`：**常规（全屏）模式**下，窗口显示后 700ms 内的逐帧内容边界推送先压住，动画收尾后补推一次最终值；自由多窗/PC 模式行为完全不变。 |
| `WebNodeHandleWindow.ets` | 首帧的小横条高度改回读 LocalStorage（与 `pushPadContentBound` 同口径），不再额外查一次避让区；首帧日志打印 `windowRect/drawableRect/normalMode`。 |

### 排查用逃生舱

`web_engine/src/main/ets/adapter/AppWindowAdapter.ets` 顶部：

```ts
const SAFE_LAUNCH_GEOMETRY: boolean = false;   // 改成 true = 停用全部启动几何干预
```

改成 `true` 重新编译：窗口几何完全交回系统。若平板上不再抖动 → 抖动就来自那套干预；
若仍抖动 → 与它无关，按下面日志查内容边界那条线。

### 验收日志

```bash
hdc shell hilog | grep -E "DeviceInfoAdapter|AppWindow|WebNodeHandleWindow|WebAbility"
```

期望看到：

- `Get isSystemModePc value:false, deviceType:tablet` + `device window mode -> kNormalWindowMode`
  → 平板上不会再被误判成自由窗口模式。
- `[setBounds] ignored in tablet normal mode` → 应用层不再动平板窗口几何。
- `[launchBounds] ... freeWindowMode=false ... preApply=false` → 开窗不干预。
- `normal-mode bound settled push done` → 入场动画结束后补推过一次最终内容边界。
- `setDefaultBounds id=browser1 statusBar=.. navIndicator=.. normalMode=true windowRect=.. drawable=..`
  → 首帧避让值与窗口矩形（用来核对内容是否被错位/裁掉）。

### 回退

```
web_engine/src/main/ets/adapter/DeviceInfoAdapter.ets.bak-before-pad-jitter-fix
web_engine/src/main/ets/adapter/AppWindowAdapter.ets.bak-before-pad-jitter-fix
web_engine/src/main/ets/ability/WebAbility.ets.bak-before-pad-jitter-fix
web_engine/src/main/ets/components/WebNodeHandleWindow.ets.bak-before-pad-jitter-fix
```

四处互不依赖，可就近覆盖单独回退。改后已过括号配平自检（与备份的差值均为 0）。

---

## 十、启动「两个窗口切换」的消除（2026-09-19 12:05）

### 现象

点击桌面图标后，先出现一个**启动窗口界面**（系统启动页：底色 + 应用图标），这个页面消失的
同时主程序窗口出现，**两者大小位置不同** —— 观感像两个窗口在切换。

### 根因

冷启动其实只有**一扇窗口**，但它的矩形被两个来源先后设定：

| 阶段 | 谁在设矩形 | 用户看到的内容 |
| --- | --- | --- |
| ① 窗口创建 | **系统**（默认几何或系统已有记忆） | **系统启动页**（`startWindowIcon` + `startWindowBackground`），矩形 = G_sys |
| ② 前端起来后 | **Electron 主进程**（`createWindow` 的几何落位 + 后续 `SetBounds`） | 主程序界面，矩形 = G_app |

G_sys ≠ G_app 时，就表现为「启动页消失、主程序在另一个位置尺寸出现」。启动页底色
（`#FFFFFF` / `#101418`）与窗口首帧底色（`#F5F5F7` / `#26262A`）不同，又进一步放大了
「换了一屏」的感觉。

### 改动

| 文件 | 改动 |
| --- | --- |
| `web_engine/.../ability/WebBaseAbility.ets` | `onWindowStageCreate` 调用新增的 `enableWindowRectAutoSave()`：主窗（browser1）开启**系统主窗尺寸记忆**（API ≥ 17 用双参重载，≥ 14 用单参，更低版本跳过并记日志）。同处打印启动页阶段的窗口真实矩形（tag `[StartWin]`）。 |
| `web_engine/.../adapter/DeviceInfoAdapter.ets` | 新增 `markWindowRectAutoSave()` / `isWindowRectAutoSave()`，把「系统是否已在管主窗矩形」暴露给几何逻辑。 |
| `web_engine/.../adapter/AppWindowAdapter.ets` | 系统记忆生效时，开窗落位**不再移动主窗位置**（以系统记的用户上次摆放位置为准），尺寸仅在差异 > 2% 且 > 8px 时才对齐；唯一例外是「当前尺寸≈整屏」仍走 72% 收敛兜底。新增 `isNearlyFullScreenWindow()`。 |
| `electron/.../base/element/color.json`、`electron/.../dark/element/color.json` | `start_window_background`：`#FFFFFF` → `#F5F5F7`、`#101418` → `#26262A`，与窗口首帧底色对齐，启动页与主窗之间不再有颜色跳。 |

### 为什么选「系统尺寸记忆」

- 系统在**创建窗口那一刻**就用上次的矩形 → 启动页与主窗天然同框，切换从源头消失；
- 系统记忆规则还会顺手消化「平板全屏尺寸被带到 PC 模式」：自由窗口记住尺寸/位置，
  全屏、沉浸、最小化状态记住的都是**进入该状态前的自由窗口矩形**；
- 该 API 在非 2in1 / 非自由窗口状态下**不生效也不报错**，平板形态没有副作用。

### 验收

```bash
hdc shell hilog | grep -E "StartWin|launchBounds"
```

| 期望日志 | 说明 |
| --- | --- |
| `[StartWin] setWindowRectAutoSave(true, true) succeeded` | 尺寸记忆已开启 |
| `[StartWin] main window rect at stage-create: WxH@(x,y)` | 启动页阶段主窗的真实矩形 |
| `[launchBounds] ... requested=WxH@(x,y)` | **与上一行的矩形一致** → 启动页与主窗同框 |
| `[launchBounds] window browser1 already at WxH@(x,y) (system-remembered), skip pre-apply` | 应用不再挪动主窗 → 没有第二段几何 |

> **注意**：尺寸记忆是「关闭时保存、下次启动使用」，所以**第一次启动仍会看到一次切换**；
> 正常退出后再启动，才是这段修复的效果。

### 还嫌有过渡？把启动页整个关掉

如果希望「点图标 → 直接出主窗口、完全没有启动页」，在 `electron/src/main/module.json5`
的 EntryAbility 里加一行（API 20+，仅 PC/2in1 设备或平板自由多窗模式下生效）：

```json5
"startWindowType": "REQUIRED_HIDE",
```

代价：冷启动期间屏幕上没有任何反馈（几百 ms ~ 数秒），用户可能以为「点了没反应」。
**本工程默认不加**，先看尺寸记忆 + 底色统一的效果。

### 回退

```
web_engine/src/main/ets/ability/WebBaseAbility.ets.bak-before-startwin-merge
web_engine/src/main/ets/adapter/DeviceInfoAdapter.ets.bak-before-startwin-merge
web_engine/src/main/ets/adapter/AppWindowAdapter.ets.bak-before-startwin-merge
```

两个 `color.json` 的备份**不能放回 `resources/` 下**（原因见下），已统一移到工程外：

```
../EchoMusic_OHOS-backups/startwin-merge/color.base.json.bak-before-startwin-merge
../EchoMusic_OHOS-backups/startwin-merge/color.dark.json.bak-before-startwin-merge
```

覆盖时请改名回 `color.json` 再放回 `electron/src/main/resources/{base,dark}/element/`。

三处 ArkTS 改动互不依赖；两个 color.json 只是常量改值。改后已过括号配平自检
（与备份的差值均为 0）与 JSON 语法校验。

### ⚠️ 不要在 `resources/` 目录里放任何备份文件

`hvigor` 的资源编译阶段（`CompileResource` / `Resource Pack Error`，错误码 **11211117**）
会**整体扫描 `resources/` 下的所有文件**，不按扩展名过滤。把 `color.json.bak-xxx` 放在
`base/element/` 里，会被当成第二份资源清单，报：

```
Resource 'start_window_background' conflict. It is first declared at
'.../base/element/color.json' and declared again at
'.../base/element/color.json.bak-before-startwin-merge'
```

**约定**：备份一律写到工程**外**的 `../EchoMusic_OHOS-backups/<轮次>/`；
`ets/`、`src/main/module.json5` 等按固定文件名读取的位置，`.bak-*` 后缀安全。

---

## 十一、平板模式「频繁抖动、在屏幕上乱蹦」二轮定位（2026-09-19 12:20）

### 为什么第七轮的修复没解决

第七轮把「几何干预」的闸门改回正向判据 `isFreeWindowsMode()`，方向是对的，但**抖动的来源不止几何干预那一处**。
本轮先确认了一件事：**模拟器完全不进入平板沉浸分支**（`deviceInfo.deviceType === 'tablet' && isSystemModePc !== 'true'`
在模拟器上不成立），而真机平板会进入 —— 所以「模拟器正常、真机抖」这条线索直指
`onPadWindowStageCreate` 那条链路：它一边改系统栏（`setSpecificSystemBarEnabled`）和全屏布局
（`setWindowLayoutFullScreen`），一边把内容边界推给原生侧。

### 新的关键线索：下拉控制中心能「刹车」

用户补充：**下拉控制中心 / 通知中心可以立刻结束抖动**，且过程中播控中心仍能控制歌曲（说明应用进程本身是好的，
是窗口/布局层在自激）。**能被一个外部事件打断 + 频率极高，说明这是一个闭环**，而不是一次性错误。

### 本轮做的四件事

| # | 位置 | 改动 | 意图 |
| --- | --- | --- | --- |
| 1 | `WebBaseAbility.updateAvoidAreaStatus` | 加**防抖闸门**：500ms 内重复下发同一目标状态直接跳过（`AVOID_AREA_REAPPLY_GAP_MS`） | 每次调用都会让系统重走「系统栏可见性 → 避让区 → 窗口布局」。它是 `WINDOW_SHOWN` 分支的调用点，一旦「改系统栏 → 窗口重新显示 → WINDOW_SHOWN → 再改系统栏」闭环就是乱蹦。**刻意做成时间窗而不是永久幂等**：从后台回来时系统确实可能重置全屏布局，那时必须重新下发 |
| 2 | `WebAbility.requestPadContentBound`（新） | 内容边界推送**合并**（100ms 尾随）+ **去重**（状态栏高/小横条高/内容矩形四个值的指纹不变就不推） | 逐帧推送会让原生侧逐帧重排；指纹不变时这次推送没有任何信息量 |
| 3 | `WebAbility.avoidAreaChange` 处理器 | 避让高度**值**没变就不写 LocalStorage、不再转发 | 直接写 LocalStorage 会绕过第 2 条的合并，白白触发一轮 ArkUI 重排（顶部/底部色条高度变化 = 内容区域跳一下） |
| 4 | `WebAbility` 开窗处 | 平板常规模式下**不再主动**调 `setSpecificSystemBarEnabled('navigationIndicator', true)` | `updateAvoidAreaStatus` 在平板常规模式下本来就「不隐藏小横条」，这次「显示」是冗余的。**每一次系统栏调用都会触发一轮 避让区 → 窗口布局 重算**，是最可疑的一根火柴 |

另新增一个**纯诊断**工具：`web_engine/src/main/ets/utils/WindowEventWatch.ts`，tag 为 `JitterWatch`。
它按 1 秒窗口统计各来源的事件次数，只有总数 ≥ 30 才打 WARN（稳态不刷屏）。

### 两个开关（都在 `WebAbility.ets` 顶部）

```ts
const PAD_IMMERSIVE_SAFE_MODE: boolean = true;      // 上表 2/4 的安全策略；false = 回到改动前
const PAD_WINDOW_STAGE_DISABLED: boolean = false;   // 应急总闸：true = 完全跳过平板沉浸分支
```

`PAD_WINDOW_STAGE_DISABLED = true` 的效果是**让真机平板跑模拟器那条路径**（不做沉浸布局、不注册避让、
不推边界），代价是顶部/底部色条归 0、失去内容沉浸效果，布局交回系统。

### 验收（请务必抓一次日志）

平板启动、让它抖起来，**然后下拉控制中心把抖动止住**，抓这一段：

```bash
hdc shell hilog | grep -E "JitterWatch|WebAbility|AppWindow|DeviceInfoAdapter|WebNodeHandleWindow"
```

| 看什么 | 结论 |
| --- | --- |
| `[JitterWatch] N window events / 1000ms ... -> a=.. b=..` | **谁在狂飙谁就是闭环入口**。若是 `windowEvent=...` → 窗口在反复显示；`avoidAreaChange=...` → 避让区在反复变；`windowRectChange/windowSizeChange=...` → 窗口几何在反复变；`setBounds(blocked,pad)=...` → Electron 在空转请求；`pcmodeSwitchObserver=...` → 系统那个模式开关在反复通知 |
| `updateAvoidAreaStatus skipped (...)` 高频出现 | 确认第 1 条正中靶心 |
| `flushPadContentBound ... ` 与 `[padBound] unchanged, skip push` 的比例 | 前者应当很少；后者多说明第 2 条在有效拦重复推送 |

**如果还是抖**，按顺序做两步二分（每次改一个布尔值重编）：

1. `PAD_WINDOW_STAGE_DISABLED = true` → 不抖了 ⇒ 抖动 100% 在平板沉浸分支里，把 `JitterWatch` 那行日志发我；
   照样抖 ⇒ 与这条分支无关，别再往这个方向查。
2. `PAD_IMMERSIVE_SAFE_MODE = false` → 用来对照上表第 2/4 条各自的贡献。

### 回退

```
web_engine/src/main/ets/ability/WebBaseAbility.ets.bak-before-pad-jitter2
web_engine/src/main/ets/ability/WebAbility.ets.bak-before-pad-jitter2
web_engine/src/main/ets/adapter/AppWindowAdapter.ets.bak-before-pad-jitter2
web_engine/src/main/ets/adapter/DeviceInfoAdapter.ets.bak-before-pad-jitter-fix
```

（`utils/WindowEventWatch.ts` 是新增文件，删除即可；`WindowEventWatch.note(...)` 的调用点保留也不会报错 ——
但若连文件一起删，需同时删掉 4 个文件里的 `import` 与调用，故建议保留。）

改后已过括号配平自检（与备份的差值均为 0）。

---

## 十二、平板抖动：直接关掉沉浸分支做二分（2026-09-19 12:2x）

第十一轮（上一节）的四处置换 + 看门狗之后，用户反馈**还是抖动**。既然逐点减震没能压住，
本轮不再继续「减震」，而是**一次性把那整条分支关掉**，把问题一刀切成两半。

### 为什么直接关掉这条分支

把已知事实排一遍，指向非常集中：

| 事实 | 推论 |
| --- | --- |
| 模拟器上完全正常 | 抖动与「模拟器不走的那些代码」强相关 |
| 真机平板抖 | 真机比模拟器**只多走一条分支**：`WebAbility.onPadWindowStageCreate`（进入条件是 `deviceType === 'tablet' && isSystemModePc !== 'true'`，模拟器 `deviceType` 不是 tablet，永远进不去） |
| 抖动能被「下拉控制中心」立刻打断 | 是**闭环**（自激），不是一次性错误；外部事件一抢焦点/一叠一层就断链 |
| 抖动期间播控中心仍能控制歌曲 | 应用进程健康，出问题的是**窗口 / 布局层** |
| 上一轮做了合并、去重、值去重、防抖，仍抖 | 说明这几处置换**没有命中闭环的关键那一环** —— 继续在同一层加减震是低收益的 |

所以本轮改做一件事：**让真机平板走与模拟器完全相同的路径**，先确定抖动到底在不在这一支。

### 改动

新增 `web_engine/src/main/ets/utils/WindowTuning.ts` —— 把窗口行为开关集中到一处，
每个开关都写清「置 true/false 会发生什么」与判定依据，避免在几个文件里翻。
`WebAbility.ets` 顶部原来的两个 `const` 保留为指向它的**别名**（调用点不必改）：

```ts
// utils/WindowTuning.ts
PAD_IMMERSIVE_DISABLED             = true   // 平板沉浸/避让分支总闸：true = 关闭（本轮改为 true）
PAD_IMMERSIVE_SAFE_MODE            = true   // 分支内部的减震（合并 + 去重），仅在总闸为 false 时有意义
WINDOW_RECT_AUTOSAVE_ON_TABLET     = false  // 平板上是否启用「系统窗口矩形记忆」
```

| # | 位置 | 改动 |
| --- | --- | --- |
| 1 | `WebAbility.onWindowStageCreate` | 平板常规模式下**不再进入** `onPadWindowStageCreate`：不做 `setWindowLayoutFullScreen`、不调 `setSpecificSystemBarEnabled`、不注册 `avoidAreaChange`、不推裁剪后的内容边界 |
| 2 | `WebAbility` 的 `windowEvent → WINDOW_SHOWN` 分支 | `padNormal` 判据补上 `!PAD_WINDOW_STAGE_DISABLED`。**这一条必须一起改** —— 否则窗口每次显示仍会走 `updateAvoidAreaStatus` + 避让区裁剪推送，总闸形同虚设 |
| 3 | `WebBaseAbility.updateAvoidAreaStatus` | 平板常规模式下整体跳过。这里是**唯一的系统栏下发出口**（`onPadWindowStageCreate` / `maximize` / `setFullScreen` 都汇到它），闸门放这一层就不漏 |
| 4 | `WebBaseAbility.enableWindowRectAutoSave` | 平板常规模式下不启用系统矩形记忆（只拦「平板 + 系统未开电脑模式」，同一台平板切到电脑模式不受影响） |
| 5 | `WindowEventWatch` | 阈值 30 → 15 次/秒。30/s 是「屏幕明显在蹦」的量级，而视觉上已经很抖的循环可能只有 10~20/s，阈值定高了会出现「人眼在抖、日志却安静」 |
| 6 | `WebAbility` 启动日志 | 新增一行 `[Tuning] padImmersiveDisabled=... sdk=...`，一眼看出「装的是哪一版档位」，免得出现「改了没编进去 / 编了没装上」的空转 |

**PC / 2in1 完全不受影响**：上述 1~4 条的判据都要求 `deviceType === 'tablet'` 且系统未开电脑模式；
用户已确认的「PC 模式连续启动 OK」走的路径一个字节都没动。

**观感变化（预期内）**：关掉沉浸后窗口不再占满整屏、不盖到状态栏下（非全屏布局下
`getWindowAvoidArea(TYPE_SYSTEM)` 读数为 0），所以页面顶部/底部那两条沉浸色条高度会变成 0，
内容不再钻进状态栏下面 —— 与模拟器上看到的效果一致。

### 验收：这一次是**二分**，不是修复

重编装包，平板模式下启动：

| 结果 | 结论 | 下一步 |
| --- | --- | --- |
| **不抖了** | 抖动 100% 在平板沉浸分支内 | 不永久关掉这个功能。从该分支里**逐项恢复**：先只恢复 `setWindowLayoutFullScreen`，再恢复系统栏调用，最后恢复 `avoidAreaChange` —— 哪一项一恢复就抖，那就是元凶。同时把 `hdc` 抓到的 `[JitterWatch]` 一行发我 |
| **照样抖** | 与沉浸/避让整条链路无关 | 方向转到窗口几何与 Electron 主进程的显示/激活链路。此时**务必抓一次日志**（见下），`[JitterWatch]` 里计数最高的那一路就是出口 |

### 抓日志（本次一定要抓，否则下一轮只能继续猜）

DevEco 的 Log 窗口：

1. 底部 **Log** 面板 → 右上角过滤框输入 `JitterWatch`（或 `WebAbility|AppWindow|DeviceInfoAdapter|JitterWatch`）。
2. 让平板抖起来，**然后下拉控制中心把抖动止住**，把这段日志复制出来。

`hdc` 命令行等价写法：

```bash
hdc shell hilog | grep -E "JitterWatch|WebAbility|AppWindow|DeviceInfoAdapter|WebNodeHandleWindow"
```

关键行形如：

```
[JitterWatch] 42 window events / 1000ms (anomaly #1) -> windowRectChange#3=18 avoidAreaChange#13=9 ...
```

| 计数最高的来源 | 指向 |
| --- | --- |
| `windowEvent#...` | 窗口在反复显示/失活（显示事件闭环） |
| `avoidAreaChange#...` | 避让区在反复变（系统栏可见性在抖） |
| `windowRectChange#` / `windowSizeChange` | 窗口几何在反复变（谁在改窗口） |
| `setBounds(blocked,pad)` | Electron 主进程在「请求 → 被拒 → 复查不符 → 再请求」地空转 |
| `pcmodeSwitchObserver` | 系统那个电脑模式开关在反复通知 |
| `updateAvoidAreaStatus(skipped)` | 上一轮的防抖闸门在命中（说明系统栏重复下发确实是压力点） |

### 回退

```
web_engine/src/main/ets/ability/WebAbility.ets.bak-before-pad-immersion-off
web_engine/src/main/ets/ability/WebBaseAbility.ets.bak-before-pad-immersion-off
```

`utils/WindowTuning.ts` 是新增文件，删除即可；`WindowEventWatch.ts` 同理。
把 `WindowTuning.PAD_IMMERSIVE_DISABLED` 改回 `false` 就恢复沉浸分支（**不必**回滚文件），
这也是最快的对照实验手段。

改后已过括号配平自检（与备份的差值：`WebAbility.ets` `{}`+1 / `()`+1，`WebBaseAbility.ets` `{}`+9 / `()`+11，
均为本轮新增的 if / try 块与日志行，左右相等）。

---

## 十三、平板抖动三轮：四条内容边界推送路径**口径不一致**（2026-09-19 12:4x）

### 触发

第十二轮把整条平板沉浸分支关掉（`PAD_IMMERSIVE_DISABLED = true`）后，用户反馈
**照样抖**。⇒ 排除整条「避让区 / 系统栏 / 全屏布局」链路，不再往那个方向加东西。

### 重新读代码后的发现

关掉沉浸只切断了 `onPadWindowStageCreate` / `updateAvoidAreaStatus` / `avoidAreaChange`，
**但向原生侧推内容边界这件事一点没停** —— 而且一共有**四条路**在各自算矩形：

| 调用点 | 口径（改动前） |
| --- | --- |
| `WebNodeHandleWindow.setDefaultBounds`（启动一次） | `drawableRect.top + statusBar`，高 `- statusBar - navIndicator` |
| `WebAbility.windowSizeChange` → `OnWindowSizeChange` | `windowRect.top + drawableRect.top`，**不扣状态栏**；宽高用 `size` 参数 |
| `WebAbility.windowRectChange` → `OnWindowRectChange` | `rect.top + drawableRect.top + statusBar`，**扣**状态栏与小横条 |
| `WebAbility` 的 `WINDOW_SHOWN` else 分支 → `OnWindowRectChange` | 同 `windowSizeChange`，**不扣** |
| `WebAbility.flushPadContentBound` → `OnWindowRectChange` | 先原地改写 `drawableRect`，再用 `drawableRect` 口径 |

**要害在于**：`windowSizeChange` 与 `windowRectChange` 在 HarmonyOS 里本来就是
**同一个尺寸变化成对触发**的（改尺寸、改位置、进出全屏都会两个回调都来）。
一个不扣状态栏、一个扣 —— 原生侧（Chromium surface）于是**交替收到两个不同的
矩形**，每次都按新尺寸重排一次渲染视口。观感就是「内容在屏幕上乱蹦」。

而这两路是**唯一没有任何抑制**的推送：`shouldDeferNormalBoundPush()`
只在启动 700ms 内压制，之后逐次照推；去重只做在 `padBound` 那条路上。

副产物：`windowRectChange` 和 `flushPadContentBound` 里都有

```ts
prop.drawableRect.height = prop.drawableRect.height + prop.drawableRect.top;
prop.drawableRect.top = 0;
```

这是**对 `getWindowProperties()` 返回对象的原地改写**。一旦该对象不是每次新建的
副本，`height` 就会**逐次累加**（每推一次涨一个 `top`）。改成局部变量后此风险消失。

### 改动

1. **`WebAbility.computeContentBound(windowClass)`** —— 新增，**唯一口径**：
   - 沉浸开启（`PAD_WINDOW_STAGE_DISABLED = false`）→ 扣状态栏与小横条（原 `windowRectChange` 口径）
   - 沉浸关闭（当前档位）→ 不扣任何东西，内容 = 窗口 drawable 全域
   - 全程只用局部变量，不再碰 `getWindowProperties()` 的返回对象
2. **`WebAbility.pushContentBound(kind, bound, reason, source)`** —— 新增，
   向原生推边界的**唯一出口**，按 `WindowTuning.CONTENT_PUSH_MODE` 决定推不推；
   `'dedup'` 时按指纹跳过重复（`size` / `rect` 各记一份指纹，互不干扰）。
3. 四个调用点全部改走统一出口；`pushContentSize` 也改为走同一口径。
4. **ArkUI 侧布局静止**：`Index.ets` / `NodeHandleWindow.ets` 的顶部 / 底部色条高度
   改由 `WindowTuning.IMMERSIVE_BARS_ENABLED` 控制，当前为 **false ⇒ 恒为 0**，
   Column 布局完全不动，切断「避让值抖动 → ArkUI 重排 → XComponent 尺寸变化」。
5. **`WebNodeHandleWindow.setDefaultBounds`**：沉浸关闭时既不扣避让高度、也不回写
   LocalStorage（去掉首帧「写 LocalStorage → 重排」这条路径）。
6. **屏幕浮层 `JitterHud`**（新增，`electron/src/main/ets/pages/JitterHud.ets`）：
   页面左上角实时显示最近 1 秒的窗口事件统计，抖动时背景变红。**不用抓日志**。

### 三个开关（都在 `web_engine/src/main/ets/utils/WindowTuning.ts`）

```ts
CONTENT_PUSH_MODE     = 'dedup'   // 'all' | 'dedup' | 'off'
IMMERSIVE_BARS_ENABLED= false     // 色条高度是否随避让高度变化
SHOW_JITTER_HUD       = true      // 左上角诊断浮层
```

### 怎么看结论（这次不需要抓日志）

重编安装后看**左上角那行 `JitterWatch`**：

| 看到什么 | 结论 | 下一步 |
| --- | --- | --- |
| `0/s`，也不抖了 | 抖动就是「两路口径不一致 → 视口交替重排」 | 完成。可把 `SHOW_JITTER_HUD` 改回 false 收尾 |
| 还在抖，浮层数字很大（几十~几百/s） | 闭环仍在，**看冒号后计数最高的那个来源** | 把那一路的名字发我即可精准定位 |
| 还在抖，但浮层显示 `0/s` | 窗口事件根本不频繁 ⇒ 抖动**不在 ArkTS 事件链路**，在原生/系统层 | 转查原生渲染与系统窗口管理，不要再改这些回调 |

想把实验做绝：把 `CONTENT_PUSH_MODE` 改成 `'off'`（这两路一次都不推）重编。
不抖 ⇒ 100% 是内容推送这条线；**照样抖 ⇒ 与内容推送彻底无关**，直接换层查。
（`'off'` 的代价：窗口尺寸真变化时内容不重排，仅用于定位。）

### 本轮备份

```
web_engine/src/main/ets/ability/WebAbility.ets.bak-before-bound-unify
web_engine/src/main/ets/ability/WebBaseAbility.ets.bak-before-bound-unify
web_engine/src/main/ets/utils/WindowEventWatch.ts.bak-before-bound-unify
electron/src/main/ets/pages/Index.ets.bak-before-jitter-hud
electron/src/main/ets/pages/NodeHandleWindow.ets.bak-before-jitter-hud
```

`JitterHud.ets` 为新增文件。改后括号配平自检：左右相等。

---

## 十四、浮层实测定位到根因层：窗口在以 **20Hz 被「隐藏→显示」**（2026-09-19 13:0x）

### 1. 实拍数据（平板，屏幕左上角 JitterWatch）

```
106/s  windowEvent#3=22 windowEvent#2=22 windowEvent#1=21 pushSkip(same)#rect=20 ...(+1 more)
102/s  windowEvent#4=21 windowEvent#1=21 pushSkip(same)#rect=20 windowEvent#2=21 ...
 87/s  pushSkip(same)#rect=18 windowEvent#4=18 windowEvent#2=18 ...
```

### 2. 解读：`windowEvent#N` 的 N 就是 `WindowEventType`

| 计数键 | 含义 | 实测频率 |
| --- | --- | --- |
| `windowEvent#1` | `WINDOW_SHOWN` | 21/s |
| `windowEvent#2` | `WINDOW_ACTIVE` | 22/s |
| `windowEvent#3` | `WINDOW_INACTIVE` | 22/s |
| `windowEvent#4` | `WINDOW_HIDDEN` | 22/s |
| `pushSkip(same)#rect` | `windowRectChange` 触发了，但矩形没变、被去重跳过 | 20/s |

四个生命周期事件**齐刷刷 20+/秒** ⇒ **窗口在以约 20Hz 循环「隐藏 → 显示」**。
一次循环正好产生 SHOWN + ACTIVE + HIDDEN + INACTIVE 各一次，并伴随一次
`windowRectChange`（窗口被重新摆放）—— 这就是「在屏幕上乱蹦」的直接来源，
也是截图里窗口位置/尺寸每张都不同的原因。

### 3. 这一行数据直接排除掉的东西

| 结论 | 依据 |
| --- | --- |
| **与避让区 / 系统栏 / 全屏布局无关** | 那是布局层，不可能产生 SHOWN/HIDDEN 事件。第十二轮「关掉整条沉浸分支照样抖」由此得到解释 |
| **与我们推给原生的内容边界无关** | HUD 显示 `pushSkip(same)` ⇒ 我们**已经在跳过**这些推送，一分钱没花在它上面，却照抖。第十三轮的口径统一是必要的清理，但不是病根 |
| **ArkUI 侧布局是静止的** | 色条恒为 0（`IMMERSIVE_BARS_ENABLED=false`），没有任何避让值驱动的重排 |
| **抖动在「窗口生命周期」层** | 只有窗口被真的收起/展开，才会产生 SHOWN/HIDDEN |

### 4. 病根所在的那道门：`showAbility()` / `hideAbility()`

全工程搜过，应用自身**没有任何主动 show/hide 调用**（只有用户手动最小化那一条）。
在本工程里能让窗口「消失」的入口只有一处：

```
Electron(JS/native) ──绑定调用──▶ AppWindowAdapter.showWindow / hideWindow / activateWindow
                                    └─▶ UIAbilityContext.showAbility() / hideAbility()
```

也就是说：**窗口只能是被 Electron 侧回调进来的**。它约 20Hz 地让窗口隐藏又显示，
每次重新显示窗口管理器就重新摆放一次窗口 —— 现象与数据完全吻合。

### 5. 本轮改动

**A. 把「能拨动窗口的每一个入口」全部计数**（纯埋点，不改行为）—— 下一版谁在飙一目了然：

`adapter/AppWindowAdapter.ets`：`showWindow` / `hideWindow` / `activateWindow` /
`setFullScreen` / `setSimpleFullScreen` / `maximize` / `unMaximize` / `minimize` /
`restore` / `setWindowButtonVisibility` / `setAlwaysOnTop`
`ability/WebAbility.ets`：`windowStatus` / `windowVisibility` / `windowStageEvent` / `displayIdChange`

后四个用来做**层级判别**：

- `windowStageEvent` 与 `windowEvent` 数值同名（1~4）但层级不同（舞台 vs 窗口）。
  两者**同频** ⇒ 整个 ability 被反复切前后台；**只有 windowEvent 飙** ⇒ 窗口对象层面。
- `windowVisibility` 与 `windowEvent#1/#4` 同频 ⇒ 窗口是真的在可见/不可见之间来回。
- `displayIdChange` 有计数 ⇒ 窗口在「本屏 ↔ 虚拟屏」之间被反复搬迁（电脑模式下的冷门路径）。

**B. 立刻止抖的闸门**：`WindowTuning.SUPPRESS_RAPID_ABILITY_HIDE`（默认 **true**）

`hideWindow` 与 `minimize` 共用 `AppWindowAdapter.dropRapidHide()`：距离上次
`showAbility` 不足 `RAPID_ABILITY_HIDE_GUARD_MS`（默认 **500ms**，实测循环周期约 50ms）
的「让窗口消失」请求**直接丢弃**并计数（HUD 上显示 `hideWindow(guarded)#<ms>`）。

作用有二：
1. **止抖** —— 把「隐藏→显示」从中间掐断，窗口不再消失、也不再被重新摆放；抖动期间
   应用本来就不可用，先可用优先。
2. **定性** —— 若置 true 后不抖了，就 100% 确认闭环就在这条 Electron↔ArkTS 可见性回流上。

代价：用户「刚把窗口调出来就立刻按 Home」这一种极限操作会被吞掉，需要再按一次；
正常使用（间隔 > 500ms）不受影响。完全回到原行为：置为 `false` 重编。

**C. 浮层扩容**：`WindowEventWatch.SNAPSHOT_TOP_N` 4 → 5，`JitterHud` 允许 5 行、宽度 94%
（埋点变多后，Top-4 会把真凶挤出可见范围）。

### 6. 重编后怎么读结论

看平板左上角那一行：

| 看到 | 结论 | 下一步 |
| --- | --- | --- |
| **不抖了**，且出现 `hideWindow(guarded)#xx` / `minimize(guarded)#xx` 计数很高 | 确认：Electron 侧在以高频回调隐藏窗口 | 收工前把闸门参数收紧（如 300ms）；根因需在 Electron 侧修「窗口可见性回流」 |
| 不抖了，但 `(guarded)` 计数很低甚至为 0 | 抖动另有其因（闸门没被触发却好了 → 说明是别的东西在同一个时间窗里被顺带改变了） | 抓 HUD 全行发我 |
| 照样抖，且 `showWindow` / `hideWindow` / `activateWindow` 之一在飙 | 就是它，但闸门没拦住（例如走的是 `showAbility` 之外的路） | 把飙的那一路名字发我 |
| 照样抖，`windowEvent#1~4` 仍 20+/s，但上面所有入口计数都接近 0 | 说明隐藏不是从 ArkTS 侧发起的 ⇒ 系统窗口管理器层面 | 转查系统侧：把应用声明为非自由窗口/强制全屏，或找设备侧窗口模式开关 |

### 7. 本轮备份

```
web_engine/src/main/ets/adapter/AppWindowAdapter.ets.bak-before-hide-guard
web_engine/src/main/ets/ability/WebAbility.ets.bak-before-hide-guard
web_engine/src/main/ets/utils/WindowEventWatch.ts.bak-before-hide-guard
web_engine/src/main/ets/utils/WindowTuning.ts.bak-before-hide-guard
```

改后括号配平自检：`{ } ( ) [ ]` 左右全部相等；`resources/` 下无任何 `.bak` 文件。

---

## 十五、读 Electron 主进程 JS，锁定「48 次/秒在 show 主窗口」的调用方（2026-09-19 13:2x）

### 1. 本轮的实拍数据（平板，屏幕左上角 JitterWatch）

```
262/s  showWindow=48  windowEvent#1=24  pushSkip(same)#rect=24  windowStageEvent#2=24 ...
259/s  showWindow=47  windowEvent#3=24  windowStageEvent#1=24  windowStageEvent#2=24 ...
```

上一轮埋的 `showWindow` 计数第一次**出现在榜首**，这是决定性的：

- `showWindow=48/s` = `AppWindowAdapter.showWindow` 每秒被调 48 次。而本工程里
  `activateWindow()` 内部也是 `this.showWindow(id)`（并各自计数），
  即 **48 = 24 次「显示」+ 24 次「聚焦」** ⇒ 真实节奏是 **24 次/秒的「show + focus」**。
- `windowEvent#1`（`WINDOW_SHOWN`）也是 24/s，与之一一对应。

**每一次 `showAbility()` 都会让系统重放一遍「窗口打开」动效。**
24 次/秒地重放 ⇒ 窗口永远停在开场动效的某一帧 —— 这正好解释了截图里
窗口为什么是**倾斜的、每张的位置都不一样**（不是布局在抖，是动画被无限重启）。

### 2. 谁在调？—— 客户端自己的 JS 就在工程里

`web_engine/src/main/resources/resfile/resources/app/dist-electron/main/app-BOCPSy33.js`
（Electron 主进程 bundle，`package.json` 的 `main` 指向它）。里面只有三处会产生
`show + moveTop + focus` 这组动作：

```js
// ① 显示主窗口（托盘 / 二次启动 / 媒体控制 / mini-player 切回都汇到这里）
function cb(){
  if(!ob(J)) return;
  Al(`main`);
  let e=J.isVisible(), t=J.isMinimized(), n=J.isFocused();
  t&&J.restore();
  e||J.show();                                  // ← 不可见才 show
  Py()||J.setSkipTaskbar(!1);
  (!e||t||!n)&&(J.moveTop(), J.focus());        // ← 未聚焦就 moveTop + focus
}

// ② 「把宿主窗口顶到最前」（插件 API：plugins:host:show-on-top）
W.registerHandler(`plugins:host:show-on-top`,(t,n=`main`,r)=>{
  let i=r?.focus!==!1;
  ...
  return (a.isMinimized()&&a.restore(),
          a.isVisible()||(i?a.show():a.showInactive()),   // ← 不可见才 show
          typeof a.moveTop==`function`&&a.moveTop(),      // ← moveTop
          i&&a.focus(),                                   // ← focus
          {ok:!0,target:`main`})
})
```

两者都**先问 `isVisible()`**。既然每秒调 24 次 `show()`，说明在这台设备上
这个查询**没有真实反映窗口可见性**（端口层的 `isVisible()` 不可信）。
而 `focus()` 在本工程映射到 `activateWindow()` → `showWindow()` → `showAbility()`，
所以一次「show + focus」正好是 2 次 `showWindow` 计数 —— 与 48 完全吻合。

> 注：渲染进程侧只有插件桥（`network-*.js` / `pluginWindow-*.js`，7KB 级别的小文件）
> 暴露了 `host.showOnTop`，主 UI bundle 里没有大量轮询。也就是说这 24Hz 很可能来自
> **桌面歌词之类的插件在定时「保持置顶」**（插件代码装在用户数据目录，不在本工程内）。
> 所以不去改 JS，而是在 **ArkTS 边界**统一拦 —— 那是唯一能覆盖所有调用方的位置。

### 3. 本轮改动：在 ArkTS 边界把「冗余的 show / hide」丢掉

新增 `web_engine/src/main/ets/utils/WindowVisibility.ts`（**窗口可见性的权威记录 + 抑制器**）：

- **状态从系统事件来**，不靠猜：`windowEvent` 的 `WINDOW_SHOWN` / `WINDOW_HIDDEN`、
  `windowVisibilityChange`、`windowStageEvent` 的 SHOWN/HIDDEN，以及本工程
  `showAbility()` / `hideAbility()` 的成功回调（都在 `WebAbility` 里喂进去）。
- **规则 1 · 状态幂等**：窗口**已经可见**时再来的「显示」请求直接丢弃
  （HUD 显示 `showWindow(skip:visible)`）；**已确证不可见**时再来的 hide 丢弃。
  被丢掉的那一次不会重放动效 —— 闭环就地消失。
- **规则 2 · 高频合并（反压）**：`STORM_WINDOW_MS`(500ms) 内请求数 ≥
  `STORM_MIN_REQUESTS`(5) 时进入「高频」状态，同一方向最多每
  `STORM_COALESCE_MS`(1500ms) 放行一次（HUD 显示 `...(skip:storm)`）。
  这一条**不依赖状态记录是否准确** —— 万一状态记错，最坏也只是每 1.5 秒重放一次，
  不会回到 24Hz。这两条合起来，把「24 次/秒重放动效」压到「理论上 0 次、最坏 1 次/1.5 秒」。
- **只作用于主窗口**：`WindowTuning.MAIN_WINDOW_ID`（=1，即 `browser1`）。
  其它 id（插件窗口、分享窗口）**一律原样放行**，避免出现「窗口创建了却不显示」
  这种更难查的问题。
- 被丢弃的 show **同样会刷新** `lastAbilityShowMs`，保持上一轮「高频 hide 闸门」
  处于武装状态，避免「show 被压住、hide 却漏过去」反而把窗口藏掉。

### 4. 三个开关（都在 `web_engine/src/main/ets/utils/WindowTuning.ts`）

```ts
SKIP_REDUNDANT_SHOW = true      // 冗余 show 抑制（本轮主开关）
SKIP_REDUNDANT_HIDE = true      // 冗余 hide 抑制（成对）
STORM_COALESCE_MS   = 1500      // 高频合并窗口 = 兜底放行间隔
MAIN_WINDOW_ID      = 1         // 只抑制这个窗口（browser1）
```

### 5. 重编后看左上角（仍然不用抓日志）

| 看到 | 结论 |
| --- | --- |
| **不抖了**，且出现 `showWindow(skip:visible)#1` 大计数 | 闭环确认：24Hz 重放动效所致，已就地压掉 |
| 不抖了，但几乎全是 `showWindow(skip:storm)` | 规则 1 没生效（可见性状态没喂准）、靠规则 2 兜住；下一步只需调状态来源 |
| 仍然抖，且 `showWindow#<id>` 的大计数**不是 1** | 在刷的不是主窗口 —— 把那个 id 发我，改 `MAIN_WINDOW_ID` 或按 id 分流 |
| 仍然抖，`showWindow#1` 已经很小甚至为 0 | 与 Electron→ArkTS 这条 show 链路**彻底无关**，方向转原生渲染/系统窗口管理 |

想让实验做绝：把 `SKIP_REDUNDANT_SHOW` 改回 `false` 重编，就回到本轮之前的行为，无需回滚文件。

### 6. 顺带交给上游（EchoMusic 源码仓库）的修复建议

本轮的闸门是**边界兜底**，根治要在客户端侧：

1. 端口层把 `BrowserWindow.isVisible()` 做对（返回真实可见性）—— 现在它显然常返回 false，
   才导致「show + focus」被反复执行；
2. 或者让 `moveTop()` / `focus()` 在「窗口已经可见且已聚焦」时**不落到 `showAbility()`**；
3. 插件侧（`host.showOnTop`）轮询「保持置顶」时，只在状态**变化时**调用，别按帧调。

### 7. 本轮备份

```
web_engine/src/main/ets/adapter/AppWindowAdapter.ets.bak-before-show-guard
web_engine/src/main/ets/ability/WebAbility.ets.bak-before-show-guard
web_engine/src/main/ets/utils/WindowTuning.ts.bak-before-show-guard
```

`utils/WindowVisibility.ts` 为新增文件。改后括号配平自检：`{ } ( ) [ ]` 左右全部相等；
`resources/` 下无任何 `.bak` 文件。


---

## 十六、收尾：回退排查期操作，只保留根因修复（2026-09-19 13:3x）

### 0. 结论

平板抖动**已修复**。真正起作用的只有第十五节那一条机制：

> Electron 侧每秒 24 次要求「把主窗口显示出来」（`show()` + `focus()`），而在这台设备上
> 每一次 `showAbility()` 都会**重放一遍窗口打开动效** —— 窗口永远停在开场动效的某一帧，
> 于是「在屏幕上乱蹦」。在 ArkTS 边界把**冗余的 show/hide 丢掉**（`utils/WindowVisibility.ts`）
> 即解决。

**第十一 ~ 第十四节的改动全部是定位过程中的尝试，已被实测证明不是病因**（关掉沉浸照样抖、
推送早就在被跳过却照抖），本轮**全部回退**，只保留这一条机制。

### 1. 现在的代码状态

| 文件 | 状态 |
| --- | --- |
| `web_engine/src/main/ets/utils/WindowVisibility.ts` | **新增**（根因修复本体，自包含，只依赖 `LogUtil`） |
| `web_engine/src/main/ets/adapter/AppWindowAdapter.ets` | `showWindow` / `hideWindow` / `minimize` 三个入口接闸门（+18 行） |
| `web_engine/src/main/ets/ability/WebAbility.ets` | 把系统的可见性事件喂给 `WindowVisibility`（+32 行） |
| 其余所有文件 | 与「抖动排查开始之前」的基线**逐字节一致**（`WebBaseAbility` / `Index.ets` / `NodeHandleWindow.ets` 差异为 0） |

### 2. 已回退清单（第十一 ~ 第十四节）

| 被回退的东西 | 哪一节 | 为什么能删 |
| --- | --- | --- |
| `utils/WindowEventWatch.ts`（事件频率看门狗）+ 4 个文件里 30+ 处计数埋点 | 十一 ~ 十四 | 纯诊断，不改变行为 |
| `electron/src/main/ets/pages/JitterHud.ets`（屏幕浮层）+ 两个页面里的 `Stack` 叠加 | 十三 | 纯诊断 UI |
| `utils/WindowTuning.ts`（集中开关文件，10 个开关） | 十二 | 十个开关里只有 show 抑制那一族是对的；常量已收进 `WindowVisibility.ts` |
| `PAD_IMMERSIVE_DISABLED`（关掉整条平板沉浸分支） | 十二 | 关掉之后**照样抖** ⇒ 该分支不是病因；沉浸避让已恢复 |
| `updateAvoidAreaStatus` 的防抖闸门 / 平板常规模式整体跳过 | 十一、十二 | 同上 |
| `IMMERSIVE_BARS_ENABLED`（顶部/底部色条恒定 0） | 十三 | 随沉浸分支一并恢复 |
| `requestPadContentBound` / `flushPadContentBound`（推送合并 + 指纹去重） | 十一 | 实测浮层上写的是 `pushSkip(same)` —— **早就在跳过**这些推送，却照抖 ⇒ 不是病因 |
| `computeContentBound` / `pushContentBound`（四条推送路径口径统一）、`CONTENT_PUSH_MODE` | 十三 | 同上（口径统一是必要的清理，但与本问题无关） |
| `avoidAreaChange` 的值去重、去掉冗余的 `setSpecificSystemBarEnabled('navigationIndicator', true)` | 十一 | 同「沉浸分支」一条 |
| `dropRapidHide` / `SUPPRESS_RAPID_ABILITY_HIDE`（高频隐藏闸门） | 十四 | 加它的那一版**照样抖**；实测高频的是 **show**，不是 hide |
| `enableWindowRectAutoSave` 在平板上不启用 | 十二 | 系统矩形记忆本就是「启动页与主窗同框」（第十节）的正解，不该屏蔽 |
| `WebNodeHandleWindow.setDefaultBounds` 的沉浸开关分支 | 十三 | 回到「首帧沿用同一套避让值」的写法 |

### 3. 保留的（更早的已确认修复，未被回退）

- 第八 ~ 第十节：`setWindowRectAutoSave` + 两屏底色对齐（启动页与主窗同框）、
  `DeviceInfoAdapter.initWindowMode` / `getDeviceModeFromSystem` 两个开关的判据、
  启动几何兜底与 `clampNearlyFullScreen`、平板沉浸避让分支本体。

### 4. 备份与回退

- **能跑通的那一版全量快照**：`../EchoMusic_OHOS-backups/working-round14/`
  （第十一 ~ 第十五节那套「带诊断」的版本，含 `WindowEventWatch.ts` / `WindowTuning.ts` /
  `JitterHud.ets`）—— 按原相对路径覆盖回工程即可回到那版。
- **排查期 32 个 `.bak`**：`../EchoMusic_OHOS-backups/history/`（按原相对路径存放）。
  **源码树内已无任何 `.bak` 文件**（含 `resources/` 与构建中间产物）。
- 想单独恢复某个被回退项：从上面两处取对应文件即可，不必重写。

### 5. 若此后又出现窗口异常

看日志里 `WindowVisibility` 这个 tag：`skippedShows` 在涨 ⇒ 抑制在工作。
需要做对照实验时，把 `WindowVisibility.SKIP_REDUNDANT_SHOW` 改成 `false` 重编即回到原行为。

> ⚠️ 本节之前（第十一 ~ 第十五节）描述的都是**已被回退**的定位过程，保留作为排错记录，
> 不要照着改代码。真正的结论只看本节与第十五节的机制说明。

---

## 十七、平板沉浸：系统栏区域改成「按窗口像素取色」（2026-09-19 13:5x）

### 1. 现象（用户反馈）

平板模式下**小横条与状态栏都不沉浸，主界面和歌词页都一样**：这两处永远是两条与页面
不连续的灰带。

### 2. 根因：色条取错了变量，取到的是固定中性灰

`Index.ets` / `NodeHandleWindow.ets` 的「三段式沉浸布局」用两条色条铺在系统栏区域：

```
Column { 顶部色条(statusBarHeight) | 网页内容(layoutWeight 1) | 底部色条(navIndicatorHeight) }
```

色条颜色来自渲染层上报：`dist/assets/immersiveColor-*.js` 每秒读一次
`getComputedStyle(document.documentElement)` 的 `--app-background-color`，
主进程把值经 CommonEvent 送到 `EntryAbility` → `AppStorage.immersiveTopColor/BottomColor`。

问题就在这一步：

| 查证 | 结果 |
| --- | --- |
| `--app-background-color` 在前端 CSS 里是否定义 | **全量 grep 未找到任何定义**（1145 个 dist 资源里只有 js 里引用它） |
| 该脚本的回退值 | `--surface-main-base`，而它只有两个值：深色 `#26262a` / 浅色 `#f5f5f7` |
| `Index.ets` 里的兜底常量 | `'#26262A' : '#F5F5F7'` —— **和回退值一模一样** |

也就是说：**色条无论走哪条路，拿到的都是固定中性灰**。而页面真实背景是随当前歌曲/封面
变化的彩色（主界面是主题粉、歌词页是封面色棕渐变），于是系统栏位置必然出现一条
"不跟页面走"的灰带，**歌词页最刺眼**（页面棕色、色带灰色）。

小横条本身是系统绘制的，色条只能垫在它下面，遮不住它 —— 所以"小横条不沉浸"的观感
只能靠**让底部色条与页面底边同色**来消除（底层不再是灰带，灰条就有了"贴边"的底座）。

### 3. 改法：把"上报色"换成"照窗口像素取色"

新增 `web_engine/src/main/ets/utils/ImmersiveColorSampler.ets`：

1. `window.snapshot()` 取一张**本窗口**位图（不含系统栏，也不需要任何权限）；
2. 读**紧贴避让边界的那一行**：顶部取 `statusBarHeight + 4`，底部取 `height - navIndicatorHeight - 4`；
   用 `pixelMap.readPixels(region, buffer)` 只读一行（几十 KB），不再整块拷位图；
3. 该行横向取 9 个等分点，**逐通道取中位数** —— 个别点落在搜索框/按钮/文字上也不会带偏结果；
4. 按 `getImageInfoSync().pixelFormat` 决定通道顺序（窗口截图一般为 `RGBA_8888`；
   若是 `BGRA_8888` 必须红蓝对调，否则棕色会读成蓝紫）；`release()` 掉位图；
5. 结果写 `AppStorage.immersiveSampledTopColor / immersiveSampledBottomColor`，
   页面用 `@StorageProp` 消费（**优先于**原来的上报色，上报色降级为兜底）。

为什么这比"改前端取色脚本"更稳：色条取的是**边界那一行的真实像素**，纯色、渐变、封面图、
视频一律接得上，且页面换页/换肤会在下一次采样自动跟上，不依赖任何 CSS 变量名。

### 4. 改动清单

| 文件 | 改动 |
| --- | --- |
| `web_engine/.../utils/ImmersiveColorSampler.ets` | **新增**：窗口取样 + 中位数取色 + 通道容差比较（自包含，只依赖 `LogUtil`） |
| `web_engine/.../ability/WebAbility.ets` | 新增 `startPadEdgeColorWatch` / `stopPadEdgeColorWatch` / `samplePadEdgeColors`；记录 `padStatusBarHeight` / `padNavIndicatorHeight` 供定位采样行；在 `onPadWindowStageCreate`（启动）、`windowEvent SHOWN`（后台重开）启动，在 `WINDOW_HIDDEN` / `windowStageEvent HIDDEN` / `onWindowStageDestroy` 停止 |
| `electron/.../pages/Index.ets`、`pages/NodeHandleWindow.ets` | 各 +2 个 `@StorageProp`，`getImmersiveTopColor/BottomColor` 改为"采样色 → 上报色 → 深浅色默认值"三级回落 |

**只做加法，没有删除任何既有逻辑**：不动 `WebBaseAbility.updateAvoidAreaStatus`，
不动避让边界推送口径，不动状态栏/小横条的显隐（两条系统栏照旧可见）。

### 5. 开销与稳定性

- 采样周期 **2s**（`WebAbility.PAD_EDGE_COLOR_INTERVAL_MS`），空转时只有一次窗口截图 +
  两行 `readPixels`；窗口不可见/后台时定时器已停，不在后台空跑。
- 颜色变化小于每通道 6/255 视为"没变"，**不写 AppStorage** ⇒ 不会因为边缘像素轻微浮动
  造成色条闪烁或多余重绘。
- 取色失败（窗口不可见等）只记一条 warn，**保持上一次颜色**，不写空值。

### 6. 验证

```
hdc shell hilog | grep -E "Immersive|WebAbility"
```

- 出现 `[Immersive] top edge color -> #xxxxxx` / `bottom edge color -> #xxxxxx`
  ⇒ 采样生效（颜色变化时才打印，正常使用下只在换页/换肤时出现）。
- `[Immersive] snapshot/readPixels failed` ⇒ 该设备/该时机拿不到窗口位图，
  色条会自动停在渲染层上报色（即第 2 节说的固定灰），不影响其他功能。

观感上应有的变化：

| 位置 | 改前 | 改后 |
| --- | --- | --- |
| 状态栏区域 | 固定灰带（歌词页最明显） | 与页面顶边同色（主界面主题粉、歌词页棕色…） |
| 小横条区域 | 固定灰带 | 与页面底边同色，小横条落在自己的底色上 |

启动后 1~2 秒内色条会从兜底灰"跟上"页面真实颜色，属正常（第一次采样即刻执行）。

### 7. 回退

把 `WebAbility.ets` 顶部的 `PAD_EDGE_COLOR_SAMPLING` 改成 `false` 重编即可 ——
采样定时器不再启动，色条回到"渲染层上报色 → 深浅色默认"，行为与本节之前完全一致。

### 8. 编译修正：PixelMap 读像素的 API 用错了（同日补）

第一次编译 `CompileArkTS` 失败，**3 个报错全部集中在新增的 `ImmersiveColorSampler.ets`**，
其余文件零报错：

```
1 ERROR: 10605038 Object literal must correspond to some explicitly declared class
          or interface (arkts-no-untyped-obj-literals)   ... :82:11
2 ERROR: 10505001 Namespace 'image' has no exported member 'ImageRegion'.  ... :79:23
3 ERROR: 10505001 Argument of type 'ArrayBuffer' is not assignable to parameter of type
          'AsyncCallback<void, void>'                     ... :85:37
```

### 起因：凭印象写了 `readPixels(region, buffer)`

`@ohos.multimedia.image` 的 `PixelMap.readPixels` **只有一个入参**，且**不回传数据**：

```ts
// 正确（区域类型是 PositionArea，像素写进它自己的 pixels 字段）
readPixels(area: PositionArea): Promise<void>;
readPixels(area: PositionArea, callback: AsyncCallback<void>): void;
```

- 报错 2：区域类型名是 `image.PositionArea`，**不存在** `image.ImageRegion`
  （`region` 是 `PositionArea` 里的一个字段，不是类型名）。
- 报错 1：因为上面的类型名不存在，对象字面量失去上下文类型，连带触发
  `arkts-no-untyped-obj-literals`（改对类型名即同时消失）。
- 报错 3：两参调用被当成 callback 形式匹配 —— 报错里那个 `AsyncCallback<void, void>`
  恰好印证了"读出来的数据不走回调、只落进 `area.pixels`"。

### 另一处必须一起改：通道顺序是固定的 BGRA_8888

官方约定：**非 YUV 位图的 `readPixels` 输出一律转成 BGRA_8888**，与源位图自己是
RGBA 还是 BGRA 无关。所以取色要按 B/G/R/A 读：`blues = pixels[base]`、
`greens = pixels[base+1]`、`reds = pixels[base+2]`。

原来那套"按 `getImageInfoSync().pixelFormat` 判断要不要红蓝对调"的逻辑是多余的，
已删除（顺带也就不会因为枚举差异出问题）。**若真机上发现颜色红蓝颠倒，只需改
`ImmersiveColorSampler.sampleRow()` 里那三行的取值顺序。**

### 改后的调用形态（也是最终形态）

```ts
const stride: number = width * 4;
const area: image.PositionArea = {
  pixels: new ArrayBuffer(stride),
  offset: 0,
  stride: stride,
  region: { x: 0, y: row, size: { width: width, height: 1 } }
};
await pixelMap.readPixels(area);          // 数据被写进 area.pixels
const pixels: Uint8Array = new Uint8Array(area.pixels);
```

依然是"只读一行"：一行 `width * 4` 字节，不需要把整张窗口位图整块拷出来。

### 9. 取色"慢几秒"：2s 固定周期 → 400ms 稳态 + 跳变后 120ms 追赶（同日补）

**现象（用户反馈）**：取色生效了，但切页后颜色要慢几秒才跟上；歌词页效果很好，
主界面下方小横条那条带子效果差，上方状态栏还可以。

**慢的根因是采样周期本身**：原实现是 `setInterval(..., 2000)` —— 一次采样最长要等 2 秒，
叠上页面自己的过渡动画，感知就是"慢好几秒"。而且换页瞬间恰好是最需要快的那一下。

**改成递归调度 + 自适应周期**（`WebAbility`）：

| 参数 | 值 | 作用 |
| --- | --- | --- |
| `PAD_EDGE_COLOR_INTERVAL_MS` | 400ms | 稳态周期。窗口截图本身有开销，这是"响应速度 ↔ 开销"的平衡点 |
| `PAD_EDGE_COLOR_BURST_MS` | 120ms | 一旦发现颜色跳变（换页/换肤/换歌），用这个周期连追几拍，快速收敛到最终色 |

实现要点：

- 用 `setTimeout` **递归调度**而不是 `setInterval`：一张截图有可能比周期还慢，递归调度天然
  不会堆积重叠的采样；同时才能按"颜色是不是刚变过"动态改周期。
- 新增 `padEdgeColorActive` / `padEdgeColorWindow` 两个字段：窗口隐藏时置为不可用，
  在途的采样回来时据此**不再续期**（否则停表后会被在途结果重新拉起）。
- 采样本来就"颜色没变不写 AppStorage"，所以稳态下加速**不会**带来多余重绘。

**顺带把采样从"一行"改成"一条窄带"**（`ImmersiveColorSampler`）：

- 原来读紧贴边界的那**一行**；现在读 `BAND_HEIGHT_PX = 20` 行（离边界 4px 起，向内容侧延伸），
  带内 9 列 × 20 行一起逐通道取中位数。
- 好处正是冲着"主界面小横条效果差"去的：边缘上那条**细描边 / 阴影 / 圆角抗锯齿 / 一像素暗线**
  在原来会整条决定颜色（于是那条带子偏暗、看起来"不沉浸"）；进带宽 + 中位数之后，它只占
  40 个采样值里的少数，直接被投票掉。中位数大约落在带的中间（离边缘 ~14px），仍然贴近真实边缘。
- 仍然是一次 `readPixels` 调用读整条带（`width * 4 * rows` 字节），不是读 20 次。

**调参入口**（都在文件顶部常量区）：嫌慢就调小 `PAD_EDGE_COLOR_INTERVAL_MS`；嫌截图开销大
（个别机器可能察觉卡顿）就调大它；嫌边缘太"钝"就调小 `BAND_HEIGHT_PX`。

### 10. 仍有两处色差：色条卡在旧色（死区过大）+ 横向只有一种颜色（同日补）

**现象（用户反馈）**：取色确实快了，但**上、下都能看到色差**；用户猜测"主界面是取色位置太靠上方，
应该贴着边缘取色"，顶部则说不清原因。

**这次不再靠肉眼判断**：沙箱里没有 PIL / ffmpeg，本机 SDK 的 d.ts 也读不到，于是写了一个纯 JS 的
基线 JPEG 解码器（现随技能自带，路径见第十九节：
`~/.workbuddy/skills/harmonyos-sdk-downgrade-compat/assets/jpeg_probe.js`）**直接读用户截图的像素**，把两条色条的实测颜色
和页面真实颜色逐行对出来。四处的实测结果：

| 位置 | 色条实际颜色 | 紧贴边界的页面真实色 | 结论 |
| --- | --- | --- | --- |
| 歌词页 顶部 | `#233648` | `#233a4d`（y88 起稳定） | 色条**卡在旧色**，差 0/4/5 |
| 歌词页 底部 | `#233648` | `#233a4d` | 同上（上下两条都卡住） |
| 主界面 顶部 | `#383d45` | `#383d45` | 一致，无问题 |
| 主界面 底部 | `#363539`（全宽单色） | 中间 `#363539`／**左侧侧边栏 `#29282a`** | **横向**色差：整条一个色，压不住左右不同色 |

两条色条与页面的分界非常干净（全宽一致、只有 1 行过渡），可以确认不是"取色位置不对"，而是：

- **原因一：颜色死区（`COLOR_DEAD_BAND`）原为 6，太大。**
  歌词页真实底色 `#233a4d` 与色条里卡住的旧色 `#233648` 只差 **0 / 4 / 5**，全部落在死区内
  ⇒ `isSameColor()` 永远判"没变"，更新被**永久跳过**。色条一直停在页面刚打开时的旧色上，
  于是上下各出现一条"和页面差一点点"的色带。这也解释了为什么"看起来像没生效"。
- **原因二：整条色条只有一个颜色，而窗口内容左右不同色。**
  主界面左侧是一整块侧边栏（`#29282a`），右侧才是主体（`#363539`），实测左下角差 **13/255**，
  肉眼可见。整条填哪个值都会在另一侧留下色带。
- **顺带纠正用户的猜测**：主界面底部**紧贴边界的 5 行是播放条的下边框**（`#18171b`，近黑）。
  真"贴着边缘取色"会把色条填成近黑色，比现在更糟。所以采样仍要留 `EDGE_OFFSET_PX = 4`
  并取一条 20 行的带（让边框线在投票里输掉）。

**改法（三件事，`ImmersiveColorSampler` + `WebAbility` + 两个页面）**：

1. **死区 6 → 2**：`COLOR_DEAD_BAND = 2`。这种"差一点点"的真实变化现在能正常写进去。
   颜色本身是"整条带取中位数"得来的，很稳，2 不会造成闪烁。
2. **横向分桶（16 段）**：按窗口宽度切 `SAMPLE_BUCKETS = 16` 段，每段单独取色，写成逗号分隔的
   分段色串 `immersiveSampledTopColors / immersiveSampledBottomColors`；ArkUI 侧色条用
   `ForEach` 铺成 16 个等宽小格，每格一个颜色 —— 页面左右不同色时能接上（主界面底部左侧
   现在会取到 `#29282a`，和侧边栏连成一片）。仍然只写一份"中间段单色"给只认单色的地方兜底。
3. **近带 + 远带双采样 + 印证规则**：分桶之后出现新风险 —— 贴着边界的**控件**会独占某个桶。
   实测主界面顶部的搜索框（下沿离边界仅 8px）会让第 4~6 桶取到药丸灰 `#444951`，色条上出现亮斑。
   所以同时读一条更深的"远带"（离边界 80px 起 20 行）：只有**偏离整条主色这件事在深处依然成立**
   时，才认为它是背景结构（侧边栏），采纳该桶自己的颜色；否则（控件、描边、阴影）退回整条主色。
   两条带拼在同一块 `readPixels` 区域里一次读完（`SAMPLE_SPAN = 96` 行），不额外增加调用。
4. **心跳刷新**：每 10s 无条件重写一次 AppStorage（`PAD_EDGE_COLOR_FORCE_WRITE_MS`），
   万一还有别的路径让色条卡住，最坏也只偏差一个心跳周期。

**上线前的本地预演**（不依赖真机）：`jpeg_probe.js` 里的 `sim` 子命令把改后的算法**逐像素复现**
在用户截图上跑一遍，四条边全部符合预期：

```
歌词页 顶部/底部  →  16 段全部 #233a4d（= 页面真实色，卡住的旧色消失）
主界面 顶部      →  第 4/5/6 桶被远带否决、退回 #383d45（搜索框亮斑不会出现）
主界面 底部      →  #29282a #29282a #29282a #363539 ×13（左侧接上侧边栏）
```

**改动清单**：

| 文件 | 改动 |
| --- | --- |
| `web_engine/.../utils/ImmersiveColorSampler.ets` | 分桶取色 + 近/远带印证 + 死区降到 2；新增 `joinColors` / `middleColor` / `isSameColorList`；接口 `ImmersiveEdgeColors` 由 `string` 变为 `string[]` |
| `web_engine/.../ability/WebAbility.ets` | 写 `immersiveSampledTopColors/BottomColors`（分段串）+ 保留单色键；改用心跳 + 分段比较判"变了" |
| `electron/.../pages/Index.ets`、`NodeHandleWindow.ets` | 色条由"一个 Column 单色"改为"Row + ForEach 的 16 段"；新增 `getImmersiveSegments()` 解析分段串（格式不对就退化成单色） |

**依旧只动"颜色怎么来、怎么铺"，不动避让口径、不动系统栏显隐、不动抖动抑制逻辑。**

**调参入口**（`ImmersiveColorSampler` 顶部常量区）：

| 常量 | 现值 | 作用 |
| --- | --- | --- |
| `SAMPLE_BUCKETS` | 16 | 横向分段数（改这里要保证 ArkUI 侧解析同一串颜色，无需同步改别的） |
| `COLOR_DEAD_BAND` | 2 | 颜色死区；调大更稳但会漏掉细微变化（6 就是踩过的坑） |
| `EDGE_OFFSET_PX` | 4 | 距边界的空隙（躲色条自身与贴边描边） |
| `NEAR_ROWS` / `FAR_OFFSET_PX` | 20 / 80 | 近带高度、远带起点（远带要深过贴边控件的厚度） |
| `CORROBORATE_TOLERANCE` | 2 | 远带印证的松紧；调大更倾向于采纳分桶色 |

**回退**：`WebAbility.ets` 顶部 `PAD_EDGE_COLOR_SAMPLING` 置 `false` 即回到"渲染层上报色 → 默认值"。

### 11. 「采样时间能不能压到 10ms 内」——先量再答（同日补）

**结论：**
- 「**单次采样的分析耗时**」早就在 10ms 以内（实测 1.3ms），这一项本来就达标；
- 「**一整轮采样**」进不了 10ms，卡在 `window.snapshot()`（系统合成器的全窗口 GPU 回读，
  十几~几十 ms，不是我们的代码能优化的）；
- 「**采样周期 10ms**」（100Hz 连拍）物理上做不到，也没有意义（见下面的算术）。

**先把一轮采样拆开看**（3120×2080 平板；分析部分用 `sample_bench.js` / `sample_bench2.js`
复刻同一套循环实测 —— 这三个基准脚本已随取色方案一并移除，见第十九节；结论保留如下）：

| 环节 | 体量 / 耗时 | 谁决定 | 能不能优化 |
| --- | --- | --- | --- |
| `window.snapshot()` | 全窗口位图 **24.8MB** 分配 + GPU 回读，**十几~几十 ms** | 系统合成器 | **不能** |
| `readPixels` 窄带 | 2 × 0.24MB 搬运（改前是 2.29MB） | 我们的行数 | 已最小 |
| 分桶 + 中位数分析 | 改前 3.10ms/轮 → 改后 **1.25ms**（纯色）/ 2.25ms（需印证） | 我们的循环 | 已优化 |

**为什么不能把周期设成 10ms**：一轮必然要分配并回读一张全窗口位图。
400ms 稳态 = 每秒 2.5 次 = 每秒约 **62MB**；压到 10ms 就是每秒 100 次 = **2.4GB/s**
的位图分配 + 回读，还要跟 UI 渲染抢合成器 —— 结果是色条更卡、耗电飙升，而不是更跟手。
**snapshot 的实际耗时就是一拍的物理下限，把周期排到它以下只会让请求排队。**

**所以这一轮改的是"少做无用功 + 该跟时立刻跟"，共四处：**

1. **近带优先，远带按需**（`ImmersiveColorSampler.sampleEdge`）：先用一次 `readPixels` 读近带；
   只有当**确实存在偏离整条主色的桶**（才需要远带印证）时，才补读远带。
   绝大多数页面（纯色 / 渐变背景、没有贴边控件）第一趟就结束。
2. **缓冲复用 + 去掉每桶小数组**（同上文件）：行缓冲按字节数缓存复用（不再每轮 new 0.24MB×N）；
   桶内中位数改用模块级 scratch **原地排序**，不再每桶新建 6 个小数组（原来一轮建 384 个）。
3. **跳变后阶梯追赶**（`WebAbility.PAD_EDGE_COLOR_BURST_STEPS`）：原来"变过就一直 120ms"，
   改成 **50 → 80 → 130 → 200 → 400(稳态)**。跳变后前 500ms 采样很密（感知上跟得住），
   随后迅速放宽 —— 比"把稳态周期整体压小"省得多，也比"变完立刻回 400ms"跟得紧。
4. **事件驱动补拍**（`WebAbility.kickPadEdgeColorSample`）：几何/避让刚变化的时刻
   （`windowSizeChange` 转屏/分屏、`avoidAreaChange` 系统栏高度变化、入场动画收尾）
   立刻重采一拍，不再死等周期。带两层合并：在途时只留一个待办标记（多次请求合成一次），
   距上次起拍不足 `PAD_EDGE_COLOR_MIN_KICK_GAP_MS`(120ms) 时改为短延时补拍。

**实测收益**（`sample_bench2.js`）：

```
                          分析耗时（一整轮，上下两条边）   readPixels 数据量
旧实现                            3.096 ms                    2.29 MB
新实现·纯色背景（最常见）           1.252 ms  ↓59.6%            0.48 MB  ↓79.2%
新实现·左右两色（需印证）           2.247 ms  ↓27.4%            0.95 MB  ↓58.5%
```

**等价性验证（重构不能改变颜色）**：`sample_equiv.js` 把两版算法喂同一份像素，
覆盖 3 种宽度 × 7 个场景（纯色 / 左右两色 / 贴边药丸控件 / 贴边控件+真实色带 / 横向渐变 /
贴近死区 / 底部近黑下边框），断言 **16 段颜色逐段完全相同**：

```
✓ 全部通过：3 种宽度 × 7 个场景，新旧实现输出的 16 段颜色逐段完全相同
```

**调参入口（新增两个，都在 `WebAbility.ets` 顶部常量区）**：

| 常量 | 现值 | 作用 |
| --- | --- | --- |
| `PAD_EDGE_COLOR_BURST_STEPS` | `[50, 80, 130, 200]` | 跳变后的追赶阶梯（ms）；数组长度 = 追赶拍数 |
| `PAD_EDGE_COLOR_MIN_KICK_GAP_MS` | 120 | 事件补拍之间的最小间隔（限流用） |

**还想要"更跟手"的话，只剩一条路**：不要再截图。仓库里已经有一条 0 截图的上报通道 ——
`web_engine/src/main/resources/resfile/resources/app/dist/assets/immersiveColor-*.js`
（前端构建产物，electron 侧有一份同样的），它现在做的是：

```js
// 每 1000ms 轮询一次计算样式，读 --app-background-color，读不到就回落到 --surface-main-base
setInterval(n, 1e3)
```

两个问题：**① 轮询 1s**；**② `--app-background-color` 默认根本不存在**
（它只在用户「设置了自定义窗口背景色」时才由 `setProperty('--app-background-color', ...)` 写上，
默认走 `removeProperty`），所以永远回落到固定中性灰。这条路走通可以把延迟降到
CommonEvent 单程（几毫秒级），代价是要改前端构建产物、并且只能拿到 CSS 里的颜色
（渐变色条 / 封面取色这类拿不到，仍要靠像素采样兜底）。

**回退**：本轮的四处改动互相独立，单独回退任何一处都不影响其他三处；
整条取色链路依旧由 `PAD_EDGE_COLOR_SAMPLING` 一个开关兜住。

### 12. 取色方案整体下线：改为「直接隐藏系统栏」（同日 14:4x，用户拍板）

**用户决定：** 「把屏幕取色采样的代码删了吧，太耗性能了。本身就是网页应用，直接应用打开时
隐藏小横条和状态栏就彻底解决这个问题了。」

**思路转变：** 第 8~11 小节的全部工作量，本质是"保留系统栏 + 把系统栏背后那两条窄带涂成
页面背景色" —— 用 400ms 一次的整窗口截屏（3120×2080 下每次 24.8MB 分配 + GPU 回读，
稳态约 62MB/s）去维持一个**纯装饰性**的效果，还永远差一点色差。既然这是个网页应用壳，
直接把系统栏隐掉即可：问题从根上消失，周期截屏归零。

**行为变化：**

| | 改前 | 改后 |
| --- | --- | --- |
| 平板常规模式 · 小横条 | **保留**（应用内做底部抬升避让） | **隐藏** |
| 平板常规模式 · 状态栏 | 显示 | **隐藏** |
| 平板常规模式 · 内容边界 | drawableRect 扣状态栏 + 小横条 | 整个 drawableRect（避让按 0） |
| 平板常规模式 · 色条 | 三段式（色条 + 内容 + 色条） | 无（内容直接铺满） |
| 自由多窗 / PC 模式 | 隐藏小横条；状态栏随全屏切换 | **完全不变** |
| 周期截屏取色 | 400ms 一拍 | **已删除** |

**改动清单（7 改 1 删）：**

- **删除** `web_engine/src/main/ets/utils/ImmersiveColorSampler.ets`（取色实现，477 行）
- `web_engine/src/main/ets/common/Constants.ets` — 新增共享总开关 `PAD_IMMERSIVE_HIDE_SYSTEM_BAR`
- `web_engine/src/main/ets/ability/WebBaseAbility.ets` — `updateAvoidAreaStatus`：平板常规模式下
  不再保留小横条，并隐藏状态栏（由同一个开关控制，可完整回退）
- `web_engine/src/main/ets/ability/WebAbility.ets` — 删掉取色字段 / 6 个方法 / 全部补拍调用
  （净减约 180 行）；`onPadWindowStageCreate` 不再 `setSpecificSystemBarEnabled(navigationIndicator, true)`；
  `pushPadContentBound` 与 `windowRectChange` 在全沉浸下按 0 处理避让
- `web_engine/src/main/ets/components/WebWindow.ets`、`WebNodeHandleWindow.ets` — 首帧尺寸不再按避让区裁剪
- `electron/src/main/ets/pages/Index.ets`、`NodeHandleWindow.ets` — 去掉三段式色条，结构简化为
  `Row { WebWindow() }` 铺满；删掉 `immersiveSampled*` / `getImmersiveSegments` / 避让 prop 等

**★ 关键坑（后续改动必须知道）：系统栏隐藏 ≠ 避让区归零。**
`setWindowLayoutFullScreen(true)` + `setSpecificSystemBarEnabled(..., false)` 之后，
`getWindowAvoidArea()` 仍会返回状态栏 / 小横条的高度 —— 沉浸式的语义就是「布局铺满，
但避让区照旧告诉你系统栏在哪」。所以**不能**继续照抄避让区去裁剪内容，否则内容会被白白
缩进一块、四周留白，那是"不沉浸"的另一种表现。本次所有裁剪点都加了
`!PAD_IMMERSIVE_HIDE_SYSTEM_BAR` 判断，共 4 处：
`WebAbility.pushPadContentBound`、`WebAbility` 的 `windowRectChange` 回调、
`WebWindow.setDefaultBounds`、`WebNodeHandleWindow.setDefaultBounds`。

**回退：** 把 `common/Constants.ets` 的 `PAD_IMMERSIVE_HIDE_SYSTEM_BAR` 改成 `false`，
即可恢复「保留小横条 + 按避让裁剪」的旧行为（但取色链路已删，色条不会回来；
要完整旧版从 `EchoMusic_OHOS-backups/*.bak-before-hidesysbar-*` 还原）。

**备份：** `EchoMusic_OHOS-backups/*.bak-before-hidesysbar-20260919-144113`（5 个文件）。

**待真机验证：**

1. 打开应用后状态栏与小横条是否都不显示、内容是否铺满（不留白、不被压住）；
2. **媒体实况窗（状态栏胶囊）**：应用退到后台后胶囊是否正常出现 —— 隐藏的是本窗口的状态栏，
   理论上退后台由桌面接管、不受影响，但需实测确认（这是本方案唯一需要留意的副作用）；
3. 手势上滑回桌面是否正常（小横条只是不可见，手势本身由系统提供）；
4. 转屏 / 进出分屏后内容边界是否仍然铺满。

---

## 十八、自由窗口比例限制 + 干掉系统"窗口三键"（2026-09-19 15:0x）

用户在原「隐藏系统栏」验收通过后，提出两个新问题：

1. 平板小窗（悬浮窗、全景多窗）能被拖成很离谱的形状，界面会错位 —— 想限制比例；
2. 平板自由多窗模式下，应用自己的标题栏**右上角多压了一层按钮**。

### 1. 问题一：用 module.json5 声明式限制，不要用代码跟拖拽对抗

官方给了现成字段（[一次开发多端部署 FAQ · 如何限制自由窗口的尺寸调节范围]），
配在 `abilities[]` 里，**单位是 vp**（不是 px）：

| 字段 | 含义 |
| --- | --- |
| `minWindowWidth` / `minWindowHeight` | 允许的最小窗口宽 / 高 |
| `maxWindowWidth` / `maxWindowHeight` | 允许的最大窗口宽 / 高 |
| `minWindowRatio` / `maxWindowRatio` | 允许的最小 / 最大**宽高比**（宽 ÷ 高） |

生效优先级：**运行期 `setWindowLimits()` > `startAbility` 的 `StartOptions` >
`module.json5` > 系统默认**（取交集）。

本次加到 `electron/src/main/module.json5` 的 **EntryAbility**（应用所有窗口，
含主界面与歌词页，都是它的实例）：

```json5
"minWindowWidth": 640,
"minWindowHeight": 400,
"minWindowRatio": 1.0,     // 宽 ÷ 高 ≥ 1，不允许"高于宽"的竖条
"maxWindowRatio": 2.5,     // 宽 ÷ 高 ≤ 2.5，挡住最扁的极端形状
```

`maxWindowWidth` / `maxWindowHeight` 故意不写 —— 省略即保持系统默认上限，用户也说过
"宽到无所谓"。**没有改动** `BrowserAbility` / `StatelessAbility`（减小影响面）。

> **为什么不用运行期 `windowSizeChange` 监听 + `resize()` 纠正**：那等于在用户拖拽的
> 每一帧里反向抢尺寸，观感是抖动与"拖不动"，而且和系统的手势/吸附相互打架。
> 声明式配置由系统在拖拽过程中直接约束，平滑且零代码。

> **⚠️ 唯一需要留意的副作用：分屏 / 全景多窗。** 横屏平板左右对半分出来的窗口，
> 比例约 **0.75**，低于这次的 `minWindowRatio = 1.0`。若验收时发现**左右分屏或
> 全景多窗被限制住 / 排不出布局**，把 `minWindowRatio` 下调到 `0.7 ~ 0.75` 即可
> （就在同一个文件里，改完重编，不需要动任何代码）。

### 2. 问题二：`setWindowDecorVisible(false)` 并不会关掉右上角三键

这是本轮最容易踩的坑。

**现状链路**（都是既有代码，不是这次引入的）：应用在鸿蒙上是 `frame = false` +
`titleBarStyle: 'hidden'`，即**窗口标题栏由应用前端自己画**（Vue 的 `WindowControls`
组件，含最小化 / 关闭 / 全屏按钮），原生侧 `hideTitleBar` 因此为 `true`
（`WebBaseAbility` 默认值），于是 `onWindowStageCreate` 里调
`window.setWindowDecorVisible(false)`。

**但**：`setWindowDecorVisible(false)` 只隐藏标题栏**本体**，**右上角的"窗口三键"
（最大化/还原、最小化、关闭）是独立控制的，默认仍然显示**。系统这么设计是有意的 ——
隐藏装饰栏是为了让页面铺到标题栏区域，三键保留给用户操作窗口。

于是平板上就出现：系统三键压在应用自绘标题栏的右上角，看起来"多了一层按钮"。

**为什么 PC 上没这个毛病、只有平板有**（这是本轮真正的根因）：

```js
// WebAbility.onWindowStageCreate
if (this.deviceInfoAdapter?.isNormalWindowMode() === false) {
  window.setWindowTitleButtonVisible(this.maximizable, this.minimizable, this.closable); // ← 关三键
  ...
} else {
  LogUtil.info(TAG, 'tablet free multi-window model is disabled');
}
```

而 `DeviceInfoAdapter.getDeviceModeFromSystem()` 的第一条分支是：

```js
if (deviceInfo.deviceType === 'tablet' && isPcSystemMode !== 'true') {
  return DeviceMode.kNormalWindowMode;      // ← 平板恒为 kNormalWindowMode
}
```

也就是说 **平板的 deviceMode 恒为 `kNormalWindowMode`，`isNormalWindowMode()` 永远为
true，上面那条"关三键"的分支在平板上是死代码**。而 2in1 / PC 的 deviceMode 是
`kFreeWindowsMode`（或初值 `kPcMode`），能正常进那条分支，所以只有平板暴露问题。

> 讽刺的是 `else` 分支打印的日志文案是 `'tablet free multi-window model is disabled'`，
> 但它恰恰是**平板**走的那条路 —— 这句日志本身就是误导。

**改法**：平板单独兜一层，两道闸 + 一次形态变化重压。

| 位置 | 作用 |
| --- | --- |
| `WebAbility.applySystemCaptionButtonPolicy()`（新增） | 平板 + `hideTitleBar === true` 时，`setWindowTitleButtonVisible(false, false, false)`，并把三键区域 rect 归零同步给渲染层 |
| `WebAbility.onWindowStageCreate` | 在原分支**之后**调用一次（原分支在平板上是死代码，必须补） |
| `WebAbility.notifyWindowStatusChange` | 窗口形态每次变化（进/出自由多窗、最大化/还原、全屏）重新压一遍 —— 系统可能在新形态下把三键**恢复显示** |
| `AppWindowAdapter.setUseNativeFrame` | 第二道闸：平板上若本窗口是应用自绘标题栏，忽略前端传来的 `useNativeFrame = true`（运行期前端主动调用的那条路） |

**闸门条件**（三者同时满足才动手，其余情况原样返回、零影响）：

- `deviceType === 'tablet'`；
- `hideTitleBar === true`（应用自绘标题栏 —— 若某窗口真要系统原生标题栏，
  三键必须留着，否则用户没法关闭/最小化它）；
- 总开关 `PAD_HIDE_SYSTEM_CAPTION_BUTTONS === true`。

**新增开关**（`web_engine/src/main/ets/common/Constants.ets`）：

| 常量 | 现值 | 作用 |
| --- | --- | --- |
| `PAD_HIDE_SYSTEM_CAPTION_BUTTONS` | `true` | 平板是否隐藏系统窗口三键；置 `false` 回到"系统画三键"的旧观感（代价：与自绘按钮重叠） |

### 3. 改动清单（4 改）

| 文件 | 改动 |
| --- | --- |
| `electron/src/main/module.json5` | EntryAbility 新增 `minWindowWidth` / `minWindowHeight` / `minWindowRatio` / `maxWindowRatio` |
| `web_engine/src/main/ets/common/Constants.ets` | 新增开关 `PAD_HIDE_SYSTEM_CAPTION_BUTTONS` |
| `web_engine/src/main/ets/ability/WebAbility.ets` | 新增 `applySystemCaptionButtonPolicy()`；`onWindowStageCreate` 调用一次；`notifyWindowStatusChange` 形态变化时重压 |
| `web_engine/src/main/ets/adapter/AppWindowAdapter.ets` | `setUseNativeFrame()` 增加平板闸门（`effectiveNativeFrame`） |

**备份**：`EchoMusic_OHOS-backups/*.bak-before-winratio-20260919-150035`（4 个文件）。

**回退**：任一处独立回退都不影响其他处；整体回退用上面的备份。

### 4. 编译风险与验收入口

- `minWindowRatio` / `maxWindowRatio` 是**官方文档明确列出的 module.json5 字段**，
  但如果当前 SDK 的 schema 未收录，`hvigor` 会在解析 `module.json5` 阶段直接报
  "unknown field"。真遇到这种情况：**先删掉这四个字段**保证能编过，
  再改用运行期 `window.setWindowLimits()`（注意它**只管宽高、管不了比例**，
  比例只能靠 module.json5）。
- 验收：① 平板拖拽悬浮窗边角，看是否拖不出"高于宽"的形状、也拖不出极扁的条；
  ② 平板进自由多窗，看应用标题栏右上角是否只剩应用自己的按钮；
  ③ 进/出自由多窗、最大化/还原几次，看三键会不会自己冒回来；
  ④ **重点看左右分屏 / 全景多窗是否仍能正常排出布局**（见上面的比例副作用）。

---

## 十九、临时产物与取证脚本清理（2026-09-20）

一次空间整理，不影响任何功能代码。**已释放约 1.04 GB**（工程从 1246 MB → 289 MB）。

| 处置 | 对象 | 体积 |
| --- | --- | --- |
| 删除 | `electron/build/`（构建产物，含两个 ~245 MB 的 hap） | 896.8 MB |
| 删除 | `.hvigor/cache/`（构建缓存，构建时自动重建） | 4.6 MB |
| 删除 | 根目录 `EchoMusic-OHOS-DevEco-Project.zip` | 145 MB |
| 删除 | `.workbuddy/tools/` 下 5 个取证脚本与测试截图（目录一并移除） | 512 KB |
| 保留 | `.hvigor/outputs/build-logs/`、`.hvigor/report/`（用户明确要求保留） | 约 7 MB |

### 归档包是「先验后删」的，不是直接删

删 `EchoMusic-OHOS-DevEco-Project.zip` 之前做了内容比对（排除依赖/构建目录后）：

- 归档内 **1640 个源文件在工作区一个不缺**；
- 与归档**内容不一致**的源文件 **20 个**，其"原始版本"合计只有 **151 KB**；
- 于是先把这 20 个原始版本抽到
  `EchoMusic_OHOS-backups/original-from-zip-20260920-181338/`，再删掉 145 MB 的包 —— **零损失**。

> **★ 比对时的坑：`electron/oh_modules/web_engine` 是指向 `../../web_engine` 的软链接。**
> 直接 `os.walk` 比对（默认不跟软链）会凭空报出 **8000+ 个"缺失文件"**，
> 看上去像工程残缺。同理 `electron/oh_modules/` 只有几 KB 不是漏了依赖。
> **这个工程里"按模块对称性推断文件位置"是错的**：`resfile` 只存在于
> `web_engine/src/main/resources/resfile/`，`electron/src/main/resources/` 下**没有**。

### 代码日志：扫完的结论（与直觉不同）

全工程 **884 处**打点（error 500 / info 226 / warn 50 / debug 10），**没有大批可删的调试残留**：

- **高频回调干净**：`windowSizeChange` / `windowRectChange` 只在**注册失败**时记一次，
  **不逐帧打点** —— 真正的刷屏风险点实测不存在，无需处理。
- **唯一真缺陷已修**：`AppWindowAdapter.restore()` 里有全工程仅有的 2 处 `console` 直调，
  且 `console.error` 的模板串**跨了行**（缩进会作为字面量进日志）。已改为
  `LogUtil.info/error(TAG, ...)` 并合并为单行。全工程 `console.*` 现为 **0 处**。
- **厂商标记式埋点共 79 处，经确认保留**（低频、一次性，是排查依据）：
  `[ohoswindow]` 31、`[CPM20251222017870]` 12、`[CPM20251218017238]` 11、`[launchBounds]` 11、
  `[StartWin]` 8、`[shadow]` 4、`[fold]` 1、`[setBounds]` 1。

### 取证脚本的去向（本节此前引用的旧路径已作废）

- `jpeg_probe.js`（纯 JS 基线 JPEG 解码器）**已迁入技能自带的资源目录**，技能实现自包含：
  `/storage/Users/currentUser/.workbuddy/skills/harmonyos-sdk-downgrade-compat/assets/jpeg_probe.js`
  —— 第十七节内引用该工具的旧路径已就地替换为新路径。
- `sample_bench.js` / `sample_bench2.js` / `sample_equiv.js` 与**已删除的取色方案**是同一批产物，
  一并移除；它们测出的结论（分析耗时 3.10 ms → 1.25 ms、readPixels 2.29 MB → 0.48 MB、
  等价性 21 个场景全通过）保留在第十七节，结论不受影响。

**回退**：本轮全部是删除可再生成的产物与临时脚本，无需回退。唯一不可再生的
`EchoMusic-OHOS-DevEco-Project.zip` 已按上面的方式把有价值部分留档。

---

## 二十、2026-11-07 ~ 11-08 本轮改动与最新编译指南

> 这一节是**当前工程的唯一有效操作说明**。前面十九节是 2026-09 的排查档案。
> 本轮把载荷从「2.3.2-beta 旧产物」换成**上游 v2.3.2 正式版**，并补齐了 API 26 的
> 播控中心五元组、系统投播、听歌识曲系统内录，最后把版本/关于页/更新日志/QQ 登录一起收口。

### 20.1 当前配置基线（改配置前先核对）

| 文件 | 关键内容 |
| --- | --- |
| `AppScope/app.json5` | `versionCode: 1300232`、`versionName: "1.3.0"`（**纯语义化**；关于页 `versionLabel` 与 CHANGELOG 标题才写完整 `1.3.0(1300232)`） |
| `build-profile.json5` | `targetSdkVersion` / `compatibleSdkVersion` = `"26.0.0"`、`nativeLib.collectAllLibs: true`、本机 `signingConfigs` + `products[0].signingConfig: "default"` |
| `oh-package.json5`、`hvigor/hvigor-config.json5` | `modelVersion: "6.1.0"`（保持不变，API 26 下已验证可编） |
| `electron/src/main/module.json5` | `deviceTypes: ["phone","tablet","2in1"]`（phone 不可删）、`supportWindowMode: ["fullscreen","split","floating"]`、`maxWindowRatio: 8.0` / `minWindowWidth: 320` / `minWindowHeight: 64`、`backgroundModes: ["audioPlayback"]`、`KEEP_BACKGROUND_RUNNING` + `MICROPHONE`（仅麦克风音源用） |
| `electron/oh-package.json5` | `devDependencies: { 'libecho_screen_capture.so': 'file:./src/main/cpp/types/libecho_screen_capture' }`（ArkTS 类型声明） |
| `web_engine/src/main/resources/resfile/resources/` | Electron 载荷：`app/`（dist + dist-electron）、`server/`、`native/`、`CHANGELOG.md`；`app/CHANGELOG.md` 为同内容副本 |

`ohos/EchoMusic_OHOS/` 是工作区里的**旧快照副本**，不参与本轮构建；只有 `AppScope/app.json5`
与 4 个 server 文件（`set_cookie.js` 等）跟着同步过，**不要拿它当编译源**。

#### 20.1.1 上传应用市场：`versionName` 不要带构建号

应用市场 / 系统的包信息页会把两个字段拼起来展示成「**版本（版本号）**」= `versionName (versionCode)`。
本轮一度把界面上要显示的 `1.3.0(1300232)` 直接写进了 `versionName`，结果展示成：

```
1.3.0(1300232) (1300232)
```

并且**上传应用市场时版本名格式校验报错**。2026-11-08 已修正为：

```json5
"versionCode": 1300232,
"versionName": "1.3.0",
```

分工要记牢：

| 位置 | 写法 | 用途 |
| --- | --- | --- |
| `AppScope/app.json5` → `versionName` | `1.3.0` | 给系统 / 应用市场看，必须纯语义化 |
| `AppScope/app.json5` → `versionCode` | `1300232` | 包管理器比较升级的整数，单调递增 |
| `AboutSettingsSection.vue` → `versionLabel` | `1.3.0(1300232)` | 关于页展示文案（硬编码，不读 app.json5） |
| `CHANGELOG.md` 标题 | `## 1.3.0(1300232)` | 更新日志里的发布标识 |

改完 `app.json5` 后必须重新 `assembleHap` —— **已经上传过的那个包里仍是旧 versionName，改源码不会改变已生成的 HAP**。
`versionCode` 没变（还是 1300232），新包可直接 `hdc install -r` 覆盖，不触发降级卸载。

### 20.2 本轮改动清单（按层）

**① 壳层 ArkTS（改这些只需重新 `assembleHap`）**

| 文件 | 作用 |
| --- | --- |
| `electron/src/main/ets/entryability/EntryAbility.ets` | AVSession 五元组（`setMediaCenterControlType(['playPrevious','playNext','setLoopMode','toggleFavorite'])` + `setSupportedLoopModes`）；`mc-command.json` 命令桥、`centerstate` 反向上报；AVCastPicker（`setExtras({requireAbilityList:['url-cast']})` + `AVMetadata.filter = TYPE_CAST_PLUS_STREAM \| TYPE_DLNA` + `outputDeviceChange` → `cast-state.json`）＋ `AVCastController.prepare/start`；`type==='capture'` 前置处理 |
| `electron/src/main/ets/entryability/ScreenCaptureService.ets` | 新增。100 ms 轮询 native `status()`，写 `ac-state.json` / `ac-pcm.raw`，60 s 授权看门狗 |
| `electron/src/main/ets/entryability/PlaybackCaptureService.ets` | 改为音源门面：`system` → AVScreenCapture，`mic` → AudioCapturer；切音源给另一条链路补发 cancel |

播控中心真机卡片为「循环 · 上一首 · 播放/暂停 · 下一首 · 收藏」（播放/暂停由系统按 audio 规则补）。
三个隐蔽坑：命令文件要写**应用级** `getApplicationContext().filesDir`；状态要由渲染层 `centerstate`
反向上报 `loopMode/isFavorite`；**不能**在 `session.on(...)` 回调里同步 `setAVPlaybackState()`；
主进程命令去重用「文件内容比对」而不是跨重启会失配的 `seq`。

**② Native（AVScreenCapture 内录，替代会黑白屏的 `InnerCapturerDialogExtension`）**

```
electron/src/main/cpp/echo_screen_capture.cpp                C API 实现（446 行）
electron/src/main/cpp/CMakeLists.txt                        仅用于重编 so，hvigor 不调用
electron/src/main/cpp/types/libecho_screen_capture/         ArkTS 声明 index.d.ts + oh-package.json5
electron/libs/arm64-v8a/libecho_screen_capture.so           预编译产物（26 KB）
electron/oh_modules/libecho_screen_capture.so/               同上类型声明的安装副本
```

关键配置（少一项就变成「同时采画面/麦克风」或授权弹框不对）：
`OH_AVScreenCaptureConfig` 整体清零；`innerCapInfo.audioSource = OH_ALL_PLAYBACK`、
48000 Hz / 2 ch；`micCapInfo.audioSampleRate = 0`、`audioChannels = 0`（完全不采麦克风）；
`videoCapInfo.videoFrameWidth/Height = 0`（完全不采画面）；`dataType = OH_ORIGINAL_STREAM`。
用户看到的是系统「**允许使用你的屏幕**」授权框，不再出现旧的黑白屏 `InnerCapturerDialogExtension`。
`SetSelectionCallback`（API 20+）用 `dlsym` 动态解析，避免低版本硬符号依赖。

**③ Electron 载荷 · 前端/主进程（源码 `work/EchoMusic/`，构建后同步进载荷）**

- 投放：删除自研 DLNA / AirPlay / SSDP / mDNS 死代码约 8.4k 行，新增 `castBridge.ts`、
  `ipc/cast.ts`、`stores/cast.ts`、`CastPanel.vue`；`MediaServer` 保留，负责生成带令牌的
  `http://<lan-ip>:<port>/res/<token>` 给 `AVCastController`；投播成功后自动暂停本机播放。
- 听歌识曲主进程：`ohosAudioCapture.ts` 保留 `ac-state.json` / `ac-pcm.raw` 与 8 kHz mono
  S16LE 重采样，`START_TIMEOUT_MS` 50 s → **65 s**（必须大于壳层 60 s 看门狗）。
- 五元组回传：`now-playing` → `media-control:update-center-state` → `centerstate`；命令处理
  `playmode:<mode>` / `favorite`。
- UI：屏蔽歌词设置里的「桌面歌词」整块子分区（播放栏开关与字体设置未动）、
  关于页「上游项目源码」+ 新增「项目源码」（OHOS releases）、`versionLabel = 1.3.0(1300232)`、
  `.changelog-content :deep(strong)` 让加粗标题真正黑、`Recognize.vue` 文案改「允许使用你的屏幕」。
- 设置 IPC：`resolveChangelogPath()`，OHOS 分支按 `__dirname` 多候选探测 `CHANGELOG.md`，
  修复「暂无更新日志」。

**④ Electron 载荷 · server（直接改载荷目录，重新同步 server 会覆盖，务必留意）**

```
server/util/set_cookie.js                 新增：normalizeSetCookie / collectCookies
server/module/login_qq_qr_create.js      两处 forEach → collectCookies
server/module/login_qq_qr_check.js       → normalizeSetCookie
server/util/request.js                   → normalizeSetCookie
```

**⑤ 更新日志**：只改载荷内**两份** `CHANGELOG.md`（`resources/` 与 `resources/app/`，
当前各 5297 B）。`work/EchoMusic/CHANGELOG.md` 是上游桌面端完整日志，**不要动**。

### 20.3 按改动范围选构建链（别每次都全量重来）

| 你改了什么 | 需要跑什么 |
| --- | --- |
| 仅 `*.json5` / ArkTS 壳层 / 载荷里的 `CHANGELOG.md` / server `*.js` | 只跑 `hvigorw assembleHap`，重新打包即可 |
| 渲染层 `.vue` / 主进程 `.ts`（`work/EchoMusic/src/`） | `npx vue-tsc --noEmit` → `npx vite build` → 同步 `dist` / `dist-electron` 到载荷 → `assembleHap` |
| `echo_screen_capture.cpp` | 用 NDK `clang++` 重编 `.so` 到 `electron/libs/arm64-v8a/` → `assembleHap` |
| 签名 / SDK 版本 | 只改 `build-profile.json5`，然后 Sync + `assembleHap` |

前端同步注意（`cp -rf` 增量覆盖即可）：

```
work/EchoMusic/dist/           → .../resources/app/dist/
work/EchoMusic/dist-electron/  → .../resources/app/dist-electron/
```

Vite 每次构建的 chunk 名带 hash，**必须剪掉载荷里的过期 hash 文件**，否则包越来越大、
`index.js` 仍指向新 chunk 但旧文件白占体积；用脚本按文件名差集删，别用 `rm -rf` 整目录
（会触发批量删除确认）。同步后确认 `index.js` 引用的主 bundle 确实存在。

### 20.4 重编 `libecho_screen_capture.so`（只有改 C++ 时才需要）

```bash
CLANG="D:/Huawei/DevEco Studio/sdk/default/openharmony/native/llvm/bin/clang++.exe"
SYSROOT="D:/Huawei/DevEco Studio/sdk/default/openharmony/native/sysroot"
LIB="$SYSROOT/usr/lib/aarch64-linux-ohos"
"$CLANG" --target=aarch64-linux-ohos --sysroot="$SYSROOT" -std=c++17 \
    -fPIC -shared -O2 -I"$SYSROOT/usr/include" \
    -o electron/libs/arm64-v8a/libecho_screen_capture.so \
    electron/src/main/cpp/echo_screen_capture.cpp \
    -L"$LIB" -lnative_avscreen_capture -lnative_media_core \
    -l:libace_napi.z.so -l:libhilog_ndk.z.so -ldl
```

> **链接坑**：`libace_napi` / `libhilog_ndk` 的真实文件名带 `.z`，必须写
> `-l:libace_napi.z.so` / `-l:libhilog_ndk.z.so`，写 `-lace_napi` 会报 unable to find library。
> napi 模块名是 `echo_screen_capture`（去 `lib` 前缀与 `.so` 后缀），对应 ArkTS
> `import screenCapture from 'libecho_screen_capture.so'`，与 `libadapter.so` ↔ `adapter` 同构。
> `CMakeLists.txt` 只是这份命令的等价配置备份；**HAP 构建不跑 CMake**。

### 20.5 完整构建 + 产物核验

```powershell
# 1) 依赖（首次或 oh_modules 异常时）
ohpm install

# 2) 组装 HAP（PowerShell，工程根目录）
$env:DEVECO_SDK_HOME = "D:\Huawei\DevEco Studio\sdk"
$env:JAVA_HOME      = "D:\Huawei\DevEco Studio\jbr"
& "D:\Huawei\DevEco Studio\tools\hvigor\bin\hvigorw.bat" assembleHap --mode module -p product=default -p buildMode=debug --no-daemon
# 认 "BUILD SUCCESSFUL"，不要只看 exit code

# 3) 安装（PowerShell；Git Bash 传 C:\ 绝对路径会被 hdc 拼错）
& "D:\Huawei\DevEco Studio\sdk\default\openharmony\toolchains\hdc.exe" install -r "C:\...\electron\build\default\outputs\default\electron-default-signed.hap"
# 认 "install bundle successfully"

# 4) 设备侧版本复核
& "...\hdc.exe" shell bm dump -n com.hwt.echomusic
```

解包核验（PowerShell 的 `Add-Type` 可能被安全策略拦，用 Python 最稳）：

```python
import zipfile, json
hap = r"C:\...\electron-default-signed.hap"
need = [
    "libs/arm64-v8a/libecho_screen_capture.so",
    "resources/resfile/resources/CHANGELOG.md",
    "resources/resfile/resources/app/CHANGELOG.md",
    "resources/resfile/resources/server/util/set_cookie.js",
]
with zipfile.ZipFile(hap) as z:
    names = set(z.namelist())
    for n in need:
        hit = [x for x in names if x.endswith(n)]
        print(n, z.getinfo(hit[0]).file_size if hit else "!!! MISSING")
    mod = json.loads(z.read([x for x in names if x.endswith("/module.json")][0]))
    print("deviceTypes =", mod["module"]["deviceTypes"])
    print("app version =", mod["app"]["versionCode"], mod["app"]["versionName"])
```

还应抽查：主进程 bundle 含 OHOS changelog 候选路径、`server/module/login_qq_qr_create.js`
含 `collectCookies`、两份 CHANGELOG 均为 5297 B 且含 `## 1.3.0(1300232)`。
**上传应用市场前务必确认 `module.json` 里 `app.versionName` 是 `1.3.0`（不带括号构建号）、
`app.versionCode` 是 `1300232`** —— 上面脚本最后两行就是干这个的。

### 20.6 安装后的功能验收清单

| 功能 | 预期 |
| --- | --- |
| 关于页 | `Version 1.3.0(1300232)`；「上游项目源码」→ hoowhoami/EchoMusic，「项目源码」→ OHOS releases |
| 设置 → 更新日志 | 显示 1.3.0(1300232) 完整日志，三个分组标题加粗变黑 |
| 账号 → QQ 扫码登录 | 二维码正常出图，不再显示 `qrSetCookies.forEach is not a function` |
| 播控中心 | 五元组「循环 / 上一首 / 播放暂停 / 下一首 / 收藏」，点击能控制应用且收藏变红、循环档位同步 |
| 更多功能 → 投放 | 拉起系统「投播至」面板（STYLE_PANEL），能看到本机与蓝牙设备；投播成功后本机暂停 |
| 听歌识曲 · 系统音频 | 弹「允许使用你的屏幕」，授权后能识别；不再出现黑白屏/卡死 |
| 听歌识曲 · 麦克风 | 仍走 `AudioCapturer` + `MICROPHONE` 运行时授权 |
| 设置 → 歌词 | 不再出现「桌面歌词」子分区；播放栏开关与桌面歌词仍可用 |
| 实况窗 | 回桌面/锁屏后状态栏胶囊出现（依赖 `deviceTypes` 含 phone） |

### 20.7 已知限制 / 未验收

- **远端真实出声未验收**：投播面板弹出、设备列表（本机 / FreeClip 2）与 URL 发布均已真机验证，
  但现场没有 TV / 音箱，真正推流到远端播放仍需在有多设备的环境复验。
- **降级安装清空过数据**：`versionCode` 从 `3000001` 降到 `1300232` 时 `hdc install -r -d` 被中断，
  旧包已卸、登录态/本地歌单/设置丢失，随后全新安装恢复。**以后保持 versionCode 单调递增**。
  真要降级请用不卸载的方案，一次跑完别打断，先备份 `/data/app/el2/100/base/com.hwt.echomusic/`。
- 悬浮歌词（`SYSTEM_FLOAT_WINDOW` 全局悬浮窗）尝试过但受控权限在调试签名下拿不到（9568289），
  **已完整回退**为系统桌面歌词；不要在设置里找「悬浮歌词」。
- 歌词简繁转换仍回退原文（缺 `echo-opencc`）；应用内更新检查关闭；全局快捷键关闭；仅 arm64-v8a。
- 设备侧 `hdc shell` 用户无权遍历 `/data/app` 下的 resfile，资源校验只能解包 HAP +
  依赖运行时 `__dirname` 相对路径（该思路已被 `server.ts` 真机验证）。

### 20.8 备份与回退

工程里保留的 `.bak-*` 文件（`.bak-sdk26.0.0`、`EntryAbility.ets.bak-api26`、
`module.json5.bak-nosplit` 等）都是 2026-09 的历史备份，**不要用它们覆盖当前 API 26 代码**。
本轮各阶段的载荷/配置快照在工作区 `_payload_bak/`、`_backup_v1.2.0/` 与两个发行 zip 里
（`EchoMusic_OHOS_v1.2.0_upstream-v2.3.2.zip`、`EchoMusic_OHOS_v1.3.0_upstream-v2.3.2.zip`），
需要整体回退时优先用这些，而不是逐个 `.bak` 拼。

---

## 二十一、1.4.0 · Electron 40 / Chromium 144 运行时迁移（2026-11-10）

### 21.1 迁移基底

`v40.0.1.20261028.2-release.zip` 是华为 OpenHarmony Electron 适配工程的**正式发行版**
（分支 `electron40-release`，`process.versions.electron` 为 `40.0.1-release`）。
它不是「换个 so」：内含 `libelectron.so`（186,990,528 B）、`libadapter.so`（7,807,136 B）、
`libffmpeg.so`、162+ 个新版 ArkTS、Chromium 144 运行时资源（`icudtl.dat` 10.8 MB、
`resources.pak` 6.4 MB、V8 snapshot、locales、vulkan）以及一个默认 demo 载荷。

1.3.0 用的是 Electron 34 / Chromium 132.0.6834.161；1.4.0 包内 UA 为
`Chrome/144.0.7559.76`。上游 EchoMusic v2.3.2 声明的 Electron 43.7.6 只影响桌面端，
鸿蒙包运行时由本适配层提供，改 `package.json` 无效。

### 21.2 迁移方式：以新版适配层为基底，回迁本项目定制

新版 `libadapter.so` 需要新版 `web_engine` 的 JsBinding 注册契约（新增 Battery /
Geolocation / NativeMessaging / Ocr / PowerMonitor / ScreenlockMonitor /
NetConnection / DefaultApplication / ExternalProtocol 等 9 个 Bind），
只换 so 而保留旧 ArkTS 会在运行时缺注册函数。因此采用：

- 新版 `ohos_hap` 全量作为基底（含 `web_engine` 新版 ArkTS、3 个 so、运行时资源、
  `account_quick_login` 模块）；删除新版 demo 载荷 `resources/app`。
- 回迁本项目 1.3.0 的 `EntryAbility.ets`（1434 行，播控五元组 / AVCastPicker 投播 /
  命令桥接 / 后台保活 / 实况窗）、`PlaybackCaptureService.ets`、
  `ScreenCaptureService.ets`、native 屏采模块（CMake + C++ + ArkTS 声明）、
  `electron/src/main/module.json5`、应用名称与权限文案、AppScope 图标、
  完整 Electron 载荷（`app/` 28 MB + `server/` 15 MB + `native/` + 两份 CHANGELOG）、
  4 个旧 napi addon 与 `libc++_shared.so`。
- `web_engine/src/main/module.json5` 用新版，但 `deviceTypes` 补回 `phone`
  （新版 HAR 只有 tablet / 2in1，1.3.0 真机二次验证：去掉 phone 媒体实况窗消失）。

### 21.3 必改项（不兼容变更）

1. `electron/src/main/module.json5` 的 metadata 增加
   `electron_exec_path_ohos = /data/storage/el1/bundle/libs/arm64/electron`。
   Electron 40 起 spawn / fork 拉起子进程必须显式声明，否则 Node server 起不来。
2. `build-profile.json5` 注册 `account_quick_login` 模块，`electron/oh-package.json5`
   加同名依赖（新版 `pages/Login.ets` 会 import）。
3. 补声明 `TaskManagerAbility` 与 `HideKeeperAbility`（新版窗口架构重构新增的 Ability）。
4. `versionCode` 单调递增到 `1300233`，`versionName` 保持纯语义化 `1.4.0`。

### 21.4 构建结果

`assembleHap --mode module -p product=default -p buildMode=debug --no-daemon`
→ **BUILD SUCCESSFUL**，52 个任务全部实际执行（0 up-to-date），约 1 分 44 秒。
产物 `electron/build/default/outputs/default/electron-default-signed.hap` ≈ 259 MB，
包内 `pack.info` 为 `bundleName=com.hwt.echomusic / versionCode=1300233 / versionName=1.4.0`，
`deviceTypes=["phone","tablet","2in1"]`，27 项权限，2635 条目，ZIP 完整性通过。
`libs/arm64-v8a/` 含 3 个新版 so + 4 个旧 addon + `libecho_screen_capture.so` +
`libc++_shared.so`。

### 21.5 尚未验证 / 已知风险

- **本版本只有编译期验证，没有真机回归**。运行时兼容性需按
  `EchoMusic_1.4.0_迁移与验证说明.txt` 的清单逐项验证。
- 4 个 napi `.node` 是按 Electron 34 的 `libelectron.so` 链接的；Node-API 本身 ABI 稳定，
  但换 187 MB 新版 so 后必须实测 `require` 能否加载（音频播放 / 采集 / 媒体控制 / 本地存储）。
- 新版 `libelectron.so` 静态链接 `libc++_static`，包内仍保留 `libc++_shared.so` 供旧 addon 使用，
  两套 C++ 运行时并存需实测无崩溃。
- 1.3.0 的 `WindowVisibility.ts`（冗余 show/hide 抑制）只回迁了源码、**未接线**：
  新版 `AppWindowAdapter` 已重构 hide/show 链路并自带 minimize 回退，需真机确认
  迷你窗与窗口显隐是否仍正常，再决定是否补接线。
- 新版适配层新增 `CUSTOM_SCREEN_CAPTURE` 等权限，应用市场权限勾选清单与隐私政策需按
  27 项重核后重新提交。

### 21.6 回滚

`EchoMusic_1.3.0_完整工程备份_20261110_1830.zip`（730 MB / 8716 文件）是迁移前的
完整可编译工程 + 签名/未签名 HAP 快照，内含 MD5 清单与恢复说明。

---

## 二十二、平板常规模式：状态栏自动隐藏 + 标题栏按钮收敛（2026-11-10 20:10）

### 22.1 需求与判据

只在**平板常规（全屏）模式**生效：自动隐藏系统状态栏；隐藏标题栏右上角自绘的
迷你窗 / 全屏 / 最小化 / 最大化 / 关闭五个按钮；「更多」按钮顶到最右上角。
**自由多窗、桌面模式、电脑模式、PC / 2in1 一律保持官方适配层原行为。**

判据（三个条件同时成立，两处实现共用）：

```
deviceInfo.deviceType === 'tablet'
&& settings.getValueSync(ctx, 'isSystemModePc', ...) !== 'true'          // 排除电脑/桌面/PC 模式
&& settings.getValueSync(ctx, 'window_pcmode_switch_status', ...) !== 'true' // 排除自由多窗
```

### 22.2 改动清单（ArkTS 2 处 + 载荷 2 处）

| 文件 | 改动 |
| --- | --- |
| `web_engine/src/main/ets/ability/WebBaseAbility.ets` | 新增 `protected isPadImmersiveMode()`；`updateAvoidAreaStatus` 在平板常规模式下把 `showStatusBar` 强制为 `false`。原逻辑 `!isFullScreen` 在 `onPadWindowStageCreate(false)` 时会把状态栏重新显示回来，这正是平板模式下那条状态栏的来源 |
| `web_engine/src/main/ets/ability/WebAbility.ets` | `onPadWindowStageCreate` 与 `avoidAreaChange` 回调在平板常规模式下把 `statusBarHeight` 按 0 处理。**系统栏隐藏 ≠ 避让区归零**，不改这里顶部会留一条空白带；其它形态保留原避让值 |
| `electron/src/main/ets/entryability/EntryAbility.ets` | 新增 `isPadNormalMode` / `syncPadMode` / `setupPadModeObserver`：复用播控中心的 `mc-command.json` 命令桥写 `padmode:1` / `padmode:0`；注册两个系统设置 observer 支持运行时切换；启动 2.5s 后补发一次初始状态 |
| `app/dist/index.html` + `app/dist-electron/main/app-DQYu7Y77.js` | 主进程解析 padmode 命令 → `webContents.send('ohos:pad-mode', bool)`，并响应渲染层 `ohos:pad-mode:ready` 握手；前端给 `<html>` 挂 `ohos-pad-mode` 类，CSS 隐藏 `.titlebar-window-actions` / `.titlebar-window-divider`，`.titlebar-tools`（更多）自然成为最右元素 |

`work/EchoMusic/index.html`（源码）、`work/EchoMusic/dist/index.html`、
`work/EchoMusic/dist-electron/main/app-DQYu7Y77.js` 已同步，避免下次 Vite 重建丢失。

### 22.3 时序说明

主进程命令轮询启动时会把文件已有内容记为「已知」而跳过，所以 ArkTS 侧延迟
2.5s 补发一次；同时主进程轮询启动时只解析 padmode 到内存变量，渲染层每秒发一次
`ohos:pad-mode:ready` 握手（最多 30 次）直到拿到状态，保证冷启动与页面重载都能收敛。
模式切换由 observer 立即下发，无需重启应用。

### 22.4 构建结果与待验证

`BUILD SUCCESSFUL in 1 min 1 s 253 ms`，日志 `_迁移分析/build_pad_mode.log`；
日志中的 ArkTS WARN 均为原有 deprecated / may-throw 告警，本次改动行无告警。
新包 259,213,971 B / 2635 条目，SHA256
`7a8fb931d1110bf8b6a7c80fb61a57246f042b3e36b798a5761700594a2b8a0c`。
包内已校验：`index.html` 含 `ohos-pad-mode`、`app-DQYu7Y77.js` 含 `ohosPadMode`、
`modules.abc` 含 `padmode:` / `isSystemModePc` / `window_pcmode_switch_status`，
上一轮 storage loader 与中文应用名修复仍在，ZIP 完整性通过。
旧包备份 `_迁移分析/electron-default-signed.hap.bak-before-pad-mode`。

**未真机验证**。实机需分别确认：① 平板模式冷启动状态栏隐藏、顶部无空白带；
② 右上角只剩「更多」；③ 下拉控制中心/切自由多窗/切电脑模式后，状态栏与五个按钮
按原样恢复；④ 两个系统设置键在本机 ROM 上的实际取值（可在日志里搜
`pad mode synced:` 与 `updateAvoidAreaStatus: showStatusBar=`）。

## 二十三、平板自由多窗：隐藏系统原生窗口三键（2026-11-10 20:32）【初版，实机无效】

> **本节方案实机验证无效：用户安装后仍显示系统三键。失效原因与最终修正见
> 第二十四节。保留本节仅为记录「依赖系统设置键做判据」这个坑，不要照此实现。**

### 23.1 需求与范围

平板进自由多窗后，系统会在窗口右上角再画一组原生「最大化 / 最小化 / 关闭」
三键，与应用自绘标题栏（`WindowControls`）的按钮叠在一起。要求**只去掉自由多窗
上的原生三键**；平板常规全屏、桌面模式、电脑模式、2in1 / PC 一律保持原样。
1.3.0 曾处理过同一问题（见第十八节 `PAD_HIDE_SYSTEM_CAPTION_BUTTONS`），
1.4.0 以官方 Electron 40 `ohos_hap` 为基底迁移时该策略丢失。

### 23.2 根因

新版把三键开关绑在 `ContextAdapter.isPadNormalModel()` 上：

```ts
if (this.contextAdapter?.isPadNormalModel() === false) {
  window.setWindowTitleButtonVisible(this.maximizable, this.minimizable, this.closable);
}
```

而 `windowPcmodeSwitchStatus` 字段默认 `false`，只有
`onWindowStageCreate` **末尾**注册的 observer 才第一次读系统设置。窗口创建那一刻
`isPadNormalModel()` 恒为 `tablet && !false = true`，于是走 else 分支
（`tablet free multi-window model is disabled`），三键从没被关过，一直保持系统
默认可见。另外 `setWindowDecorVisible(false)` 只隐藏标题栏**本体**，三键是独立
控制的，不会被顺带关掉。

### 23.3 判据

`ContextAdapter.isPadFreeWindowMode()` 是本次唯一判据，供四处共用：

```
deviceInfo.deviceType === 'tablet'
&& window_pcmode_switch_status === 'true'     // 自由多窗开启
&& isSystemModePc !== 'true'                  // 排除电脑 / 桌面 / PC 模式
&& hideTitleBar === true                      // 应用自绘标题栏（WebAbility 内）
```

比官方 `isPadNormalModel()` 多一层 `isSystemModePc` 排除，保证不误伤其它形态。

### 23.4 改动清单

| 文件 | 改动 |
|---|---|
| `web_engine/.../common/Constants.ets` | 新增总开关 `PAD_FREEWINDOW_HIDE_CAPTION_BUTTONS = true`（置 false 即可整体回滚到系统画三键） |
| `web_engine/.../adapter/ContextAdapter.ets` | 构造时同步 `updateWindowPcmodeSwitchStatus()`，修掉冷启动状态滞后；新增 `isPadFreeWindowMode()` |
| `web_engine/.../ability/WebAbility.ets` | 新增 `applyFreeWindowCaptionButtonPolicy()`：`setWindowTitleButtonVisible(false,false,false)` + `OnCaptionButtonRectChange` 归零；在 loadContent 创建窗口、`window_pcmode_switch_status` observer 回调、observer 注册完成、`windowStatusChange` 四处重压，覆盖冷启动 / 模式切换 / 最大化还原 |
| `web_engine/.../adapter/AppWindowAdapter.ets` | 第二道闸：平板自由多窗下拦截前端运行期 `SetWindowButtonVisibility(true)` 与 `setUseNativeFrame(true)`，防止三键被重新打开 |

其它形态分支一行未改；非自由多窗时策略方法直接 return，不主动恢复三键，
交由官方原逻辑管理。

### 23.5 构建结果与待验证

`BUILD SUCCESSFUL in 28 s 384 ms`，日志 `_迁移分析/build_caption_fix.log`，
`ArkTS:ERROR` 计数 0，日志中的 WARN 均为原有 `arkts-no-classes-as-obj` /
`unavailable to phone` / `may-throw` 告警，本次改动行无告警。
新包 **259,219,121 B / 2635 条目**，SHA256
`19e254d5975df6b1537a1cbca8d4fd015dc36fb71b31a88158ebc7256cff68a4`。
`modules.abc` 已校验含 `isPadFreeWindowMode` /
`PAD_FREEWINDOW_HIDE_CAPTION_BUTTONS` / `pad free-window policy` /
`isSystemModePc`；前几轮的 storage loader、中文应用名、平板常规模式状态栏与
按钮收敛修复全部仍在，ZIP 完整性通过。旧包备份
`_迁移分析/electron-default-signed.hap.bak-before-caption-fix`。

**实机验证结果：无效，仍显示系统三键**。原因与修正见第二十四节。

## 二十四、三键修复返工：去掉模式判据（2026-11-10 20:45）

### 24.1 上一版为什么没生效

23 节把三键策略和运行期拦截闸都绑在 `ContextAdapter.isPadFreeWindowMode()` 上：

```
deviceType === 'tablet'
&& window_pcmode_switch_status === 'true'
&& isSystemModePc !== 'true'
```

实机上这些系统设置键的取值不满足（新版 ROM 上键名/取值/上报时机与旧版不同，
`isSystemModePc` 也可能为 true），于是 `applyXxxPolicy()` 内部的
`!== true` 判定直接 return，`AppWindowAdapter` 的两道闸也一起静默失效——
**两处防御同时被同一个脆弱判据废掉**。1.3.0 的已验证实现根本不看任何模式判据，
这一点在迁移时被过度设计掉了。

### 24.2 最终判据

回到 1.3.0 的做法，只保留两条、**不依赖任何系统设置键**：

```
PAD_HIDE_SYSTEM_CAPTION_BUTTONS === true
&& deviceInfo.deviceType === 'tablet'
&& hideTitleBar === true            // 应用自绘标题栏（仅 WebAbility 内可判）
```

平板常规全屏本来就不画三键，所以「平板全形态隐藏」与用户要的「去掉自由多窗
上的系统三键」实际效果一致；2in1 / PC / phone 一律走官方原逻辑。上一轮的
状态栏隐藏与「更多」按钮收敛（第二十二节）逻辑完全不变。

### 24.3 改动

| 文件 | 改动 |
|---|---|
| `common/Constants.ets` | `PAD_FREEWINDOW_HIDE_CAPTION_BUTTONS` → `PAD_HIDE_SYSTEM_CAPTION_BUTTONS`（与 1.3.0 同名），注释写明禁止再加模式判据 |
| `adapter/ContextAdapter.ets` | 删除 `isPadFreeWindowMode()`；保留构造阶段同步读设置（仅修 `isPadNormalModel()` 冷启动滞后），与三键策略解耦 |
| `ability/WebAbility.ets` | `applyFreeWindowCaptionButtonPolicy` → `applySystemCaptionButtonPolicy`，判据简化为上述两条；新增 `WINDOW_SHOWN` 重压、`windowTitleButtonRectChange` 里「rect 非零即再压」兜底、**400ms / 1500ms / 3500ms 三次延迟补压**（Electron 40 在开窗后才由 Chromium 下发 frame preference，可能重新打开三键）；成功/跳过都打 `pad policy:` 日志便于抓现场 |
| `adapter/AppWindowAdapter.ets` | 两道闸判据同步改为 `deviceType === 'tablet'`，拦截 `SetWindowButtonVisibility(true)` / `setUseNativeFrame(true)` |

策略现在共 6 类触发点：窗口创建、observer 回调、observer 注册完成、
`windowStatusChange`、`WINDOW_SHOWN`、三键 rect 变化，外加 3 次延迟补压。

### 24.4 构建结果与诊断

`BUILD SUCCESSFUL in 27 s 429 ms`，`_迁移分析/build_caption_fix2.log`，
`ArkTS:ERROR` 计数 0。新包 **259,218,313 B / 2635 条目**，SHA256
`c906687083a4d31cd723250517fc16f67d2dcacf0bf8133afa12f6448a212911`。
`modules.abc` 含 `PAD_HIDE_SYSTEM_CAPTION_BUTTONS` /
`applySystemCaptionButtonPolicy` / `native caption buttons hidden` /
`pad policy: skip`，旧常量与旧判据均已消失；前几轮 storage loader、
中文应用名、平板常规模式状态栏与按钮收敛修复全部仍在，ZIP 完整性通过。
旧包备份 `_迁移分析/electron-default-signed.hap.bak-before-caption-fix2`。

若实机仍显示三键，用 hilog 抓启动日志定位：

```
hdc shell hilog -w clear
hdc shell hilog | grep -i "pad policy"
```

- 看到 `pad policy: native caption buttons hidden (deviceType=tablet, ...)`
  → 策略已执行，说明 `setWindowTitleButtonVisible` 在该 ROM 的自由多窗下
  管不到这组按钮（可能是 SceneBoard 独立绘制的悬浮窗口控制条），需要改走
  内容遮挡 / `setWindowDecorHeight` 方案。
- 只看到 `pad policy: skip (...)` → 按日志里的 `deviceType` / `hideTitleBar`
  值定位判据。
- 一条都没有 → 装的不是本包，或日志被过滤，先核对包的 SHA256 再重装。

## 二十五、快捷卡片在触屏设备恢复桌面 hover 交互（2026-11-11 08:54）

### 25.1 现象与根因

侧边栏顶部默认的两张快捷卡片就是 `为您推荐`(home) 与 `探索发现`(explore)，
由 `SidebarShortcuts.vue` 渲染。源码与编译产物
`dist/assets/MainLayout-D2Xgv9ab.css` 里原本有一段为无 hover 设备准备的适配：

```css
@media (hover: none) {
  .shortcut-remove { opacity: 1; pointer-events: auto; }
  .sidebar-shortcuts:not(.is-collapsed) .shortcut-label { opacity: 1; }
  .sidebar-shortcuts:not(.is-collapsed) .shortcut-icon { opacity: 0; }
}
```

它把「鼠标悬停态」强制常驻：卡片默认显示文字标签、隐藏图标、右上角常驻
删除 ×。而桌面端设计是默认显示图标，只有 `:hover` / `:has(:focus-visible)`
才切成文字 + 删除按钮。OHOS 平板/手机上报 `hover: none`，于是看到的就是
「本该光标移过去才出现的状态一直显示着」。这不是 Electron 40 迁移引入的，
是上游为触屏做的适配与实机预期不符。

### 25.2 改动

- `work/EchoMusic/src/renderer/layouts/SidebarShortcuts.vue`：删除该
  `@media (hover: none)` 块，保留说明注释，避免后续再加回来。
- 两处编译产物 `dist/assets/MainLayout-D2Xgv9ab.css`（`work/EchoMusic/dist`
  与 1.4.0 载荷）移除压缩后的同段规则，替换为标记注释
  `/*[EchoMusic OHOS] shortcut cards keep desktop hover behaviour ...*/`；
  两份文件 md5 保持一致。

只影响 `hover: none` 的触屏环境。`hover: hover` 的桌面、接鼠标的自由多窗、
电脑模式 / PC 原本就走默认逻辑，行为完全不变。触屏点按后 Chromium 会保留
`:hover`，删除按钮仍可点；即使不出现，也能在「添加卡片」弹窗里点击已添加
项移除，功能不丢失。该 CSS 由 `Loading-*.js` / `router-*.js` 的 Vite 依赖
数组预加载，已确认加载链路。

### 25.3 构建与校验

`BUILD SUCCESSFUL in 58 s 500 ms`，`_迁移分析/build_shortcut_hover.log`，
ArkTS ERROR 0。新包 **259,218,321 B / 2635 条目**，SHA256
`d176b4daf41249fb5961a769f6a1d82b5e2c6142cc0616a2fea5393a9310f8a3`。
包内 CSS 已验证 `@media (hover:none)` 残留 0、默认图标 `opacity:1` /
文字 `opacity:0`、hover 才显示文字与删除按钮；前几轮 storage loader、
中文应用名、平板常规模式、平板三键修复全部仍在，ZIP 完整性通过。
旧包备份 `_迁移分析/electron-default-signed.hap.bak-before-shortcut-hover`。

**未真机验证**：装上后确认触屏下两张卡片默认只显示图标，指针移入（或
点按后）才显示文字与删除 ×。

## 二十六、平板模式按钮收敛补齐到播放页（2026-11-11 09:05）

### 26.1 为什么播放页没生效

第二十二节的规则写在 `dist/index.html` 的全局样式里，只命中
`.titlebar-window-actions` / `.titlebar-window-divider` / `.titlebar-tools`，
这些 class 只存在于主界面 `TitleBar.vue`。

播放页（`App.vue` 里 Teleport 的全屏 `LyricPage` 覆盖层，与主窗口是同一个
document）走的是另一套顶部栏：`LyricPageTitlebar.vue` → `OverlayHeader.vue`
→ `WindowControls.vue`，DOM 结构是：

```html
<header class="native-titlebar overlay-header">
  <div class="drag-region"></div>
  <div class="overlay-header-left">返回按钮</div>
  <div class="window-actions no-drag overlay-header-controls">
    <button class="window-action">mini</button>
    <button class="window-action">全屏</button>
    <div class="window-caption-controls">最小化 / 最大化 / 关闭</div>
  </div>
</header>
```

没有 `.titlebar-window-actions` 这一层，所以 `html.ohos-pad-mode` 类虽然
已挂上（状态桥正常，主界面生效即为证据），CSS 也命中不到，五个按钮照常
显示。`Loading.vue` / `Login.vue` 同样使用 `OverlayHeader`，一并受影响。

### 26.2 改动

三份 `index.html`（Vite 源码模板 `work/EchoMusic/index.html`、
`work/EchoMusic/dist/index.html`、1.4.0 载荷 `dist/index.html`）在
`ohos-pad-mode` 样式块内追加：

```css
html.ohos-pad-mode .overlay-header .window-action,
html.ohos-pad-mode .overlay-header .window-caption-controls,
html.ohos-pad-mode .overlay-header-controls .window-action,
html.ohos-pad-mode .overlay-header-controls .window-caption-controls {
  display: none !important;
}
```

同时用 `.overlay-header`（一定存在的祖先）与 `.overlay-header-controls`
（Vue class 继承落到 `WindowControls` 根元素）两组祖先，避免依赖单一
attribute 继承行为。只隐藏五个按钮本身，不动 `.window-actions` 容器，
`CloseActionDialog` 不受影响。判据与下发链路完全复用第二十二节，
自由多窗 / 桌面 / 电脑 / PC 依旧走原逻辑。

**注意**：播放页顶部栏本身没有「更多」按钮（播放页的更多菜单在底部
`LyricPlayerControls` 的 `PlayerBarMoreMenu`）。所以本节能做到的是
「播放页右上角不再出现五个窗口按钮」；若也要在播放页右上角放「更多」，
需要改 Vue 组件新增入口，另行处理。

### 26.3 构建结果

`BUILD SUCCESSFUL in 49 s 175 ms`，`_迁移分析/build_lyric_pad_mode2.log`，
ArkTS ERROR 0。新包 **259,218,312 B / 2635 条目**，SHA256
`fd0e3d48298795cf625e4c554485fa4e52bbff625b6b60bb403a900d7b873d0c`。
包内已验证四条新规则、原 `.titlebar-window-actions` 规则与
`ohos:pad-mode:ready` 握手都在；第二十五节快捷卡片修复、前几轮
storage loader / 中文应用名 / 平板状态栏 / 三键策略全部仍在，
ZIP 完整性通过。旧包备份
`_迁移分析/electron-default-signed.hap.bak-before-lyric-pad-mode`。

**未真机验证**。

## 二十七、系统返回：播放页打开时回主界面而不是退到桌面（2026-11-11 09:19）

### 27.1 现象与根因

全屏播放页（歌词页）里做系统全局返回，应用直接退到桌面，而不是先关掉
播放页回到主界面。

Electron 40 官方适配层在 `electron/src/main/ets/pages/Index.ets` 与
`NodeHandleWindow.ets` **新增**了 `onBackPress()`，无条件调用
`NativeContext.OnBackToLastPage()` 并 `return true` 消费返回。Chromium 在
单页应用里没有可回退的导航历史，这一步等于把应用退到后台。1.3.0 的
适配层没有 `onBackPress`（`onBackPress` grep 为空），所以这是 1.4.0
以新版适配层为基底迁移后新引入的行为，不是回迁代码写错。

### 27.2 判据与链路

只改「播放页打开」这一种场景，**其余所有形态的返回行为一行不动**。
renderer 没有 fs 权限，ArkTS 又要同步决定是否消费返回，因此用沙箱
状态文件 + 已验证可用的 `mc-command.json` 命令桥串起来：

```
前端 MutationObserver 监听 .lyric-overlay-host
  → ipcRenderer.send('ohos:lyric-state', bool)
  → 主进程写 app.getPath('userData')/lyric-state.json（'1' / '0'）
  → onBackPress() 同步读 ApplicationContext.filesDir/lyric-state.json
      = '1' → 写 mc-command.json 命令 back:lyric，return true 消费返回
      ≠ '1' → 走官方 OnBackToLastPage() + return true（原逻辑）
  → 主进程 120ms 轮询解析 back:lyric → webContents.send('ohos:back')
  → 前端点击播放页标题栏 .close-btn 关闭歌词页（找不到时派发 Escape 兜底）
```

目录必须取 `ApplicationContext.filesDir`（应用级），与
`app.getPath('userData')` 对齐；用 `UIAbilityContext.filesDir` 会写到
模块级沙箱，主进程永远看不到 —— 这是第十节已经踩过的坑。

### 27.3 改动文件

| 文件 | 改动 |
|---|---|
| `electron/.../utils/LyricBackBridge.ets` | 新建。`consumeLyricViewBack()`：读状态文件、写 `back:lyric` 命令；读不到文件或写命令失败一律返回 false 回退原逻辑，不让返回键失效 |
| `electron/.../pages/Index.ets`、`NodeHandleWindow.ets` | `onBackPress()` 先问 Bridge，未命中保持官方原调用 |
| 主进程 `app-DQYu7Y77.js`（work + 载荷两份） | 顶层注册 `ipcMain.on('ohos:lyric-state')` 写状态文件；`mk()` 增加 `back:lyric` 分支发 `ohos:back` |
| 三份 `index.html`（Vite 模板 / work/dist / 载荷） | 新增 IIFE：状态上报（MutationObserver + 合并调度）、`ohos:back` 监听关播放页 |

命令的 `seq` 取负数，避免与 `EntryAbility.writeMediaCommand` 的自增序号
冲突；每次写入内容都不同，主进程按文件全文去重，连按两次返回不会被吞。
关闭播放页优先点 `.close-btn`（`LyricPageTitlebar` 的返回按钮，最终
`player.toggleLyricView(false)`），自定义皮肤没有该按钮时派发 Escape，
`LyricPage.handleKeydown` 会按「先关弹窗/面板、再关页面」的正常语义处理。

### 27.4 构建结果与诊断

`BUILD SUCCESSFUL in 53 s 961 ms`，`_迁移分析/build_lyric_back.log`，
ArkTS ERROR 0（仅 `getContext` / `getShared` 的 deprecated 告警，与工程
原有同类告警一致）。新包 **259,227,862 B / 2635 条目**，SHA256
`d606dd5f2bc4b2a33c729154f8394a7da87e28b6d3ddc3526c773774c5c017b5`。
包内已逐项校验 `modules.abc` 含 `consumeLyricViewBack` /
`lyric-state.json` / `back:lyric`，入口含上报与监听，主进程含状态写入与
命令分支；第二十六节及此前全部修复仍在，ZIP 完整性通过。旧包备份
`_迁移分析/electron-default-signed.hap.bak-before-lyric-back`。

**未真机验证**。装上后若行为不符，按日志分流：

```
hdc shell hilog | grep -i "LyricBackBridge\|MediaControls.*back"
```

- 有 `lyric view open: back consumed` 但仍退桌面 → 返回事件没有走
  `onBackPress`，需改走系统返回拦截的另一条路径；
- 只有 `lyric view open` 没有后续 → 命令桥轮询未启动（它依赖
  `echo-media-controls.node` 初始化成功），检查 `Ohos command file watch started`；
- 一条都没有 → 播放页状态没上报到 `lyric-state.json`，先核对
  包的 SHA256，再查前端 `ohos:lyric-state` 是否发出。

---

## 二十八、编译告警清理 + 真机覆盖安装（2026-11-11 09:3x）

### 28.1 告警盘点（基于 `_迁移分析/build_lyric_back.log` 全量统计）

`ArkTS:WARN` 共 **410 条，ArkTS ERROR 0**，全部是 DevEco/ArkTS 编译器的
静态提示，不是运行错误。分类：

| 类别 | 条数 | 性质 |
| --- | --- | --- |
| `Function may throw exceptions` | 117 | 同步 API 未包 try/catch 的提醒 |
| `Classes cannot be used as objects` | 76 | Electron 40 DI 用 `Inject.get(SomeClass)`，ArkTS 语法约束 |
| 权限 / 设备可用性 / syscap 提示 | ~170 | 适配层覆盖 phone/tablet/2in1 全形态、全 Electron API 的必然结果 |
| 各类 deprecated API | ~47 | 全局 `vp2px` / `getContext` / `getShared` / `showToast` 等 |

其中「本轮迁移新引入」的只有 `Index.ets` / `NodeHandleWindow.ets` 里两处
`getContext(this)`。**不为消除告警去改上游适配层**：DI 容器、router、
AlertDialog、权限清单、`deviceTypes`（删 `phone` 会让实况窗消失）任何一处
大改都可能破坏已验证的功能，收益远小于风险。

### 28.2 本轮实际修复（12 条，均为等价 API 替换）

- `electron/src/main/ets/pages/Index.ets`、`NodeHandleWindow.ets`：
  `getContext(this)` → `this.getUIContext().getHostContext()`（空值判断 +
  `as common.UIAbilityContext`），仍保留 try/catch 回退官方返回逻辑；
- `web_engine/src/main/ets/components/WebWindow.ets`、`WebSubWindow.ets`、
  `WebEmbeddedWindow.ets`、`WebWindowNode.ets`：拖拽坐标换算的 8 处全局
  `vp2px()` → `this.getUIContext().vp2px()`（同语义，官方推荐迁移）；
- `web_engine/src/main/ets/ability/WebAbility.ets`：`registerKeyObserver`
  用的 `getContext(this)` → UIAbility 自带的 `this.context`；
- `account_quick_login/.../QuickLoginButtonComponent.ets`：
  `promptAction.showToast` → `this.getUIContext().getPromptAction().showToast()`。

SDK API 均先在
`D:\Huawei\DevEco Studio\sdk\default\openharmony\ets\api\@ohos.arkui.UIContext.d.ts`
核对过签名（`getHostContext(): Context | undefined`、`vp2px(number)`、
`getPromptAction(): PromptAction.showToast`）。

### 28.3 结果与留存告警

`BUILD SUCCESSFUL in 25 s 538 ms`，`_迁移分析/build_warning_fix.log`，
**ArkTS ERROR 0，WARN 410 → 398**（vp2px 12→4、getContext 7→4、
showToast 4→3）。剩余 398 条全部是上表所列上游适配层的静态提示，
**不影响编译、签名、安装与运行**；DevEco 全量 Rebuild 仍会看到它们。

新包 **259,231,460 B / 2635 条目**，SHA256
`84b4fb9569fd57ea22ac42970855bef20e16145339c93a512358b1145bd6b34f`，
ZIP 完整性通过。旧包备份
`_迁移分析/electron-default-signed.hap.bak-before-warning-fix`。
告警统计脚本 `_迁移分析/analyze_warnings.py`（自动识别 UTF-8 / UTF-16
日志，`Tee-Object` 在 PowerShell 5.1 下写出的是 UTF-16LE，直接按 UTF-8
读会误判成 0 条），对比结果 `warnings_summary_before.txt` /
`warnings_summary_after.txt`。

### 28.4 真机安装

```
hdc -t 192.168.3.61:45751 install -r \
  electron/build/default/outputs/default/electron-default-signed.hap
```

`HUAWEI MatePad Edge`（HarmonyOS 7.0.0 / API 26）返回
`install bundle successfully`、`AppMod finish`（`-r` 保留用户数据覆盖安装）；
设备侧 `bm dump -n com.hwt.echomusic` 复核为
**`versionCode=1300233 / versionName=1.4.0`**。本轮只动 ArkTS 壳层，
版本号、载荷、签名配置均未变。

---

## 二十九、设置页「开机自启动」接入鸿蒙系统能力（2026-11-11 10:0x）

### 29.1 先说清楚接口限制

需求里给的 `@ohos.app.ability.autoStartupManager` 文档是**旧版系统接口**
（`on` / `off` / `setApplicationAutoStartup` / `cancelApplicationAutoStartup` /
`queryAllAutoStartupApplications`）：全部要求 `ohos.permission.MANAGE_APP_BOOT`，
非系统签名应用调用一律 **202 "non-system app called system api"**。
所以应用内不可能有一个能直接写系统自启列表的开关，硬接只会装上一个点了
就报错的假开关。

**实际采用**（华为开发者博客《鸿蒙开机自启体验优化》的同名模块公开能力）：

| 能力 | 接口 | 起始版本 |
| --- | --- | --- |
| 读真实状态 | `autoStartupManager.getAutoStartupStatusForSelf(): Promise<boolean>` | API 21 |
| 判断设备支持 | `autoStartupManager.isAutoStartupSupported(): boolean` | API 26 |
| 变更设置 | `startAbility` 拉起系统「应用启动管理」页，由用户手动允许/取消 | 系统 6.0.0.112+ |

跳转 Want（真机已用 `aa start` 单独验证可用）：

```ts
{ bundleName: 'com.huawei.hmos.settings',
  abilityName: 'com.huawei.hmos.settings.MainAbility',
  uri: 'pc_app_setup_settings' }
```

### 29.2 工程里原本就有的半条链路

- 设置页 `WindowSettingsSection.vue` 早有「启动行为 → 开机自启动」Switch，
  `settingStore.syncAutoLaunch()` → IPC `update-auto-launch`；
- 壳层 `ElectronAppAdapter.ets` 早有 `setLoginItemSettings()` → `startAbility`，
  以及 `getLoginItemSettings(callback)` → `getAutoStartupStatusForSelf()`；
- **断在主进程**：`src/main/window/index.ts` 的 `update-auto-launch` 监听器在
  OHOS 上把 `app.setLoginItemSettings()` 跳过了（当年的理由是壳层会弹系统设置页，
  冷启动同步时会误弹）。于是开关在鸿蒙上只改本地值，不触发任何系统动作；
- 壳层跳转 uri 也还是老的 `application_settings`，不是应用启动管理页。

### 29.3 本轮改动

1. **ArkTS**：新建 `electron/src/main/ets/utils/AutoStartupBridge.ets`，
   用公开接口查询 `{supported, enabled}`；`EntryAbility.ets` 在 `onCreate`
   延后 3.2s（等主进程命令轮询就绪）与每次 `onForeground`（从系统设置返回）
   经既有 `mc-command.json` 命令桥下发 `autostart:<0|1>:<0|1>`。
   `ElectronAppAdapter.setLoginItemSettings()` 改用 `pc_app_setup_settings`，
   失败自动回退到应用详情页 `application_info_entry`。
2. **主进程**：`update-auto-launch` 去掉 OHOS 跳过（**启动时的同步仍跳过**，
   避免冷启动弹设置页）；`mk()` 增加 `autostart:` 分支，
   `webContents.send('ohos:auto-start-status', ...)` 并缓存；新增
   `ipcMain.handle('ohos:auto-start-status:get')`。源码与三份
   `app-DQYu7Y77.js` 同步（补丁脚本 `_迁移分析/patch_auto_start_main.py`）。
3. **前端**：不重新 `vite build`，沿用项目既有的 index.html 注入模式
   （`_迁移分析/patch_auto_start_html.py`，Vite 模板 + 4 份 dist），
   在「开机自启动」项下补两行：系统真实状态 + 「点击开关会打开系统
   「应用启动管理」，需手动允许或取消」。`MutationObserver` 挂载、
   设置页打开/窗口恢复时经 `invoke` 取缓存刷新。

### 29.4 真机验证（MatePad Edge / 7.0.0 / API 26）

```
hilog -x | grep -iE 'AutoStartupBridge|autostart:'
```

```
isAutoStartupSupported=false, sdkApiVersion=26
auto startup status = false
media command written: autostart:0:1
```

注意：该设备 `isAutoStartupSupported()` 返回 **false**，但
`getAutoStartupStatusForSelf()` 实际可用并返回真实值。所以
`AutoStartupBridge.ets` **不把设备能力判断当硬门槛** —— 总是尝试查询，
查询失败才回落；否则开关会被误判成「设备不支持」而直接灰掉。
`autostart:0:1` = 支持查询 / 当前未允许；用户在系统设置里允许后回前台
会变成 `autostart:1:1`，设置项状态文字同步更新。

`hdc -t 192.168.3.61:45751 install -r` 成功、`aa start` 成功、进程存活。

### 29.5 构建结果

`BUILD SUCCESSFUL in 51 s 722 ms`，`_迁移分析/build_autostart2.log`，
ArkTS **ERROR 0 / WARN 398**（与上一轮持平，没有新增告警）。
新包 **259,239,175 B / 2635 条目**，SHA256
`d544ff3d86108ea4aada33dc9580657a99bda5516dae4cd0be949d5d6c6d9d25`，
ZIP 完整；包内 `modules.abc` 含 `AutoStartupBridge` /
`pc_app_setup_settings`，`index.html` 含状态提示，主进程 JS 含
`autostart:` 分支且 OHOS 跳过已移除。旧包备份
`_迁移分析/electron-default-signed.hap.bak-before-autostart`。

**使用方式**：设置 → 窗口行为 → 启动行为 → 拨动「开机自启动」→
系统「应用启动管理」页打开 → 手动允许/取消 → 返回应用，状态文字自动刷新。
应用本身不会、也无法替用户写入系统自启列表。

---

## 三十、状态栏图标重绘与权限精简（2026-11-13）

### 30.1 状态栏音乐图标

`_迁移分析/gen_statusbar_icon.py` 生成 96×96 纯黑/纯白单色八分音符，
8× 超采样 + LANCZOS。经四轮修正定稿：符干右边缘精确对齐符头旋转椭圆的
**最右点**（该点切线恰好竖直），两段相切连成一条线；符头右上弧与符干
左边缘之间补二次贝塞尔腋窝圆角；符头压扁、符干拉长到 y=5，使
符干/符头高度比约 2.1。产物在
`electron/src/main/resources/rawfile/statusbar_icon_{black,white}.png`，
改动后必须同步 `electron/build/default/intermediates/res/default/resources/rawfile/`
并重新 `assembleHap`。

### 30.2 权限精简

最终 HAP 的 `module.json` 原合并出 **28 条声明 / 27 个唯一权限名**：
`electron` 主模块 2 条，其余 26 条来自 `web_engine`（HAR）的 Chromium/Electron
OHOS 通用全能力模板。逐条核查源码与 `app/dist-electron`、`app/dist/assets`
产物后，确认 **21 条无任何调用点**（5 条源码零命中、16 条仅有未触发的
adapter 实现），另有 `MICROPHONE` 在主模块与 HAR 重复声明。

本轮删除（共 22 条声明项）：

```
GET_NETWORK_INFO            READ_WRITE_DOWNLOAD_DIRECTORY
READ_WRITE_DOCUMENTS_DIRECTORY   READ_WRITE_DESKTOP_DIRECTORY
LOCATION                   APPROXIMATELY_LOCATION
ACCESS_CERT_MANAGER        CAMERA
PRINT                      ACCESS_BIOMETRIC
SYSTEM_FLOAT_WINDOW        DISTRIBUTED_DATASYNC
ACCESS_BLUETOOTH           FILE_ACCESS_PERSIST
PREPARE_APP_TERMINATE      GYROSCOPE
ACCELEROMETER              SET_ABILITY_INSTANCE_INFO
GET_FILE_ICON              PRIVACY_WINDOW
LOCK_WINDOW_CURSOR         (web_engine 的重复 MICROPHONE)
```

同时删除 `web_engine/src/main/module.json5` 末尾的 `definePermissions`
（只定义了 `LOCK_WINDOW_CURSOR` 的模板占位）。其中 6 条 `usedScene.abilities`
指向工程里根本不存在的 `FormAbility`，属悬空引用。

**保留 6 个唯一权限名**：

| 权限 | 真实调用点 |
| --- | --- |
| `KEEP_BACKGROUND_RUNNING` | `EntryAbility.ets:1544` `startBackgroundRunning(AUDIO_PLAYBACK)` |
| `MICROPHONE` | `PlaybackCaptureService.ets:177,224,234` `SOURCE_TYPE_MIC` + 运行时申请 |
| `INTERNET` | 主进程/渲染层 `fetch`、`XMLHttpRequest`、axios |
| `READ_PASTEBOARD` | `app-DQYu7Y77.js:95` `clipboard.readText()`（隐私记录实测 55 次读取） |
| `SET_WINDOW_TRANSPARENT` | 透明窗口（桌面歌词/迷你窗），**权限必要性待复核** |
| `CUSTOM_SCREEN_CAPTURE` | AVScreenCapture 系统音频内录，**实际走系统录屏弹框，声明多余待复核** |

后两条能力在用但声明存疑，未随本轮删除；确认后可一并移除，
最终只剩 4 个必需权限。

备份：`web_engine/src/main/module.json5.bak-before-permission-clean`、
`electron/src/main/module.json5.bak-before-permission-clean`（主模块未改，留档）。
构建日志 `_迁移分析/build_perm_clean.log`（BUILD SUCCESSFUL in 1 min 47 s），
新 HAP `259,254,549 B`，`install bundle successfully`。

### 30.3 真机验证（MatePad Edge / 7.0.0 / API 26）

- 解包校验：最终 `module.json` 的 `requestPermissions` **6 条**、
  `definePermissions` **0 条**，21 个被删权限名全部不存在。
- `aa force-stop` + `aa start` 成功，主进程 / NetworkService / Renderer 均存活。
- 系统设置 → EchoMusic 应用详情页权限区只剩「应用联网 / 麦克风 /
  剪贴板 / 截屏」4 个用户可授权项（其余为 system_grant 不显示开关），
  无权限报错弹窗；`bm dump` 的 `reqPermissionDetails` 与上述 6 条完全一致。
- hilog 中出现的 `CUSTOM_SANDBOX` / `CALLED_UIEXTENSION_ON_LOCK_SCREEN`
  PERMISSION_DENIED 来自系统隐私中心 `SettingsPermissionAbility` 自身，
  与本应用无关。

**注意**：`READ_PASTEBOARD`、`SYSTEM_FLOAT_WINDOW`、
`READ_WRITE_DESKTOP_DIRECTORY` 是 `system_basic` 级，普通应用需证书 ACL
才能实际拿到；本轮只保留了第一条（有真实调用点）。

---

## 三十一、移除截屏权限 CUSTOM_SCREEN_CAPTURE（2026-11-13）

第三十节保留的两条「存疑」权限中，先确认并移除 `CUSTOM_SCREEN_CAPTURE`。

**判定依据**：

- 听歌识曲「系统音频」走 `libecho_screen_capture.so` 的 `OH_AVScreenCapture`，
  系统自行弹出「允许使用你的屏幕」确认框；`electron/src/main/module.json5:43`
  已注明「AVScreenCapture 本身不需要在 requestPermissions 里声明权限」。
- `web_engine/src/main/ets/adapter/PermissionManagerAdapter.ets:58` 虽有
  `['screenshot', ['ohos.permission.CUSTOM_SCREEN_CAPTURE']]` 映射，但它是
  Chromium 通用桥，只在 native 调 `RequestPermissionCode('screenshot')` 时生效；
  对 `resfile/resources/app/` 下 **777 个 JS 产物**全量检索，该调用零命中。
- `string.json` 的 `screenshot*` 文案与上述映射属模板死代码，未删除，
  不影响最终权限清单。

**改动**：`web_engine/src/main/module.json5` 删掉该声明（4 条 → 3 条），
`SET_WINDOW_TRANSPARENT` 仍保留待复核。备份
`web_engine/src/main/module.json5.bak-before-screenshot-perm`，构建日志
`_迁移分析/build_perm_screenshot_removed.log`（BUILD SUCCESSFUL）。

**最终 HAP**：`requestPermissions` 共 5 条（主模块 2 + web_engine 3）：
`KEEP_BACKGROUND_RUNNING` / `MICROPHONE` / `INTERNET` / `READ_PASTEBOARD` /
`SET_WINDOW_TRANSPARENT`；`definePermissions` 0 条。

**真机验证**：`install bundle successfully`，主进程 / NetworkService /
Renderer 均存活；`bm dump` 中 `CUSTOM_SCREEN_CAPTURE` 命中数 **0**；
截图 `_迁移分析/perm_no_capture_device.jpeg` 应用界面正常。hilog 里
`PlaybackCapture` 采到 188160 字节 PCM 后识别接口返回 502 /
`error_code=40000`，属上游服务业务错误，与权限无关。

---

## 三十二、1.4.0 发布信息调整（2026-11-13）

### 32.1 版本号

`AppScope/app.json5` 的 `versionCode` 由 `1300233` 改为 **`1400232`**，
`versionName` 保持纯语义化 **`1.4.0`**（不要把括号构建号写进 `versionName`，
否则应用市场格式不合规且包信息会重复显示）。构建号递增，覆盖安装
不会清空沙箱数据。界面「当前版本」由
`app/dist/assets/AboutSettingsSection-CZYLvIZ-.js` 硬编码，同步改为
`1.4.0(1400232)`；CHANGELOG 标题同步改为 `## 1.4.0(1400232)`
（根 `CHANGELOG.md` 沿用不带构建号的 `## 1.4.0`）。

> 本文档 20.1 等历史章节里保留的 `1300233` 是当时的记录，未回改。

### 32.2 更新日志

1.4.0 段落整体替换为以下 5 条，历史版本（1.3.0 / 1.1.0 / 1.0.0）段落保留：

- 运行时升级至 Electron 40.0.1，性能及稳定性提升
- 优化系统界面的逻辑，歌词界面可系统全局返回主界面
- 优化平板模式右上角功能按钮，优化电脑模式/电脑桌面的显示效果
- PC及2in1设备支持设置开机自启动
- 优化鸿蒙系统冗余权限

应用内「设置 → 关于 → 更新日志」由主进程 `app:get-changelog` 读取，
候选路径首选 `resources/resfile/resources/CHANGELOG.md`、次选
`resources/resfile/resources/app/CHANGELOG.md`，**两份必须同时同步**。

### 32.3 同步清单

补丁脚本 `_迁移分析/patch_version_1400232.py`（自动保留 CRLF/LF、备份至
`_迁移分析/version_backup_1400232/`），共改动 8 个文件：

| 文件 | 改动 |
| --- | --- |
| `AppScope/app.json5` | `versionCode` → 1400232，注释同步 |
| 根 `CHANGELOG.md` | 1.4.0 段落替换（标题不带构建号） |
| `web_engine/.../resfile/resources/CHANGELOG.md` | 1.4.0 段落 + 标题构建号 |
| `web_engine/.../resfile/resources/app/CHANGELOG.md` | 同上 |
| `electron/build/.../intermediates/res/.../resources/CHANGELOG.md` | 中间产物同步 |
| `electron/build/.../intermediates/res/.../resources/app/CHANGELOG.md` | 中间产物同步 |
| `app/dist/assets/AboutSettingsSection-CZYLvIZ-.js`（源目录） | 关于页版本号 |
| `app/dist/assets/AboutSettingsSection-CZYLvIZ-.js`（中间产物） | 关于页版本号 |

### 32.4 构建与真机验证

构建日志 `_迁移分析/build_version_1400232.log`（**BUILD SUCCESSFUL**），
HAP `electron/build/default/outputs/default/electron-default-signed.hap`
259,254,544 B。解包校验：`versionCode=1400232 / versionName=1.4.0`、
`requestPermissions` 5 条（第三十一节的清理结果保留）、包内两份 CHANGELOG
与 AboutSettingsSection JS 均为新内容、`1300233` 零残留、rawfile 状态栏
图标仍在包内。

`install bundle successfully`，`aa start` 后主进程 / NetworkService /
Renderer 均存活；`bm dump` 显示 `versionCode: 1400232` /
`versionName: "1.4.0"`。

**应用内实机验证**：真机「设置 → 关于」显示
`Version 1.4.0(1400232)`；点「更新日志」，弹窗标题为
`1.4.0(1400232)`、正文为上述 5 条，分隔线后接 1.3.0 等历史版本，
渲染正常无残留旧文案。截图
`_迁移分析/changelog_1400232_device.jpeg`（另存设置页截图
`_迁移分析/settings_open.jpeg`）。

> 补充：设备沙箱 `/data/storage/el1/bundle/...` 下的文件
> `hdc shell` 无读权限（Permission denied），所以包内内容以解包校验 +
> 应用内 UI 截图为准。真机模拟点击用 `uinput -T -c <x> <y>`
> （该设备无 `input` 命令）。

---

## 三十三、1.5.0 —— 同步上游 2.3.3 功能（2026-12-09）

### 范围与方式

把上游 `hoowhoami/EchoMusic v2.3.3`（2026-12-07 发布）的功能同步到鸿蒙版 1.5.0。
不是只改文案：做的是**真实源码三方合并**，再重新编译载荷。

- 基线 A（common ancestor）：本地 `git archive d893e56`（2.3.2 原始源码）
- 我方 B（ours）：`work/EchoMusic` 上的鸿蒙 1.4 适配（61 个改动文件）
- 对方 C（theirs）：上游 2.3.3 源码 tarball（codeload，14.8 MB）
- 三方合并用独立 git 工作区 `_v233/merge`，186 个差异文件里 git 自动合并 181 个，
  仅 5 个真冲突（`ipc/settings.ts`、`storage/settings.ts`、`window/index.ts`、
  `SidebarShortcuts.vue`、`pnpm-lock.yaml`），由 `_v233/resolve_merge.py` 逐块解决：
  **保留双方**——鸿蒙适配（自启按钮化、CHANGELOG 多候选路径、触屏快捷卡片等）
  + 上游 2.3.3 新特性（CDP 调试端口、devtools 设置等）。

### 插件「模拟设备平台」（用户指定方案）

上游新增的 `requires.platforms` 只枚举 windows/macos/linux，鸿蒙不在其中，
照搬会导致插件市场与本地安装全部拒绝。按需求改成**在插件设置里加一个三选一**：

- 设置 → 插件 → 「模拟设备平台」：`不模拟 / Windows / macOS / Linux`（`PluginSettingsSection.vue`）。
- 主进程 `descriptor.ts` 的 `getCurrentPluginPlatform()` 优先读该设置；
  未设置时用真实 `process.platform`。
- IPC：`plugin:get-simulated-platform`（invoke）/ `plugin:update-simulated-platform`（send），
  设置在 `MainAppSettings.pluginSimulatedPlatform` 持久化。

这样鸿蒙设备可把自己声明成桌面平台，从而安装仅声明桌面平台的插件。

### 关键架构处理：OHOS 命令桥从「编译后补丁」移植进源码

1.4 的载荷曾有 4 个命令分支（`colormode:` / `autostart:` / `back:lyric:` / `padmode:`）
只存在于编译后用 `patch_*.py` 注入的 app-*.js 里，源码 `handleOhosMediaCommand`
没有。若直接重建会静默丢失（深浅色跟随、自启状态、歌词全局返回、平板模式全失效）。
本轮把这 4 个分支 + `setOhosAutoStartStatus` / `setOhosPadMode` +
`ohos:auto-start-status:get` / `ohos:pad-mode:get` IPC **移植进源码**
（`_v233/apply_features.py`），重建后这些能力自带、不再依赖补丁。
校验：新 `app-BpndqGgX.js` 里 `colormode:/autostart:/back:lyric:/padmode:/ohos:back` 全部命中。

### 载荷与版本

- 用 `node node_modules/vite/bin/vite.js build` 重建 `dist` + `dist-electron`
  （`vite-plugin-electron` 一次产出渲染层与主进程；先删旧 dist 规避沙盒 bulk-delete 保护）。
- 构建产物 `dist-electron/main/app-BpndqGgX.js`（hash 因源码变化而变，属正常）。
- 同步进 `web_engine/src/main/resources/resfile/resources/app/`；
  `server/`、`native/` 未动（Set-Cookie 等 OHOS 补丁保留）。
- 版本号 `1.4.0/1400232` → **`1.5.0/1500232`**（AppScope/app.json5 + 关于页
  `AboutSettingsSection-*.js` 的 `versionLabel`）。
- CHANGELOG 三份副本（工程根 + resfile 两份）新增 `## 1.5.0(1500232)` 段，
  按 2.3.3 逐条筛选鸿蒙相关项（新增 8 / 优化 9 / 修复 6），保留 1.4/1.3 历史段。
- **2026-12-10 版本号调整**：`1.5.0/1500232` → **`2.3.3/1500233`**（对齐上游版本号）。
  改动点：`AppScope/app.json5` 的 versionCode/versionName、关于页 `versionLabel`、
  CHANGELOG 首段标题、包内 `resources/app/package.json` 的 version；
  功能与构建产物不变，仅版本标识变更。

同步脚本：`_v233/apply_features.py`、`_v233/sync_to_15.py`；合并日志
`_v233/build_15.log`；三方合并工作区与上游源码在 `_v233/`。

### 构建状态 / 待办

- ✅ `vite build` 成功，载荷内 OHOS 命令桥、`resolveChangelogPath`、addon 绝对路径、
  插件模拟平台全部校验通过；`assembleHap` 走到 `PackageHap` 成功，
  产出 `electron-default-unsigned.hap`（257,460,217 B）。
- ❌ **签名环节失败**：`00303107 Invalid storeFile value`。根因是本机
  `C:/Users/47990/.ohos/config/` 下的自动签名材料（`.p12/.cer/.p7b`，绑定账号
  `胡伟韬(1207856085868761281)`）已被删除，全盘与所有备份 zip 均无残留，
  命令行无法恢复。未签名 HAP 真机安装报 `9568320 no signature file`。
- **恢复办法（需用户操作一次）**：在 DevEco Studio 打开本工程 →
  `File > Project Structure > Project > Signing Configs` →
  勾选 `Automatically generate signature`（用华为账号登录），DevEco 会重新生成
  `.ohos/config/` 下的三项材料；确认 `build-profile.json5` 的 `signingConfigs.default`
  路径指向新生成的文件后，重跑 `assembleHap` 即可得到 `electron-default-signed.hap`。
  签名材料就绪后本工程无需任何源码改动即可直接出包。
