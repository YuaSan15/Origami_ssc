//
//  ContentView.swift
//  Origami
//
//  Created by Yua Yua on 2026/11/14.
//

import SwiftUI

struct ContentView: View {
    private let paperWhite = Color(red: 0.97, green: 0.96, blue: 0.92)
    private let ink = Color(red: 0.12, green: 0.12, blue: 0.14)
    private let origamiRed = Color(red: 0.94, green: 0.28, blue: 0.30)

    var body: some View {
        NavigationStack {
            ZStack {
                paperWhite
                    .ignoresSafeArea()

                VStack(alignment: .leading, spacing: 0) {
                    Spacer()

                    Image(systemName: "bird.fill")
                        .font(.system(size: 52, weight: .light))
                        .foregroundStyle(origamiRed)
                        .padding(.bottom, 28)

                    Text("折った先に、\nあなただけの世界を。")
                        .font(.system(size: 36, weight: .bold, design: .rounded))
                        .foregroundStyle(ink)
                        .tracking(-1)

                    Text("折り紙の作品を、現実の風景に置いてみよう。")
                        .font(.system(size: 16))
                        .foregroundStyle(ink.opacity(0.64))
                        .padding(.top, 18)

                    Spacer()

                    NavigationLink {
                        ARPlacementView()
                    } label: {
                        HStack {
                            Text("折り紙をARで折る")
                                .fontWeight(.semibold)
                            Spacer()
                            Image(systemName: "arrow.right")
                        }
                        .foregroundStyle(.white)
                        .padding(.horizontal, 22)
                        .frame(height: 58)
                        .background(origamiRed, in: RoundedRectangle(cornerRadius: 18))
                    }

                    Text("ARに紙を置き、指で動かして最初の一折りを体験できます。")
                        .font(.system(size: 13))
                        .foregroundStyle(ink.opacity(0.48))
                        .padding(.top, 14)
                        .padding(.bottom, 22)
                }
                .padding(.horizontal, 28)
            }
            .toolbar(.hidden, for: .navigationBar)
        }
        .tint(origamiRed)
    }
}

#Preview {
    ContentView()
}
