import SwiftUI
import HealthKit
import Charts

struct TrendsView: View {
    @ObservedObject var vaHealthManager: VAHealthKitManager
    
    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                if let heartRateData = vaHealthManager.graphData["heartRate"] {
                    GraphCard(title: "Heart Rate", data: heartRateData, unit: "BPM", color: .red)
                }
                
                if let hrvData = vaHealthManager.graphData["hrv"] {
                    GraphCard(title: "HRV", data: hrvData, unit: "ms", color: .orange)
                }
                
                if let stepsData = vaHealthManager.graphData["steps"] {
                    GraphCard(title: "Steps", data: stepsData, unit: "steps", color: .green)
                }
                
                if let energyData = vaHealthManager.graphData["energy"] {
                    GraphCard(title: "Energy", data: energyData, unit: "kcal", color: .blue)
                }
            }
            .padding()
        }
        .navigationTitle("Trends")
    }
}

struct GraphCard: View {
    let title: String
    let data: [(date: Date, value: Double)]
    let unit: String
    let color: Color
    
    var body: some View {
        VStack(alignment: .leading) {
            Text(title)
                .font(.headline)
            
            if #available(iOS 16.0, *) {
                let displayData = Array(data.suffix(20)) // 최근 20개 데이터 포인트 표시
                Chart(displayData, id: \.date) { item in
                    LineMark(
                        x: .value("Time", item.date),
                        y: .value(unit, item.value)
                    )
                    .foregroundStyle(color)
                }
                .frame(height: 150)
                .chartXAxis {
                    // 데이터 포인트 수에 따라 간격 조정
                    let hourInterval: Int = displayData.count > 12 ? 4 : (displayData.count > 6 ? 2 : 1)
                    AxisMarks(values: .stride(by: .hour, count: hourInterval)) { value in
                        AxisGridLine()
                        if let dateValue = value.as(Date.self) {
                            AxisValueLabel {
                                Text(formatTimeLabel(dateValue))
                                    .font(.system(size: 10))
                                    .foregroundColor(.secondary)
                            }
                        }
                    }
                }
            } else {
                Text("Charts require iOS 16 or later")
                    .foregroundColor(.secondary)
            }
            
            // 최신 값 표시
            if let latestValue = data.last?.value {
                Text("Latest: \(String(format: "%.1f", latestValue)) \(unit)")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
        }
        .padding()
        .background(Color.gray.opacity(0.1))
        .cornerRadius(10)
    }
    
    // 시간 레이블 포맷팅 헬퍼 함수
    private func formatTimeLabel(_ date: Date) -> String {
        let calendar = Calendar.current
        let hour = calendar.component(.hour, from: date)
        let minute = calendar.component(.minute, from: date)
        
        // 12시간 형식으로 표시 (오전/오후 제거, 간결하게)
        if hour == 0 {
            return "12"
        } else if hour <= 12 {
            return minute == 0 ? "\(hour)" : "\(hour):\(String(format: "%02d", minute))"
        } else {
            let displayHour = hour - 12
            return minute == 0 ? "\(displayHour)" : "\(displayHour):\(String(format: "%02d", minute))"
        }
    }
}

// 데이터 행을 위한 보조 뷰
struct DataRow: View {
    let date: Date
    let value: String
    let unit: String
    
    var body: some View {
        HStack {
            Text(date.formatted(date: .abbreviated, time: .shortened))
            Spacer()
            Text("\(value) \(unit)")
        }
    }
}