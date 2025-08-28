import Foundation
import SwiftUI

// MARK: - Enums
enum ProjectStatus: String, CaseIterable, Codable {
    case draft = "Draft"
    case inProgress = "In Progress"
    case completed = "Completed"
    case archived = "Archived"
}

enum WallOrientation: String, CaseIterable, Codable {
    case front = "Front"
    case back = "Back"
    case left = "Left"
    case right = "Right"
}

enum FeatureType: String, CaseIterable, Codable {
    case window = "Window"
    case door = "Door"
    case trim = "Trim"
    case siding = "Siding"
    case other = "Other"
}

enum FeaturePosition: String, CaseIterable, Codable {
    case top = "Top"
    case middle = "Middle"
    case bottom = "Bottom"
    case full = "Full Height"
}

// MARK: - Core Data Models
struct Project: Identifiable, Codable {
    let id = UUID()
    var name: String
    var address: String
    var clientName: String
    var clientPhone: String
    var clientEmail: String
    var status: ProjectStatus
    var createdAt: Date
    var updatedAt: Date
    var walls: [Wall]
    var totalSquareFootage: Double
    var estimatedCost: Double
    var notes: String
    
    init(name: String, address: String, clientName: String, clientPhone: String, clientEmail: String) {
        self.name = name
        self.address = address
        self.clientName = clientName
        self.clientPhone = clientPhone
        self.clientEmail = clientEmail
        self.status = .draft
        self.createdAt = Date()
        self.updatedAt = Date()
        self.walls = []
        self.totalSquareFootage = 0.0
        self.estimatedCost = 0.0
        self.notes = ""
    }
    
    mutating func calculateTotals() {
        totalSquareFootage = walls.reduce(0) { $0 + $1.squareFootage }
        estimatedCost = totalSquareFootage * 2.50 // $2.50 per sq ft estimate
    }
}

struct Wall: Identifiable, Codable {
    let id = UUID()
    var orientation: WallOrientation
    var width: Double
    var height: Double
    var features: [WallFeature]
    var images: [ProjectImage]
    var notes: String
    
    var squareFootage: Double {
        let baseArea = width * height
        let featureArea = features.reduce(0) { $0 + $1.area }
        return baseArea - featureArea
    }
    
    init(orientation: WallOrientation, width: Double, height: Double) {
        self.orientation = orientation
        self.width = width
        self.height = height
        self.features = []
        self.images = []
        self.notes = ""
    }
}

struct WallFeature: Identifiable, Codable {
    let id = UUID()
    var type: FeatureType
    var position: FeaturePosition
    var width: Double
    var height: Double
    var xPosition: Double // Distance from left edge
    var yPosition: Double // Distance from bottom
    var notes: String
    
    var area: Double {
        return width * height
    }
    
    init(type: FeatureType, position: FeaturePosition, width: Double, height: Double, xPosition: Double, yPosition: Double) {
        self.type = type
        self.position = position
        self.width = width
        self.height = height
        self.xPosition = xPosition
        self.yPosition = yPosition
        self.notes = ""
    }
    

}

struct ProjectImage: Identifiable, Codable {
    let id = UUID()
    var imageData: Data
    var caption: String
    var timestamp: Date
    var wallOrientation: WallOrientation?
    var distance: Double?
    
    init(imageData: Data, caption: String, wallOrientation: WallOrientation? = nil, distance: Double? = nil) {
        self.imageData = imageData
        self.caption = caption
        self.timestamp = Date()
        self.wallOrientation = wallOrientation
        self.distance = distance
    }
}

// MARK: - Project Manager
class ProjectManager: ObservableObject {
    @Published var projects: [Project] = []
    @Published var currentProject: Project?
    
    init() {
        loadProjects()
    }
    
    func createProject(name: String, address: String, clientName: String, clientPhone: String, clientEmail: String) -> Project {
        let project = Project(name: name, address: address, clientName: clientName, clientPhone: clientPhone, clientEmail: clientEmail)
        projects.append(project)
        currentProject = project
        saveProjects()
        return project
    }
    
    func updateProject(_ project: Project) {
        if let index = projects.firstIndex(where: { $0.id == project.id }) {
            var updatedProject = project
            updatedProject.updatedAt = Date()
            updatedProject.calculateTotals()
            projects[index] = updatedProject
            currentProject = updatedProject
            saveProjects()
        }
    }
    
    func deleteProject(_ project: Project) {
        projects.removeAll { $0.id == project.id }
        if currentProject?.id == project.id {
            currentProject = nil
        }
        saveProjects()
    }
    
    private func saveProjects() {
        // In a real app, you'd save to Core Data or UserDefaults
        // For now, we'll just keep in memory
    }
    
    private func loadProjects() {
        // In a real app, you'd load from Core Data or UserDefaults
        // For now, we'll start with empty projects
    }
}
