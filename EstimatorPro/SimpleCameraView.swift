import SwiftUI
import AVFoundation

struct SimpleCameraView: View {
    @EnvironmentObject var cameraManager: CameraManager
    @Environment(\.presentationMode) var presentationMode
    
        var body: some View {
        NavigationView {
            GeometryReader { geometry in
                ZStack {
                    // Camera Preview
                    CameraView(cameraManager: cameraManager)
                        .ignoresSafeArea()
                    
                    // Camera Overlay
                    VStack {
                        Spacer()
                        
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
                            
                            // Capture Button
                            Button(action: {
                                cameraManager.capturePhoto()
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
                            
                            // Spacer for balance
                            Circle()
                                .fill(Color.clear)
                                .frame(width: 60, height: 60)
                        }
                        .padding(.bottom, max(50, geometry.safeAreaInsets.bottom + 20))
                        .padding(.horizontal, 20)
                    }
                }
            }
            .navigationBarHidden(true)
        }
        .onAppear {
            cameraManager.session.startRunning()
        }
        .onDisappear {
            cameraManager.session.stopRunning()
        }
    }
}


