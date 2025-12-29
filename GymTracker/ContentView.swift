import SwiftUI
import SwiftData
import Charts

struct ContentView: View {
	@Query(sort: \RoutineSession.date, order: .reverse) private var sessions: [RoutineSession]
	@Query(sort: \HomeTarget.date, order: .reverse) private var homeTargets: [HomeTarget]
	@Query(sort: \WeightEntry.date, order: .forward) private var weights: [WeightEntry]
	@Query(sort: \FastDay.date, order: .forward) private var fastDays: [FastDay]

	@State private var selectedDate = Date()
	@State private var showingAddSession = false
	@State private var showingAddTarget = false
	@State private var showingAddWeight = false
	@State private var showingAddFast = false
	@State private var entryTarget: HomeTarget?

	private var nextSplit: RoutineSplit {
		guard let last = sessions.first else { return .chestTriceps }
		guard let index = RoutineSplit.allCases.firstIndex(of: last.split) else {
			return .chestTriceps
		}
		let nextIndex = (index + 1) % RoutineSplit.allCases.count
		return RoutineSplit.allCases[nextIndex]
	}

	private var weekDates: [Date] {
		Calendar.mondayFirst.weekDates(containing: selectedDate)
	}

	private var sessionsForSelectedDay: [RoutineSession] {
		sessions.filter { Calendar.mondayFirst.isDate($0.date, inSameDayAs: selectedDate) }
	}

	private var targetsForSelectedDay: [HomeTarget] {
		homeTargets
			.filter { Calendar.mondayFirst.isDate($0.date, inSameDayAs: selectedDate) }
			.sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
	}

	private var weightForSelectedDay: WeightEntry? {
		weights.first { Calendar.mondayFirst.isDate($0.date, inSameDayAs: selectedDate) }
	}

	private var fastForSelectedDay: FastDay? {
		fastDays.first { Calendar.mondayFirst.isDate($0.date, inSameDayAs: selectedDate) }
	}

	var body: some View {
		NavigationStack {
			ScrollView {
				VStack(spacing: 18) {
					NextUpCard(nextSplit: nextSplit, lastSession: sessions.first) {
						showingAddSession = true
					}

					WeekStripView(
						weekDates: weekDates,
						selectedDate: $selectedDate,
						sessions: sessions,
						targets: homeTargets
					)

					DaySummaryCard(
						date: selectedDate,
						sessions: sessionsForSelectedDay,
						targets: targetsForSelectedDay,
						addSession: { showingAddSession = true },
						addTarget: { showingAddTarget = true }
					)

					WeightFastingCard(
						date: selectedDate,
						weight: weightForSelectedDay,
						fastDay: fastForSelectedDay,
						addWeight: { showingAddWeight = true },
						addFast: { showingAddFast = true }
					)

					HomeTargetsSection(
						targets: targetsForSelectedDay,
						entryTarget: $entryTarget,
						addTarget: { showingAddTarget = true }
					)

					WeightTrendSection(
						weights: weights,
						fastDays: fastDays,
						addWeight: { showingAddWeight = true }
					)

					RecentSessionsSection(
						sessions: Array(sessions.prefix(5)),
						addSession: { showingAddSession = true }
					)
				}
				.padding(.horizontal, 18)
				.padding(.vertical, 16)
			}
			.background(Theme.background)
			.navigationTitle("Gym Tracker")
			.toolbar {
				ToolbarItem(placement: .topBarTrailing) {
					Button {
						showingAddSession = true
					} label: {
						Label("Log Session", systemImage: "plus.circle")
					}
				}
				ToolbarItem(placement: .topBarLeading) {
					Button {
						showingAddTarget = true
					} label: {
						Label("Add Home", systemImage: "house.fill")
					}
				}
			}
		}
		.sheet(isPresented: $showingAddSession) {
			AddRoutineSessionView(defaultSplit: nextSplit, defaultDate: selectedDate)
		}
	.sheet(isPresented: $showingAddTarget) {
		AddHomeTargetView(defaultDate: selectedDate)
	}
	.sheet(isPresented: $showingAddWeight) {
		AddWeightEntryView(existingEntry: weightForSelectedDay, defaultDate: selectedDate)
	}
	.sheet(isPresented: $showingAddFast) {
		AddFastDayView(existingFastDay: fastForSelectedDay, defaultDate: selectedDate)
	}
	.sheet(item: $entryTarget) { target in
		AddHomeEntryView(target: target)
	}
	}
}

private struct NextUpCard: View {
	let nextSplit: RoutineSplit
	let lastSession: RoutineSession?
	let logAction: () -> Void

	var body: some View {
		VStack(alignment: .leading, spacing: 10) {
			Text("Next up")
				.font(.system(size: 14, weight: .semibold))
				.foregroundColor(Theme.textSecondary)

			Text(nextSplit.rawValue)
				.font(.system(size: 24, weight: .bold, design: .rounded))
				.foregroundColor(.white)

			HStack {
				if let lastSession {
					VStack(alignment: .leading, spacing: 4) {
						Text("Last: \(lastSession.split.rawValue)")
							.font(.system(size: 13, weight: .medium))
							.foregroundColor(Theme.textSecondary)
						Text(Self.shortDate.string(from: lastSession.date))
							.font(.system(size: 12))
							.foregroundColor(Theme.textSecondary)
					}
				} else {
					Text("No sessions yet")
						.font(.system(size: 13, weight: .medium))
						.foregroundColor(Theme.textSecondary)
				}

				Spacer()

				Button(action: logAction) {
					Text("Log")
						.font(.system(size: 14, weight: .semibold))
						.padding(.horizontal, 14)
						.padding(.vertical, 8)
						.background(Theme.accent)
						.foregroundColor(.black)
						.clipShape(Capsule())
				}
			}
		}
		.padding(16)
		.background(Theme.card)
		.clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
	}

	private static let shortDate: DateFormatter = {
		let formatter = DateFormatter()
		formatter.dateStyle = .medium
		formatter.timeStyle = .none
		return formatter
	}()
}

private struct WeekStripView: View {
	let weekDates: [Date]
	@Binding var selectedDate: Date
	let sessions: [RoutineSession]
	let targets: [HomeTarget]

	var body: some View {
		HStack(spacing: 10) {
			ForEach(weekDates, id: \.self) { date in
				let isSelected = Calendar.mondayFirst.isDate(date, inSameDayAs: selectedDate)
				let isToday = Calendar.mondayFirst.isDateInToday(date)
				let hasSession = sessions.contains { Calendar.mondayFirst.isDate($0.date, inSameDayAs: date) }
				let hasTarget = targets.contains { Calendar.mondayFirst.isDate($0.date, inSameDayAs: date) }

				Button {
					selectedDate = date
				} label: {
					VStack(spacing: 6) {
						Text(Self.dayFormatter.string(from: date).uppercased())
							.font(.system(size: 10, weight: .semibold))
							.foregroundColor(Theme.textSecondary)
						Text(Self.dayNumberFormatter.string(from: date))
							.font(.system(size: 16, weight: .bold, design: .rounded))
							.foregroundColor(.white)
						HStack(spacing: 4) {
							Circle()
								.fill(hasSession ? Theme.accent : Theme.divider)
								.frame(width: 6, height: 6)
							RoundedRectangle(cornerRadius: 3)
								.fill(hasTarget ? Theme.highlight : Theme.divider)
								.frame(width: 10, height: 6)
						}
					}
					.frame(maxWidth: .infinity)
					.padding(.vertical, 10)
					.background(isSelected ? Theme.card.opacity(0.9) : Theme.card.opacity(0.5))
					.overlay(
						RoundedRectangle(cornerRadius: 14, style: .continuous)
							.stroke(isToday ? Theme.accent.opacity(0.8) : Color.clear, lineWidth: 1)
					)
					.clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
				}
				.buttonStyle(.plain)
			}
		}
		.contentShape(Rectangle())
		.simultaneousGesture(
			DragGesture().onEnded { value in
				let horizontal = value.translation.width
				let vertical = value.translation.height
				let threshold: CGFloat = 50
				guard abs(horizontal) > abs(vertical), abs(horizontal) > threshold else { return }
				let delta = horizontal < 0 ? 7 : -7
				if let newDate = Calendar.mondayFirst.date(byAdding: .day, value: delta, to: selectedDate) {
					selectedDate = newDate
				}
			}
		)
	}

	private static let dayFormatter: DateFormatter = {
		let formatter = DateFormatter()
		formatter.dateFormat = "EEE"
		return formatter
	}()

	private static let dayNumberFormatter: DateFormatter = {
		let formatter = DateFormatter()
		formatter.dateFormat = "d"
		return formatter
	}()
}

private struct DaySummaryCard: View {
	let date: Date
	let sessions: [RoutineSession]
	let targets: [HomeTarget]
	let addSession: () -> Void
	let addTarget: () -> Void

	var body: some View {
		VStack(alignment: .leading, spacing: 12) {
			HStack {
				Text(Self.fullDate.string(from: date))
					.font(.system(size: 16, weight: .semibold, design: .rounded))
					.foregroundColor(.white)
				Spacer()
				Button("Log session", action: addSession)
					.font(.system(size: 12, weight: .semibold))
					.foregroundColor(Theme.accent)
			}

			if sessions.isEmpty && targets.isEmpty {
				Text("No activity logged yet")
					.font(.system(size: 13))
					.foregroundColor(Theme.textSecondary)
			} else {
				if !sessions.isEmpty {
					VStack(alignment: .leading, spacing: 6) {
						ForEach(sessions) { session in
							HStack {
								Text(session.split.rawValue)
									.font(.system(size: 14, weight: .medium))
									.foregroundColor(.white)
								Spacer()
								Text(session.rowingMinutes > 0 ? "Row \(session.rowingMinutes) min" : "No rowing")
									.font(.system(size: 12))
									.foregroundColor(Theme.textSecondary)
							}
						}
					}
				}

				if !targets.isEmpty {
					Divider().overlay(Theme.divider)
					VStack(alignment: .leading, spacing: 6) {
						ForEach(targets) { target in
							HStack {
								Text(target.name)
									.font(.system(size: 13, weight: .medium))
									.foregroundColor(.white)
								Spacer()
								Text("\(target.total)/\(target.targetCount)")
									.font(.system(size: 12))
									.foregroundColor(Theme.textSecondary)
							}
						}
					}
				}
			}

			HStack {
				Button("Add home target", action: addTarget)
					.font(.system(size: 12, weight: .semibold))
					.foregroundColor(Theme.highlight)
				Spacer()
			}
		}
		.padding(16)
		.background(Theme.card)
		.clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
	}

	private static let fullDate: DateFormatter = {
		let formatter = DateFormatter()
		formatter.dateStyle = .full
		formatter.timeStyle = .none
		return formatter
	}()
}

private struct WeightFastingCard: View {
	let date: Date
	let weight: WeightEntry?
	let fastDay: FastDay?
	let addWeight: () -> Void
	let addFast: () -> Void

	private var weightText: String {
		guard let weight else { return "No weight logged" }
		return weight.stonePoundsText
	}

	private var fastText: String {
		fastDay?.intensity.rawValue ?? "Not fasting"
	}

	private var fastColor: Color {
		fastDay?.intensity.color ?? Theme.textSecondary
	}

	private var weightButtonTitle: String {
		weight == nil ? "Log weight" : "Edit weight"
	}

	private var fastButtonTitle: String {
		fastDay == nil ? "Set fast" : "Edit fast"
	}

	var body: some View {
		VStack(alignment: .leading, spacing: 12) {
			HStack {
				Text("Weight & fasting")
					.font(.system(size: 16, weight: .semibold, design: .rounded))
					.foregroundColor(.white)
				Spacer()
				Text(Self.shortDate.string(from: date))
					.font(.system(size: 12, weight: .medium))
					.foregroundColor(Theme.textSecondary)
			}

			HStack {
				Text("Weight")
					.font(.system(size: 13, weight: .medium))
					.foregroundColor(Theme.textSecondary)
				Spacer()
				Text(weightText)
					.font(.system(size: 14, weight: .semibold))
					.foregroundColor(.white)
			}

			HStack {
				Text("Fasting")
					.font(.system(size: 13, weight: .medium))
					.foregroundColor(Theme.textSecondary)
				Spacer()
				Text(fastText)
					.font(.system(size: 14, weight: .semibold))
					.foregroundColor(fastColor)
			}

			HStack {
				Button(weightButtonTitle, action: addWeight)
					.font(.system(size: 12, weight: .semibold))
					.foregroundColor(Theme.accent)
				Spacer()
				Button(fastButtonTitle, action: addFast)
					.font(.system(size: 12, weight: .semibold))
					.foregroundColor(Theme.highlight)
			}
		}
		.padding(16)
		.background(Theme.card)
		.clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
	}

	private static let shortDate: DateFormatter = {
		let formatter = DateFormatter()
		formatter.dateStyle = .medium
		formatter.timeStyle = .none
		return formatter
	}()
}

private struct WeightTrendSection: View {
	let weights: [WeightEntry]
	let fastDays: [FastDay]
	let addWeight: () -> Void

	private var chartDomain: ClosedRange<Double> {
		guard let minWeight = weights.map(\.weightPounds).min(),
			  let maxWeight = weights.map(\.weightPounds).max() else {
			return 0...1
		}
		let padding = max(0.5, (maxWeight - minWeight) * 0.1)
		return (minWeight - padding)...(maxWeight + padding)
	}

	private func weightLabel(for pounds: Double) -> String {
		let rounded = Int(pounds.rounded())
		let stone = rounded / 14
		let lbs = rounded % 14
		return "\(stone)st \(lbs)"
	}

	var body: some View {
		VStack(alignment: .leading, spacing: 12) {
			Text("Weight trend")
				.font(.system(size: 16, weight: .semibold, design: .rounded))
				.foregroundColor(.white)

			if weights.isEmpty {
				VStack(alignment: .leading, spacing: 8) {
					Text("No weight entries yet")
						.font(.system(size: 13))
						.foregroundColor(Theme.textSecondary)
					Button("Log weight", action: addWeight)
						.font(.system(size: 12, weight: .semibold))
						.foregroundColor(Theme.accent)
				}
			} else {
				Chart {
					ForEach(weights) { entry in
						LineMark(
							x: .value("Date", entry.date),
							y: .value("Weight", entry.weightPounds)
						)
						.interpolationMethod(.catmullRom)
						.foregroundStyle(Theme.accent)
					}

					ForEach(weights) { entry in
						PointMark(
							x: .value("Date", entry.date),
							y: .value("Weight", entry.weightPounds)
						)
						.symbolSize(30)
						.foregroundStyle(.white)
					}

					ForEach(fastDays) { fastDay in
						RuleMark(x: .value("Fast", fastDay.date))
							.foregroundStyle(fastDay.intensity.color.opacity(0.7))
							.lineStyle(StrokeStyle(lineWidth: 1, dash: [4, 4]))
							.annotation(position: .top, alignment: .leading) {
								Text(fastDay.intensity.shortCode)
									.font(.system(size: 10, weight: .semibold))
									.foregroundColor(fastDay.intensity.color)
							}
					}
				}
				.chartYScale(domain: chartDomain)
				.chartYAxis {
					AxisMarks(position: .leading) { value in
						AxisGridLine()
						AxisTick()
						if let pounds = value.as(Double.self) {
							AxisValueLabel(weightLabel(for: pounds))
						}
					}
				}
				.frame(height: 220)

				if !fastDays.isEmpty {
					HStack(spacing: 12) {
						LegendItem(color: Theme.fastSoft, label: "Soft")
						LegendItem(color: Theme.fastModerate, label: "Moderate")
						LegendItem(color: Theme.fastHard, label: "Hard")
					}
					.font(.system(size: 12, weight: .medium))
					.foregroundColor(Theme.textSecondary)
				}
			}
		}
		.frame(maxWidth: .infinity, alignment: .leading)
		.padding(16)
		.background(Theme.card)
		.clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
	}
}

private struct LegendItem: View {
	let color: Color
	let label: String

	var body: some View {
		HStack(spacing: 6) {
			Circle()
				.fill(color)
				.frame(width: 8, height: 8)
			Text(label)
		}
	}
}

private struct HomeTargetsSection: View {
	let targets: [HomeTarget]
	@Binding var entryTarget: HomeTarget?
	let addTarget: () -> Void

	var body: some View {
		VStack(alignment: .leading, spacing: 12) {
			Text("Home targets")
				.font(.system(size: 16, weight: .semibold, design: .rounded))
				.foregroundColor(.white)

			if targets.isEmpty {
				VStack(alignment: .leading, spacing: 8) {
					Text("No targets for this day")
						.font(.system(size: 13))
						.foregroundColor(Theme.textSecondary)
					Button("Add target", action: addTarget)
						.font(.system(size: 12, weight: .semibold))
						.foregroundColor(Theme.highlight)
				}
			} else {
				ForEach(targets) { target in
					HomeTargetRow(target: target) {
						entryTarget = target
					}
				}
			}
		}
		.frame(maxWidth: .infinity, alignment: .leading)
		.padding(16)
		.background(Theme.card)
		.clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
	}
}

private struct HomeTargetRow: View {
	let target: HomeTarget
	let addEntry: () -> Void

	var body: some View {
		VStack(alignment: .leading, spacing: 8) {
			HStack {
				Text(target.name)
					.font(.system(size: 15, weight: .semibold))
					.foregroundColor(.white)
				Spacer()
				Text("\(target.total)/\(target.targetCount)")
					.font(.system(size: 12))
					.foregroundColor(Theme.textSecondary)
			}

			ProgressView(value: min(Double(target.total), Double(target.targetCount)), total: Double(target.targetCount))
				.tint(target.isComplete ? Theme.highlight : Theme.accent)

			HStack {
				Text(target.isComplete ? "Completed" : "\(target.remaining) left")
					.font(.system(size: 12))
					.foregroundColor(Theme.textSecondary)
				Spacer()
				Button("Add", action: addEntry)
					.font(.system(size: 12, weight: .semibold))
					.foregroundColor(Theme.accent)
			}
		}
		.padding(12)
		.background(Theme.card.opacity(0.7))
		.clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
	}
}

private struct RecentSessionsSection: View {
	let sessions: [RoutineSession]
	let addSession: () -> Void

	var body: some View {
		VStack(alignment: .leading, spacing: 12) {
			Text("Recent sessions")
				.font(.system(size: 16, weight: .semibold, design: .rounded))
				.foregroundColor(.white)

			if sessions.isEmpty {
				VStack(alignment: .leading, spacing: 8) {
					Text("No sessions logged yet")
						.font(.system(size: 13))
						.foregroundColor(Theme.textSecondary)
					Button("Log session", action: addSession)
						.font(.system(size: 12, weight: .semibold))
						.foregroundColor(Theme.accent)
				}
			} else {
				ForEach(sessions) { session in
					HStack {
						VStack(alignment: .leading, spacing: 4) {
							Text(session.split.rawValue)
								.font(.system(size: 14, weight: .medium))
								.foregroundColor(.white)
							Text(Self.shortDate.string(from: session.date))
								.font(.system(size: 12))
								.foregroundColor(Theme.textSecondary)
						}
						Spacer()
						Text(session.rowingMinutes > 0 ? "\(session.rowingMinutes) min" : "No rowing")
							.font(.system(size: 12))
							.foregroundColor(Theme.textSecondary)
					}
					.padding(.vertical, 4)
				}
			}
		}
		.frame(maxWidth: .infinity, alignment: .leading)
		.padding(16)
		.background(Theme.card)
		.clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
	}

	private static let shortDate: DateFormatter = {
		let formatter = DateFormatter()
		formatter.dateStyle = .medium
		formatter.timeStyle = .none
		return formatter
	}()
}

private struct AddRoutineSessionView: View {
	@Environment(\.dismiss) private var dismiss
	@Environment(\.modelContext) private var modelContext

	@State private var date: Date
	@State private var split: RoutineSplit
	@State private var rowingMinutes = 10

	init(defaultSplit: RoutineSplit, defaultDate: Date) {
		_split = State(initialValue: defaultSplit)
		_date = State(initialValue: defaultDate)
	}

	var body: some View {
		NavigationStack {
			Form {
				DatePicker("Date", selection: $date, displayedComponents: [.date])
				Picker("Split", selection: $split) {
					ForEach(RoutineSplit.allCases) { split in
						Text(split.rawValue).tag(split)
					}
				}
				Stepper(value: $rowingMinutes, in: 0...120) {
					Text("Rowing minutes: \(rowingMinutes)")
				}
			}
			.navigationTitle("Log session")
			.toolbar {
				ToolbarItem(placement: .cancellationAction) {
					Button("Cancel") { dismiss() }
				}
				ToolbarItem(placement: .confirmationAction) {
					Button("Save") {
						let session = RoutineSession(date: date.dayStart, split: split, rowingMinutes: rowingMinutes)
						modelContext.insert(session)
						dismiss()
					}
				}
			}
		}
	}
}

private struct AddHomeTargetView: View {
	@Environment(\.dismiss) private var dismiss
	@Environment(\.modelContext) private var modelContext

	@State private var date: Date
	@State private var name = ""
	@State private var targetCount = 100

	init(defaultDate: Date) {
		_date = State(initialValue: defaultDate)
	}

	var body: some View {
		NavigationStack {
			Form {
				DatePicker("Date", selection: $date, displayedComponents: [.date])
				TextField("Exercise name", text: $name)
				Stepper(value: $targetCount, in: 1...1000, step: 5) {
					Text("Target: \(targetCount)")
				}
			}
			.navigationTitle("New home target")
			.toolbar {
				ToolbarItem(placement: .cancellationAction) {
					Button("Cancel") { dismiss() }
				}
				ToolbarItem(placement: .confirmationAction) {
					Button("Save") {
						let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
						guard !trimmed.isEmpty else { return }
						let target = HomeTarget(date: date.dayStart, name: trimmed, targetCount: targetCount)
						modelContext.insert(target)
						dismiss()
					}
				}
			}
		}
	}
}

private struct AddHomeEntryView: View {
	@Environment(\.dismiss) private var dismiss
	@Environment(\.modelContext) private var modelContext
	let target: HomeTarget

	@State private var amount = 10

	var body: some View {
		NavigationStack {
			Form {
				Text(target.name)
					.font(.system(size: 16, weight: .semibold))
				Stepper(value: $amount, in: 1...500) {
					Text("Add: \(amount)")
				}
			}
			.navigationTitle("Add progress")
			.toolbar {
				ToolbarItem(placement: .cancellationAction) {
					Button("Cancel") { dismiss() }
				}
				ToolbarItem(placement: .confirmationAction) {
					Button("Save") {
						let entry = HomeEntry(date: Date(), amount: amount)
						target.entries.append(entry)
						modelContext.insert(entry)
						dismiss()
					}
				}
			}
		}
	}
}

private struct AddWeightEntryView: View {
	@Environment(\.dismiss) private var dismiss
	@Environment(\.modelContext) private var modelContext
	let existingEntry: WeightEntry?

	@State private var date: Date
	@State private var stone: Int
	@State private var pounds: Int

	init(existingEntry: WeightEntry?, defaultDate: Date) {
		self.existingEntry = existingEntry
		_date = State(initialValue: existingEntry?.date ?? defaultDate)
		let totalPounds = Int((existingEntry?.weightPounds ?? 154).rounded())
		_stone = State(initialValue: totalPounds / 14)
		_pounds = State(initialValue: totalPounds % 14)
	}

	private var weightSummary: String {
		"\(stone)st \(pounds)"
	}

	private var totalPounds: Double {
		Double(stone * 14 + pounds)
	}

	var body: some View {
		NavigationStack {
			Form {
				DatePicker("Date", selection: $date, displayedComponents: [.date])
				Text("Weight: \(weightSummary)")
					.font(.system(size: 16, weight: .semibold))
				Stepper(value: $stone, in: 0...30) {
					Text("Stone: \(stone)")
				}
				Stepper(value: $pounds, in: 0...13) {
					Text("Pounds: \(pounds)")
				}
			}
			.navigationTitle(existingEntry == nil ? "Log weight" : "Edit weight")
			.toolbar {
				ToolbarItem(placement: .cancellationAction) {
					Button("Cancel") { dismiss() }
				}
				ToolbarItem(placement: .confirmationAction) {
					Button("Save") {
						guard totalPounds > 0 else { return }
						let normalizedDate = date.dayStart
						if let existingEntry {
							existingEntry.date = normalizedDate
							existingEntry.weightPounds = totalPounds
						} else {
							let entry = WeightEntry(date: normalizedDate, weightPounds: totalPounds)
							modelContext.insert(entry)
						}
						dismiss()
					}
				}
			}
		}
	}
}

private struct AddFastDayView: View {
	@Environment(\.dismiss) private var dismiss
	@Environment(\.modelContext) private var modelContext
	let existingFastDay: FastDay?

	@State private var date: Date
	@State private var isFasting: Bool
	@State private var intensity: FastIntensity

	init(existingFastDay: FastDay?, defaultDate: Date) {
		self.existingFastDay = existingFastDay
		_date = State(initialValue: existingFastDay?.date ?? defaultDate)
		_isFasting = State(initialValue: existingFastDay != nil)
		_intensity = State(initialValue: existingFastDay?.intensity ?? .moderate)
	}

	var body: some View {
		NavigationStack {
			Form {
				DatePicker("Date", selection: $date, displayedComponents: [.date])
				Toggle("Fasted on this day", isOn: $isFasting)

				if isFasting {
					Picker("Intensity", selection: $intensity) {
						ForEach(FastIntensity.allCases) { intensity in
							Text(intensity.rawValue).tag(intensity)
						}
					}
				}
			}
			.navigationTitle("Fasting")
			.toolbar {
				ToolbarItem(placement: .cancellationAction) {
					Button("Cancel") { dismiss() }
				}
				ToolbarItem(placement: .confirmationAction) {
					Button("Save") {
						let normalizedDate = date.dayStart
						if isFasting {
							if let existingFastDay {
								existingFastDay.date = normalizedDate
								existingFastDay.intensityRaw = intensity.rawValue
							} else {
								let fastDay = FastDay(date: normalizedDate, intensity: intensity)
								modelContext.insert(fastDay)
							}
						} else if let existingFastDay {
							modelContext.delete(existingFastDay)
						}
						dismiss()
					}
				}
			}
		}
	}
}

#Preview {
	ContentView()
		.modelContainer(
			for: [RoutineSession.self, HomeTarget.self, HomeEntry.self, WeightEntry.self, FastDay.self],
			inMemory: true
		)
}
