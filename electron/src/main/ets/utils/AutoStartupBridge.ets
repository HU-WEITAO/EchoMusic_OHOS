/*
 * 开机自启状态桥：设置页「启动行为 → 开机自启动」选项的系统状态来源。
 *
 * 背景：@ohos.app.ability.autoStartupManager 的
 * on/off/setApplicationAutoStartup/cancelApplicationAutoStartup/
 * queryAllAutoStartupApplications 是**系统接口**，需要
 * ohos.permission.MANAGE_APP_BOOT，普通（非系统签名）应用调用一律返回
 * 202 "non-system app called system api"。所以应用内不可能有一个真正
 * 能写入系统自启列表的开关。
 *
 * 合规做法（华为开发者博客《鸿蒙开机自启体验优化》）：
 *   1) 用同模块的**公开**接口 getAutoStartupStatusForSelf()（API 21+）
 *      读取「用户是否已在系统里允许本应用自启」，isAutoStartupSupported()
 *      （API 26+）判断设备是否支持；
 *   2) 需要变更时由壳层 startAbility 拉起系统设置「应用启动管理」页
 *      （uri: pc_app_setup_settings），由用户手动开关。
 *
 * 这里只负责第 1 步；结果由 EntryAbility 经既有 mc-command.json 命令桥
 * （autostart:<0|1>:<0|1>）下发给渲染层，避免再引入一套文件轮询。
 */

import { autoStartupManager } from '@kit.AbilityKit';
import { BusinessError, deviceInfo } from '@kit.BasicServicesKit';
import hilog from '@ohos.hilog';

const TAG: string = 'AutoStartupBridge';

export interface AutoStartupStatus {
  supported: boolean;
  enabled: boolean;
}

/** 查询本机是否支持开机自启，以及当前应用是否已被用户允许自启。 */
export function queryAutoStartupStatus(callback: (status: AutoStartupStatus) => void): void {
  let deviceSupport: boolean = true;
  try {
    // isAutoStartupSupported 自 API 26 起提供；低版本设备上该符号缺失，
    // 退化为按 sdkApiVersion 判断（getAutoStartupStatusForSelf 自 API 21 起可用）。
    deviceSupport = autoStartupManager.isAutoStartupSupported();
  } catch (e) {
    deviceSupport = deviceInfo.sdkApiVersion >= 21;
  }
  hilog.info(0x0000, TAG,
    `isAutoStartupSupported=${deviceSupport}, sdkApiVersion=${deviceInfo.sdkApiVersion}`);

  // 即便 isAutoStartupSupported() 返回 false 也照样查一次：实测部分设备/系统
  // 该判断偏保守（只按形态判定），但 getAutoStartupStatusForSelf 仍可拿到用户
  // 在「应用启动管理」里的真实设置。只有查询确实失败才回落到设备能力结论，
  // 而且此时设置页的开关依然会把用户带到系统设置页，不把功能直接判死。
  try {
    autoStartupManager.getAutoStartupStatusForSelf()
      .then((enabled: boolean) => {
        hilog.info(0x0000, TAG, `auto startup status = ${enabled}`);
        callback({ supported: true, enabled: enabled });
      })
      .catch((err: BusinessError) => {
        hilog.error(0x0000, TAG,
          `getAutoStartupStatusForSelf failed: ${err.code} ${err.message}`);
        callback({ supported: deviceSupport, enabled: false });
      });
  } catch (e) {
    hilog.error(0x0000, TAG,
      `getAutoStartupStatusForSelf threw: ${(e as BusinessError).message}`);
    callback({ supported: deviceSupport, enabled: false });
  }
}
