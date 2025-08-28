import SwiftUI
import Vision
import CoreML
import CoreGraphics

class ImageAnalyzer: ObservableObject {
    @Published var detectedFeatures: [DetectedFeature] = []
    @Published var isAnalyzing = false
    @Published var errorMessage: String?
    
    func analyzeImage(_ image: UIImage) {
        isAnalyzing = true
        detectedFeatures.removeAll()
        
        guard let cgImage = image.cgImage else {
            errorMessage = "Failed to process image"
            isAnalyzing = false
            return
        }
        
        // Detect rectangles (windows, doors)
        detectRectangles(in: cgImage)
        
        // Detect text (house numbers, signs)
        detectText(in: cgImage)
        
        // Detect objects (trees, vehicles, etc.)
        detectObjects(in: cgImage)
    }
    
    private func detectRectangles(in image: CGImage) {
        let request = VNDetectRectanglesRequest { [weak self] request, error in
            DispatchQueue.main.async {
                if let error = error {
                    self?.errorMessage = "Rectangle detection failed: \(error.localizedDescription)"
                    return
                }
                
                guard let results = request.results as? [VNRectangleObservation] else { return }
                
                for rectangle in results {
                    let feature = DetectedFeature(
                        type: .rectangle,
                        confidence: rectangle.confidence,
                        boundingBox: rectangle.boundingBox,
                        description: "Rectangular feature detected"
                    )
                    self?.detectedFeatures.append(feature)
                }
                
                self?.isAnalyzing = false
            }
        }
        
        request.minimumAspectRatio = 0.1
        request.maximumAspectRatio = 10.0
        request.minimumSize = 0.01
        request.maximumObservations = 20
        
        performVisionRequest(request, on: image)
    }
    
    private func detectText(in image: CGImage) {
        let request = VNRecognizeTextRequest { [weak self] request, error in
            DispatchQueue.main.async {
                if let error = error {
                    self?.errorMessage = "Text detection failed: \(error.localizedDescription)"
                    return
                }
                
                guard let results = request.results as? [VNRecognizedTextObservation] else { return }
                
                for observation in results {
                    if let topCandidate = observation.topCandidates(1).first {
                        let feature = DetectedFeature(
                            type: .text,
                            confidence: observation.confidence,
                            boundingBox: observation.boundingBox,
                            description: "Text: \(topCandidate.string)"
                        )
                        self?.detectedFeatures.append(feature)
                    }
                }
            }
        }
        
        request.recognitionLevel = .accurate
        performVisionRequest(request, on: image)
    }
    
    private func detectObjects(in image: CGImage) {
        // For now, we'll simulate object detection
        // In a real app, you'd use a Core ML model for object detection
        
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) { [weak self] in
            let simulatedFeatures = [
                DetectedFeature(
                    type: .object,
                    confidence: 0.85,
                    boundingBox: CGRect(x: 0.1, y: 0.1, width: 0.2, height: 0.3),
                    description: "Tree detected"
                ),
                DetectedFeature(
                    type: .object,
                    confidence: 0.92,
                    boundingBox: CGRect(x: 0.7, y: 0.6, width: 0.15, height: 0.2),
                    description: "Vehicle detected"
                )
            ]
            
            self?.detectedFeatures.append(contentsOf: simulatedFeatures)
        }
    }
    
    private func performVisionRequest(_ request: VNRequest, on image: CGImage) {
        let handler = VNImageRequestHandler(cgImage: image, options: [:])
        
        DispatchQueue.global(qos: .userInitiated).async {
            do {
                try handler.perform([request])
            } catch {
                DispatchQueue.main.async {
                    self.errorMessage = "Vision request failed: \(error.localizedDescription)"
                    self.isAnalyzing = false
                }
            }
        }
    }
    
    func clearResults() {
        detectedFeatures.removeAll()
        errorMessage = nil
    }
}

// MARK: - Detected Feature Model
struct DetectedFeature: Identifiable {
    let id = UUID()
    let type: FeatureType
    let confidence: Float
    let boundingBox: CGRect
    let description: String
    
    enum FeatureType {
        case rectangle
        case text
        case object
    }
}


