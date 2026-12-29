import SwiftUI

private enum MenuTab: String, CaseIterable, Identifiable {
    case aim = "Aim"
    case visuals = "Visuals"
    case misc = "Misc"
    case config = "Config"
    case about = "About"

    var id: String { rawValue }
    var symbol: String {
        switch self {
        case .aim: return "scope"
        case .visuals: return "eye"
        case .misc: return "slider.horizontal.3"
        case .config: return "square.stack.3d.up"
        case .about: return "info.circle"
        }
    }
}

struct ContentView: View {
    @AppStorage("previewCrosshair") private var previewCrosshair = true
    @AppStorage("crosshairSize") private var crosshairSize = 5.0
    @AppStorage("crosshairStyle") private var crosshairStyle = "Classic"
    @AppStorage("crosshairCenterDot") private var crosshairCenterDot = false
    @AppStorage("crosshairOutline") private var crosshairOutline = true
    @AppStorage("showDemoHUD") private var showDemoHUD = true
    @AppStorage("showFPS") private var showFPS = true
    @AppStorage("showTimer") private var showTimer = true
    @AppStorage("showHealth") private var showHealth = true
    @AppStorage("showArmor") private var showArmor = true
    @AppStorage("showWeapon") private var showWeapon = true
    @AppStorage("showAmmo") private var showAmmo = true
    @AppStorage("showRound") private var showRound = true
    @AppStorage("showHudLabels") private var showHudLabels = true
    @AppStorage("hudOpacity") private var hudOpacity = 0.85
    @AppStorage("compactPreview") private var compactPreview = false
    @AppStorage("selectedProfile") private var selectedProfile = "Default"
    @AppStorage("accentName") private var accentName = "Violet"
    @AppStorage("interfaceGlow") private var interfaceGlow = true

    @State private var selectedTab: MenuTab = .aim
    @State private var showResetAlert = false
    @State private var showPiPTest = false

    private let background = Color(red: 0.035, green: 0.035, blue: 0.052)
    private let panel = Color(red: 0.085, green: 0.082, blue: 0.112)
    private let profiles = ["Default", "Minimal", "High Contrast"]
    private let accents: [(String, Color)] = [
        ("Violet", .purple), ("Blue", .blue), ("Cyan", .cyan),
        ("Orange", .orange), ("Green", .green)
    ]

    private let crosshairStyles = ["Classic", "Dot", "Circle"]

    private var crosshairSymbol: String {
        switch crosshairStyle {
        case "Dot": return "circle.fill"
        case "Circle": return "circle"
        default: return "plus"
        }
    }

    private var accent: Color {
        accents.first(where: { $0.0 == accentName })?.1 ?? .purple
    }

    var body: some View {
        ZStack {
            ZStack(alignment: .topTrailing) {
                background.ignoresSafeArea()
                Circle()
                    .fill(accent.opacity(0.12))
                    .frame(width: 230, height: 230)
                    .blur(radius: 90)
                    .offset(x: 110, y: -110)
                Circle()
                    .fill(Color.blue.opacity(0.055))
                    .frame(width: 190, height: 190)
                    .blur(radius: 85)
                    .offset(x: -170, y: 360)
            }
            .ignoresSafeArea()
            VStack(spacing: 0) {
                header
                navigation
                statusStrip
                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 16) {
                        pageHeading
                        pageContent
                            .id(selectedTab)
                            .transition(.opacity.combined(with: .move(edge: .bottom)))
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 18)
                    .padding(.bottom, 24)
                }
                footer
            }
            .frame(maxWidth: 680)
            .background(background)
            .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous)
                .stroke(Color.white.opacity(0.08), lineWidth: 1))
            .padding(.horizontal, 8)
            .padding(.vertical, 6)
        }
        .tint(accent)
        .preferredColorScheme(.dark)
        .sheet(isPresented: $showPiPTest) {
            PiPTestView()
        }
        .alert("Сбросить настройки?", isPresented: $showResetAlert) {
            Button("Отмена", role: .cancel) { }
            Button("Сбросить", role: .destructive) { resetSettings() }
        } message: {
            Text("Локальные параметры интерфейса вернутся к значениям по умолчанию.")
        }
    }

    private var header: some View {
        HStack(spacing: 11) {
            ZStack {
                RoundedRectangle(cornerRadius: 10).fill(accent.opacity(0.18))
                    .frame(width: 36, height: 36)
                Image(systemName: "bolt.fill")
                    .font(.system(size: 16, weight: .black))
                    .foregroundStyle(accent)
            }
            VStack(alignment: .leading, spacing: 2) {
                Text("STANDOFF MENU")
                    .font(.system(size: 13, weight: .black, design: .rounded))
                    .tracking(1.1)
                Text("CUSTOM INTERFACE")
                    .font(.system(size: 9, weight: .bold, design: .monospaced))
                    .tracking(1.4)
                    .foregroundStyle(.white.opacity(0.4))
            }
            Spacer()
            HStack(spacing: 5) {
                Circle().fill(.green).frame(width: 6, height: 6)
                Text("LOCAL")
                    .font(.system(size: 9, weight: .bold, design: .monospaced))
                    .foregroundStyle(.white.opacity(0.65))
            }
            .padding(.horizontal, 9)
            .padding(.vertical, 7)
            .background(Color.white.opacity(0.055), in: Capsule())
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 13)
        .background(panel)
    }

    private var navigation: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 7) {
                ForEach(MenuTab.allCases) { item in
                    Button {
                        withAnimation(.easeInOut(duration: 0.18)) { selectedTab = item }
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: item.symbol).font(.system(size: 11, weight: .bold))
                            Text(item.rawValue).font(.system(size: 11, weight: .bold))
                        }
                        .foregroundStyle(selectedTab == item ? .white : .white.opacity(0.52))
                        .padding(.horizontal, 13)
                        .padding(.vertical, 10)
                        .background(selectedTab == item ? accent.opacity(0.25) : Color.white.opacity(0.035),
                                    in: RoundedRectangle(cornerRadius: 9))
                        .overlay(RoundedRectangle(cornerRadius: 9)
                            .stroke(selectedTab == item ? accent.opacity(0.5) : .clear, lineWidth: 1))
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 13)
            .padding(.vertical, 10)
        }
        .background(Color.black.opacity(0.14))
    }

    private var statusStrip: some View {
        HStack(spacing: 8) {
            statusChip(icon: "square.stack.3d.up", title: "PROFILE", value: selectedProfile)
            statusChip(icon: "paintpalette", title: "THEME", value: accentName.uppercased())
            Spacer(minLength: 0)
            HStack(spacing: 5) {
                Circle().fill(.green).frame(width: 5, height: 5)
                Text("READY").font(.system(size: 8, weight: .black, design: .monospaced))
                    .foregroundStyle(.green.opacity(0.9))
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 7)
            .background(Color.green.opacity(0.075), in: Capsule())
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 9)
        .background(Color.white.opacity(0.018))
        .overlay(alignment: .bottom) { Rectangle().fill(Color.white.opacity(0.045)).frame(height: 1) }
    }

    private func statusChip(icon: String, title: String, value: String) -> some View {
        HStack(spacing: 5) {
            Image(systemName: icon).font(.system(size: 9, weight: .bold)).foregroundStyle(accent)
            VStack(alignment: .leading, spacing: 1) {
                Text(title).font(.system(size: 7, weight: .bold, design: .monospaced))
                    .foregroundStyle(.white.opacity(0.35))
                Text(value).font(.system(size: 8, weight: .heavy, design: .monospaced))
                    .foregroundStyle(.white.opacity(0.78))
            }
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 5)
        .background(Color.white.opacity(0.045), in: RoundedRectangle(cornerRadius: 8))
    }

    private var pageHeading: some View {
        HStack(alignment: .center) {
            VStack(alignment: .leading, spacing: 4) {
                Text(selectedTab.rawValue.uppercased())
                    .font(.system(size: 21, weight: .black, design: .rounded))
                    .tracking(0.6)
                Text(pageSubtitle)
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(.white.opacity(0.43))
            }
            Spacer()
            Text("UI DEMO 1.3")
                .font(.system(size: 9, weight: .bold, design: .monospaced))
                .foregroundStyle(accent)
                .padding(.horizontal, 9)
                .padding(.vertical, 6)
                .background(accent.opacity(0.12), in: Capsule())
        }
    }

    private var pageSubtitle: String {
        switch selectedTab {
        case .aim: return "Настройка внешнего вида прицела"
        case .visuals: return "Элементы демонстрационного HUD"
        case .misc: return "Поведение и оформление приложения"
        case .config: return "Локальные профили интерфейса"
        case .about: return "Информация о проекте и ограничения"
        }
    }

    @ViewBuilder
    private var pageContent: some View {
        switch selectedTab {
        case .aim:
            sectionCard("CROSSHAIR PREVIEW", subtitle: "Только визуальный предпросмотр в этом приложении") {
                settingToggle("Показывать прицел", detail: "Отображать центральный маркер", value: $previewCrosshair)
                Divider().overlay(Color.white.opacity(0.06))
                HStack {
                    settingLabel("Размер прицела", detail: "Масштаб предпросмотра")
                    Spacer()
                    Text(crosshairSize.formatted(.number.precision(.fractionLength(1))))
                        .font(.system(size: 11, weight: .bold, design: .monospaced))
                        .foregroundStyle(accent)
                }
                Slider(value: $crosshairSize, in: 2...10, step: 0.5)
                Divider().overlay(Color.white.opacity(0.06))
                VStack(alignment: .leading, spacing: 9) {
                    settingLabel("Стиль маркера", detail: "Вариант отображения в предпросмотре")
                    HStack(spacing: 8) {
                        ForEach(crosshairStyles, id: \.self) { style in
                            Button { crosshairStyle = style } label: {
                                HStack(spacing: 6) {
                                    Image(systemName: style == "Dot" ? "circle.fill" : (style == "Circle" ? "circle" : "plus"))
                                        .font(.system(size: 10, weight: .bold))
                                    Text(style)
                                        .font(.system(size: 10, weight: .bold))
                                }
                                .foregroundStyle(crosshairStyle == style ? .white : .white.opacity(0.55))
                                .padding(.horizontal, 11)
                                .padding(.vertical, 8)
                                .background(crosshairStyle == style ? accent.opacity(0.25) : Color.white.opacity(0.045), in: Capsule())
                                .overlay(Capsule().stroke(crosshairStyle == style ? accent.opacity(0.55) : .clear, lineWidth: 1))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                Divider().overlay(Color.white.opacity(0.06))
                settingToggle("Центральная точка", detail: "Добавить точку в центре маркера", value: $crosshairCenterDot)
                Divider().overlay(Color.white.opacity(0.06))
                settingToggle("Свечение маркера", detail: "Подсветка в предпросмотре", value: $crosshairOutline)
            }
            previewCard
        case .visuals:
            sectionCard("HUD ELEMENTS", subtitle: "Управление элементами локального макета") {
                settingToggle("Тестовая панель", detail: "Показать демонстрационный HUD", value: $showDemoHUD)
                Divider().overlay(Color.white.opacity(0.06))
                settingToggle("FPS counter", detail: "Декоративный индикатор FPS", value: $showFPS)
                Divider().overlay(Color.white.opacity(0.06))
                settingToggle("Round timer", detail: "Демонстрационный таймер", value: $showTimer)
                Divider().overlay(Color.white.opacity(0.06))
                settingToggle("Health indicator", detail: "Показатель здоровья в макете", value: $showHealth)
                Divider().overlay(Color.white.opacity(0.06))
                settingToggle("Armor indicator", detail: "Показатель брони в макете", value: $showArmor)
                Divider().overlay(Color.white.opacity(0.06))
                settingToggle("Weapon display", detail: "Название тестового оружия", value: $showWeapon)
                Divider().overlay(Color.white.opacity(0.06))
                settingToggle("Ammo counter", detail: "Тестовые патроны в магазине и запасе", value: $showAmmo)
                Divider().overlay(Color.white.opacity(0.06))
                settingToggle("Round indicator", detail: "Номер демонстрационного раунда", value: $showRound)
                Divider().overlay(Color.white.opacity(0.06))
                settingToggle("Подписи элементов", detail: "Показывать названия показателей", value: $showHudLabels)
            }
            sectionCard("HUD STYLE", subtitle: "Прозрачность демонстрационной панели") {
                HStack {
                    settingLabel("Opacity", detail: "Видимость элементов макета")
                    Spacer()
                    Text("\(Int(hudOpacity * 100))%")
                        .font(.system(size: 11, weight: .bold, design: .monospaced))
                        .foregroundStyle(accent)
                }
                Slider(value: $hudOpacity, in: 0.25...1, step: 0.05)
            }
            previewCard
        case .misc:
            sectionCard("THEME & COLORS", subtitle: "Персонализация внешнего вида меню") {
                settingLabel("Акцентный цвет", detail: "Цвет активных элементов и маркеров")
                HStack(spacing: 0) {
                    ForEach(accents.indices, id: \.self) { index in
                        let item = accents[index]
                        Button { withAnimation(.spring(response: 0.28, dampingFraction: 0.7)) { accentName = item.0 } } label: {
                            VStack(spacing: 7) {
                                Circle().fill(item.1).frame(width: 29, height: 29)
                                    .overlay(Circle().stroke(.white, lineWidth: accentName == item.0 ? 2 : 0).padding(-4))
                                    .shadow(color: item.1.opacity(accentName == item.0 ? 0.55 : 0), radius: 8)
                                Text(item.0).font(.system(size: 8, weight: .bold))
                                    .foregroundStyle(accentName == item.0 ? .white : .white.opacity(0.4))
                            }.frame(maxWidth: .infinity)
                        }.buttonStyle(.plain)
                    }
                }.padding(.vertical, 5)
                Divider().overlay(Color.white.opacity(0.06))
                settingToggle("Неоновое свечение", detail: "Подсветка акцентных элементов", value: $interfaceGlow)
            }
            sectionCard("LAYOUT", subtitle: "Плотность и размеры предпросмотра") {
                settingToggle("Компактный предпросмотр", detail: "Уменьшить демонстрационную область", value: $compactPreview)
                HStack {
                    settingLabel("Текущая тема", detail: "Активная цветовая схема")
                    Spacer()
                    Text(accentName.uppercased()).font(.system(size: 9, weight: .black, design: .monospaced)).foregroundStyle(accent)
                }
            }
            sectionCard("LIVE SCREEN CAPTURE", subtitle: "ReplayKit • захват и распознавание видимого текста") {
                ScreenCaptureControls()
                Text("Это первый этап подключения к матчу: сейчас приложение проверяет получение кадров и распознаёт видимый текст. Автоматическое определение HP/брони и передача реальных значений в PiP ещё не реализованы.")
                    .font(.system(size: 10))
                    .foregroundStyle(.white.opacity(0.5))
            }
            sectionCard("PICTURE IN PICTURE TEST", subtitle: "Проверка системного плавающего окна iOS") {
                Button {
                    showPiPTest = true
                } label: {
                    Label("Открыть PiP-тест", systemImage: "pip")
                        .font(.system(size: 12, weight: .bold))
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                Text("Текущий PiP пока показывает тестовые значения, не данные матча.")
                    .font(.system(size: 10))
                    .foregroundStyle(.white.opacity(0.5))
            }
            sectionCard("APP SETTINGS", subtitle: "Локальные параметры приложения") {
                Button(role: .destructive) { showResetAlert = true } label: {
                    Label("Сбросить настройки", systemImage: "arrow.counterclockwise")
                        .font(.system(size: 12, weight: .bold))
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
        case .config:
            sectionCard("CONFIGURATION PROFILES", subtitle: "Пресеты оформления интерфейса") {
                ForEach(profiles, id: \.self) { item in
                    Button { withAnimation(.spring(response: 0.32, dampingFraction: 0.82)) { applyProfile(item) } } label: {
                        HStack(spacing: 11) {
                            ZStack {
                                RoundedRectangle(cornerRadius: 10).fill(selectedProfile == item ? accent.opacity(0.2) : Color.white.opacity(0.045)).frame(width: 37, height: 37)
                                Image(systemName: profileSymbol(item)).font(.system(size: 14, weight: .bold))
                                    .foregroundStyle(selectedProfile == item ? accent : .white.opacity(0.5))
                            }
                            VStack(alignment: .leading, spacing: 4) {
                                Text(item).font(.system(size: 12, weight: .bold)).foregroundStyle(.white)
                                Text(profileDescription(item)).font(.system(size: 9)).foregroundStyle(.white.opacity(0.42))
                            }
                            Spacer()
                            if selectedProfile == item {
                                Image(systemName: "checkmark.circle.fill").foregroundStyle(accent).font(.system(size: 16))
                            } else {
                                Image(systemName: "chevron.right").foregroundStyle(.white.opacity(0.2)).font(.system(size: 10, weight: .bold))
                            }
                        }
                        .padding(10)
                        .background(selectedProfile == item ? accent.opacity(0.09) : Color.white.opacity(0.025), in: RoundedRectangle(cornerRadius: 11))
                        .overlay(RoundedRectangle(cornerRadius: 11).stroke(selectedProfile == item ? accent.opacity(0.25) : Color.white.opacity(0.04), lineWidth: 1))
                    }.buttonStyle(.plain)
                }
            }
            sectionCard("ACTIVE CONFIG", subtitle: "Параметры выбранного профиля") {
                infoRow("Profile", value: selectedProfile.uppercased())
                Divider().overlay(Color.white.opacity(0.06))
                infoRow("Accent", value: accentName)
                Divider().overlay(Color.white.opacity(0.06))
                infoRow("Preview", value: compactPreview ? "COMPACT" : "STANDARD")
            }
            previewCard
        case .about:
            sectionCard("PROJECT INFO", subtitle: "StandoffMenu-iOS") {
                infoRow("App name", value: "Standoff Menu")
                Divider().overlay(Color.white.opacity(0.06))
                infoRow("Version", value: "1.3.0")
                Divider().overlay(Color.white.opacity(0.06))
                infoRow("Platform", value: "iOS 16+")
                Divider().overlay(Color.white.opacity(0.06))
                infoRow("Technology", value: "SwiftUI")
            }
            sectionCard("ABOUT THIS PROJECT", subtitle: "Standalone iOS interface demo") {
                HStack(spacing: 10) {
                    Image(systemName: "iphone.gen3").font(.system(size: 20, weight: .semibold)).foregroundStyle(accent)
                        .frame(width: 42, height: 42)
                        .background(accent.opacity(0.12), in: RoundedRectangle(cornerRadius: 11))
                    VStack(alignment: .leading, spacing: 3) {
                        Text("Standoff Menu").font(.system(size: 13, weight: .bold))
                        Text("Custom visual interface concept").font(.system(size: 9)).foregroundStyle(.white.opacity(0.4))
                    }
                }
                Text("Настройки и демонстрационные элементы работают локально на устройстве. Приложение не требует игровых данных или доступа к аккаунту.")
                    .font(.system(size: 10)).foregroundStyle(.white.opacity(0.58))
                    .fixedSize(horizontal: false, vertical: true)
            }
            sectionCard("LIMITATIONS & SAFETY", subtitle: "Что приложение действительно делает") {
                Label("Локальный SwiftUI интерфейс", systemImage: "checkmark.circle.fill").foregroundStyle(.green)
                Label("Без внедрения в игру и чтения памяти", systemImage: "checkmark.circle.fill").foregroundStyle(.green)
                Label("Нет внутриигрового overlay", systemImage: "info.circle").foregroundStyle(.white.opacity(0.65))
                Text("Это самостоятельный интерфейсный прототип. Он не подключается к Standoff 2, не рисует поверх неё и не изменяет игровой процесс.")
                    .font(.system(size: 10)).foregroundStyle(.white.opacity(0.5))
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private var previewCard: some View {
        VStack(alignment: .leading, spacing: 11) {
            HStack {
                Text("LIVE PREVIEW").font(.system(size: 10, weight: .black, design: .monospaced))
                    .tracking(1)
                Spacer()
                Text("LOCAL ONLY").font(.system(size: 8, weight: .bold, design: .monospaced))
                    .foregroundStyle(accent)
            }
            ZStack {
                RoundedRectangle(cornerRadius: 12)
                    .fill(LinearGradient(colors: [Color(red: 0.13, green: 0.11, blue: 0.19), Color(red: 0.035, green: 0.035, blue: 0.05)],
                                         startPoint: .topLeading, endPoint: .bottomTrailing))
                if showDemoHUD {
                    VStack(spacing: 0) {
                        HStack {
                            Text("DEMO HUD").foregroundStyle(.white.opacity(0.7))
                            Spacer()
                            if showFPS { Text("FPS 120").foregroundStyle(.green) }
                        }
                        Spacer()
                        if previewCrosshair {
                            ZStack {
                                Image(systemName: crosshairSymbol)
                                    .font(.system(size: crosshairStyle == "Dot" ? 7 + crosshairSize : 13 + crosshairSize * 1.8, weight: .light))
                                    .foregroundStyle(accent)
                                    .shadow(color: accent.opacity(crosshairOutline ? 0.8 : 0), radius: crosshairOutline ? 8 : 0)
                                if crosshairCenterDot && crosshairStyle != "Dot" {
                                    Circle().fill(accent).frame(width: 4, height: 4)
                                }
                            }
                        }
                        Spacer()
                        HStack {
                            if showHealth { Text(showHudLabels ? "HP 100" : "100") }
                            Spacer()
                            if showTimer { Text("01:24") }
                            Spacer()
                            if showArmor { Text(showHudLabels ? "ARMOR 100" : "100") }
                        }
                        HStack(spacing: 8) {
                            if showWeapon {
                                Label("AKR", systemImage: "scope")
                            }
                            Spacer(minLength: 2)
                            if showAmmo { Text("30 / 90") }
                            if showRound { Text("ROUND 08") }
                        }
                        .font(.system(size: 8, weight: .bold, design: .monospaced))
                        .foregroundStyle(.white.opacity(hudOpacity * 0.82))
                    }
                    .font(.system(size: 9, weight: .bold, design: .monospaced))
                    .foregroundStyle(.white.opacity(hudOpacity))
                    .padding(13)
                } else {
                    Text("HUD DISABLED").font(.system(size: 10, weight: .bold, design: .monospaced))
                        .foregroundStyle(.white.opacity(0.35))
                }
            }
            .frame(height: compactPreview ? 105 : 155)
            .clipShape(RoundedRectangle(cornerRadius: 12))
        }
        .padding(14)
        .background(panel, in: RoundedRectangle(cornerRadius: 15))
        .overlay(RoundedRectangle(cornerRadius: 15).stroke(accent.opacity(0.12), lineWidth: 1))
        .shadow(color: accent.opacity(interfaceGlow ? 0.11 : 0), radius: interfaceGlow ? 20 : 0, y: 7)
    }

    private var footer: some View {
        HStack {
            Text("STANDALONE UI • NO GAME INTEGRATION")
                .font(.system(size: 8, weight: .bold, design: .monospaced))
                .tracking(0.5)
                .foregroundStyle(.white.opacity(0.35))
            Spacer()
            Text("v1.3").font(.system(size: 9, weight: .bold, design: .monospaced))
                .foregroundStyle(accent.opacity(0.8))
        }
        .padding(.horizontal, 15)
        .padding(.vertical, 10)
        .background(panel)
    }

    private func sectionCard<Content: View>(_ title: String, subtitle: String,
                                             @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 13) {
            VStack(alignment: .leading, spacing: 4) {
                Text(title).font(.system(size: 12, weight: .black, design: .rounded)).tracking(0.6)
                Text(subtitle).font(.system(size: 10, weight: .medium)).foregroundStyle(.white.opacity(0.4))
            }
            content()
        }
        .padding(14)
        .background(panel, in: RoundedRectangle(cornerRadius: 15))
        .overlay(RoundedRectangle(cornerRadius: 15).stroke(Color.white.opacity(0.045), lineWidth: 1))
    }

    private func settingToggle(_ title: String, detail: String, value: Binding<Bool>) -> some View {
        HStack(spacing: 10) {
            settingLabel(title, detail: detail)
            Spacer(minLength: 8)
            Toggle(title, isOn: value).labelsHidden().scaleEffect(0.86, anchor: .trailing)
        }
    }

    private func settingLabel(_ title: String, detail: String) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(title).font(.system(size: 12, weight: .semibold))
            Text(detail).font(.system(size: 9)).foregroundStyle(.white.opacity(0.4))
        }
    }

    private func infoRow(_ title: String, value: String) -> some View {
        HStack {
            Text(title).foregroundStyle(.white.opacity(0.45))
            Spacer()
            Text(value).fontWeight(.semibold)
        }
        .font(.system(size: 11))
    }

    private func profileSymbol(_ profile: String) -> String {
        switch profile {
        case "Minimal": return "minus.circle"
        case "High Contrast": return "bolt.circle.fill"
        default: return "circle.lefthalf.filled"
        }
    }

    private func profileDescription(_ profile: String) -> String {
        switch profile {
        case "Minimal": return "Минимум декоративных элементов"
        case "High Contrast": return "Более яркие акценты интерфейса"
        default: return "Стандартная цветовая схема"
        }
    }

    private func applyProfile(_ profile: String) {
        selectedProfile = profile
        switch profile {
        case "Minimal":
            accentName = "Cyan"
            compactPreview = true
            showFPS = false
            showTimer = false
        case "High Contrast":
            accentName = "Orange"
            compactPreview = false
            showFPS = true
            showTimer = true
        default:
            accentName = "Violet"
            interfaceGlow = true
            compactPreview = false
            showFPS = true
            showTimer = true
        }
    }

    private func resetSettings() {
        previewCrosshair = true
        crosshairSize = 5
        crosshairStyle = "Classic"
        crosshairCenterDot = false
        crosshairOutline = true
        showDemoHUD = true
        showFPS = true
        showTimer = true
        showHealth = true
        showArmor = true
        showWeapon = true
        showAmmo = true
        showRound = true
        showHudLabels = true
        hudOpacity = 0.85
        compactPreview = false
        selectedProfile = "Default"
        accentName = "Violet"
        interfaceGlow = true
    }
}
