import SwiftUI
import WidgetKit

// Los datos los guarda la app en el grupo compartido; aquí solo se dibujan, y
// lo que es de "hoy" vuelve a cero cuando cambia el día.

private let appGroup = "group.com.example.helpyFlutter"

/// Día como 20261224, el formato que guarda la app.
private func dayNumber(_ date: Date) -> Int {
  let c = Calendar(identifier: .gregorian).dateComponents([.year, .month, .day], from: date)
  return (c.year ?? 0) * 10000 + (c.month ?? 0) * 100 + (c.day ?? 0)
}

private func date(from number: Int) -> Date? {
  if number <= 0 { return nil }
  var c = DateComponents()
  c.year = number / 10000
  c.month = number / 100 % 100
  c.day = number % 100
  return Calendar(identifier: .gregorian).date(from: c)
}

private func days(from number: Int, to now: Date) -> Int? {
  guard let start = date(from: number) else { return nil }
  let calendar = Calendar(identifier: .gregorian)
  return calendar.dateComponents(
    [.day], from: start, to: calendar.startOfDay(for: now)
  ).day
}

struct HelpyEntry: TimelineEntry {
  let date: Date

  private var store: UserDefaults? { UserDefaults(suiteName: appGroup) }
  var ready: Bool { store?.bool(forKey: "ready") ?? false }
  var sameDay: Bool { int("day") == dayNumber(date) }

  func int(_ key: String, _ fallback: Int = 0) -> Int {
    (store?.object(forKey: key) as? NSNumber)?.intValue ?? fallback
  }

  func string(_ key: String) -> String { store?.string(forKey: key) ?? "" }

  /// Valor que solo cuenta si es de hoy.
  func today(_ key: String) -> Int { sameDay ? int(key) : 0 }
}

struct HelpyProvider: TimelineProvider {
  func placeholder(in context: Context) -> HelpyEntry { HelpyEntry(date: Date()) }

  func getSnapshot(in context: Context, completion: @escaping (HelpyEntry) -> Void) {
    completion(HelpyEntry(date: Date()))
  }

  func getTimeline(in context: Context, completion: @escaping (Timeline<HelpyEntry>) -> Void) {
    // La segunda entrada deja el widget en cero al cambiar el día.
    let now = Date()
    let calendar = Calendar.current
    let midnight = calendar.date(
      byAdding: .day, value: 1, to: calendar.startOfDay(for: now)
    ) ?? now.addingTimeInterval(86_400)
    completion(
      Timeline(entries: [HelpyEntry(date: now), HelpyEntry(date: midnight)], policy: .atEnd))
  }
}

private extension View {
  @ViewBuilder
  func helpyBackground() -> some View {
    if #available(iOS 17.0, *) {
      containerBackground(Color(UIColor.systemBackground), for: .widget)
    } else {
      padding(14).background(Color(UIColor.systemBackground))
    }
  }
}

private func route(_ name: String) -> URL {
  URL(string: "helpy://widget/\(name)?homeWidget")!
}

private struct Frame<Content: View>: View {
  let entry: HelpyEntry
  @ViewBuilder let content: () -> Content

  var body: some View {
    Group {
      if entry.ready {
        content()
      } else {
        Text("Abre Helpy para ver tu día")
          .font(.footnote)
          .foregroundColor(.secondary)
          .multilineTextAlignment(.center)
      }
    }
    .frame(maxWidth: .infinity, maxHeight: .infinity)
    .helpyBackground()
    .widgetURL(route("diary"))
  }
}

// MARK: Racha

private struct StreakView: View {
  let entry: HelpyEntry

  var body: some View {
    let gap = days(from: entry.int("streak_last"), to: entry.date)
    let streak = (gap ?? 2) <= 1 ? entry.int("streak") : 0
    let week = Array(entry.string("week"))
    let shift = days(from: entry.int("day"), to: entry.date) ?? 7
    let caption =
      streak == 0
      ? "Empieza hoy"
      : gap != 0 ? "Registra hoy" : streak == 1 ? "día seguido" : "días seguidos"
    Frame(entry: entry) {
      VStack(spacing: 4) {
        Image(systemName: "flame.fill").foregroundColor(.orange)
        Text("\(streak)").font(.system(size: 40, weight: .bold, design: .rounded))
        Text(caption).font(.footnote).foregroundColor(.secondary)
        HStack(spacing: 5) {
          ForEach(0..<7, id: \.self) { index in
            let at = index + shift
            Circle()
              .fill(at >= 0 && at < week.count && week[at] == "1" ? Color.orange : Color.gray.opacity(0.25))
              .frame(width: 8, height: 8)
          }
        }
        .padding(.top, 4)
      }
    }
  }
}

// MARK: Macros

private struct Bar: View {
  let label: String
  let value: Int
  let goal: Int
  let color: Color

  var body: some View {
    VStack(alignment: .leading, spacing: 2) {
      HStack {
        Text(label).foregroundColor(.secondary)
        Spacer()
        Text("\(value)/\(goal) g").fontWeight(.semibold)
      }
      .font(.caption2)
      .lineLimit(1)
      GeometryReader { space in
        ZStack(alignment: .leading) {
          Capsule().fill(Color.gray.opacity(0.2))
          Capsule().fill(color)
            .frame(width: space.size.width * min(1, CGFloat(value) / CGFloat(goal)))
        }
      }
      .frame(height: 5)
    }
  }
}

private struct MacrosView: View {
  let entry: HelpyEntry

  private func goal(_ key: String) -> Int { max(1, entry.int(key)) }

  var body: some View {
    let eaten = entry.today("kcal")
    let target = goal("kcal_goal")
    Frame(entry: entry) {
      HStack(spacing: 16) {
        ZStack {
          Circle().stroke(Color.gray.opacity(0.2), lineWidth: 9)
          Circle()
            .trim(from: 0, to: min(1, CGFloat(eaten) / CGFloat(target)))
            .stroke(Color.primary, style: StrokeStyle(lineWidth: 9, lineCap: .round))
            .rotationEffect(.degrees(-90))
          VStack(spacing: 0) {
            Text("\(abs(target - eaten))")
              .font(.system(size: 22, weight: .bold, design: .rounded))
              .minimumScaleFactor(0.6)
              .lineLimit(1)
            Text(eaten > target ? "kcal de más" : "kcal quedan")
              .font(.caption2)
              .foregroundColor(.secondary)
          }
          .padding(10)
        }
        .aspectRatio(1, contentMode: .fit)
        VStack(spacing: 9) {
          Bar(label: "Proteína", value: entry.today("protein"), goal: goal("protein_goal"), color: .pink)
          Bar(label: "Carbos", value: entry.today("carbs"), goal: goal("carbs_goal"), color: .orange)
          Bar(label: "Grasas", value: entry.today("fat"), goal: goal("fat_goal"), color: .blue)
        }
      }
    }
  }
}

// MARK: Hoy

private struct Tile: View {
  let title: String
  let value: String
  let icon: String
  let color: Color

  var body: some View {
    VStack(alignment: .leading, spacing: 3) {
      Label(title, systemImage: icon)
        .font(.caption2)
        .foregroundColor(color)
      Text(value)
        .font(.system(size: 15, weight: .semibold))
        .lineLimit(1)
        .minimumScaleFactor(0.7)
    }
    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
    .padding(.horizontal, 10)
    .background(Color(UIColor.secondarySystemBackground))
    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
  }
}

private struct TodayView: View {
  let entry: HelpyEntry

  var body: some View {
    let due = entry.int("habits_due")
    let habits =
      !entry.sameDay ? "Por ver" : due == 0 ? "Sin tareas" : "\(entry.int("habits_done")) de \(due)"
    let steps = entry.int("steps", -1)
    let training = entry.string("training")
    Frame(entry: entry) {
      VStack(spacing: 8) {
        HStack(spacing: 8) {
          Tile(
            title: "Agua", value: "\(entry.today("water")) de \(entry.int("water_goal", 10)) vasos",
            icon: "drop.fill", color: .blue)
          Link(destination: route("habits")) {
            Tile(title: "Hábitos", value: habits, icon: "checkmark.circle.fill", color: .purple)
          }
        }
        HStack(spacing: 8) {
          Tile(
            title: "Pasos", value: entry.sameDay && steps >= 0 ? "\(steps)" : "Sin dato",
            icon: "figure.walk", color: .green)
          Link(destination: route("training")) {
            Tile(
              title: "Entreno",
              value: !entry.sameDay ? "Por ver" : training.isEmpty ? "Descanso" : training,
              icon: "bolt.fill", color: .orange)
          }
        }
      }
    }
  }
}

// MARK: Widgets

struct StreakWidget: Widget {
  var body: some WidgetConfiguration {
    StaticConfiguration(kind: "StreakWidget", provider: HelpyProvider()) { StreakView(entry: $0) }
      .configurationDisplayName("Racha")
      .description("Tus días seguidos y la última semana.")
      .supportedFamilies([.systemSmall])
  }
}

struct MacrosWidget: Widget {
  var body: some WidgetConfiguration {
    StaticConfiguration(kind: "MacrosWidget", provider: HelpyProvider()) { MacrosView(entry: $0) }
      .configurationDisplayName("Calorías y macros")
      .description("Lo que te queda hoy.")
      .supportedFamilies([.systemMedium])
  }
}

struct TodayWidget: Widget {
  var body: some WidgetConfiguration {
    StaticConfiguration(kind: "TodayWidget", provider: HelpyProvider()) { TodayView(entry: $0) }
      .configurationDisplayName("Tu día")
      .description("Agua, hábitos, pasos y entreno.")
      .supportedFamilies([.systemMedium])
  }
}

@main
struct HelpyWidgetBundle: WidgetBundle {
  var body: some Widget {
    StreakWidget()
    MacrosWidget()
    TodayWidget()
  }
}
