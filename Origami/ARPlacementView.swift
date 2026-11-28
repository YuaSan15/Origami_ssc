//
//  ARPlacementView.swift
//  Origami
//

import ARKit
import SwiftUI

struct ARPlacementView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var instruction = "机や床を映し、紙を置きたい場所をタップしてください"
    @State private var isStepComplete = false
    @State private var currentStep: AccurateCraneStep = .diagonalOneFold

    var body: some View {
        ZStack {
            if ARWorldTrackingConfiguration.isSupported {
                ARViewContainer(
                    instruction: $instruction,
                    isStepComplete: $isStepComplete,
                    currentStep: $currentStep
                )
                    .ignoresSafeArea()
            } else {
                unsupportedDeviceView
            }

            VStack(spacing: 16) {
                header
                stepBadge
                Spacer()

                if ARWorldTrackingConfiguration.isSupported {
                    instructionCard

                    if isStepComplete && currentStep.next != nil {
                        Button {
                            guard let nextStep = currentStep.next else { return }
                            currentStep = nextStep
                            isStepComplete = false
                        } label: {
                            HStack {
                                Text(currentStep.next == .finishCrane ? "仕上げへ" : "次の折りへ")
                                    .fontWeight(.bold)
                                Spacer()
                                Image(systemName: "arrow.right")
                            }
                            .foregroundStyle(.white)
                            .padding(.horizontal, 20)
                            .frame(height: 54)
                            .background(
                                Color(red: 0.94, green: 0.28, blue: 0.30),
                                in: RoundedRectangle(cornerRadius: 18)
                            )
                        }
                    }
                }
            }
            .padding(.horizontal, 18)
            .padding(.top, 8)
            .padding(.bottom, 24)
        }
        .navigationBarBackButtonHidden()
        .statusBarHidden()
    }

    private var stepBadge: some View {
        HStack(spacing: 12) {
            Image(systemName: isStepComplete ? "checkmark.circle.fill" : "\(currentStep.number).circle.fill")
                .font(.system(size: 25, weight: .semibold))
                .foregroundStyle(
                    isStepComplete
                        ? Color.green
                        : Color(red: 0.94, green: 0.28, blue: 0.30)
                )

            VStack(alignment: .leading, spacing: 2) {
                Text(
                    isStepComplete
                        ? "STEP \(currentStep.number) 完了"
                        : "鶴の折り方 · STEP \(currentStep.number) / \(AccurateCraneStep.allCases.count)"
                )
                    .font(.system(size: 14, weight: .bold))
                Text(currentStep.title)
                    .font(.system(size: 12))
                    .foregroundStyle(.secondary)

                Text(currentStep.foldLabel)
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(Color(red: 0.83, green: 0.16, blue: 0.18))
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(
                        Color(red: 1.0, green: 0.88, blue: 0.84),
                        in: Capsule()
                    )
            }

            Spacer()
        }
        .padding(.horizontal, 16)
        .frame(minHeight: 78)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 18))
    }

    private var header: some View {
        HStack {
            Button {
                dismiss()
            } label: {
                Image(systemName: "chevron.left")
                    .font(.system(size: 16, weight: .bold))
                    .frame(width: 44, height: 44)
                    .background(.ultraThinMaterial, in: Circle())
            }

            Spacer()

            Text("ORIGAMI AR")
                .font(.system(size: 13, weight: .bold, design: .rounded))
                .tracking(1.5)
                .padding(.horizontal, 16)
                .frame(height: 38)
                .background(.ultraThinMaterial, in: Capsule())

            Spacer()

            Color.clear
                .frame(width: 44, height: 44)
        }
        .foregroundStyle(.primary)
    }

    private var instructionCard: some View {
        HStack(spacing: 14) {
            Image(systemName: "viewfinder")
                .font(.system(size: 22, weight: .medium))
                .foregroundStyle(Color(red: 0.94, green: 0.28, blue: 0.30))

            VStack(alignment: .leading, spacing: 7) {
                Text(instruction)
                    .font(.system(size: 14, weight: .semibold))

                Text("コツ：\(currentStep.tip)")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(18)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 20))
    }

    private var unsupportedDeviceView: some View {
        Color(red: 0.97, green: 0.96, blue: 0.92)
            .ignoresSafeArea()
            .overlay {
                VStack(spacing: 14) {
                    Image(systemName: "iphone.slash")
                        .font(.system(size: 42))
                    Text("この環境ではARを利用できません")
                        .font(.headline)
                    Text("ARKit対応のiPhone実機で起動してください。\nシミュレータではARカメラを確認できません。")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }
                .padding(32)
            }
    }
}

#Preview {
    NavigationStack {
        ARPlacementView()
    }
}
