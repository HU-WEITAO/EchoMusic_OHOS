/**
 * USB 独占输出 · 壳层（ArkTS）
 *
 * 依据官方《USB 实时传输（ArkTS）》与《USB Isochronous Transfer》：
 * 系统音频框架没有 USB 独占 API，应用只能绕开框架，自己 claim USB Audio 接口，
 * 再由应用侧提交等时传输。本文件负责“拿到独占权 + 协商参数 + 把 fd 交出去”：
 *
 *   getDevices → 筛 clazz===1（Audio）且带 ISO OUT 端点的 alt setting
 *   requestRight → connectDevice → claimInterfaceExclusive(force=true)
 *   → setInterface(该 alt setting) → 尽力设置采样率 → getFileDescriptor
 *
 * 为什么 PCM 与 URB 不在这里做：
 *   等时传输是 1ms/125µs 的节拍，且 UAC 需要处理反馈端点与时钟漂移；
 *   壳层与主进程之间只有文件轮询桥（百毫秒级），拿它喂帧必然爆音。
 *   所以 PCM 与 URB 提交放在播放器原生侧（echo-audio-player），壳层只提供：
 *     · 独占后的设备 fd（/dev/bus/usb/... 的 usbfs fd）
 *     · 端点地址 / maxPacketSize / interval / alt setting / 采样率
 *   原生侧拿到 fd 后直接 USBDEVFS_SUBMITURB 提交等时 URB，时序才可控。
 *
 * 与主进程的通道沿用播控中心那套文件桥（进程间同一沙箱目录）：
 *   主进程写 usb-exclusive-request.json  {seq, action, deviceName?, sampleRate?}
 *   壳层写 usb-exclusive-state.json      {seq, action, ok, error, devices, opened}
 */
import { usbManager, BusinessError } from '@kit.BasicServicesKit';
import { fileIo as fs } from '@kit.CoreFileKit';
import hilog from '@ohos.hilog';

const TAG: string = 'UsbExclusive';
const REQUEST_FILE: string = 'usb-exclusive-request.json';
const STATE_FILE: string = 'usb-exclusive-state.json';
/** 主进程写文件很快，400ms 轮询足够跟手，也不会白烧电 */
const POLL_INTERVAL_MS: number = 400;

/** USB Audio Class 类别码 */
const USB_CLASS_AUDIO: number = 1;
/** 端点类型：等时传输（与 usbManager.UsbEndpointTransferType.TRANSFER_TYPE_ISOCHRONOUS 一致） */
const EP_TYPE_ISOCHRONOUS: number = 0x1;
/** 端点方向：主机 → 设备 */
const EP_DIR_OUT: number = 0x00;

export interface UsbAudioAltInfo {
  interfaceId: number;
  alternateSetting: number;
  endpointAddress: number;
  maxPacketSize: number;
  interval: number;
  /** 该 alt setting 下按 48kHz/立体声/16bit 估算的每包帧数，仅用于 UI 展示 */
  estimatedFramesPerPacket: number;
}

export interface UsbAudioDeviceInfo {
  name: string;
  productName: string;
  manufacturerName: string;
  vendorId: number;
  productId: number;
  /** 1 = UAC1.0，2 = UAC2.0（按 AudioControl 接口的 protocol 字段判定） */
  uacVersion: number;
  versions: string;
  alts: Array<UsbAudioAltInfo>;
}

export interface UsbOpenedInfo {
  deviceName: string;
  fd: number;
  interfaceId: number;
  alternateSetting: number;
  endpointAddress: number;
  maxPacketSize: number;
  interval: number;
  sampleRate: number;
  sampleRateConfigured: boolean;
}

export interface UsbExclusiveState {
  seq: number;
  action: string;
  ok: boolean;
  error: string;
  at: number;
  devices: Array<UsbAudioDeviceInfo>;
  opened: UsbOpenedInfo | null;
}

interface UsbExclusiveRequest {
  seq: number;
  action: string;
  deviceName?: string;
  sampleRate?: number;
}

export class UsbAudioExclusiveService {
  private dirProvider: () => string;
  private timer: number = -1;
  private lastSeq: number = 0;
  private pipe: usbManager.USBDevicePipe | undefined = undefined;
  private iface: usbManager.USBInterface | undefined = undefined;
  private opened: UsbOpenedInfo | null = null;
  private lastWritten: string = '';

  constructor(dirProvider: () => string) {
    this.dirProvider = dirProvider;
  }

  start(): void {
    if (this.timer !== -1) {
      return;
    }
    hilog.info(0x0000, TAG, 'usb exclusive service started');
    this.timer = setInterval(() => this.poll(), POLL_INTERVAL_MS);
    // 启动即上报一次设备列表，设置页打开时不用等用户操作
    this.publish(0, 'state', true, '');
  }

  stop(): void {
    if (this.timer !== -1) {
      clearInterval(this.timer);
      this.timer = -1;
    }
    this.close();
  }

  private poll(): void {
    let raw: string = '';
    try {
      const file: string = `${this.dirProvider()}/${REQUEST_FILE}`;
      if (!fs.accessSync(file)) {
        return;
      }
      raw = fs.readTextSync(file).trim();
    } catch (e) {
      return;
    }
    if (raw.length === 0 || raw === this.lastWritten) {
      return;
    }
    this.lastWritten = raw;
    let req: UsbExclusiveRequest;
    try {
      req = JSON.parse(raw) as UsbExclusiveRequest;
    } catch (e) {
      hilog.warn(0x0000, TAG, 'parse request failed');
      return;
    }
    if (req.seq <= this.lastSeq) {
      return;
    }
    this.lastSeq = req.seq;
    this.dispatch(req);
  }

  private dispatch(req: UsbExclusiveRequest): void {
    const action: string = req.action;
    if (action === 'list') {
      let devices: Array<UsbAudioDeviceInfo> = [];
      let error: string = '';
      try {
        devices = this.listDevices();
      } catch (e) {
        error = this.describe(e);
      }
      this.publish(req.seq, action, error.length === 0, error, devices);
      return;
    }
    if (action === 'open') {
      this.handleOpen(req);
      return;
    }
    if (action === 'close') {
      let error: string = '';
      try {
        this.close();
      } catch (e) {
        error = this.describe(e);
      }
      this.publish(req.seq, action, error.length === 0, error, []);
      return;
    }
    this.publish(req.seq, action, false, `未知操作: ${action}`, []);
  }

  private handleOpen(req: UsbExclusiveRequest): void {
    const deviceName: string = req.deviceName ?? '';
    const sampleRate: number = req.sampleRate ?? 48000;
    let error: string = '';
    try {
      this.close();
      this.open(deviceName, sampleRate);
    } catch (e) {
      error = this.describe(e);
      hilog.error(0x0000, TAG, `open failed: ${error}`);
      try {
        this.close();
      } catch (closeErr) {
        hilog.warn(0x0000, TAG, `rollback failed: ${this.describe(closeErr)}`);
      }
    }
    this.publish(req.seq, 'open', error.length === 0, error, []);
  }

  // -------------------------------------------------------------------------
  // 设备枚举
  // -------------------------------------------------------------------------

  private listDevices(): Array<UsbAudioDeviceInfo> {
    const result: Array<UsbAudioDeviceInfo> = [];
    const devices: Array<usbManager.USBDevice> = usbManager.getDevices();
    for (let i = 0; i < devices.length; i++) {
      const info: UsbAudioDeviceInfo | null = this.describeDevice(devices[i]);
      if (info !== null && info.alts.length > 0) {
        result.push(info);
      }
    }
    return result;
  }

  /**
   * 一个 Audio 设备可能同时有 AudioControl(clazz=1,subClass=1) 与
   * AudioStreaming(clazz=1,subClass=2) 两种接口；只有带 ISO OUT 端点的
   * alt setting 才是能出声的那一个，所以这里按“有没有 OUT 等时端点”过滤。
   */
  private describeDevice(device: usbManager.USBDevice): UsbAudioDeviceInfo | null {
    let isAudio: boolean = false;
    let uacVersion: number = 1;
    const alts: Array<UsbAudioAltInfo> = [];

    const configs: Array<usbManager.USBConfiguration> = device.configs;
    for (let c = 0; c < configs.length; c++) {
      const interfaces: Array<usbManager.USBInterface> = configs[c].interfaces;
      for (let i = 0; i < interfaces.length; i++) {
        const itf: usbManager.USBInterface = interfaces[i];
        if (itf.clazz !== USB_CLASS_AUDIO) {
          continue;
        }
        isAudio = true;
        // AudioControl 接口的 protocol 字段即 UAC 版本：0x00/0x01 = 1.x，0x20 = 2.0
        if (itf.subClass === 1 && itf.protocol === 0x20) {
          uacVersion = 2;
        }
        const eps: Array<usbManager.USBEndpoint> = itf.endpoints;
        for (let e = 0; e < eps.length; e++) {
          const ep: usbManager.USBEndpoint = eps[e];
          if (ep.type !== EP_TYPE_ISOCHRONOUS || ep.direction !== EP_DIR_OUT) {
            continue;
          }
          const alt: UsbAudioAltInfo = {
            interfaceId: itf.id,
            alternateSetting: itf.alternateSetting,
            endpointAddress: ep.address,
            maxPacketSize: ep.maxPacketSize,
            interval: ep.interval,
            estimatedFramesPerPacket: this.estimateFrames(ep.maxPacketSize, 48000),
          };
          alts.push(alt);
        }
      }
    }
    if (!isAudio || alts.length === 0) {
      return null;
    }
    // 高带宽 alt setting 优先（同一接口通常 alt1=48k、alt2=96k、alt3=192k）
    alts.sort((a: UsbAudioAltInfo, b: UsbAudioAltInfo) => b.maxPacketSize - a.maxPacketSize);
    const info: UsbAudioDeviceInfo = {
      name: device.name,
      productName: device.productName,
      manufacturerName: device.manufacturerName,
      vendorId: device.vendorId,
      productId: device.productId,
      uacVersion: uacVersion,
      versions: device.version,
      alts: alts,
    };
    return info;
  }

  /** 48k/立体声/16bit 时，一个 1ms 包大约 96 帧；高速设备按 125µs 折算会更小 */
  private estimateFrames(maxPacketSize: number, sampleRate: number): number {
    const bytesPerFrame: number = 4;
    const perMs: number = Math.round(sampleRate / 1000);
    const byRate: number = perMs * bytesPerFrame;
    if (maxPacketSize <= 0) {
      return perMs;
    }
    return Math.max(1, Math.min(perMs, Math.floor(maxPacketSize / bytesPerFrame)));
  }

  // -------------------------------------------------------------------------
  // 独占
  // -------------------------------------------------------------------------

  private open(deviceName: string, sampleRate: number): void {
    if (deviceName.length === 0) {
      throw new Error('未指定 USB 设备');
    }
    let device: usbManager.USBDevice | null = null;
    const devices: Array<usbManager.USBDevice> = usbManager.getDevices();
    for (let i = 0; i < devices.length; i++) {
      if (devices[i].name === deviceName) {
        device = devices[i];
        break;
      }
    }
    if (device === null) {
      throw new Error(`设备不存在或已拔出: ${deviceName}`);
    }
    if (!usbManager.hasRight(deviceName)) {
      // requestRight 会弹系统授权框；这里同步等待不到结果，交给下一轮请求重试
      usbManager.requestRight(deviceName).then((granted: boolean) => {
        hilog.info(0x0000, TAG, `requestRight result: ${granted}`);
      }).catch((err: BusinessError) => {
        hilog.error(0x0000, TAG, `requestRight failed: ${err.code} ${err.message}`);
      });
      throw new Error('需要先授权 USB 设备，请在系统弹框中允许后重试');
    }

    const target: UsbAudioDeviceInfo | null = this.describeDevice(device);
    if (target === null || target.alts.length === 0) {
      throw new Error('该设备没有可用的 USB 音频输出端点');
    }
    const alt: UsbAudioAltInfo = target.alts[0];

    const pipe: usbManager.USBDevicePipe = usbManager.connectDevice(device);
    this.pipe = pipe;

    // 取到带 ISO OUT 端点的那一个 interface 对象（alt setting 要对得上）
    let audioIface: usbManager.USBInterface | undefined = undefined;
    const configs: Array<usbManager.USBConfiguration> = device.configs;
    for (let c = 0; c < configs.length && audioIface === undefined; c++) {
      const interfaces: Array<usbManager.USBInterface> = configs[c].interfaces;
      for (let i = 0; i < interfaces.length; i++) {
        const itf: usbManager.USBInterface = interfaces[i];
        if (itf.id === alt.interfaceId && itf.alternateSetting === alt.alternateSetting) {
          audioIface = itf;
          break;
        }
      }
    }
    if (audioIface === undefined) {
      throw new Error('未找到目标音频接口');
    }

    // 独占声明：API 26 优先用 claimInterfaceExclusive，低版本回落到 claimInterface(force)
    let claimed: boolean = false;
    try {
      usbManager.claimInterfaceExclusive(pipe, audioIface, true,
        (conflict: usbManager.InterfaceConflictInfo) => {
          hilog.warn(0x0000, TAG,
            `interface conflict: bus=${conflict.busNum} dev=${conflict.devAddr} itf=${conflict.interfaceId}`);
        });
      claimed = true;
      hilog.info(0x0000, TAG, 'claimInterfaceExclusive ok');
    } catch (e) {
      hilog.warn(0x0000, TAG, `claimInterfaceExclusive failed: ${this.describe(e)}, fallback`);
    }
    if (!claimed) {
      const ret: number = usbManager.claimInterface(pipe, audioIface, true);
      if (ret !== 0) {
        throw new Error(`claimInterface 失败: ${ret}`);
      }
    }
    this.iface = audioIface;

    // 等时传输必须先 setInterface 激活该 alt setting，否则端点不出包
    const setRet: number = usbManager.setInterface(pipe, audioIface);
    if (setRet !== 0) {
      throw new Error(`setInterface 失败: ${setRet}`);
    }

    const rateConfigured: boolean = this.trySetSampleRate(pipe, alt.endpointAddress, sampleRate);

    const fd: number = usbManager.getFileDescriptor(pipe);
    if (fd < 0) {
      throw new Error(`getFileDescriptor 失败: ${fd}`);
    }

    this.opened = {
      deviceName: deviceName,
      fd: fd,
      interfaceId: alt.interfaceId,
      alternateSetting: alt.alternateSetting,
      endpointAddress: alt.endpointAddress,
      maxPacketSize: alt.maxPacketSize,
      interval: alt.interval,
      sampleRate: sampleRate,
      sampleRateConfigured: rateConfigured,
    };
    hilog.info(0x0000, TAG,
      `usb audio opened: fd=${fd} ep=0x${alt.endpointAddress.toString(16)} ` +
      `alt=${alt.alternateSetting} mps=${alt.maxPacketSize} rate=${sampleRate} setRate=${rateConfigured}`);
  }

  /**
   * 采样率：UAC1.0 走端点类请求 SET_CUR(SAMPLING_FREQ_CONTROL)，
   * bmRequestType=0x22、bRequest=0x01、wValue=0x0100、wIndex=端点地址、3 字节小端。
   * UAC2.0 需要 Clock Source 实体 id，usbManager 不暴露描述符，这里不做猜测，
   * 交给设备默认采样率（多数 DAC 默认 48k），由原生侧按实际 rate 输出。
   */
  private trySetSampleRate(pipe: usbManager.USBDevicePipe, endpointAddress: number,
    sampleRate: number): boolean {
    if (sampleRate <= 0) {
      return false;
    }
    const data: Uint8Array = new Uint8Array(3);
    data[0] = sampleRate & 0xff;
    data[1] = (sampleRate >> 8) & 0xff;
    data[2] = (sampleRate >> 16) & 0xff;
    const params: usbManager.USBDeviceRequestParams = {
      bmRequestType: 0x22,
      bRequest: 0x01,
      wValue: 0x0100,
      wIndex: endpointAddress,
      wLength: 3,
      data: data,
    };
    try {
      usbManager.usbControlTransfer(pipe, params, 500).then((ret: number) => {
        hilog.info(0x0000, TAG, `set sample rate ret=${ret}`);
      }).catch((err: BusinessError) => {
        hilog.warn(0x0000, TAG, `set sample rate failed: ${err.code} ${err.message}`);
      });
      return true;
    } catch (e) {
      hilog.warn(0x0000, TAG, `set sample rate threw: ${this.describe(e)}`);
      return false;
    }
  }

  private close(): void {
    const iface: usbManager.USBInterface | undefined = this.iface;
    const pipe: usbManager.USBDevicePipe | undefined = this.pipe;
    this.iface = undefined;
    this.pipe = undefined;
    this.opened = null;
    if (pipe === undefined) {
      return;
    }
    if (iface !== undefined) {
      try {
        usbManager.releaseInterface(pipe, iface);
      } catch (e) {
        hilog.warn(0x0000, TAG, `releaseInterface failed: ${this.describe(e)}`);
      }
    }
    try {
      usbManager.closePipe(pipe);
    } catch (e) {
      hilog.warn(0x0000, TAG, `closePipe failed: ${this.describe(e)}`);
    }
    hilog.info(0x0000, TAG, 'usb audio closed');
  }

  // -------------------------------------------------------------------------
  // 状态回传
  // -------------------------------------------------------------------------

  private publish(seq: number, action: string, ok: boolean, error: string,
    devices?: Array<UsbAudioDeviceInfo>): void {
    let list: Array<UsbAudioDeviceInfo> = devices ?? [];
    if (devices === undefined) {
      try {
        list = this.listDevices();
      } catch (e) {
        list = [];
      }
    }
    const state: UsbExclusiveState = {
      seq: seq,
      action: action,
      ok: ok,
      error: error,
      at: Date.now(),
      devices: list,
      opened: this.opened,
    };
    try {
      const file: string = `${this.dirProvider()}/${STATE_FILE}`;
      const f = fs.openSync(file, fs.OpenMode.CREATE | fs.OpenMode.READ_WRITE | fs.OpenMode.TRUNC);
      try {
        fs.writeSync(f.fd, JSON.stringify(state));
      } finally {
        fs.closeSync(f);
      }
    } catch (e) {
      hilog.error(0x0000, TAG, `write state failed: ${this.describe(e)}`);
    }
  }

  private describe(e: Object): string {
    const err: BusinessError = e as BusinessError;
    if (err !== undefined && typeof err.message === 'string' && err.message.length > 0) {
      return `${err.code}: ${err.message}`;
    }
    return 'unknown error';
  }
}
