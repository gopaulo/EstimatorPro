import SwiftUI
import AVFoundation
import ARKit

struct CameraCaptureView: View {
    let wallOrientation: WallOrientation
    @Binding var capturedImage: UIImage?
    @Binding var projectData: ProjectData
    @Binding var currentWallIndex: Int
    
    @EnvironmentObject var liDARManager: LiDARManager
    @EnvironmentObject var imageAnalyzer: ImageAnalyzer
    
    @State private var showingCamera = false
    @State private var currentDistance: Double = 0.0
    @State private var isMeasuring = false
    @State private var capturedImages: [UIImage] = []
    @State private var showingImageAnalysis = false
    @State private var analyzedImage: UIImage?
    
    var body: some View {
        NavigationView {
            ZStack {
                // Camera View
                if showingCamera {
                    CameraViewWithOverlay(
                        wallOrientation: wallOrientation,
                        currentDistance: $currentDistance,
                        isMeasuring: $isMeasuring,
                        onImageCaptured: { image in
                            handleImageCapture(image)
                        }
                    )
                } else {
                    // Camera Setup View
                    VStack(spacing: 30) {
                        Image(systemName: "camera.fill")
                            .font(.system(size: 80))
                            .foregroundColor(.blue)
                        
                        VStack(spacing: 15) {
                            Text("Capture \(wallOrientation.rawValue) Wall")
                                .font(.title2)
                                .fontWeight(.bold)
                            
                            Text("Position yourself to capture the entire \(wallOrientation.rawValue.lowercased()) wall. The app will measure distances and detect features automatically.")
                                .multilineTextAlignment(.center)
                                .foregroundColor(.secondary)
                                .padding(.horizontal)
                        }
                        
                        VStack(spacing: 15) {
                            Button(action: {
                                startCamera()
                            }) {
                                HStack {
                                    Image(systemName: "camera.fill")
                                    Text("Start Camera")
                                }
                                .font(.headline)
                                .foregroundColor(.white)
                                .frame(maxWidth: .infinity)
                                .padding()
                                .background(Color.blue)
                                .cornerRadius(10)
                            }
                            
                            if !capturedImages.isEmpty {
                                Button("View Captured Images") {
                                    showingImageAnalysis = true
                                }
                                .font(.headline)
                                .foregroundColor(.blue)
                                .frame(maxWidth: .infinity)
                                .padding()
                                .background(Color.blue.opacity(0.1))
                                .cornerRadius(10)
                            }
                        }
                        .padding(.horizontal, 40)
                        
                        Spacer()
                    }
                    .padding()
                }
            }
            .navigationTitle("\(wallOrientation.rawValue) Wall Capture")
            .navigationBarTitleDisplayMode(.inline)
            .navigationBarBackButtonHidden(true)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Back") {
                        showingCamera = false
                    }
                }
                
                if showingCamera {
                    ToolbarItem(placement: .navigationBarTrailing) {
                        Button("Done") {
                            showingCamera = false
                        }
                    }
                }
            }
        }
        .sheet(isPresented: $showingImageAnalysis) {
            ImageAnalysisView(
                images: capturedImages,
                wallOrientation: wallOrientation,
                projectData: $projectData,
                currentWallIndex: $currentWallIndex
            )
        }
    }
    
    private func startCamera() {
        showingCamera = true
        liDARManager.startMeasuring()
        isMeasuring = true
    }
    
    private func handleImageCapture(_ image: UIImage) {
        capturedImages.append(image)
        
        // Analyze the image for features
        imageAnalyzer.analyzeImage(image)
        
        // Get current distance measurement
        let distance = liDARManager.currentDistance
        
        // Convert image to data and add to project
        if let imageData = image.jpegData(compressionQuality: 0.8) {
            let imageDataObj = ImageData(imageData: imageData, distance: distance)
            
            // Ensure we have a wall for this orientation
            if currentWallIndex >= projectData.walls.count {
                let newWall = WallData(orientation: wallOrientation)
                projectData.walls.append(newWall)
            }
            
            projectData.walls[currentWallIndex].images.append(imageDataObj)
            
            // Calculate wall dimensions based on distance and image analysis
            calculateWallDimensions(for: image, distance: distance)
        }
    }
    
    private func calculateWallDimensions(for image: UIImage, distance: Double) {
        // This is a simplified calculation
        // In a real app, you'd use more sophisticated computer vision
        
        let imageWidth = image.size.width
        let imageHeight = image.size.height
        
        // Estimate wall dimensions based on distance and image proportions
        // This is a basic approximation - real implementation would be more complex
        let estimatedWidth = distance * 0.5 // Simplified calculation
        let estimatedHeight = distance * 0.3 // Simplified calculation
        
        if currentWallIndex < projectData.walls.count {
            projectData.walls[currentWallIndex].width = estimatedWidth
            projectData.walls[currentWallIndex].height = estimatedHeight
        }
    }
}

// MARK: - Camera View with Overlay
struct CameraViewWithOverlay: View {
    let wallOrientation: WallOrientation
    @Binding var currentDistance: Double
    @Binding var isMeasuring: Bool
    let onImageCaptured: (UIImage) -> Void
    
    @EnvironmentObject var liDARManager: LiDARManager
    @State private var showingGrid = true
    @State private var showingMeasurements = true
    
    var body: some View {
        ZStack {
            // Camera Preview
            CameraPreviewView()
            
            // Measurement Overlay
            if showingMeasurements {
                MeasurementOverlay(
                    currentDistance: currentDistance,
                    wallOrientation: wallOrientation
                )
            }
            
            // Grid Overlay
            if showingGrid {
                GridOverlay()
            }
            
            // Capture Button
            VStack {
                Spacer()
                
                HStack {
                    // Toggle Grid
                    Button(action: {
                        showingGrid.toggle()
                    }) {
                        Image(systemName: showingGrid ? "grid" : "grid.slash")
                            .font(.title2)
                            .foregroundColor(.white)
                            .padding()
                            .background(Color.black.opacity(0.5))
                            .clipShape(Circle())
                    }
                    
                    Spacer()
                    
                    // Capture Button
                    Button(action: {
                        captureImage()
                    }) {
                        Circle()
                            .fill(Color.white)
                            .frame(width: 80, height: 80)
                            .overlay(
                                Circle()
                                    .stroke(Color.black, lineWidth: 4)
                                    .frame(width: 70, height: 70)
                            )
                    }
                    
                    Spacer()
                    
                    // Toggle Measurements
                    Button(action: {
                        showingMeasurements.toggle()
                    }) {
                        Image(systemName: showingMeasurements ? "ruler" : "ruler.slash")
                            .font(.title2)
                            .foregroundColor(.white)
                            .padding()
                            .background(Color.black.opacity(0.5))
                            .clipShape(Circle())
                    }
                }
                .padding(.bottom, 50)
            }
        }
        .onReceive(liDARManager.$currentDistance) { distance in
            currentDistance = distance
        }
    }
    
    private func captureImage() {
        // In a real implementation, this would capture the current camera frame
        // For now, we'll simulate it
        let simulatedImage = UIImage(systemName: "house.fill") ?? UIImage()
        onImageCaptured(simulatedImage)
    }
}

// MARK: - Camera Preview View
struct CameraPreviewView: UIViewRepresentable {
    func makeUIView(context: Context) -> UIView {
        let view = UIView()
        view.backgroundColor = .black
        return view
    }
    
    func updateUIView(_ uiView: UIView, context: Context) {
        // Update camera preview if needed
    }
}

// MARK: - Measurement Overlay
struct MeasurementOverlay: View {
    let currentDistance: Double
    let wallOrientation: WallOrientation
    
    var body: some View {
        VStack {
            // Top measurement display
            VStack(spacing: 5) {
                Text("Distance to Wall")
                    .font(.caption)
                    .foregroundColor(.white)
                
                Text("\(currentDistance, specifier: "%.2f") m")
                    .font(.title2)
                    .fontWeight(.bold)
                    .foregroundColor(.white)
                
                Text(wallOrientation.rawValue)
                    .font(.caption)
                    .foregroundColor(.white.opacity(0.8))
            }
            .padding()
            .background(Color.black.opacity(0.7))
            .cornerRadius(10)
            
            Spacer()
            
            // Center measurement crosshair
            ZStack {
                // Horizontal line
                Rectangle()
                    .fill(Color.red)
                    .frame(height: 2)
                    .frame(maxWidth: .infinity)
                
                // Vertical line
                Rectangle()
                    .fill(Color.red)
                    .frame(width: 2)
                    .frame(maxHeight: .infinity)
                
                // Center circle
                Circle()
                    .stroke(Color.red, lineWidth: 2)
                    .frame(width: 20, height: 20)
            }
            
            Spacer()
            
            // Bottom measurement info
            VStack(spacing: 5) {
                Text("Tap to capture")
                    .font(.caption)
                    .foregroundColor(.white)
                
                Text("Hold steady for accurate measurement")
                    .font(.caption2)
                    .foregroundColor(.white.opacity(0.8))
            }
            .padding()
            .background(Color.black.opacity(0.7))
            .cornerRadius(10)
        }
        .padding()
    }
}

// MARK: - Grid Overlay
struct GridOverlay: View {
    var body: some View {
        GeometryReader { geometry in
            ZStack {
                // Vertical lines
                ForEach(1..<3) { i in
                    Rectangle()
                        .fill(Color.white.opacity(0.3))
                        .frame(width: 1)
                        .frame(maxHeight: .infinity)
                        .offset(x: geometry.size.width / 3 * CGFloat(i))
                }
                
                // Horizontal lines
                ForEach(1..<3) { i in
                    Rectangle()
                        .fill(Color.white.opacity(0.3))
                        .frame(height: 1)
                        .frame(maxWidth: .infinity)
                        .offset(y: geometry.size.height / 3 * CGFloat(i))
                }
            }
        }
    }
}

// MARK: - Image Analysis View
struct ImageAnalysisView: View {
    let images: [UIImage]
    let wallOrientation: WallOrientation
    @Binding var projectData: ProjectData
    @Binding var currentWallIndex: Int
    
    @Environment(\.presentationMode) var presentationMode
    
    var body: some View {
        NavigationView {
            VStack {
                if images.isEmpty {
                    VStack {
                        Image(systemName: "photo")
                            .font(.system(size: 60))
                            .foregroundColor(.gray)
                        
                        Text("No images captured yet")
                            .font(.headline)
                            .foregroundColor(.secondary)
                    }
                } else {
                    ScrollView {
                        LazyVStack(spacing: 20) {
                            ForEach(Array(images.enumerated()), id: \.offset) { index, image in
                                VStack {
                                    Image(uiImage: image)
                                        .resizable()
                                        .aspectRatio(contentMode: .fit)
                                        .frame(maxHeight: 300)
                                        .cornerRadius(10)
                                    
                                    VStack(alignment: .leading, spacing: 5) {
                                        Text("Image \(index + 1)")
                                            .font(.headline)
                                        
                                        if index < projectData.walls.count && 
                                           index < projectData.walls[currentWallIndex].images.count {
                                            let imageData = projectData.walls[currentWallIndex].images[index]
                                            if let distance = imageData.distance {
                                                Text("Distance: \(distance, specifier: "%.2f") m")
                                                    .font(.caption)
                                                    .foregroundColor(.secondary)
                                            }
                                        }
                                    }
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .padding(.horizontal)
                                }
                            }
                        }
                        .padding()
                    }
                }
            }
            .navigationTitle("\(wallOrientation.rawValue) Wall Images")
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
