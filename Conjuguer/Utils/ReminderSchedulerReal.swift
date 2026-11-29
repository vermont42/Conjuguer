//
//  ReminderSchedulerReal.swift
//  Conjuguer
//
//  Created by Josh Adams on 11/24/26.
//

import Foundation
import UIKit
import UserNotifications

/// Each reminder carries the link that starts a daily session, which
/// `ReminderNotificationDelegate` opens when the reminder is tapped.
final class ReminderSchedulerReal: ReminderScheduler {
  nonisolated static let deeplinkKey = "deeplink"
  /// A daily session's end and the app's going to the background reschedule within moments of
  /// each other, and two reschedules that interleaved could leave the older one's reminders, such
  /// as one for a day whose session is done.
  private let reschedules = SerialTasks()

  func requestAuthorization() async -> Bool {
    (try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound])) ?? false
  }

  func isAuthorized() async -> Bool {
    let settings = await UNUserNotificationCenter.current().notificationSettings()
    switch settings.authorizationStatus {
    case .authorized, .ephemeral, .provisional:
      return true
    case .denied, .notDetermined:
      return false
    @unknown default:
      return false
    }
  }

  func schedule(_ reminders: [ScheduledReminder]) {
    let link = Deeplink.dailySession(source: .reminder).url.absoluteString
    let requests = reminders.map { reminder in
      let content = UNMutableNotificationContent()
      content.title = reminder.title
      content.body = reminder.body
      content.sound = .default
      content.userInfo = [Self.deeplinkKey: link]
      return UNNotificationRequest(
        identifier: reminder.identifier,
        content: content,
        trigger: UNCalendarNotificationTrigger(dateMatching: Self.triggerComponents(for: reminder.date), repeats: false)
      )
    }
    // The reschedule as the app goes to the background would otherwise be suspended partway.
    let backgroundTask = BackgroundTask(name: "Reschedule reminders")
    reschedules.enqueue {
      await Self.replacePending(with: requests)
      backgroundTask.end()
    }
  }

  /// A request added under a pending one's identifier replaces it, so the new reminders are added
  /// before the stale ones go, and work cut short leaves reminders scheduled.
  private static func replacePending(with requests: [UNNotificationRequest]) async {
    let center = UNUserNotificationCenter.current()
    for request in requests {
      try? await center.add(request)
    }
    let pending = await center.pendingNotificationRequests().map(\.identifier)
    center.removePendingNotificationRequests(withIdentifiers: staleIdentifiers(pending: pending, kept: requests.map(\.identifier)))
  }

  /// The pending reminders that the new ones do not replace.
  static func staleIdentifiers(pending: [String], kept: [String]) -> [String] {
    let kept = Set(kept)
    return pending.filter { $0.hasPrefix(DailyReminderPlan.identifierPrefix) && !kept.contains($0) }
  }

  /// Gregorian, and naming its calendar, since components without one are matched in the
  /// learner's calendar, and a Chinese calendar's drop `isLeapMonth`.
  static func triggerComponents(for date: Date, timeZone: TimeZone = Calendar.autoupdatingCurrent.timeZone) -> DateComponents {
    let calendar = WidgetDateHelper.gregorian(in: timeZone)
    var components = calendar.dateComponents([.year, .month, .day, .hour, .minute], from: date)
    components.calendar = calendar
    return components
  }
}

/// Asks for time to finish work begun before the app left the foreground.
private final class BackgroundTask {
  private var identifier = UIBackgroundTaskIdentifier.invalid

  init(name: String) {
    identifier = UIApplication.shared.beginBackgroundTask(withName: name) { [weak self] in
      self?.end()
    }
  }

  func end() {
    guard identifier != .invalid else {
      return
    }
    UIApplication.shared.endBackgroundTask(identifier)
    identifier = .invalid
  }
}
