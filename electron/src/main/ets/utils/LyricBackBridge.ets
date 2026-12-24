/*
 * 系统返回键：播放页（歌词页）打开时回主界面，而不是退出应用。
 *
 * 背景：Electron 40 官方适配层的 Index.ets / NodeHandleWindow.ets 新增了
 * onBackPress()，无条件调用 NativeContext.OnBackToLastPage()。Chromium 在
 * 单页应用里没有可回退的导航历史，这一步会把整个应用退到桌面。1.3.0 的
 * 适配层没有 onBackPress，所以这是 1.4.0 迁移后新出现的行为。
 *
 * 架构：renderer 没有 fs 权限，不能直接把播放页状态写给 ArkTS。
 *   1) 前端 dist/index.html 用 MutationObserver 监听 .lyric-overlay-host，
 *      经 ipcRenderer.send('ohos:lyric-state', bool) 上报给主进程；
 *   2) 主进程把 1 / 0 写进 app.getPath('userData')/lyric-state.json；
 *   3) onBackPress() 同步读这个文件（必须与主进程同目录，取
 *      ApplicationContext.filesDir，不能用 UIAbilityContext.filesDir）；
 *   4) 命中时经已存在的 mc-command.json 命令桥下发 back:lyric，
 *      主进程 webContents.send('ohos:back')，前端关闭歌词页。
 *
 * 返回 false 时调用方必须继续走官方 OnBackToLastPage()，保证除「播放页」
 * 之外的所有场景行为完全不变。
 */

import { fileIo as fs } from '@kit.CoreFileKit';
import common from '@ohos.app.ability.common';
import { BusinessError } from '@kit.BasicServicesKit';
import hilog from '@ohos.hilog';

const TAG: string = 'LyricBackBridge';
const STATE_FILE: string = 'lyric-state.json';
const CMD_FILE: string = 'mc-command.json';

/** 每次写命令都让文件全文不同，主进程按全文去重，连按两次返回不会被吞掉。 */
let backSeq: number = 0;

export function consumeLyricViewBack(context: common.UIAbilityContext): boolean {
  let dir: string = '';
  try {
    const appCtx = context.getApplicationContext();
    dir = appCtx.filesDir;
    if (!dir || dir.length === 0) {
      dir = context.filesDir;
    }
  } catch (e) {
    return false;
  }
  if (!dir || dir.length === 0) {
    return false;
  }

  let state: string = '';
  try {
    state = fs.readTextSync(`${dir}/${STATE_FILE}`).trim();
  } catch (e) {
    // 文件不存在 = 播放页未打开（或前端尚未上报），保持官方原逻辑。
    return false;
  }
  if (state !== '1') {
    return false;
  }

  try {
    // seq 取负数，避免与 EntryAbility.writeMediaCommand 的自增序号冲突。
    const payload: string = JSON.stringify({
      seq: -(++backSeq),
      cmd: 'back:lyric',
      at: Date.now()
    });
    const f = fs.openSync(`${dir}/${CMD_FILE}`,
      fs.OpenMode.CREATE | fs.OpenMode.READ_WRITE | fs.OpenMode.TRUNC);
    try {
      fs.writeSync(f.fd, payload);
    } finally {
      fs.closeSync(f);
    }
    hilog.info(0x0000, TAG, 'lyric view open: back consumed, back:lyric written');
    return true;
  } catch (e) {
    hilog.error(0x0000, TAG,
      `write back command failed: ${(e as BusinessError).message}`);
    // 写命令失败时宁可退回原逻辑，也不能让返回键彻底失效。
    return false;
  }
}
