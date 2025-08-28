import SwiftUI
import AVFoundation
import CoreGraphics

// MARK: - Wizard Step Enum
enum WizardStep: Int, CaseIterable {
    case projectInfo = 0
    case frontWall = 1
    case backWall = 2
    case leftWall = 3
    case rightWall = 4
    case review = 5
    case generateQuote = 6
    
    var title: String {
        switch self {
        case .projectInfo: return "Project Information"
        case .frontWall: return "Front Wall"
        case .backWall: return "Back Wall"
        case .leftWall: return "Left Wall"
        case .rightWall: return "Right Wall"
        case .review: return "Review & Calculate"
        case .generateQuote: return "Generate Quote"
        }
    }
    
    var instruction: String {
        switch self {
        case .projectInfo: return "Enter the basic project information"
        case .frontWall: return "Take photos of the front of the house. Position yourself to capture the entire front wall."
        case .backWall: return "Take photos of the back of the house. Ensure good lighting and clear visibility."
        case .leftWall: return "Take photos of the left side of the house. Include any architectural features."
        case .rightWall: return "Take photos of the right side of the house. Note any obstacles or challenges."
        case .review: return "Review all measurements and photos before generating the quote"
        case .generateQuote: return "Generate your professional painting estimate"
        }
    }
}

// MARK: - Project Data Model
struct ProjectData: Codable {
    var projectName: String = ""
    var clientName: String = ""
    var clientPhone: String = ""
    var clientEmail: String = ""
    var address: String = ""
    var walls: [WallData] = []
    var totalSquareFootage: Double = 0.0
    var estimatedCost: Double = 0.0
    var notes: String = ""
    
    mutating func calculateTotals() {
        totalSquareFootage = walls.reduce(0) { $0 + $1.squareFootage }
        estimatedCost = totalSquareFootage * 2.50 // $2.50 per sq ft
    }
}

struct WallData: Identifiable, Codable {
    let id = UUID()
    var orientation: WallOrientation
    var width: Double = 0.0
    var height: Double = 0.0
    var images: [ImageData] = []
    var features: [WallFeature] = []
    var notes: String = ""
    
    var squareFootage: Double {
        let baseArea = width * height
        let featureArea = features.reduce(0) { $0 + $1.area }
        return baseArea - featureArea
    }
}

struct ImageData: Identifiable, Codable {
    let id = UUID()
    var imageData: Data
    var timestamp: Date
    var distance: Double?
    var detectedFeatures: [DetectedFeatureData] = []
    
    init(imageData: Data, distance: Double? = nil) {
        self.imageData = imageData
        self.timestamp = Date()
        self.distance = distance
    }
}

struct DetectedFeatureData: Identifiable, Codable {
    let id = UUID()
    var type: FeatureType
    var confidence: Double
    var boundingBox: CGRect
    var description: String
}

// MARK: - Estimation Wizard View
struct EstimationWizard: View {
    @EnvironmentObject var projectManager: ProjectManager
    @EnvironmentObject var cameraManager: CameraManager
    @EnvironmentObject var liDARManager: LiDARManager
    @EnvironmentObject var imageAnalyzer: ImageAnalyzer
    
    @State private var currentStep: WizardStep = .projectInfo
    @State private var projectData = ProjectData()
    @State private var showingCamera = false
    @State private var showingImageAnalysis = false
    @State private var capturedImage: UIImage?
    @State private var currentWallIndex: Int = 0
    
    var body: some View {
        NavigationView {
            VStack(spacing: 0) {
                // Progress Bar
                ProgressView(value: Double(currentStep.rawValue), total: Double(WizardStep.allCases.count - 1))
                    .progressViewStyle(LinearProgressViewStyle(tint: .blue))
                    .padding()
                
                // Step Content
                ScrollView {
                    VStack(spacing: 20) {
                        // Step Header
                        VStack(spacing: 10) {
                            Text("Step \(currentStep.rawValue + 1) of \(WizardStep.allCases.count)")
                                .font(.caption)
                                .foregroundColor(.secondary)
                            
                            Text(currentStep.title)
                                .font(.title2)
                                .fontWeight(.bold)
                            
                            Text(currentStep.instruction)
                                .font(.body)
                                .multilineTextAlignment(.center)
                                .foregroundColor(.secondary)
                                .padding(.horizontal)
                        }
                        .padding()
                        
                        // Step Content
                        switch currentStep {
                        case .projectInfo:
                            ProjectInfoStep(projectData: $projectData)
                        case .frontWall, .backWall, .leftWall, .rightWall:
                            WallCaptureStep(
                                wallOrientation: getWallOrientation(),
                                projectData: $projectData,
                                currentWallIndex: $currentWallIndex,
                                showingCamera: $showingCamera,
                                capturedImage: $capturedImage
                            )
                        case .review:
                            ReviewStep(projectData: projectData)
                        case .generateQuote:
                            QuoteGenerationStep(projectData: projectData)
                        }
                    }
                }
                
                // Navigation Buttons
                HStack {
                    if currentStep != .projectInfo {
                        Button("Previous") {
                            previousStep()
                        }
                        .foregroundColor(.blue)
                    }
                    
                    Spacer()
                    
                    Button(currentStep == .generateQuote ? "Finish" : "Next") {
                        nextStep()
                    }
                    .font(.headline)
                    .foregroundColor(.white)
                    .padding()
                    .background(Color.blue)
                    .cornerRadius(10)
                    .disabled(!canProceedToNext())
                }
                .padding()
            }
            .navigationTitle("Estimation Wizard")
            .navigationBarTitleDisplayMode(.inline)
            .sheet(isPresented: $showingCamera) {
                CameraCaptureView(
                    wallOrientation: getWallOrientation(),
                    capturedImage: $capturedImage,
                    projectData: $projectData,
                    currentWallIndex: $currentWallIndex
                )
            }
        }
    }
    
    private func getWallOrientation() -> WallOrientation {
        switch currentStep {
        case .frontWall: return .front
        case .backWall: return .back
        case .leftWall: return .left
        case .rightWall: return .right
        default: return .front
        }
    }
    
    private func canProceedToNext() -> Bool {
        switch currentStep {
        case .projectInfo:
            return !projectData.projectName.isEmpty && !projectData.clientName.isEmpty
        case .frontWall, .backWall, .leftWall, .rightWall:
            return projectData.walls.count > currentWallIndex && 
                   !projectData.walls[currentWallIndex].images.isEmpty
        case .review:
            return true
        case .generateQuote:
            return true
        }
    }
    
    private func nextStep() {
        if currentStep == .generateQuote {
            // Save project and finish
            saveProject()
            return
        }
        
        if let currentIndex = WizardStep.allCases.firstIndex(of: currentStep) {
            let nextIndex = currentIndex + 1
            if nextIndex < WizardStep.allCases.count {
                currentStep = WizardStep.allCases[nextIndex]
            }
        }
    }
    
    private func previousStep() {
        if let currentIndex = WizardStep.allCases.firstIndex(of: currentStep) {
            let previousIndex = currentIndex - 1
            if previousIndex >= 0 {
                currentStep = WizardStep.allCases[previousIndex]
            }
        }
    }
    
    private func saveProject() {
        let project = projectManager.createProject(
            name: projectData.projectName,
            address: projectData.address,
            clientName: projectData.clientName,
            clientPhone: projectData.clientPhone,
            clientEmail: projectData.clientEmail
        )
        
        // Convert ProjectData to Project and save
        // This would need to be implemented based on your data model
    }
}

// MARK: - Step Views
struct ProjectInfoStep: View {
    @Binding var projectData: ProjectData
    
    var body: some View {
        VStack(spacing: 20) {
            VStack(alignment: .leading, spacing: 10) {
                Text("Project Name")
                    .font(.headline)
                TextField("Enter project name", text: $projectData.projectName)
                    .textFieldStyle(RoundedBorderTextFieldStyle())
            }
            
            VStack(alignment: .leading, spacing: 10) {
                Text("Client Name")
                    .font(.headline)
                TextField("Enter client name", text: $projectData.clientName)
                    .textFieldStyle(RoundedBorderTextFieldStyle())
            }
            
            VStack(alignment: .leading, spacing: 10) {
                Text("Client Phone")
                    .font(.headline)
                TextField("Enter client phone", text: $projectData.clientPhone)
                    .textFieldStyle(RoundedBorderTextFieldStyle())
            }
            
            VStack(alignment: .leading, spacing: 10) {
                Text("Client Email")
                    .font(.headline)
                TextField("Enter client email", text: $projectData.clientEmail)
                    .textFieldStyle(RoundedBorderTextFieldStyle())
            }
            
            VStack(alignment: .leading, spacing: 10) {
                Text("Project Address")
                    .font(.headline)
                TextField("Enter project address", text: $projectData.address)
                    .textFieldStyle(RoundedBorderTextFieldStyle())
            }
        }
        .padding()
    }
}

struct WallCaptureStep: View {
    let wallOrientation: WallOrientation
    @Binding var projectData: ProjectData
    @Binding var currentWallIndex: Int
    @Binding var showingCamera: Bool
    @Binding var capturedImage: UIImage?
    
    var body: some View {
        VStack(spacing: 20) {
            // Wall Preview
            if let wall = getCurrentWall(), !wall.images.isEmpty {
                VStack {
                    Text("Captured Images")
                        .font(.headline)
                    
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 10) {
                            ForEach(wall.images) { imageData in
                                if let uiImage = UIImage(data: imageData.imageData) {
                                    Image(uiImage: uiImage)
                                        .resizable()
                                        .aspectRatio(contentMode: .fill)
                                        .frame(width: 100, height: 100)
                                        .clipped()
                                        .cornerRadius(8)
                                }
                            }
                        }
                        .padding(.horizontal)
                    }
                }
            }
            
            // Capture Button
            Button(action: {
                showingCamera = true
            }) {
                HStack {
                    Image(systemName: "camera.fill")
                    Text("Capture \(wallOrientation.rawValue) Wall")
                }
                .font(.headline)
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .padding()
                .background(Color.blue)
                .cornerRadius(10)
            }
            
            // Wall Information
            if let wall = getCurrentWall() {
                VStack(alignment: .leading, spacing: 10) {
                    Text("Wall Dimensions")
                        .font(.headline)
                    
                    HStack {
                        VStack(alignment: .leading) {
                            Text("Width")
                            Text("\(wall.width, specifier: "%.1f") ft")
                                .font(.title2)
                                .fontWeight(.bold)
                        }
                        Spacer()
                        VStack(alignment: .leading) {
                            Text("Height")
                            Text("\(wall.height, specifier: "%.1f") ft")
                                .font(.title2)
                                .fontWeight(.bold)
                        }
                        Spacer()
                        VStack(alignment: .leading) {
                            Text("Area")
                            Text("\(wall.squareFootage, specifier: "%.1f") sq ft")
                                .font(.title2)
                                .fontWeight(.bold)
                        }
                    }
                }
                .padding()
                .background(Color.gray.opacity(0.1))
                .cornerRadius(10)
            }
        }
        .padding()
    }
    
    private func getCurrentWall() -> WallData? {
        if currentWallIndex < projectData.walls.count {
            return projectData.walls[currentWallIndex]
        }
        return nil
    }
}

struct ReviewStep: View {
    let projectData: ProjectData
    
    var body: some View {
        VStack(spacing: 20) {
            Text("Project Summary")
                .font(.title2)
                .fontWeight(.bold)
            
            VStack(alignment: .leading, spacing: 15) {
                HStack {
                    Text("Total Square Footage:")
                    Spacer()
                    Text("\(projectData.totalSquareFootage, specifier: "%.1f") sq ft")
                        .fontWeight(.bold)
                }
                
                HStack {
                    Text("Estimated Cost:")
                    Spacer()
                    Text("$\(projectData.estimatedCost, specifier: "%.2f")")
                        .fontWeight(.bold)
                        .foregroundColor(.green)
                }
                
                HStack {
                    Text("Walls Captured:")
                    Spacer()
                    Text("\(projectData.walls.count)")
                        .fontWeight(.bold)
                }
            }
            .padding()
            .background(Color.gray.opacity(0.1))
            .cornerRadius(10)
            
            Spacer()
        }
        .padding()
    }
}

struct QuoteGenerationStep: View {
    let projectData: ProjectData
    
    var body: some View {
        VStack(spacing: 20) {
            Image(systemName: "doc.text.fill")
                .font(.system(size: 60))
                .foregroundColor(.blue)
            
            Text("Quote Generated!")
                .font(.title)
                .fontWeight(.bold)
            
            Text("Your professional painting estimate has been created successfully.")
                .multilineTextAlignment(.center)
                .foregroundColor(.secondary)
            
            VStack(spacing: 15) {
                Button("View Quote") {
                    // TODO: Show quote detail view
                }
                .font(.headline)
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .padding()
                .background(Color.blue)
                .cornerRadius(10)
                
                Button("Save Project") {
                    // TODO: Save project
                }
                .font(.headline)
                .foregroundColor(.blue)
                .frame(maxWidth: .infinity)
                .padding()
                .background(Color.blue.opacity(0.1))
                .cornerRadius(10)
            }
            
            Spacer()
        }
        .padding()
    }
}
