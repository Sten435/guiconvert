import Cocoa
import CoreText
import FlutterMacOS

private enum Win95Palette {
  // Exact Flutter95 colors
  static let gray0 = NSColor(red: 230.0 / 255.0, green: 230.0 / 255.0, blue: 230.0 / 255.0, alpha: 1.0) // 0xFFE6E6E6
  static let gray1 = NSColor(red: 210.0 / 255.0, green: 210.0 / 255.0, blue: 210.0 / 255.0, alpha: 1.0) // 0xFFD2D2D2
  static let gray2 = NSColor(red: 195.0 / 255.0, green: 199.0 / 255.0, blue: 203.0 / 255.0, alpha: 1.0) // 0xFFC3C7CB
  static let gray3 = NSColor(red: 134.0 / 255.0, green: 138.0 / 255.0, blue: 142.0 / 255.0, alpha: 1.0) // 0xFF868A8E
  static let primary = NSColor(red: 0.0, green: 14.0 / 255.0, blue: 122.0 / 255.0, alpha: 1.0) // 0xFF000E7A
  static let secondary = NSColor(red: 85.0 / 255.0, green: 170.0 / 255.0, blue: 170.0 / 255.0, alpha: 1.0) // 0xFF55AAAA
  static let headerLight = NSColor(red: 16.0 / 255.0, green: 52.0 / 255.0, blue: 166.0 / 255.0, alpha: 1.0) // 0xFF1034A6
  static let white = NSColor.white
  static let black = NSColor(red: 5.0 / 255.0, green: 6.0 / 255.0, blue: 8.0 / 255.0, alpha: 1.0) // RGBO(5,6,8,1)
  static let tooltipBackground = NSColor(red: 1.0, green: 1.0, blue: 227.0 / 255.0, alpha: 1.0) // 0xFFFFFFE3
  static let titleTextActive = gray0
  static let titleTextInactive = gray2

  static let background = gray1
  static let elevationWidth: CGFloat = 1.5
}

private func strokeWin95Line(from: NSPoint, to: NSPoint, color: NSColor, width: CGFloat = Win95Palette.elevationWidth) {
  color.setStroke()
  let path = NSBezierPath()
  path.lineWidth = width
  path.move(to: from)
  path.line(to: to)
  path.stroke()
}

final class Win95PanelView: NSView {
  override var isFlipped: Bool { true }

  private func drawWin95Frame(in rect: NSRect) {
    // Flutter95.elevatedDecorationOutside
    strokeWin95Line(from: NSPoint(x: rect.minX, y: rect.minY), to: NSPoint(x: rect.maxX, y: rect.minY), color: Win95Palette.white)
    strokeWin95Line(from: NSPoint(x: rect.minX, y: rect.minY), to: NSPoint(x: rect.minX, y: rect.maxY), color: Win95Palette.white)
    strokeWin95Line(from: NSPoint(x: rect.minX, y: rect.maxY), to: NSPoint(x: rect.maxX, y: rect.maxY), color: Win95Palette.gray3)
    strokeWin95Line(from: NSPoint(x: rect.maxX, y: rect.minY), to: NSPoint(x: rect.maxX, y: rect.maxY), color: Win95Palette.gray3)

    let inset = Win95Palette.elevationWidth
    let inner = rect.insetBy(dx: inset, dy: inset)

    // Flutter95.elevatedDecoration
    strokeWin95Line(from: NSPoint(x: inner.minX, y: inner.minY), to: NSPoint(x: inner.maxX, y: inner.minY), color: Win95Palette.gray0)
    strokeWin95Line(from: NSPoint(x: inner.minX, y: inner.minY), to: NSPoint(x: inner.minX, y: inner.maxY), color: Win95Palette.gray0)
    strokeWin95Line(from: NSPoint(x: inner.minX, y: inner.maxY), to: NSPoint(x: inner.maxX, y: inner.maxY), color: Win95Palette.gray2)
    strokeWin95Line(from: NSPoint(x: inner.maxX, y: inner.minY), to: NSPoint(x: inner.maxX, y: inner.maxY), color: Win95Palette.gray2)
  }

  override func draw(_ dirtyRect: NSRect) {
    super.draw(dirtyRect)

    Win95Palette.background.setFill()
    bounds.fill()
    drawWin95Frame(in: bounds.insetBy(dx: 0.5, dy: 0.5))
  }
}

final class Win95TitleBarView: NSView {
  override var isFlipped: Bool { true }
  var isActive = true {
    didSet {
      needsDisplay = true
    }
  }

  override func draw(_ dirtyRect: NSRect) {
    super.draw(dirtyRect)

    let gradientColors: [NSColor] = [Win95Palette.headerLight]
    let gradient = NSGradient(colors: gradientColors)
    gradient?.draw(in: bounds, angle: 0)

    // Keep accents strictly in blue tones.
    strokeWin95Line(from: NSPoint(x: 0, y: 0), to: NSPoint(x: bounds.width, y: 0), color: Win95Palette.headerLight)
    strokeWin95Line(from: NSPoint(x: 0, y: 0), to: NSPoint(x: 0, y: bounds.height), color: Win95Palette.headerLight)

    // Bottom separator in blue to avoid gray cast.
    strokeWin95Line(from: NSPoint(x: 0, y: bounds.height - 2), to: NSPoint(x: bounds.width, y: bounds.height - 2), color: Win95Palette.primary)
  }

  override func mouseDown(with event: NSEvent) {
    window?.performDrag(with: event)
  }
}

final class Win95Button: NSButton {
  enum Symbol {
    case close
    case minimize
  }

  private let symbol: Symbol
  override var isFlipped: Bool { true }

  private func configureSquareCorners() {
    wantsLayer = true
    layer?.cornerRadius = 0
    layer?.masksToBounds = true
  }

  init(symbol: Symbol) {
    self.symbol = symbol
    super.init(frame: .zero)
    isBordered = false
    focusRingType = .none
    setButtonType(.momentaryChange)
    configureSquareCorners()
  }

  override init(frame frameRect: NSRect) {
    self.symbol = .close
    super.init(frame: frameRect)
    isBordered = false
    focusRingType = .none
    setButtonType(.momentaryChange)
    configureSquareCorners()
  }

  required init?(coder: NSCoder) {
    self.symbol = .close
    super.init(coder: coder)
    isBordered = false
    focusRingType = .none
    setButtonType(.momentaryChange)
    configureSquareCorners()
  }

  override func layout() {
    super.layout()
    layer?.cornerRadius = 0
  }

  override func draw(_ dirtyRect: NSRect) {
    let rect = bounds
    let pressed = isHighlighted

    Win95Palette.background.setFill()
    rect.fill()

    let outerRect = rect.insetBy(dx: 0.5, dy: 0.5)
    if pressed {
      // Flutter95.pressedDecorationOutside
      strokeWin95Line(from: NSPoint(x: outerRect.minX, y: outerRect.minY), to: NSPoint(x: outerRect.maxX, y: outerRect.minY), color: Win95Palette.gray3)
      strokeWin95Line(from: NSPoint(x: outerRect.minX, y: outerRect.minY), to: NSPoint(x: outerRect.minX, y: outerRect.maxY), color: Win95Palette.gray3)
      strokeWin95Line(from: NSPoint(x: outerRect.minX, y: outerRect.maxY), to: NSPoint(x: outerRect.maxX, y: outerRect.maxY), color: Win95Palette.white)
      strokeWin95Line(from: NSPoint(x: outerRect.maxX, y: outerRect.minY), to: NSPoint(x: outerRect.maxX, y: outerRect.maxY), color: Win95Palette.white)

      let inner = outerRect.insetBy(dx: Win95Palette.elevationWidth, dy: Win95Palette.elevationWidth)
      // Flutter95.pressedDecoration
      strokeWin95Line(from: NSPoint(x: inner.minX, y: inner.minY), to: NSPoint(x: inner.maxX, y: inner.minY), color: Win95Palette.gray2)
      strokeWin95Line(from: NSPoint(x: inner.minX, y: inner.minY), to: NSPoint(x: inner.minX, y: inner.maxY), color: Win95Palette.gray2)
      strokeWin95Line(from: NSPoint(x: inner.minX, y: inner.maxY), to: NSPoint(x: inner.maxX, y: inner.maxY), color: Win95Palette.gray0)
      strokeWin95Line(from: NSPoint(x: inner.maxX, y: inner.minY), to: NSPoint(x: inner.maxX, y: inner.maxY), color: Win95Palette.gray0)
    } else {
      // Flutter95.elevatedDecorationOutside
      strokeWin95Line(from: NSPoint(x: outerRect.minX, y: outerRect.minY), to: NSPoint(x: outerRect.maxX, y: outerRect.minY), color: Win95Palette.white)
      strokeWin95Line(from: NSPoint(x: outerRect.minX, y: outerRect.minY), to: NSPoint(x: outerRect.minX, y: outerRect.maxY), color: Win95Palette.white)
      strokeWin95Line(from: NSPoint(x: outerRect.minX, y: outerRect.maxY), to: NSPoint(x: outerRect.maxX, y: outerRect.maxY), color: Win95Palette.gray3)
      strokeWin95Line(from: NSPoint(x: outerRect.maxX, y: outerRect.minY), to: NSPoint(x: outerRect.maxX, y: outerRect.maxY), color: Win95Palette.gray3)

      let inner = outerRect.insetBy(dx: Win95Palette.elevationWidth, dy: Win95Palette.elevationWidth)
      // Flutter95.elevatedDecoration
      strokeWin95Line(from: NSPoint(x: inner.minX, y: inner.minY), to: NSPoint(x: inner.maxX, y: inner.minY), color: Win95Palette.gray0)
      strokeWin95Line(from: NSPoint(x: inner.minX, y: inner.minY), to: NSPoint(x: inner.minX, y: inner.maxY), color: Win95Palette.gray0)
      strokeWin95Line(from: NSPoint(x: inner.minX, y: inner.maxY), to: NSPoint(x: inner.maxX, y: inner.maxY), color: Win95Palette.gray2)
      strokeWin95Line(from: NSPoint(x: inner.maxX, y: inner.minY), to: NSPoint(x: inner.maxX, y: inner.maxY), color: Win95Palette.gray2)
    }

    let glyphOffset: CGFloat = pressed ? 1 : 0
    Win95Palette.black.setStroke()
    let glyph = NSBezierPath()
    switch symbol {
    case .close:
      let cx = floor(rect.midX) + glyphOffset
      let cy = floor(rect.midY) + glyphOffset
      glyph.move(to: NSPoint(x: cx - 2.5, y: cy - 2.5))
      glyph.line(to: NSPoint(x: cx + 2.5, y: cy + 2.5))
      glyph.move(to: NSPoint(x: cx + 2.5, y: cy - 2.5))
      glyph.line(to: NSPoint(x: cx - 2.5, y: cy + 2.5))
    case .minimize:
      let y = floor(rect.maxY) - 4 + glyphOffset
      glyph.move(to: NSPoint(x: 4 + glyphOffset, y: y))
      glyph.line(to: NSPoint(x: rect.width - 4 + glyphOffset, y: y))
    }
    glyph.lineWidth = 1.0
    glyph.stroke()
  }
}

class MainFlutterWindow: NSWindow {
  private let titleBarHeight: CGFloat = 26
  private let titleBarVerticalPadding: CGFloat = 4
  private var titleBarView: Win95TitleBarView?
  private var titleLabelField: NSTextField?

  override var canBecomeKey: Bool {
    true
  }

  override var canBecomeMain: Bool {
    true
  }

  private func registerBundledWindows95Font() {
    guard let frameworksPath = Bundle.main.privateFrameworksPath else {
      return
    }

    let fontPath = frameworksPath + "/App.framework/Resources/flutter_assets/assets/fonts/MS-Sans-Serif.ttf"
    let fontURL = URL(fileURLWithPath: fontPath)
    guard FileManager.default.fileExists(atPath: fontURL.path) else {
      return
    }

    var registrationError: Unmanaged<CFError>?
    CTFontManagerRegisterFontsForURL(fontURL as CFURL, .process, &registrationError)
  }

  private func windows95TitleFont(size: CGFloat) -> NSFont {
    let candidates = [
      "MS Sans Serif",
      "Microsoft Sans Serif",
      "Windows95",
    ]

    for name in candidates {
      if let font = NSFont(name: name, size: size) {
        return font
      }
    }

    return NSFont.systemFont(ofSize: size, weight: .regular)
  }

  override func becomeKey() {
    super.becomeKey()
    updateWindowActiveAppearance()
  }

  override func resignKey() {
    super.resignKey()
    updateWindowActiveAppearance()
  }

  private func updateWindowActiveAppearance() {
    let isActive = isKeyWindow
    titleBarView?.isActive = isActive
    titleBarView?.layer?.backgroundColor = NSColor.clear.cgColor
    titleBarView?.needsDisplay = true
    titleLabelField?.textColor = isActive ? Win95Palette.titleTextActive : Win95Palette.titleTextInactive
    titleLabelField?.shadow = nil
  }

  @objc private func onClosePressed(_ sender: NSButton) {
    close()
  }

  @objc private func onMinimizePressed(_ sender: NSButton) {
    miniaturize(nil)
  }

  override func awakeFromNib() {
    let flutterViewController = FlutterViewController()
    let fixedSize = NSSize(width: 500, height: 550)

    super.awakeFromNib()

    registerBundledWindows95Font()

    let rootView = Win95PanelView()
    rootView.translatesAutoresizingMaskIntoConstraints = false

    let titleBar = Win95TitleBarView()
    titleBar.translatesAutoresizingMaskIntoConstraints = false
    titleBar.wantsLayer = true
    titleBarView = titleBar

    let titleLabel = NSTextField(labelWithString: "guiConvert")
    titleLabel.translatesAutoresizingMaskIntoConstraints = false
    titleLabel.textColor = Win95Palette.titleTextActive
    titleLabel.font = windows95TitleFont(size: 16)
    titleLabel.drawsBackground = false
    titleLabel.isBezeled = false
    titleLabel.isEditable = false
    titleLabel.isSelectable = false
    titleLabelField = titleLabel

    let minimizeButton = Win95Button(symbol: .minimize)
    minimizeButton.target = self
    minimizeButton.action = #selector(onMinimizePressed(_:))
    minimizeButton.translatesAutoresizingMaskIntoConstraints = false

    let closeButton = Win95Button(symbol: .close)
    closeButton.target = self
    closeButton.action = #selector(onClosePressed(_:))
    closeButton.translatesAutoresizingMaskIntoConstraints = false

    flutterViewController.view.translatesAutoresizingMaskIntoConstraints = false

    titleBar.addSubview(titleLabel)
    titleBar.addSubview(minimizeButton)
    titleBar.addSubview(closeButton)
    rootView.addSubview(titleBar)
    rootView.addSubview(flutterViewController.view)

    let containerViewController = NSViewController()
    containerViewController.view = rootView
    containerViewController.addChild(flutterViewController)
    self.contentViewController = containerViewController

    // Register plugins after the Flutter view is attached so macOS plugins
    // that require registrar.view.window (like desktop_drop) can initialize.
    RegisterGeneratedPlugins(registry: flutterViewController)

    NSLayoutConstraint.activate([
      titleBar.topAnchor.constraint(equalTo: rootView.topAnchor),
      titleBar.leadingAnchor.constraint(equalTo: rootView.leadingAnchor),
      titleBar.trailingAnchor.constraint(equalTo: rootView.trailingAnchor),
      titleBar.heightAnchor.constraint(equalToConstant: titleBarHeight),

      titleLabel.leadingAnchor.constraint(equalTo: titleBar.leadingAnchor, constant: 8),
      titleLabel.centerYAnchor.constraint(equalTo: titleBar.centerYAnchor),
      titleLabel.topAnchor.constraint(greaterThanOrEqualTo: titleBar.topAnchor, constant: titleBarVerticalPadding),
      titleLabel.bottomAnchor.constraint(lessThanOrEqualTo: titleBar.bottomAnchor, constant: -titleBarVerticalPadding),

      closeButton.trailingAnchor.constraint(equalTo: titleBar.trailingAnchor, constant: -6),
      closeButton.centerYAnchor.constraint(equalTo: titleBar.centerYAnchor),
      closeButton.widthAnchor.constraint(equalToConstant: 16),
      closeButton.heightAnchor.constraint(equalToConstant: 13),
      closeButton.topAnchor.constraint(greaterThanOrEqualTo: titleBar.topAnchor, constant: titleBarVerticalPadding),
      closeButton.bottomAnchor.constraint(lessThanOrEqualTo: titleBar.bottomAnchor, constant: -titleBarVerticalPadding),

      minimizeButton.trailingAnchor.constraint(equalTo: closeButton.leadingAnchor, constant: -4),
      minimizeButton.centerYAnchor.constraint(equalTo: titleBar.centerYAnchor),
      minimizeButton.widthAnchor.constraint(equalToConstant: 16),
      minimizeButton.heightAnchor.constraint(equalToConstant: 13),
      minimizeButton.topAnchor.constraint(greaterThanOrEqualTo: titleBar.topAnchor, constant: titleBarVerticalPadding),
      minimizeButton.bottomAnchor.constraint(lessThanOrEqualTo: titleBar.bottomAnchor, constant: -titleBarVerticalPadding),

      flutterViewController.view.topAnchor.constraint(equalTo: titleBar.bottomAnchor),
      flutterViewController.view.leadingAnchor.constraint(equalTo: rootView.leadingAnchor),
      flutterViewController.view.trailingAnchor.constraint(equalTo: rootView.trailingAnchor),
      flutterViewController.view.bottomAnchor.constraint(equalTo: rootView.bottomAnchor),
    ])

    // size, minimumSize, maximumSize = 500x500
    self.setContentSize(fixedSize)
    self.minSize = fixedSize
    self.maxSize = fixedSize

    // Remove native macOS title bar/chrome and use custom app bar only.
    self.styleMask = [.borderless, .miniaturizable]
    self.titleVisibility = .hidden
    self.titlebarAppearsTransparent = true
    self.isOpaque = false
    self.backgroundColor = .clear
    self.hasShadow = true

    // Outer window rounding.
    self.contentView?.wantsLayer = true
    self.contentView?.layer?.cornerRadius = 1
    self.contentView?.layer?.masksToBounds = true

    // center: true
    self.center()

    // show + focus
    self.makeKeyAndOrderFront(nil)
    self.makeFirstResponder(flutterViewController.view)
    NSApp.activate(ignoringOtherApps: true)
    updateWindowActiveAppearance()
  }
}
