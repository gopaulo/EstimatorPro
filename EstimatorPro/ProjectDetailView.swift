import SwiftUI

struct ProjectDetailView: View {
    let project: Project
    @EnvironmentObject var projectManager: ProjectManager
    @EnvironmentObject var imageAnalyzer: ImageAnalyzer
    
    @State private var showingEditSheet = false
    @State private var showingAddWallSheet = false
    @State private var selectedWall: Wall?
    @State private var showingWallDetail = false
    @State private var showingQuoteSheet = false
    
    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                // Project Header
                ProjectHeaderView(project: project)
                
                // Quick Stats
                ProjectStatsView(project: project)
                
                // Walls Section
                WallsSectionView(
                    project: project,
                    selectedWall: $selectedWall,
                    showingWallDetail: $showingWallDetail
                )
                
                // Actions Section
                ProjectActionsView(
                    project: project,
                    showingEditSheet: $showingEditSheet,
                    showingAddWallSheet: $showingAddWallSheet,
                    showingQuoteSheet: $showingQuoteSheet
                )
            }
            .padding()
        }
        .navigationTitle(project.name)
        .navigationBarTitleDisplayMode(.large)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Menu {
                    Button("Edit Project") {
                        showingEditSheet = true
                    }
                    
                    Button("Add Wall") {
                        showingAddWallSheet = true
                    }
                    
                    Button("Generate Quote") {
                        showingQuoteSheet = true
                    }
                    
                    Button("Delete Project", role: .destructive) {
                        deleteProject()
                    }
                } label: {
                    Image(systemName: "ellipsis.circle")
                }
            }
        }
        .sheet(isPresented: $showingEditSheet) {
            EditProjectView(project: project)
        }
        .sheet(isPresented: $showingAddWallSheet) {
            AddWallView(project: project)
        }
        .sheet(isPresented: $showingQuoteSheet) {
            QuoteGenerationView(project: project)
        }
        .sheet(isPresented: $showingWallDetail) {
            if let wall = selectedWall {
                WallDetailView(wall: wall, project: project)
            }
        }
    }
    
    private func deleteProject() {
        projectManager.deleteProject(project)
    }
}

// MARK: - Project Header View
struct ProjectHeaderView: View {
    let project: Project
    
    var body: some View {
        VStack(spacing: 15) {
            // Project Status
            HStack {
                StatusBadge(status: project.status)
                Spacer()
                Text(project.createdAt, style: .date)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            
            // Client Information
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Image(systemName: "person.fill")
                        .foregroundColor(.blue)
                    Text(project.clientName)
                        .font(.headline)
                }
                
                if !project.clientPhone.isEmpty {
                    HStack {
                        Image(systemName: "phone.fill")
                            .foregroundColor(.green)
                        Text(project.clientPhone)
                            .font(.body)
                    }
                }
                
                if !project.clientEmail.isEmpty {
                    HStack {
                        Image(systemName: "envelope.fill")
                            .foregroundColor(.orange)
                        Text(project.clientEmail)
                            .font(.body)
                    }
                }
                
                if !project.address.isEmpty {
                    HStack {
                        Image(systemName: "location.fill")
                            .foregroundColor(.red)
                        Text(project.address)
                            .font(.body)
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding()
            .background(Color.gray.opacity(0.1))
            .cornerRadius(10)
        }
    }
}

// MARK: - Project Stats View
struct ProjectStatsView: View {
    let project: Project
    
    var totalSquareFootage: Double {
        project.walls.reduce(0) { $0 + $1.squareFootage }
    }
    
    var estimatedCost: Double {
        totalSquareFootage * 2.50 // $2.50 per sq ft
    }
    
    var body: some View {
        VStack(spacing: 15) {
            Text("Project Summary")
                .font(.headline)
                .frame(maxWidth: .infinity, alignment: .leading)
            
            HStack(spacing: 20) {
                StatCard(
                    title: "Total Area",
                    value: String(format: "%.1f", totalSquareFootage),
                    unit: "sq ft",
                    color: .blue
                )
                
                StatCard(
                    title: "Estimated Cost",
                    value: String(format: "$%.0f", estimatedCost),
                    unit: "",
                    color: .green
                )
                
                StatCard(
                    title: "Walls",
                    value: "\(project.walls.count)",
                    unit: "",
                    color: .orange
                )
            }
        }
    }
}

// MARK: - Stat Card
struct StatCard: View {
    let title: String
    let value: String
    let unit: String
    let color: Color
    
    var body: some View {
        VStack(spacing: 5) {
            Text(title)
                .font(.caption)
                .foregroundColor(.secondary)
            
            Text(value)
                .font(.title2)
                .fontWeight(.bold)
                .foregroundColor(color)
            
            if !unit.isEmpty {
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

// MARK: - Walls Section View
struct WallsSectionView: View {
    let project: Project
    @Binding var selectedWall: Wall?
    @Binding var showingWallDetail: Bool
    
    var body: some View {
        VStack(spacing: 15) {
            HStack {
                Text("Walls")
                    .font(.headline)
                Spacer()
                Text("\(project.walls.count) walls")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            
            if project.walls.isEmpty {
                VStack(spacing: 10) {
                    Image(systemName: "house")
                        .font(.system(size: 40))
                        .foregroundColor(.gray)
                    
                    Text("No walls added yet")
                        .font(.headline)
                        .foregroundColor(.secondary)
                    
                    Text("Add walls to start measuring and analyzing")
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                }
                .padding()
                .background(Color.gray.opacity(0.1))
                .cornerRadius(10)
            } else {
                LazyVStack(spacing: 10) {
                    ForEach(project.walls) { wall in
                        WallCardView(wall: wall) {
                            selectedWall = wall
                            showingWallDetail = true
                        }
                    }
                }
            }
        }
    }
}

// MARK: - Wall Card View
struct WallCardView: View {
    let wall: Wall
    let onTap: () -> Void
    
    var body: some View {
        Button(action: onTap) {
            HStack {
                // Wall Icon
                VStack {
                    Image(systemName: "square.fill")
                        .font(.title2)
                        .foregroundColor(.blue)
                    Text(wall.orientation.rawValue)
                        .font(.caption2)
                        .foregroundColor(.secondary)
                }
                .frame(width: 50)
                
                // Wall Info
                VStack(alignment: .leading, spacing: 5) {
                    Text("\(wall.orientation.rawValue) Wall")
                        .font(.headline)
                        .foregroundColor(.primary)
                    
                    HStack {
                        Text("\(wall.width, specifier: "%.1f")' × \(wall.height, specifier: "%.1f")'")
                            .font(.body)
                            .foregroundColor(.secondary)
                        
                        Spacer()
                        
                        Text("\(wall.squareFootage, specifier: "%.1f") sq ft")
                            .font(.body)
                            .fontWeight(.semibold)
                            .foregroundColor(.blue)
                    }
                    
                    if !wall.features.isEmpty {
                        Text("\(wall.features.count) features detected")
                            .font(.caption)
                            .foregroundColor(.green)
                    }
                }
                
                Spacer()
                
                // Chevron
                Image(systemName: "chevron.right")
                    .foregroundColor(.secondary)
            }
            .padding()
            .background(Color.gray.opacity(0.1))
            .cornerRadius(10)
        }
        .buttonStyle(PlainButtonStyle())
    }
}

// MARK: - Project Actions View
struct ProjectActionsView: View {
    let project: Project
    @Binding var showingEditSheet: Bool
    @Binding var showingAddWallSheet: Bool
    @Binding var showingQuoteSheet: Bool
    
    var body: some View {
        VStack(spacing: 15) {
            Text("Actions")
                .font(.headline)
                .frame(maxWidth: .infinity, alignment: .leading)
            
            VStack(spacing: 10) {
                ActionButton(
                    title: "Edit Project",
                    icon: "pencil",
                    color: .blue
                ) {
                    showingEditSheet = true
                }
                
                ActionButton(
                    title: "Add Wall",
                    icon: "plus.square",
                    color: .green
                ) {
                    showingAddWallSheet = true
                }
                
                ActionButton(
                    title: "Generate Quote",
                    icon: "doc.text",
                    color: .orange
                ) {
                    showingQuoteSheet = true
                }
                
                ActionButton(
                    title: "Export Data",
                    icon: "square.and.arrow.up",
                    color: .purple
                ) {
                    exportProjectData()
                }
            }
        }
    }
    
    private func exportProjectData() {
        // TODO: Implement export functionality
    }
}

// MARK: - Action Button
struct ActionButton: View {
    let title: String
    let icon: String
    let color: Color
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            HStack {
                Image(systemName: icon)
                    .foregroundColor(color)
                    .frame(width: 20)
                
                Text(title)
                    .foregroundColor(.primary)
                
                Spacer()
                
                Image(systemName: "chevron.right")
                    .foregroundColor(.secondary)
                    .font(.caption)
            }
            .padding()
            .background(Color.gray.opacity(0.1))
            .cornerRadius(10)
        }
        .buttonStyle(PlainButtonStyle())
    }
}

// MARK: - Status Badge
struct StatusBadge: View {
    let status: ProjectStatus
    
    var statusColor: Color {
        switch status {
        case .draft: return .gray
        case .inProgress: return .orange
        case .completed: return .green
        case .archived: return .red
        }
    }
    
    var body: some View {
        Text(status.rawValue.capitalized)
            .font(.caption)
            .fontWeight(.semibold)
            .foregroundColor(.white)
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(statusColor)
            .cornerRadius(8)
    }
}

// MARK: - Edit Project View
struct EditProjectView: View {
    let project: Project
    @EnvironmentObject var projectManager: ProjectManager
    @Environment(\.presentationMode) var presentationMode
    
    @State private var projectName: String
    @State private var clientName: String
    @State private var clientPhone: String
    @State private var clientEmail: String
    @State private var address: String
    
    init(project: Project) {
        self.project = project
        _projectName = State(initialValue: project.name)
        _clientName = State(initialValue: project.clientName)
        _clientPhone = State(initialValue: project.clientPhone)
        _clientEmail = State(initialValue: project.clientEmail)
        _address = State(initialValue: project.address)
    }
    
    var body: some View {
        NavigationView {
            Form {
                Section("Project Information") {
                    TextField("Project Name", text: $projectName)
                    TextField("Client Name", text: $clientName)
                    TextField("Client Phone", text: $clientPhone)
                    TextField("Client Email", text: $clientEmail)
                    TextField("Address", text: $address)
                }
            }
            .navigationTitle("Edit Project")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        presentationMode.wrappedValue.dismiss()
                    }
                }
                
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Save") {
                        saveProject()
                    }
                }
            }
        }
    }
    
    private func saveProject() {
        var updatedProject = project
        updatedProject.name = projectName
        updatedProject.clientName = clientName
        updatedProject.clientPhone = clientPhone
        updatedProject.clientEmail = clientEmail
        updatedProject.address = address
        
        projectManager.updateProject(updatedProject)
        presentationMode.wrappedValue.dismiss()
    }
}

// MARK: - Add Wall View
struct AddWallView: View {
    let project: Project
    @EnvironmentObject var projectManager: ProjectManager
    @Environment(\.presentationMode) var presentationMode
    
    @State private var selectedOrientation: WallOrientation = .front
    @State private var width: String = ""
    @State private var height: String = ""
    
    var body: some View {
        NavigationView {
            Form {
                Section("Wall Information") {
                    Picker("Orientation", selection: $selectedOrientation) {
                        ForEach(WallOrientation.allCases, id: \.self) { orientation in
                            Text(orientation.rawValue.capitalized)
                                .tag(orientation)
                        }
                    }
                    
                    TextField("Width (feet)", text: $width)
                        .keyboardType(.decimalPad)
                    
                    TextField("Height (feet)", text: $height)
                        .keyboardType(.decimalPad)
                }
            }
            .navigationTitle("Add Wall")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        presentationMode.wrappedValue.dismiss()
                    }
                }
                
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Add") {
                        addWall()
                    }
                    .disabled(width.isEmpty || height.isEmpty)
                }
            }
        }
    }
    
    private func addWall() {
        guard let widthValue = Double(width),
              let heightValue = Double(height) else { return }
        
        let newWall = Wall(
            orientation: selectedOrientation,
            width: widthValue,
            height: heightValue
        )
        
        var updatedProject = project
        updatedProject.walls.append(newWall)
        projectManager.updateProject(updatedProject)
        
        presentationMode.wrappedValue.dismiss()
    }
}

// MARK: - Quote Generation View
struct QuoteGenerationView: View {
    let project: Project
    @Environment(\.presentationMode) var presentationMode
    
    var totalSquareFootage: Double {
        project.walls.reduce(0) { $0 + $1.squareFootage }
    }
    
    var estimatedCost: Double {
        totalSquareFootage * 2.50 // $2.50 per sq ft
    }
    
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 20) {
                    // Quote Header
                    VStack(spacing: 10) {
                        Text("ESTIMATORPRO")
                            .font(.title)
                            .fontWeight(.bold)
                            .foregroundColor(.blue)
                        
                        Text("Professional Painting Estimate")
                            .font(.headline)
                            .foregroundColor(.secondary)
                        
                        Text(Date(), style: .date)
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    .padding()
                    .background(Color.gray.opacity(0.1))
                    .cornerRadius(10)
                    
                    // Project Details
                    VStack(alignment: .leading, spacing: 15) {
                        Text("Project Details")
                            .font(.headline)
                        
                        VStack(alignment: .leading, spacing: 8) {
                            DetailRow(label: "Project:", value: project.name)
                            DetailRow(label: "Client:", value: project.clientName)
                            DetailRow(label: "Phone:", value: project.clientPhone)
                            DetailRow(label: "Email:", value: project.clientEmail)
                            DetailRow(label: "Address:", value: project.address)
                        }
                    }
                    .padding()
                    .background(Color.gray.opacity(0.1))
                    .cornerRadius(10)
                    
                    // Cost Breakdown
                    VStack(alignment: .leading, spacing: 15) {
                        Text("Cost Breakdown")
                            .font(.headline)
                        
                        VStack(spacing: 10) {
                            ForEach(project.walls) { wall in
                                HStack {
                                    Text("\(wall.orientation.rawValue) Wall")
                                    Spacer()
                                    Text("\(wall.squareFootage, specifier: "%.1f") sq ft")
                                    Spacer()
                                    Text("$\(wall.squareFootage * 2.50, specifier: "%.2f")")
                                        .fontWeight(.semibold)
                                }
                            }
                            
                            Divider()
                            
                            HStack {
                                Text("Total")
                                    .fontWeight(.bold)
                                Spacer()
                                Text("\(totalSquareFootage, specifier: "%.1f") sq ft")
                                    .fontWeight(.bold)
                                Spacer()
                                Text("$\(estimatedCost, specifier: "%.2f")")
                                    .fontWeight(.bold)
                                    .foregroundColor(.green)
                            }
                        }
                    }
                    .padding()
                    .background(Color.gray.opacity(0.1))
                    .cornerRadius(10)
                    
                    // Notes
                    VStack(alignment: .leading, spacing: 10) {
                        Text("Notes")
                            .font(.headline)
                        
                        Text("This estimate is based on visual analysis and measurements. Final pricing may vary based on surface conditions, paint quality, and additional requirements.")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    .padding()
                    .background(Color.gray.opacity(0.1))
                    .cornerRadius(10)
                }
                .padding()
            }
            .navigationTitle("Quote")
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

// MARK: - Detail Row
struct DetailRow: View {
    let label: String
    let value: String
    
    var body: some View {
        HStack {
            Text(label)
                .fontWeight(.semibold)
            Spacer()
            Text(value)
                .foregroundColor(.secondary)
        }
    }
}
