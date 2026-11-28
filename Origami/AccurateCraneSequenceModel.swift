//
//  AccurateCraneSequenceModel.swift
//  Origami
//

import RealityKit
import UIKit

/// 実際の一枚の紙を計算して書き出した中間形状を、ドラッグ量に合わせて再生します。
@MainActor
final class AccurateCraneSequenceModel {
    let root = Entity()

    private let presentationRoot = Entity()
    private let paper = ModelEntity()
    private let paperBlocker = ModelEntity()
    private let activePaper = ModelEntity()
    private let dragMarker = ModelEntity()
    private let paperBounds = Entity()
    private var finishedCrane: Entity?
    private var finishedCraneBaseScale = SIMD3<Float>(repeating: 1)

    private var frames: [[Float]] = []
    private var activeFaces = Set<Int>()
    private(set) var progress: Float = 0
    private(set) var step: AccurateCraneStep

    init(step: AccurateCraneStep) {
        self.step = step

        root.name = "AccurateCraneSequence"
        presentationRoot.name = "PaperPresentation"
        paper.name = "CalculatedPaper"
        paperBlocker.name = "VisiblePaperBlocker"
        activePaper.name = "CurrentMovableSurface"
        dragMarker.name = "DragHereMarker"
        paperBounds.name = "PaperBounds"

        presentationRoot.addChild(paper)
        presentationRoot.addChild(paperBlocker)
        presentationRoot.addChild(activePaper)
        dragMarker.model = ModelComponent(
            mesh: .generateSphere(radius: 0.0045),
            materials: [
                SimpleMaterial(
                    color: UIColor(red: 1.0, green: 0.78, blue: 0.05, alpha: 1),
                    roughness: 0.6,
                    isMetallic: false
                )
            ]
        )
        dragMarker.isEnabled = false
        presentationRoot.addChild(dragMarker)
        root.addChild(presentationRoot)

        // 紙の上をタップした時に、置き場所が勝手に移動しないための判定です。
        // 折り操作には使わず、実際に動く面の判定はactivePaperだけが担当します。
        paperBounds.position.y = -0.018
        paperBounds.components.set(
            CollisionComponent(
                shapes: [
                    ShapeResource.generateBox(
                        size: SIMD3<Float>(0.20, 0.012, 0.20)
                    )
                ]
            )
        )
        root.addChild(paperBounds)

        if let crane = try? Entity.load(named: "FinishedCrane") {
            crane.name = "FinishedCrane"
            crane.isEnabled = false
            // 首・胴・尾のつながりが分かる斜め向きにします。
            crane.orientation = simd_quatf(
                angle: -.pi / 5,
                axis: SIMD3<Float>(0, 1, 0)
            )
            crane.generateCollisionShapes(recursive: true)
            finishedCraneBaseScale = crane.scale
            root.addChild(crane)
            finishedCrane = crane
        }

        configure(for: step)
    }

    func configure(for step: AccurateCraneStep) {
        self.step = step
        progress = 0

        guard let dataIndex = dataIndex(for: step),
              Self.sequenceData.steps.indices.contains(dataIndex) else {
            assertionFailure("折り鶴の工程データが見つかりません")
            return
        }

        let data = Self.sequenceData.steps[dataIndex]
        if (step.isFlipStep || step.isFinishStep), let finishedShape = data.frames.last {
            frames = [finishedShape]
            activeFaces = Set(0..<(finishedShape.count / 9))
        } else {
            frames = data.frames
            activeFaces = Set(data.activeFaces)
        }

        updateMesh(rebuildCollision: true)
        updatePresentation()
    }

    func contains(_ entity: Entity) -> Bool {
        isDescendant(entity, of: root)
    }

    /// 今の工程で表側に出ていて、実際に動かせる紙面かどうかを返します。
    func canBeginFold(on entity: Entity) -> Bool {
        isDescendant(entity, of: activePaper)
            || (step.isFinishStep
                && finishedCrane.map { isDescendant(entity, of: $0) } == true)
    }

    func setProgress(_ newProgress: Float) {
        progress = min(max(newProgress, 0), 1)
        if !step.isFlipStep && !step.isFinishStep {
            updateMesh(rebuildCollision: false)
        }
        updatePresentation()
    }

    func snap(completed: Bool) {
        progress = completed ? 1 : 0
        if !step.isFlipStep && !step.isFinishStep {
            updateMesh(rebuildCollision: true)
        }
        updatePresentation()
    }

    private func dataIndex(for step: AccurateCraneStep) -> Int? {
        if let ownIndex = step.foldDataIndex {
            return ownIndex
        }

        // 裏返す工程では、直前の折りが終わった形をそのまま使います。
        return AccurateCraneStep.allCases
            .prefix(step.rawValue)
            .reversed()
            .compactMap(\.foldDataIndex)
            .first
    }

    private func updatePresentation() {
        if step.isFinishStep {
            let eased = progress * progress * (3 - 2 * progress)
            presentationRoot.orientation = simd_quatf(
                angle: .pi,
                axis: SIMD3<Float>(1, 0, 0)
            )
            presentationRoot.position.y = 0.026
            presentationRoot.scale = SIMD3<Float>(repeating: max(0.08, 1 - eased))
            presentationRoot.isEnabled = progress < 0.98

            if let finishedCrane {
                finishedCrane.isEnabled = progress > 0.02
                finishedCrane.scale = finishedCraneBaseScale * max(0.08, eased)
            }
            dragMarker.isEnabled = progress < 0.02
            return
        }

        presentationRoot.isEnabled = true
        presentationRoot.scale = SIMD3<Float>(repeating: 1)
        finishedCrane?.isEnabled = false
        finishedCrane?.scale = finishedCraneBaseScale

        let startAngle: Float = step.startsFlipped ? .pi : 0
        let endAngle: Float = step.endsFlipped ? .pi : 0
        let angle = startAngle + (endAngle - startAngle) * progress

        presentationRoot.orientation = simd_quatf(
            angle: angle,
            axis: SIMD3<Float>(1, 0, 0)
        )

        let baseLift: Float = (step.startsFlipped || step.endsFlipped) ? 0.026 : 0
        let turningLift: Float = step.isFlipStep
            ? sin(progress * .pi) * 0.075
            : 0
        presentationRoot.position.y = baseLift + turningLift
        dragMarker.isEnabled = progress < 0.02
    }

    private func updateMesh(rebuildCollision: Bool) {
        guard let firstFrame = frames.first, !firstFrame.isEmpty else { return }

        let framePosition = progress * Float(max(frames.count - 1, 0))
        let lowerIndex = min(Int(floor(framePosition)), frames.count - 1)
        let upperIndex = min(lowerIndex + 1, frames.count - 1)
        let amount = framePosition - Float(lowerIndex)
        let lower = frames[lowerIndex]
        let upper = frames[upperIndex]

        guard lower.count == upper.count else { return }

        var positions: [SIMD3<Float>] = []
        positions.reserveCapacity(lower.count / 3)

        for index in stride(from: 0, to: lower.count, by: 3) {
            positions.append(
                SIMD3<Float>(
                    lower[index] + (upper[index] - lower[index]) * amount,
                    lower[index + 1] + (upper[index + 1] - lower[index + 1]) * amount,
                    lower[index + 2] + (upper[index + 2] - lower[index + 2]) * amount
                )
            )
        }

        var renderPositions = positions
        var normals: [SIMD3<Float>] = []
        normals.reserveCapacity(positions.count)
        for index in stride(from: 0, to: positions.count, by: 3) {
            let a = positions[index]
            let b = positions[index + 1]
            let c = positions[index + 2]
            let rawNormal = simd_cross(b - a, c - a)
            let normal = simd_length(rawNormal) > 0.000001
                ? simd_normalize(rawNormal)
                : SIMD3<Float>(0, 1, 0)
            normals.append(contentsOf: [normal, normal, normal])

            // 表と裏が完全に同じ場所にあると色がちらつくため、
            // 紙の厚みとして各面を法線方向へ0.06mmだけ離します。
            let paperThickness: Float = 0.00006
            renderPositions[index] += normal * paperThickness
            renderPositions[index + 1] += normal * paperThickness
            renderPositions[index + 2] += normal * paperThickness
        }

        var descriptor = MeshDescriptor(name: "CalculatedCraneStep")
        descriptor.positions = MeshBuffers.Positions(renderPositions)
        descriptor.normals = MeshBuffers.Normals(normals)
        descriptor.primitives = .triangles(positions.indices.map(UInt32.init))

        // 書き出しデータは、表の三角形・裏の三角形の順で並んでいます。
        // 今動かす面だけ少し明るくし、触れる場所を目でも分かるようにします。
        let faceCount = positions.count / 3
        let materialIndices: [UInt32] = (0..<faceCount).map { face in
            let isBack = !face.isMultiple(of: 2)
            let isActive = activeFaces.contains(face)
            switch (isBack, isActive) {
            case (false, false): return 0
            case (true, false): return 1
            case (false, true): return 2
            case (true, true): return 3
            }
        }
        descriptor.materials = .perFace(materialIndices)

        do {
            let mesh = try MeshResource.generate(from: [descriptor])
            paper.model = ModelComponent(
                mesh: mesh,
                materials: Self.paperMaterials
            )

            if rebuildCollision {
                rebuildPaperCollisions(from: positions)
            }
        } catch {
            assertionFailure("正確な折り工程の紙面を作れませんでした: \(error)")
        }
    }

    private func rebuildPaperCollisions(from positions: [SIMD3<Float>]) {
        // 全ての紙面にも透明な判定を付けます。これが手前の層になり、
        // その裏に隠れている操作面までタッチが突き抜けるのを防ぎます。
        var blockerDescriptor = MeshDescriptor(name: "VisiblePaperBlocker")
        blockerDescriptor.positions = MeshBuffers.Positions(positions)
        blockerDescriptor.primitives = .triangles(positions.indices.map(UInt32.init))

        do {
            let blockerMesh = try MeshResource.generate(from: [blockerDescriptor])
            paperBlocker.model = ModelComponent(
                mesh: blockerMesh,
                materials: [Self.clearMaterial]
            )
            paperBlocker.generateCollisionShapes(recursive: false)
        } catch {
            assertionFailure("紙の重なり判定を作れませんでした: \(error)")
        }

        var activePositions: [SIMD3<Float>] = []

        for face in activeFaces.sorted() {
            let start = face * 3
            guard positions.indices.contains(start + 2) else { continue }
            activePositions.append(contentsOf: positions[start...(start + 2)])
        }

        guard !activePositions.isEmpty else {
            activePaper.model = nil
            activePaper.collision = nil
            return
        }

        let markerCentre = activePositions.reduce(SIMD3<Float>(repeating: 0), +)
            / Float(activePositions.count)
        let markerDirection: Float = step.startsFlipped ? -1 : 1
        dragMarker.position = markerCentre + SIMD3<Float>(0, 0.006 * markerDirection, 0)

        var descriptor = MeshDescriptor(name: "MovablePaperSurface")
        descriptor.positions = MeshBuffers.Positions(activePositions)
        descriptor.primitives = .triangles(activePositions.indices.map(UInt32.init))

        do {
            let mesh = try MeshResource.generate(from: [descriptor])
            activePaper.model = ModelComponent(
                mesh: mesh,
                materials: [Self.clearMaterial]
            )
            // 見えている操作面だけ、紙の厚みより小さい量だけ手前へ出します。
            // 裏返した状態では、手前方向も反対になります。
            activePaper.position.y = step.startsFlipped ? -0.00008 : 0.00008
            activePaper.generateCollisionShapes(recursive: false)
        } catch {
            assertionFailure("操作する紙面の判定を作れませんでした: \(error)")
        }
    }

    private func isDescendant(_ entity: Entity, of ancestor: Entity) -> Bool {
        var current: Entity? = entity
        while let candidate = current {
            if candidate === ancestor { return true }
            current = candidate.parent
        }
        return false
    }

    private struct SequenceData: Decodable {
        let version: Int
        let steps: [StepData]
    }

    private struct StepData: Decodable {
        let frames: [[Float]]
        let activeFaces: [Int]
    }

    private static let paperMaterials: [RealityKit.Material] = [
        SimpleMaterial(
            color: UIColor(red: 0.83, green: 0.035, blue: 0.075, alpha: 1),
            roughness: 0.94,
            isMetallic: false
        ),
        SimpleMaterial(
            color: UIColor(red: 0.96, green: 0.93, blue: 0.84, alpha: 1),
            roughness: 0.98,
            isMetallic: false
        ),
        SimpleMaterial(
            color: UIColor(red: 1.00, green: 0.18, blue: 0.12, alpha: 1),
            roughness: 0.9,
            isMetallic: false
        ),
        SimpleMaterial(
            color: UIColor(red: 1.00, green: 0.80, blue: 0.64, alpha: 1),
            roughness: 0.96,
            isMetallic: false
        )
    ]

    private static let clearMaterial = SimpleMaterial(
        color: .clear,
        roughness: 1,
        isMetallic: false
    )

    private static let sequenceData: SequenceData = {
        guard let url = Bundle.main.url(
            forResource: "CraneFoldFrames",
            withExtension: "json"
        ), let data = try? Data(contentsOf: url),
           let decoded = try? JSONDecoder().decode(SequenceData.self, from: data) else {
            fatalError("CraneFoldFrames.jsonを読み込めませんでした")
        }
        return decoded
    }()
}
