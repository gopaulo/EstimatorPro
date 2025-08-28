import SwiftUI

struct WallDetailView: View {
    let wall: Wall
    let project: Project
    @EnvironmentObject var projectManager: ProjectManager
    @EnvironmentObject var imageAnalyzer: ImageAnalyzer
    
    @Environment(\.presentationMode) var presentationMode
    @State private var showingEditSheet = false
    @State private var showingAddFeatureSheet = false
    @State private var selectedImage: ProjectImage?
    @State private var showingImageDetail = false
    
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 20) {
                    // Wall Header
                    WallHeaderView(wall: wall)
                    
                    // Wall Measurements
                    WallMeasurementsView(wall: wall)
                    
                    // Wall Images
                    WallImagesView(
                        wall: wall,
                        selectedImage: $selectedImage,
                        showingImageDetail: $showingImageDetail
                    )
                    
                    // Wall Features
                    WallFeaturesView(wall: wall)
                    
                    // Actions
                    WallActionsView(
                        wall: wall,
                        showingEditSheet: $showingEditSheet,
                        showingAddFeatureSheet: $showingAddFeatureSheet
                    )
                }
                .padding()
            }
            .navigationTitle("\(wall.orientation.rawValue) Wall")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") {
                        presentationMode.wrappedValue.dismiss()
                    }
                }
            }
            .sheet(isPresented: $showingEditSheet) {
                EditWallView(wall: wall, project: project)
            }
            .sheet(isPresented: $showingAddFeatureSheet) {
                AddFeatureView(wall: wall, project: project)
            }
            .sheet(isPresented: $showingImageDetail) {
                if let image = selectedImage {
                    ImageDetailView(image: image, wall: wall)
                }
            }
        }
    }
}

// MARK: - Wall Header View
struct WallHeaderView: View {
    let wall: Wall
    
    var body: some View {
        VStack(spacing: 15) {
            // Wall Icon and Orientation
            VStack(spacing: 10) {
                Image(systemName: "square.fill")
                    .font(.system(size: 60))
                    .foregroundColor(.blue)
                
                Text(wall.orientation.rawValue.capitalized)
                    .font(.title2)
                    .fontWeight(.bold)
                
                Text("Wall")
                    .font(.headline)
                    .foregroundColor(.secondary)
            }
            
            // Quick Stats
            HStack(spacing: 30) {
                VStack {
                    Text("\(wall.squareFootage, specifier: "%.1f")")
                        .font(.title2)
                        .fontWeight(.bold)
                        .foregroundColor(.blue)
                    Text("sq ft")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                
                VStack {
                    Text("\(wall.features.count)")
                        .font(.title2)
                        .fontWeight(.bold)
                        .foregroundColor(.green)
                    Text("features")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                
                VStack {
                    Text("\(wall.images.count)")
                        .font(.title2)
                        .fontWeight(.bold)
                        .foregroundColor(.orange)
                    Text("photos")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
        }
        .padding()
        .background(Color.gray.opacity(0.1))
        .cornerRadius(15)
    }
}

// MARK: - Wall Measurements View
struct WallMeasurementsView: View {
    let wall: Wall
    
    var body: some View {
        VStack(spacing: 15) {
            Text("Measurements")
                .font(.headline)
                .frame(maxWidth: .infinity, alignment: .leading)
            
            VStack(spacing: 15) {
                // Dimensions
                HStack {
                    MeasurementCard(
                        title: "Width",
                        value: String(format: "%.1f", wall.width),
                        unit: "feet",
                        icon: "arrow.left.and.right"
                    )
                    
                    MeasurementCard(
                        title: "Height",
                        value: String(format: "%.1f", wall.height),
                        unit: "feet",
                        icon: "arrow.up.and.down"
                    )
                }
                
                // Area
                MeasurementCard(
                    title: "Total Area",
                    value: String(format: "%.1f", wall.squareFootage),
                    unit: "square feet",
                    icon: "square.fill"
                )
                
                // Paintable Area
                let paintableArea = wall.squareFootage - wall.features.reduce(0) { $0 + $1.area }
                MeasurementCard(
                    title: "Paintable Area",
                    value: String(format: "%.1f", paintableArea),
                    unit: "square feet",
                    icon: "paintbrush.fill"
                )
            }
        }
    }
}

// MARK: - Measurement Card
struct MeasurementCard: View {
    let title: String
    let value: String
    let unit: String
    let icon: String
    
    var body: some View {
        VStack(spacing: 10) {
            Image(systemName: icon)
                .font(.title2)
                .foregroundColor(.blue)
            
            VStack(spacing: 5) {
                Text(title)
                    .font(.caption)
                    .foregroundColor(.secondary)
                
                Text(value)
                    .font(.title2)
                    .fontWeight(.bold)
                
                Text(unit)
                    .font(.caption2)
                    .foregroundColor(.secondary)
            }
        }
        .frame(maxWidth: .infinity)
        .padding()
        .background(Color.gray.opacity(0.1))
        .cornerRadius(10)
    }
}

// MARK: - Wall Images View
struct WallImagesView: View {
    let wall: Wall
    @Binding var selectedImage: ProjectImage?
    @Binding var showingImageDetail: Bool
    
    var body: some View {
        VStack(spacing: 15) {
            HStack {
                Text("Photos")
                    .font(.headline)
                Spacer()
                Text("\(wall.images.count) photos")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            
            if wall.images.isEmpty {
                VStack(spacing: 10) {
                    Image(systemName: "camera")
                        .font(.system(size: 40))
                        .foregroundColor(.gray)
                    
                    Text("No photos captured")
                        .font(.headline)
                        .foregroundColor(.secondary)
                    
                    Text("Capture photos to analyze wall features")
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                }
                .padding()
                .background(Color.gray.opacity(0.1))
                .cornerRadius(10)
            } else {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 15) {
                        ForEach(wall.images) { image in
                            WallImageCard(image: image) {
                                selectedImage = image
                                showingImageDetail = true
                            }
                        }
                    }
                    .padding(.horizontal)
                }
            }
        }
    }
}

// MARK: - Wall Image Card
struct WallImageCard: View {
    let image: ProjectImage
    let onTap: () -> Void
    
    var body: some View {
        Button(action: onTap) {
            VStack(spacing: 8) {
                if let uiImage = UIImage(data: image.imageData) {
                    Image(uiImage: uiImage)
                        .resizable()
                        .aspectRatio(contentMode: .fill)
                        .frame(width: 120, height: 120)
                        .clipped()
                        .cornerRadius(10)
                } else {
                    Rectangle()
                        .fill(Color.gray.opacity(0.3))
                        .frame(width: 120, height: 120)
                        .cornerRadius(10)
                        .overlay(
                            Image(systemName: "photo")
                                .foregroundColor(.gray)
                        )
                }
                
                VStack(spacing: 2) {
                    Text(image.timestamp, style: .time)
                        .font(.caption2)
                        .foregroundColor(.secondary)
                    
                    if let distance = image.distance {
                        Text("\(distance, specifier: "%.1f")m")
                            .font(.caption2)
                            .foregroundColor(.blue)
                    }
                }
            }
        }
        .buttonStyle(PlainButtonStyle())
    }
}

// MARK: - Wall Features View
struct WallFeaturesView: View {
    let wall: Wall
    
    var body: some View {
        VStack(spacing: 15) {
            HStack {
                Text("Detected Features")
                    .font(.headline)
                Spacer()
                Text("\(wall.features.count) features")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            
            if wall.features.isEmpty {
                VStack(spacing: 10) {
                    Image(systemName: "magnifyingglass")
                        .font(.system(size: 40))
                        .foregroundColor(.gray)
                    
                    Text("No features detected")
                        .font(.headline)
                        .foregroundColor(.secondary)
                    
                    Text("Features like windows and doors will appear here")
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                }
                .padding()
                .background(Color.gray.opacity(0.1))
                .cornerRadius(10)
            } else {
                LazyVStack(spacing: 10) {
                    ForEach(wall.features) { feature in
                        FeatureCard(feature: feature)
                    }
                }
            }
        }
    }
}

// MARK: - Feature Card
struct FeatureCard: View {
    let feature: WallFeature
    
    var featureIcon: String {
        switch feature.type {
        case .window: return "window.vertical"
        case .door: return "door.left.hand.open"
        case .siding: return "line.diagonal"
        case .trim: return "square.dashed"
        case .other: return "questionmark.circle"
        }
    }
    
    var featureColor: Color {
        switch feature.type {
        case .window: return .blue
        case .door: return .green
        case .siding: return .gray
        case .trim: return .purple
        case .other: return .secondary
        }
    }
    
    var body: some View {
        HStack {
            Image(systemName: featureIcon)
                .font(.title2)
                .foregroundColor(featureColor)
                .frame(width: 30)
            
            VStack(alignment: .leading, spacing: 2) {
                Text(feature.type.rawValue.capitalized)
                    .font(.headline)
                
                Text("\(feature.width, specifier: "%.1f")' × \(feature.height, specifier: "%.1f")'")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            
            Spacer()
            
            VStack(alignment: .trailing, spacing: 2) {
                Text("\(feature.area, specifier: "%.1f") sq ft")
                    .font(.body)
                    .fontWeight(.semibold)
                    .foregroundColor(.blue)
                
                Text(feature.position.rawValue.capitalized)
                    .font(.caption2)
                    .foregroundColor(.secondary)
            }
        }
        .padding()
        .background(Color.gray.opacity(0.1))
        .cornerRadius(10)
    }
}

// MARK: - Wall Actions View
struct WallActionsView: View {
    let wall: Wall
    @Binding var showingEditSheet: Bool
    @Binding var showingAddFeatureSheet: Bool
    
    var body: some View {
        VStack(spacing: 15) {
            Text("Actions")
                .font(.headline)
                .frame(maxWidth: .infinity, alignment: .leading)
            
            VStack(spacing: 10) {
                ActionButton(
                    title: "Edit Wall",
                    icon: "pencil",
                    color: .blue
                ) {
                    showingEditSheet = true
                }
                
                ActionButton(
                    title: "Add Feature",
                    icon: "plus.circle",
                    color: .green
                ) {
                    showingAddFeatureSheet = true
                }
                
                ActionButton(
                    title: "Capture Photo",
                    icon: "camera",
                    color: .orange
                ) {
                    // TODO: Launch camera
                }
                
                ActionButton(
                    title: "Analyze Features",
                    icon: "magnifyingglass",
                    color: .purple
                ) {
                    // TODO: Analyze features
                }
            }
        }
    }
}

// MARK: - Edit Wall View
struct EditWallView: View {
    let wall: Wall
    let project: Project
    @EnvironmentObject var projectManager: ProjectManager
    @Environment(\.presentationMode) var presentationMode
    
    @State private var width: String
    @State private var height: String
    @State private var notes: String
    
    init(wall: Wall, project: Project) {
        self.wall = wall
        self.project = project
        _width = State(initialValue: String(wall.width))
        _height = State(initialValue: String(wall.height))
        _notes = State(initialValue: wall.notes)
    }
    
    var body: some View {
        NavigationView {
            Form {
                Section("Wall Dimensions") {
                    TextField("Width (feet)", text: $width)
                        .keyboardType(.decimalPad)
                    
                    TextField("Height (feet)", text: $height)
                        .keyboardType(.decimalPad)
                }
                
                Section("Notes") {
                    TextField("Add notes about this wall", text: $notes, axis: .vertical)
                        .lineLimit(3...6)
                }
            }
            .navigationTitle("Edit Wall")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        presentationMode.wrappedValue.dismiss()
                    }
                }
                
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Save") {
                        saveWall()
                    }
                }
            }
        }
    }
    
    private func saveWall() {
        guard let widthValue = Double(width),
              let heightValue = Double(height) else { return }
        
        var updatedWall = wall
        updatedWall.width = widthValue
        updatedWall.height = heightValue
        updatedWall.notes = notes
        
        // Update the wall in the project
        var updatedProject = project
        if let wallIndex = updatedProject.walls.firstIndex(where: { $0.id == wall.id }) {
            updatedProject.walls[wallIndex] = updatedWall
            projectManager.updateProject(updatedProject)
        }
        
        presentationMode.wrappedValue.dismiss()
    }
}

// MARK: - Add Feature View
struct AddFeatureView: View {
    let wall: Wall
    let project: Project
    @EnvironmentObject var projectManager: ProjectManager
    @Environment(\.presentationMode) var presentationMode
    
    @State private var selectedType: FeatureType = .window
    @State private var selectedPosition: FeaturePosition = .middle
    @State private var width: String = ""
    @State private var height: String = ""
    @State private var notes: String = ""
    
    var body: some View {
        NavigationView {
            Form {
                Section("Feature Information") {
                    Picker("Type", selection: $selectedType) {
                        ForEach(FeatureType.allCases, id: \.self) { type in
                            Text(type.rawValue.capitalized)
                                .tag(type)
                        }
                    }
                    
                    Picker("Position", selection: $selectedPosition) {
                        ForEach(FeaturePosition.allCases, id: \.self) { position in
                            Text(position.rawValue.capitalized)
                                .tag(position)
                        }
                    }
                    
                    TextField("Width (feet)", text: $width)
                        .keyboardType(.decimalPad)
                    
                    TextField("Height (feet)", text: $height)
                        .keyboardType(.decimalPad)
                }
                
                Section("Notes") {
                    TextField("Add notes about this feature", text: $notes, axis: .vertical)
                        .lineLimit(2...4)
                }
            }
            .navigationTitle("Add Feature")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        presentationMode.wrappedValue.dismiss()
                    }
                }
                
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Add") {
                        addFeature()
                    }
                    .disabled(width.isEmpty || height.isEmpty)
                }
            }
        }
    }
    
    private func addFeature() {
        guard let widthValue = Double(width),
              let heightValue = Double(height) else { return }
        
        var newFeature = WallFeature(
            type: selectedType,
            position: selectedPosition,
            width: widthValue,
            height: heightValue,
            xPosition: 0.0, // Default to left edge
            yPosition: 0.0  // Default to bottom
        )
        newFeature.notes = notes
        
        // Add feature to the wall
        var updatedWall = wall
        updatedWall.features.append(newFeature)
        
        // Update the wall in the project
        var updatedProject = project
        if let wallIndex = updatedProject.walls.firstIndex(where: { $0.id == wall.id }) {
            updatedProject.walls[wallIndex] = updatedWall
            projectManager.updateProject(updatedProject)
        }
        
        presentationMode.wrappedValue.dismiss()
    }
}

// MARK: - Image Detail View
struct ImageDetailView: View {
    let image: ProjectImage
    let wall: Wall
    @Environment(\.presentationMode) var presentationMode
    
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 20) {
                    if let uiImage = UIImage(data: image.imageData) {
                        Image(uiImage: uiImage)
                            .resizable()
                            .aspectRatio(contentMode: .fit)
                            .cornerRadius(10)
                    }
                    
                    VStack(alignment: .leading, spacing: 15) {
                        Text("Image Details")
                            .font(.headline)
                        
                        VStack(alignment: .leading, spacing: 8) {
                            let dateFormatter = DateFormatter()
                            dateFormatter.dateStyle = .medium
                            DetailRow(label: "Captured:", value: dateFormatter.string(from: image.timestamp))
                            
                            let timeFormatter = DateFormatter()
                            timeFormatter.timeStyle = .short
                            DetailRow(label: "Time:", value: timeFormatter.string(from: image.timestamp))
                            
                            if let distance = image.distance {
                                DetailRow(label: "Distance:", value: String(format: "%.2f meters", distance))
                            }
                        }
                    }
                    .padding()
                    .background(Color.gray.opacity(0.1))
                    .cornerRadius(10)
                }
                .padding()
            }
            .navigationTitle("Photo Detail")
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


