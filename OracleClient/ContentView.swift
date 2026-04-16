//
//  ContentView.swift
//  OracleClient
//
//  Created by Timo Zacherl on 16.04.26.
//

import OracleNIO
import SwiftUI

struct ContentView: View {
    @State private var host = ""
    @State private var port: Int?
    @State private var serviceName = ""
    @State private var username = ""
    @State private var password = ""
    @State private var enableOOB = true
    @State private var enableTracing = false

    @Environment(OracleConnectionManager.self) private var connectionManager

    var body: some View {
        Grid {
            GridRow {
                Form {
                    #if DEBUG
                    Button("Fill form") {
                        host = "127.0.0.1"
                        port = 1521
                        serviceName = "FREEPDB1"
                        username = "my_user"
                        password = "my_passwor"
                    }
                    #endif
                    TextField("Hostname", text: $host, prompt: Text("127.0.0.1"))
                    TextField("Port", value: $port, format: .number.grouping(.never), prompt: Text("1521"))
                    TextField("Service Name", text: $serviceName)
                    TextField("Username", text: $username)
                    SecureField("Password", text: $password)
                    Toggle("Enable OOB", isOn: $enableOOB)
                        .help("Historically, sometimes connections, that otherwise wouldn't be established, worked after disabling out-of-band breaks.")
                    Toggle("Enable I/O Tracing", isOn: $enableTracing)
                    ConnectButton {
                        var config = OracleConnection.Configuration(host: host, port: port ?? 1521, service: .serviceName(serviceName), username: username, password: password)
                        config._ioTracingEnabled = enableTracing
                        config.disableOOB = !enableOOB
                        return config
                    }
                }
                .padding()

                VStack {
                    ScrollView(.vertical) {
                        // This has awful performance, but we don't care right now. The purpose of the app is to get the logs, nothing more.
                        LogView(logs: connectionManager.logs)
                    }
                    .defaultScrollAnchor(.bottom)
                    Divider()
                    HStack {
                        ShareLink("Share logs", item: connectionManager.logs)
                    }
                    .safeAreaPadding()
                }
            }
        }
    }
}

#Preview {
    @Previewable @State var connectionManager = OracleConnectionManager()
    ContentView()
        .environment(connectionManager)
}
