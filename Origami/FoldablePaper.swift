//
//  FoldablePaper.swift
//  Origami
//

import RealityKit
import UIKit

/// AR上で体験する、鶴の折り工程です。
enum CraneFoldStep: Int, CaseIterable {
    case firstDiagonal
    case secondDiagonal
    case vertical
    case horizontal
    case preliminaryBase
    case kiteCreases
    case frontPetalFold
    case backPetalFold
    case narrowFront
    case narrowBack
    case turnLayers
    case raiseNeckAndTail
    case makeHead
    case lowerWings
    case openWings

    var number: Int { rawValue + 1 }

    var title: String {
        switch self {
        case .firstDiagonal:
            "1本目の対角線"
        case .secondDiagonal:
            "反対側の対角線"
        case .vertical:
            "縦の中央線"
        case .horizontal:
            "横の中央線"
        case .preliminaryBase:
            "四角い基本形にたたむ"
        case .kiteCreases:
            "花びら折りの折り筋"
        case .frontPetalFold:
            "表を花びら折り"
        case .backPetalFold:
            "裏も花びら折り"
        case .narrowFront:
            "表の下側を細くする"
        case .narrowBack:
            "裏の下側も細くする"
        case .turnLayers:
            "羽の面を入れ替える"
        case .raiseNeckAndTail:
            "首と尾を中割り折り"
        case .makeHead:
            "頭を中割り折り"
        case .lowerWings:
            "左右の羽を折り下げる"
        case .openWings:
            "羽と胴体を広げて完成"
        }
    }

    var instruction: String {
        switch self {
        case .firstDiagonal, .secondDiagonal:
            "明るい三角の角を、反対側の角へドラッグしよう"
        case .vertical, .horizontal:
            "明るい半分を、反対側へドラッグして重ねよう"
        case .preliminaryBase:
            "紙の中央をドラッグして、四角い基本形にたたもう"
        case .kiteCreases:
            "左右の下辺を中央線へ寄せ、上の三角にも折り筋をつけよう"
        case .frontPetalFold:
            "手前の下角を持ち上げ、左右を折り筋どおり中央へたたもう"
        case .backPetalFold:
            "裏側も同じように持ち上げ、細長いひし形にしよう"
        case .narrowFront:
            "手前の左右の下辺を、中央線へぴったり合わせよう"
        case .narrowBack:
            "裏側も左右の下辺を中央線へ合わせよう"
        case .turnLayers:
            "右の1枚を左へ、本をめくるように動かそう"
        case .raiseNeckAndTail:
            "左右の細い先端を、紙の内側から斜め上へ引き出そう"
        case .makeHead:
            "首の先を内側へ折り返して、頭とくちばしを作ろう"
        case .lowerWings:
            "胴体の線に合わせて、表と裏の羽を下へ折ろう"
        case .openWings:
            "左右の羽をゆっくり引き、胴体をふくらませよう"
        }
    }

    var foldLabel: String {
        switch self {
        case .firstDiagonal, .secondDiagonal, .vertical, .horizontal, .kiteCreases,
             .narrowFront, .narrowBack, .lowerWings:
            "谷折り"
        case .preliminaryBase:
            "つぶし折り"
        case .frontPetalFold, .backPetalFold:
            "花びら折り"
        case .turnLayers:
            "めくる"
        case .raiseNeckAndTail, .makeHead:
            "中割り折り"
        case .openWings:
            "仕上げ"
        }
    }

    var tip: String {
        switch self {
        case .firstDiagonal, .secondDiagonal, .vertical, .horizontal:
            "角と辺を合わせてから折ると、最後の形がきれいになります。"
        case .preliminaryBase:
            "4本の折り筋を使い、左右を内側へ入れながら平らにします。"
        case .kiteCreases:
            "ここは折ってから一度開きます。次の花びら折りのガイドになります。"
        case .frontPetalFold, .backPetalFold:
            "上の1枚だけを持ち上げ、左右のふちが中央線で合うようにつぶします。"
        case .narrowFront, .narrowBack:
            "先端がずれないよう、左右を同じ幅で中央へ合わせます。"
        case .turnLayers:
            "折るのではなく、上の1枚だけを横へめくります。"
        case .raiseNeckAndTail:
            "外から折り上げず、2枚の紙の間へ先端を入れて引き上げます。"
        case .makeHead:
            "首の先だけを開き、内側へ押し込むように折り返します。"
        case .lowerWings:
            "首と尾の付け根を結ぶ線を目安に、両方の羽を折り下げます。"
        case .openWings:
            "首と尾を持たず、羽の付け根を支えながら左右へ広げます。"
        }
    }

    var next: CraneFoldStep? {
        CraneFoldStep(rawValue: rawValue + 1)
    }

    fileprivate var hingeAngle: Float {
        switch self {
        case .firstDiagonal:
            .pi / 4
        case .secondDiagonal:
            -.pi / 4
        case .vertical:
            0
        case .horizontal:
            .pi / 2
        case .preliminaryBase:
            0
        case .kiteCreases, .frontPetalFold, .backPetalFold, .narrowFront,
             .narrowBack, .turnLayers, .raiseNeckAndTail, .makeHead,
             .lowerWings, .openWings:
            0
        }
    }

    fileprivate var usesTriangles: Bool {
        self == .firstDiagonal || self == .secondDiagonal
    }

    var usesFoldablePaper: Bool {
        rawValue < CraneFoldStep.preliminaryBase.rawValue
    }

    var usesFormationModel: Bool {
        rawValue > CraneFoldStep.preliminaryBase.rawValue
    }
}

/// 指定された折り筋に合わせて形を組み替えられるデジタル折り紙です。
/// すべての工程を「ローカルZ軸が折り線、+X側が動く紙」として統一しています。
@MainActor
final class FoldablePaper {
    let root = Entity()

    private var foldingHinge = Entity()
    private var foldingHalf = ModelEntity()
    private var baseHingeOrientation = simd_quatf()
    private(set) var progress: Float = 0

    private let paperSize: Float = 0.16
    private let paperThickness: Float = 0.0012

    init(step: CraneFoldStep) {
        root.name = "FoldablePaper"
        configure(for: step)
    }

    func configure(for step: CraneFoldStep) {
        precondition(step.usesFoldablePaper)
        foldingHinge.stopAllAnimations()

        // ChildCollectionを直接変更しながら列挙すると、一部が残ることがあります。
        // 配列へコピーしてから削除し、前工程の紙が重ならないようにします。
        let previousChildren = Array(root.children)
        previousChildren.forEach { $0.removeFromParent() }

        progress = 0
        baseHingeOrientation = simd_quatf(
            angle: step.hingeAngle,
            axis: SIMD3<Float>(0, 1, 0)
        )

        let fixedColor = SimpleMaterial(
            color: UIColor(red: 0.84, green: 0.10, blue: 0.16, alpha: 1),
            roughness: 0.88,
            isMetallic: false
        )
        let foldingColor = SimpleMaterial(
            color: UIColor(red: 0.98, green: 0.26, blue: 0.30, alpha: 1),
            roughness: 0.88,
            isMetallic: false
        )
        let creaseColor = SimpleMaterial(
            color: UIColor(white: 0.35, alpha: 1),
            roughness: 1,
            isMetallic: false
        )
        let completedCreaseColor = SimpleMaterial(
            color: UIColor(white: 0.68, alpha: 1),
            roughness: 1,
            isMetallic: false
        )

        let fixedHalf: ModelEntity
        let movingHalf: ModelEntity
        let creaseLength: Float

        if step.usesTriangles {
            let halfDiagonal = paperSize / sqrt(2)

            fixedHalf = Self.makeTriangle(
                points: [
                    SIMD3<Float>(0, 0, -halfDiagonal),
                    SIMD3<Float>(-halfDiagonal, 0, 0),
                    SIMD3<Float>(0, 0, halfDiagonal)
                ],
                thickness: paperThickness,
                material: fixedColor
            )
            movingHalf = Self.makeTriangle(
                points: [
                    SIMD3<Float>(0, 0, -halfDiagonal),
                    SIMD3<Float>(0, 0, halfDiagonal),
                    SIMD3<Float>(halfDiagonal, 0, 0)
                ],
                thickness: paperThickness,
                material: foldingColor
            )
            creaseLength = paperSize * sqrt(2)
        } else {
            let halfWidth = paperSize / 2

            fixedHalf = ModelEntity(
                mesh: .generateBox(
                    width: halfWidth,
                    height: paperThickness,
                    depth: paperSize,
                    cornerRadius: 0.0004
                ),
                materials: [fixedColor]
            )
            fixedHalf.position = SIMD3<Float>(-halfWidth / 2, paperThickness / 2, 0)

            movingHalf = ModelEntity(
                mesh: .generateBox(
                    width: halfWidth,
                    height: paperThickness,
                    depth: paperSize,
                    cornerRadius: 0.0004
                ),
                materials: [foldingColor]
            )
            movingHalf.position = SIMD3<Float>(halfWidth / 2, paperThickness / 2, 0)
            creaseLength = paperSize
        }

        fixedHalf.name = "FixedHalf"
        fixedHalf.orientation = baseHingeOrientation
        fixedHalf.generateCollisionShapes(recursive: false)
        root.addChild(fixedHalf)

        foldingHalf = movingHalf
        foldingHalf.name = "FoldingHalf"
        foldingHalf.generateCollisionShapes(recursive: false)

        foldingHinge = Entity()
        foldingHinge.name = "CreaseHinge"
        foldingHinge.position = SIMD3<Float>(0, paperThickness, 0)
        foldingHinge.orientation = baseHingeOrientation
        foldingHinge.addChild(foldingHalf)
        root.addChild(foldingHinge)

        // 終了済みの折り筋を薄く残し、紙に折りの履歴が蓄積して見えるようにします。
        for completedStep in CraneFoldStep.allCases where completedStep.rawValue < step.rawValue {
            addCreaseGuide(
                for: completedStep,
                material: completedCreaseColor,
                name: "CompletedCrease"
            )
        }

        addCreaseGuide(
            angle: step.hingeAngle,
            length: creaseLength,
            material: creaseColor,
            name: "CurrentCrease"
        )
    }

    /// タッチされたEntityが、動かす側の紙またはその子かを調べます。
    func isFoldingHalf(_ entity: Entity) -> Bool {
        var current: Entity? = entity

        while let candidate = current {
            if candidate === foldingHalf {
                return true
            }
            current = candidate.parent
        }

        return false
    }

    /// タップされたEntityが、この紙全体に含まれているかを調べます。
    func contains(_ entity: Entity) -> Bool {
        var current: Entity? = entity

        while let candidate = current {
            if candidate === root {
                return true
            }
            current = candidate.parent
        }

        return false
    }

    /// 0が開いた状態、1が完全に閉じた状態です。
    func setFoldProgress(_ newProgress: Float) {
        progress = min(max(newProgress, 0), 1)
        foldingHinge.orientation = orientation(for: progress)
    }

    func snapFold(closed: Bool) {
        progress = closed ? 1 : 0

        var target = foldingHinge.transform
        target.rotation = orientation(for: progress)
        foldingHinge.move(
            to: target,
            relativeTo: foldingHinge.parent,
            duration: 0.25,
            timingFunction: .easeInOut
        )
    }

    private func orientation(for progress: Float) -> simd_quatf {
        let foldRotation = simd_quatf(
            angle: progress * .pi,
            axis: SIMD3<Float>(0, 0, 1)
        )
        return baseHingeOrientation * foldRotation
    }

    private func addCreaseGuide(
        for step: CraneFoldStep,
        material: SimpleMaterial,
        name: String
    ) {
        let length = step.usesTriangles ? paperSize * sqrt(2) : paperSize
        addCreaseGuide(
            angle: step.hingeAngle,
            length: length,
            material: material,
            name: name
        )
    }

    private func addCreaseGuide(
        angle: Float,
        length: Float,
        material: SimpleMaterial,
        name: String
    ) {
        let crease = ModelEntity(
            mesh: .generateBox(
                width: 0.001,
                height: paperThickness * 1.4,
                depth: length,
                cornerRadius: 0.0002
            ),
            materials: [material]
        )
        crease.name = name
        crease.position = SIMD3<Float>(0, paperThickness * 1.15, 0)
        crease.orientation = simd_quatf(
            angle: angle,
            axis: SIMD3<Float>(0, 1, 0)
        )
        root.addChild(crease)
    }

    /// 表裏のある薄い三角形メッシュを作ります。
    private static func makeTriangle(
        points: [SIMD3<Float>],
        thickness: Float,
        material: SimpleMaterial
    ) -> ModelEntity {
        precondition(points.count == 3)

        let top = points.map { point in
            SIMD3<Float>(point.x, point.y + thickness, point.z)
        }
        let positions = top + points

        let topNormal = simd_cross(top[1] - top[0], top[2] - top[0])
        let topIndices: [UInt32]
        let bottomIndices: [UInt32]

        if topNormal.y >= 0 {
            topIndices = [0, 1, 2]
            bottomIndices = [3, 5, 4]
        } else {
            topIndices = [0, 2, 1]
            bottomIndices = [3, 4, 5]
        }

        var descriptor = MeshDescriptor(name: "PaperTriangle")
        descriptor.positions = MeshBuffers.Positions(positions)
        descriptor.normals = MeshBuffers.Normals(
            Array(repeating: SIMD3<Float>(0, 1, 0), count: 3)
                + Array(repeating: SIMD3<Float>(0, -1, 0), count: 3)
        )
        descriptor.primitives = .triangles(topIndices + bottomIndices)

        let mesh: MeshResource
        do {
            mesh = try MeshResource.generate(from: [descriptor])
        } catch {
            fatalError("紙の三角形メッシュを作成できませんでした: \(error)")
        }

        return ModelEntity(mesh: mesh, materials: [material])
    }
}
