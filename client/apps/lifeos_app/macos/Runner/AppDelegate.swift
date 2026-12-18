import Cocoa
import FlutterMacOS

@main
class AppDelegate: FlutterAppDelegate {
  // TASK-106 D7: the app is menu-bar-resident; closing the main window must
  // keep the poller, pill and popover alive.
  override func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
    return false
  }

  override func applicationSupportsSecureRestorableState(_ app: NSApplication) -> Bool {
    return true
  }

  override func applicationDidFinishLaunching(_ notification: Notification) {
    super.applicationDidFinishLaunching(notification)
    localizeMainMenu()
  }

  override func applicationDidBecomeActive(_ notification: Notification) {
    super.applicationDidBecomeActive(notification)
    // The in-app Settings screen can change the persisted locale while the
    // app stays running; re-apply menu titles when the user returns.
    localizeMainMenu()
  }

  // MARK: - Native menu bar → Flutter shell (T-P7-04)

  @objc func openCommandPalette(_ sender: Any?) {
    ShellMenuBridge.shared.send("command_palette")
  }

  @objc func startQuickCapture(_ sender: Any?) {
    ShellMenuBridge.shared.send("quick_capture")
  }

  @objc func openSettings(_ sender: Any?) {
    ShellMenuBridge.shared.send("settings")
  }

  @objc func showTodayTab(_ sender: Any?) {
    ShellMenuBridge.shared.send("tab_today")
  }

  @objc func showHorizonTab(_ sender: Any?) {
    ShellMenuBridge.shared.send("tab_horizon")
  }

  @objc func showPulseTab(_ sender: Any?) {
    ShellMenuBridge.shared.send("tab_pulse")
  }

  @objc func showFutureSelfTab(_ sender: Any?) {
    ShellMenuBridge.shared.send("tab_future_self")
  }

  // MARK: - Native menu localization (EN / AR, follows persisted locale)

  /// English menu titles from `MainMenu.xib` mapped to Arabic.
  private static let menuTranslations: [String: String] = [
    "About LifeOS": "حول LifeOS",
    "Settings…": "الإعدادات…",
    "Services": "الخدمات",
    "Hide LifeOS": "إخفاء LifeOS",
    "Hide Others": "إخفاء الآخرين",
    "Show All": "إظهار الكل",
    "Quit LifeOS": "إنهاء LifeOS",
    "Edit": "تحرير",
    "Undo": "تراجع",
    "Redo": "إعادة",
    "Cut": "قص",
    "Copy": "نسخ",
    "Paste": "لصق",
    "Paste and Match Style": "لصق ومطابقة النمط",
    "Delete": "حذف",
    "Select All": "تحديد الكل",
    "Find": "بحث",
    "Find…": "بحث…",
    "Find and Replace…": "بحث واستبدال…",
    "Find Next": "بحث عن التالي",
    "Find Previous": "بحث عن السابق",
    "Use Selection for Find": "استخدام التحديد في البحث",
    "Jump to Selection": "الانتقال إلى التحديد",
    "Spelling and Grammar": "الإملاء والقواعد",
    "Show Spelling and Grammar": "إظهار الإملاء والقواعد",
    "Check Document Now": "تدقيق المستند الآن",
    "Check Spelling While Typing": "تدقيق الإملاء أثناء الكتابة",
    "Check Grammar With Spelling": "تدقيق القواعد مع الإملاء",
    "Correct Spelling Automatically": "تصحيح الإملاء تلقائيًا",
    "Substitutions": "الاستبدالات",
    "Show Substitutions": "إظهار الاستبدالات",
    "Smart Copy/Paste": "نسخ/لصق ذكي",
    "Smart Quotes": "اقتباسات ذكية",
    "Smart Dashes": "شرطات ذكية",
    "Smart Links": "روابط ذكية",
    "Data Detectors": "كشف البيانات",
    "Text Replacement": "استبدال النص",
    "Transformations": "التحويلات",
    "Make Upper Case": "تحويل إلى أحرف كبيرة",
    "Make Lower Case": "تحويل إلى أحرف صغيرة",
    "Capitalize": "كتابة أول حرف كبيرًا",
    "Speech": "الكلام",
    "Start Speaking": "بدء التحدث",
    "Stop Speaking": "إيقاف التحدث",
    "View": "عرض",
    "Enter Full Screen": "الدخول إلى ملء الشاشة",
    "Navigate": "التنقل",
    "Today": "اليوم",
    "Horizon": "الأفق",
    "Pulse": "النبض",
    "Future Self": "ذاتك المستقبلية",
    "Command Palette…": "لوحة الأوامر…",
    "Quick Capture": "التقاط سريع",
    "Window": "نافذة",
    "Minimize": "تصغير",
    "Zoom": "تكبير",
    "Bring All to Front": "إحضار الكل إلى المقدمة",
    "Help": "مساعدة",
  ]

  /// Reverse lookup so switching back to English restores the source title.
  private static let menuEnglish: [String: String] = Dictionary(
    uniqueKeysWithValues: menuTranslations.map { ($1, $0) }
  )

  private func preferredLanguageIsArabic() -> Bool {
    let stored = UserDefaults.standard.string(forKey: "flutter.settings.locale")
    if stored == "ar" { return true }
    if stored == "en" { return false }
    return Locale.preferredLanguages.first?.hasPrefix("ar") ?? false
  }

  private func localizeMainMenu() {
    guard let mainMenu = NSApp.mainMenu else { return }
    localizeMenu(mainMenu, arabic: preferredLanguageIsArabic())
  }

  private func localizeMenu(_ menu: NSMenu, arabic: Bool) {
    for item in menu.items {
      item.title = localizedTitle(item.title, arabic: arabic)
      if let submenu = item.submenu {
        submenu.title = localizedTitle(submenu.title, arabic: arabic)
        localizeMenu(submenu, arabic: arabic)
      }
    }
  }

  private func localizedTitle(_ title: String, arabic: Bool) -> String {
    let canonical = Self.menuEnglish[title] ?? title
    if arabic {
      return Self.menuTranslations[canonical] ?? canonical
    }
    return canonical
  }
}
