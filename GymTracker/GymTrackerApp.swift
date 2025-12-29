import SwiftUI
import SwiftData
import Foundation

@main
struct GymTrackerApp: App {
	private var container: ModelContainer = {
		let schema = Schema([
			RoutineSession.self,
			HomeTarget.self,
			HomeEntry.self,
			WeightEntry.self,
			FastDay.self
		])
		let configuration = ModelConfiguration("GymTracker", schema: schema, isStoredInMemoryOnly: false, cloudKitDatabase: .none)
		do {
			return try ModelContainer(for: schema, configurations: [configuration])
		} catch {
			try? FileManager.default.removeItem(at: configuration.url)
			do {
				return try ModelContainer(for: schema, configurations: [configuration])
			} catch {
				let fallback = ModelConfiguration(isStoredInMemoryOnly: true)
				return try! ModelContainer(for: schema, configurations: [fallback])
			}
		}
	}()

	var body: some Scene {
		WindowGroup {
			ContentView()
				.modelContainer(container)
				.preferredColorScheme(.dark)
		}
	}
}
