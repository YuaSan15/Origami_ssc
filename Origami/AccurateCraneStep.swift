//
//  AccurateCraneStep.swift
//  Origami
//

/// 伝統的な折り鶴を、表裏と最後の立体的な仕上げまで含めて分けた30工程です。
enum AccurateCraneStep: Int, CaseIterable {
    case diagonalOneFold
    case diagonalOneOpen
    case diagonalTwoFold
    case diagonalTwoOpen
    case halfVertical
    case halfHorizontal
    case squashFront
    case squashBack
    case petalFrontLeft
    case petalFrontRight
    case petalFrontLift
    case turnToBackForPetal
    case petalBackLeft
    case petalBackRight
    case petalBackLift
    case turnToFrontForNarrow
    case narrowFrontLeft
    case narrowFrontRight
    case turnToBackForNarrow
    case narrowBackLeft
    case narrowBackRight
    case turnToFrontForClosing
    case closeCentre
    case reverseNeck
    case reverseTail
    case reverseHead
    case spreadFrontWing
    case turnToBackForWing
    case spreadBackWing
    case finishCrane

    var number: Int { rawValue + 1 }
    var next: AccurateCraneStep? { AccurateCraneStep(rawValue: rawValue + 1) }

    var title: String {
        switch self {
        case .diagonalOneFold: "1本目の対角線を折る"
        case .diagonalOneOpen: "紙を開く"
        case .diagonalTwoFold: "反対の対角線を折る"
        case .diagonalTwoOpen: "もう一度開く"
        case .halfVertical: "右半分を左へ重ねる"
        case .halfHorizontal: "上半分を下へ重ねる"
        case .squashFront: "袋を開く"
        case .squashBack: "正方基本形につぶす"
        case .petalFrontLeft: "表の左辺を中央へ"
        case .petalFrontRight: "表の右辺を中央へ"
        case .petalFrontLift: "表を花びら折り"
        case .turnToBackForPetal: "紙を裏返す"
        case .petalBackLeft: "裏の左辺を中央へ"
        case .petalBackRight: "裏の右辺を中央へ"
        case .petalBackLift: "裏も花びら折り"
        case .turnToFrontForNarrow: "紙を表へ戻す"
        case .narrowFrontLeft: "表の左側を細くする"
        case .narrowFrontRight: "表の右側を細くする"
        case .turnToBackForNarrow: "もう一度裏返す"
        case .narrowBackLeft: "裏の左側を細くする"
        case .narrowBackRight: "裏の右側を細くする"
        case .turnToFrontForClosing: "表へ戻す"
        case .closeCentre: "中心線で閉じる"
        case .reverseNeck: "首を中割り折り"
        case .reverseTail: "尾を中割り折り"
        case .reverseHead: "頭を中割り折り"
        case .spreadFrontWing: "手前の羽を広げる"
        case .turnToBackForWing: "反対側へ裏返す"
        case .spreadBackWing: "反対の羽を広げる"
        case .finishCrane: "羽を引いて形を整える"
        }
    }

    var instruction: String {
        switch self {
        case .diagonalOneFold:
            "右上の角を左下の角へドラッグして、三角に折ろう"
        case .diagonalOneOpen:
            "上の三角を元の位置へドラッグして、正方形に戻そう"
        case .diagonalTwoFold:
            "左上の角を右下の角へドラッグして、反対の三角に折ろう"
        case .diagonalTwoOpen:
            "もう一度開いて、2本の対角線を確認しよう"
        case .halfVertical:
            "右の辺を左の辺へ重ねるようにドラッグしよう"
        case .halfHorizontal:
            "上の辺を下の辺へ重ねよう"
        case .squashFront:
            "上の袋を開き、中央の折り筋を左右へ広げよう"
        case .squashBack:
            "反対側の袋も開いて、平らなひし形につぶそう"
        case .petalFrontLeft:
            "表の左下辺を中央線へ合わせよう"
        case .petalFrontRight:
            "表の右下辺も中央線へ合わせよう"
        case .petalFrontLift:
            "表の下角を上へ持ち上げ、左右を中央へたたもう"
        case .turnToBackForPetal:
            "紙全体を横へドラッグして持ち上げ、裏側を上にしよう"
        case .petalBackLeft:
            "裏側の左下辺を中央線へ合わせよう"
        case .petalBackRight:
            "裏側の右下辺も中央線へ合わせよう"
        case .petalBackLift:
            "裏側の下角を上へ持ち上げ、花びら折りを完成させよう"
        case .turnToFrontForNarrow:
            "紙全体を裏返し、色のついた表側を上へ戻そう"
        case .narrowFrontLeft:
            "表の左下辺を、もう一度中央線へ合わせよう"
        case .narrowFrontRight:
            "表の右下辺も中央線へ合わせよう"
        case .turnToBackForNarrow:
            "紙全体を持ち上げ、オフホワイトの裏側を上へ向けよう"
        case .narrowBackLeft:
            "裏側の左下辺を中央線へ合わせよう"
        case .narrowBackRight:
            "裏側の右下辺も中央線へ合わせよう"
        case .turnToFrontForClosing:
            "紙全体を表へ戻してから、次の面をめくろう"
        case .closeCentre:
            "右の1枚を左へ、本を閉じるようにめくろう"
        case .reverseNeck:
            "左の細い先端を紙の内側へ入れ、斜め上へ引き出そう"
        case .reverseTail:
            "反対の先端も内側から斜め上へ引き出そう"
        case .reverseHead:
            "首の先を開き、内側へ折り返して頭を作ろう"
        case .spreadFrontWing:
            "手前の大きな三角を、胴体から外へ広げよう"
        case .turnToBackForWing:
            "鶴全体を裏返して、まだ閉じている羽を上へ向けよう"
        case .spreadBackWing:
            "反対の羽も、胴体の付け根からゆっくり広げよう"
        case .finishCrane:
            "左右の羽を外へ引くようにドラッグして、胴体を立体的に整えよう"
        }
    }

    var foldLabel: String {
        switch self {
        case .diagonalOneOpen, .diagonalTwoOpen:
            "開く"
        case .turnToBackForPetal, .turnToFrontForNarrow,
             .turnToBackForNarrow, .turnToFrontForClosing, .turnToBackForWing:
            "裏返す"
        case .squashFront, .squashBack:
            "つぶし折り"
        case .petalFrontLift, .petalBackLift:
            "花びら折り"
        case .closeCentre:
            "めくる"
        case .reverseNeck, .reverseTail, .reverseHead:
            "中割り折り"
        case .spreadFrontWing, .spreadBackWing:
            "羽を広げる"
        case .finishCrane:
            "形を整える"
        default:
            "谷折り"
        }
    }

    var tip: String {
        switch self {
        case .diagonalOneFold, .diagonalTwoFold:
            "角同士をぴったり重ねてから折り筋をつけます。"
        case .diagonalOneOpen, .diagonalTwoOpen:
            "折り筋だけを残し、紙は平らな正方形へ戻します。"
        case .halfVertical, .halfHorizontal:
            "辺同士がずれないように重ねます。"
        case .squashFront, .squashBack:
            "袋の中央へ指を入れ、左右の折り筋を同時に使います。"
        case .petalFrontLeft, .petalFrontRight, .petalBackLeft, .petalBackRight:
            "上の1枚だけを動かし、辺を中央線へ合わせます。"
        case .petalFrontLift, .petalBackLift:
            "下角を持ち上げながら、左右が自然に中央へ入る形です。"
        case .turnToBackForPetal, .turnToFrontForNarrow,
             .turnToBackForNarrow, .turnToFrontForClosing, .turnToBackForWing:
            "一部分ではなく紙全体を持ち上げ、反対の面を上にします。"
        case .narrowFrontLeft, .narrowFrontRight, .narrowBackLeft, .narrowBackRight:
            "細い先端が曲がらないよう、中央線を基準にします。"
        case .closeCentre:
            "新しい折り筋はつけず、上の1枚だけをめくります。"
        case .reverseNeck, .reverseTail:
            "先端を外側から折らず、2枚の紙の間へ入れて引き上げます。"
        case .reverseHead:
            "首の先端だけを開き、内側へ押し込みます。"
        case .spreadFrontWing, .spreadBackWing:
            "首や尾ではなく、羽の付け根を支えて広げます。"
        case .finishCrane:
            "一気に変わりません。黄色い目印からゆっくり引いて仕上げます。"
        }
    }

    /// `CraneFoldFrames.json`内の実際の折り操作番号。裏返す工程には折りデータがありません。
    var foldDataIndex: Int? {
        switch self {
        case .diagonalOneFold: 0
        case .diagonalOneOpen: 1
        case .diagonalTwoFold: 2
        case .diagonalTwoOpen: 3
        case .halfVertical: 4
        case .halfHorizontal: 5
        case .squashFront: 6
        case .squashBack: 7
        case .petalFrontLeft: 8
        case .petalFrontRight: 9
        case .petalFrontLift: 10
        case .petalBackLeft: 11
        case .petalBackRight: 12
        case .petalBackLift: 13
        case .narrowFrontLeft: 14
        case .narrowFrontRight: 15
        case .narrowBackLeft: 16
        case .narrowBackRight: 17
        case .closeCentre: 18
        case .reverseNeck: 19
        case .reverseTail: 20
        case .reverseHead: 21
        case .spreadFrontWing: 22
        case .spreadBackWing: 23
        case .finishCrane: nil
        case .turnToBackForPetal, .turnToFrontForNarrow,
             .turnToBackForNarrow, .turnToFrontForClosing, .turnToBackForWing:
            nil
        }
    }

    var isFlipStep: Bool {
        switch self {
        case .turnToBackForPetal, .turnToFrontForNarrow,
             .turnToBackForNarrow, .turnToFrontForClosing, .turnToBackForWing:
            true
        default:
            false
        }
    }

    var isFinishStep: Bool { self == .finishCrane }

    /// この工程を始める時点で、紙の裏面が上を向いているか。
    var startsFlipped: Bool {
        switch self {
        case .petalBackLeft, .petalBackRight, .petalBackLift,
             .turnToFrontForNarrow,
             .narrowBackLeft, .narrowBackRight,
             .turnToFrontForClosing,
             .spreadBackWing, .finishCrane:
            true
        default:
            false
        }
    }

    var endsFlipped: Bool {
        switch self {
        case .turnToBackForPetal, .turnToBackForNarrow, .turnToBackForWing:
            true
        case .turnToFrontForNarrow, .turnToFrontForClosing:
            false
        default:
            startsFlipped
        }
    }
}
