import WidgetKit
import SwiftUI

// MARK: - Timeline Provider
struct Provider: TimelineProvider {

    // Placeholder (يظهر في اختيار الويدجت)
    func placeholder(in context: Context) -> SimpleEntry {
        SimpleEntry(
            date: Date(),
            renewText: "جدد النية لله",
            currentTime: "12:00",
            period: "PM",
            hijriDate: "السبت 7 رجب 1447"
        )
    }

    // Snapshot (Preview / Widget Gallery)
    func getSnapshot(in context: Context, completion: @escaping (SimpleEntry) -> ()) {
        completion(placeholder(in: context))
    }

    // Timeline (البيانات الحقيقية)
    func getTimeline(in context: Context, completion: @escaping (Timeline<SimpleEntry>) -> ()) {

        // App Group (لازم يكون متطابق مع Flutter)
        let sharedDefaults = UserDefaults(suiteName: "group.com.devix.neyyah")

        // 🔐 قراءة آمنة (Strings فقط)
        let hour = sharedDefaults?.string(forKey: "niyyah_hour") ?? "12"
        let minute = sharedDefaults?.string(forKey: "niyyah_minute") ?? "00"
        let period = sharedDefaults?.string(forKey: "niyyah_period") ?? "PM"
        let dayName = sharedDefaults?.string(forKey: "niyyah_day") ?? "السبت"

        let hijriDay = sharedDefaults?.string(forKey: "niyyah_hijri_day") ?? "7"
        let hijriMonth = sharedDefaults?.string(forKey: "niyyah_hijri_month") ?? "رجب"
        let hijriYear = sharedDefaults?.string(forKey: "niyyah_hijri_year") ?? "1447"

        let currentTime = "\(hour):\(minute)"
        let hijriDate = "\(dayName) \(hijriDay) \(hijriMonth) \(hijriYear)"

        let entry = SimpleEntry(
            date: Date(),
            renewText: "جدد النية لله",
            currentTime: currentTime,
            period: period,
            hijriDate: hijriDate
        )

        // ⏱ تحديث على مزاج النظام (آمن)
        let nextUpdate = Calendar.current.date(
            byAdding: .minute,
            value: 15,
            to: Date()
        )!

        let timeline = Timeline(
            entries: [entry],
            policy: .after(nextUpdate)
        )

        completion(timeline)
    }
}

// MARK: - Entry Model
struct SimpleEntry: TimelineEntry {
    let date: Date
    let renewText: String
    let currentTime: String
    let period: String
    let hijriDate: String
}

// MARK: - Widget View
struct NiyyahWidgetEntryView: View {
    var entry: Provider.Entry

    var body: some View {
        ZStack {
            // Background Color (#3E6F5E)
            Color(red: 0.243, green: 0.435, blue: 0.369)

            VStack(spacing: 10) {

                // Renew Text
                Text(entry.renewText)
                    .font(.system(size: 16, weight: .black))
                    .foregroundColor(.white)

                // Time
                HStack(spacing: 6) {
                    Text(entry.currentTime)
                        .font(.system(size: 40, weight: .bold))
                        .foregroundColor(.white)

                    Text(entry.period)
                        .font(.system(size: 16, weight: .bold))
                        .foregroundColor(.white.opacity(0.9))
                }

                // Hijri Date
                Text(entry.hijriDate)
                    .font(.system(size: 14, weight: .bold))
                    .foregroundColor(.white.opacity(0.9))
            }
            .padding(12)
        }
    }
}

// MARK: - Widget Definition
@main
struct NiyyahWidget: Widget {

    let kind: String = "NiyyahWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(
            kind: kind,
            provider: Provider()
        ) { entry in
            NiyyahWidgetEntryView(entry: entry)
        }
        .configurationDisplayName("نية")
        .description("تجديد النية مع الوقت والتاريخ الهجري")
        .supportedFamilies([.systemSmall])
    }
}

// MARK: - Preview
struct NiyyahWidget_Previews: PreviewProvider {
    static var previews: some View {
        NiyyahWidgetEntryView(
            entry: SimpleEntry(
                date: Date(),
                renewText: "جدد النية لله",
                currentTime: "12:00",
                period: "PM",
                hijriDate: "السبت 7 رجب 1447"
            )
        )
        .previewContext(
            WidgetPreviewContext(family: .systemSmall)
        )
    }
}
