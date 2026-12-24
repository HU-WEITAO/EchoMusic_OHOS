// Copyright (c) 2024 Huawei Device Co., Ltd. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import LogUtil from '../utils/LogUtil';
import window from '@ohos.window';
import Want from '@ohos.app.ability.Want';
import AbilityConstant from '@ohos.app.ability.AbilityConstant';
import { ContextAdapter } from '../adapter/ContextAdapter';
import { AppWindowAdapter } from '../adapter/AppWindowAdapter';
import { deviceInfo, settings } from '@kit.BasicServicesKit';
import { DisplayAdapter } from  '../adapter/DisplayAdapter';
import { NativeThemeAdapter } from '../adapter/NativeThemeAdapter';
import { AbilityManager } from '../common/AbilityManager';
import { Configuration } from '@ohos.app.ability.Configuration';
import Inject from '../common/InjectModule';
import { AdapterType, CaptionButtonRect, WindowBound, WinLimits, WindowStatus } from '../interface/CommonInterface';
import CheckEmptyUtils from '../utils/CheckEmptyUtils';
import { WebBaseAbility } from './WebBaseAbility';
import { WindowStyle, IStyleData, IUpdateStyle } from '../common/WindowStyle';
import { CommandType, ConfigData, PAD_HIDE_SYSTEM_CAPTION_BUTTONS } from '../common/Constants';
import { PermissionManagerAdapter } from '../adapter/PermissionManagerAdapter';
import { ConfigurationConstant } from '@kit.AbilityKit';
import { BusinessError } from '@kit.BasicServicesKit';
import lazy { GlobalThisHelper } from '../utils/GlobalThisHelper';
import { CmdArgsHelper } from '../utils/CmdArgsHelper';

const TAG: string = 'WebAbility';

interface SecondInstancePayload {
  argv: string[];
  workingDirectory: string;
  additionalData?: Object;
}

export class WebAbility extends WebBaseAbility {
  private static WINDOW_CLOSE: number = 1000;
  private abilityManager: AbilityManager | undefined = undefined;
  private displayAdapter : DisplayAdapter | undefined = undefined;
  private nativeThemeAdapter: NativeThemeAdapter | undefined = undefined;
  private contextAdapter: ContextAdapter | undefined = undefined;
  private createElectronWindowForExternalInstance: boolean = false;
  private restoreHiddenWindowForExternalRelaunch: boolean = false;

  onConfigurationUpdate(config: Configuration) {
    if (config.colorMode !== undefined) {
      this.nativeThemeAdapter?.setSystemNativeTheme(config.colorMode);
    }
    if (config.fontSizeScale !== undefined) {
      this.displayAdapter?.onSystemFontSizeChange(config.fontSizeScale);
    } else {
      this.displayAdapter?.onSystemFontSizeChange(1.0);
    }
  }

  onCreate(want: Want, launchParam: AbilityConstant.LaunchParam) {
    LogUtil.info(TAG, '[ohoswindow] in WebAbility onCreate.');
    super.onCreate(want, launchParam);
    this.contextAdapter = Inject.get(ContextAdapter);
    const hiddenWindowId = this.contextAdapter.getHiddenWindowId();
    if (this.electronManagedWindow) {
      this.contextAdapter.clearHiddenWindowId(this.xcomponentId);
    }
    this.restoreHiddenWindowForExternalRelaunch =
      GlobalThisHelper.isLaunched() && !this.electronManagedWindow &&
      this.context.abilityInfo.name === 'EntryAbility' &&
      hiddenWindowId !== '';
    if (this.restoreHiddenWindowForExternalRelaunch) {
      // The visible UIAbility was terminated by BrowserWindow.hide(), but the
      // BrowserWindow and its ArkUI node are still alive. Reuse the system's
      // desktop relaunch ability as that window's new host instead of creating
      // a second placeholder ability and racing it against BrowserWindow.show().
      this.abilityId = hiddenWindowId;
      this.xcomponentId = this.abilityId;
      this.electronManagedWindow = true;
    }
    this.createElectronWindowForExternalInstance =
      GlobalThisHelper.isLaunched() && !this.electronManagedWindow &&
      !this.restoreHiddenWindowForExternalRelaunch;
    this.nativeContext.OnAbilityCreated(this.abilityId);

    this.abilityManager = Inject.get(AbilityManager);
    this.nativeThemeAdapter = Inject.get(NativeThemeAdapter);

    Inject.get(PermissionManagerAdapter).initPermissions();
  }

  // Cross-device continuation restores the window stage via onWindowStageRestore
  // (NOT onWindowStageCreate). Without this, a continuation launch never loads
  // the window content, so the electron browser never starts and the window
  // hangs. Delegate to the normal create path so content loads and electron
  // comes up.
  onWindowStageRestore(windowStage: window.WindowStage): void {
    LogUtil.info(TAG, '[ohoswindow] in WebAbility onWindowStageRestore -> create path');
    this.onWindowStageCreate(windowStage);
  }

  onWindowStageCreate(windowStage: window.WindowStage) {
    LogUtil.info(TAG, '[ohoswindow] in WebAbility onWindowStageCreate.');
    super.onWindowStageCreate(windowStage);

    if (this.checkSingleInstance()) {
      LogUtil.warn(TAG, 'repeat launch from desktop, need terminate');
      return;
    }

    this.abilityManager?.addProxy(this);

    let mainWindow = windowStage.getMainWindowSync();
    this.nativeContext.OnWindowCreated(this.abilityId, this.originWindowId, this.getWindowName(mainWindow),
      this.xcomponentId, AdapterType.kAppWindow);

    try {
      windowStage.on('windowStageEvent', (event) => {
        if (event === window.WindowStageEventType.ACTIVE) {
          if (!GlobalThisHelper.isWebappWindow(this.xcomponentId)) {
            GlobalThisHelper.pushActiveBrowserId(this.xcomponentId);
          }
          const widgetId = Number(this.xcomponentId.substring(ConfigData.WINDOW_PREFIX.length));
          if (Inject.getOrCreate(AppWindowAdapter).isHiddenWindow(widgetId)) {
            // SceneBoard can foreground a hidden/minimized window without onNewWant.
            LogUtil.info(TAG, '[ohoswindow] restore hidden window on stage activation');
            this.nativeContext.ExecuteCommand(CommandType.kSecondInstance, {
              user_data: JSON.stringify({ restoreWindowOnly: true })
            });
          }
        }
      });
    } catch (exception) {
      LogUtil.error(
        TAG,
        'Failed to register windowStageEvent callback: ' +
          JSON.stringify(exception));
    }

    windowStage.getMainWindow((err, data) => {
      if (err.code) {
        LogUtil.error(TAG, 'Failed to obtain the main window: ' + JSON.stringify(err));
        return;
      }

      try {
        data.on('windowStatusChange', (status) => {
          this.nativeContext.OnWindowStatusChange(this.xcomponentId, status);
          // 进/出自由多窗、最大化、还原时系统可能重建装饰栏并把三键恢复显示，
          // 每次形态变化都重新压一遍（非自由多窗时内部直接返回）。
          this.applySystemCaptionButtonPolicy(data);
          if (status === window.WindowStatusType.MINIMIZE || this.deviceModeChangeEvent === undefined) {
            return;
          }
          LogUtil.info(TAG, 'Send device mode change event, xcomponentId: ' +
                            this.xcomponentId + ', deviceModeChangeEvent: ' +
                            this.deviceModeChangeEvent + ', status: ' + status);
          this.nativeContext.OnDeviceModeChange(this.xcomponentId, this.deviceModeChangeEvent, status);
          this.setDeviceModeChangeEvent(undefined);
        })
      } catch (exception) {
        LogUtil.error(TAG,'Failed to listener for window status changes: ' + JSON.stringify(exception));
      }

      try {
        data.on('windowSizeChange', (size) => {
          const prop = data.getWindowProperties();
          let windowBound: WindowBound = {
            left: prop.windowRect.left + prop.drawableRect.left,
            top: prop.windowRect.top + prop.drawableRect.top,
            width: size.width - prop.drawableRect.left - prop.drawableRect.left,
            height: size.height - prop.drawableRect.left - prop.drawableRect.top,
          };
          this.nativeContext.OnWindowSizeChange(this.xcomponentId, windowBound);
        });
      } catch (exception) {
        LogUtil.error(TAG,'Failed to listener for window size changes: ' + JSON.stringify(exception));
      }

      try {
        data.on("windowRectChange", (option) => {
          const prop = data.getWindowProperties();
          const rect = option.rect;
          let windowBound: window.Rect = {
            left: rect.left + prop.drawableRect.left,
            top: rect.top + prop.drawableRect.top,
            width: rect.width - prop.drawableRect.left - prop.drawableRect.left,
            height: rect.height - prop.drawableRect.left - prop.drawableRect.top,
          };
          this.nativeContext.OnWindowRectChange(this.xcomponentId,
            windowBound,
            option.reason.valueOf());
        });
      } catch (exception) {
        LogUtil.error(TAG,'Failed to listener for window rect changes: ' + JSON.stringify(exception));
      }

      try {
        data.on('windowEvent', (type) => {
          if (type == window.WindowEventType.WINDOW_SHOWN) {
            const prop = data.getWindowProperties();
            let windowBound: WindowBound = {
              left: prop.windowRect.left + prop.drawableRect.left,
              top: prop.windowRect.top + prop.drawableRect.top,
              width: prop.windowRect.width - prop.drawableRect.left - prop.drawableRect.left,
              height: prop.windowRect.height - prop.drawableRect.left - prop.drawableRect.top,
            };
            this.nativeContext.OnWindowRectChange(this.xcomponentId, windowBound, 0);
            // 窗口显示时系统可能重建装饰栏并把三键恢复，再压一次。
            this.applySystemCaptionButtonPolicy(data);
          }
          this.nativeContext.OnWindowEvent(this.xcomponentId, type.valueOf());
        });
      } catch (exception) {
        LogUtil.error(TAG, 'Failed to register callback: ' + JSON.stringify(exception));
      }

      try {
        data.on("windowVisibilityChange", (visible) => {
          this.nativeContext.OnWindowVisibilityChange(this.xcomponentId, visible);
        });
      } catch (exception) {
       LogUtil.error(TAG, 'Failed to register callback: ' + JSON.stringify(exception));
      }

      try {
        data.on('keyboardHeightChange', (height) => {
          this.nativeContext.OnKeyboardHeightChange(this.xcomponentId, height);
        });
      } catch (exception) {
        LogUtil.error(TAG, 'Failed to listener for keyboard height changes: ' + JSON.stringify(exception));
      }

      try {
        data.on('displayIdChange', (displayId) => {
          this.nativeContext.OnWindowDisplayIdChange(this.xcomponentId, displayId);
        });
      } catch (exception) {
        LogUtil.error(TAG, `register displayIdChange listener fail, xcomponentId:${this.xcomponentId},
                      exception: ${JSON.stringify(exception)}`);
      }

      if (this.initStatus === WindowStatus.MAXIMIZE &&
        data.getWindowStatus() !== window.WindowStatusType.MAXIMIZE) {
        data.maximize(window.MaximizePresentation.EXIT_IMMERSIVE).then(() => {
          LogUtil.warn(TAG,
            `[ohoswindow] Window starts maximized.`);
        }).catch((err: BusinessError) => {
          LogUtil.error(TAG,
            `[ohoswindow] Window fails to start from {${data.getWindowStatus()}} to maximized. Cause:` +
            JSON.stringify(err));
        });
      } else if (this.initStatus === WindowStatus.FULL_SCREEN &&
        data.getWindowStatus() !== window.WindowStatusType.FULL_SCREEN) {
        data.maximize(window.MaximizePresentation.ENTER_IMMERSIVE_DISABLE_TITLE_AND_DOCK_HOVER).then(() => {
          LogUtil.warn(TAG,
            `[ohoswindow] Window starts fullscreen.`);
        }).catch((err: BusinessError) => {
          LogUtil.error(TAG,
            `[ohoswindow] Window fails to start from {${data.getWindowStatus()}} to fullscreen. Cause:` +
              JSON.stringify(err));
        });
      }

      if (deviceInfo.deviceType === "tablet") {
        try {
          let isLayoutFullScreen = true;
          data.setWindowLayoutFullScreen(isLayoutFullScreen)
            .then(() => {
              LogUtil.info(TAG, 'Succeeded in setting the window layout to full-screen mode.');
            })
            .catch((err: BusinessError) => {
              LogUtil.error(TAG, 'Failed to set the window layout to full-screen mode. Cause:' + JSON.stringify(err));
            });
          let promise = data.setSpecificSystemBarEnabled('status', false);
          promise.then(() => {
            LogUtil.info(TAG, 'Succeeded in setting the system bar to be invisible.');
          }).catch((err: BusinessError) => {
            LogUtil.error(TAG,
              `Failed to set the system bar to be invisible. Cause code: ${err.code}, message: ${err.message}`);
          });
          let sysBarProps: window.SystemBarProperties = {
            statusBarColor: '#0000FF00',
            navigationBarColor: '#0000FF00',
          };
          data.setWindowSystemBarProperties(sysBarProps)
            .then(() => {
              LogUtil.info(TAG, 'Succeeded in setting the system bar properties.');
            })
            .catch((err: BusinessError) => {
              LogUtil.error(TAG, 'Failed to set the system bar properties. Cause: ' + JSON.stringify(err));
            });
        } catch (exception) {
          LogUtil.error(TAG, 'Failed to set window status on pad onWindowStageCreate');
        }
      }
    });

    const para: Record<string, Object | string[] | IUpdateStyle | boolean> = {
      'abilityId': this.abilityId,
      'originWindowId': this.originWindowId,
      'xcomponentId': this.xcomponentId,
      'startUri': this.startUri,
      'appId': this.appId,
      'cmdArgs': this.cmdArgs,
      'restoreHiddenWindowForExternalRelaunch': this.restoreHiddenWindowForExternalRelaunch,
      'window': windowStage.getMainWindowSync(),
      'updateStyle': {
        'registerUpdateStyleFunction': WindowStyle.registerUpdateStyleFunction,
        'removeUpdateStyleFunction': WindowStyle.removeUpdateStyleFunction
      }
    };
    let storage: LocalStorage = new LocalStorage(para);
    windowStage.loadContent(this.getContentPath(), storage, (err, data) => {
      if (err.code) {
        LogUtil.error(TAG, 'Failed to load the content: ' + JSON.stringify(err));
        return;
      }

      let window: window.Window = windowStage.getMainWindowSync();
      // hide title bar
      window.setWindowDecorVisible(!this.hideTitleBar);
      if (this.useDarkMode) {
        this.setDarkModeButton(window);
      }
      this.maximizable = this.maximizable && !this.hideTitleBar;
      this.minimizable = this.minimizable && !this.hideTitleBar;
      this.closable = this.closable && !this.hideTitleBar;
      window.setResizeByDragEnabled(this.resizable);
      window.setWindowFocusable(this.focusable).then(() => {
        LogUtil.info(TAG, `Succeeded in setting initial window focusable: ${this.focusable}.`);
      }).catch((err: BusinessError) => {
        LogUtil.error(TAG, `Failed to set initial window focusable. Cause: ${JSON.stringify(err)}`);
      });

      let isPCStatus = settings.getValueSync(this.context, 'isSystemModePc', '', settings.domainName.USER_PROPERTY);
      if (deviceInfo.deviceType === 'tablet' && isPCStatus !== 'true') {
        this.onPadWindowStageCreate(window, storage);
      }

      if (this.contextAdapter?.isPadNormalModel() === false) {
        window.setWindowTitleButtonVisible(this.maximizable, this.minimizable, this.closable);
        try {
          window.setWindowTitleMoveEnabled(!this.hideTitleBar);
          windowStage.setWindowModal(this.isModal);
          if (this.isPanel)
            window.setTitleAndDockHoverShown(false, false);
        } catch (exception) {
          LogUtil.error(TAG, 'Failed to set window title move/modal capability: ' + JSON.stringify(exception));
        }
      } else {
        LogUtil.info(TAG, 'tablet free multi-window model is disabled');
      }

      // 平板：系统三键会压在应用自绘标题栏右上角，这里统一关掉。
      // 上面的 isPadNormalModel() 分支依赖 observer 异步状态，冷启动可能进不去，
      // 所以必须独立再压一次；策略本身不再依赖任何模式判据，其余形态内部直接返回。
      this.applySystemCaptionButtonPolicy(window);

      // window title button rect change callback must registered after loadContent/setUIContent
      try {
        window.on("windowTitleButtonRectChange", (titleButtonRect) => {
          let rect: CaptionButtonRect = {
            right: vp2px(titleButtonRect.right),
            top: vp2px(titleButtonRect.top),
            width: vp2px(titleButtonRect.width),
            height: vp2px(titleButtonRect.height)
          };
          if ((!this.maximizable && !this.minimizable && !this.closable) || !this.hideTitleBar) {
            rect = { right: 0, top: 0, width: 0, height: 0 };
          }
          this.nativeContext.OnCaptionButtonRectChange(this.xcomponentId, rect);
          // 兜底：无论系统在哪个时机重新画出三键（rect 非零），立即再压一次。
          // 隐藏后 rect 会归零，条件不再成立，不会形成回调循环。
          if (PAD_HIDE_SYSTEM_CAPTION_BUTTONS && this.hideTitleBar &&
              deviceInfo.deviceType === 'tablet' &&
              (titleButtonRect.width > 0 || titleButtonRect.height > 0)) {
            try {
              window.setWindowTitleButtonVisible(false, false, false);
            } catch (exception) {
              LogUtil.warn(TAG, 'pad policy: re-assert caption buttons failed: ' + JSON.stringify(exception));
            }
          }
        });
      } catch (exception) {
        LogUtil.error(TAG, 'Failed to register window title button change callback: ' + JSON.stringify(exception));
      }

      if (deviceInfo.sdkApiVersion >= 15) {
        this.nativeContext.RegisterWindowEventFilter(window.getWindowProperties().id);
      }

      if(deviceInfo.deviceType == 'tablet') {
        // UIAbility 自带 context，替代已废弃的全局 getContext()。
        const context: Context = this.context;
        let res: boolean = settings.registerKeyObserver(context,
          'window_pcmode_switch_status', settings.domainName.USER_PROPERTY, () => {
          this.contextAdapter?.updateWindowPcmodeSwitchStatus(context);
          // 用户从「平板常规」切进/切出自由多窗时立即重判三键显隐。
          this.applySystemCaptionButtonPolicy(window);
        });
        LogUtil.info(TAG, 'register window_pcmode_switch_status,res:' + res + ',xcomponentId:' + this.xcomponentId);
        if (res) {
          this.contextAdapter?.updateWindowPcmodeSwitchStatus(context);
        }
        // observer 注册完成后再压一次：覆盖构造阶段系统设置读取失败的冷启动场景。
        this.applySystemCaptionButtonPolicy(window);
      }

      // Electron 40 适配层在开窗之后才由 Chromium 下发 frame preference
      // （WebBaseAbility 注释："Keep the window undecorated until Chromium
      // supplies its frame preference"），这条异步路径可能重新打开系统三键。
      // 三次延迟补压覆盖该时序；判据不满足时策略内部直接返回，无副作用。
      const captionDelays: number[] = [400, 1500, 3500];
      for (let i = 0; i < captionDelays.length; i++) {
        setTimeout(() => {
          try {
            this.applySystemCaptionButtonPolicy(windowStage.getMainWindowSync());
          } catch (exception) {
            LogUtil.warn(TAG, 'pad policy: delayed re-assert skipped: ' + JSON.stringify(exception));
          }
        }, captionDelays[i]);
      }

      try {
        if (this.xcomponentId === ConfigData.DEFAULT_WINDOW_ID) {
          let windowLimits: window.WindowLimits | undefined = this.getWindow()?.getWindowLimits();
          let uiContext = window.getUIContext();
          let limits: WinLimits = {
            max_height: Math.ceil(uiContext.px2vp(windowLimits?.maxHeight ?? 0)),
            max_width: Math.ceil(uiContext.px2vp(windowLimits?.maxWidth ?? 0)),
            min_height: Math.ceil(uiContext.px2vp(windowLimits?.minHeight ?? 0)),
            min_width: Math.ceil(uiContext.px2vp(windowLimits?.minWidth ?? 0))
          }
          this.nativeContext.SetSystemWindowLimits(limits);
        }
      } catch (exception) {
        LogUtil.error(TAG, 'Failed to get window limits or get ui context:' + JSON.stringify(exception));
      }

      if (this.createElectronWindowForExternalInstance) {
        this.createElectronWindowForExternalInstance = false;
        LogUtil.info(TAG, `Create Electron BrowserWindow for external instance: ${this.xcomponentId}`);
        this.nativeContext.ExecuteCommand(CommandType.kSecondInstance, {
          widget_id: this.xcomponentId,
          user_data: JSON.stringify([])
        });
      }
    });

  }

  onWindowStageDestroy() {
    LogUtil.info(TAG, '[ohoswindow] in WebAbility onWindowStageDestroy.');
    if (CheckEmptyUtils.isEmpty(this.xcomponentId)) {
      LogUtil.warn(TAG, 'onWindowStageDestroy component is not instantiated');
      return;
    }
    if (deviceInfo.sdkApiVersion >= 15) {
      let originWindowId = this.abilityManager?.getOriginWindowId(this.xcomponentId);
      this.nativeContext.ClearWindowEventFilter(originWindowId);
    }
    // Main window is destroyed, release UI related resources
    this.abilityManager?.removeProxy(this.xcomponentId);
    this.nativeContext.OnWindowClosed(this.abilityId, this.originWindowId);
    this.nativeContext.OnAbilityDestroyed(this.abilityId);
    GlobalThisHelper.delActiveBrowserId(this.xcomponentId);
  }

  onNewWant(want: Want, launchParam: AbilityConstant.LaunchParam): void {
    LogUtil.info(TAG, `[ohoswindow] in WebAbility onNewWant, want is ${JSON.stringify(want)}, param is ${JSON.stringify(launchParam)}.`);
    super.onNewWant(want, launchParam);
    this.handleContinueRestore(want, launchParam);
    let uriNotNull = want["uri"] !== undefined && want["uri"] !== '';
    if(want!== undefined && want !== null) {
      LogUtil.info(TAG, 'onNewWant begin, want: ' +
        'bundleName: ' + JSON.stringify(want.bundleName) +
        ', abilityName: ' + JSON.stringify(want.abilityName) +
        ', deviceId: ' + JSON.stringify(want.deviceId) +
        ', uri not null: ' + JSON.stringify(uriNotNull) +
        ', type: ' + JSON.stringify(want.type) +
        ', flags: ' + JSON.stringify(want.flags) +
        ', action: ' + JSON.stringify(want.action) +
        ', parameters: ' + JSON.stringify(want.parameters) +
        ', entities: ' + JSON.stringify(want.entities) +
        ', moduleName: ' + JSON.stringify(want.moduleName) +
        ', LaunchParam: ' + JSON.stringify(launchParam));
    }
    const params = want?.parameters;
    const openInNewWindow = params?.['openInNewWindow'];
    const isNewWindowRequest = openInNewWindow === true || openInNewWindow === 'true' ||
      params?.['ohos.extra.param.key.createAppInstance'] === true ||
      params?.['ohos.extra.param.key.createNewAppInstance'] === true;
    // launchParam can retain the previous launch reason for an in-process Want.
    // Use this Want's reason, or a SceneBoard caller when only launchParam has it.
    const wantLaunchReason = params?.['ohos.params.launchReasonMessage'];
    const isDesktopIconLaunch = wantLaunchReason === 'ReasonMessage_DesktopIcon' ||
      (wantLaunchReason === undefined && launchParam?.launchReasonMessage === 'ReasonMessage_DesktopIcon' &&
        params?.['ohos.aafwk.param.callerBundleName'] === 'com.ohos.sceneboard');
    const isPlainDesktopIcon = isDesktopIconLaunch && params?.['isShellCall'] !== true &&
      !isNewWindowRequest && !uriNotNull && params?.['cmdArgs'] === undefined &&
      params?.['additionalData'] === undefined;
    if (isPlainDesktopIcon) {
      LogUtil.info(TAG, '[ohoswindow] restore window for desktop icon relaunch');
      this.nativeContext.ExecuteCommand(CommandType.kSecondInstance, {
        user_data: JSON.stringify({ restoreWindowOnly: true })
      });
    } else {
      this.emitSecondInstance(want);
    }
    if (uriNotNull) {
      let uri = want['uri'] as string;
      if (uri.startsWith("file://docs/")) {
        this.openNewWindow(uri.replace("file://docs/", "file:///"));
      } else if (uri.startsWith("file:///")) {
        this.openNewWindow(uri);
      } else {
        LogUtil.debug(TAG, `Trigger open-url event. uri = ${uri}`);
        this.openURL(uri);
      }
    }
  }

  private emitSecondInstance(want: Want): void {
    const params = want?.parameters;
    const isInternalWindow = params?.['instanceKey'] !== undefined ||
      params?.['xcomponentId'] !== undefined;
    if (isInternalWindow) {
      LogUtil.info(TAG, '[ohoswindow] skip second-instance for internal window launch');
      return;
    }

    const argv = CmdArgsHelper.getCmdArgs(params?.['cmdArgs']);
    const uri = want?.['uri'];
    if (typeof uri === 'string' && uri !== '') {
      argv.push(uri.startsWith('file://docs/') ? uri.replace('file://docs/', 'file:///') : uri);
    }
    if (argv.length === 0) {
      argv.push('electron');
    }

    const workingDirectory = params?.['workingDirectory'];
    const payload: SecondInstancePayload = {
      argv: argv,
      workingDirectory: typeof workingDirectory === 'string' ? workingDirectory : ''
    };
    const additionalData = params?.['additionalData'];
    if (additionalData !== undefined) {
      payload.additionalData = additionalData;
    }

    LogUtil.info(TAG, '[ohoswindow] emitSecondInstance payload=' + JSON.stringify(payload));
    this.nativeContext.ExecuteCommand(CommandType.kSecondInstance, {
      user_data: JSON.stringify(payload)
    });
  }

  onPrepareToTerminate(): boolean {
    if (this.hidingByApi) {
      LogUtil.info(TAG, 'Skip close event while hiding window: ' + this.xcomponentId);
      return true;
    }
    this.nativeContext.OnWindowEvent(this.xcomponentId, WebAbility.WINDOW_CLOSE);
    return true;
  }

  private onPadWindowStageCreate(windowClass: window.Window, storage: LocalStorage) {
    this.updateAvoidAreaStatus(false);

    let avoidArea = windowClass.getWindowAvoidArea(window.AvoidAreaType.TYPE_SYSTEM);
    // 平板常规模式下状态栏已隐藏，但 getWindowAvoidArea 仍会返回状态栏高度
    // （沉浸式语义：布局铺满，避让区照旧上报）。此时内容边界必须按 0 处理，
    // 否则顶部会留下一条与页面不连续的空白带。其它形态一律保留原避让值。
    const padImmersive = this.isPadImmersiveMode();
    let statusBarHeight = padImmersive ? 0 : avoidArea.topRect.height;
    storage.setOrCreate('statusBarHeight', statusBarHeight);
    this.displayAdapter?.setStatusBarHeight(statusBarHeight);

    windowClass.on('avoidAreaChange', (data) => {
      if (data.type !== window.AvoidAreaType.TYPE_SYSTEM) {
        return;
      }

      let statusBarHeight = this.isPadImmersiveMode() ? 0 : data.area.topRect.height;
      storage.setOrCreate('statusBarHeight', statusBarHeight);
      LogUtil.info(TAG, 'Avoidarea changes,statusBarHeight:' + statusBarHeight);
      this.displayAdapter?.setStatusBarHeight(statusBarHeight);

      if (deviceInfo.sdkApiVersion >= 20) {
        this.nativeContext.OnAvoidAreaChangeCallback(statusBarHeight);
      }

      let prop = windowClass.getWindowProperties();
      prop.drawableRect.height = prop.drawableRect.height + prop.drawableRect.top;
      prop.drawableRect.top = 0;

      let windowBound: window.Rect = {
        left: prop.windowRect.left + prop.drawableRect.left,
        top: prop.windowRect.top + prop.drawableRect.top + statusBarHeight,
        width: prop.drawableRect.width,
        height: prop.drawableRect.height - statusBarHeight,
      };
      this.nativeContext.OnWindowRectChange(this.xcomponentId, windowBound, 0);
    });
  }

  private checkSingleInstance(): boolean {
    if (!CheckEmptyUtils.isEmpty(this.xcomponentId)) {
      return false;
    }
    this.openNewWindow(this.startUri);
    this.closeWindow();
    return true;
  }

  private openNewWindow(open_url: string) {
    this.nativeContext.ExecuteCommand(CommandType.kNewWindow, { url: open_url });
  }

  public getWindowName(window: window.Window) {
    try {
      let prop = window.getWindowProperties();
      if (prop && prop.name) {
        return prop.name;
      }
    } catch (error) {
      LogUtil.warn(TAG, `Failed to get main window name, id: ${this.xcomponentId}`);
    }
    return "";
  }

  private openURL(url: string) {
    LogUtil.debug(TAG, 'openURL is called, url: ' + url);
    this.nativeContext.ExecuteCommand(CommandType.kOpenURL, { url: url });
  }

  /**
   * 平板：关掉系统原生的「窗口三键」（最大化/还原、最小化、关闭）。
   *
   * 本应用 hideTitleBar = true，标题栏由前端 WindowControls 自绘；系统若同时
   * 画三键，两组按钮就叠在右上角。注意 setWindowDecorVisible(false) 只隐藏
   * 标题栏本体，三键是独立控制的，必须单独关。
   *
   * ★ 判据与 1.3.0 已验证的做法完全一致，只有两条：
   *     PAD_HIDE_SYSTEM_CAPTION_BUTTONS && deviceType === 'tablet' && hideTitleBar
   *   绝不要再加 window_pcmode_switch_status / isSystemModePc / isPadNormalModel
   *   之类的模式判断：23 节初版加过，实机上这些系统设置键取值不满足，策略
   *   与 AppWindowAdapter 的拦截闸一起静默失效，三键仍然显示。
   *   平板常规全屏本来就不画三键，因此"平板全形态隐藏"等价于用户要的
   *   "去掉自由多窗上的系统三键"；2in1 / PC / phone 保持官方原逻辑。
   */
  private applySystemCaptionButtonPolicy(windowClass: window.Window): void {
    if (!PAD_HIDE_SYSTEM_CAPTION_BUTTONS || !this.hideTitleBar) {
      LogUtil.info(TAG, `pad policy: skip (switch=${PAD_HIDE_SYSTEM_CAPTION_BUTTONS}, ` +
        `hideTitleBar=${this.hideTitleBar})`);
      return;
    }
    if (deviceInfo.deviceType !== 'tablet') {
      LogUtil.info(TAG, `pad policy: skip (deviceType=${deviceInfo.deviceType})`);
      return;
    }
    try {
      // 三个参数依次为 最大化/还原、最小化、关闭。全 false = 三键都不画。
      windowClass.setWindowTitleButtonVisible(false, false, false);
      LogUtil.info(TAG, `pad policy: native caption buttons hidden ` +
        `(deviceType=${deviceInfo.deviceType}, hideTitleBar=${this.hideTitleBar})`);
    } catch (exception) {
      LogUtil.error(TAG, 'pad policy: hide caption buttons failed: ' + JSON.stringify(exception));
    }
    try {
      // 三键区域归零同步给渲染层：自绘标题栏右侧不必再为系统三键留白。
      // 显式声明类型，避免 ArkTS 的 arkts-no-untyped-obj-literals 规则拦截。
      const emptyRect: CaptionButtonRect = { right: 0, top: 0, width: 0, height: 0 };
      this.nativeContext.OnCaptionButtonRectChange(this.xcomponentId, emptyRect);
    } catch (exception) {
      LogUtil.warn(TAG, 'pad policy: caption rect reset skipped: ' + JSON.stringify(exception));
    }
  }

  private setDarkModeButton(window: window.Window) {
    let isPadDarkButtonSupported = deviceInfo.deviceType === 'tablet' && deviceInfo.sdkApiVersion >= 18;
    if (deviceInfo.deviceType !== '2in1' && !isPadDarkButtonSupported) {
      return;
    }
    try {
      let buttonStyle: window.DecorButtonStyle = {
        colorMode: ConfigurationConstant.ColorMode.COLOR_MODE_DARK
      };
      window.setDecorButtonStyle(buttonStyle);
    } catch (exception) {
      LogUtil.error(TAG, 'Failed to set the style of button: ' + JSON.stringify(exception));
    }
  }
};
