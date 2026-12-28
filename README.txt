MyWheelReverse
==============

macOS 垂直滾輪方向調整工具。
本說明依本套件附帶的 MyWheelReverse.swift（7058 bytes）撰寫。
建置腳本不修改該 Swift 原始碼。

1. 實際功能
-----------
- 監聽 scrollWheel 事件，只反轉垂直軸的 delta、fixed-point delta、point delta。
- 只修改 scrollWheelEventIsContinuous == 0 的非連續滾動事件。
- 不修改水平滾動軸。
- 提供「要求權限」「啟用」「停用」「結束 App」四個按鈕。
- 啟動後若已取得輔助使用權限，會嘗試自動啟用。
- 關閉主視窗就會退出 App，不是關窗後繼續執行的選單列工具。
- 停用或退出時移除事件來源、停用並清理 event tap。

裝置辨識限制：
本版不是依滑鼠／觸控板硬體 ID 分辨裝置，而是看事件的 continuous 旗標。
觸控板與部分平滑滾動事件通常會被略過，但不能保證所有裝置或驅動都這樣標記。
部分滑鼠或其驅動若送出連續滾動事件，也會被略過；不同裝置需自行測試。
本版沒有速度調整、裝置白名單、水平反轉、登入自動啟動或選單列控制功能。

2. 檔案
-------
請將以下四個檔案放在同一個資料夾：

    MyWheelReverse.swift
    MyWheelReverse-logo.jpg
    build.command
    README.txt

圖示來源是提供的 1080 x 1080 JPG。建置時會轉成標準 iconset，再產生 AppIcon.icns。
不必額外準備 AppIcon.icns，也不需要 Notch 的資源或建置腳本。

3. 系統與建置需求
-----------------
- 在 macOS 上建置；腳本設定產物最低系統版本為 macOS 12.0。
- Apple Command Line Tools 或已選用開發工具的 Xcode，需能使用 xcrun swiftc。
- 使用 macOS 的 sips、iconutil、plutil、codesign、ditto 等系統工具。
- 不需要 Homebrew、CMake、第三方套件或 Python。
- 腳本依 uname -m 建置 arm64 或 x86_64，只產生目前環境架構，不是 Universal App。
- macOS 12.0 是腳本的部署目標，不代表已完成各 macOS 版本的實機相容性測試。

如果尚未安裝 Apple Command Line Tools，在終端機執行：

    xcode-select --install

依系統指示安裝完成，再繼續建置。

4. 建置方法
-----------
在終端機輸入 cd 加空格，將專案資料夾拖入終端機，再按 Return。
確認該資料夾中有上述四個檔案，執行：

    bash ./build.command

使用 bash 執行不需要先設定檔案可執行權限。
若希望用 Finder 雙擊 .command，可先執行：

    chmod +x ./build.command

腳本會：
1) 在 ~/Library/Caches/MyWheelReverseBuild 建立暫存建置資料夾。
2) 將 JPG 轉成各種圖示尺寸並產生 AppIcon.icns。
3) 產生 Info.plist 並編譯 MyWheelReverse.swift。
4) 清理新產物的擴充屬性，使用 ad-hoc 本機簽署，再驗證簽章。
5) 將已驗證的 App 複製到原專案的 dist/MyWheelReverse.app。

完成後 Finder 會選取新 App，但不會自動啟動或安裝。
若 dist 已有同名產物，腳本會保留舊版為帶時間的 backup App；確認無誤後可自行清理。
失敗時不要安裝未完成產物，請保留終端機的第一個 error 起完整訊息。
腳本不使用 sudo、不修改 SIP、不自動授權、不下載第三方原始碼，也不會上傳 GitHub。

5. 版本與 Bundle ID
-------------------
腳本預設：

    APP_VERSION=1.0.0
    BUILD_NUMBER=1
    BUNDLE_ID=local.mywheelreverse.app

這些是新建置腳本的預設值，不是從既有 MyWheelReverse.app 讀取的版本或識別碼。
可以只改環境變數，例如：

    APP_VERSION=1.0.1 BUILD_NUMBER=2 bash ./build.command

若要沿用已安裝舊 App 的識別碼，應先查明原值，再指定 BUNDLE_ID 後建置。
若舊 App 位於 Applications，可讀取：

    /usr/libexec/PlistBuddy -c 'Print :CFBundleIdentifier' /Applications/MyWheelReverse.app/Contents/Info.plist

變更 Bundle ID、簽署身分或重新建置，都可能需要重新確認系統授權。
本套件不保證沿用既有 App 的輔助使用授權。

6. 安裝與使用
-------------
1) 先結束正在執行的舊 MyWheelReverse。
2) 將 dist/MyWheelReverse.app 移至 Applications，必要時取代舊版。
3) 從 Applications 開啟這個固定位置的 App，避免誤開 dist 或 backup 副本。
4) 按「要求權限」，依系統提示允許這個 App 使用所需權限。
   多數 macOS 版本可在「系統設定 → 隱私權與安全性 → 輔助使用」管理；
   不同版本的名稱／分組可能不同，請以實際系統畫面為準。
5) 返回 App 按「啟用」。必要時完全退出後重開。
6) 要停止反轉按「停用」；按「結束 App」或關閉主視窗就會退出。

原始碼會先使用 AXIsProcessTrusted 檢查輔助使用信任狀態。
若顯示無法建立事件 tap，請確認權限授予的是目前 Applications 裡的這一份 App。
更新後若仍有權限問題，可在系統設定移除舊項目，再手動加入並允許目前版本。
不要以停用 SIP、全域關閉 Gatekeeper 或直接修改 TCC 資料庫的方式處理。
系統權限屬敏感授權，請先檢查你信任的原始碼，再決定是否允許。

7. 原始碼的資料處理範圍
-----------------------
就本套件附帶的 Swift 原始碼而言：
- event tap 的事件遮罩只有 scrollWheel，沒有要求鍵盤事件。
- 沒有網路請求、遙測或輸入內容記錄的程式碼。
- 沒有額外的事件日誌或檔案儲存實作。
- 只在事件回呼中調整符合條件的垂直滾動值。

這些描述只適用於這一份原始碼，不是對未來修改版、所有驅動程式或整個作業系統的保證。

8. 簽署、公證與散布
-------------------
預設 codesign --sign - 是本機 ad-hoc 簽署，不是 Developer ID 簽署，也沒有 Apple 公證。
簽章驗證成功只代表該次簽章檢查成功，不代表通過 App Store 審查或 Gatekeeper 一定放行。
這份腳本產生一般本機 App，沒有設定 App Sandbox，也不是 Mac App Store 專案。
正式發布供他人下載前，應依需求另外處理 Developer ID 簽署、公證與發布測試。
不要宣稱這份腳本的產物已通過 Apple 安全驗證。

若要製作 GitHub Releases 附件，可在專案資料夾壓縮已建置的 App，例如：

    ditto -c -k --sequesterRsrc --keepParent dist/MyWheelReverse.app MyWheelReverse.zip

請在 Release 說明真實標示版本、架構、測試環境與簽署／公證狀態。

9. GitHub 與授權
---------------
原始碼儲存庫可放 Swift、JPG、build.command、README，以及作者自行選定的 LICENSE。
不要把 dist、快取、簽署私鑰或私人資料當成原始碼一起上傳。
可另建立 .gitignore，至少排除：

    .DS_Store
    dist/
    .build/
    *.app/
    *.zip
    *.p12
    *.pfx
    *.p8

本套件未擅自替作者決定開源授權，也未附上 MIT 或其他 LICENSE。
正式開源前，請確認原始碼與圖示的散布權利，再選擇授權並加入完整 LICENSE。
單純公開程式碼，不會自動授予別人任意使用、修改、散布的完整權利。

10. 驗證狀態
------------
已檢查這份建置腳本的 Bash 語法、Info.plist 範本、圖示尺寸規劃與輸入檔案配置。
套件中的 Swift 與 JPG 原檔未修改。
製作環境不是 macOS，尚未實際執行 sips/iconutil、Swift 編譯、codesign 或滑鼠／權限測試。
請在你的 Mac 完成建置並驗證後，再發布預先編譯的 App。
