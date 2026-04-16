//
//  ConnectButton.swift
//  OracleClient
//
//  Created by Timo Zacherl on 16.04.26.
//

import OracleNIO
import SwiftUI

struct ConnectButton: View {
    var action: () -> OracleConnection.Configuration

    @Environment(OracleConnectionManager.self) private var connectionManager

    @State private var ongoingTask: Task<Void, Never>? = nil

    init(action: @escaping () -> OracleConnection.Configuration) {
        self.action = action
    }

    var body: some View {
        Button {
            ongoingTask = Task {
                defer { ongoingTask = nil }

                if connectionManager.connection != nil {
                    await connectionManager.close()
                    return
                }

                let config = action()
                await connectionManager.connect(using: config)
            }
        } label: {
            ZStack {
                ProgressView().opacity(ongoingTask != nil ? 1 : 0).controlSize(.small)
                Text("Connect").opacity(ongoingTask == nil && connectionManager.connection == nil ? 1 : 0)
                Text("Disconnect").opacity(ongoingTask == nil && connectionManager.connection != nil ? 1 : 0)
            }
        }
        .disabled(ongoingTask != nil)
    }
}

#Preview {
    ConnectButton {
        .init(host: "", service: .serviceName(""), username: "", password: "")
    }
}
