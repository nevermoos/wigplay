// WDKLiveActivityTemplates.swift
// 迁移自 iOS-Widget-Development-Kit/Sources/LiveActivities/LiveActivityTemplates.swift
// 10 个实时活动（Live Activity）模板 + LiveActivityManager 管理器。
// 原文件自包含（依赖 ActivityKit），无外部依赖。这些 ActivityAttributes 与
// ActivityConfiguration 在 WDKWidgetRegistry / WidgetBundle 中被注册为实时活动。

import SwiftUI
import WidgetKit
import ActivityKit

// MARK: - Delivery Activity
public struct DeliveryActivityAttributes: ActivityAttributes {
    public typealias DeliveryStatus = ContentState
    
    public struct ContentState: Codable, Hashable {
        public var estimatedDelivery: Date
        public var currentLocation: String
        public var progress: Double
        
        public init(estimatedDelivery: Date, currentLocation: String, progress: Double) {
            self.estimatedDelivery = estimatedDelivery
            self.currentLocation = currentLocation
            self.progress = progress
        }
    }
    
    public var orderId: String
    public var courierName: String
    
    public init(orderId: String, courierName: String) {
        self.orderId = orderId
        self.courierName = courierName
    }
}

@available(iOS 16.1, *)
public struct DeliveryLiveActivityView: View {
    let context: ActivityViewContext<DeliveryActivityAttributes>
    
    public var body: some View {
        HStack {
            Image(systemName: "shippingbox.fill")
                .foregroundColor(.blue)
            VStack(alignment: .leading) {
                Text("Order #\(context.attributes.orderId)")
                    .font(.headline)
                Text(context.state.currentLocation)
                    .font(.caption)
                    .foregroundColor(.secondary)
                ProgressView(value: context.state.progress)
                    .tint(.blue)
            }
        }
        .padding()
        .activityBackgroundTint(Color.black.opacity(0.1))
    }
}

// MARK: - Ride Activity
public struct RideActivityAttributes: ActivityAttributes {
    public typealias RideStatus = ContentState
    
    public struct ContentState: Codable, Hashable {
        public var driverName: String
        public var vehicleInfo: String
        public var eta: Date
        public var distance: Double
        
        public init(driverName: String, vehicleInfo: String, eta: Date, distance: Double) {
            self.driverName = driverName
            self.vehicleInfo = vehicleInfo
            self.eta = eta
            self.distance = distance
        }
    }
    
    public var rideId: String
    
    public init(rideId: String) {
        self.rideId = rideId
    }
}

@available(iOS 16.1, *)
public struct RideLiveActivityView: View {
    let context: ActivityViewContext<RideActivityAttributes>
    
    public var body: some View {
        HStack {
            Image(systemName: "car.fill")
                .foregroundColor(.green)
            VStack(alignment: .leading) {
                Text("Ride with \(context.state.driverName)")
                    .font(.headline)
                Text(context.state.vehicleInfo)
                    .font(.caption)
                    .foregroundColor(.secondary)
                Text("ETA: \(context.state.eta, style: .time)")
                    .font(.caption)
            }
        }
        .padding()
        .activityBackgroundTint(Color.black.opacity(0.1))
    }
}

// MARK: - Sports Activity
public struct SportsActivityAttributes: ActivityAttributes {
    public typealias SportsStatus = ContentState
    
    public struct ContentState: Codable, Hashable {
        public var homeScore: Int
        public var awayScore: Int
        public var currentQuarter: String
        public var timeRemaining: TimeInterval
        
        public init(homeScore: Int, awayScore: Int, currentQuarter: String, timeRemaining: TimeInterval) {
            self.homeScore = homeScore
            self.awayScore = awayScore
            self.currentQuarter = currentQuarter
            self.timeRemaining = timeRemaining
        }
    }
    
    public var homeTeam: String
    public var awayTeam: String
    
    public init(homeTeam: String, awayTeam: String) {
        self.homeTeam = homeTeam
        self.awayTeam = awayTeam
    }
}

@available(iOS 16.1, *)
public struct SportsLiveActivityView: View {
    let context: ActivityViewContext<SportsActivityAttributes>
    
    public var body: some View {
        HStack {
            VStack {
                Text(context.attributes.homeTeam)
                    .font(.caption)
                Text("\(context.state.homeScore)")
                    .font(.title2)
                    .fontWeight(.bold)
            }
            Text("vs")
                .font(.caption2)
            VStack {
                Text(context.attributes.awayTeam)
                    .font(.caption)
                Text("\(context.state.awayScore)")
                    .font(.title2)
                    .fontWeight(.bold)
            }
            Spacer()
            VStack {
                Text(context.state.currentQuarter)
                    .font(.caption2)
                Text("\(Int(context.state.timeRemaining))s")
                    .font(.caption)
            }
        }
        .padding()
        .activityBackgroundTint(Color.black.opacity(0.1))
    }
}

// MARK: - Timer Activity
public struct TimerActivityAttributes: ActivityAttributes {
    public typealias TimerStatus = ContentState
    
    public struct ContentState: Codable, Hashable {
        public var remainingTime: TimeInterval
        public var isPaused: Bool
        
        public init(remainingTime: TimeInterval, isPaused: Bool) {
            self.remainingTime = remainingTime
            self.isPaused = isPaused
        }
    }
    
    public var timerName: String
    
    public init(timerName: String) {
        self.timerName = timerName
    }
}

@available(iOS 16.1, *)
public struct TimerLiveActivityView: View {
    let context: ActivityViewContext<TimerActivityAttributes>
    
    public var body: some View {
        HStack {
            Image(systemName: "timer")
                .foregroundColor(.orange)
            VStack(alignment: .leading) {
                Text(context.attributes.timerName)
                    .font(.headline)
                Text("\(Int(context.state.remainingTime))s")
                    .font(.title3)
                    .fontWeight(.bold)
                if context.state.isPaused {
                    Text("Paused")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
        }
        .padding()
        .activityBackgroundTint(Color.black.opacity(0.1))
    }
}

// MARK: - Workout Activity
public struct WorkoutActivityAttributes: ActivityAttributes {
    public typealias WorkoutStatus = ContentState
    
    public struct ContentState: Codable, Hashable {
        public var heartRate: Int
        public var caloriesBurned: Int
        public var elapsedTime: TimeInterval
        public var distance: Double
        
        public init(heartRate: Int, caloriesBurned: Int, elapsedTime: TimeInterval, distance: Double) {
            self.heartRate = heartRate
            self.caloriesBurned = caloriesBurned
            self.elapsedTime = elapsedTime
            self.distance = distance
        }
    }
    
    public var workoutType: String
    
    public init(workoutType: String) {
        self.workoutType = workoutType
    }
}

@available(iOS 16.1, *)
public struct WorkoutLiveActivityView: View {
    let context: ActivityViewContext<WorkoutActivityAttributes>
    
    public var body: some View {
        HStack {
            Image(systemName: "heart.fill")
                .foregroundColor(.red)
            VStack(alignment: .leading) {
                Text(context.attributes.workoutType)
                    .font(.headline)
                HStack {
                    Label("\(context.state.heartRate)", systemImage: "heart")
                    Label("\(context.state.caloriesBurned)", systemImage: "flame")
                }
                .font(.caption)
            }
        }
        .padding()
        .activityBackgroundTint(Color.black.opacity(0.1))
    }
}

// MARK: - Now Playing Activity
public struct NowPlayingActivityAttributes: ActivityAttributes {
    public typealias NowPlayingStatus = ContentState
    
    public struct ContentState: Codable, Hashable {
        public var title: String
        public var artist: String
        public var isPlaying: Bool
        public var progress: Double
        
        public init(title: String, artist: String, isPlaying: Bool, progress: Double) {
            self.title = title
            self.artist = artist
            self.isPlaying = isPlaying
            self.progress = progress
        }
    }
    
    public var appName: String
    
    public init(appName: String) {
        self.appName = appName
    }
}

@available(iOS 16.1, *)
public struct NowPlayingLiveActivityView: View {
    let context: ActivityViewContext<NowPlayingActivityAttributes>
    
    public var body: some View {
        HStack {
            Image(systemName: "music.note")
                .foregroundColor(.pink)
            VStack(alignment: .leading) {
                Text(context.state.title)
                    .font(.headline)
                Text(context.state.artist)
                    .font(.caption)
                    .foregroundColor(.secondary)
                ProgressView(value: context.state.progress)
                    .tint(.pink)
            }
        }
        .padding()
        .activityBackgroundTint(Color.black.opacity(0.1))
    }
}

// MARK: - Flight Activity
public struct FlightActivityAttributes: ActivityAttributes {
    public typealias FlightStatus = ContentState
    
    public struct ContentState: Codable, Hashable {
        public var gate: String
        public var status: String
        public var departureTime: Date
        public var delay: TimeInterval
        
        public init(gate: String, status: String, departureTime: Date, delay: TimeInterval) {
            self.gate = gate
            self.status = status
            self.departureTime = departureTime
            self.delay = delay
        }
    }
    
    public var flightNumber: String
    public var destination: String
    
    public init(flightNumber: String, destination: String) {
        self.flightNumber = flightNumber
        self.destination = destination
    }
}

@available(iOS 16.1, *)
public struct FlightLiveActivityView: View {
    let context: ActivityViewContext<FlightActivityAttributes>
    
    public var body: some View {
        HStack {
            Image(systemName: "airplane")
                .foregroundColor(.blue)
            VStack(alignment: .leading) {
                Text("\(context.attributes.flightNumber) → \(context.attributes.destination)")
                    .font(.headline)
                Text("Gate \(context.state.gate) • \(context.state.status)")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
        }
        .padding()
        .activityBackgroundTint(Color.black.opacity(0.1))
    }
}

// MARK: - Parking Activity
public struct ParkingActivityAttributes: ActivityAttributes {
    public typealias ParkingStatus = ContentState
    
    public struct ContentState: Codable, Hashable {
        public var spotId: String
        public var remainingTime: TimeInterval
        public var level: String
        
        public init(spotId: String, remainingTime: TimeInterval, level: String) {
            self.spotId = spotId
            self.remainingTime = remainingTime
            self.level = level
        }
    }
    
    public var lotName: String
    
    public init(lotName: String) {
        self.lotName = lotName
    }
}

@available(iOS 16.1, *)
public struct ParkingLiveActivityView: View {
    let context: ActivityViewContext<ParkingActivityAttributes>
    
    public var body: some View {
        HStack {
            Image(systemName: "p.square.fill")
                .foregroundColor(.purple)
            VStack(alignment: .leading) {
                Text(context.attributes.lotName)
                    .font(.headline)
                Text("Spot \(context.state.spotId) • Level \(context.state.level)")
                    .font(.caption)
                    .foregroundColor(.secondary)
                Text("\(Int(context.state.remainingTime))s left")
                    .font(.caption)
            }
        }
        .padding()
        .activityBackgroundTint(Color.black.opacity(0.1))
    }
}

// MARK: - Order Activity
public struct OrderActivityAttributes: ActivityAttributes {
    public typealias OrderStatus = ContentState
    
    public struct ContentState: Codable, Hashable {
        public var status: String
        public var estimatedTime: Date
        public var itemCount: Int
        
        public init(status: String, estimatedTime: Date, itemCount: Int) {
            self.status = status
            self.estimatedTime = estimatedTime
            self.itemCount = itemCount
        }
    }
    
    public var orderId: String
    public var restaurantName: String
    
    public init(orderId: String, restaurantName: String) {
        self.orderId = orderId
        self.restaurantName = restaurantName
    }
}

@available(iOS 16.1, *)
public struct OrderLiveActivityView: View {
    let context: ActivityViewContext<OrderActivityAttributes>
    
    public var body: some View {
        HStack {
            Image(systemName: "bag.fill")
                .foregroundColor(.orange)
            VStack(alignment: .leading) {
                Text(context.attributes.restaurantName)
                    .font(.headline)
                Text("\(context.state.itemCount) items • \(context.state.status)")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
        }
        .padding()
        .activityBackgroundTint(Color.black.opacity(0.1))
    }
}

// MARK: - Meeting Activity
public struct MeetingActivityAttributes: ActivityAttributes {
    public typealias MeetingStatus = ContentState
    
    public struct ContentState: Codable, Hashable {
        public var participantCount: Int
        public var isMuted: Bool
        public var duration: TimeInterval
        
        public init(participantCount: Int, isMuted: Bool, duration: TimeInterval) {
            self.participantCount = participantCount
            self.isMuted = isMuted
            self.duration = duration
        }
    }
    
    public var meetingTitle: String
    public var organizerName: String
    
    public init(meetingTitle: String, organizerName: String) {
        self.meetingTitle = meetingTitle
        self.organizerName = organizerName
    }
}

@available(iOS 16.1, *)
public struct MeetingLiveActivityView: View {
    let context: ActivityViewContext<MeetingActivityAttributes>
    
    public var body: some View {
        HStack {
            Image(systemName: "person.2.fill")
                .foregroundColor(.indigo)
            VStack(alignment: .leading) {
                Text(context.attributes.meetingTitle)
                    .font(.headline)
                Text("\(context.attributes.organizerName) • \(context.state.participantCount) people")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
        }
        .padding()
        .activityBackgroundTint(Color.black.opacity(0.1))
    }
}

// MARK: - Live Activity Manager
@available(iOS 16.1, *)
public class LiveActivityManager {
    public static let shared = LiveActivityManager()
    private init() {}
    
    public func startActivity<T: ActivityAttributes>(_ attributes: T, contentState: T.ContentState) async -> Activity<T>? {
        do {
            let activity = try Activity<T>.request(
                attributes: attributes,
                contentState: contentState,
                pushType: nil
            )
            return activity
        } catch {
            return nil
        }
    }
    
    public func updateActivity<T: ActivityAttributes>(_ activity: Activity<T>, contentState: T.ContentState) async {
        await activity.update(using: contentState)
    }
    
    public func endActivity<T: ActivityAttributes>(_ activity: Activity<T>, contentState: T.ContentState) async {
        await activity.end(using: contentState, dismissalPolicy: .default)
    }
}
