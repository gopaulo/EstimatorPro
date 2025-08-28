import SwiftUI
import ARKit
import RealityKit

class LiDARManager: NSObject, ObservableObject {
    @Published var isSupported = false
    @Published var currentDistance: Double = 0.0
    @Published var isMeasuring = false
    @Published var measurements: [Double] = []
    @Published var errorMessage: String?
    
    private var arSession: ARSession?
    private var configuration: ARWorldTrackingConfiguration?
    
    override init() {
        super.init()
        checkLiDARSupport()
    }
    
    func checkLiDARSupport() {
        if ARWorldTrackingConfiguration.supportsSceneReconstruction(.mesh) {
            isSupported = true
            setupARSession()
        } else {
            isSupported = false
            errorMessage = "LiDAR is not available on this device"
        }
    }
    
    private func setupARSession() {
        configuration = ARWorldTrackingConfiguration()
        configuration?.sceneReconstruction = .mesh
        configuration?.frameSemantics = .sceneDepth
        
        arSession = ARSession()
        arSession?.delegate = self
    }
    
    func startMeasuring() {
        guard isSupported, let configuration = configuration else { return }
        
        isMeasuring = true
        measurements.removeAll()
        arSession?.run(configuration)
    }
    
    func stopMeasuring() {
        isMeasuring = false
        arSession?.pause()
    }
    
    func captureMeasurement() {
        measurements.append(currentDistance)
    }
    
    func clearMeasurements() {
        measurements.removeAll()
    }
    
    func getAverageDistance() -> Double {
        guard !measurements.isEmpty else { return 0.0 }
        return measurements.reduce(0, +) / Double(measurements.count)
    }
}

extension LiDARManager: ARSessionDelegate {
    func session(_ session: ARSession, didUpdate frame: ARFrame) {
        guard isMeasuring else { return }
        
        // Get the center point of the screen
        let center = CGPoint(x: frame.camera.imageResolution.width / 2,
                           y: frame.camera.imageResolution.height / 2)
        
        // Convert to normalized coordinates
        let normalizedPoint = CGPoint(x: center.x / frame.camera.imageResolution.width,
                                    y: center.y / frame.camera.imageResolution.height)
        
        // Get depth at this point
        if let depthMap = frame.sceneDepth?.depthMap {
            let depth = getDepthAtPoint(normalizedPoint, depthMap: depthMap)
            DispatchQueue.main.async {
                self.currentDistance = depth
            }
        }
    }
    
    private func getDepthAtPoint(_ point: CGPoint, depthMap: CVPixelBuffer) -> Double {
        CVPixelBufferLockBaseAddress(depthMap, .readOnly)
        defer { CVPixelBufferUnlockBaseAddress(depthMap, .readOnly) }
        
        let width = CVPixelBufferGetWidth(depthMap)
        let height = CVPixelBufferGetHeight(depthMap)
        
        let x = Int(point.x * CGFloat(width))
        let y = Int(point.y * CGFloat(height))
        
        guard x >= 0 && x < width && y >= 0 && y < height else { return 0.0 }
        
        let baseAddress = CVPixelBufferGetBaseAddress(depthMap)
        let bytesPerRow = CVPixelBufferGetBytesPerRow(depthMap)
        
        let pixelPointer = baseAddress?.advanced(by: y * bytesPerRow + x * MemoryLayout<Float32>.size)
        let depth = pixelPointer?.assumingMemoryBound(to: Float32.self).pointee ?? 0.0
        
        return Double(depth)
    }
    
    func session(_ session: ARSession, didFailWithError error: Error) {
        DispatchQueue.main.async {
            self.errorMessage = "AR Session failed: \(error.localizedDescription)"
        }
    }
}

// MARK: - LiDAR Measurement View
struct LiDARMeasurementView: View {
    @ObservedObject var liDARManager: LiDARManager
    
    var body: some View {
        VStack(spacing: 20) {
            if liDARManager.isSupported {
                VStack {
                    Text("Current Distance")
                        .font(.headline)
                    
                    Text("\(liDARManager.currentDistance, specifier: "%.2f") meters")
                        .font(.largeTitle)
                        .fontWeight(.bold)
                        .foregroundColor(.blue)
                    
                    HStack {
                        Button(action: {
                            if liDARManager.isMeasuring {
                                liDARManager.stopMeasuring()
                            } else {
                                liDARManager.startMeasuring()
                            }
                        }) {
                            Text(liDARManager.isMeasuring ? "Stop" : "Start")
                                .font(.headline)
                                .foregroundColor(.white)
                                .padding()
                                .background(liDARManager.isMeasuring ? Color.red : Color.green)
                                .cornerRadius(10)
                        }
                        
                        Button(action: {
                            liDARManager.captureMeasurement()
                        }) {
                            Text("Capture")
                                .font(.headline)
                                .foregroundColor(.white)
                                .padding()
                                .background(Color.blue)
                                .cornerRadius(10)
                        }
                        .disabled(!liDARManager.isMeasuring)
                    }
                    
                    if !liDARManager.measurements.isEmpty {
                        VStack {
                            Text("Measurements")
                                .font(.headline)
                            
                            ScrollView {
                                LazyVStack {
                                    ForEach(Array(liDARManager.measurements.enumerated()), id: \.offset) { index, measurement in
                                        HStack {
                                            Text("\(index + 1).")
                                            Text("\(measurement, specifier: "%.2f") m")
                                            Spacer()
                                        }
                                        .padding(.horizontal)
                                    }
                                }
                            }
                            .frame(maxHeight: 200)
                            
                            Text("Average: \(liDARManager.getAverageDistance(), specifier: "%.2f") m")
                                .font(.subheadline)
                                .foregroundColor(.secondary)
                            
                            Button("Clear") {
                                liDARManager.clearMeasurements()
                            }
                            .foregroundColor(.red)
                        }
                    }
                }
            } else {
                VStack {
                    Image(systemName: "exclamationmark.triangle")
                        .font(.largeTitle)
                        .foregroundColor(.orange)
                    
                    Text("LiDAR Not Available")
                        .font(.headline)
                    
                    Text("This device doesn't support LiDAR measurements. You can still use manual measurements.")
                        .font(.body)
                        .multilineTextAlignment(.center)
                        .foregroundColor(.secondary)
                }
            }
            
            if let errorMessage = liDARManager.errorMessage {
                Text(errorMessage)
                    .foregroundColor(.red)
                    .font(.caption)
            }
        }
        .padding()
    }
}
