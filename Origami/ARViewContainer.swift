//
//  ARViewContainer.swift
//  Origami
//

import ARKit
import RealityKit
import SwiftUI
import UIKit

/// RealityKitのARViewをSwiftUIの画面内で使えるようにする橋渡しです。
struct ARViewContainer: UIViewRepresentable {
    @Binding var instruction: String
    @Binding var isStepComplete: Bool
    @Binding var currentStep: AccurateCraneStep

    func makeCoordinator() -> Coordinator {
        Coordinator(
            instruction: $instruction,
            isStepComplete: $isStepComplete,
            currentStep: $currentStep
        )
    }

    func makeUIView(context: Context) -> ARView {
        let arView = ARView(frame: .zero)
        arView.automaticallyConfigureSession = false

        let configuration = ARWorldTrackingConfiguration()
        configuration.planeDetection = [.horizontal]
        configuration.environmentTexturing = .automatic
        arView.session.run(
            configuration,
            options: [.resetTracking, .removeExistingAnchors]
        )

        let tapGesture = UITapGestureRecognizer(
            target: context.coordinator,
            action: #selector(Coordinator.placePaper(_:))
        )
        arView.addGestureRecognizer(tapGesture)

        let foldGesture = UIPanGestureRecognizer(
            target: context.coordinator,
            action: #selector(Coordinator.foldPaper(_:))
        )
        foldGesture.maximumNumberOfTouches = 1
        arView.addGestureRecognizer(foldGesture)
        context.coordinator.arView = arView

        return arView
    }

    func updateUIView(_ uiView: ARView, context: Context) {
        context.coordinator.synchronizeStep(currentStep)
    }

    static func dismantleUIView(_ uiView: ARView, coordinator: Coordinator) {
        uiView.session.pause()
    }

    @MainActor
    final class Coordinator: NSObject {
        weak var arView: ARView?

        private var instruction: Binding<String>
        private var isStepComplete: Binding<Bool>
        private var currentStep: Binding<AccurateCraneStep>
        private var placedAnchor: AnchorEntity?
        private var crane: AccurateCraneSequenceModel?
        private var configuredStep: AccurateCraneStep = .diagonalOneFold
        private var isFolding = false
        private var foldStartProgress: Float = 0
        private var foldDirection: Float = 1

        init(
            instruction: Binding<String>,
            isStepComplete: Binding<Bool>,
            currentStep: Binding<AccurateCraneStep>
        ) {
            self.instruction = instruction
            self.isStepComplete = isStepComplete
            self.currentStep = currentStep
        }

        @objc func placePaper(_ recognizer: UITapGestureRecognizer) {
            guard let arView else { return }
            let location = recognizer.location(in: arView)

            if let touchedEntity = arView.entity(at: location),
               crane?.contains(touchedEntity) == true {
                return
            }

            guard let result = arView.raycast(
                from: location,
                allowing: .estimatedPlane,
                alignment: .horizontal
            ).first else {
                instruction.wrappedValue = "平らな場所を映して、もう一度タップしてください"
                return
            }

            let isFirstPlacement = placedAnchor == nil
            placedAnchor?.removeFromParent()
            let anchor = AnchorEntity(world: result.worldTransform)

            if isFirstPlacement {
                currentStep.wrappedValue = .diagonalOneFold
                configuredStep = .diagonalOneFold
                let model = AccurateCraneSequenceModel(step: .diagonalOneFold)
                crane = model
                anchor.addChild(model.root)
                isStepComplete.wrappedValue = false
                instruction.wrappedValue = "\(AccurateCraneStep.diagonalOneFold.instruction) 黄色い目印からドラッグできます"
            } else if let crane {
                crane.root.removeFromParent()
                anchor.addChild(crane.root)
                instruction.wrappedValue = "場所を移動しました。そのまま折りを続けられます"
            }

            arView.scene.addAnchor(anchor)
            placedAnchor = anchor
            isFolding = false
        }

        @objc func foldPaper(_ recognizer: UIPanGestureRecognizer) {
            guard let arView, let crane else { return }

            switch recognizer.state {
            case .began:
                let location = recognizer.location(in: arView)
                guard let touchedEntity = arView.entity(at: location),
                      crane.canBeginFold(on: touchedEntity) else {
                    isFolding = false
                    instruction.wrappedValue = "明るく表示されている、今動かす紙だけをドラッグしよう"
                    return
                }

                isFolding = true
                foldStartProgress = crane.progress
                foldDirection = foldStartProgress >= 0.5 ? -1 : 1

            case .changed:
                guard isFolding else { return }
                let translation = recognizer.translation(in: arView)
                let distance = hypot(translation.x, translation.y)
                let dragProgress = Float(distance / 190) * foldDirection
                crane.setProgress(foldStartProgress + dragProgress)
                instruction.wrappedValue = foldDirection > 0
                    ? (currentStep.wrappedValue.isFinishStep
                        ? "左右の羽を引くイメージで、ゆっくり最後までドラッグしよう"
                        : "紙の動きを見ながら、そのまま最後までドラッグしよう")
                    : "そのままドラッグすると、この操作を元に戻せます"

            case .ended, .cancelled:
                guard isFolding else { return }
                isFolding = false

                let completed = crane.progress >= 0.5
                crane.snap(completed: completed)
                isStepComplete.wrappedValue = completed

                if completed {
                    if currentStep.wrappedValue.next == nil {
                        instruction.wrappedValue = "折り鶴が完成しました！羽・胴体・首・尾まで整いました"
                    } else if currentStep.wrappedValue.next == .finishCrane {
                        instruction.wrappedValue = "両方の羽が開きました！「仕上げへ」で胴体を整えよう"
                    } else {
                        instruction.wrappedValue = "この操作ができました！「次の折りへ」で進もう"
                    }
                } else {
                    instruction.wrappedValue = currentStep.wrappedValue.instruction
                }

            default:
                break
            }
        }

        func synchronizeStep(_ step: AccurateCraneStep) {
            guard step != configuredStep, crane != nil else { return }
            configuredStep = step
            crane?.configure(for: step)
            isStepComplete.wrappedValue = false
            instruction.wrappedValue = "\(step.instruction) 黄色い目印からドラッグできます"
            isFolding = false
        }
    }
}
