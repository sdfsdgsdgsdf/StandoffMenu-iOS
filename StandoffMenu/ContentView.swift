import SwiftUI

private enum MenuTab: String, CaseIterable, Identifiable {
    case visuals = "Визуал", crosshair = "Прицел", interface = "Интерфейс", profiles = "Профили", about = "О проекте"
    var id: String { rawValue }
    var symbol: String {
        switch self {
        case .visuals: return "eye"
        case .crosshair: return "scope"
        case .interface: return "slider.horizontal.3"
        case .profiles: return "person.crop.circle"
        case .about: return "info.circle"
        }
    }
}

struct ContentView: View {
    @State private var tab: MenuTab = .visuals
    @State private var showHUD = true
    @State private var showFPS = true
    @State private var showTimer = true
    @State private var crosshair = true
    @State private var size = 5.0
    @State private var accent = Color.purple
    @State private var profile = "По умолчанию"
    private let panel = Color(red: 0.085, green: 0.08, blue: 0.115)

    var body: some View {
        ZStack {
            Color(red: 0.045, green: 0.045, blue: 0.065).ignoresSafeArea()
            VStack(spacing: 0) {
                HStack(spacing: 10) {
                    Image(systemName: "crown.fill").foregroundStyle(accent)
                    Text("Standoff 2").fontWeight(.bold)
                    Text("/ CUSTOM MENU").font(.caption).foregroundStyle(accent)
                    Spacer()
                    Text("UI DEMO 1.0").font(.system(size: 10, weight: .bold, design: .monospaced)).foregroundStyle(.white.opacity(0.5))
                }.padding(16).background(panel)
                HStack(spacing: 0) {
                    VStack(alignment: .leading, spacing: 7) {
                        ForEach(MenuTab.allCases) { item in
                            Button { tab = item } label: {
                                Label(item.rawValue, systemImage: item.symbol).font(.system(size: 12, weight: .semibold))
                                    .frame(maxWidth: .infinity, alignment: .leading).padding(10)
                                    .background(tab == item ? accent.opacity(0.25) : .clear, in: RoundedRectangle(cornerRadius: 9))
                            }.buttonStyle(.plain)
                        }
                        Spacer()
                        Text("HvH-style UI concept").font(.system(size: 9)).foregroundStyle(.white.opacity(0.35))
                    }.padding(9).frame(width: 122).background(.black.opacity(0.12))
                    Divider().overlay(.white.opacity(0.08))
                    ScrollView {
                        VStack(alignment: .leading, spacing: 16) {
                            HStack {
                                Text(tab.rawValue.uppercased()).font(.system(size: 19, weight: .bold))
                                Spacer()
                                Text("DEMO").font(.system(size: 10, weight: .bold, design: .monospaced)).foregroundStyle(accent)
                            }
                            switch tab {
                            case .visuals:
                                card("Визуальный интерфейс", "Элементы демонстрационного HUD") {
                                    Toggle("Показывать тестовую панель", isOn: $showHUD)
                                    Toggle("Индикатор FPS (демо)", isOn: $showFPS)
                                    Toggle("Таймер раунда (демо)", isOn: $showTimer)
                                }
                                preview
                            case .crosshair:
                                card("Кастомный прицел", "Предпросмотр внутри приложения") {
                                    Toggle("Включить предпросмотр", isOn: $crosshair)
                                    HStack { Text("Размер"); Spacer(); Text(size.formatted()).foregroundStyle(accent) }
                                    Slider(value: $size, in: 2...10, step: 0.5)
                                }
                                preview
                            case .interface:
                                card("Оформление", "Внешний вид приложения") {
                                    HStack {
                                        Text("Акцентный цвет"); Spacer()
                                        ForEach([Color.purple, .blue, .cyan, .orange, .green], id: \.self) { color in
                                            Circle().fill(color).frame(width: 22, height: 22)
                                                .overlay(Circle().stroke(.white.opacity(accent == color ? 1 : 0), lineWidth: 2).padding(-3))
                                                .onTapGesture { accent = color }
                                        }
                                    }
                                }
                            case .profiles:
                                card("Профили", "Локальные пресеты") {
                                    Picker("Активный профиль", selection: $profile) {
                                        Text("По умолчанию").tag("По умолчанию")
                                        Text("Минимал").tag("Минимал")
                                        Text("Контраст").tag("Контраст")
                                    }.pickerStyle(.menu)
                                }
                            case .about:
                                card("О проекте", "Standoff 2 — Custom Menu UI") {
                                    info("Версия", "1.0.0")
                                    info("Платформа", "iOS / SwiftUI")
                                    info("Режим", "Самостоятельный UI-прототип")
                                    Text("Приложение не подключается к Standoff 2, не внедряется в игру и не меняет игровой процесс.").font(.caption).foregroundStyle(.white.opacity(0.6))
                                }
                            }
                        }.padding(16)
                    }
                }
                Text("Standalone interface demo • Не является игровым модом").font(.system(size: 9)).foregroundStyle(.white.opacity(0.35)).frame(maxWidth: .infinity).padding(9).background(panel)
            }.clipShape(RoundedRectangle(cornerRadius: 22)).overlay(RoundedRectangle(cornerRadius: 22).stroke(.white.opacity(0.1)))
                .padding(10)
        }.tint(accent)
    }

    private var preview: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("ПРЕДПРОСМОТР").font(.caption.bold()).foregroundStyle(.white.opacity(0.5))
            ZStack {
                RoundedRectangle(cornerRadius: 12).fill(LinearGradient(colors: [Color(red: 0.14, green: 0.11, blue: 0.2), .black], startPoint: .topLeading, endPoint: .bottomTrailing))
                if showHUD {
                    VStack {
                        HStack { Text("DEMO HUD"); Spacer(); if showFPS { Text("FPS 120").foregroundStyle(.green) } }
                        Spacer()
                        if crosshair { Image(systemName: "plus").font(.system(size: 22 + size * 1.5, weight: .light)).foregroundStyle(accent) }
                        Spacer()
                        HStack { Text("HP 100"); Spacer(); if showTimer { Text("01:24") }; Spacer(); Text("ARMOR 100") }
                    }.font(.system(size: 10, weight: .bold, design: .monospaced)).padding(14)
                } else { Text("Предпросмотр выключен").foregroundStyle(.white.opacity(0.5)) }
            }.frame(height: 145)
        }.padding(14).background(panel, in: RoundedRectangle(cornerRadius: 15))
    }

    private func card<Content: View>(_ title: String, _ subtitle: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(title).font(.system(size: 15, weight: .bold))
            Text(subtitle).font(.caption).foregroundStyle(.white.opacity(0.45))
            content().font(.system(size: 12, weight: .medium)).tint(accent)
        }.padding(15).background(panel, in: RoundedRectangle(cornerRadius: 15))
    }
    private func info(_ key: String, _ value: String) -> some View {
        HStack { Text(key).foregroundStyle(.white.opacity(0.5)); Spacer(); Text(value).fontWeight(.semibold) }.font(.caption)
    }
}
