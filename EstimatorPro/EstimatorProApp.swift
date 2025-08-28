import SwiftUI

@main
struct EstimatorProApp: App {
    @StateObject private var projectManager = ProjectManager()
    @StateObject private var cameraManager = CameraManager()
    @StateObject private var liDARManager = LiDARManager()
    @StateObject private var imageAnalyzer = ImageAnalyzer()
    
    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(projectManager)
                .environmentObject(cameraManager)
                .environmentObject(liDARManager)
                .environmentObject(imageAnalyzer)
                .preferredColorScheme(.light)
        }
    }
}
