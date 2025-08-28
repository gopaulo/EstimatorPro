import SwiftUI
import AVFoundation
import ARKit
import Vision
import CoreImage

struct SmartCameraView: View {
    @EnvironmentObject var liDARManager: LiDARManager
    @EnvironmentObject var imageAnalyzer: ImageAnalyzer
    @Environment(\.presentationMode) var presentationMode
    
    @State private var isAnalyzing = false
    @State private var detectedWalls: [RealDetectedWall] = []
    @State private var currentDistance: Double = 0.0
    @State private var showingAnalysis = false
    @State private var capturedImage: UIImage?
    @State private var analysisMessage = "Point camera at a wall to start"
    @State private var showGrid = true
    @State private var gridDensity: GridDensity = .normal
    @State private var focusMode: FocusMode = .auto
    @State private var capturedWalls: [RealDetectedWall] = []
    @State private var totalSquareFootage: Double = 0.0
    @State private var showingWallSummary = false

    
    var body: some View {
        NavigationView {
            ZStack {
                // Camera Preview with Analysis
                SmartCameraPreviewView(
                    detectedWalls: $detectedWalls,
                    currentDistance: $currentDistance,
                    isAnalyzing: $isAnalyzing,
                    analysisMessage: $analysisMessage,
                    showGrid: $showGrid,
                    gridDensity: $gridDensity,
                    focusMode: $focusMode,
                    onCaptureRequest: {
                        // This will be handled by the Coordinator
                    }
                )

                .ignoresSafeArea()
                
                // Analysis Overlay
                VStack {
                    // Top Info Bar
                    HStack {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Smart Analysis")
                                .font(.headline)
                                .foregroundColor(.white)
                            
                            Text("Distance: \(String(format: "%.2f", currentDistance))m")
                                .font(.caption)
                                .foregroundColor(.white.opacity(0.8))
                        }
                        
                        Spacer()
                        
                        // Analysis Status
                        HStack(spacing: 8) {
                            Circle()
                                .fill(isAnalyzing ? Color.green : Color.red)
                                .frame(width: 8, height: 8)
                            
                            Text(isAnalyzing ? "Analyzing..." : "Ready")
                                .font(.caption)
                                .foregroundColor(.white)
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(Color.black.opacity(0.6))
                        .cornerRadius(12)
                        
                        // Camera Controls
                        HStack(spacing: 12) {
                            // Grid Toggle
                            Button(action: {
                                showGrid.toggle()
                            }) {
                                Image(systemName: showGrid ? "grid" : "grid.slash")
                                    .font(.caption)
                                    .foregroundColor(.white)
                                    .frame(width: 32, height: 32)
                                    .background(Color.black.opacity(0.6))
                                    .clipShape(Circle())
                            }
                            
                            // Grid Density
                            Button(action: {
                                cycleGridDensity()
                            }) {
                                Text(gridDensity.rawValue)
                                    .font(.caption2)
                                    .foregroundColor(.white)
                                    .frame(width: 32, height: 32)
                                    .background(Color.black.opacity(0.6))
                                    .clipShape(Circle())
                            }
                            
                            // Focus Mode
                            Button(action: {
                                cycleFocusMode()
                            }) {
                                Image(systemName: focusMode.icon)
                                    .font(.caption)
                                    .foregroundColor(.white)
                                    .frame(width: 32, height: 32)
                                    .background(Color.black.opacity(0.6))
                                    .clipShape(Circle())
                            }
                        }
                    }
                    .padding()
                    .background(
                        LinearGradient(
                            gradient: Gradient(colors: [Color.black.opacity(0.7), Color.clear]),
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    
                    Spacer()
                    
                    // Analysis Message
                    if !analysisMessage.isEmpty {
                        Text(analysisMessage)
                            .font(.caption)
                            .foregroundColor(.white)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 8)
                            .background(Color.black.opacity(0.6))
                            .cornerRadius(8)
                            .padding(.bottom, 20)
                    }
                    
                    // Bottom Controls
                    VStack(spacing: 20) {
                        // Analysis Results
                        if !detectedWalls.isEmpty {
                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 12) {
                                    ForEach(detectedWalls, id: \.id) { wall in
                                        RealWallAnalysisCard(wall: wall)
                                    }
                                }
                                .padding(.horizontal)
                            }
                            .frame(height: 80)
                        }
                        
                        // Camera Controls
                        HStack(spacing: 60) {
                            // Cancel Button
                            Button(action: {
                                presentationMode.wrappedValue.dismiss()
                            }) {
                                Image(systemName: "xmark")
                                    .font(.title2)
                                    .foregroundColor(.white)
                                    .frame(width: 60, height: 60)
                                    .background(Color.black.opacity(0.6))
                                    .clipShape(Circle())
                            }
                            
                            // Capture & Analyze Button
                            Button(action: {
                                // This will be handled by the Coordinator
                            }) {
                                Circle()
                                    .fill(Color.white)
                                    .frame(width: 80, height: 80)
                                    .overlay(
                                        Circle()
                                            .stroke(Color.black, lineWidth: 4)
                                            .frame(width: 70, height: 70)
                                    )
                                    .overlay(
                                        Image(systemName: isAnalyzing ? "brain.head.profile" : "camera.fill")
                                            .font(.title2)
                                            .foregroundColor(.black)
                                    )
                            }
                            
                            // Analysis Results Button
                            Button(action: {
                                showingAnalysis = true
                            }) {
                                Image(systemName: "chart.bar.fill")
                                    .font(.title2)
                                    .foregroundColor(.white)
                                    .frame(width: 60, height: 60)
                                    .background(Color.black.opacity(0.6))
                                    .clipShape(Circle())
                            }
                            .disabled(detectedWalls.isEmpty)
                            
                            // Add to Project Button (if we have detected walls)
                            if !detectedWalls.isEmpty {
                                Button(action: {
                                    addWallToProject()
                                }) {
                                    Image(systemName: "plus.circle.fill")
                                        .font(.title2)
                                        .foregroundColor(.white)
                                        .frame(width: 60, height: 60)
                                        .background(Color.green.opacity(0.8))
                                        .clipShape(Circle())
                                }
                            }
                            
                            // View Summary Button
                            if !capturedWalls.isEmpty {
                                Button(action: {
                                    showingWallSummary = true
                                }) {
                                    Image(systemName: "list.bullet.circle.fill")
                                        .font(.title2)
                                        .foregroundColor(.white)
                                        .frame(width: 60, height: 60)
                                        .background(Color.blue.opacity(0.8))
                                        .clipShape(Circle())
                                }
                            }
                        }
                        .padding(.bottom, 50)
                        .padding(.horizontal, 20)
                    }
                }
            }
            .navigationBarHidden(true)
        }
        .sheet(isPresented: $showingAnalysis) {
            RealAnalysisResultsView(
                detectedWalls: detectedWalls,
                capturedImage: capturedImage
            )
        }
        .sheet(isPresented: $showingWallSummary) {
            WallSummaryView(
                capturedWalls: capturedWalls,
                totalSquareFootage: totalSquareFootage
            )
        }
    }
    

    

    

    
    private func analyzeImageWithVision(image: UIImage, completion: @escaping ([RealDetectedFeature]) -> Void) {
        guard let cgImage = image.cgImage else {
            completion([])
            return
        }
        
        let requestHandler = VNImageRequestHandler(cgImage: cgImage, options: [:])
        
        // Create rectangle detection request for architectural features
        let rectangleRequest = VNDetectRectanglesRequest { request, error in
            self.processRectangleDetection(request: request, completion: completion)
        }
        
        // Configure rectangle detection for architectural features
        rectangleRequest.minimumAspectRatio = 0.1
        rectangleRequest.maximumAspectRatio = 10.0
        rectangleRequest.minimumSize = 0.01
        rectangleRequest.maximumObservations = 20
        rectangleRequest.quadratureTolerance = 20
        rectangleRequest.minimumConfidence = 0.3
        
        do {
            try requestHandler.perform([rectangleRequest])
        } catch {
            print("Vision analysis failed: \(error)")
            completion([])
        }
    }
    
    private func processRectangleDetection(request: VNRequest, completion: @escaping ([RealDetectedFeature]) -> Void) {
        guard let results = request.results as? [VNRectangleObservation] else {
            completion([])
            return
        }
        
        var detectedFeatures: [RealDetectedFeature] = []
        
        for observation in results {
            let confidence = Double(observation.confidence)
            
            // Convert normalized coordinates to actual dimensions
            let imageWidth = capturedImage?.size.width ?? 1000
            let imageHeight = capturedImage?.size.height ?? 1000
            
            let featureWidth = Double(observation.boundingBox.width * imageWidth)
            let featureHeight = Double(observation.boundingBox.height * imageHeight)
            let xPosition = Double(observation.boundingBox.minX)
            let yPosition = Double(observation.boundingBox.minY)
            
            // Classify the detected rectangle based on its properties
            let featureType = classifyFeature(width: featureWidth, height: featureHeight, confidence: confidence)
            
            let feature = RealDetectedFeature(
                type: featureType,
                position: determinePosition(yPosition: yPosition, height: featureHeight, imageHeight: imageHeight),
                width: featureWidth / 100.0, // Convert to meters (approximate)
                height: featureHeight / 100.0, // Convert to meters (approximate)
                xPosition: xPosition,
                yPosition: yPosition
            )
            
            detectedFeatures.append(feature)
        }
        
        completion(detectedFeatures)
    }
    
    private func classifyFeature(width: Double, height: Double, confidence: Double) -> FeatureType {
        let aspectRatio = width / height
        
        // Door classification (typically taller than wide)
        if aspectRatio < 0.8 && height > 150 {
            return .door
        }
        
        // Window classification (typically wider than tall, but not too wide)
        if aspectRatio > 0.8 && aspectRatio < 2.0 && width > 80 && height > 60 {
            return .window
        }
        
        // Siding classification (very wide rectangles)
        if aspectRatio > 3.0 {
            return .siding
        }
        
        // Trim classification (narrow rectangles)
        if width < 50 || height < 30 {
            return .trim
        }
        
        // Default to window if uncertain
        return .window
    }
    
    private func determinePosition(yPosition: Double, height: Double, imageHeight: Double) -> FeaturePosition {
        let normalizedY = yPosition / imageHeight
        
        if normalizedY < 0.33 {
            return .top
        } else if normalizedY < 0.66 {
            return .middle
        } else {
            return .bottom
        }
    }
    
    private func processDetectedFeatures(_ features: [RealDetectedFeature]) {
        // Calculate wall dimensions based on LiDAR distance and detected features
        let wallWidth = calculateWallWidth(from: features)
        let wallHeight = calculateWallHeight(from: features)
        
        // Create wall with detected features
        let wall = RealDetectedWall(
            id: UUID(),
            width: wallWidth,
            height: wallHeight,
            distance: currentDistance,
            confidence: 0.85, // High confidence when using real detection
            features: features
        )
        
        detectedWalls = [wall]
        analysisMessage = "Wall detected: \(String(format: "%.1f", wallWidth))m × \(String(format: "%.1f", wallHeight))m"
    }
    
    private func calculateWallWidth(from features: [RealDetectedFeature]) -> Double {
        guard !features.isEmpty else { return currentDistance * 2.0 }
        
        // Calculate wall width based on feature positions and LiDAR distance
        let maxX = features.map { $0.xPosition + $0.width }.max() ?? 1.0
        let minX = features.map { $0.xPosition }.min() ?? 0.0
        
        let featureSpan = maxX - minX
        let wallWidth = featureSpan * currentDistance * 1.5 // Scale based on distance
        
        return max(wallWidth, currentDistance * 1.5) // Minimum wall width
    }
    
    private func calculateWallHeight(from features: [RealDetectedFeature]) -> Double {
        guard !features.isEmpty else { return currentDistance * 1.5 }
        
        // Calculate wall height based on feature positions and LiDAR distance
        let maxY = features.map { $0.yPosition + $0.height }.max() ?? 1.0
        let minY = features.map { $0.yPosition }.min() ?? 0.0
        
        let featureSpan = maxY - minY
        let wallHeight = featureSpan * currentDistance * 1.2 // Scale based on distance
        
        return max(wallHeight, currentDistance * 1.2) // Minimum wall height
    }
    
    private func addWallToProject() {
        guard !detectedWalls.isEmpty else { return }
        
        // Add the detected wall to our captured walls
        capturedWalls.append(contentsOf: detectedWalls)
        
        // Calculate total square footage
        updateTotalSquareFootage()
        
        // Clear current detection for next capture
        detectedWalls = []
        capturedImage = nil
        
        analysisMessage = "Wall added! Capture another wall or view summary."
    }
    
    private func updateTotalSquareFootage() {
        totalSquareFootage = capturedWalls.reduce(0.0) { total, wall in
            let wallArea = wall.width * wall.height
            
            // Subtract areas of features that don't need painting
            let featureArea = wall.features.reduce(0.0) { featureTotal, feature in
                switch feature.type {
                case .door, .window:
                    return featureTotal + (feature.width * feature.height)
                case .siding, .trim, .other:
                    return featureTotal // These need painting, don't subtract
                }
            }
            
            return total + (wallArea - featureArea)
        }
    }
    
    private func cycleGridDensity() {
        switch gridDensity {
        case .fine:
            gridDensity = .normal
        case .normal:
            gridDensity = .coarse
        case .coarse:
            gridDensity = .fine
        }
    }
    
    private func cycleFocusMode() {
        switch focusMode {
        case .auto:
            focusMode = .manual
        case .manual:
            focusMode = .continuous
        case .continuous:
            focusMode = .auto
        }
    }
}

// MARK: - Wall Summary View
struct WallSummaryView: View {
    let capturedWalls: [RealDetectedWall]
    let totalSquareFootage: Double
    @Environment(\.presentationMode) var presentationMode
    
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 20) {
                    // Summary Header
                    VStack(spacing: 10) {
                        Text("Wall Capture Summary")
                            .font(.title2)
                            .fontWeight(.bold)
                        
                        Text("\(capturedWalls.count) walls captured")
                            .font(.headline)
                            .foregroundColor(.secondary)
                        
                        // Total Square Footage
                        VStack(spacing: 5) {
                            Text("Total Paintable Area")
                                .font(.subheadline)
                                .foregroundColor(.secondary)
                            
                            Text("\(String(format: "%.1f", totalSquareFootage)) sq ft")
                                .font(.title)
                                .fontWeight(.bold)
                                .foregroundColor(.blue)
                        }
                        .padding()
                        .background(Color.blue.opacity(0.1))
                        .cornerRadius(10)
                    }
                    
                    // Individual Wall Details
                    ForEach(Array(capturedWalls.enumerated()), id: \.element.id) { index, wall in
                        WallSummaryCard(wall: wall, index: index + 1)
                    }
                    
                    // Action Buttons
                    VStack(spacing: 15) {
                        Button(action: {
                            // Save to project
                            presentationMode.wrappedValue.dismiss()
                        }) {
                            HStack {
                                Image(systemName: "checkmark.circle.fill")
                                Text("Save to Project")
                            }
                            .font(.headline)
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(Color.green)
                            .cornerRadius(10)
                        }
                        
                        Button(action: {
                            // Continue capturing
                            presentationMode.wrappedValue.dismiss()
                        }) {
                            HStack {
                                Image(systemName: "camera.fill")
                                Text("Continue Capturing")
                            }
                            .font(.headline)
                            .foregroundColor(.blue)
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(Color.blue.opacity(0.1))
                            .cornerRadius(10)
                        }
                    }
                }
                .padding()
            }
            .navigationTitle("Summary")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") {
                        presentationMode.wrappedValue.dismiss()
                    }
                }
            }
        }
    }
}

struct WallSummaryCard: View {
    let wall: RealDetectedWall
    let index: Int
    
    var wallArea: Double {
        let totalArea = wall.width * wall.height
        let featureArea = wall.features.reduce(0.0) { total, feature in
            switch feature.type {
            case .door, .window:
                return total + (feature.width * feature.height)
            case .siding, .trim, .other:
                return total
            }
        }
        return totalArea - featureArea
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Wall \(index)")
                    .font(.headline)
                    .fontWeight(.semibold)
                
                Spacer()
                
                Text("\(String(format: "%.1f", wallArea)) sq ft")
                    .font(.subheadline)
                    .fontWeight(.semibold)
                    .foregroundColor(.blue)
            }
            
            Text("\(String(format: "%.1f", wall.width))m × \(String(format: "%.1f", wall.height))m")
                .font(.subheadline)
                .foregroundColor(.secondary)
            
            if !wall.features.isEmpty {
                Text("Features: \(wall.features.count)")
                    .font(.caption)
                    .foregroundColor(.secondary)
                
                // Feature list
                LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 2), spacing: 5) {
                    ForEach(wall.features) { feature in
                        HStack {
                            Image(systemName: iconForFeature(feature.type))
                                .foregroundColor(colorForFeature(feature.type))
                            Text(feature.type.rawValue.capitalized)
                                .font(.caption)
                        }
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(colorForFeature(feature.type).opacity(0.1))
                        .cornerRadius(5)
                    }
                }
            }
        }
        .padding()
        .background(Color.gray.opacity(0.05))
        .cornerRadius(10)
    }
    
    private func iconForFeature(_ type: FeatureType) -> String {
        switch type {
        case .door: return "door.left.hand.open"
        case .window: return "window.vertical"
        case .siding: return "rectangle.grid.3x3"
        case .trim: return "rectangle.dashed"
        case .other: return "questionmark.circle"
        }
    }
    
    private func colorForFeature(_ type: FeatureType) -> Color {
        switch type {
        case .door: return .orange
        case .window: return .cyan
        case .siding: return .yellow
        case .trim: return .gray
        case .other: return .purple
        }
    }
}

// MARK: - Camera Control Enums
enum GridDensity: String, CaseIterable {
    case fine = "F"
    case normal = "N"
    case coarse = "C"
    
    var lineCount: Int {
        switch self {
        case .fine: return 20
        case .normal: return 10
        case .coarse: return 5
        }
    }
}

enum FocusMode: CaseIterable {
    case auto
    case manual
    case continuous
    
    var icon: String {
        switch self {
        case .auto: return "camera.filters"
        case .manual: return "hand.tap"
        case .continuous: return "camera.metering.center"
        }
    }
    
    var description: String {
        switch self {
        case .auto: return "Auto Focus"
        case .manual: return "Manual Focus"
        case .continuous: return "Continuous Focus"
        }
    }
}

// MARK: - Smart Camera Preview View
struct SmartCameraPreviewView: UIViewControllerRepresentable {
    @Binding var detectedWalls: [RealDetectedWall]
    @Binding var currentDistance: Double
    @Binding var isAnalyzing: Bool
    @Binding var analysisMessage: String
    @Binding var showGrid: Bool
    @Binding var gridDensity: GridDensity
    @Binding var focusMode: FocusMode
    
    // Add callback for capture
    var onCaptureRequest: (() -> Void)?
    
    func makeUIViewController(context: Context) -> RealSmartCameraViewController {
        let controller = RealSmartCameraViewController()
        controller.delegate = context.coordinator
        context.coordinator.viewController = controller
        return controller
    }
    
    func updateUIViewController(_ uiViewController: RealSmartCameraViewController, context: Context) {
        uiViewController.detectedWalls = detectedWalls
        uiViewController.isAnalyzing = isAnalyzing
        uiViewController.analysisMessage = analysisMessage
        uiViewController.showGrid = showGrid
        uiViewController.gridDensity = gridDensity
        uiViewController.focusMode = focusMode
    }
    
    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }
    
    class Coordinator: NSObject {
        let parent: SmartCameraPreviewView
        weak var viewController: RealSmartCameraViewController?
        
        init(_ parent: SmartCameraPreviewView) {
            self.parent = parent
        }
        
        func requestCapture() {
            print("Capture requested from Coordinator")
            // Call the capture function on the view controller
            viewController?.captureAndAnalyze()
            parent.onCaptureRequest?()
        }
        
        func updateDistance(_ distance: Double) {
            parent.currentDistance = distance
        }
        
        func updateAnalysisMessage(_ message: String) {
            parent.analysisMessage = message
        }
    }
}

class RealSmartCameraViewController: UIViewController, ARSessionDelegate {
    var arSession: ARSession?
    var previewLayer: ARSCNView?
    var delegate: SmartCameraPreviewView.Coordinator?
    
    var detectedWalls: [RealDetectedWall] = [] {
        didSet {
            updateOverlays()
        }
    }
    
    var isAnalyzing: Bool = false {
        didSet {
            updateAnalysisOverlay()
        }
    }
    
    var analysisMessage: String = "" {
        didSet {
            updateAnalysisOverlay()
        }
    }
    
    var showGrid: Bool = true {
        didSet {
            updateGridOverlay()
        }
    }
    
    var gridDensity: GridDensity = .normal {
        didSet {
            updateGridOverlay()
        }
    }
    
    var focusMode: FocusMode = .auto {
        didSet {
            updateFocusMode()
        }
    }
    
    private var isFallbackMode = false
    private var capturedImage: UIImage?
    private var currentDistance: Double = 2.0 // Default distance in meters
    
    override func viewDidLoad() {
        super.viewDidLoad()
        setupARSession()
        setupPreviewLayer()
    }
    
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        // Ensure session is running when view appears
        if arSession == nil {
            setupARSession()
        }
    }
    
    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        // Properly pause AR session
        arSession?.pause()
    }
    
    override func viewDidDisappear(_ animated: Bool) {
        super.viewDidDisappear(animated)
        // Clean up session completely
        arSession?.pause()
        arSession = nil
    }
    
    deinit {
        // Ensure session is paused before deallocation
        arSession?.pause()
    }
    
    func captureAndAnalyze() {
        isAnalyzing = true
        analysisMessage = "Capturing and analyzing..."
        
        // Capture current frame from AR session
        guard let arSession = arSession else {
            analysisMessage = "Camera not available"
            isAnalyzing = false
            return
        }
        
        // Get the current frame
        guard let currentFrame = arSession.currentFrame else {
            analysisMessage = "No camera frame available - move camera around"
            isAnalyzing = false
            return
        }
        
        // Convert AR frame to UIImage
        let image = convertARFrameToUIImage(currentFrame)
        if let image = image {
            capturedImage = image
            analysisMessage = "Image captured - analyzing features..."
            performRealAnalysis()
        } else {
            analysisMessage = "Failed to capture image - try again"
        }
        
        isAnalyzing = false
    }
    
    private func convertARFrameToUIImage(_ frame: ARFrame) -> UIImage? {
        let pixelBuffer = frame.capturedImage
        let ciImage = CIImage(cvPixelBuffer: pixelBuffer)
        let context = CIContext()
        
        guard let cgImage = context.createCGImage(ciImage, from: ciImage.extent) else {
            return nil
        }
        
        return UIImage(cgImage: cgImage)
    }
    
    private func performRealAnalysis() {
        // Use Vision framework for real feature detection
        guard let currentImage = capturedImage else { 
            analysisMessage = "No image captured for analysis"
            return 
        }
        
        analysisMessage = "Analyzing image features..."
        
        // Analyze the image using Vision framework
        analyzeImageWithVision(image: currentImage) { detectedFeatures in
            DispatchQueue.main.async {
                self.processDetectedFeatures(detectedFeatures)
            }
        }
    }
    
    private func analyzeImageWithVision(image: UIImage, completion: @escaping ([RealDetectedFeature]) -> Void) {
        guard let cgImage = image.cgImage else {
            completion([])
            return
        }
        
        let requestHandler = VNImageRequestHandler(cgImage: cgImage, options: [:])
        
        // Create rectangle detection request for architectural features
        let rectangleRequest = VNDetectRectanglesRequest { request, error in
            self.processRectangleDetection(request: request, completion: completion)
        }
        
        // Configure rectangle detection for architectural features
        rectangleRequest.minimumAspectRatio = 0.1
        rectangleRequest.maximumAspectRatio = 10.0
        rectangleRequest.minimumSize = 0.01
        rectangleRequest.maximumObservations = 20
        rectangleRequest.quadratureTolerance = 20
        rectangleRequest.minimumConfidence = 0.3
        
        do {
            try requestHandler.perform([rectangleRequest])
        } catch {
            print("Vision analysis failed: \(error)")
            completion([])
        }
    }
    
    private func processRectangleDetection(request: VNRequest, completion: @escaping ([RealDetectedFeature]) -> Void) {
        guard let results = request.results as? [VNRectangleObservation] else {
            completion([])
            return
        }
        
        var detectedFeatures: [RealDetectedFeature] = []
        
        for observation in results {
            let confidence = Double(observation.confidence)
            
            // Convert normalized coordinates to actual dimensions
            let imageWidth = capturedImage?.size.width ?? 1000
            let imageHeight = capturedImage?.size.height ?? 1000
            
            let featureWidth = Double(observation.boundingBox.width * imageWidth)
            let featureHeight = Double(observation.boundingBox.height * imageHeight)
            let xPosition = Double(observation.boundingBox.minX)
            let yPosition = Double(observation.boundingBox.minY)
            
            // Classify the detected rectangle based on its properties
            let featureType = classifyFeature(width: featureWidth, height: featureHeight, confidence: confidence)
            
            let feature = RealDetectedFeature(
                type: featureType,
                position: determinePosition(yPosition: yPosition, height: featureHeight, imageHeight: imageHeight),
                width: featureWidth / 100.0, // Convert to meters (approximate)
                height: featureHeight / 100.0, // Convert to meters (approximate)
                xPosition: xPosition,
                yPosition: yPosition
            )
            
            detectedFeatures.append(feature)
        }
        
        completion(detectedFeatures)
    }
    
    private func classifyFeature(width: Double, height: Double, confidence: Double) -> FeatureType {
        let aspectRatio = width / height
        
        // Door classification (typically taller than wide)
        if aspectRatio < 0.8 && height > 150 {
            return .door
        }
        
        // Window classification (typically wider than tall, but not too wide)
        if aspectRatio > 0.8 && aspectRatio < 2.0 && width > 80 && height > 60 {
            return .window
        }
        
        // Siding classification (very wide rectangles)
        if aspectRatio > 3.0 {
            return .siding
        }
        
        // Trim classification (narrow rectangles)
        if width < 50 || height < 30 {
            return .trim
        }
        
        // Default to other for unrecognized features
        return .other
    }
    
    private func determinePosition(yPosition: Double, height: Double, imageHeight: Double) -> FeaturePosition {
        let centerY = yPosition + (height / 2)
        let normalizedY = centerY / imageHeight
        
        if normalizedY < 0.33 {
            return .top
        } else if normalizedY > 0.67 {
            return .bottom
        } else {
            return .middle
        }
    }
    
    private func processDetectedFeatures(_ detectedFeatures: [RealDetectedFeature]) {
        var detectedWalls: [RealDetectedWall] = []
        
        for feature in detectedFeatures {
            // Create a wall containing this feature
            let wall = RealDetectedWall(
                id: UUID(),
                width: calculateWallWidth(from: feature, distance: currentDistance),
                height: calculateWallHeight(from: feature, distance: currentDistance),
                distance: currentDistance,
                confidence: 0.8, // Default confidence
                features: [feature]
            )
            
            detectedWalls.append(wall)
        }
        
        // Update the detected walls
        self.detectedWalls = detectedWalls
        
        if detectedWalls.isEmpty {
            analysisMessage = "No walls or features detected"
        } else {
            analysisMessage = "Detected \(detectedWalls.count) wall(s) with features"
        }
    }
    
    private func calculateWallWidth(from feature: RealDetectedFeature, distance: Double) -> Double {
        // Simple calculation based on feature width and distance
        return feature.width * (distance / 2.0)
    }
    
    private func calculateWallHeight(from feature: RealDetectedFeature, distance: Double) -> Double {
        // Simple calculation based on feature height and distance
        return feature.height * (distance / 2.0)
    }
    
    private func setupARSession() {
        // Ensure we don't have multiple sessions
        if arSession != nil {
            arSession?.pause()
            arSession = nil
        }
        
        arSession = ARSession()
        arSession?.delegate = self
        
        // Use a simple configuration to avoid conflicts
        let configuration = ARWorldTrackingConfiguration()
        
        // Start with basic configuration - no depth initially
        configuration.frameSemantics = []
        
        do {
            arSession?.run(configuration, options: [.resetTracking, .removeExistingAnchors])
            
            // Update preview layer session
            if let previewLayer = previewLayer, let arSession = arSession {
                previewLayer.session = arSession
            }
            
            // Update status immediately
            DispatchQueue.main.async {
                self.analysisMessage = "Camera ready - point at a wall"
            }
            
        } catch {
            print("Failed to start AR session: \(error)")
            DispatchQueue.main.async {
                self.analysisMessage = "Camera error - using fallback"
                self.setupFallbackCamera()
            }
        }
    }
    
    private func setupPreviewLayer() {
        previewLayer = ARSCNView(frame: view.bounds)
        // Only set session if it exists
        if let arSession = arSession {
            previewLayer?.session = arSession
        }
        previewLayer?.automaticallyUpdatesLighting = false // Reduce resource usage
        if let previewLayer = previewLayer {
            view.addSubview(previewLayer)
        }
        
        // Add grid overlay
        addGridOverlay()
        
        // Enable depth sensing after a short delay to ensure basic session is stable
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
            self.enableDepthSensing()
        }
    }
    
    private func enableDepthSensing() {
        guard let arSession = arSession else { return }
        
        let configuration = ARWorldTrackingConfiguration()
        configuration.frameSemantics = [.sceneDepth]
        
        do {
            arSession.run(configuration, options: [.resetTracking, .removeExistingAnchors])
            print("Depth sensing enabled")
        } catch {
            print("Failed to enable depth sensing: \(error)")
        }
    }
    
    private func setupFallbackCamera() {
        // Fallback to simple camera if AR fails
        print("Setting up fallback camera")
        isFallbackMode = true
        analysisMessage = "Using fallback camera mode"
        
        // Remove AR preview layer if it exists
        if let previewLayer = previewLayer {
            previewLayer.removeFromSuperview()
        }
        
        // Create a simple camera view without AR
        let cameraView = UIView(frame: view.bounds)
        cameraView.backgroundColor = UIColor.black
        cameraView.tag = 999 // Tag for easy removal
        view.addSubview(cameraView)
        
        // Add a placeholder message
        let label = UILabel()
        label.text = "Camera Mode\nTap to analyze"
        label.textColor = UIColor.white
        label.textAlignment = .center
        label.numberOfLines = 0
        label.frame = CGRect(x: 0, y: 0, width: 200, height: 100)
        label.center = cameraView.center
        cameraView.addSubview(label)
    }
    
    private func addGridOverlay() {
        updateGridOverlay()
    }
    
    private func updateGridOverlay() {
        // Remove existing grid layers
        view.layer.sublayers?.forEach { layer in
            if layer.name == "gridLayer" {
                layer.removeFromSuperlayer()
            }
        }
        
        guard showGrid else { return }
        
        let gridLayer = CAShapeLayer()
        gridLayer.name = "gridLayer"
        gridLayer.strokeColor = UIColor.white.withAlphaComponent(0.3).cgColor
        gridLayer.lineWidth = 1.0
        gridLayer.fillColor = UIColor.clear.cgColor
        
        let gridPath = UIBezierPath()
        let lineCount = gridDensity.lineCount
        
        // Vertical lines
        for i in 0...lineCount {
            let x = CGFloat(i) * view.bounds.width / CGFloat(lineCount)
            gridPath.move(to: CGPoint(x: x, y: 0))
            gridPath.addLine(to: CGPoint(x: x, y: view.bounds.height))
        }
        
        // Horizontal lines
        let horizontalLines = Int(Double(lineCount) * 1.5)
        for i in 0...horizontalLines {
            let y = CGFloat(i) * view.bounds.height / CGFloat(horizontalLines)
            gridPath.move(to: CGPoint(x: 0, y: y))
            gridPath.addLine(to: CGPoint(x: view.bounds.width, y: y))
        }
        
        gridLayer.path = gridPath.cgPath
        view.layer.addSublayer(gridLayer)
    }
    
    private func updateFocusMode() {
        // Update camera focus mode based on selection
        // This would integrate with AVFoundation focus controls
        switch focusMode {
        case .auto:
            // Auto focus - default behavior
            break
        case .manual:
            // Manual focus - could add tap-to-focus
            break
        case .continuous:
            // Continuous focus - good for moving subjects
            break
        }
    }
    
    private func updateOverlays() {
        // Remove existing overlays
        view.layer.sublayers?.forEach { layer in
            if layer.name == "wallOverlay" || layer.name == "featureOverlay" {
                layer.removeFromSuperlayer()
            }
        }
        
        // Add intelligent wall and feature overlays
        for wall in detectedWalls {
            let wallOverlay = IntelligentWallOverlayLayer(wall: wall, screenBounds: view.bounds)
            wallOverlay.name = "wallOverlay"
            view.layer.addSublayer(wallOverlay)
            
            // Add feature-specific overlays
            for feature in wall.features {
                let featureOverlay = IntelligentFeatureOverlayLayer(
                    feature: feature,
                    wallRect: wallOverlay.wallRect,
                    screenBounds: view.bounds
                )
                featureOverlay.name = "featureOverlay"
                view.layer.addSublayer(featureOverlay)
            }
        }
    }
    
    private func updateAnalysisOverlay() {
        // Update analysis status overlay
        // This would show real-time analysis indicators
    }
    
    // MARK: - ARSessionDelegate
    func session(_ session: ARSession, didUpdate frame: ARFrame) {
        // Update distance from LiDAR with error handling
        if let depthData = frame.sceneDepth {
            do {
                let width = CVPixelBufferGetWidth(depthData.depthMap)
                let height = CVPixelBufferGetHeight(depthData.depthMap)
                let centerPoint = CGPoint(x: width / 2, y: height / 2)
                
                // Lock the buffer to access pixel data
                let lockResult = CVPixelBufferLockBaseAddress(depthData.depthMap, .readOnly)
                guard lockResult == kCVReturnSuccess else {
                    print("Failed to lock pixel buffer")
                    return
                }
                
                defer { CVPixelBufferUnlockBaseAddress(depthData.depthMap, .readOnly) }
                
                if let baseAddress = CVPixelBufferGetBaseAddress(depthData.depthMap) {
                    let bytesPerRow = CVPixelBufferGetBytesPerRow(depthData.depthMap)
                    let pixelFormat = CVPixelBufferGetPixelFormatType(depthData.depthMap)
                    
                    if pixelFormat == kCVPixelFormatType_DepthFloat32 {
                        let floatBuffer = baseAddress.assumingMemoryBound(to: Float32.self)
                        let index = Int(centerPoint.y) * (bytesPerRow / 4) + Int(centerPoint.x)
                        
                        // Bounds checking
                        guard index >= 0 && index < (width * height) else {
                            print("Index out of bounds")
                            return
                        }
                        
                        let distance = Float32(floatBuffer[index])
                        
                        // Only update if we have a valid distance
                        if distance > 0 && distance < 10.0 { // Reasonable range
                            delegate?.updateDistance(Double(distance))
                            
                            // Update analysis message based on distance
                            if distance < 1.0 {
                                delegate?.updateAnalysisMessage("Too close - move back")
                            } else if distance > 5.0 {
                                delegate?.updateAnalysisMessage("Too far - move closer")
                            } else {
                                delegate?.updateAnalysisMessage("Good distance - ready to analyze")
                            }
                        }
                    }
                }
            } catch {
                print("Error processing depth data: \(error)")
            }
        }
    }
    
    // MARK: - ARSession Error Handling
    func session(_ session: ARSession, didFailWithError error: Error) {
        print("AR Session failed: \(error)")
        
        // Check if this is a critical error that requires fallback
        if let arError = error as? ARError {
            switch arError.code {
            case .cameraUnauthorized, .microphoneUnauthorized:
                analysisMessage = "Camera permission required"
            case .sensorUnavailable, .sensorFailed:
                analysisMessage = "Using fallback camera mode"
                DispatchQueue.main.async {
                    self.setupFallbackCamera()
                }
            default:
                analysisMessage = "Camera error - restarting..."
                // Attempt to recover from session failure
                DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
                    if self.arSession == nil {
                        self.setupARSession()
                    }
                }
            }
        } else {
            analysisMessage = "Camera error - restarting..."
            // Attempt to recover from session failure
            DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
                if self.arSession == nil {
                    self.setupARSession()
                }
            }
        }
    }
    
    func sessionWasInterrupted(_ session: ARSession) {
        print("AR Session interrupted")
        analysisMessage = "Camera interrupted"
    }
    
    func sessionInterruptionEnded(_ session: ARSession) {
        print("AR Session interruption ended")
        analysisMessage = "Camera ready"
        
        // Resume session if needed
        if arSession == nil {
            setupARSession()
        }
    }
    
    func session(_ session: ARSession, cameraDidChangeTrackingState camera: ARCamera) {
        DispatchQueue.main.async {
            switch camera.trackingState {
            case .normal:
                self.analysisMessage = "Camera ready - point at a wall"
            case .notAvailable:
                self.analysisMessage = "Camera not available"
            case .limited(let reason):
                switch reason {
                case .initializing:
                    self.analysisMessage = "Initializing camera..."
                case .excessiveMotion:
                    self.analysisMessage = "Too much motion - hold steady"
                case .insufficientFeatures:
                    self.analysisMessage = "Point at a textured surface"
                case .relocalizing:
                    self.analysisMessage = "Relocalizing..."
                @unknown default:
                    self.analysisMessage = "Camera limited"
                }
            }
        }
    }
}

// MARK: - Intelligent Wall Overlay Layer
class IntelligentWallOverlayLayer: CAShapeLayer {
    let wall: RealDetectedWall
    var wallRect: CGRect
    
    init(wall: RealDetectedWall, screenBounds: CGRect) {
        self.wall = wall
        self.wallRect = CGRect.zero
        super.init()
        
        strokeColor = UIColor.blue.cgColor
        lineWidth = 2.0
        fillColor = UIColor.clear.cgColor
        
        // Calculate wall position based on LiDAR distance and screen size
        let distanceScale = max(0.1, min(1.0, 3.0 / wall.distance))
        let wallWidth = screenBounds.width * 0.7 * distanceScale
        let wallHeight = screenBounds.height * 0.5 * distanceScale
        let wallX = (screenBounds.width - wallWidth) / 2
        let wallY = (screenBounds.height - wallHeight) / 2
        
        self.wallRect = CGRect(x: wallX, y: wallY, width: wallWidth, height: wallHeight)
        
        // Create wall outline with slight transparency
        let path = UIBezierPath(rect: wallRect)
        self.path = path.cgPath
        
        // Add wall measurement labels
        addWallLabels()
    }
    
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    private func addWallLabels() {
        // Width label
        let widthLabel = CATextLayer()
        widthLabel.string = "\(String(format: "%.1f", wall.width))m"
        widthLabel.fontSize = 12
        widthLabel.foregroundColor = UIColor.blue.cgColor
        widthLabel.frame = CGRect(x: wallRect.midX - 25, y: wallRect.minY - 15, width: 50, height: 15)
        widthLabel.alignmentMode = .center
        addSublayer(widthLabel)
        
        // Height label
        let heightLabel = CATextLayer()
        heightLabel.string = "\(String(format: "%.1f", wall.height))m"
        heightLabel.fontSize = 12
        heightLabel.foregroundColor = UIColor.blue.cgColor
        heightLabel.frame = CGRect(x: wallRect.maxX + 5, y: wallRect.midY - 7, width: 50, height: 15)
        heightLabel.alignmentMode = .left
        addSublayer(heightLabel)
    }
}

// MARK: - Intelligent Feature Overlay Layer
class IntelligentFeatureOverlayLayer: CAShapeLayer {
    let feature: RealDetectedFeature
    let wallRect: CGRect
    
    init(feature: RealDetectedFeature, wallRect: CGRect, screenBounds: CGRect) {
        self.feature = feature
        self.wallRect = wallRect
        super.init()
        
        // Set feature-specific styling
        configureFeatureStyle()
        
        // Create feature-specific shape
        let featurePath = createFeatureShape()
        self.path = featurePath.cgPath
        
        // Add feature label
        addFeatureLabel()
    }
    
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    private func configureFeatureStyle() {
        switch feature.type {
        case .door:
            strokeColor = UIColor.orange.cgColor
            lineWidth = 2.5
            fillColor = UIColor.orange.withAlphaComponent(0.1).cgColor
        case .window:
            strokeColor = UIColor.cyan.cgColor
            lineWidth = 2.0
            fillColor = UIColor.cyan.withAlphaComponent(0.1).cgColor
        case .siding:
            strokeColor = UIColor.yellow.cgColor
            lineWidth = 1.5
            fillColor = UIColor.yellow.withAlphaComponent(0.05).cgColor
        case .trim:
            strokeColor = UIColor.white.cgColor
            lineWidth = 1.0
            fillColor = UIColor.white.withAlphaComponent(0.1).cgColor
        case .other:
            strokeColor = UIColor.gray.cgColor
            lineWidth = 1.5
            fillColor = UIColor.gray.withAlphaComponent(0.1).cgColor
        }
    }
    
    private func createFeatureShape() -> UIBezierPath {
        // Calculate feature position within the wall
        let featureX = wallRect.minX + (wallRect.width * CGFloat(feature.xPosition))
        let featureY = wallRect.minY + (wallRect.height * CGFloat(feature.yPosition))
        let featureWidth = wallRect.width * CGFloat(feature.width / 100.0) // Convert percentage to ratio
        let featureHeight = wallRect.height * CGFloat(feature.height / 100.0)
        
        let featureRect = CGRect(x: featureX, y: featureY, width: featureWidth, height: featureHeight)
        
        switch feature.type {
        case .door:
            return createDoorShape(rect: featureRect)
        case .window:
            return createWindowShape(rect: featureRect)
        case .siding:
            return createSidingShape(rect: featureRect)
        case .trim:
            return createTrimShape(rect: featureRect)
        case .other:
            return UIBezierPath(rect: featureRect)
        }
    }
    
    private func createDoorShape(rect: CGRect) -> UIBezierPath {
        let path = UIBezierPath()
        
        // Door with rounded top corners and handle
        let cornerRadius: CGFloat = 8
        
        // Main door rectangle with rounded top
        path.move(to: CGPoint(x: rect.minX + cornerRadius, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX - cornerRadius, y: rect.minY))
        path.addArc(withCenter: CGPoint(x: rect.maxX - cornerRadius, y: rect.minY + cornerRadius),
                   radius: cornerRadius, startAngle: -CGFloat.pi/2, endAngle: 0, clockwise: true)
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.minX, y: rect.minY + cornerRadius))
        path.addArc(withCenter: CGPoint(x: rect.minX + cornerRadius, y: rect.minY + cornerRadius),
                   radius: cornerRadius, startAngle: CGFloat.pi, endAngle: -CGFloat.pi/2, clockwise: true)
        path.close()
        
        // Add door handle
        let handleRect = CGRect(x: rect.maxX - 15, y: rect.midY - 10, width: 8, height: 20)
        let handlePath = UIBezierPath(ovalIn: handleRect)
        path.append(handlePath)
        
        return path
    }
    
    private func createWindowShape(rect: CGRect) -> UIBezierPath {
        let path = UIBezierPath()
        
        // Window with frame and cross
        let frameWidth: CGFloat = 4
        
        // Outer frame
        path.move(to: CGPoint(x: rect.minX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))
        path.close()
        
        // Inner frame
        let innerRect = rect.insetBy(dx: frameWidth, dy: frameWidth)
        path.move(to: CGPoint(x: innerRect.minX, y: innerRect.minY))
        path.addLine(to: CGPoint(x: innerRect.maxX, y: innerRect.minY))
        path.addLine(to: CGPoint(x: innerRect.maxX, y: innerRect.maxY))
        path.addLine(to: CGPoint(x: innerRect.minX, y: innerRect.maxY))
        path.close()
        
        // Cross (window panes)
        path.move(to: CGPoint(x: rect.midX, y: rect.minY + frameWidth))
        path.addLine(to: CGPoint(x: rect.midX, y: rect.maxY - frameWidth))
        path.move(to: CGPoint(x: rect.minX + frameWidth, y: rect.midY))
        path.addLine(to: CGPoint(x: rect.maxX - frameWidth, y: rect.midY))
        
        return path
    }
    
    private func createSidingShape(rect: CGRect) -> UIBezierPath {
        let path = UIBezierPath()
        
        // Horizontal siding lines
        let lineSpacing: CGFloat = 8
        var currentY = rect.minY
        
        while currentY < rect.maxY {
            path.move(to: CGPoint(x: rect.minX, y: currentY))
            path.addLine(to: CGPoint(x: rect.maxX, y: currentY))
            currentY += lineSpacing
        }
        
        return path
    }
    
    private func createTrimShape(rect: CGRect) -> UIBezierPath {
        let path = UIBezierPath()
        
        // Trim with decorative edges
        let trimWidth: CGFloat = 6
        
        // Main trim rectangle
        path.move(to: CGPoint(x: rect.minX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))
        path.close()
        
        // Inner decorative line
        let innerRect = rect.insetBy(dx: trimWidth, dy: trimWidth)
        path.move(to: CGPoint(x: innerRect.minX, y: innerRect.minY))
        path.addLine(to: CGPoint(x: innerRect.maxX, y: innerRect.minY))
        path.move(to: CGPoint(x: innerRect.minX, y: innerRect.maxY))
        path.addLine(to: CGPoint(x: innerRect.maxX, y: innerRect.maxY))
        
        return path
    }
    
    private func addFeatureLabel() {
        let label = CATextLayer()
        label.string = feature.type.rawValue.capitalized
        label.fontSize = 10
        label.foregroundColor = strokeColor
        label.frame = CGRect(x: wallRect.minX + (wallRect.width * CGFloat(feature.xPosition)) - 20,
                           y: wallRect.minY + (wallRect.height * CGFloat(feature.yPosition)) - 10,
                           width: 40, height: 12)
        label.alignmentMode = .center
        addSublayer(label)
    }
}

// MARK: - Real Data Models
struct RealDetectedWall: Identifiable {
    let id: UUID
    let width: Double
    let height: Double
    let distance: Double
    let confidence: Double
    let features: [RealDetectedFeature]
}

struct RealDetectedFeature: Identifiable {
    let id = UUID()
    let type: FeatureType
    let position: FeaturePosition
    let width: Double
    let height: Double
    let xPosition: Double
    let yPosition: Double
}

// MARK: - Real Wall Analysis Card
struct RealWallAnalysisCard: View {
    let wall: RealDetectedWall
    
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text("Wall")
                    .font(.caption)
                    .fontWeight(.bold)
                    .foregroundColor(.white)
                
                Spacer()
                
                Text("\(Int(wall.confidence * 100))%")
                    .font(.caption2)
                    .foregroundColor(.green)
            }
            
            Text("\(String(format: "%.1f", wall.width))m × \(String(format: "%.1f", wall.height))m")
                .font(.caption)
                .foregroundColor(.white.opacity(0.8))
            
            Text("\(wall.features.count) features")
                .font(.caption2)
                .foregroundColor(.white.opacity(0.6))
        }
        .padding(8)
        .frame(width: 120, height: 60)
        .background(Color.black.opacity(0.7))
        .cornerRadius(8)
    }
}

// MARK: - Real Analysis Results View
struct RealAnalysisResultsView: View {
    let detectedWalls: [RealDetectedWall]
    let capturedImage: UIImage?
    @Environment(\.presentationMode) var presentationMode
    
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 20) {
                    if let image = capturedImage {
                        Image(uiImage: image)
                            .resizable()
                            .aspectRatio(contentMode: .fit)
                            .cornerRadius(12)
                    }
                    
                    LazyVStack(spacing: 16) {
                        ForEach(detectedWalls) { wall in
                            RealWallAnalysisDetailCard(wall: wall)
                        }
                    }
                }
                .padding()
            }
            .navigationTitle("Analysis Results")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") {
                        presentationMode.wrappedValue.dismiss()
                    }
                }
            }
        }
    }
}

struct RealWallAnalysisDetailCard: View {
    let wall: RealDetectedWall
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Detected Wall")
                    .font(.headline)
                    .fontWeight(.bold)
                
                Spacer()
                
                Text("Confidence: \(Int(wall.confidence * 100))%")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            
            HStack {
                VStack(alignment: .leading) {
                    Text("Width")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    Text("\(String(format: "%.2f", wall.width))m")
                        .font(.title3)
                        .fontWeight(.semibold)
                }
                
                Spacer()
                
                VStack(alignment: .leading) {
                    Text("Height")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    Text("\(String(format: "%.2f", wall.height))m")
                        .font(.title3)
                        .fontWeight(.semibold)
                }
                
                Spacer()
                
                VStack(alignment: .leading) {
                    Text("Distance")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    Text("\(String(format: "%.2f", wall.distance))m")
                        .font(.title3)
                        .fontWeight(.semibold)
                }
            }
            
            if !wall.features.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Detected Features")
                        .font(.subheadline)
                        .fontWeight(.semibold)
                    
                    LazyVGrid(columns: [
                        GridItem(.flexible()),
                        GridItem(.flexible())
                    ], spacing: 8) {
                        ForEach(wall.features) { feature in
                            RealFeatureChip(feature: feature)
                        }
                    }
                }
            }
        }
        .padding()
        .background(Color(.systemGray6))
        .cornerRadius(12)
    }
}

struct RealFeatureChip: View {
    let feature: RealDetectedFeature
    
    var body: some View {
        HStack {
            Image(systemName: iconForFeature(feature.type))
                .font(.caption)
            
            Text(feature.type.rawValue.capitalized)
                .font(.caption)
                .fontWeight(.medium)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(Color.blue.opacity(0.2))
        .cornerRadius(8)
    }
    
    private func iconForFeature(_ type: FeatureType) -> String {
        switch type {
        case .window: return "rectangle"
        case .door: return "door.left.hand.open"
        case .siding: return "square.grid.3x3"
        case .trim: return "square.dashed"
        case .other: return "questionmark.circle"
        }
    }
}
