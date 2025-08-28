import SwiftUI

struct ContentView: View {
    @EnvironmentObject var projectManager: ProjectManager
    @EnvironmentObject var cameraManager: CameraManager
    @EnvironmentObject var liDARManager: LiDARManager
    @EnvironmentObject var imageAnalyzer: ImageAnalyzer
    
    @State private var showingWizard = false
    @State private var selectedProject: Project?
    @State private var showingProjectDetail = false
    
    func createSampleProject() {
        let project = projectManager.createProject(
            name: "Sample House Project",
            address: "123 Main Street, Anytown, USA",
            clientName: "John Smith",
            clientPhone: "(555) 123-4567",
            clientEmail: "john.smith@email.com"
        )
        
        // Add some sample walls
        var updatedProject = project
        updatedProject.walls = [
            Wall(orientation: .front, width: 40.0, height: 20.0),
            Wall(orientation: .back, width: 40.0, height: 20.0),
            Wall(orientation: .left, width: 30.0, height: 20.0),
            Wall(orientation: .right, width: 30.0, height: 20.0)
        ]
        
        projectManager.updateProject(updatedProject)
    }
    
    var body: some View {
        TabView {
            // Home Tab
            NavigationView {
                VStack(spacing: 20) {
                    Image(systemName: "house.fill")
                        .font(.system(size: 60))
                        .foregroundColor(.blue)
                    
                    Text("EstimatorPro")
                        .font(.largeTitle)
                        .fontWeight(.bold)
                    
                    Text("Professional Painting Estimates")
                        .font(.title2)
                        .foregroundColor(.secondary)
                    
                    VStack(spacing: 15) {
                        Button(action: {
                            showingWizard = true
                        }) {
                            HStack {
                                Image(systemName: "wand.and.stars")
                                Text("Start Estimation Wizard")
                            }
                            .font(.headline)
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(Color.blue)
                            .cornerRadius(10)
                        }
                        
                        Button(action: {
                            createSampleProject()
                        }) {
                            HStack {
                                Image(systemName: "plus.circle.fill")
                                Text("Create Sample Project")
                            }
                            .font(.headline)
                            .foregroundColor(.blue)
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(Color.blue.opacity(0.1))
                            .cornerRadius(10)
                        }
                        
                        Button(action: {
                            // Navigate to projects
                        }) {
                            HStack {
                                Image(systemName: "folder.fill")
                                Text("View All Projects")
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
                    
                    // Recent Projects
                    if !projectManager.projects.isEmpty {
                        VStack(alignment: .leading, spacing: 15) {
                            Text("Recent Projects")
                                .font(.headline)
                                .frame(maxWidth: .infinity, alignment: .leading)
                            
                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 15) {
                                    ForEach(projectManager.projects.prefix(3)) { project in
                                        RecentProjectCard(project: project) {
                                            selectedProject = project
                                            showingProjectDetail = true
                                        }
                                    }
                                }
                                .padding(.horizontal)
                            }
                        }
                    }
                    
                    Spacer()
                }
                .padding()
                .navigationTitle("Home")
            }
            .tabItem {
                Image(systemName: "house.fill")
                Text("Home")
            }
            
            // Projects Tab
            NavigationView {
                ProjectsView()
                    .navigationTitle("Projects")
            }
            .tabItem {
                Image(systemName: "folder.fill")
                Text("Projects")
            }
            
            // Camera Tab
            NavigationView {
                CameraTabView()
                    .navigationTitle("Camera")
            }
            .tabItem {
                Image(systemName: "camera.fill")
                Text("Camera")
            }
            
            // Measurements Tab
            NavigationView {
                MeasurementsView()
                    .navigationTitle("Measurements")
            }
            .tabItem {
                Image(systemName: "ruler.fill")
                Text("Measurements")
            }
            
            // Settings Tab
            NavigationView {
                SettingsView()
                    .navigationTitle("Settings")
            }
            .tabItem {
                Image(systemName: "gear")
                Text("Settings")
            }
        }
        .sheet(isPresented: $showingWizard) {
            EstimationWizard()
        }
        .sheet(isPresented: $showingProjectDetail) {
            if let project = selectedProject {
                ProjectDetailView(project: project)
            }
        }
    }
}

// MARK: - Recent Project Card
struct RecentProjectCard: View {
    let project: Project
    let onTap: () -> Void
    
    var totalSquareFootage: Double {
        project.walls.reduce(0) { $0 + $1.squareFootage }
    }
    
    var body: some View {
        Button(action: onTap) {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Image(systemName: "house.fill")
                        .foregroundColor(.blue)
                    Text(project.name)
                        .font(.headline)
                        .foregroundColor(.primary)
                    Spacer()
                    StatusBadge(status: project.status)
                }
                
                Text(project.clientName)
                    .font(.body)
                    .foregroundColor(.secondary)
                
                HStack {
                    Text("\(totalSquareFootage, specifier: "%.0f") sq ft")
                        .font(.caption)
                        .fontWeight(.semibold)
                        .foregroundColor(.blue)
                    
                    Spacer()
                    
                    Text(project.createdAt, style: .date)
                        .font(.caption2)
                        .foregroundColor(.secondary)
                }
            }
            .padding()
            .frame(width: 200)
            .background(Color.gray.opacity(0.1))
            .cornerRadius(10)
        }
        .buttonStyle(PlainButtonStyle())
    }
}

// MARK: - Supporting Views
struct ProjectsView: View {
    @EnvironmentObject var projectManager: ProjectManager
    @State private var selectedProject: Project?
    @State private var showingProjectDetail = false
    @State private var showingNewProject = false
    
    var body: some View {
        VStack {
            if projectManager.projects.isEmpty {
                VStack(spacing: 20) {
                    Image(systemName: "folder")
                        .font(.system(size: 60))
                        .foregroundColor(.gray)
                    
                    Text("No Projects Yet")
                        .font(.title2)
                        .fontWeight(.bold)
                    
                    Text("Create your first project to get started")
                        .font(.body)
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                    
                    Button(action: {
                        showingNewProject = true
                    }) {
                        HStack {
                            Image(systemName: "plus.circle.fill")
                            Text("Create New Project")
                        }
                        .font(.headline)
                        .foregroundColor(.white)
                        .padding()
                        .background(Color.blue)
                        .cornerRadius(10)
                    }
                }
                .padding()
            } else {
                List {
                    ForEach(projectManager.projects) { project in
                        ProjectRowView(project: project) {
                            selectedProject = project
                            showingProjectDetail = true
                        }
                    }
                    .onDelete(perform: deleteProjects)
                }
            }
        }
        .navigationTitle("Projects")
        .toolbar {
            if !projectManager.projects.isEmpty {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(action: {
                        showingNewProject = true
                    }) {
                        Image(systemName: "plus")
                    }
                }
            }
        }
        .sheet(isPresented: $showingProjectDetail) {
            if let project = selectedProject {
                NavigationView {
                    ProjectDetailView(project: project)
                }
            }
        }
        .sheet(isPresented: $showingNewProject) {
            NewProjectView()
        }
    }
    
    private func deleteProjects(offsets: IndexSet) {
        for index in offsets {
            let project = projectManager.projects[index]
            projectManager.deleteProject(project)
        }
    }
}

// MARK: - Project Row View
struct ProjectRowView: View {
    let project: Project
    let onTap: () -> Void
    
    var totalSquareFootage: Double {
        project.walls.reduce(0) { $0 + $1.squareFootage }
    }
    
    var estimatedCost: Double {
        totalSquareFootage * 2.50 // $2.50 per sq ft
    }
    
    var body: some View {
        Button(action: onTap) {
            HStack {
                VStack(alignment: .leading, spacing: 5) {
                    HStack {
                        Text(project.name)
                            .font(.headline)
                            .foregroundColor(.primary)
                        
                        Spacer()
                        
                        StatusBadge(status: project.status)
                    }
                    
                    Text(project.clientName)
                        .font(.body)
                        .foregroundColor(.secondary)
                    
                    HStack {
                        Text("\(totalSquareFootage, specifier: "%.0f") sq ft")
                            .font(.caption)
                            .fontWeight(.semibold)
                            .foregroundColor(.blue)
                        
                        Spacer()
                        
                        Text("$\(estimatedCost, specifier: "%.0f")")
                            .font(.caption)
                            .fontWeight(.semibold)
                            .foregroundColor(.green)
                    }
                }
                
                Image(systemName: "chevron.right")
                    .foregroundColor(.secondary)
                    .font(.caption)
            }
            .padding(.vertical, 5)
        }
        .buttonStyle(PlainButtonStyle())
    }
}

// MARK: - New Project View
struct NewProjectView: View {
    @EnvironmentObject var projectManager: ProjectManager
    @Environment(\.presentationMode) var presentationMode
    
    @State private var projectName = ""
    @State private var clientName = ""
    @State private var clientPhone = ""
    @State private var clientEmail = ""
    @State private var address = ""
    @State private var showingSuccessAlert = false
    @State private var createdProject: Project?
    
    var body: some View {
        NavigationView {
            Form {
                Section("Project Information") {
                    TextField("Project Name", text: $projectName)
                        .textContentType(.none)
                        .autocapitalization(.words)
                    TextField("Client Name", text: $clientName)
                        .textContentType(.name)
                        .autocapitalization(.words)
                    TextField("Client Phone", text: $clientPhone)
                        .textContentType(.telephoneNumber)
                        .keyboardType(.phonePad)
                    TextField("Client Email", text: $clientEmail)
                        .textContentType(.emailAddress)
                        .keyboardType(.emailAddress)
                        .autocapitalization(.none)
                    TextField("Address", text: $address)
                        .textContentType(.fullStreetAddress)
                        .autocapitalization(.words)
                }
                
                Section("Required Fields") {
                    Text("Project Name and Client Name are required to create a project.")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
            .navigationTitle("New Project")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        presentationMode.wrappedValue.dismiss()
                    }
                }
                
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Create") {
                        createProject()
                    }
                    .disabled(projectName.isEmpty || clientName.isEmpty)
                }
            }
        }
        .alert("Project Created Successfully!", isPresented: $showingSuccessAlert) {
            Button("OK") {
                presentationMode.wrappedValue.dismiss()
            }
        } message: {
            if let project = createdProject {
                Text("Project '\(project.name)' has been created successfully. You can now add walls and start the estimation process.")
            }
        }
    }
    
    private func createProject() {
        let project = projectManager.createProject(
            name: projectName,
            address: address,
            clientName: clientName,
            clientPhone: clientPhone,
            clientEmail: clientEmail
        )
        
        createdProject = project
        showingSuccessAlert = true
    }
}

struct CameraTabView: View {
    @EnvironmentObject var cameraManager: CameraManager
    
    var body: some View {
        NavigationView {
            VStack(spacing: 20) {
                if let image = cameraManager.capturedImage {
                    Image(uiImage: image)
                        .resizable()
                        .aspectRatio(contentMode: .fit)
                        .frame(maxHeight: 300)
                        .cornerRadius(10)
                    
                    Button("Save to Library") {
                        cameraManager.savePhotoToLibrary()
                    }
                    .font(.headline)
                    .foregroundColor(.white)
                    .padding()
                    .background(Color.green)
                    .cornerRadius(10)
                    
                    Button("Take Another Photo") {
                        cameraManager.capturedImage = nil
                        cameraManager.isShowingCamera = true
                    }
                    .font(.headline)
                    .foregroundColor(.white)
                    .padding()
                    .background(Color.blue)
                    .cornerRadius(10)
                } else {
                    VStack(spacing: 20) {
                        Image(systemName: "camera.fill")
                            .font(.system(size: 60))
                            .foregroundColor(.gray)
                            .frame(height: 200)
                        
                        if !cameraManager.isAuthorized {
                            VStack(spacing: 10) {
                                Text("Camera Access Required")
                                    .font(.headline)
                                    .foregroundColor(.red)
                                
                                Text("EstimatorPro needs camera access to capture photos for analysis.")
                                    .font(.body)
                                    .multilineTextAlignment(.center)
                                    .foregroundColor(.secondary)
                                
                                Button("Enable Camera Access") {
                                    cameraManager.checkAuthorization()
                                }
                                .font(.headline)
                                .foregroundColor(.white)
                                .padding()
                                .background(Color.blue)
                                .cornerRadius(10)
                            }
                        } else {
                            Button("Take Photo") {
                                cameraManager.isShowingCamera = true
                            }
                            .font(.headline)
                            .foregroundColor(.white)
                            .padding()
                            .background(Color.blue)
                            .cornerRadius(10)
                        }
                    }
                }
                
                if let errorMessage = cameraManager.errorMessage {
                    Text(errorMessage)
                        .foregroundColor(.red)
                        .font(.caption)
                        .multilineTextAlignment(.center)
                        .padding()
                }
            }
            .padding()
            .navigationTitle("Camera")
            .navigationBarTitleDisplayMode(.inline)
        }
        .fullScreenCover(isPresented: $cameraManager.isShowingCamera) {
            SmartCameraView()
        }
    }
}

struct MeasurementsView: View {
    @EnvironmentObject var liDARManager: LiDARManager
    @EnvironmentObject var cameraManager: CameraManager
    @State private var showingLiDARView = false
    @State private var showingCameraView = false
    
    var body: some View {
        NavigationView {
            VStack(spacing: 30) {
                Image(systemName: "ruler.fill")
                    .font(.system(size: 80))
                    .foregroundColor(.blue)
                
                VStack(spacing: 15) {
                    Text("Measurements & Analysis")
                        .font(.title2)
                        .fontWeight(.bold)
                    
                    Text("Use LiDAR technology and camera analysis to measure precise distances and analyze wall features.")
                        .font(.body)
                        .multilineTextAlignment(.center)
                        .foregroundColor(.secondary)
                        .padding(.horizontal)
                }
                
                VStack(spacing: 15) {
                    Button(action: {
                        showingLiDARView = true
                    }) {
                        HStack {
                            Image(systemName: "ruler")
                            Text("LiDAR Measurements")
                        }
                        .font(.headline)
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(Color.blue)
                        .cornerRadius(10)
                    }
                    
                    Button(action: {
                        showingCameraView = true
                    }) {
                        HStack {
                            Image(systemName: "camera.fill")
                            Text("Camera Analysis")
                        }
                        .font(.headline)
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(Color.green)
                        .cornerRadius(10)
                    }
                    
                    if liDARManager.isSupported {
                        VStack(spacing: 10) {
                            Text("Current Distance")
                                .font(.headline)
                            
                            Text("\(liDARManager.currentDistance, specifier: "%.2f") meters")
                                .font(.title)
                                .fontWeight(.bold)
                                .foregroundColor(.blue)
                        }
                        .padding()
                        .background(Color.gray.opacity(0.1))
                        .cornerRadius(10)
                    } else {
                        VStack(spacing: 10) {
                            Image(systemName: "exclamationmark.triangle")
                                .font(.title2)
                                .foregroundColor(.orange)
                            
                            Text("LiDAR Not Available")
                                .font(.headline)
                                .foregroundColor(.orange)
                            
                            Text("This device doesn't support LiDAR scanning. You can still use camera analysis and manual measurements.")
                                .font(.caption)
                                .foregroundColor(.secondary)
                                .multilineTextAlignment(.center)
                        }
                        .padding()
                        .background(Color.orange.opacity(0.1))
                        .cornerRadius(10)
                    }
                }
                .padding(.horizontal, 40)
                
                Spacer()
            }
            .padding()
            .navigationTitle("Measurements")
            .navigationBarTitleDisplayMode(.inline)
        }
        .sheet(isPresented: $showingLiDARView) {
            LiDARMeasurementView(liDARManager: liDARManager)
        }
        .fullScreenCover(isPresented: $showingCameraView) {
            SmartCameraView()
        }
    }
}

struct SettingsView: View {
    var body: some View {
        List {
            Section("App Info") {
                HStack {
                    Text("Version")
                    Spacer()
                    Text("1.0.0")
                        .foregroundColor(.secondary)
                }
                
                HStack {
                    Text("Build")
                    Spacer()
                    Text("1")
                        .foregroundColor(.secondary)
                }
            }
            
            Section("Permissions") {
                HStack {
                    Text("Camera Access")
                    Spacer()
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundColor(.green)
                }
                
                HStack {
                    Text("Photo Library")
                    Spacer()
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundColor(.green)
                }
            }
        }
    }
}

#Preview {
    ContentView()
        .environmentObject(ProjectManager())
        .environmentObject(CameraManager())
        .environmentObject(LiDARManager())
}
