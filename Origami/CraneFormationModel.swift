//
//  CraneFormationModel.swift
//  Origami
//

import RealityKit
import UIKit

/// 四角い基本形から折り鶴になるまでを、薄い紙面の集合として表現します。
/// 各工程の開始形と終了形を補間するため、ドラッグ中も紙の変化を確認できます。
@MainActor
final class CraneFormationModel {
    let root = Entity()

    private let paper = ModelEntity()
    private let step: CraneFoldStep
    private var finishedCrane: Entity?
    private(set) var progress: Float = 0

    init(step: CraneFoldStep) {
        precondition(step.usesFormationModel)
        self.step = step
        root.name = "CraneFormationModel"
        paper.name = "CranePaper"
        root.addChild(paper)
        updateMesh()

        // 最後だけは簡易的な三角形モデルを使わず、実際の折り工程から
        // 計算した76面の折り鶴USDZへ切り替えます。
        if step == .openWings,
           let crane = try? Entity.load(named: "FinishedCrane") {
            crane.name = "FinishedCrane"
            crane.isEnabled = false
            crane.generateCollisionShapes(recursive: true)
            root.addChild(crane)
            finishedCrane = crane
        }
    }

    func contains(_ entity: Entity) -> Bool {
        var current: Entity? = entity

        while let candidate = current {
            if candidate === root || candidate === paper {
                return true
            }
            current = candidate.parent
        }

        return false
    }

    func setProgress(_ newProgress: Float) {
        progress = min(max(newProgress, 0), 1)
        updateMesh()
        updateFinishedCraneVisibility()
    }

    func snap(completed: Bool) {
        setProgress(completed ? 1 : 0)
    }

    private func updateFinishedCraneVisibility() {
        let showsFinishedCrane = step == .openWings
            && progress >= 0.98
            && finishedCrane != nil

        paper.isEnabled = !showsFinishedCrane
        finishedCrane?.isEnabled = showsFinishedCrane
    }

    private func updateMesh() {
        let shape = shapeForCurrentStep()
        let eased = progress * progress * (3 - 2 * progress)
        let motionLift = sin(progress * .pi) * 0.012

        var positions: [SIMD3<Float>] = []
        var normals: [SIMD3<Float>] = []
        var indices: [UInt32] = []
        var materialIndices: [UInt32] = []

        for faceIndex in shape.start.indices {
            var face: [SIMD3<Float>] = []

            for vertexIndex in 0..<3 {
                var vertex = simd_mix(
                    shape.start[faceIndex][vertexIndex],
                    shape.end[faceIndex][vertexIndex],
                    SIMD3<Float>(repeating: eased)
                )

                if vertexIndex != 0 {
                    vertex.y += motionLift * shape.liftFactors[faceIndex]
                }
                vertex.y += Float(faceIndex) * 0.00008
                face.append(vertex)
            }

            addDoubleSidedFace(
                face,
                materialIndex: shape.highlightedFaces.contains(faceIndex) ? 3 : UInt32(faceIndex % 3),
                positions: &positions,
                normals: &normals,
                indices: &indices,
                materialIndices: &materialIndices
            )
        }

        var descriptor = MeshDescriptor(name: "TraditionalCraneFold")
        descriptor.positions = MeshBuffers.Positions(positions)
        descriptor.normals = MeshBuffers.Normals(normals)
        descriptor.primitives = .triangles(indices)
        descriptor.materials = .perFace(materialIndices)

        do {
            let mesh = try MeshResource.generate(from: [descriptor])
            paper.model = ModelComponent(mesh: mesh, materials: paperMaterials)
            paper.collision = nil
            paper.generateCollisionShapes(recursive: false)
        } catch {
            assertionFailure("折り鶴の紙面を更新できませんでした: \(error)")
        }
    }

    /// 裏側から見ても紙が消えないよう、各紙面に表裏を作ります。
    private func addDoubleSidedFace(
        _ inputFace: [SIMD3<Float>],
        materialIndex: UInt32,
        positions: inout [SIMD3<Float>],
        normals: inout [SIMD3<Float>],
        indices: inout [UInt32],
        materialIndices: inout [UInt32]
    ) {
        var face = inputFace
        var rawNormal = simd_cross(face[1] - face[0], face[2] - face[0])

        if simd_length(rawNormal) < 0.000001 {
            face[2].x += 0.0002
            rawNormal = simd_cross(face[1] - face[0], face[2] - face[0])
        }

        let normal = simd_normalize(rawNormal)
        let frontIndex = UInt32(positions.count)
        positions.append(contentsOf: face)
        normals.append(contentsOf: Array(repeating: normal, count: 3))
        indices.append(contentsOf: [frontIndex, frontIndex + 1, frontIndex + 2])
        materialIndices.append(materialIndex)

        let backIndex = UInt32(positions.count)
        positions.append(contentsOf: [face[0], face[2], face[1]])
        normals.append(contentsOf: Array(repeating: -normal, count: 3))
        indices.append(contentsOf: [backIndex, backIndex + 1, backIndex + 2])
        materialIndices.append(materialIndex)
    }

    private var paperMaterials: [SimpleMaterial] {
        [
            paperMaterial(red: 0.88, green: 0.08, blue: 0.13),
            paperMaterial(red: 0.96, green: 0.16, blue: 0.20),
            paperMaterial(red: 0.78, green: 0.045, blue: 0.09),
            paperMaterial(red: 1.00, green: 0.43, blue: 0.20)
        ]
    }

    private func paperMaterial(red: CGFloat, green: CGFloat, blue: CGFloat) -> SimpleMaterial {
        SimpleMaterial(
            color: UIColor(red: red, green: green, blue: blue, alpha: 1),
            roughness: 0.92,
            isMetallic: false
        )
    }

    private struct Shape {
        let start: [[SIMD3<Float>]]
        let end: [[SIMD3<Float>]]
        let liftFactors: [Float]
        let highlightedFaces: Set<Int>
    }

    private struct CraneState {
        let wingSpread: Float
        let wingHeight: Float
        let bodyInflation: Float
        let neckLift: Float
        let tailLift: Float
        let headFold: Float
    }

    private func shapeForCurrentStep() -> Shape {
        switch step {
        case .kiteCreases:
            return shape(
                start: diamondFaces(width: 0.050, length: 0.080),
                end: kiteFaces(width: 0.050, foldedWidth: 0.026, length: 0.080),
                highlighted: [2, 3]
            )

        case .frontPetalFold:
            return shape(
                start: kiteFaces(width: 0.050, foldedWidth: 0.026, length: 0.080),
                end: layeredDiamondFaces(width: 0.032, length: 0.094, height: 0.010),
                lift: [0.7, 0.7, 1.5, 1.5],
                highlighted: [2, 3]
            )

        case .backPetalFold:
            return shape(
                start: layeredDiamondFaces(width: 0.032, length: 0.094, height: 0.006),
                end: layeredDiamondFaces(width: 0.032, length: 0.094, height: 0.014),
                lift: [1.3, 1.3, 0.8, 0.8],
                highlighted: [0, 1]
            )

        case .narrowFront:
            return shape(
                start: layeredDiamondFaces(width: 0.032, length: 0.094, height: 0.012),
                end: layeredDiamondFaces(width: 0.019, length: 0.096, height: 0.014),
                highlighted: [2, 3]
            )

        case .narrowBack:
            return shape(
                start: layeredDiamondFaces(width: 0.024, length: 0.096, height: 0.011),
                end: layeredDiamondFaces(width: 0.018, length: 0.098, height: 0.016),
                highlighted: [0, 1]
            )

        case .turnLayers:
            return shape(
                start: pageTurnFaces(offset: 0),
                end: pageTurnFaces(offset: 0.015),
                lift: [1.4, 1.4, 1.0, 1.0],
                highlighted: [1, 2]
            )

        case .raiseNeckAndTail:
            return craneShape(
                start: CraneState(
                    wingSpread: 0.030, wingHeight: 0.070, bodyInflation: 0.10,
                    neckLift: 0, tailLift: 0, headFold: 0
                ),
                end: CraneState(
                    wingSpread: 0.032, wingHeight: 0.070, bodyInflation: 0.18,
                    neckLift: 1, tailLift: 1, headFold: 0
                ),
                highlighted: Set(12...19)
            )

        case .makeHead:
            return craneShape(
                start: CraneState(
                    wingSpread: 0.032, wingHeight: 0.070, bodyInflation: 0.18,
                    neckLift: 1, tailLift: 1, headFold: 0
                ),
                end: CraneState(
                    wingSpread: 0.032, wingHeight: 0.070, bodyInflation: 0.20,
                    neckLift: 1, tailLift: 1, headFold: 1
                ),
                highlighted: [16, 17]
            )

        case .lowerWings:
            return craneShape(
                start: CraneState(
                    wingSpread: 0.032, wingHeight: 0.070, bodyInflation: 0.20,
                    neckLift: 1, tailLift: 1, headFold: 1
                ),
                end: CraneState(
                    wingSpread: 0.088, wingHeight: 0.026, bodyInflation: 0.28,
                    neckLift: 1, tailLift: 1, headFold: 1
                ),
                highlighted: [8, 9, 10, 11]
            )

        case .openWings:
            return craneShape(
                start: CraneState(
                    wingSpread: 0.088, wingHeight: 0.026, bodyInflation: 0.28,
                    neckLift: 1, tailLift: 1, headFold: 1
                ),
                end: CraneState(
                    wingSpread: 0.112, wingHeight: 0.042, bodyInflation: 1,
                    neckLift: 1, tailLift: 1, headFold: 1
                ),
                highlighted: [8, 9, 10, 11]
            )

        default:
            preconditionFailure("この工程は鶴形成モデルでは扱いません")
        }
    }

    private func shape(
        start: [[SIMD3<Float>]],
        end: [[SIMD3<Float>]],
        lift: [Float]? = nil,
        highlighted: Set<Int>
    ) -> Shape {
        precondition(start.count == end.count)
        return Shape(
            start: start,
            end: end,
            liftFactors: lift ?? Array(repeating: 1, count: start.count),
            highlightedFaces: highlighted
        )
    }

    private func diamondFaces(width: Float, length: Float) -> [[SIMD3<Float>]] {
        let center = point(0, 0.002, 0)
        let top = point(0, 0, -length)
        let right = point(width, 0, 0)
        let bottom = point(0, 0, length)
        let left = point(-width, 0, 0)

        return [
            [center, left, top], [center, top, right],
            [center, right, bottom], [center, bottom, left]
        ]
    }

    private func kiteFaces(
        width: Float,
        foldedWidth: Float,
        length: Float
    ) -> [[SIMD3<Float>]] {
        let center = point(0, 0.004, 0)
        let top = point(0, 0, -length)
        let bottom = point(0, 0.004, length)
        let leftTop = point(-width, 0, 0)
        let rightTop = point(width, 0, 0)
        let leftBottom = point(-foldedWidth, 0.007, 0.012)
        let rightBottom = point(foldedWidth, 0.008, 0.012)

        return [
            [center, leftTop, top], [center, top, rightTop],
            [center, rightBottom, bottom], [center, bottom, leftBottom]
        ]
    }

    private func layeredDiamondFaces(
        width: Float,
        length: Float,
        height: Float
    ) -> [[SIMD3<Float>]] {
        let center = point(0, height, 0)
        let top = point(0, 0.003, -length)
        let right = point(width, height * 0.45, 0)
        let bottom = point(0, 0.004, length)
        let left = point(-width, height * 0.35, 0)

        return [
            [center, left, top], [center, top, right],
            [center, right, bottom], [center, bottom, left]
        ]
    }

    private func pageTurnFaces(offset: Float) -> [[SIMD3<Float>]] {
        let center = point(offset * 0.2, 0.015, 0)
        let top = point(0, 0.004, -0.098)
        let bottom = point(0, 0.004, 0.098)
        let left = point(-0.018 + offset, 0.008, 0)
        let right = point(0.018 - offset, 0.011, 0)

        return [
            [center, left, top], [center, top, right],
            [center, right, bottom], [center, bottom, left]
        ]
    }

    private func craneShape(
        start: CraneState,
        end: CraneState,
        highlighted: Set<Int>
    ) -> Shape {
        let startFaces = craneFaces(state: start)
        let endFaces = craneFaces(state: end)
        return shape(
            start: startFaces,
            end: endFaces,
            lift: Array(repeating: 0.35, count: startFaces.count),
            highlighted: highlighted
        )
    }

    /// 胴体・羽・首・頭・尾を別々の紙面として組み立てます。
    private func craneFaces(state: CraneState) -> [[SIMD3<Float>]] {
        let bodyX = 0.018 + 0.014 * state.bodyInflation
        let bodyY = 0.016 + 0.030 * state.bodyInflation
        let bodyZ = 0.024 + 0.010 * state.bodyInflation

        let top = point(0, bodyY, 0)
        let bottom = point(0, 0.003, 0)
        let front = point(-0.003, bodyY * 0.62, -bodyZ)
        let back = point(0.004, bodyY * 0.58, bodyZ)
        let left = point(-bodyX, bodyY * 0.56, 0)
        let right = point(bodyX, bodyY * 0.60, 0)

        let leftWingTip = point(-state.wingSpread, state.wingHeight, 0.012)
        let rightWingTip = point(state.wingSpread, state.wingHeight, 0.012)

        let flatNeckTip = point(-0.014, 0.010, -0.092)
        let raisedNeckTip = point(-0.030, 0.072, -0.086)
        let neckTip = mix(flatNeckTip, raisedNeckTip, state.neckLift)
        let neckWidth: Float = 0.008
        let neckLeft = neckTip + point(-neckWidth, 0, 0.004)
        let neckRight = neckTip + point(neckWidth, 0, -0.004)
        let neckBaseLeft = front + point(-0.010, 0, 0.003)
        let neckBaseRight = front + point(0.010, 0, -0.003)

        let straightHead = neckTip + point(0, 0.026, -0.020)
        let foldedHead = neckTip + point(-0.010, -0.010, -0.018)
        let headCenter = mix(straightHead, foldedHead, state.headFold)
        let straightBeak = straightHead + point(0, 0.016, -0.018)
        let foldedBeak = foldedHead + point(-0.006, -0.010, -0.025)
        let beak = mix(straightBeak, foldedBeak, state.headFold)

        let flatTail = point(0.012, 0.009, 0.092)
        let raisedTail = point(0.026, 0.050, 0.102)
        let tailTip = mix(flatTail, raisedTail, state.tailLift)
        let tailLeft = back + point(-0.010, 0, -0.002)
        let tailRight = back + point(0.010, 0, 0.002)

        return [
            [top, front, left], [top, right, front],
            [top, left, back], [top, back, right],
            [bottom, left, front], [bottom, front, right],
            [bottom, back, left], [bottom, right, back],

            [top, leftWingTip, front], [top, back, leftWingTip],
            [top, front, rightWingTip], [top, rightWingTip, back],

            [neckBaseLeft, neckLeft, neckRight],
            [neckBaseLeft, neckRight, neckBaseRight],
            [neckLeft, headCenter, neckRight],
            [neckRight, headCenter, neckBaseRight],

            [neckLeft, headCenter, beak],
            [neckRight, beak, headCenter],

            [tailLeft, tailTip, tailRight],
            [back, tailLeft, tailRight]
        ]
    }

    private func mix(
        _ start: SIMD3<Float>,
        _ end: SIMD3<Float>,
        _ amount: Float
    ) -> SIMD3<Float> {
        simd_mix(start, end, SIMD3<Float>(repeating: amount))
    }

    private func point(_ x: Float, _ y: Float, _ z: Float) -> SIMD3<Float> {
        SIMD3<Float>(x, y, z)
    }
}
