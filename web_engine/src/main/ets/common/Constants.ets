// Copyright (c) 2024 Huawei Device Co., Ltd. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

export class ConfigData {
  static DOMAIN: number = 0x0000;
  static TAG: string = '[WebEngine]';
  static WINDOW_PREFIX: string = 'browser';
  static DEFAULT_WINDOW_ID: string = 'browser1';
  static INVALID_DISPLAY_ID: number = -1;
}
let configData = new ConfigData();
export default configData as ConfigData;

export enum PanAction {
  kStart = 0,
  kUpdate,
  kEnd,
  kCancel,
}

export enum ContextType {
  kMainProcess = 0,
  kRenderProcess,
  kCrashpadHandler,
}

export enum WebStatus {
  kInit = 0,
  kStart,
  kDestroy,
}

// Values must stay in sync with CommandType in browser_adapter.h.
export enum CommandType {
  kNewWindow,
  kNewWebContent,
  kNewWidget,
  kGetWidget,
  kGetNextWidgetId,
  kGetLastActiveWidget,
  kOpenURL,
  kAppExit,
  kSecondInstance,
  // Cross-device continuation (handoff). Must stay in sync with the native
  // CommandType enum in ohos/adapter/browser/browser_adapter.h.
  kSaveContinue,
  kRestoreContinueData,
  kRestoreContinueFile,
  kTrayQuitRequest,
}

// From the setWindowDecorHeight interface description in @ohos.window.ts
export enum kTitleBarHeightVP{
  kDefault = 37,
  kMinimum = 37,
  kMaximum = 112
}

/**
 * 平板隐藏系统原生窗口三键总开关（默认 true）。
 *
 * 背景：本应用在鸿蒙上是 frame = false / hideTitleBar = true，标题栏由前端
 * WindowControls 自绘（迷你窗 / 全屏 / 最小化 / 最大化 / 关闭 + 更多）。
 * 平板进入自由多窗后，系统会在窗口右上角再画一组原生「最大化 / 最小化 / 关闭」
 * 三键，两组按钮叠在同一位置。
 *
 * 1.3.0 曾用 PAD_HIDE_SYSTEM_CAPTION_BUTTONS 对所有平板无条件关三键；1.4.0
 * 以 Electron 40 官方 ohos_hap 为基底迁移后该策略丢失，且新版把三键开关绑在
 * ContextAdapter.isPadNormalModel() 上 —— 这个状态依赖 observer 异步更新，
 * 窗口创建时恒为默认 false，导致分支进不去、三键保持系统默认可见。
 *
 * ★ 判据只保留两条，与 1.3.0 已验证的做法完全一致：
 *     deviceInfo.deviceType === 'tablet'
 *     && hideTitleBar === true（应用自绘标题栏）
 *   不要再加 window_pcmode_switch_status / isSystemModePc 之类的系统设置键判断：
 *   23 节初版就是这么写的，实机验证发现新版 ROM 上这些键取值不满足，导致
 *   策略与运行期拦截闸同时静默失效、三键仍然显示。平板常规全屏本来就不画
 *   三键，所以"平板全形态隐藏"与用户要的"去掉自由多窗三键"实际效果相同；
 *   2in1 / PC / phone 一律保持官方原逻辑。
 *
 * 执行见 WebAbility.applySystemCaptionButtonPolicy()：窗口创建 / 模式 observer /
 * observer 注册完成 / 形态变化 / WINDOW_SHOWN / 三键 rect 变化时兜底，
 * 外加 400ms·1500ms·3500ms 三次延迟补压（Electron 40 在开窗后才由 Chromium
 * 下发 frame preference，可能重新打开三键）；AppWindowAdapter 的运行期
 * 第二道闸拦截前端 SetWindowButtonVisibility(true) / setUseNativeFrame(true)。
 *
 * 置 false 可回退到「系统画三键」的旧观感（代价是与自绘标题栏按钮重叠）。
 */
export const PAD_HIDE_SYSTEM_CAPTION_BUTTONS: boolean = true;
