//
//  OracleClientApp.swift
//  OracleClient
//
//  Created by Timo Zacherl on 16.04.26.
//

import Logging
import SwiftUI

@main
struct OracleClientApp: App {
    @State private var loggingInitialized: Bool = false
    @State private var connectionManager = OracleConnectionManager()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(connectionManager)
                .onAppear {
                    if !loggingInitialized {
                        LoggingSystem.bootstrap { label in
                            // let's deal with it later
                            OracleConnectionManager.LogHandler(stream: connectionManager, label: label)
                        }
                        loggingInitialized = true
                    }
                }
        }
    }
}
