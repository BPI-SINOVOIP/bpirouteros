# BpiRouter 烧录手册

[English](INSTALLATION.md) · [功能与限制](FEATURES.zh-CN.md)

请使用与准备安装的版本配套的文件和功能说明。
本手册用于 v1.7 首次安装和完整重装。
安装会清除目标存储中的设置和数据，不要从其他厂商固件直接升级。

### 更新已安装的 BpiRouter

从 v1.6 更新时，请先备份设置，再按照发布说明，在“系统 → 固件”中使用对应型号的升级镜像。
确认管理页面和网络连接正常后再确认固件试用。第 1 节列出的文件用于完整安装。

### 旧版迁移（从 BpiRouter v1.5 到 v1.6）

以下说明仅适用于 v1.5 已有的七个型号。这一步请使用 v1.6 配套文件。

- **OpenWrt One：**提前备份设置，使用**第 3 节的 v1.6 One flashkit 及串口
  下载工具**完整重装。无论是否保留设置，都不能在线升级，也不能用旧固件的
  按键加 U 盘方式完成迁移。不要绕过镜像不兼容提示。之后的 v1.6 更新仍保留
  A/B 恢复，但不能回退到原来的 v1.5；如需返回 v1.5，须按其完整安装步骤重装。
- **其余六个型号：**在“系统 → 固件”使用准确型号的 v1.6 升级镜像，遵循该版本
  的升级说明。先备份，检查管理和网络连接正常后再确认固件试用。新设备或其他
  厂商系统请使用下面的完整安装步骤。

重装后先完成初始设置，再恢复设置备份。任何板型恢复旧备份都可能超出八个
多 WAN 接口的上限，恢复前请阅读[多 WAN 恢复说明](FEATURES.zh-CN.md#多条上网线路)。
下载的备份不会转移远程组网身份。

## 1. 准备并选择正确下载

需要电脑、有线 LAN 连接、适合板子的稳定电源，以及下表对应的安装介质。
使用串口终端查看安装进度。需要保留的文件和设置，请提前另存。

| 准确型号 | 下载目录 | 安装文件 |
|---|---|---|
| BPI-R4 | `bpi-r4` | `openwrt-mediatek-filogic-bananapi_bpi-r4-sdcard.img.gz` |
| BPI-R3 | `bpi-r3` | `openwrt-mediatek-filogic-bananapi_bpi-r3-sdcard.img.gz` |
| BPI-R4-Lite | `bpi-r4-lite` | `openwrt-mediatek-filogic-bananapi_bpi-r4-lite-sdcard.img.gz` |
| BPI-R4-Pro 8X | `bpi-r4-pro` | `openwrt-mediatek-filogic-bananapi_bpi-r4-pro-8x-sdcard.img.gz` |
| BPI-R4-Pro 4E | `bpi-r4-pro-4e` | `openwrt-mediatek-filogic-bananapi_bpi-r4-pro-4e-sdcard.img.gz` |
| BPI-R3-Mini | `bpi-r3-mini` | `openwrt-mediatek-filogic-bananapi_bpi-r3-mini-flashkit.tar.gz` |
| OpenWrt One | `openwrt-one` | `openwrt-mediatek-filogic-openwrt_one-flashkit.tar.gz` |
| BPI-R4-Mini A（自 v1.7 起） | `bpi-r4-mini` | `openwrt-mediatek-filogic-bananapi_bpi-r4-mini-flashkit.tar.gz` |

8X 和 4E、不同板型、不同版本之间不得混用文件。
`sysupgrade.itb` 不是首次安装文件。不要猜测存储位置并写入单独文件。

核对安装文件的 SHA-256 与下载页面提供的值是否一致。
Linux 可运行 `sha256sum <下载文件>`；Windows PowerShell 可运行
`Get-FileHash <下载文件> -Algorithm SHA256`。将占位符替换为准确文件名。
若结果不一致，不要烧录，应重新下载。

按厂家对准确硬件修订版的说明连接串口适配器，确认电压和引脚匹配，
不要将适配器的供电引脚连接到板子。终端设置为
**115200 波特率、8 数据位、无校验、1 停止位、无流控**。
同一时刻只能有一个程序占用该串口。

改变启动拨码、更换安装介质或 SIM 卡前必须断电。写入期间不得断电。
如果串口出现读取、写入或校验错误，应停止；返回命令提示符或指示灯变化，
本身不代表安装成功。

## 2. 带 SD 卡槽的板型

适用于 R4、R3、R4-Lite、R4-Pro 8X 和 R4-Pro 4E。
SD 卡是安装介质，不是日常运行系统的存储。
安装依次选择 **SD → NAND → eMMC** 启动，三个阶段都必须完成。

### 准备 SD 卡及启动选择

1. 使用支持写后校验的磁盘镜像写入工具，选择表中准确的 `.img.gz` 文件，
   目标选择 SD 卡。这会清除 SD 卡，务必区分它与电脑硬盘。
2. 如果工具不支持 `.gz`，先解压，再写入得到的 `.img` 文件。
   不能只是把这两个文件之一复制到格式化后的卡里。
3. 等待写入和校验均成功后，安全弹出 SD 卡。
4. 根据厂家对本板硬件修订版的说明找到启动拨码，开始前确认 SD、NAND
   和 eMMC 三种设置。不同板型或修订版的 ON/OFF 位置不能互相套用。

| 型号 | 启动选择开关 | 还需确认的选择 |
|---|---|---|
| R4 | SW3 | 中间阶段选择 NAND，而非 NOR。 |
| R3 | SW1 | 选择 NAND 而非 NOR；第一阶段保证 SD 可用，第二、三阶段保证 eMMC 可用。 |
| R4-Lite | SW3 | 选择 NAND 而非 NOR；第一阶段保证 SD 可用，第二、三阶段保证 eMMC 可用。 |
| R4-Pro 8X / 4E | SW3 | 中间阶段选择 NAND 而非 NOR，不要改动内存跳线。 |

如果板上标识无法明确对应这些设置，先向比派公司获取正确拨码位置，
确认后再操作。不要根据其他型号的照片猜测。

### 安装

1. **SD 阶段：**断电，选择 SD 启动，插入准备好的 SD 卡，连接串口后上电。
   不按键打断自动启动。等待写入结束、串口返回命令提示符且没有错误。
   这一阶段没有 Web 页面。
2. **NAND 阶段：**确认上一步成功后断电，取出 SD 卡，选择 NAND 启动并
   保证 eMMC 可用，再上电。安装自动继续。等所有写入无错误完成后再断电。
   这一阶段仍没有 Web 页面。
3. **eMMC 阶段：**选择 eMMC 启动后上电，等待系统启动，继续第 4 节。
   日常使用保持这一设置。

日常使用不要重新进入 NAND 安装阶段，否则可能清除设置并重装系统。
判断是否可以继续时以串口提示为准，不要只看指示灯颜色。

## 3. 不带 SD 卡槽的板型

适用于 BPI-R3-Mini、OpenWrt One 和 BPI-R4-Mini A。准备对应 flashkit、FAT32 格式的
U 盘、串口适配器（BPI-R4-Mini A 不需要）和 x86_64 Linux 电脑。安装包中的文件应保持配套。
BPI-R4-Mini A 的第 3 至 5 步不同，见[该板的小节](#bpi-r4-mini-a)。

### 准备 U 盘并启动安装程序

1. 将准确型号的 `flashkit.tar.gz` 解压到一个新目录，在该目录运行
   `sha256sum -c SHA256SUMS`，所有项目都必须通过。
2. 将 `snand-factory.bin` 和 `snand-factory.crc` **两个文件一起**复制到
   U 盘根目录，保持文件名不变，再从电脑安全弹出。
3. 板子断电时插入 U 盘、连接串口适配器。按厂家说明进入该板的串口下载
   模式。运行下载工具前关闭串口终端。
4. 在解压出的安装包目录运行下列命令，将 `/dev/ttyUSB0` 替换为
   适配器的实际串口：

   ```bash
   ./mtk_uartboot -s /dev/ttyUSB0 -p ram-ddr4-bl2.bin --aarch64 -f snand-uboot.fip
   ```

5. 按串口下载连接要求上电或复位。工具结束并释放串口后，重新打开串口终端。
   准备好的 U 盘已插入时，安装将自动开始，不要打断。
   此过程可能清除板载存储。

首次安装应使用此下载入口，不要假设原厂固件具有相同的 USB 安装功能。

### BPI-R3-Mini 后续步骤

1. 等待 `NAND OK: remove USB, strap NAND, power-cycle`。
   若写入或校验失败，不要继续下一步。
2. 断电，取出 U 盘，选择 NAND 启动并保证 eMMC 可用，再上电。
   等待 `eMMC OK: set strap to eMMC and power-cycle`。
3. 断电，选择 eMMC 启动，再上电，继续第 4 节。

### BPI-R4-Mini A

此板自带 USB 转串口，不需要另接串口适配器；它在 Linux 上通常是 `/dev/ttyACM0`。
下载工具必须使用下面的波特率参数，默认速率在此板上会失败。
开始前按厂家说明确认 NAND 和 eMMC 两档的拨码位置；板上标识不明确时，先向比派公司
获取，不要猜测。

1. 完成上面的第 1、2 步。板子断电时插入 U 盘，用 USB 线将板子的串口连接到电脑。
   U 盘必须在上电前插好，否则不会装入新版本。
2. 关闭串口终端，在解压出的安装包目录运行下列命令，将 `/dev/ttyACM0` 替换为实际串口：

   ```bash
   ./mtk_uartboot -s /dev/ttyACM0 -p ram-comb-bl2.bin --aarch64 -f snand-uboot.fip \
       --brom-load-baudrate 115200 --bl2-load-baudrate 460800
   ```

3. 工具显示 `Handshake...` 后给板子上电，启动拨码不需要改动。约一分钟后工具结束，
   重新打开串口终端。等待 `NAND OK: remove USB, strap NAND, power-cycle`。
   若写入或校验失败，不要继续下一步。若此处出现的是 `eMMC OK` 或
   `eMMC INSTALL FAILED`，说明没有读到 U 盘，新版本没有装入：断电，检查 U 盘和
   两个文件后从第 1 步重来。
4. 断电，取出 U 盘，将拨码拨到 NAND 启动，再上电。
   等待 `eMMC OK: set strap to eMMC and power-cycle`。若显示 `eMMC INSTALL FAILED`，不要继续。
5. 断电，将拨码拨到 eMMC 启动，再上电，继续第 4 节。

### OpenWrt One 后续步骤

1. 通过下载工具启动的安装程序会自动读取 U 盘，此入口不需要按恢复键。
2. 等待 `PROVISION OK - booting NAND` 和自动重启。
   写入完成后断电，取出 U 盘，选择 NAND 启动后上电，继续第 4 节。
   此板没有 eMMC 阶段。
3. 仅在已通过串口下载工具安装 v1.6 或更新版本的分区布局后，才可使用 NAND 启动按键
   入口进行后续完整重装。选择 NAND 启动，在断电时插入同版本配套 U 盘，
   按住背面的 reset/back 键上电，等待
   `USB restore done - rebooting`。此操作同样清除设置。
   若该入口不可用，使用前面的下载工具步骤。USB 接口侧的前面按钮属于另一种
   恢复入口，不要在本步骤中替代使用。

## 4. 首次登录

1. 用网线把电脑连接到 LAN 口，不要接 WAN 口。自 v1.6.1 起，新装或恢复出厂的路由器
   在设置 Wi-Fi 密码之前不开 Wi-Fi，所以首次设置需要网线；没有网口的电脑需要 USB 网卡。
   更早的版本出厂即用共用密码开启 Wi-Fi；向导中跳过 Wi-Fi 设置时，完成设置后仍沿用这个密码。
   电脑设置为自动获取地址。避免同一网络中另一台路由器也使用 `192.168.100.1`。
2. 打开 `https://192.168.100.1`。若浏览器提示本地证书警告，
   确认连接的是自己的路由器后再继续。
3. 完成初始设置。自 v1.6.1 起，核对按浏览器自动填写的国家或地区和时区；设置新的管理员密码，
   需要现在用 Wi-Fi 的话再设置你自己的 Wi-Fi 密码，也可以跳过，以后在
   **网络 → 局域网与无线** 中开启。不要沿用示例密码。
   完整重新安装后应进入初始设置，而不是要求输入原系统密码。
4. 在首页或系统页检查板型和 BpiRouter 产品版本。接好上网线路或开启
   手机 USB 共享，用电脑确认可以上网。设置 Guest、IoT、多 WAN 或 VPN
   前，请阅读[功能说明](FEATURES.zh-CN.md)。

## 5. 常见问题

- **下载文件或安装包校验失败：**停止，重新下载同一型号的配套文件，
  不要关闭校验。
- **安装程序报错：**记下最后完成的阶段和错误提示，检查文件、安装介质、
  启动选择和供电。写入失败后不要继续下一阶段。
- **最终启动后没有 Web 页面：**检查最终启动选择、LAN 网线、自动获取
  地址设置，以及是否有其他路由器使用相同地址。
- **需要完整重装：**保存所需内容后，重新执行本板对应的步骤。
  重装会清除设置，不要替换成其他板型镜像或手工改写存储区域。

烧录问题请联系[比派公司](https://www.banana-pi.org/contact-us/)，
或前往[比派官方论坛](https://forum.banana-pi.org/)，说明准确板型、产品版本
（如能查看）、安装阶段和错误提示。不要发送密码、令牌、私钥或 SIM 卡标识。
