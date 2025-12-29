import Foundation
import SwiftData
import SwiftUI

enum RoutineSplit: String, CaseIterable, Identifiable, Codable {
	case chestTriceps = "Chest & Triceps"
	case backBiceps = "Back & Biceps"
	case shouldersAbs = "Shoulders & Abs"
	case legs = "Legs"

	var id: String { rawValue }

	var shortName: String {
		switch self {
		case .chestTriceps:
			return "Chest"
		case .backBiceps:
			return "Back"
		case .shouldersAbs:
			return "Shoulders"
		case .legs:
			return "Legs"
		}
	}
}

@Model
final class RoutineSession {
	var id: UUID
	var date: Date
	var splitRaw: String
	var rowingMinutes: Int

	init(date: Date, split: RoutineSplit, rowingMinutes: Int) {
		self.id = UUID()
		self.date = date
		self.splitRaw = split.rawValue
		self.rowingMinutes = rowingMinutes
	}

	var split: RoutineSplit {
		RoutineSplit(rawValue: splitRaw) ?? .chestTriceps
	}
}

@Model
final class HomeTarget {
	var id: UUID
	var date: Date
	var name: String
	var targetCount: Int
	@Relationship(deleteRule: .cascade) var entries: [HomeEntry]

	init(date: Date, name: String, targetCount: Int) {
		self.id = UUID()
		self.date = date
		self.name = name
		self.targetCount = targetCount
		self.entries = []
	}
}

@Model
final class HomeEntry {
	var id: UUID
	var date: Date
	var amount: Int

	init(date: Date, amount: Int) {
		self.id = UUID()
		self.date = date
		self.amount = amount
	}
}

enum FastIntensity: String, CaseIterable, Identifiable, Codable {
	case soft = "Soft"
	case moderate = "Moderate"
	case hard = "Hard"

	var id: String { rawValue }
}

@Model
final class WeightEntry {
	var id: UUID
	var date: Date
	var weightPounds: Double

	init(date: Date, weightPounds: Double) {
		self.id = UUID()
		self.date = date
		self.weightPounds = weightPounds
	}
}

extension WeightEntry {
	var stoneValue: Int {
		Int(weightPounds.rounded()) / 14
	}

	var poundsValue: Int {
		Int(weightPounds.rounded()) % 14
	}

	var stonePoundsText: String {
		"\(stoneValue)st \(poundsValue)"
	}
}

@Model
final class FastDay {
	var id: UUID
	var date: Date
	var intensityRaw: String

	init(date: Date, intensity: FastIntensity) {
		self.id = UUID()
		self.date = date
		self.intensityRaw = intensity.rawValue
	}

	var intensity: FastIntensity {
		FastIntensity(rawValue: intensityRaw) ?? .moderate
	}
}

extension HomeTarget {
	var total: Int {
		entries.reduce(0) { $0 + $1.amount }
	}

	var remaining: Int {
		max(targetCount - total, 0)
	}

	var isComplete: Bool {
		total >= targetCount
	}
}

extension FastIntensity {
	var shortCode: String {
		switch self {
		case .soft:
			return "S"
		case .moderate:
			return "M"
		case .hard:
			return "H"
		}
	}

	var color: Color {
		switch self {
		case .soft:
			return Theme.fastSoft
		case .moderate:
			return Theme.fastModerate
		case .hard:
			return Theme.fastHard
		}
	}
}

extension Calendar {
	static var mondayFirst: Calendar = {
		var calendar = Calendar.current
		calendar.firstWeekday = 2
		return calendar
	}()

	func weekDates(containing date: Date) -> [Date] {
		let dayStart = startOfDay(for: date)
		let weekday = component(.weekday, from: dayStart)
		let daysFromMonday = (weekday + 5) % 7
		guard let monday = self.date(byAdding: .day, value: -daysFromMonday, to: dayStart) else {
			return []
		}
		return (0..<7).compactMap { self.date(byAdding: .day, value: $0, to: monday) }
	}
}

extension Date {
	var dayStart: Date {
		Calendar.mondayFirst.startOfDay(for: self)
	}
}

enum Theme {
	static let background = Color(red: 0.06, green: 0.06, blue: 0.08)
	static let card = Color(red: 0.12, green: 0.13, blue: 0.16)
	static let accent = Color(red: 0.32, green: 0.83, blue: 0.61)
	static let highlight = Color(red: 0.95, green: 0.74, blue: 0.36)
	static let textSecondary = Color.white.opacity(0.7)
	static let divider = Color.white.opacity(0.08)
	static let fastSoft = Color(red: 0.48, green: 0.76, blue: 0.95)
	static let fastModerate = Color(red: 0.95, green: 0.74, blue: 0.36)
	static let fastHard = Color(red: 0.95, green: 0.42, blue: 0.36)
}
