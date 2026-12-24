// Copyright (c) 2024 Huawei Device Co., Ltd. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import { WebWindow } from 'web_engine';
import CustomChildProcess from '../process/CustomChildProcess';
import { KeyCode } from '@kit.InputKit';
import LogUtil from 'web_engine/src/main/ets/utils/LogUtil';
import { uiObserver } from '@kit.ArkUI';
import { NativeContext } from 'web_engine/src/main/ets/interface/CommonInterface';
import JsBindingUtils from 'web_engine/src/main/ets/utils/JsBindingUtils';
import { ContextType } from 'web_engine/src/main/ets/common/Constants';
import common from '@ohos.app.ability.common';
import { consumeLyricViewBack } from '../utils/LyricBackBridge';
 
const TAG: string = 'Index';

CustomChildProcess.toString();
let storage = LocalStorage.getShared();
@Entry(storage)
@Component
struct Index {
  @LocalStorageLink('xcomponentId') xComponentId: string = '';
  @LocalStorageProp('statusBarHeight') statusBarHeight: number = 0;
  @State density: number = 0;
  private nativeContext: NativeContext =
    JsBindingUtils.getNativeContext(ContextType.kMainProcess);
 
  aboutToAppear(): void {
    uiObserver.on('densityUpdate', this.getUIContext(), (info: uiObserver.DensityInfo) => {
      this.density = info.density;
    });
  }
 
  aboutToDisappear(): void {
    uiObserver.off('densityUpdate', this.getUIContext());
  }

  onBackPress(): boolean {
    // 播放页（歌词页）打开时，系统返回应先回主界面而不是退出应用。
    // 其余场景一律保持官方 OnBackToLastPage() 原逻辑，见 LyricBackBridge.ets。
    try {
      // getContext() 已废弃，改用组件 UIContext 的宿主 Context。
      const hostContext = this.getUIContext().getHostContext();
      if (hostContext && consumeLyricViewBack(hostContext as common.UIAbilityContext)) {
        return true;
      }
    } catch (e) {
      // 状态桥异常时回退原逻辑，不能让返回键彻底失效。
    }
    this.nativeContext.OnBackToLastPage(this.xComponentId);
    return true;
  }
  
  build() {
    Row() {
      WebWindow()
    }.onKeyEvent((event?: KeyEvent) => {
      if (event) {
        if (event.type == KeyType.Down && event.keyCode == KeyCode.KEYCODE_ESCAPE) {
          event.stopPropagation();
        }
      }
    })
    .width('100%')
    .height('100%')
    .padding({
      top: this.getStatusBarHeight(),
    })
  }
  getStatusBarHeight(): number {
    LogUtil.info(TAG, 'Avoidance function, statusBarHeight:' + this.statusBarHeight + ',density:' + this.density);
    return this.getUIContext().px2vp(this.statusBarHeight);
  }
}
