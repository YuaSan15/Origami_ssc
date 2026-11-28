//
//  CollapsibleBase.swift
//  Origami
//

import RealityKit
import UIKit

/// 4本の折り筋を付けた正方形を、鶴の四角い基本形へたたむための試作メッシュです。
/// 4枚の三角形を別々の頂点として持ち、ドラッグ量に合わせて立体的に補間します。
@MainActor
final class CollapsibleBase {
    let root = Entity()
    private let paper = ModelEntity()
    private(set) var progress: Float = 0

    private let size: Float = 0.16

    init() {
        root.name = "CollapsibleBase"
        paper.name = "CollapsiblePaper"
        root.addChild(paper)
        updateMesh()
    }

    func contains(_ entity: Entity) -> Bool {
        var current: Entity? = entity

        while let candidate = current {
            if candidate === paper {
                return true
            }
            current = candidate.parent
        }

        return false
    }

    func setProgress(_ newProgress: Float) {
        progress = min(max(newProgress, 0), 1)
        updateMesh()
    }

    func snap(collapsed: Bool) {
        setProgress(collapsed ? 1 : 0)
    }

    private func updateMesh() {
        let half = size / 2
        let finalHalfWidth = half * 0.62

        let center = SIMD3<Float>(0, 0, 0)
        let northWest = SIMD3<Float>(-half, 0, -half)
        let northEast = SIMD3<Float>(half, 0, -half)
        let southEast = SIMD3<Float>(half, 0, half)
        let southWest = SIMD3<Float>(-half, 0, half)

        let diamondTop = SIMD3<Float>(0, 0, -half)
        let diamondRight = SIMD3<Float>(finalHalfWidth, 0, 0)
        let diamondBottom = SIMD3<Float>(0, 0, half)
        let diamondLeft = SIMD3<Float>(-finalHalfWidth, 0, 0)

        let initialFaces: [[SIMD3<Float>]] = [
            [center, northWest, northEast],
            [center, northEast, southEast],
            [center, southEast, southWest],
            [center, southWest, northWest]
        ]
        let finalFaces: [[SIMD3<Float>]] = [
            [center, diamondLeft, diamondTop],
            [center, diamondTop, diamondRight],
            [center, diamondRight, diamondBottom],
            [center, diamondBottom, diamondLeft]
        ]

        var positions: [SIMD3<Float>] = []
        var normals: [SIMD3<Float>] = []
        var indices: [UInt32] = []

        let lift = sin(progress * .pi) * 0.035

        for faceIndex in 0..<4 {
            let layerHeight = Float(faceIndex) * 0.0006 * progress
            var face: [SIMD3<Float>] = []

            for vertexIndex in 0..<3 {
                var point = simd_mix(
                    initialFaces[faceIndex][vertexIndex],
                    finalFaces[faceIndex][vertexIndex],
                    SIMD3<Float>(repeating: progress)
                )

                if vertexIndex != 0 {
                    point.y += lift
                }
                point.y += layerHeight
                face.append(point)
            }

            var rawNormal = simd_cross(face[1] - face[0], face[2] - face[0])
            if rawNormal.y < 0 {
                face.swapAt(1, 2)
                rawNormal = simd_cross(face[1] - face[0], face[2] - face[0])
            }
            let normal = simd_normalize(rawNormal)
            let baseIndex = UInt32(positions.count)
            positions.append(contentsOf: face)
            normals.append(contentsOf: Array(repeating: normal, count: 3))
            indices.append(contentsOf: [baseIndex, baseIndex + 1, baseIndex + 2])
        }

        var descriptor = MeshDescriptor(name: "PreliminaryBase")
        descriptor.positions = MeshBuffers.Positions(positions)
        descriptor.normals = MeshBuffers.Normals(normals)
        descriptor.primitives = .triangles(indices)
        descriptor.materials = .perFace([0, 1, 2, 3])

        do {
            let mesh = try MeshResource.generate(from: [descriptor])
            let materials: [SimpleMaterial] = [
                paperMaterial(red: 0.86),
                paperMaterial(red: 0.94),
                paperMaterial(red: 0.80),
                paperMaterial(red: 0.90)
            ]
            paper.model = ModelComponent(mesh: mesh, materials: materials)
            paper.collision = nil
            paper.generateCollisionShapes(recursive: false)
        } catch {
            assertionFailure("四角い基本形のメッシュを更新できませんでした: \(error)")
        }
    }

    private func paperMaterial(red: CGFloat) -> SimpleMaterial {
        SimpleMaterial(
            color: UIColor(red: red, green: 0.12, blue: 0.18, alpha: 1),
            roughness: 0.88,
            isMetallic: false
        )
    }
}
